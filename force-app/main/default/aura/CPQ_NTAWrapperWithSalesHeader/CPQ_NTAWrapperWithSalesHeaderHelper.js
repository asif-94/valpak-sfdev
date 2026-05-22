/**
 * Created by austinturner on 2/23/18.
 */
({
    callApex: function(component, methodName, params) {
        return new Promise($A.getCallback(function (resolve, reject) {
           var action = component.get(methodName);

            if(params) {
                action.setParams(params);
            }

           action.setCallback(this, function(results) {
               utils.log(methodName + ' results', results);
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

    /**
     * DATA:
     *
     * salesLineHeader
     * sObjectName
     * bulkQuoteLine
     * supplementsQuoteLine
     * mailingPeriods
     * localQuoteLine
     * outboundQuoteLine
     *
     * @param component
     * @param data
     */
    initializeQuery: function(component, data) {
        var helper = this;

        var currentVerSelected = component.get('v.activeVersion');
        utils.log('currentVerSelected', currentVerSelected);
        

        var salesLineHeader = data.salesLineHeader;
        var sObjectName = data.sObjectName;
        var bundleQuoteLine = data.bundleQuoteLine;
        var localQuoteLine = data.localQuoteLine;
        var outboundQuoteLine = data.outboundQuoteLine;
        var bulkQuoteLine = data.bulkQuoteLine;
        var supplementsQuoteLine = data.supplementsQuoteLine;
        var mailingPeriods = data.mailingPeriods;
        var sourceaction = data.sourceaction;

        utils.log('sourceaction', sourceaction);

        // Ensure version nubmers are reset - required if multi-client requires re-init
        component.set('v.currVersionKey', 1);
        component.set('v.currVersionIdx', 1);

        Promise.all([
            helper.callApex(component, 'c.getDistVersionsFromSalesLineHeader', {salesLineHeaderId: salesLineHeader.Id, sObjectName: sObjectName}),
            helper.callApex(component, 'c.getNtaSelectionsFromSalesLineHeader', {salesLineHeaderId: salesLineHeader.Id, sObjectName: sObjectName}),
            helper.callApex(component, 'c.getNtaOwnershipOptions', {salesLineHeaderId: salesLineHeader.Id, currentQuoteLineId: bundleQuoteLine.Id}),
        ])
            .then(function(results) {
                component.set('v.multiClientOptions', results[2]);
                // ensure that version has proper bulk and supplements initialized if exactly one version
                if(results[0].length === 1 && bulkQuoteLine && supplementsQuoteLine) {
                    results[0][0].ZVP_Bulk_Quantity__c = bulkQuoteLine.ZVP_Print_Quantity__c || 0;
                    results[0][0].ZVP_Supplements_Quantity__c = supplementsQuoteLine.ZVP_Print_Quantity__c || 0;
                }
                // Init version in memory if no version exists
                if(results[0].length === 0) {
                    results[0].push(helper.initVersion(component, bulkQuoteLine, supplementsQuoteLine));
                }
                // Wrap version
                var versions = results[0].map(function(version) { return helper.getVersionWrapper(component, version) });
                utils.log('activeVersion', component.get('v.activeVersion'));
                if(versions.length > 0) {
                    versions[0].selected = true;
                    component.set('v.activeVersion', versions[0]);
                }

            
                component.set('v.currVersionKey', helper.getInitCurrVersionKey(versions));
                var existingNtaSelections = results[1];

                // Assign Client as NTA Ownership for all NTAs already Selected
                var bundleAccountId = bundleQuoteLine.SBQQ__Quote__r.SBQQ__Account__c;
                if ( sourceaction === 'slhChanged' || sourceaction === 'multiClientEnabled' ||
                    sourceaction === 'resetMultiClient'){
                    existingNtaSelections.forEach(function(nta) {
                        if ( nta.ZVP_NTA_Ownership__c === undefined){
                            nta.ZVP_NTA_Ownership__c = bundleAccountId;
                        }
                        if ( ! nta.ZVP_NTA_Ownership__c.includes(bundleAccountId)){
                            nta.ZVP_NTA_Ownership__c +=  ';' + bundleAccountId;
                        }
                    });
                }
                // Split NTA selections by dist type (local/outbound)
                var splitSelections = _.partition(existingNtaSelections, function(ntaSelection) { return ntaSelection.ZVP_Distribution_Type__c === utils.CONSTANTS.LOCAL; });
                var localSelectedNtas = splitSelections[0] || [];
                var outboundSelectedNtas = splitSelections[1] || [];


                var selectedJobIds = _.union(
                    localSelectedNtas
                        .filter(function(selection) { return selection.ZVP_JobNTA__r ? true : false })
                        .map(function(selection) { return selection.ZVP_JobNTA__r.ZVP_Job__c })
                );

                var franchiseAccountIds = _.union(
                    outboundSelectedNtas
                        .filter(function(selection) { return selection.ZVP_JobNTA__r && selection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c ? true : false })
                        .map(function(selection) { return selection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c })
                );

                utils.log('versions', versions);
                utils.log('selectedJobIds', selectedJobIds);
                utils.log('franchiseAccountIds', franchiseAccountIds);
                utils.log('multiClientOptions', results[2]);

                /** Query versions, nta selections, local jobs, outbound jobs (if any are already selected) */
                Promise.all([
                    helper.callApex(component, 'c.getJobNTAsForSLH', {selectedJobIds: selectedJobIds, franchiseId: salesLineHeader.ZVP_Franchise__c}),
                    helper.callApex(component, 'c.getJobNTAsForMarket', {selectedJobIds: selectedJobIds, franchiseAccountIds: franchiseAccountIds, outboundQuoteLine: outboundQuoteLine}),
                ])
                    .then(function(results) {

                        var localMarkets = helper.transformJobsToMarkets(results[0], mailingPeriods);
                        var outboundMarkets = helper.combineSelectedMarketWithNewMarket(
                            component.get('v.selectedNTAs'),
                            component.get('v.outboundMarkets'),
                            helper.transformJobsToMarkets(results[1], mailingPeriods)
                        );

                        if(localQuoteLine) {
                            localMarkets = helper.filterJobsOutsideDateRange(localMarkets, localQuoteLine, component.get('v.restrictNumDays'));
                        }

                        if(outboundQuoteLine) {
                            outboundMarkets = helper.filterJobsOutsideDateRange(outboundMarkets, outboundQuoteLine, component.get('v.restrictNumDays'));
                            component.set('v.hasOutbound', true);
                            component.set('v.outboundEditable', true);
                        } else {
                            // See if any outbound records exists (from other quotes on multi-client)
                            if(existingNtaSelections.some(function(ntaSelection) { return ntaSelection.ZVP_Distribution_Type__c === utils.CONSTANTS.OUTBOUND; })) {
                                component.set('v.hasOutbound', true);
                                component.set('v.outboundEditable', false);
                            }
                        }

                        var selectedNTAsByVersion = {};
                        var isFirstIteration = true;
                        var versionHasId = versions[0].record.Id ? true : false;

                        versions.forEach(function(version) {
                            var initNtaSelections = { local: {}, outbound: {} };
                            // Get NTAs that belong to each version
                            // If the version is not in the DB all selections will be added to it
                            // IF the nta selection does not have a version, it will be added to the first version
                            var tempLocalSelectedNtas = localSelectedNtas.filter(function(ntaSelection) {
                                return ntaSelection.ZVP_Distribution_Version__c === version.record.Id || (isFirstIteration && (!versionHasId || ntaSelection.ZVP_Distribution_Version__c === null))
                            });
                            var tempOutboundSelectedNtas = outboundSelectedNtas.filter(function(ntaSelection) {
                                return ntaSelection.ZVP_Distribution_Version__c === version.record.Id || (isFirstIteration && (!versionHasId || ntaSelection.ZVP_Distribution_Version__c === null))
                            });
                            initNtaSelections = helper.prepareInitNtaSelection(tempLocalSelectedNtas, 'local', initNtaSelections);
                            initNtaSelections = helper.prepareInitNtaSelection(tempOutboundSelectedNtas, 'outbound', initNtaSelections);
                            initNtaSelections = helper.setProperCycleOnInitiallySelectedNtas(initNtaSelections, mailingPeriods);

                            version.localQty = tempLocalSelectedNtas.length;
                            version.outboundQty = tempOutboundSelectedNtas.length;

                            selectedNTAsByVersion[version.key] = initNtaSelections;
                            helper.setVersionQuantities(version, initNtaSelections);

                            utils.log('initNtaSelections for version ' + version.key, initNtaSelections);
                            isFirstIteration  = false;
                        });

                        var quantities = component.get('v.quantities');
                        helper.setQuantitesFromVersions(versions, quantities);

                        helper.setExistingSelectedNtas(component, versions, selectedNTAsByVersion);
                        helper.setSelectedNTAsForActiveVersion(component, selectedNTAsByVersion);
                         // If Curr Version Selected, assign that back to select

                    /*
                    if ( currentVerSelected != null){
                    var versions = component.get('v.versions');
                        if(versions.length > 0 ){
                            var i;
                            for (i = 0; i < versions.length; i++) {
                                versions[i].selected = false;
                                //if (versions[i].record.ZVP_Pending_Short_Name__c = currentVerSelected.record.ZVP_Pending_Short_Name__c){
                                    versions[i].selected = true;
                                    component.set('v.activeVersion', versions[i]);
                                
                                //}
                                utils.log('version loop', versions[i]);
                            } // For All Versions
                        }
                        utils.log('versions', versions);
                       // component.set('v.versions', versions);
                    } 
                    */  

                        component.set('v.selectedNTAsByVersion', selectedNTAsByVersion);
                        component.set('v.versions', versions);
                        component.set('v.localMarkets', localMarkets);
                        component.set('v.outboundMarkets', outboundMarkets);
                        component.set('v.quantities', quantities);

                        // TODO: figure out where this method should live (here or per version?)
                        helper.updateAfterNTASelectionChange(component);

                        component.set('v.isLoaded', true);
                        component.set('v.loading', false);

                    })
                    .catch(function(err) {
                        utils.error(err);
                        component.set('v.errorMessage', 'There was an error loading the markets and jobs available');
                        component.set('v.loading', false);
                    })

            })
            .catch(function(err) {
                utils.error(err);
                component.set('v.errorMessage', 'There was an error loading the existing distribution data, please contact a Valpak Administrator.');
                component.set('v.loading', false);
            })

    },

    generateMultiClientShortName: function(bundleQuoteLine) {
        var formattedDate = moment(bundleQuoteLine.SBQQ__StartDate__c, 'YYYY-MM-DD').format('MMMM-YYYY');
        return bundleQuoteLine.ZVP_Account_Name__c + ' - ' + formattedDate;
    },

    accessedFromContract: function(component) {
        var sObjectName = component.get('v.sObjectName', 'SBQQ__Quote__c').toLowerCase();
        var recordId = component.get('v.recordId');
        return _.isString(sObjectName) && sObjectName.includes('contract') && recordId ? true : false;
    },

    /**
     * Create an object that stores all the initially selected NTAs
     * This will be used when saving to figure out what has been deleted
     * OUTPUT: {
     *     versionKey: {
     *         version: ZVP_Distribution_Version__c,
     *         local: {
     *              jobNtaId: true,
     *              jobNtaId: true
     *         },
     *         outbound: {
     *             jobNtaId: true
     *         }
     *     }
     * }
     * @param component
     * @param selectedNTAsByVersion
     */
    setExistingSelectedNtas: function(component, versions, selectedNTAsByVersion) {
        var existingSelectedNtas = {};

        Object.keys(selectedNTAsByVersion).forEach(function(versionKey) {
            var version = versions.find(function(versionWrapper) {
                return versionWrapper.key === Number(versionKey) && versionWrapper.record.Id !== null;
            });
            // If the version does not have a record Id, it has no nta selections
            if(version) {
                var initSelectedNtas = {
                    version: version.record,
                    local: {},
                    outbound: {},
                };
                var selectedNtas = selectedNTAsByVersion[versionKey];

                Object.keys(selectedNtas.local).forEach(function (marketKey) {
                    selectedNtas.local[marketKey].selectedNTAs.forEach(function(jobNtaId) {
                        initSelectedNtas.local[jobNtaId] = true;
                    });
                });

                Object.keys(selectedNtas.outbound).forEach(function (marketKey) {
                    selectedNtas.outbound[marketKey].selectedNTAs.forEach(function(jobNtaId) {
                        initSelectedNtas.outbound[jobNtaId] = true;
                    });
                });

                existingSelectedNtas[version.key] = initSelectedNtas;
            }
        });
        utils.log('existingSelectedNtas', existingSelectedNtas);
        component.set('v.existingSelectedNtas', existingSelectedNtas);
    },

    setSelectedNTAsForActiveVersion: function(component, selectedNTAsByVersion) {
        var activeVersion = component.get('v.activeVersion');
        if(activeVersion) {
            var selectedNTAs = selectedNTAsByVersion[activeVersion.key];
            utils.log('Setting selectedNTAs', selectedNTAs);
            component.set('v.selectedNTAs', selectedNTAs);
        }
    },

    /**
     * Create new version instance
     * If bulkQuoteLine/supplementsQuoteLine are provided, then their full actual quantity will be initially used
     * @param component
     * @param bulkQuoteLine
     * @param supplementsQuoteLine
     * @returns {{ZVP_Short_Name__c: string, ZVP_Sales_Line_Header__c: *, ZVP_Sales_Line_Header__r: *, ZVP_Pending_Add__c: boolean, ZVP_Supplements_Quantity__c: number, Id: null, ZVP_Bulk_Quantity__c: number, Name: null, ZVP_Pending_Delete__c: boolean}}
     */
    initVersion: function(component, bulkQuoteLine, supplementsQuoteLine) {
        var salesLineHeader = component.get('v.salesLineHeader');
        return {
            Id: null,
            Name: null,
            ZVP_Sales_Line_Header__c: salesLineHeader.Id,
            ZVP_Pending_Short_Name__c: 'V' + component.get('v.currVersionKey'),
            ZVP_Sales_Line_Header__r: salesLineHeader,
            ZVP_Pending_Add__c: false,
            ZVP_Pending_Delete__c: false,
            // NOTE: this is using print quantity, not print dist quantity - if these quote lines are provided, it is assumed to be first version
            ZVP_Bulk_Quantity__c: (bulkQuoteLine ? bulkQuoteLine.ZVP_Print_Quantity__c : 0) || 0,
            ZVP_Supplements_Quantity__c: (supplementsQuoteLine ? supplementsQuoteLine.ZVP_Print_Quantity__c : 0) || 0,
            ZVP_Pending_Bulk_Quantity__c: (bulkQuoteLine ? bulkQuoteLine.ZVP_Print_Quantity__c : 0) || 0,
            ZVP_Pending_Supplements_Quantity__c: (supplementsQuoteLine ? supplementsQuoteLine.ZVP_Print_Quantity__c : 0) || 0,
        };
    },

    getVersionWrapper: function(component, version, selected) {
        selected = selected || false;
        var accessedFromContract = this.accessedFromContract(component);
        var currVersionKey = component.get('v.currVersionKey') || 1;
        var currVersionIdx = component.get('v.currVersionIdx') || 1;
        component.set('v.currVersionKey', currVersionKey + 1);
        component.set('v.currVersionIdx', currVersionIdx + 1);
        var status = version.Id ? utils.CONSTANTS.VERSION_STATUS.EXISTING : utils.CONSTANTS.VERSION_STATUS.NEW;
        // If version is marked as deleted, start state as pending delete
        if(version.ZVP_Pending_Delete__c) {
            status = utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE;
        }
        var bulkQty = 0;
        var supplementsQty = 0;
        if(accessedFromContract) {

        }
        return {
            key: currVersionIdx,
            mode: 'view', // 'view' | 'edit' | 'delete'
            status: status,
            record: version,
            name: accessedFromContract ? version.ZVP_Short_Name__c : version.ZVP_Pending_Short_Name__c || version.ZVP_Short_Name__c,
            localQty: 0,
            outboundQty: 0,
            bulkQty: (accessedFromContract ? version.ZVP_Bulk_Quantity__c : version.ZVP_Pending_Bulk_Quantity__c) || 0,
            supplementsQty: (accessedFromContract ? version.ZVP_Supplements_Quantity__c : version.ZVP_Pending_Supplements_Quantity__c) || 0,
            selected: selected,
        };
    },

    getInitCurrVersionKey: function(versions) {
        var regexSysGenerated = /^v{0}.+[0-9]+$/i;
        var regexNum = /[0-9]+$/;
        // Get array of all the numbers from the system
        var systemVerNumbers = versions.filter(function(version) {
            return regexSysGenerated.test(version.name)
        }).map(function(version) {
            return Number(version.name.match(regexNum)[0])
        });
        if(systemVerNumbers.length > 0) {
            return Math.max.apply(null, systemVerNumbers) + 1;
        } else {
            return versions.length + 1;
        }
    },

    setVersionQuantities: function(version, selectedNTAs) {
        version.localQty = Object.keys(selectedNTAs.local).reduce(function(qty, key) {
            return selectedNTAs.local[key].selectedNTAData.reduce(function(aggregateQty, nta) {
                var currQty = (nta.jobNta.ZVP_NTA_Qty__c || 0) * (nta.isDoubleInsert ? 2 : 1);
                return aggregateQty + currQty
            }, qty);
        }, 0);
        version.outboundQty = Object.keys(selectedNTAs.outbound).reduce(function(qty, key) {
            return selectedNTAs.outbound[key].selectedNTAData.reduce(function(aggregateQty, nta) {
                var currQty = (nta.jobNta.ZVP_NTA_Qty__c || 0) * (nta.isDoubleInsert ? 2 : 1);
                return aggregateQty + currQty
            }, qty);
        }, 0);
        return version;
    },

    setQuantitesFromVersions: function(versions, quantities) {
        versions = versions.filter(function(version) { return version.status !== utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE});
        quantities.bulkQuantitySelected = utils.sumByField(versions, 'bulkQty');
        quantities.supplementsQuantitySelected = utils.sumByField(versions, 'supplementsQty');
        this.updateQuantityClasses(quantities);
        return quantities;
    },

    initSettingsFromNtaDistCustomSettings: function(component) {
        this.callApex(component, 'c.getNtaDistCustomSettings')
        .then(function(distCustomSettings) {
            utils.SHOW_LOG = distCustomSettings.ZVP_NTA_Distribution_Debug_Logging__c;
            utils.logInit();
            var quoteStatusesAllowDateChange = (distCustomSettings.ZVP_Quote_Statuses_Allow_Date_Change__c || '').split('\n');
            utils.log('distCustomSettings', distCustomSettings);
            utils.log('quoteStatusesAllowDateChange', quoteStatusesAllowDateChange);
            component.set('v.quoteStatusesAllowDateChange', quoteStatusesAllowDateChange);
            component.set('v.EnableMultiClientFeature', distCustomSettings.ZVP_Enable_Multi_Client_Feature__c);
            
        })
        .catch(function(err) {})
    },

    /**
     * If versions is null or an empty array, then
     * either quoteLineId or salesLineHeaderId must be provided as input
     * in order to find the franchiseId
     */
    getFranchiseId: function(component, versions, quoteLineId, salesLineHeaderId) {
        if(!Array.isArray(versions) || versions.length === 0) {
            return this.callApex(component, 'c.getDistVersionsFromSalesLineHeader', {quoteLineId: quoteLineId, salesLineHeaderId: salesLineHeaderId});
        } else {
            return Promise.resolve(versions[0].ZVP_Sales_Line_Header__r.ZVP_Primary_Franchise__c);
        }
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
        type = type.toLowerCase() === 'outbound' ? 'outbound' : 'local';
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
            // NTA ownership selected account Ids - only applies to multi-client
            var ntaOwnership = (jobNtaSelection.ZVP_NTA_Ownership__c || '').split(';');
            if(ntaOwnership.length === 0) {
                ntaOwnership = [''];
            }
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
                isDoubleInsert: jobNtaSelection.ZVP_Double_Insert__c, // indicate if double insert is selected
                ntaOwnership: ntaOwnership,
            });
            return output;
        }, initData);
        utils.log('init ntaSelections', ntaSelections);
        return ntaSelections;
    },

    getNTAByMarketFromFranchiseIds: function(component, franchiseAccountIds, selectedJobIds, mailingPeriods) {
        var _self = this;
        return new Promise($A.getCallback(function (resolve, reject) {

            var jobsPromise = new Promise(function (resolve, reject) {
                var outboundQuoteLine = component.get('v.outboundQuoteLine');
                // Get jobs from controller
                var action = component.get("c.getJobNTAsForMarket");

                action.setParams({
                    franchiseAccountIds: franchiseAccountIds || [],
                    selectedJobIds: selectedJobIds || [],
                    outboundQuoteLine: outboundQuoteLine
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
        // Cycle on initial selections does not have
        Object.keys(initNtaSelections.local).forEach(setCorrectCycle('local'));
        Object.keys(initNtaSelections.outbound).forEach(setCorrectCycle('outbound'));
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
        var localQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', function(item) { return item.ZVP_Distribution_Type__c === utils.CONSTANTS.LOCAL; });
        var outboundQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', function(item) { return item.ZVP_Distribution_Type__c === utils.CONSTANTS.OUTBOUND; });
        var bulkQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', function(item) { return item.ZVP_Distribution_Type__c === utils.CONSTANTS.BULK; });
        var supplementsQuantity = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', function(item) { return item.ZVP_Distribution_Type__c === utils.CONSTANTS.SUPPLEMENTS; });

        var quantities = {
            localQuantity: localQuantity,
            localQuantitySelected: 0, // set later
            localQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,
            outboundQuantity: outboundQuantity,
            outboundQuantitySelected: 0, // set later
            outboundQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,
            bulkQuantity: bulkQuantity,
            bulkQuantitySelected: bulkQuantity,
            bulkQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,
            supplementsQuantity: supplementsQuantity,
            supplementsQuantitySelected: supplementsQuantity,
            supplementsQuantitySelectedClass: utils.CONSTANTS.QTY.INIT,
        };
        utils.log('quantities', quantities);
        return quantities;
    },
    getSelectedQuantities: function(selectedNTADataArr) {
        return selectedNTADataArr.reduce(function(quantity, selectedNTAData) {
             return selectedNTAData.reduce(function (acc, nta) {
                 var currQty = (nta.jobNta.ZVP_NTA_Qty__c || 0) * (nta.isDoubleInsert ? 2 : 1);
                 return acc + currQty;
             }, quantity);
        }, 0);
    },
    updateQuantityClasses: function(quantities) {
        if(quantities.localQuantitySelected < quantities.localQuantity) {
            quantities.localQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.localQuantitySelected > quantities.localQuantity) {
            quantities.localQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.localQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }
        if(quantities.outboundQuantitySelected < quantities.outboundQuantity ) {
            quantities.outboundQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.outboundQuantitySelected > quantities.outboundQuantity ) {
            quantities.outboundQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.outboundQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }
        if(quantities.bulkQuantitySelected < quantities.bulkQuantity ) {
            quantities.bulkQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.bulkQuantitySelected > quantities.bulkQuantity ) {
            quantities.bulkQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.bulkQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }
        if(quantities.supplementsQuantitySelected < quantities.supplementsQuantity ) {
            quantities.supplementsQuantitySelectedClass = utils.CONSTANTS.QTY.UNDER;
        } else if(quantities.supplementsQuantitySelected > quantities.supplementsQuantity ) {
            quantities.supplementsQuantitySelectedClass = utils.CONSTANTS.QTY.OVER;
        } else {
            quantities.supplementsQuantitySelectedClass = utils.CONSTANTS.QTY.MATCH;
        }
    },
    getEarliestSelectedJob: function(selectedNTAsByVersion) {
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
        Object.keys(selectedNTAsByVersion).forEach(function(versionKey) {
            var selectedNTAs = selectedNTAsByVersion[versionKey];
            if(_.isObject(selectedNTAs.local) && Object.keys(selectedNTAs.local).length > 0) {
                checkDates(selectedNTAs.local);
            }
            if(_.isObject(selectedNTAs.outbound) && Object.keys(selectedNTAs.outbound).length > 0) {
                checkDates(selectedNTAs.outbound);
            }
        });
        return output;
    },
    getLatestSelectedJob: function(selectedNTAsByVersion) {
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
        Object.keys(selectedNTAsByVersion).forEach(function(versionKey) {
            var selectedNTAs = selectedNTAsByVersion[versionKey];
            if(_.isObject(selectedNTAs.local) && Object.keys(selectedNTAs.local).length > 0) {
                checkDates(selectedNTAs.local);
            }
            if(_.isObject(selectedNTAs.outbound) && Object.keys(selectedNTAs.outbound).length > 0) {
                checkDates(selectedNTAs.outbound);
            }
        });
        return output;
    },

    // flattens all local and outbound lines from all versions - used for any calculations where all items should be considered
    combineAllVersionNtas: function(selectedNTAsByVersion, versionIdsToIgnore) {
        versionIdsToIgnore = versionIdsToIgnore || [];
        var output = {
            localSelectedNtaData: [],
            outboundSelectedNtaData: [],
        }
        Object.keys(selectedNTAsByVersion).forEach(function(versionKey) {
            if(!versionIdsToIgnore.includes(versionKey)) {
                Object.keys(selectedNTAsByVersion[versionKey].local).forEach(function(marketKey) {
                    output.localSelectedNtaData.push(selectedNTAsByVersion[versionKey].local[marketKey].selectedNTAData);
                });
            }
        });
        Object.keys(selectedNTAsByVersion).forEach(function(versionKey) {
            if(!versionIdsToIgnore.includes(versionKey)) {
                Object.keys(selectedNTAsByVersion[versionKey].outbound).forEach(function(marketKey) {
                    output.outboundSelectedNtaData.push(selectedNTAsByVersion[versionKey].outbound[marketKey].selectedNTAData);
                });
            }
        });
        return output;
    },

    disableButton: function(component, btnId) {
        let button = component.find(btnId);
        button.set('v.disabled',true);
    },
    enableButton: function(component, btnId) {
        let button = component.find(btnId);
        button.set('v.disabled',false);
    },
    updateAfterNTASelectionChange: function(component, isDoubleInsertChange) {
        var _self = this;

        var selectedNTAs = component.get('v.selectedNTAs'); // only for current version
        var selectedNTAsByVersion = component.get('v.selectedNTAsByVersion'); // all versions
        // get version Ids that are pending delete, the quantity for these keys will be ignored
        var versionIdsToIgnore = component.get('v.versions').filter(function(version) { return version.status === utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE}).map(function(version) {return String(version.key); });
        var selectedNtaDataArrays = _self.combineAllVersionNtas(selectedNTAsByVersion, versionIdsToIgnore);

        var quantities = component.get('v.quantities');
        quantities.localQuantitySelected = _self.getSelectedQuantities(selectedNtaDataArrays.localSelectedNtaData);
        quantities.outboundQuantitySelected = _self.getSelectedQuantities(selectedNtaDataArrays.outboundSelectedNtaData);
        _self.updateQuantityClasses(quantities);
        component.set('v.quantities', quantities);

        var versions = component.get('v.versions');
        var activeVersion = component.get('v.activeVersion');
        activeVersion = _self.setVersionQuantities(activeVersion, selectedNTAs);
        component.set('v.versions', versions);

        /**
         * For double insert, we only need to update quantities, and not worry about any other job changes
         */
        if(!isDoubleInsertChange) {
            component.set('v.earliestSelectedJob', _self.getEarliestSelectedJob(selectedNTAsByVersion));
            component.set('v.latestSelectedJob', _self.getLatestSelectedJob(selectedNTAsByVersion));
            var outboundJobs = [];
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
            component.set('v.outboundJobs', outboundJobs);
            component.set('v.outboundJobsSorted', _.orderBy(outboundJobs, ['ZVP_Franchise_Display_Name__c'], ['asc']));
        }
    },

    combineSelectedMarketWithNewMarket: function(selectedNTAs, markets, returnObj) {
        selectedNTAs = selectedNTAs || {};
        returnObj = returnObj || {};
        markets = markets || {};

        var outboundNTAs = selectedNTAs.outbound || {};

        returnObj = Object.keys(markets).reduce(function(output, key) {
            if(outboundNTAs[key] && (outboundNTAs[key].selectedNTAs || []).length > 0) {
                output[key] = markets[key];
            }
            return returnObj;
        }, returnObj);
        return returnObj;
    },
    
    getJobIdsFromSelectedNTAs: function(selectedNTAs) {
        selectedNTAs = selectedNTAs || {outbound: {}}
        var selectedJobIds = [];
        Object
        .keys(selectedNTAs.outbound)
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
    },
    go_next_Bundle: function(component, event, helper) {

        var distlink = '';
        var isClassicUi = component.get('v.isClassicUi');

        //var Quote = component.get('v.quote');
        var bundleQuoteLine = component.get('v.bundleQuoteLine');
        var recordId = component.get('v.recordId');

            var action = component.get('c.getNextQuoteLineSLH');

            action.setParams({
                'recordId': recordId,
                'sObjectName': component.get('v.sObjectName'),
                'bundleQuoteLine': bundleQuoteLine
            });
    
            action.setCallback(this, function(results) {
            if (results.getState() === 'SUCCESS') {
                var NextquoteLine =  results.getReturnValue();
                console.log('NextquoteLine Dt:' + JSON.stringify(NextquoteLine.SBQQ__StartDate__c));
            if ( NextquoteLine.Id === undefined){
                component.set('v.DisableNextButton',true);
                alert('You are on Last Bundle.' ); 
                return;
            }
            if(isClassicUi) {
                distlink += '/apex/CPQ_NTAWrapper?'; // visualforce page that wraps lightning component
            } else {
                    //distlink += '/one/one.app#/n/Distribution_Selection?';
                    distlink += '/lightning/n/Distribution_Selection?';
            }

                distlink += 'c__quoteId=' + NextquoteLine.SBQQ__Quote__c;
                distlink += '&c__quoteLineId=' + NextquoteLine.Id;
                distlink += '&c__salesLineHeaderId=' + NextquoteLine.ZVP_Sales_Line_Header__c;
                distlink += '&c__sObjectName=' +  component.get('v.sObjectName') ;
                distlink += '&c__recordId=' + recordId;
                distlink += '&c__selectionType=' + utils.CONSTANTS.TYPE.UPDATE;
                distlink += '&c__isClassicUi=' + isClassicUi;
                console.log('distlink:' + distlink);
                //Call this Navigation Twice , so it works with Single Click
                if(isClassicUi) {
                    window.location.replace(distlink);
                } else {
                    
                    component.find("navService").navigate({ 
                        type: "standard__webPage", 
                        attributes: { 
                            url: distlink 
                        } 
                        
                    });
                    component.find("navService").navigate({ 
                        type: "standard__webPage", 
                        attributes: { 
                            url: distlink 
                        } 
                        
                    });

                }

        } else {
            console.log('Next Button ERROR', results.getError());
            $A.log('Errors', results.getError());
            component.set('v.DisableNextButton',true);
            alert('You are on Last Bundle.' ); 
        }
    });

    $A.enqueueAction(action);

    }
});