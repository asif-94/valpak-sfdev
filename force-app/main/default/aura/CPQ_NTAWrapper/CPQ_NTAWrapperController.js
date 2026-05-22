/**
 * Created by austinturner on 2/23/18.
 */
({
    doInit: function(component, event, helper) {
//        utils.logInit();

        helper.getNtaDistCustomSettings(component)
        .then(function(distCustomSettings) {
            utils.SHOW_LOG = distCustomSettings.ZVP_NTA_Distribution_Debug_Logging__c;
            utils.logInit();
            var quoteStatusesAllowDateChange = (distCustomSettings.ZVP_Quote_Statuses_Allow_Date_Change__c || '').split('\n');
            utils.log('distCustomSettings', distCustomSettings);
            utils.log('quoteStatusesAllowDateChange', quoteStatusesAllowDateChange);
            component.set('v.quoteStatusesAllowDateChange', quoteStatusesAllowDateChange)
        })
        .catch(function(err) { });

        var params = utils.parseUrl(location.href);
        utils.log('params', params);

        var quoteId = params.c__quoteId;
        var quoteLineId = params.c__quoteLineId;
        var sObjectName = params.c__sObjectName;
        var recordId = params.c__recordId;
        var selectionType = params.c__selectionType || utils.CONSTANTS.TYPE.QUOTE;
        var isClassicUi = (params.isClassicUi === 'true' || params.c__isClassicUi === 'true') ? true : false;

        var restrictNumDays = selectionType === utils.CONSTANTS.TYPE.UPDATE ? utils.CONSTANTS.RESTRICT_DAYS : null;

        component.set('v.quoteId', quoteId);
        component.set('v.quoteLineId', quoteLineId);
        component.set('v.sObjectName', sObjectName);
        component.set('v.recordId', recordId);
        component.set('v.selectionType', selectionType);
        component.set('v.isClassicUi', isClassicUi);
        component.set('v.outboundMarkets', {});
        component.set('v.outboundMarketsTaxable', {});
        component.set('v.restrictNumDays', restrictNumDays); // potentially set later if bundle quote line is an amendment quote line
        component.set('v.selectedNTAs', {
            local: {},
            outbound: {},
        });
        if(!quoteId || !quoteLineId) {
            component.set('v.errorMessage', 'There was an error looking up the quote. Ensure that the quoteId and quoteLineId are included in the URL.');
            component.set('v.loading', false);
        } else {

            helper.getMailingPeriods(component)
            .then(function(mailingPeriods) {
                component.set('v.mailingPeriods', mailingPeriods);

                // Get quote lines for bundle, with subquery of previously selected NTAs
                helper.getQuoteLines(component, quoteId, quoteLineId)
                .then(function(quoteLines) {

                    component.set('v.quoteLines',  quoteLines);
                    component.set('v.quantities', helper.getInitialQuantities(quoteLines));

                    if(quoteLines.length > 0) {
                       component.set('v.quote', quoteLines[0].SBQQ__Quote__r);
                    }

                    var bundleQuoteLine = quoteLines.find(function(ql) { return utils.idIsEq(quoteLineId, ql.Id); });

                    // Find specific distribution lines
                    var localQuoteLine = quoteLines.find(utils.filterDistLines.local);
                    var localQuoteLineTaxable = quoteLines.find(utils.filterDistLines.localTaxable);
                    var outboundQuoteLine = quoteLines.find(utils.filterDistLines.outbound);
                    var outboundQuoteLineTaxable = quoteLines.find(utils.filterDistLines.outboundTaxable);

                    var quoteLineWithFranchiseAcct = quoteLines.find(function(ql) { return ql.SBQQ__Quote__r && ql.SBQQ__Quote__r.SBQQ__Account__r; });
                    var selectedJobIds = [];
                    var franchiseAccountIds = [];
                    var franchiseAccountIdsOutbound = [];
                    var franchiseAccountIdsOutboundTaxable = [];

                    component.set('v.bundleQuoteLine', bundleQuoteLine);
                    component.set('v.localQuoteLine', localQuoteLine);
                    component.set('v.localQuoteLineTaxable', localQuoteLineTaxable);
                    component.set('v.outboundQuoteLine', outboundQuoteLine);
                    component.set('v.outboundQuoteLineTaxable', outboundQuoteLineTaxable);

                    utils.log('quote lines', {
                        bundleQuoteLine: bundleQuoteLine,
                        localQuoteLine: localQuoteLine,
                        localQuoteLineTaxable: localQuoteLineTaxable,
                        outboundQuoteLine: outboundQuoteLine,
                        outboundQuoteLineTaxable: outboundQuoteLineTaxable,
                    });

                    // If amendment quote line, restrict NTA's to 45 days
                    if(!restrictNumDays &&
                       bundleQuoteLine &&
                       bundleQuoteLine.ZVP_Quote_Line_Type__c !== utils.CONSTANTS.AMENDMENT.NEW &&
                       bundleQuoteLine.ZVP_Quote_Line_Type__c !== utils.CONSTANTS.AMENDMENT.RENEWAL) {
                        component.set('v.restrictNumDays', utils.CONSTANTS.RESTRICT_DAYS);
                    }

                    if(quoteLineWithFranchiseAcct) {
                        var quoteAccount = quoteLineWithFranchiseAcct.SBQQ__Quote__r.SBQQ__Account__r;
                        if(quoteAccount.Type == utils.CONSTANTS.FRANCHISE_ACCT_TYPE) {
                            component.set('v.localFranchiseAcctId', quoteAccount.Id);
                        } else {
                            component.set('v.localFranchiseAcctId', quoteAccount.ZVP_Franchise__c);
                        }
                    }

                    // prepare NTA selections with previously selected data
                    var initNtaSelections = { local: {}, localTaxable: {}, outbound: {}, outboundTaxable: {} };

                    // Update initial NTA selections, set selected jobs (to query regardless of date range), and franchise id's to query for outbound
                    if(localQuoteLine) {
                        initNtaSelections = helper.prepareInitNtaSelection(localQuoteLine.Job_NTA_Selections__r, 'local', initNtaSelections);
                        selectedJobIds = selectedJobIds.concat(helper.getAllSelectedJobs(localQuoteLine));
                    }
                    if(localQuoteLineTaxable) {
                        initNtaSelections = helper.prepareInitNtaSelection(localQuoteLineTaxable.Job_NTA_Selections__r, 'localTaxable', initNtaSelections);
                        selectedJobIds = selectedJobIds.concat(helper.getAllSelectedJobs(localQuoteLineTaxable));
                    }
                    if(outboundQuoteLine) {
                        initNtaSelections = helper.prepareInitNtaSelection(outboundQuoteLine.Job_NTA_Selections__r, 'outbound', initNtaSelections);
                        franchiseAccountIdsOutbound = helper.getAllFranchiseAccountIds(outboundQuoteLine);
                        franchiseAccountIds = franchiseAccountIds.concat(franchiseAccountIdsOutbound);
                    }
                    if(outboundQuoteLineTaxable) {
                        initNtaSelections = helper.prepareInitNtaSelection(outboundQuoteLineTaxable.Job_NTA_Selections__r, 'outboundTaxable', initNtaSelections);
                        franchiseAccountIdsOutboundTaxable = helper.getAllFranchiseAccountIds(outboundQuoteLineTaxable);
                        franchiseAccountIds = franchiseAccountIds.concat(franchiseAccountIdsOutboundTaxable);
                    }

                    initNtaSelections = helper.setProperCycleOnInitiallySelectedNtas(initNtaSelections, mailingPeriods);
                    component.set('v.selectedNTAs',  initNtaSelections);
                    utils.log('selectedNTAs', initNtaSelections);

                    // Get local market NTA data including previously selected NTA data if outside normal date range
                    helper.getNTAByMarket(component, selectedJobIds, quoteId, mailingPeriods)
                    .then(function(localMarkets) {

                        localMarkets = helper.filterJobsOutsideDateRange(localMarkets, localQuoteLine, component.get('v.restrictNumDays'));

                        component.set('v.localMarkets', localMarkets);

                        helper.updateAfterNTASelectionChange(component);

                        // Query all previously selected outbound markets
                        var selectedJobIds = helper.getJobIdsFromSelectedNTAs(initNtaSelections);
                        helper.getNTAByMarketFromFranchiseIds(component, franchiseAccountIds, selectedJobIds, mailingPeriods)
                        .then(function(markets) {
                            var outboundMarkets = {};
                            var outboundTaxableMarkets = {};

                            // Filter markets based on taxable and non-taxable
                            // This ensures that only markets that were previously selected for each tab show up
                            franchiseAccountIdsOutbound
                              .filter(function(franchiseId) { return !!markets[franchiseId] })
                              .forEach(function(franchiseId) { outboundMarkets[franchiseId] = markets[franchiseId]; });

                            franchiseAccountIdsOutboundTaxable
                             .filter(function(franchiseId) { return !!markets[franchiseId] })
                             .forEach(function(franchiseId) { outboundTaxableMarkets[franchiseId] = markets[franchiseId]; });

                            var newOutboundMarkets = helper.combineSelectedMarketWithNewMarket(
                                component.get('v.selectedNTAs'),
                                component.get('v.outboundMarkets'),
                                outboundMarkets,
                                'outbound'
                            );

                            var newOutboundMarketsTaxable = helper.combineSelectedMarketWithNewMarket(
                                component.get('v.selectedNTAs'),
                                component.get('v.outboundMarketsTaxable'),
                                outboundTaxableMarkets,
                                'outboundTaxable'
                            );

                            // If we are restricting available job mail dates, remove jobs outside range
                            newOutboundMarkets = helper.filterJobsOutsideDateRange(newOutboundMarkets, outboundQuoteLine, component.get('v.restrictNumDays'));
                            newOutboundMarketsTaxable = helper.filterJobsOutsideDateRange(newOutboundMarketsTaxable, outboundQuoteLineTaxable, component.get('v.restrictNumDays'));

                            component.set('v.outboundMarkets', newOutboundMarkets);
                            component.set('v.outboundMarketsTaxable', newOutboundMarketsTaxable);

                            component.set('v.isLoaded', true);
                            component.set('v.loading', false);

                        })
                        .catch(function(err) {
                            utils.error(err);
                            component.set('v.errorMessage', 'Error loading quote lines or available NTA\'s');
                            component.set('v.loading', false);
                        });


                    })
                    .catch(function(err) {
                        // error getting ntas
                        utils.error(err);
                        component.set('v.errorMessage', 'Error loading quote lines or available NTA\'s');
                        component.set('v.loading', false);
                    });
                })
                .catch(function(err) {
                   // error getting quote lines
                   utils.error(err);
                   component.set('v.errorMessage', 'Error loading quote lines or available NTA\'s');
                   component.set('v.loading', false);
                });

            })
            .catch(function(err) {
               // error getting quote lines
               utils.error(err);
               component.set('v.errorMessage', 'There was an error loading the mailing periods');
               component.set('v.loading', false);
            })
        }
    },

    setOutboundMarkets: function(component, event, helper) {
        // get outbound markets - params will have the franchise id(s)
        // on initial load, if there are NTAs selected, then we might want to pre-populate what is selected

        // TODO: handle outbound and outbound taxable individually!

        var params = event.getParams();
        var outboundMarkets = component.get('v.outboundMarkets');
        var outboundMarketsTaxable = component.get('v.outboundMarketsTaxable');
        utils.log('c:CPQ_EV_OutboundMarketSelected - params', params);
        var selectedJobIds = helper.getJobIdsFromSelectedNTAs(component.get('v.selectedNTAs', params.type));
        helper.getNTAByMarketFromFranchiseIds(component, params.franchiseAccountIds, selectedJobIds, component.get('v.mailingPeriods'))
        .then(function(markets) {
            if(params.type === 'outboundTaxable') {
                // If we are restricting available job mail dates, remove jobs outside range
                markets = helper.filterJobsOutsideDateRange(markets, component.get('v.outboundQuoteLineTaxable'), component.get('v.restrictNumDays'));
                component.set('v.outboundMarketsTaxable', markets);
            } else {
                // If we are restricting available job mail dates, remove jobs outside range
                markets = helper.filterJobsOutsideDateRange(markets, component.get('v.outboundQuoteLine'), component.get('v.restrictNumDays'));
                component.set('v.outboundMarkets', markets);
            }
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

        component.set('v.selectedNTAs', selectedNTAs);

        helper.updateAfterNTASelectionChange(component);

    },

    onClickMarket: function(component, event, helper) {
        utils.log('onClickMarket', event);
        $A.get("e.c:CPQ_EV_NTA_ClearSearchTerm").fire();
        var selectedJobIds = helper.getJobIdsFromSelectedNTAs(component.get('v.selectedNTAs'));
        var marketAndType = event.getSource().get('v.name').split('-');
        var marketId = marketAndType[0];
        var type = marketAndType[1]; // outbound or outboundTaxable
        helper.getNTAByMarketFromFranchiseIds(component, [marketId], selectedJobIds, component.get('v.mailingPeriods'))
        .then(function(markets) {
            if(type === 'outboundTaxable') {
                markets = helper.filterJobsOutsideDateRange(markets, component.get('v.outboundQuoteLineTaxable'), component.get('v.restrictNumDays'));
                component.set('v.outboundMarketsTaxable', markets);
            } else {
                markets = helper.filterJobsOutsideDateRange(markets, component.get('v.outboundQuoteLine'), component.get('v.restrictNumDays'));
                component.set('v.outboundMarkets', markets);
            }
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

    onSave: function(component, event, helper) {
        utils.log('onSave');

        // TODO: if no data changed, then we should not save and just redirect instead

        var selectedNTAs = component.get('v.selectedNTAs');
        var quoteId = component.get('v.quoteId');
        var quote = component.get('v.quote');

        var bundleQuoteLine = component.get('v.bundleQuoteLine');
        var localQuoteLine = component.get('v.localQuoteLine');
        var localQuoteLineTaxable = component.get('v.localQuoteLineTaxable');
        var outboundQuoteLine = component.get('v.outboundQuoteLine');
        var outboundQuoteLineTaxable = component.get('v.outboundQuoteLineTaxable');

        var sObjectName = component.get('v.sObjectName').toLowerCase();
        var recordId = component.get('v.recordId');
        var isClassicUi = component.get('v.isClassicUi');
        // For dist updates, do not update quote lines and also trigger a queue record update upon save
        var skipQuoteLineUpdates = _.isString(sObjectName) && sObjectName.includes('contract') && recordId ? true : false;
        var pushQueueUpdate = skipQuoteLineUpdates;
        var isFromQuote = sObjectName.includes('sbqq__quote__c');

        // Used to track if dates changed
        var originalQuoteLines = [];
        if(localQuoteLine) { originalQuoteLines.push(localQuoteLine); }
        if(localQuoteLineTaxable) { originalQuoteLines.push(localQuoteLineTaxable); }
        if(outboundQuoteLine) { originalQuoteLines.push(outboundQuoteLine); }
        if(outboundQuoteLineTaxable) { originalQuoteLines.push(outboundQuoteLineTaxable); }


        var payload = helper.prepareSavePayload(
            selectedNTAs,
            quoteId,
            bundleQuoteLine,
            localQuoteLine,
            localQuoteLineTaxable,
            outboundQuoteLine,
            outboundQuoteLineTaxable,
            skipQuoteLineUpdates,
            pushQueueUpdate
        );
        utils.log('payload', payload);

        var saveAllowed = helper.checkIfSaveAllowed({
            quoteStatusesAllowDateChange: component.get('v.quoteStatusesAllowDateChange'),
            isFromQuote: isFromQuote,
            quoteStatus: quote ? quote.SBQQ__Status__c : null,
            originalQuoteLines: originalQuoteLines,
        }, payload);

        if(saveAllowed) {
            // SAVE ALLOWED
            component.set('v.loading', true);

            helper.saveChanges(component, payload)
            .then(function(results) {
                utils.log('results', results);

                if(isClassicUi) {
                    // redirect back to the dist selection page
                    window.location.replace('/apex/c__CPQ_ViewDistributionModal?id=' + quoteId + '&c__skipWarningMsg=true');
                } else {
                    helper.getRedirectUrlEv(quoteId, sObjectName, recordId).fire();
                }

            })
            .catch(function(err) {
                utils.log('error', err);
                component.set('v.loading', false);

                if(isClassicUi) {
                      component.set('v.errorMessage', 'There was an error saving the distribution records, please contact a Valpak administrator.');
                } else {
                    var toastEvent = $A.get("e.force:showToast");
                    toastEvent.setParams({
                        duration: 15000,
                        type: 'error',
                        mode: 'dismissible',
                        message: 'There was an error saving the distribution records, please contact a Valpak administrator.',
                    });
                    toastEvent.fire();
                }
            });
        } else {
            // SAVE NOT ALLOWED
            var errorMessage = isFromQuote
                ? 'The changes you have made would cause a change to the start or end dates of one or more quote lines. This change is not allowed for the current quote status. Please change the status to Draft before making this change.'
                : 'The changes you have made would cause a change to the start or end dates. This change is not allowed for a finalized contract. Please perform an amendment to make this change.';

            component.set('v.errorMessage', errorMessage);
        }

    },

    onCancel: function(component, event, helper) {
        utils.log('onCancel');
        var cancelModal = component.find('cancel-modal');
        cancelModal.activateModal(true, component.get('v.quoteId'), component.get('v.sObjectName'), component.get('v.recordId'), component.get('v.isClassicUi'));
    },
})

// https://valpak--sfatg.lightning.force.com/one/one.app#/n/Quote_Line_NTA_Selection?quoteId=a3J2a0000000G2VEAU