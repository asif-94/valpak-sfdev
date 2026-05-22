/**
 * Created by austinturner on 2/23/18.
 */
({
    getNtaDistCustomSettings: function(component, quoteId, quoteLineId) {
        return new Promise($A.getCallback(function (resolve, reject) {
           // Get jobs from controller
           var action = component.get("c.getNtaDistCustomSettings");

           action.setCallback(this, function(results) {
               utils.log('getNtaDistCustomSettings() results', results);
               if(results.getState() === 'SUCCESS') {
                   utils.log('results:', results.getReturnValue());
                   resolve(results.getReturnValue());
               } else if (results.getState() === 'ERROR') {
                   utils.log('getNtaDistCustomSettings() ERROR', results.getError());
                   $A.log("Errors", results.getError());
                   reject(results.getError());
               }
           });

           $A.enqueueAction(action);
       }));
    },

    getQuoteLines: function(component, quoteId, quoteLineId) {
        return new Promise($A.getCallback(function (resolve, reject) {
           // Get jobs from controller
           var action = component.get("c.getQuoteLines");

            action.setParams({
                "quoteId":  quoteId,
                "bundleQuoteLineId": quoteLineId,
            });

           action.setCallback(this, function(results) {
               utils.log('getQuoteLines() results', results);
               if(results.getState() === 'SUCCESS') {
                   utils.log('results:', results.getReturnValue());
                   resolve(results.getReturnValue());
               } else if (results.getState() === 'ERROR') {
                   utils.log('getQuoteLines() ERROR', results.getError());
                   $A.log("Errors", results.getError());
                   reject(results.getError());
               }
           });

           $A.enqueueAction(action);
       }));
    },

    getMailingPeriods: function(component) {
        return new Promise($A.getCallback(function (resolve, reject) {
           // Get jobs from controller
           var action = component.get("c.getMailingPeriods");

           action.setCallback(this, function(results) {
               utils.log('getMailingPeriods() results', results);
               if(results.getState() === 'SUCCESS') {
                   utils.log('results:', results.getReturnValue());
                   resolve(results.getReturnValue());
               } else if (results.getState() === 'ERROR') {
                   utils.log('getMailingPeriods() ERROR', results.getError());
                   $A.log("Errors", results.getError());
                   reject(results.getError());
               }
           });

           $A.enqueueAction(action);
       }));
    },

    /**
     *
     * @param localQuoteLine = quoteLine
     * @param localQuoteLineTaxable = quoteLine
     * @param initNtaSelections = { local: {}, localTaxable, outbound: {}, outboundTaxable: {} }
     *
     */
    getAllSelectedJobs: function(line) {
        line = line || {};
        return _.union(
            (line.Job_NTA_Selections__r || [])
            .filter(function(selection) { return selection.ZVP_JobNTA__r ? true : false })
            .map(function(selection) { return selection.ZVP_JobNTA__r.ZVP_Job__c })
        );
    },

    /**
     *
     * @param localQuoteLine = quoteLine
     * @param localQuoteLineTaxable = quoteLine
     * @param initNtaSelections = { local: {}, localTaxable, outbound: {}, outboundTaxable: {} }
     *
     */
    getAllFranchiseAccountIds: function(line) {
        line = line || {};
        return _.union(
             (line.Job_NTA_Selections__r || [])
             .filter(function(selection) { return selection.ZVP_JobNTA__r && selection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c ? true : false })
             .map(function(selection) { return selection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c })
        );
    },

    /**
     * Filter out jobs that are not within numDays of the quote line effective start date
     */
    filterJobsOutsideDateRange: function(markets, quoteLine, numDays) {
        if(!quoteLine || !numDays) { return markets; }

        Object.keys(markets).forEach(function(key) {

            var startDate = moment(quoteLine.SBQQ__EffectiveStartDate__c, utils.CONSTANTS.YYMMDD);
            var earliestDate = startDate.clone().add(-numDays, 'days');
            var latestDate = startDate.clone().add(numDays, 'days');

            markets[key].jobs = markets[key].jobs || [];
            markets[key].jobs = markets[key].jobs.filter(function(job) {
                var mailDate = moment(job.ZVP_MailDate__c, utils.CONSTANTS.YYMMDD);
                return mailDate.isBetween(earliestDate, latestDate)
            });
        });

        return markets;
    },

    prepareInitNtaSelection: function(selections, type, initData) {
        selections = selections || [];
        initData = initData || { local: {}, outbound: {} };
        var ntaSelections = selections.reduce(function(output, jobNtaSelection) {
            var entry = output[type][jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Id];
            if(!entry) {
                output[type][jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Id] = {
                    market: {
                        Id: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Id,
                        Name: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Name,
                        ZVP_External_ID__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_External_ID__c,
                        AccountNumber: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber,
                        ZVP_Franchise_Display_Name__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
                    },
                    selectedNTAs: [],
                    selectedNTAData: [],
                };
                entry = output[type][jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Id];
            }
            entry.selectedNTAs.push(jobNtaSelection.ZVP_JobNTA__r.Id);
            entry.selectedNTAData.push({
                job: {
                    Id: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.Id,
                    ZVP_InhomeDt1__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                    ZVP_MailDate__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c,
                    ZVP_MP_CYCLE__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_CYCLE__c,
                    ZVP_MP_YEAR__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_YEAR__c,
                    ZVP_Franchise__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c,
                    cycle: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_CYCLE__c,
                    mailDate: moment(jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, 'YYYY-MM-DD'),
                },
                jobNta: {
                    Id: jobNtaSelection.ZVP_JobNTA__r.Id,
                    Name: jobNtaSelection.ZVP_JobNTA__r.Name,
                    ZVP_Job__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_Job__c,
                    ZVP_NTA_Desc__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_NTA_Desc__c,
                    ZVP_NTA_Qty__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_NTA_Qty__c,
                    ZVP_NTA__c: jobNtaSelection.ZVP_JobNTA__r.ZVP_NTA__c,
                },
            });
            return output;
        }, initData);
        utils.log('init ntaSelections', ntaSelections);
        return ntaSelections;
    },

    getNTAByMarket: function(component, selectedJobIds, quoteId, mailingPeriods) {
        var _self = this;
        // resolves NTAs by market/job
        return new Promise($A.getCallback(function (resolve, reject) {

            var jobsPromise = new Promise(function (resolve, reject) {
                // Get jobs from controller
                var action = component.get("c.getJobNTAs");

                action.setParams({
                    selectedJobIds: selectedJobIds,
                    quoteId: quoteId,
                });

                action.setStorable();

                action.setCallback(this, function(results) {
                    utils.log('getNTAs() results', results);
                    if(results.getState() === 'SUCCESS') {
                        utils.log('results:', results.getReturnValue());
                        resolve(results.getReturnValue());
                    } else if (results.getState() === 'ERROR') {
                        utils.log('getNTAs() ERROR', results.getError());
                        $A.log("Errors", results.getError());
                        reject(results.getError());
                    }
                });

                $A.enqueueAction(action);
            })
            .then(function (jobs) {
                resolve(_self.transformJobsToMarkets(jobs, mailingPeriods));
            })
            .catch(function(err) {
                utils.error('err', err);
                reject('There was an error retrieving the available jobs');
            });
        }));
    },

    getNTAByMarketFromFranchiseIds: function(component, franchiseAccountIds, selectedJobIds, mailingPeriods) {
        var _self = this;
        return new Promise($A.getCallback(function (resolve, reject) {

            var jobsPromise = new Promise(function (resolve, reject) {
                // Get jobs from controller
                var action = component.get("c.getJobNTAsForMarket");

                action.setParams({
                    franchiseAccountIds: franchiseAccountIds || [],
                    selectedJobIds: selectedJobIds || [],
                });

                action.setStorable();

                action.setCallback(this, function(results) {
                    utils.log('getNTAByMarketFromFranchiseIds() results', results);
                    if(results.getState() === 'SUCCESS') {
                        utils.log('results:', results.getReturnValue());
                        resolve(results.getReturnValue());
                    } else if (results.getState() === 'ERROR') {
                        utils.log('getNTAByMarketFromFranchiseIds() ERROR', results.getError());
                        $A.log("Errors", results.getError());
                        reject(results.getError());
                    }
                });

                $A.enqueueAction(action);
            })
            .then(function (jobs) {
                resolve(_self.transformJobsToMarkets(jobs, mailingPeriods));
            })
            .catch(function(err) {
                utils.error('err', err);
                reject('There was an error retrieving the available jobs');
            });
        }));
    },

    setProperCycleOnInitiallySelectedNtas: function(initNtaSelections, mailingPeriods) {

        function setCorrectCycle(type) {
            return function(key) {
                var currYear = moment().year();
                var offset = 0;
                initNtaSelections[type][key].selectedNTAData.forEach(function(selectedNta) {
                    var job = selectedNta.job;
                    if(currYear < job.ZVP_MP_YEAR__c) {
                        var prevYearMailingPeriod = mailingPeriods[currYear];
                        offset = prevYearMailingPeriod.ZVP_Max_Mailing_Period_Cycle__c;
                        currYear = job.ZVP_MP_YEAR__c;
                    }
                    job.cycle = job.ZVP_MP_CYCLE__c + offset;
                });
            }
        }

        Object.keys(initNtaSelections.local).forEach(setCorrectCycle('local'));
        Object.keys(initNtaSelections.localTaxable).forEach(setCorrectCycle('localTaxable'));

        Object.keys(initNtaSelections.outbound).forEach(setCorrectCycle('outbound'));
        Object.keys(initNtaSelections.outboundTaxable).forEach(setCorrectCycle('outboundTaxable'));
        return initNtaSelections;
    },

    transformJobsToMarkets: function(jobs, mailingPeriods) {
        // Normalize cycles based on actual cycles within the year
        jobs = Array.isArray(jobs) ? jobs : [];
        var currYear = moment().year();
        var offset = 0;
        jobs.forEach(function(job) {
            if(currYear < job.ZVP_MP_YEAR__c) {
                var prevYearMailingPeriod = mailingPeriods[currYear];
                offset = prevYearMailingPeriod.ZVP_Max_Mailing_Period_Cycle__c;
                currYear = job.ZVP_MP_YEAR__c;
            }
            job.cycle = job.ZVP_MP_CYCLE__c + offset;
        });

        var markets = jobs.reduce(function (markets, job) {
           if (!markets[job.ZVP_Franchise__c]) {
             markets[job.ZVP_Franchise__c] = job.ZVP_Franchise__r;
             markets[job.ZVP_Franchise__c].jobs = [];
           }
           markets[job.ZVP_Franchise__c].jobs.push(job);
           return markets;
        }, {});

        utils.log('markets', markets);
        return markets;
    },

    getInitialQuantities: function(quoteLines) {
        var localQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', utils.filterDistLines.local)
        var localTaxableQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', utils.filterDistLines.localTaxable)
        var outboundQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', utils.filterDistLines.outbound)
        var outboundTaxableQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', utils.filterDistLines.outboundTaxable)

        var quantities = {
            localQuantity: localQuantity,
            localQuantitySelected: 0, // set later
            localQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,

            localTaxableQuantity: localTaxableQuantity,
            localTaxableQuantitySelected: 0, // set later
            localTaxableQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,

            outboundQuantity: outboundQuantity,
            outboundQuantitySelected: 0, // set later
            outboundQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,

            outboundTaxableQuantity: outboundTaxableQuantity,
            outboundTaxableQuantitySelected: 0, // set later
            outboundTaxableQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,
        };
        utils.log('quantities', quantities);
        return quantities;
    },
    getSelectedQuantities: function(selectedMarketMap) {
        var quantity = 0;
        Object.keys(selectedMarketMap).forEach(function(marketId) {
            if(selectedMarketMap[marketId] && Array.isArray(selectedMarketMap[marketId].selectedNTAData)) {
                quantity += selectedMarketMap[marketId].selectedNTAData.reduce(function (acc, nta) {return acc + nta.jobNta.ZVP_NTA_Qty__c || 0}, 0);
            }
        });
        return quantity;
    },
    updateQuantityClasses: function(quantities) {
        // Local
        if(quantities.localQuantitySelected < quantities.localQuantity) {
            quantities.localQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.localQuantitySelected > quantities.localQuantity) {
            quantities.localQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.localQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }

        // Local Taxable
        if(quantities.localTaxableQuantitySelected < quantities.localTaxableQuantity) {
            quantities.localTaxableQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.localTaxableQuantitySelected > quantities.localTaxableQuantity) {
            quantities.localTaxableQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.localTaxableQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }

        // Outbound
        if(quantities.outboundQuantitySelected < quantities.outboundQuantity ) {
            quantities.outboundQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.outboundQuantitySelected > quantities.outboundQuantity ) {
            quantities.outboundQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.outboundQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }

        // Outbound Taxable
        if(quantities.outboundTaxableQuantitySelected < quantities.outboundTaxableQuantity ) {
            quantities.outboundTaxableQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.outboundTaxableQuantitySelected > quantities.outboundTaxableQuantity ) {
            quantities.outboundTaxableQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.outboundTaxableQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }

    },
    getEarliestSelectedJob: function(selectedNTAs) {
        var output = null;
        var checkDates = function(markets) {
            Object.keys(markets).forEach(function(key) {
                var market = markets[key];
                if(Array.isArray(market.selectedNTAData)) {
                    market.selectedNTAData.forEach(function(ntaData) {
                        if(ntaData.job && _.isString(ntaData.job.ZVP_MailDate__c)) {
                            var mailDate = moment(ntaData.job.ZVP_MailDate__c, utils.CONSTANTS.YYMMDD);
                            // Update output to be the earlist date
                            if(!output || moment(output.ZVP_MailDate__c).isAfter(mailDate)) {
                                output = ntaData.job;
                            }
                        }
                    });
                }
            });
        }
        if(_.isObject(selectedNTAs.local) && Object.keys(selectedNTAs.local).length > 0) {
            checkDates(selectedNTAs.local);
        }
        if(_.isObject(selectedNTAs.localTaxable) && Object.keys(selectedNTAs.localTaxable).length > 0) {
            checkDates(selectedNTAs.localTaxable);
        }
        if(_.isObject(selectedNTAs.outbound) && Object.keys(selectedNTAs.outbound).length > 0) {
            checkDates(selectedNTAs.outbound);
        }
        if(_.isObject(selectedNTAs.outboundTaxable) && Object.keys(selectedNTAs.outboundTaxable).length > 0) {
            checkDates(selectedNTAs.outboundTaxable);
        }
        return output;
    },
    getLatestSelectedJob: function(selectedNTAs) {
        var output = null;
        var checkDates = function(markets) {
            Object.keys(markets).forEach(function(key) {
                var market = markets[key];
                if(Array.isArray(market.selectedNTAData)) {
                    market.selectedNTAData.forEach(function(ntaData) {
                        if(ntaData.job && _.isString(ntaData.job.ZVP_MailDate__c)) {
                            var mailDate = moment(ntaData.job.ZVP_MailDate__c, 'YYYY-MM-DD');
                            // Update output to be the earlist date
                            if(!output || moment(output.ZVP_MailDate__c).isBefore(mailDate)) {
                                output = ntaData.job;
                            }
                        }
                    });
                }
            });
        }
        if(_.isObject(selectedNTAs.local) && Object.keys(selectedNTAs.local).length > 0) {
            checkDates(selectedNTAs.local);
        }
        if(_.isObject(selectedNTAs.localTaxable) && Object.keys(selectedNTAs.localTaxable).length > 0) {
            checkDates(selectedNTAs.localTaxable);
        }
        if(_.isObject(selectedNTAs.outbound) && Object.keys(selectedNTAs.outbound).length > 0) {
            checkDates(selectedNTAs.outbound);
        }
        if(_.isObject(selectedNTAs.outboundTaxable) && Object.keys(selectedNTAs.outboundTaxable).length > 0) {
            checkDates(selectedNTAs.outboundTaxable);
        }
        return output;
    },

    updateAfterNTASelectionChange: function(component) {
        var _self = this;

        var selectedNTAs = component.get('v.selectedNTAs');

        var quantities = component.get('v.quantities');
        quantities.localQuantitySelected = _self.getSelectedQuantities(selectedNTAs.local);
        quantities.localTaxableQuantitySelected = _self.getSelectedQuantities(selectedNTAs.localTaxable);
        quantities.outboundQuantitySelected = _self.getSelectedQuantities(selectedNTAs.outbound);
        quantities.outboundTaxableQuantitySelected = _self.getSelectedQuantities(selectedNTAs.outboundTaxable);
        _self.updateQuantityClasses(quantities);

        component.set('v.quantities', quantities);

        component.set('v.earliestSelectedJob', _self.getEarliestSelectedJob(selectedNTAs));
        component.set('v.latestSelectedJob', _self.getLatestSelectedJob(selectedNTAs));
        var outboundJobs = [];
        var outboundJobsTaxable = [];
        if(_.isObject(selectedNTAs.outbound)) {
            Object.keys(selectedNTAs.outbound).forEach(function(key) {
                var market = selectedNTAs.outbound[key];
                if((market.selectedNTAs || []).length > 0) {
                    outboundJobs.push({
                        Id: market.market.Id,
                        Name: market.market.Name,
                        AccountNumber: market.market.AccountNumber,
                        ZVP_External_ID__c: market.market.ZVP_External_ID__c,
                        ZVP_Franchise_Display_Name__c: market.market.ZVP_Franchise_Display_Name__c,
                        ntaCount: market.selectedNTAs.length,
                    });
                }
            });
        }
        if(_.isObject(selectedNTAs.outboundTaxable)) {
            Object.keys(selectedNTAs.outboundTaxable).forEach(function(key) {
                var market = selectedNTAs.outboundTaxable[key];
                if((market.selectedNTAs || []).length > 0) {
                    outboundJobsTaxable.push({
                        Id: market.market.Id,
                        Name: market.market.Name,
                        AccountNumber: market.market.AccountNumber,
                        ZVP_External_ID__c: market.market.ZVP_External_ID__c,
                        ZVP_Franchise_Display_Name__c: market.market.ZVP_Franchise_Display_Name__c,
                        ntaCount: market.selectedNTAs.length,
                    });
                }
            });
        }
        component.set('v.outboundJobs', outboundJobs);
        component.set('v.outboundJobsTaxable', outboundJobsTaxable);
        component.set('v.outboundJobsSorted', _.orderBy(outboundJobs, ['ZVP_Franchise_Display_Name__c'], ['asc']));
        component.set('v.outboundJobsTaxableSorted', _.orderBy(outboundJobsTaxable, ['ZVP_Franchise_Display_Name__c'], ['asc']));
    },

    combineSelectedMarketWithNewMarket: function(selectedNTAs, markets, returnObj, type) {
        type = type || 'outbound';
        selectedNTAs = selectedNTAs || {};
        returnObj = returnObj || {};
        markets = markets || {};

        var outboundNTAs = selectedNTAs[type] || {};

        returnObj = Object.keys(markets).reduce(function(output, key) {
            if(outboundNTAs[key] && (outboundNTAs[key].selectedNTAs || []).length > 0) {
                output[key] = markets[key];
            }
            return returnObj;
        }, returnObj);
        return returnObj;
    },

    /**
     * called in this.prepareSavePayload
     *
     */
    createNtaSelectionsAndCalcDates: function(input, whichQuoteLine, whichNta, whichDate, whichQty) {
      var currQuoteLine = input[whichQuoteLine];
      var selectedNTAsData = input.selectedNTAs[whichNta];
      var upsertIds = input.upsertIds;
      var ntaSelectionsToUpsert = input.ntaSelectionsToUpsert;
      var earliestPrintDate = input[whichDate];
      var earliestDate = input.earliestDate;
      var latestDate = input.latestDate;
      var printQty = input[whichQty];
      if(!currQuoteLine || !selectedNTAsData) {
          return;
      }

      upsertIds = upsertIds || [];
      ntaSelectionsToUpsert = ntaSelectionsToUpsert || [];

      Object.keys(selectedNTAsData).forEach(function(key) {
        selectedNTAsData[key].selectedNTAData.forEach(function(jobAndNta) {
            // Get the earliest date of all selected distributions
            try {
                // Update earliest/latest dates
               var mailDate = moment(jobAndNta.job.ZVP_MailDate__c, 'YYYY-MM-DD');
               earliestPrintDate = earliestPrintDate && earliestPrintDate.isBefore(mailDate) ? earliestPrintDate : mailDate;
               earliestDate = earliestDate && earliestDate.isBefore(earliestPrintDate) ? earliestDate : earliestPrintDate;
               latestDate = latestDate && latestDate.isAfter(mailDate) ? latestDate : mailDate;
            } catch(ex) { }
            var jobNta = jobAndNta.jobNta;
            var upsertId = currQuoteLine.Id + '-' + jobNta.Id;
            printQty += jobNta.ZVP_NTA_Qty__c;
            upsertIds.push(upsertId);
            ntaSelectionsToUpsert.push({
                ZVP_Account__c: currQuoteLine.SBQQ__Quote__r.SBQQ__Account__c,
                ZVP_JobNTA__c: jobNta.Id,
                ZVP_Bundle_Quote_Line__c: input.bundleQuoteLine.Id,
                ZVP_Quote_Line__c: currQuoteLine.Id,
                ZVP_Quote__c: input.quoteId,
                ZVP_Upsert_Id__c: upsertId,
            });
        });
      });

      input[whichQuoteLine] = currQuoteLine;
      input[whichDate] = earliestPrintDate;
      input[whichQty] = printQty;
      input.earliestDate = earliestDate;
      input.latestDate = latestDate;
    },

    /**
     * called in this.prepareSavePayload
     *
     */
    createQuoteLinesToUpdate: function(input, whichQuoteLine, whichDate, whichQty) {
      var currQuoteLine = input[whichQuoteLine];
      var earliestPrintDate = input[whichDate];
      var printQty = input[whichQty];
      var quoteLine;

      if(!currQuoteLine) {
          return;
      }

      if(earliestPrintDate) {
          quoteLine = {
            Id: currQuoteLine.Id,
            SBQQ__StartDate__c: earliestPrintDate.format('YYYY-MM-DD'),
            ZVP_StartDateFromDistribution__c: earliestPrintDate.format('YYYY-MM-DD'),
            ZVP_Print_Dist_Qty__c: printQty,
          };
      } else {
        // Clear ZVP_StartDateFromDistribution__c if there are no distributions selected
        quoteLine = {
          Id: currQuoteLine.Id,
          ZVP_StartDateFromDistribution__c: null,
          ZVP_Print_Dist_Qty__c: printQty,
        };
      }
      input.quoteLinesToUpdate.push(quoteLine);
      input.printQuoteLines.push(quoteLine);
    },

    prepareSavePayload: function(
        selectedNTAs,
        quoteId,
        bundleQuoteLine,
        localQuoteLine,
        localQuoteLineTaxable,
        outboundQuoteLine,
        outboundQuoteLineTaxable,
        skipQuoteLineUpdates,
        pushQueueUpdate
    ) {

        var localLinePrintQty = 0;
        var localLinePrintQtyTaxable = 0;
        var outboundLinePrintQty = 0;
        var outboundLinePrintQtyTaxable = 0;

        var quoteLineAndDatePayload = {
          upsertIds: [],
          ntaSelectionsToUpsert: [],
          quoteLinesToUpdate: [],
          printQuoteLines: [],
          quoteId: quoteId,
          bundleQuoteLine: bundleQuoteLine,
          localQuoteLine: localQuoteLine,
          localQuoteLineTaxable: localQuoteLineTaxable,
          outboundQuoteLine: outboundQuoteLine,
          outboundQuoteLineTaxable: outboundQuoteLineTaxable,
          selectedNTAs: selectedNTAs,
          earliestLocalDate: null,
          earliestOutboundDate: null,
          earliestDate: null,
          latestDate: null,
          localLinePrintQty: 0,
          localLinePrintQtyTaxable: 0,
          outboundLinePrintQty: 0,
          outboundLinePrintQtyTaxable: 0,
        }

        // Create Job NTA Selection records, update quote lines based on earliest dates (taxable dates share the earliest date with the non-taxable line)

        // SIGNATURE: createNtaSelectionsAndCalcDates: function(input, whichQuoteLine, whichNta, whichDate, whichQty)
        this.createNtaSelectionsAndCalcDates(quoteLineAndDatePayload, 'localQuoteLine',           'local',           'earliestLocalDate',    'localLinePrintQty');
        this.createNtaSelectionsAndCalcDates(quoteLineAndDatePayload, 'localQuoteLineTaxable',    'localTaxable',    'earliestLocalDate',    'localLinePrintQtyTaxable');
        this.createNtaSelectionsAndCalcDates(quoteLineAndDatePayload, 'outboundQuoteLine',        'outbound',        'earliestOutboundDate', 'outboundLinePrintQty');
        this.createNtaSelectionsAndCalcDates(quoteLineAndDatePayload, 'outboundQuoteLineTaxable', 'outboundTaxable', 'earliestOutboundDate', 'outboundLinePrintQtyTaxable');

        // SIGNATURE: createQuoteLinesToUpdate: function(input, whichQuoteLine, whichDate, whichQty)
        this.createQuoteLinesToUpdate(quoteLineAndDatePayload, 'localQuoteLine',           'earliestLocalDate',    'localLinePrintQty');
        this.createQuoteLinesToUpdate(quoteLineAndDatePayload, 'localQuoteLineTaxable',    'earliestLocalDate',    'localLinePrintQtyTaxable');
        this.createQuoteLinesToUpdate(quoteLineAndDatePayload, 'outboundQuoteLine',        'earliestOutboundDate', 'outboundLinePrintQty');
        this.createQuoteLinesToUpdate(quoteLineAndDatePayload, 'outboundQuoteLineTaxable', 'earliestOutboundDate', 'outboundLinePrintQtyTaxable');

        // unwrap variables
        var earliestDate = quoteLineAndDatePayload.earliestDate;
        var latestDate = quoteLineAndDatePayload.latestDate;
        var upsertIds = quoteLineAndDatePayload.upsertIds;
        var ntaSelectionsToUpsert = quoteLineAndDatePayload.ntaSelectionsToUpsert;
        var quoteLinesToUpdate = quoteLineAndDatePayload.quoteLinesToUpdate;
        var printQuoteLines = quoteLineAndDatePayload.printQuoteLines;

        // update the bundle wrapper line with the earliest date - skip amendment lines
    //if(bundleQuoteLine.ZVP_Quote_Line_Type__c === utils.CONSTANTS.AMENDMENT.NEW || bundleQuoteLine.ZVP_Quote_Line_Type__c === utils.CONSTANTS.AMENDMENT.RENEWAL) {
        if(earliestDate) {
            quoteLinesToUpdate.push({
                Id: bundleQuoteLine.Id,
                SBQQ__StartDate__c: earliestDate.format('YYYY-MM-DD'),
                ZVP_StartDateFromDistribution__c: earliestDate.format('YYYY-MM-DD'),
            });

            if(bundleQuoteLine.SBQQ__RequiredBy__c) {
                quoteLinesToUpdate.push({ // top level bundle
                    Id: bundleQuoteLine.SBQQ__RequiredBy__c,
                    SBQQ__StartDate__c: earliestDate.format('YYYY-MM-DD'),
                    ZVP_StartDateFromDistribution__c: earliestDate.format('YYYY-MM-DD'),
                });
            }
        } else {
            // no dist selected, ensure ZVP_StartDateFromDistribution__c is null
            quoteLinesToUpdate.push({
                Id: bundleQuoteLine.Id,
                ZVP_StartDateFromDistribution__c: null,
            });
            if(bundleQuoteLine.SBQQ__RequiredBy__c) {
                quoteLinesToUpdate.push({ // top level bundle
                    Id: bundleQuoteLine.SBQQ__RequiredBy__c,
                    ZVP_StartDateFromDistribution__c: null,
                });
            }
        }
    //}

        // Update end date for all print lines to be the latest mail date for net new quotes and renewals
    //if(bundleQuoteLine.ZVP_Quote_Line_Type__c === utils.CONSTANTS.AMENDMENT.NEW || bundleQuoteLine.ZVP_Quote_Line_Type__c === utils.CONSTANTS.AMENDMENT.RENEWAL) {
        if(latestDate) {
            printQuoteLines.forEach(function(quoteLine) {
                quoteLine.SBQQ__EndDate__c = latestDate.format('YYYY-MM-DD');
                quoteLine.ZVP_EndDateFromDistribution__c = latestDate.format('YYYY-MM-DD');
            });
        } else {
            // no dist selected, ensure ZVP_EndDateFromDistribution__c is null
            printQuoteLines.forEach(function(quoteLine) {
              quoteLine.SBQQ__EndDate__c = null;
              quoteLine.ZVP_EndDateFromDistribution__c = null;
            });
        }
    //}

        return {
            bundleQuoteLineId: bundleQuoteLine.Id,
            ntaSelectionsToUpsert: ntaSelectionsToUpsert,
            upsertIds: upsertIds,
            quoteLinesToUpdate: quoteLinesToUpdate,
            skipQuoteLineUpdates: skipQuoteLineUpdates,
            pushQueueUpdate: pushQueueUpdate,
        };
    },

    /**
     * Validate if a save is allowed based on the changes the user is making and the point in the lifecycle of the quote/contract
     *
     * @param data = { quoteStatusesAllowDateChange: string[], isFromQuote: boolean, quoteStatus?: string, originalQuoteLines: quoteLine[] }
     * @param savePayload = output from helper.prepareSavePayload()
     * @returns boolean true if save is allowed
     */
    checkIfSaveAllowed: function(data, savePayload) {
        utils.log('checkIfSaveAllowed(data, savePayload)', data, savePayload);
        data.quoteStatusesAllowDateChange = data.quoteStatusesAllowDateChange || ['Draft']; // obtained from Valpak_NTA_Distribution__c custom setting
        // I need to know:
        // if we are on the quote or contract
        // if we are on quote, what is the quote status
        // what were the original QL dates and what are the new QL dates

        var saveAllowed = true;
        var hasDateChange = false;
        var quoteStatusAllowsChange = data.quoteStatusesAllowDateChange.some(function(status) { return data.quoteStatus.toLowerCase().trim() === status.toLowerCase().trim(); });

        hasDateChange = data.originalQuoteLines.some(function(quoteLine) {
            var quoteLineToUpdate = savePayload.quoteLinesToUpdate.find(function(quoteLineToUpdate) { return quoteLine.Id === quoteLineToUpdate.Id });
            if(quoteLineToUpdate) {
                return (
                    (quoteLineToUpdate.SBQQ__StartDate__c && quoteLine.SBQQ__StartDate__c !== quoteLineToUpdate.SBQQ__StartDate__c) ||
                    (quoteLineToUpdate.SBQQ__EndDate__c && quoteLine.SBQQ__EndDate__c !== quoteLineToUpdate.SBQQ__EndDate__c)
                );

            }
            return false;
        });


        saveAllowed = !hasDateChange || (data.isFromQuote && quoteStatusAllowsChange);
        utils.log('hasDateChange', hasDateChange);
        utils.log('saveAllowed', saveAllowed);
        return saveAllowed;
    },

    saveChanges: function(component, payload) {
        return new Promise($A.getCallback(function (resolve, reject) {
           // Get jobs from controller
           var action = component.get("c.saveNTASelections");

            action.setParams({
                ntaSelectionsToUpsertJson:  JSON.stringify(payload.ntaSelectionsToUpsert),
                upsertIds: payload.upsertIds,
                bundleQuoteLineId: payload.bundleQuoteLineId,
                quoteLinesToUpdateJson: JSON.stringify(payload.quoteLinesToUpdate),
                skipQuoteLineUpdates: payload.skipQuoteLineUpdates,
                pushQueueUpdate: payload.pushQueueUpdate,
            });

           action.setCallback(this, function(results) {
               utils.log('saveChanges() results', results);
               if(results.getState() === 'SUCCESS') {
                   utils.log('results:', results.getReturnValue());
                   resolve(results.getReturnValue());
               } else if (results.getState() === 'ERROR') {
                   utils.log('saveChanges() ERROR', results.getError());
                   $A.log("Errors", results.getError());
                   reject(results.getError());
               }
           });

           $A.enqueueAction(action);
       }))
    },

    getJobIdsFromSelectedNTAs: function(selectedNTAs, type) {
        type = type || 'outbound';
        selectedNTAs = selectedNTAs || {outbound: {}}
        var selectedJobIds = [];
        Object
        .keys(selectedNTAs[type])
        .forEach(function(key) {
            selectedJobIds = _.union(
                selectedJobIds,
                selectedNTAs.outbound[key].selectedNTAData.map(function(ntSelection) { return ntSelection.job.Id})
            );
        });
        return selectedJobIds;
    },

    getRedirectUrlEv: function(quoteId, sObjectName, recordId) {
        var urlEvent;
        if(sObjectName && recordId) {
            urlEvent = $A.get("e.force:navigateToSObject");
            urlEvent.setParams({ recordId: recordId });
        } else {
            urlEvent = $A.get("e.force:navigateToURL");
            urlEvent.setParams({ url: '/apex/sbqq__sb?id=' + quoteId });
        }
        return urlEvent;
    }
});