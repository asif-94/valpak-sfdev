/**
 * Created by austinturner on 2/26/18.
 */
({
    buildSelectedNtaData: function(tableData) {
        var selectedNtaData = {
            selectedMarkets: [],
            selectedMarketsQty: 0,

            selectedJobs: [],
            selectedJobsQty: 0,

            selectedNTAs: [],
            selectedNTAsQty: 0,
            NTAQuantity: 0,
        };
        tableData.forEach(function(market) {
            market.children
               .filter(function(job) {return job.selected})
               .forEach(function(job) {
                   selectedNtaData.selectedMarkets.push(market);
                   selectedNtaData.selectedJobs.push(job);
                   selectedNtaData.selectedNTAs = selectedNtaData.selectedNTAs.concat(job.children.filter(function(nta) {return nta.selected}));
            });
        });
        // update NTA quantities
        selectedNtaData.selectedMarketsQty = selectedNtaData.selectedMarkets.length;
        selectedNtaData.selectedJobsQty = selectedNtaData.selectedJobs.length;
        selectedNtaData.selectedNTAsQty = selectedNtaData.selectedNTAs.length;
        selectedNtaData.NTAQuantity = selectedNtaData.selectedNTAs.reduce(function(quantity, nta) {return quantity + (nta.data.ZVP_NTA_Qty__c || 0)}, 0);
        return selectedNtaData;
    },
    
    buildSelectionEventData: function(tableData) { // for event CPQ_EV_NTASelectionChange
        var selectedNtasByMarket = {};
        tableData.forEach(function(market) {
            // init data for current market
            if(!selectedNtasByMarket[market.name]) {
                selectedNtasByMarket[market.name] = {
                    market: {
                        Id: market.data.Id,
                        Name: market.data.Name,
                        ZVP_External_ID__c: market.data.ZVP_External_ID__c,
                        AccountNumber: market.data.AccountNumber,
                        ZVP_Franchise_Display_Name__c: market.data.ZVP_Franchise_Display_Name__c,
                    },
                    selectedNTAs: [],
                    selectedNTAData: [],
                }
            }
            market.children.forEach(function(job) {
                job.children
                .filter(function(nta) { return nta.selected; })
                .forEach(function(nta) {
                    selectedNtasByMarket[market.name].selectedNTAs.push(nta.name);
                    selectedNtasByMarket[market.name].selectedNTAData.push({
                        job: {
                            Id: job.data.Id,
                            ZVP_InhomeDt1__c: job.data.ZVP_InhomeDt1__c,
                            ZVP_MailDate__c: job.data.ZVP_MailDate__c,
                            ZVP_MP_CYCLE__c: job.data.ZVP_MP_CYCLE__c,
                            ZVP_Franchise__c: job.data.ZVP_Franchise__c,
                            cycle: job.data.cycle,
                        },
                        jobNta: {
                            Id: nta.data.Id,
                            Name: nta.data.Name,
                            ZVP_Job__c: nta.data.ZVP_Job__c,
                            ZVP_NTA_Desc__c: nta.data.ZVP_NTA_Desc__c,
                            ZVP_NTA_Qty__c: nta.data.ZVP_NTA_Qty__c,
                            ZVP_NTA__c: nta.data.ZVP_NTA__c,
                        },
                        isDoubleInsert: nta.isDoubleInsert,
                        ntaOwnership: nta.ntaOwnership || [''],
                    });
                });
            });
        });
        return selectedNtasByMarket;
//        {
//            marketId: {
//                market: {},
//                selectedNTAs: [], // string list for easy reference
//                selectedNTAData: [{ // full data
//                    job: {},
//                    jobNta: {},
//                }]
//            }
//        }
    },

    buildMarketTableData: function(markets) {
        var _self = this;
        var isFirst = true;
        return Object.keys(markets).map(function(key) {
           var market = markets[key];
           market.jobs = Array.isArray(market.jobs) ? market.jobs : []; // ensure not null

           var marketData = _.clone(market);
           delete marketData.jobs; // ensure that the data property does not have nested jobs (circular references)

           var output = {
               expanded: isFirst,
               selected: false,
               hasCheckbox: false,
               name: market.Id,
               label: market.ZVP_Franchise_Display_Name__c,
               data: marketData,
               children: market.jobs.map(function(job) {
                   job.Job_NTAs__r = Array.isArray(job.Job_NTAs__r) ? job.Job_NTAs__r : []; // ensure not null
                   var jobData = _.clone(job);
                   delete jobData.Job_NTAs__r; // remove jobs from data to store with node
                   delete jobData.ZVP_Franchise__r.jobs; // remove jobs from data to store with node
                   return {
                       expanded: false,
                       selected: false,
                       childrenSelected: false,
                       hasCheckbox: true,
                       indeterminate: false, // partially selected
                       visible: true,
                       disabled: false,
                       childVisible: true, // true if at least one child is visible
                       name: job.Id,
                       label: job.Name,
                       data: jobData,
                        isClipper: job.ZVP_is_Clipper_Magazine__c,
//                       dateString: _self.getDateString(job.ZVP_MailDate__c),
                       numChildren: job.Job_NTAs__r.length,
                       numChildrenSelected: 0,
                       children: job.Job_NTAs__r.map(function(nta) {
                           return {
                               expanded: false,
                               selected: false,
                               hasCheckbox: true,
                               visible: true,
                               isDeleted: nta.ZVP_Delete_Flag__c,
                               name: nta.Id,
                               label: nta.ZVP_NTA__c + ' - ' + nta.ZVP_NTA_Desc__c,
                               data: nta,
                               isDoubleInsert: false,
                               ntaOwnership: [''],
                               children: [],
                           }
                       }),
                   }
               }),
           };
           isFirst = false;
           return output;
        });
    },

    updateExpanded: function(tableData, id) {
        // look in markets to find which was selected
        var market = tableData.find(function(item) {return item.name == id});
        if(market) {
            market.expanded = !market.expanded;
        } else {
            // look in jobs to find which was selected
            tableData.forEach(function(market) {
                var job = market.children.find(function(item) {return item.name === id});
                if(job) {
                    job.expanded = !job.expanded;
                };
            })

        }
        return tableData;
    },

    // Given selected NTAs, ensure that selections are applied appropriately
    // set on init and each time the getJobNTAs market changes
    initializeSelected: function(tableData, selectedNTAs, expandSelected) {
        var _self = this;
        selectedNTAs = selectedNTAs || {};
        expandSelected = expandSelected || false;
        var isDoubleInsertMap = {};
        var ntaOwnershipMap = {};
        var selectedNTAIds = Object.keys(selectedNTAs).reduce(function(items, key) {
            var selectedMarket = selectedNTAs[key];
            if(selectedMarket && Array.isArray(selectedMarket.selectedNTAs)) {
                items = items.concat(selectedMarket.selectedNTAs);
            }
            selectedMarket.selectedNTAData.forEach(function(selectedNtaData) {
                isDoubleInsertMap[selectedNtaData.jobNta.Id] = selectedNtaData.isDoubleInsert;
                ntaOwnershipMap[selectedNtaData.jobNta.Id] = selectedNtaData.ntaOwnership;
            });
            return items;
        }, []);
        tableData.forEach(function(market) {
            market.children.forEach(function(job) {
                var childSelected = false;
                var deletedNtasToRemove = [];
                job.children.forEach(function(nta, i) {
                    nta.isDoubleInsert = isDoubleInsertMap[nta.data.Id] ? true : false;
                    nta.ntaOwnership = ntaOwnershipMap[nta.data.Id] || [];
                    if(_.includes(selectedNTAIds, nta.data.Id)) {
                        nta.selected = true;
                        childSelected = true;
                    } else {
                        nta.selected = false;
                        if(nta.isDeleted) {
                            // Remove deleted ntas that are not selected
                            // indexes in reverse order to allow deletion without shifting indexes
                            deletedNtasToRemove.unshift(i);
                        }
                    }
                });
                // This list is likely empty
                deletedNtasToRemove.forEach(function(indexToRemove) {
                    job.children.splice(indexToRemove, 1);
                });
                if(childSelected && expandSelected) {
                    market.expanded = true;
                }
            });
        });
        _self.updateJobSelectionBasedOnNTASelection(tableData);
    },

    updateSelected: function(componet, helper, 
                            tableData, newestId, isMultiClient, bundleAccountId ) {
        var _self = this;
        // ensure init
        tableData = tableData || [];
        // helper function to see if value exists in array
        var contains = function(arr, obj) {
            var i = arr.length;
            while (i--) {
                if (arr[i] == obj) { return true; }
            }
            return false;
        }
        // if job is selected/unselected, then toggle all children
        tableData.forEach(function(market) {
            market.children.forEach(function(job) {
                if(job.disabled) { return; } // Don't allow selection change if job is disabled
                if(job.name === newestId && job.children && job.children.length > 0) {
                    // job selected
                    job.selected = !job.selected;
                    // update NTA's to match job selection
                    job.children.forEach(function(nta) {

                        /*
                        // NTA Validate Job Unselect for MC
                        if ( isMultiClient && !job.selected ){
                                if ( nta.ntaOwnership.length > 1 ||
                                    ! nta.ntaOwnership.includes(bundleAccountId)){
                                        helper.show_mc_nta_error(); 
                                        return;
                                    }
                        }
                        */
                        nta.selected = job.selected;

                        if ( isMultiClient && job.selected ){
                            if ( ! nta.ntaOwnership.includes(bundleAccountId)){
                                nta.ntaOwnership.push(bundleAccountId);
                            }
                        }
                    });
                } else {
                    // nta selected
                    job.children.forEach(function(nta) {
                        if(nta.name === newestId) {

                            /*
                            // NTA Validate NTA Unselect for MC
                            if ( isMultiClient && nta.selected ){
                                if ( nta.ntaOwnership.length > 1 ||
                                    ! nta.ntaOwnership.includes(bundleAccountId)){
                                        helper.show_mc_nta_error(); 
                                        return;
                                    }
                            }
                            */
                            nta.selected = !nta.selected;
                            console.log('MC QL Acct:' + bundleAccountId ); 
                            if ( isMultiClient ){
                                if ( ! nta.ntaOwnership.includes(bundleAccountId)){
                                    nta.ntaOwnership.push(bundleAccountId);
                                }

                                console.log('MC NTA Select:' + nta.ntaOwnership );
                            }
                        }
                    });
                }
                /*
                if ( isMultiClient ){
                job.children.forEach(function(nta) {
                    if(nta.selected) {
                        console.log('MC NTA Select:' + nta );
                    }
                    });
                }
                */
            });
        });
        _self.updateJobSelectionBasedOnNTASelection(tableData);

        return tableData;
    },
    /*
    show_mc_nta_error: function(){
    var toastEvent = $A.get("e.force:showToast");
            if(toastEvent) {
                toastEvent.setParams({
                    duration: 1000,
                    type: 'error',
                    mode: 'dismissible',
                    message: 'NTA cannot be de-selected because another Client still has Ownership.',
                });
                toastEvent.fire();
            }
            else {
                window.alert('NTA cannot be de-selected because another Client still has Ownership.');
            }
    },
    */
    updateDoubleInsertSelected: function(tableData, newestId) {
        var _self = this;
        // ensure init
        tableData = tableData || [];
        // Using .some() here to ensure we can stop when we find the correct nta to select
        tableData.forEach(function(market) {
            market.children.some(function(job) {
                if(job.disabled) { return false; } // Don't allow selection change if job is disabled
                var nta = job.children.find(function(nta) { return nta.name === newestId; });
                if(nta) {
                    nta.data.ZVP_Double_Insert__c = !nta.data.ZVP_Double_Insert__c;
                    return true;
                } else {
                    return false;
                }
            });
        });

        return tableData;
    },

    updateJobSelectionBasedOnNTASelection: function(tableData) {
        // ensure that all markets are in the correct state based on children (e.x. select if all children selected, unselect otherwise)
        tableData.forEach(function(market) {
            market.children.forEach(function(job) {
                job.childrenSelected = false;
                job.numChildrenSelected = job.children.filter(function(nta) {return nta.selected}).length;
                if(job.numChildrenSelected > 0) {
                    job.selected = job.numChildrenSelected  === job.children.length;
                    job.childrenSelected = true;
                } else {
                    job.selected = false;
                }
            });
        });
    },

    updateDisabledJobs: function(mailingPeriods, tableData, earliestSelectedJob, latestSelectedJob) {

        var varianceAllowed = -1;
        var earliestAllowedCycle;
        var latestAllowedCycle;
        /*Comment out code Not to Validate Maildate Check here, Use Apex Filter on Deadline     
        // #83861 - don't allow selection if mail date is within 5 days of today
        var selectionCutOff = moment().startOf('day').add(5, 'days');
        */
        if(earliestSelectedJob && earliestSelectedJob.cycle) {
            var earliestCycle = earliestSelectedJob.cycle;
            var latestCycle = latestSelectedJob ? latestSelectedJob.cycle : earliestSelectedJob.cycle;
            // Calculate variance allowed (subtracting 10 to ensure that an additional cycle is not considered
            varianceAllowed = (utils.CONSTANTS.MAX_CYCLES - (latestCycle - earliestCycle) - 10);
            earliestAllowedCycle = earliestCycle - varianceAllowed;
            latestAllowedCycle = latestCycle + varianceAllowed;
            utils.log('Allowed cycles', {
                earliestCycle: earliestCycle,
                latestCycle: latestCycle,
                varianceAllowed: varianceAllowed,
                earliestAllowedCycle: earliestAllowedCycle,
                latestAllowedCycle: latestAllowedCycle,
            });
        }
        tableData.forEach(function(market) {

            // find first selected job and do not allow a job 4 or more cycles to be selected
            var selectedJob = market.children.find(function(job) { return job.childrenSelected; });
            var currentSelectedJobCycle = null;
            if(selectedJob) {
                currentSelectedJobCycle = selectedJob.data.cycle;
            }

            market.children.forEach(function(job) {
                //  Don't allow two jobs in one bundle for the same Franchise (due to multiple Mailings in a Month)

                if(selectedJob && 
                    job.data.Id != selectedJob.data.Id ) {
                      job.disabled = true;
                      return;
                  }

                /*
                // #83862 - don't allow two jobs in one month if more than 4 cycles apart
                if(currentSelectedJobCycle &&
                  ((job.data.cycle >= (currentSelectedJobCycle + 40)) || (job.data.cycle <= (currentSelectedJobCycle - 40)))) {
                    job.disabled = true;
                    return;
                }
                */
                var mailDate = moment(job.data.ZVP_MailDate__c);
                /* Comment out code Not to Validate Maildate Check here, Use Apex Filter on Deadline
                if(mailDate.isValid() && mailDate.isBefore(selectionCutOff)) {
                    job.disabled = true;
                } else 
                */

                console.log('Job Dist Allow:' + job.data.Name + job.data.ZVP_Distribution_Allowed__c  );
                if(mailDate.isValid() && !job.data.ZVP_Distribution_Allowed__c  ) {
                    job.disabled = true;
                } else if(varianceAllowed < 0) {
                    job.disabled = false;
                } else {
                    var currCycle = job.data.cycle;
                    if(currCycle >= earliestAllowedCycle && currCycle <= latestAllowedCycle) {
                        job.disabled = false;
                    } else {
                        job.disabled = true;
                    }
                }
            });
        });
        return tableData;
    },

    /** FILTERS */

    hasSelectedChildren: function(tableData) {
        return tableData.some(function(currTableData) {
            return currTableData.children.some(function(job) {
                return job.numChildrenSelected > 0;
            });
        });
    },

    applyFilters: function(component, expandSelectedOrFirst) {
        var _self = this;

        var tableData = component.get('v.tableData');
        var showSelected = component.get('v.showSelected');
        var mailFromFilter = component.get('v.mailFromFilter');
        var mailToFilter = component.get('v.mailToFilter');
        var jobNtaFilter = component.get('v.jobNtaFilter');
        var hasSelectedChildren = _self.hasSelectedChildren(tableData);

        var visibleTableData = tableData;
        // If initial expandSelectedOrFirst, expand sections as needed
        if(expandSelectedOrFirst) {
            var onlyShowSelected = _self.toggleFirstOrSelected(visibleTableData);
            // If some items are selected, and expandSelectedOrFirst=true, then automatically apply showSelected filter
            if(onlyShowSelected) {
                showSelected = true;
                component.set('v.showSelected', true);
            }
        }

        if(!hasSelectedChildren && showSelected) {
            showSelected = false;
            component.set('v.showSelected', false);
        }

        if(showSelected && hasSelectedChildren) {
            visibleTableData = _self.filterSelected(tableData, showSelected);
        }
        if(mailFromFilter) {
            visibleTableData = _self.filterByMailFromDate(visibleTableData, mailFromFilter);
        }
        if(mailToFilter) {
            visibleTableData = _self.filterByMailToDate(visibleTableData, mailToFilter);
        }
        if(jobNtaFilter) {
            visibleTableData = _self.filterJobNtas(visibleTableData, jobNtaFilter);
        }

        component.set('v.visibleTableData', visibleTableData);
        try {
            if(visibleTableData.length > 0) {
                // If all the markets shown do not have NTAs, show user showNoJobsErrorMsg message
                if(visibleTableData.some(function(item) { return item.children.length !== 0; })) {
                    component.set('v.showNoJobsErrorMsg', false);
                } else {
                    component.set('v.showNoJobsErrorMsg', true);
                }
            } else {
                component.set('v.showNoJobsErrorMsg', false);
            }
        } catch(ex) {
            utils.log('error', ex);
        }
    },
    applyjobNtaEntry: function(component) {


        var tableData = component.get('v.visibleTableData');
        var visibleTableData = tableData;
        var jobNtaEntry = component.get('v.jobNtaEntry');

        if(jobNtaEntry) {
            visibleTableData = this.toggleJobNtas(component, visibleTableData, jobNtaEntry);
            var temp = this.buildSelectedNtaData(visibleTableData);
            component.set('v.selectedNtaData',temp);
            console.log('buildSelectedNtaData:' + temp);
            this.fireQuantityChangeEvent(component, visibleTableData);
        }

    },

    toggleJobNtas: function(component, tableData, text) {
        if(!text) { return tableData; }

        var isMultiClient = component.get('v.isMultiClient');
        var bundleAccountId = component.get('v.bundleAccountId');                 

        
        var text = text.split(" ").join(',');
        var text = text.split("\n").join(',');
        var text = text.split("\t").join(',');
        // Keep Text2 as Copy and Removed Assigned once from String so at the end Display back to User
        var text2 = text;
        text2 = text2.replace(/,/g, ' ');
        var jobapplied;
        var outputTableData = tableData.map(function(market) {
            // Select or Deselect NTA Checkbox
            var tempMarket = _.clone(market);
            tempMarket.children = market.children.map(function(job) {

                var tempJob = _.clone(job);
                if( !tempJob.disabled && tempJob.expanded & !jobapplied ) {
                    tempJob.children = job.children.filter(function(nta) {
                        text.split(',').forEach(function (item, index) {
                            if ( nta.data.ZVP_NTA__c.toLowerCase() === item.trim().toLowerCase() )  {
                                if ( !nta.selected) {
                                    nta.selected = true;
                                    jobapplied = tempJob;   // Job applied, so it not apply for next job

                                    text2 = text2.replace(item, '');

                                    if ( isMultiClient ){
                                        if ( ! nta.ntaOwnership.includes(bundleAccountId)){
                                            nta.ntaOwnership.push(bundleAccountId);
                                        }
                                    }

                                }
                            }
                        });

                        return true
                    });
                }

                if(tempJob.children.length > 0) { return tempJob; }
                if(tempJob.children.length === 0) {
                    // there are no children found, so retain all children in case job is a match
                    // if job is not a match, these will end up being filtered out
                    tempJob.children = job.children;
                }
                return tempJob.label.toLowerCase().indexOf(text.toLowerCase()) > -1 ? tempJob : undefined;
            }).filter(function(job) { return job ? true : false; });
            return tempMarket;
        });
        var text3 = text2.replace(  / /g, '').trim();
        //text2 = text2.replace(  / /g, '');          // Don't Remove Spaces
        component.set('v.jobNtaEntry',text2);
        if ( text3.length > 0){
            var toastEvent = $A.get("e.force:showToast");
            if(toastEvent) {
                toastEvent.setParams({
                    duration: 1000,
                    type: 'error',
                    mode: 'dismissible',
                    message: 'Some NTA(s) are either Invalid, Duplicate or already selected',
                });
                toastEvent.fire();
            }
            else {
                window.alert('Some NTA(s) are either Invalid, Duplicate or already selected');
            }
        }
        return outputTableData;
    },

    toggleFirstOrSelected: function(tableData) {
        var onlyShowSelected = false;
        tableData.map(function(market) {
            var foundMatch = false;
            var selectedJob = market.children.find(function(job) { return job.childrenSelected });
            if(selectedJob) {
                selectedJob.expanded = true;
                onlyShowSelected = true;
            } else if (market.children.length > 0) {
                market.children[0].expanded = true;
            }
        });
        return onlyShowSelected;
    },

    filterSelected: function(tableData, onlyShowSelected) {
        if(!onlyShowSelected) { return tableData; }
        var outputTableData = tableData.map(function(market) {
            // Only show selected NTAs, only show jobs with at least one visible NTA
            var tempMarket = _.clone(market);
            tempMarket.children = market.children.map(function(job) {
                var tempJob = _.clone(job);
                tempJob.children = job.children.filter(function(nta) { return nta.selected; });
                return tempJob.children.length > 0 ? tempJob : undefined;
            }).filter(function(job) { return job ? true : false; });
            return tempMarket;
        });
        return outputTableData;
    },

    filterByMailFromDate: function(tableData, selectedMailDate) {
        var fromDate = moment(selectedMailDate);
        var outputTableData = tableData.map(function(market) {
            // Filter out items where date does not match date filter
            var tempMarket = _.clone(market);
            tempMarket.children = market.children.filter(function(job) {
                if(job.data.ZVP_MailDate__c) {
                    var jobDate = moment(job.data.ZVP_MailDate__c, 'YYYY-MM-DD');
                    return fromDate.isSameOrBefore(jobDate);
                }
                return false;
                return job.dateString === selectedMailDate;
            });
            return tempMarket;
        });
        return outputTableData;
    },

    filterByMailToDate: function(tableData, selectedMailDate) {
        var fromDate = moment(selectedMailDate);
        var outputTableData = tableData.map(function(market) {
            // Filter out items where date does not match date filter
            var tempMarket = _.clone(market);
            tempMarket.children = market.children.filter(function(job) {
                if(job.data.ZVP_MailDate__c) {
                    var jobDate = moment(job.data.ZVP_MailDate__c, 'YYYY-MM-DD');
                    return fromDate.isSameOrAfter(jobDate);
                }
                return false;
                return job.dateString === selectedMailDate;
            });
            return tempMarket;
        });
        return outputTableData;
    },

    filterJobNtas: function(tableData, text) {
        if(!text) { return tableData; }
        var outputTableData = tableData.map(function(market) {
            // Show jobs where text matches or text matches at least one NTA
            var tempMarket = _.clone(market);
            tempMarket.children = market.children.map(function(job) {
                var tempJob = _.clone(job);
                tempJob.children = job.children.filter(function(nta) {
                    return nta.label.toLowerCase().indexOf(text.toLowerCase()) > -1;
                });
                if(tempJob.children.length > 0) { return tempJob; }
                if(tempJob.children.length === 0) {
                    // there are no children found, so retain all children in case job is a match
                    // if job is not a match, these will end up being filtered out
                    tempJob.children = job.children;
                }
                return tempJob.label.toLowerCase().indexOf(text.toLowerCase()) > -1 ? tempJob : undefined;
            }).filter(function(job) { return job ? true : false; });
            return tempMarket;
        });
        return outputTableData;
    },

    getEventProp: function(event, prop) {
        // Gets event from native elements or SFDC components
        var output;
        try {
            output = event.getSource().get("v." + prop);
        } catch(ex) {
            try {
                output = event.target[prop];
            } catch(ex) {

            }
        }
        return output;
    },

    getEventId: function(event) {
        // Gets event from native elements or SFDC components
        var output;
        try {
            output = event.getSource().getLocalId();
        } catch(ex) {
            try {
                output = event.target.id;
            } catch(ex) {

            }
        }
        return output;
    },

    tableDataIsValid: function(tableData) {
        return Array.isArray(tableData) && tableData.length > 0;
    },

    removeSelectedMarket: function(tableData, marketIdToRemove) {

        tableData.forEach(function(market) {
            if(market.name === marketIdToRemove) {
                market.children.forEach(function(job) {
                    job.selected = false;
                    job.childrenSelected = false;
                    job.numChildrenSelected = 0;
                    job.children.forEach(function(nta) {
                        nta.selected = false;
                    });
                });
            }
        });
        return tableData;
    },

    fireQuantityChangeEvent: function(component, tableData, isDoubleInsertChange, isNtaOwnershipChange) {
        var _self = this;
        var evParams = {
            type: component.get('v.type'),
            isDoubleInsertChange: isDoubleInsertChange ? true : false,
            isNtaOwnershipChange: isNtaOwnershipChange ? true : false,
            selectedNtasByMarket: _self.buildSelectionEventData(tableData)
        };
        component.getEvent('CPQ_EV_NTASelectionChange').setParams(evParams).fire();
    },

})