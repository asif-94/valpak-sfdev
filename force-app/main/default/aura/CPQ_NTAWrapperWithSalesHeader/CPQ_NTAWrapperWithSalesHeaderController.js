/**
 * Created by austinturner on 2/23/18.
 */
({
    doInit: function(component, event, helper) {
//        utils.logInit();

        helper.initSettingsFromNtaDistCustomSettings(component);

        var params = utils.parseUrl(location.href);
        utils.log('params', params);

        var quoteLineId = params.c__quoteLineId;
        var sObjectName = params.c__sObjectName;
        var recordId = params.c__recordId;
        var selectionType = params.c__selectionType || utils.CONSTANTS.TYPE.QUOTE;
        var isClassicUi = params.c__isClassicUi === 'true' ? true : false;

        var restrictNumDays = selectionType === utils.CONSTANTS.TYPE.UPDATE ? utils.CONSTANTS.RESTRICT_DAYS : null;

        component.set('v.quoteLineId', quoteLineId);
        component.set('v.sObjectName', sObjectName);
        component.set('v.recordId', recordId);
        component.set('v.selectionType', selectionType);
        component.set('v.isClassicUi', isClassicUi);
        component.set('v.outboundMarkets', {});
        component.set('v.restrictNumDays', restrictNumDays); // potentially set later if bundle quote line is an amendment quote line
        component.set('v.selectedNTAs', {
            local: {},
            outbound: {},
        });

        if(!quoteLineId) {
            // FIXME: ensure this is accurate - might need to tweak
            component.set('v.errorMessage', 'There was an error looking up distribution. Ensure that this page was accessed from an existing quote or contract.');
            component.set('v.loading', false);
        } else {

            /** Query all Quote lines / Mailing Periods / Dist Versions */
            Promise.all([
                helper.callApex(component, 'c.getQuoteLinesSLH', {bundleQuoteLineId: quoteLineId}),
                helper.callApex(component, 'c.getMailingPeriods'),
            ])
            .then(function(results) {
                var quoteLines = results[0];
                var mailingPeriods = results[1];

                // FIXME: if no bundle quote line found, we should show an error
                // Get quote line data for each quote line
                var bundleQuoteLine = quoteLines.find(function(ql) { return ql.Id === quoteLineId; });

                // There could be taxable lines and non-taxable lines, but we ignore that and only determine if a local and outbound line exist and grab the first one
                var localQuoteLine = quoteLines.find(function(ql) { return ql.Id !== quoteLineId && ql.ZVP_Distribution_Type__c ===  utils.CONSTANTS.LOCAL });
                var outboundQuoteLine = quoteLines.find(function(ql) { return ql.Id !== quoteLineId && ql.ZVP_Distribution_Type__c ===  utils.CONSTANTS.OUTBOUND });
                var bulkQuoteLine = quoteLines.find(function(ql) { return ql.Id !== quoteLineId && ql.ZVP_Distribution_Type__c ===  utils.CONSTANTS.BULK });
                var supplementsQuoteLine = quoteLines.find(function(ql) { return ql.Id !== quoteLineId && ql.ZVP_Distribution_Type__c ===  utils.CONSTANTS.SUPPLEMENTS });

                // Version Delete is Not allowed from Contract/Amendment Quote , so that VPO Automation will Update Version Order
                if ((sObjectName == 'Contract' ) ||
                    ( sObjectName == 'SBQQ__Quote__c' && bundleQuoteLine.SBQQ__Quote__r.SBQQ__Type__c == 'Amendment')){
                        component.set('v.versionDeleteAllowed', false);
                    }


                // ASSUMPTION: this is always populated, but creating new instance in case it does not exist
                var salesLineHeader = bundleQuoteLine.ZVP_Sales_Line_Header__r || {
                    Id: null,
                    ZVP_Franchise__c: bundleQuoteLine.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c,
                    ZVP_Multi_Client_Flag__c: false,
                    ZVP_Renewed_SL_Header__c: null,
                    ZVP_Short_Name__c: '',
                };

                component.set('v.activeVersionColumns', {local: localQuoteLine && true, outbound: outboundQuoteLine && true, bulk: bulkQuoteLine && true, supplements: supplementsQuoteLine && true});
                component.set('v.quantities', helper.getInitialQuantities(quoteLines));

                // In some cases there might be multiple bulk/supplements lines for a taxable version - print qty is combined to account for this without later even knowing there are multiple lines
                // This is required to run after helper.getInitialQuantities(quoteLines), since that looks at all quote lines and we do not want inflated numbers
                if(bulkQuoteLine) {
                    bulkQuoteLine.ZVP_Print_Quantity__c = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', function(item) { return item.ZVP_Distribution_Type__c === utils.CONSTANTS.BULK; });
                }
                if(supplementsQuoteLine) {
                    supplementsQuoteLine.ZVP_Print_Quantity__c = utils.sumByField(quoteLines, 'ZVP_Print_Quantity__c', function(item) { return item.ZVP_Distribution_Type__c === utils.CONSTANTS.SUPPLEMENTS; });
                } 

                component.set('v.allowVersions', bundleQuoteLine.ZVP_Versioning__c);
                component.set('v.quote', bundleQuoteLine.SBQQ__Quote__r);
                component.set('v.bundleQuoteLine', bundleQuoteLine);
                component.set('v.localQuoteLine', localQuoteLine);
                component.set('v.outboundQuoteLine', outboundQuoteLine);
                component.set('v.bulkQuoteLine', bulkQuoteLine);
                component.set('v.supplementsQuoteLine', supplementsQuoteLine);
                component.set('v.mailingPeriods', mailingPeriods);

                component.set('v.salesLineHeader', salesLineHeader);
                component.set('v.localFranchiseAcctId', salesLineHeader.ZVP_Franchise__c);

                component.set('v.origSalesLineHeaderId', salesLineHeader.Id);
                component.set('v.origSalesLineHeader', JSON.parse(JSON.stringify(salesLineHeader)));
                console.log('salesLineHeader:' + JSON.stringify(salesLineHeader));
                component.set('v.isMultiClient', salesLineHeader.ZVP_Multi_Client_Flag__c ? true : false);
                if ( ( bundleQuoteLine != undefined && bundleQuoteLine.SBQQ__EffectiveQuantity__c != 0 ) || 
                    ( localQuoteLine != undefined && localQuoteLine.SBQQ__EffectiveQuantity__c != 0 ) ||
                    ( outboundQuoteLine != undefined && outboundQuoteLine.SBQQ__EffectiveQuantity__c != 0) ) {   // For New or Amended Lines Only
                    component.set('v.allowFileUpload', true);
                }
                if ( salesLineHeader.ZVP_Multi_Client_Flag__c ||
                    component.get('v.isMultiClient') == true ){
                    component.set('v.removeDistBeforeLoad', false);
                }

                /**
                 * Query all data and initialize all data
                 */
                helper.initializeQuery(component, {
                    salesLineHeader: salesLineHeader,
                    sObjectName: sObjectName,
                    bundleQuoteLine: bundleQuoteLine,
                    localQuoteLine: localQuoteLine,
                    outboundQuoteLine: outboundQuoteLine,
                    bulkQuoteLine: bulkQuoteLine,
                    supplementsQuoteLine: supplementsQuoteLine,
                    mailingPeriods: mailingPeriods,
                });

            })
            .catch(function(err) {
                utils.error(err);
                component.set('v.errorMessage', 'There was an error loading the data needed to select distribution, please contact a Valpak Administrator.');
                component.set('v.loading', false);
            })
        }
    },

    onMultiClientChange: function(component, event, helper) {
        var params = event.getParams();
        var action = params.action; // slhChanged | multiClientDisabled
        var salesLineHeader = params.salesLineHeader;
        var origSalesLineHeader = component.get('v.origSalesLineHeader');


        if(action === 'multiClientEnabled') {
            var salesLineHeader = JSON.parse(JSON.stringify(origSalesLineHeader))
            salesLineHeader.ZVP_Multi_Client_Flag__c = true;
            component.set('v.salesLineHeaderId', salesLineHeader.Id);
            component.set('v.salesLineHeader', salesLineHeader);

        } else if(action === 'multiClientDisabled' || action === 'resetMultiClient' ) {

            var salesLineHeader = JSON.parse(JSON.stringify(origSalesLineHeader));

            /**
             * If the original SLH was multi-client, check to see if only one quote is using the SLH,
             * if so, we can continue to use it - otherwise create a new one
             */
            if(origSalesLineHeader.ZVP_Multi_Client_Flag__c) {
                var CPQ_MultiClient = component.find('CPQ_MultiClient');
                var salesLineHeaderQuoteCount = CPQ_MultiClient.getSalesLineHeaderQuoteCount(origSalesLineHeader.Id);
                utils.log('salesLineHeaderQuoteCount', salesLineHeaderQuoteCount);
                if(salesLineHeaderQuoteCount > 1) {
                    // create a new SLH record
                    salesLineHeader = {
                        Id: null,
                        ZVP_Franchise__c: salesLineHeader.ZVP_Franchise__c,
                        ZVP_Multi_Client_Flag__c: true,
                        ZVP_Short_Name__c: helper.generateMultiClientShortName(component.get('v.bundleQuoteLine')),
                    };
                }

                if(action === 'multiClientDisabled') {
                    salesLineHeader.ZVP_Multi_Client_Flag__c = false;
                }
            } else {
                if (action === 'resetMultiClient'){
                    salesLineHeader.ZVP_Multi_Client_Flag__c = true;
                }
            }

            component.set('v.salesLineHeaderId', salesLineHeader.Id);
            component.set('v.salesLineHeader', salesLineHeader);


            /** 
             * origslh.mc = false && mc.action = disable ===> use origslh
             * origslh.mc = false && mc.action = resetMultiClient ===> point current at origslh + mc = true
             * origslh.mc = true && mc.action = disable ===> create new slh if other ql point to existing, otherwise just use existing and set mc to false
             * origlsh.mc = true && mc.action = resetMultiClient ===> create new slh if other ql point to existing, otherwise just use existing
             */


        } else if(action === 'slhChanged') {

            component.set('v.salesLineHeaderId', salesLineHeader.Id);
            component.set('v.salesLineHeader', salesLineHeader);

        } else {

            utils.log('onMultiClientChange() - Invalid action ' + action + ' - ignoring');
            return;
        }

        component.set('v.loading', true);
        /**
         * Query all data and initialize all data
         * TODO: SLH may not have an id, we need to handle this case
         */
        helper.initializeQuery(component, {
            salesLineHeader: salesLineHeader,
            sObjectName: component.get('v.sObjectName'),
            bundleQuoteLine: component.get('v.bundleQuoteLine'),
            localQuoteLine: component.get('v.localQuoteLine'),
            outboundQuoteLine: component.get('v.outboundQuoteLine'),
            bulkQuoteLine: component.get('v.bulkQuoteLine'),
            supplementsQuoteLine: component.get('v.supplementsQuoteLine'),
            mailingPeriods: component.get('v.mailingPeriods'),
            sourceaction: action,
        });

    },

    setOutboundMarkets: function(component, event, helper) {
        // get outbound markets - params will have the franchise id(s)
        // on initial load, if there are NTAs selected, then we might want to pre-populate what is selected
        var params = event.getParams();
        var outboundMarkets = component.get('v.outboundMarkets');
        utils.log('c:CPQ_EV_OutboundMarketSelected - params', params);
        var selectedJobIds = helper.getJobIdsFromSelectedNTAs(component.get('v.selectedNTAs'));
        helper.getNTAByMarketFromFranchiseIds(component, params.franchiseAccountIds, selectedJobIds, component.get('v.mailingPeriods'))
        .then(function(markets) {

            // If we are restricting available job mail dates, remove jobs outside range
            markets = helper.filterJobsOutsideDateRange(markets, component.get('v.outboundQuoteLine'), component.get('v.restrictNumDays'));

            component.set('v.outboundMarkets', markets);
        })
        .catch(function(err) {
            utils.error(err);
        });
    },

    onNtaSelectionChange: function(component, event, helper) {
        var params = event.getParams();
        utils.log('c:CPQ_EV_NTASelectionChange - params', params);

        var selectedNTAs = component.get('v.selectedNTAs', {});
        Object.keys(params.selectedNtasByMarket).forEach(function(marketId) {
            selectedNTAs[params.type][marketId] = params.selectedNtasByMarket[marketId];
        });

        var selectedNTAsByVersion = component.get('v.selectedNTAsByVersion');
        selectedNTAsByVersion[component.get('v.activeVersion').key] = selectedNTAs;
        component.set('v.selectedNTAsByVersion', selectedNTAsByVersion);
        component.set('v.selectedNTAs', selectedNTAs);

        // Ownership change does not require a full recalculation
        if(!params.isNtaOwnershipChange) {
            helper.updateAfterNTASelectionChange(component, params.isDoubleInsertChange);
        }
    },

    onClickMarket: function(component, event, helper) {
        utils.log('onClickMarket', event);
        $A.get("e.c:CPQ_EV_NTA_ClearSearchTerm").fire();
        var selectedJobIds = helper.getJobIdsFromSelectedNTAs(component.get('v.selectedNTAs'));
        helper.getNTAByMarketFromFranchiseIds(component, [event.getSource().get('v.name')], selectedJobIds, component.get('v.mailingPeriods'))
        .then(function(markets) {
            markets = helper.filterJobsOutsideDateRange(markets, component.get('v.outboundQuoteLine'), component.get('v.restrictNumDays'));
            component.set('v.outboundMarkets', markets);
        })
    },

    showAllOutboundMarkets: function(component, event, helper) {
        // FIXME: we should store the jobs to avoid a re-query if possible
        var outboundJobs = component.get('v.outboundJobs') || [];
        var franchiseAccountIds = [];
        outboundJobs.forEach(function(market) {
            franchiseAccountIds.push(market.Id);
        });
        var selectedJobIds = helper.getJobIdsFromSelectedNTAs(component.get('v.selectedNTAs'));
        if(franchiseAccountIds.length > 0) {
            // cache will work as long as the params are the same, calling each individually to get from cache instead of full re-query of all data
            // helper.getNTAByMarketFromFranchiseIds(component, franchiseAccountIds)
            Promise.all(
                franchiseAccountIds.map(function(franchiseAccountId) {
                    return helper.getNTAByMarketFromFranchiseIds(component, franchiseAccountId, selectedJobIds, component.get('v.mailingPeriods'));
                })
            )
            .then(function(marketArr) {
                var markets = {};
                marketArr.forEach(function(market) {
                    Object.assign(markets, market);
                })
                markets = helper.filterJobsOutsideDateRange(markets, component.get('v.outboundQuoteLine'), component.get('v.restrictNumDays'));
                component.set('v.outboundMarkets', markets);
            });
        }
    },

    onRemoveMarket: function(component, event, helper) {
        event.preventDefault();
        utils.log(event);
        var selectedNTAs = component.get('v.selectedNTAs');
        var eventId = event.getParam('name');
        // remove NTA
        delete selectedNTAs.outbound[eventId];
        component.set('v.selectedNTAs', selectedNTAs);

        helper.updateAfterNTASelectionChange(component);

        // Emit so that child can listen and de-select the table data
        $A.get("e.c:CPQ_EV_NTASelectionRemoved").setParams({marketId: eventId}).fire();
    },

    /**
     * CALLED FROM EVENT CPQ_EV_NTAChangeVersion
     * @param component
     * @param event
     * @param helper
     */
    changeVersion: function(component, event, helper) {
        var key = event.getParam('key');
        var activeVersion = component.get('v.activeVersion');
        var versions = component.get('v.versions');
        var quantities = component.get('v.quantities');

        if(_.isNil(key)) {
            // Version did not change, but something else needs the version to be updated (e.x. status)
            component.set('v.activeVersion', activeVersion);
            helper.setQuantitesFromVersions(versions, quantities);
            component.set('v.quantities', quantities);
            helper.updateAfterNTASelectionChange(component, false);

        } else if(!activeVersion || activeVersion.key !== key) {
            activeVersion = versions.find(function(version) { return version.key === key; });
            component.set('v.activeVersion', activeVersion);
            helper.setSelectedNTAsForActiveVersion(component, component.get('v.selectedNTAsByVersion'));
            helper.updateAfterNTASelectionChange(component);
        }

    },

    /**
     * CALLED FROM EVENT CPQ_EV_NTAAddRemoveVersion
     * @param component
     * @param event
     * @param helper
     */
    addRemoveVersion: function(component, event, helper) {
        // Add Versions
        var selectedNTAsByVersion = component.get('v.selectedNTAsByVersion');
        var action = event.getParam('action');
        var versions = component.get('v.versions');
        var quantities = component.get('v.quantities');
        if(action === 'add') {
            var newVersion = helper.getVersionWrapper(component, helper.initVersion(component));
            newVersion.name = '';       // New Versions should blank so They Can assign Name Req
            versions.push(newVersion);
            selectedNTAsByVersion[newVersion.key] = { local: {}, outbound: {} };

            /*
            // auto select next version
            var key = newVersion.key;
            versions.forEach(function(version) {
                version.selected = version.key === key;
                if(version.selected) {
                    component.set('v.selectedVersionName', version.name);
                }
            });
            */
            // First Version Not Changed from V1 Clear Name, so User Can Assign Name
            versions.forEach(function(version) {
               // if ( version.key === 1 && version.name === 'V1'){
               //     version.name = '';
               // }

            });
            component.set('v.versions', versions);
           // component.getEvent('CPQ_EV_NTAChangeVersion').setParams({key: key}).fire();


            utils.log('Adding version ' + newVersion.key, selectedNTAsByVersion);
            utils.log('versions ' + JSON.stringify(versions) );
        } else if (action == 'delete') {
            // Add key to versionsIdsToDelete - we use union to ensure no duplicates are added
            if(event.getParam('id')) {
                component.set('v.versionsIdsToDelete', _.union(component.get('v.versionsIdsToDelete'), [event.getParam('id')]));
            }
            /**
             * If there is only one version remaining, then we will fully allocate all version quantities
             */
            if(versions.length === 1) {
                // ensure full bulk/supplements qty is set
                var bulkQuoteLine = component.get('v.bulkQuoteLine');
                var supplementsQuoteLine = component.get('v.supplementsQuoteLine');
                if(bulkQuoteLine) {
                    versions[0].bulkQty = bulkQuoteLine.ZVP_Print_Quantity__c || 0;
                }
                if(supplementsQuoteLine) {
                    versions[0].supplementsQty = supplementsQuoteLine.ZVP_Print_Quantity__c || 0;
                }
            }

            helper.setQuantitesFromVersions(versions, quantities);
            component.set('v.quantities', quantities);
            component.set('v.versions', versions);
        }
    }
    ,
    /**
     * CALLED FROM EVENT CPQ_EV_NTAChangeVersionQty
     * @param component
     * @param event
     * @param helper
     */
    onVersionQtyChange: function(component, event, helper) {
        // UPDATE QUANTITIES
        var quantities = component.get('v.quantities');
        var versions = component.get('v.versions');
        helper.setQuantitesFromVersions(versions, quantities);
        component.set('v.quantities', quantities);
    },
    handleCheckBoxChange:function(component, event, helper) {
        var newCheckedValue = event.getSource().get("v.checked");
        //if ( newCheckedValue == true)
            component.set("v.removeDistBeforeLoad", newCheckedValue );
       // else
       //     component.set("v.removeDistBeforeLoad", true );
        
        console.log('removeDistBeforeLoad:' + component.get("v.removeDistBeforeLoad"));
    },

    onLoadFromFile:function(component, event, helper) {
        utils.log('onLoadFromFile');

        if ( component.get('v.isMultiClient') == true ){
            component.set('v.removeDistBeforeLoad', false);
        }

 // Calling Apex to Process the Data File
    Promise.all([
        helper.callApex(component, 'c.getReportIdByName', {reportDevName: 'Jobs_with_Job_NTAs_report_txb'})
        ])
    .then(function(results) {
        console.log('Dist Load Results:' + results[0]);
        component.set('v.loading', false);
        if ( results[0].length > 0){
        console.log(results[0]);
        component.set('v.mailingSchReportUrl', '/lightning/r/Report/' + results[0] + '/view') ;    // This will show Mailing Sch Report

        component.set('v.loading', false);
        console.log('Start Upload File Screen...');
        component.set('v.uploadFile', true);    // This will Open Upload Screen

        }   // No Errors

        })
        .catch(function(err) {
            console.log(err);

            component.set('v.loading', false);
        })


      //  helper.getRedirectUrlEv(quoteId, sObjectName, recordId).fire();
      //  this.onSave(component, event, helper);
    },

    uploadDistNow: function(component, event, helper) {
        let eventType = event.getParam("type");
        let eventKey = event.getParam("key");
        console.log('Event type:' + eventType);

        component.set('v.loading', true);
        component.set("v.DistLoadSuccess", false);
        var sObjectName = component.get('v.sObjectName').toLowerCase();
        console.log('sObjectName:' + sObjectName);

        var quoteId = component.get('v.quote').Id;
        console.log('quoteId:' + quoteId);

        //var quoteLineId = component.get('v.quoteLineId');
        var bundleQuoteLine = component.get('v.bundleQuoteLine');
        console.log('bundleQuoteLine:' + bundleQuoteLine);

        var recordId = component.get('v.recordId');
        console.log('recordId:' + recordId);

        var isClassicUi = component.get('v.isClassicUi');
        component.set('v.errorMessage', '');
        component.set('v.disterrors', []);

        var removeDistBeforeLoad = component.get('v.removeDistBeforeLoad');

        if (eventType === "ERROR") {
            console.log(event.getParam("message"));
        }
        if (eventType === "SUCCESS") {
            console.log('fileName:' + event.getParam("fileName"));
            //console.log('table:' + event.getParam("table"));
           // console.log('tabledata:' + event.getParam("tabledata"));
            var datatable = [[],[]];
            datatable = event.getParam("tabledata");
            console.log('datatable' + datatable);
            component.set("v.tabledatadist", datatable  );
            // Calling Apex to Process the Data File
            Promise.all([
                helper.callApex(component, 'c.loadDistributionFromFile', {quoteLineId: bundleQuoteLine.Id,
                                    removeDistBeforeLoad : removeDistBeforeLoad, 
                                    sObjectName : sObjectName, datatable: datatable}),
            ])
            .then(function(results) {
                console.log('Dist Load Results:' + results[0]);
                var errLines = results[0];
                component.set("v.disterrors", errLines  );
                component.set('v.loading', false);
                if ( errLines.length == 0){

                    component.set("v.DistLoadSuccess", true);

                var distLink = '';
                if(isClassicUi) {
                    distLink += '/apex/CPQ_NTAWrapper?';
                    
                } else {
                    distLink += '/one/one.app#/n/Distribution_Selection?';
                }
                    distLink += 'c__quoteId=' + quoteId;
                    distLink += '&c__quoteLineId=' + bundleQuoteLine.Id;
                    distLink += '&c__salesLineHeaderId=' + bundleQuoteLine.ZVP_Sales_Line_Header__c;
                    distLink += '&c__sObjectName=' + sObjectName;
                    distLink += '&c__recordId=' + recordId;
                    distLink += '&c__selectionType=' + utils.CONSTANTS.TYPE.QUOTE;
                    distLink += '&c__isClassicUi=' + isClassicUi;

                component.set("v.distLink", distLink); 

                    /*
                    console.log('Classic:' + component.get('v.isClassicUi'));

                    var cancelModal = component.find('cancel-modal');
                    var quote = component.get('v.quote') || {};
                    cancelModal.activateModal(true, quote.Id, component.get('v.sObjectName'), component.get('v.recordId'), component.get('v.isClassicUi'));

                
                    var navEvt = $A.get("e.force:navigateToSObject");
                    if ( navEvt != undefined){
                        console.log('navEvt:' + navEvt);
                        navEvt.setParams({
                                "recordId": bundleQuoteLine.SBQQ__Quote__c 
                        });
                        navEvt.fire();
                    }
                                        
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        "title": "Success!",
                        "message": "Distribution File Load Successful. Go to Distribution Screen and Save.",
                        "mode": "pester"
                        });
                    toastEvent.fire();
                    */
                    


                    component.set('v.loading', false);
                }   // No Errors

            })
            .catch(function(err) {
                console.log(err);
                utils.error(err);
               // component.set('v.errorMessage', 'There was an error loading distribution.' );
            
                if ( err != undefined && err[0].message != undefined ){
                    component.set('v.errorMessage', 'There was an error loading distribution.' + err[0].message);
                }
                else {
                    component.set('v.errorMessage', 'There was an error loading distribution.' );
                }
            
                component.set('v.loading', false);
            })

        }
    },
    /*
    downloadTemplate : function(component,event,helper){


        var csv = 'FranchiseNTA,Job Number or Mail Date,Version Name'   


        // ####--code for create a temp. <a> html tag [link tag] for download the CSV file--####     
	    var hiddenElement = document.createElement('a');
        hiddenElement.href = 'data:text/csv;charset=utf-8,' + encodeURI(csv);
          hiddenElement.target = '_self'; // 
          hiddenElement.download = 'DistTemplate.xls';  // CSV file Name* you can change it.[only name not .csv] 
          document.body.appendChild(hiddenElement); // Required for FireFox browser
    	  hiddenElement.click(); // using click() js function to download csv file
        },
*/
    onSave: function(component, event, helper) {
        utils.log('onSave');
        component.set('v.loading', true);
        console.log('event Id:' + event.getSource().getLocalId());
        console.log('event Name:' + event.getSource().get("v.name"));
        component.set('v.errorMessage', '');

        helper.disableButton(component, 'QuickSaveBtn');
        helper.disableButton(component, 'SaveBtn');

        var validations_success = true;
        // TODO: implement me - existingSelectedNtas to figure out what items need to be deleted

        var sObjectName = component.get('v.sObjectName').toLowerCase();
        var recordId = component.get('v.recordId');
        var bundleQuoteLine = component.get('v.bundleQuoteLine');
        var localQuoteLine = component.get('v.localQuoteLine');
        var outboundQuoteLine = component.get('v.outboundQuoteLine');
        var bulkQuoteLine = component.get('v.bulkQuoteLine');
        var supplementsQuoteLine = component.get('v.supplementsQuoteLine');

        var skipQuoteLineUpdates = helper.accessedFromContract(component);
        // TODO: split list up to remove PENDING_DELETE
        var versions = component.get('v.versions');

        versions.forEach(function(version) {
            // Remove any Special Charecters
            version.name = version.name.replace(/[^a-zA-Z0-9 !@#$%&*()+:;-]/g, '').replace(/  +/g, ' ');
            });

        /*            
        // If only 1 Version Line then assign back to V1, If Name is Blank 
        if ( versions.length == 1 ) {
        versions.forEach(function(version) {
                if ( version.key === 1 && version.name === ''){
                    version.name = 'V1';
                }
            });
        component.set('v.versions', versions);
        }
        */

        // Show Multi-Client Message for Users if Multi-Client Checked
        if ( component.get('v.isMultiClient') == true){
            
            var warmcMessage = 'Distribution for this Multi-Client Quote is shared with other clients.';
            if(component.get('v.isClassicUi')) {
                utils.log('isClassicUi-MultiClient');
                component.set('v.warningMessage', warmcMessage);
            } else {
                utils.log('Lightning Ui-MultiClient');
                var toastEvent = $A.get("e.force:showToast");
                toastEvent.setParams({
                    duration: 5000,
                    type: 'WARNING',
                    mode: 'pester',
                    message: warmcMessage ,
                });
                toastEvent.fire();
            }
            // MC Deal Name is Required
            var salesLineHeader = component.get('v.salesLineHeader');
            if ( salesLineHeader.ZVP_Short_Name__c == ""){
                component.set('v.loading', false);
                validations_success = false;
                var errMessage =  'Multi-Client Deal Name is Required. Fix MC Deal Name before Save.';
                if(component.get('v.isClassicUi')) {
                    utils.log('isClassicUi-MultiClient');
                    component.set('v.errorMessage', errMessage);
                    return;
                } else {
                    utils.log('Lightning Ui-MultiClient');
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        duration: 5000,
                        type: 'ERROR',
                        mode: 'pester',
                        message: errMessage ,
                    });
                    toastEvent.fire();
                    return;
                }
               // console.ALERT('Multi-Client Deal Name is Required. Fix MC Deal Name before Save.');
            }

        }   // End MC
        

        // TODO: add PENDING_DELETE veriosn Ids to this list
        var versionsIdsToDelete = component.get('v.versionsIdsToDelete');

        var originalQuoteLines = [];

        if(localQuoteLine) {
            originalQuoteLines.push(localQuoteLine);
        }

        if(outboundQuoteLine) {
            originalQuoteLines.push(outboundQuoteLine);
        }

        var payload = {
            sObjectName: sObjectName,
            recordId: recordId,
            bundleQuoteLine: bundleQuoteLine,
            localQuoteLine: localQuoteLine,
            outboundQuoteLine: outboundQuoteLine,
            bulkQuoteLine: bulkQuoteLine,
            supplementsQuoteLine: supplementsQuoteLine,
            versions: versions,
            selectedNTAsByVersion: component.get('v.selectedNTAsByVersion'),
            existingSelectedNtas: component.get('v.existingSelectedNtas'),
            versionsIdsToDelete: component.get('v.versionsIdsToDelete'),
            origSalesLineHeader: component.get('v.origSalesLineHeader'),
            currentSalesLineHeader: component.get('v.salesLineHeader'),
            quoteStatusesAllowDateChange: component.get('v.quoteStatusesAllowDateChange'),
            isFromQuote: sObjectName.includes('sbqq__quote__c'),
            originalQuoteLines: originalQuoteLines,
            skipQuoteLineUpdates: skipQuoteLineUpdates,
            pushQueueUpdate: skipQuoteLineUpdates,
            quoteStatus: component.get('v.quote').SBQQ__Status__c
        };

        if ( validations_success == false){
            helper.enableButton(component, 'QuickSaveBtn');
            helper.enableButton(component, 'SaveBtn');
            return;      // Errors So Don't Proceed to Save
        }

        component.find("CPQ_NTAWrapperSave")
            .onSave(payload)
            .then(function(results) {
                utils.log('results', results);
                component.set('v.loading', false);
                var quoteId = component.get('v.quote').Id;
                if ( event.getSource().getLocalId() === 'QuickSaveBtn'){ // Quick Save
 
                    // Up on Quick Save Re-load Data to IDs Back
                    // Pass Quick Save as True so It will not Select 1st Version as Default
                
                    helper.initializeQuery(component, {
                        salesLineHeader: component.get('v.salesLineHeader'),
                        sObjectName: component.get('v.sObjectName'),
                        bundleQuoteLine: component.get('v.bundleQuoteLine'),
                        localQuoteLine: component.get('v.localQuoteLine'),
                        outboundQuoteLine: component.get('v.outboundQuoteLine'),
                        bulkQuoteLine: component.get('v.bulkQuoteLine'),
                        supplementsQuoteLine: component.get('v.supplementsQuoteLine'),
                        mailingPeriods: component.get('v.mailingPeriods'),
                    });
                    helper.enableButton(component, 'QuickSaveBtn');
                    helper.enableButton(component, 'SaveBtn');
            
                }
                else {      // Save + Exit


                if(component.get('v.isClassicUi')) {
                    // redirect back to the dist selection page
                    var dlink = component.get('v.quote').ZVP_URL_to_QLE__c;
                    dlink = dlink.replace('--c' , '--sbqq');
                    window.location.replace(dlink);
                      //window.location.replace('https://valpak--sfdev--sbqq.sandbox.vf.force.com/apex/sb?id=' + quoteId + '#quote/le?qId=' + quoteId);
                   // window.location.replace('/apex/c__CPQ_ViewDistributionModal?id=' + quoteId + '&skipWarningMsg=true');
                } else {
                        helper.getRedirectUrlEv(quoteId, sObjectName, recordId).fire();
                    }

                }
                
            })
            .catch(function(err) {
                utils.log('Error saving', JSON.stringify(err));
                component.set('v.loading', false);
                var errorMessage = 'There was an error saving the distribution records, please contact a Valpak administrator.';

                if (err && Array.isArray(err) && err.length > 0) {
                    errorMessage = err[0].message;
                }
                else {
                    errorMessage = err.message;
                }
                
                helper.enableButton(component, 'QuickSaveBtn');
                helper.enableButton(component, 'SaveBtn');


/*
                try {
                    // As long as "an internal server error" message is NOT returned, then show user message
                    if(_.isString(err[0].message) && !err[0].message.toLowerCase().includes('internal server')) {
                        errorMessage = err[0].message;
                    }

                } catch(ex) {
                    // show default error message
                }
                */

                if(component.get('v.isClassicUi')) {
                    utils.log('isClassicUi');
                    component.set('v.errorMessage', errorMessage);
                } else {
                    utils.log('Lightning Ui');
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        duration: 5000,
                        type: 'ERROR',
                        mode: 'pester',
                        message: errorMessage,
                    });
                    toastEvent.fire();

    

                }

            }
            );

    },

    onNext: function(component, event, helper) {

        helper.go_next_Bundle(component, event, helper);

    },


    onCancel: function(component, event, helper) {
        utils.log('onCancel');
        var cancelModal = component.find('cancel-modal');
        var quote = component.get('v.quote') || {};
        cancelModal.activateModal(true, quote.Id, component.get('v.sObjectName'), component.get('v.recordId'), component.get('v.isClassicUi'));
    },
})

// https://valpak--sfatg.lightning.force.com/one/one.app#/n/Quote_Line_NTA_Selection?quoteId=a3J2a0000000G2VEAU