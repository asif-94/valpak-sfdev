/**
 * Created by austin.turner on 2019-01-29.
 */
({
    /**
     * Helper method to call an apex mathod for the specific controller
     * @param component
     * @param methodName
     * @param params
     * @returns {Promise}
     */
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

    getUpsertId: function(versionId, jobNtaId) {
        return versionId + '-' + jobNtaId;
    },

    /**
     * Determine if a change is allowed based on if the dates of quote lines would be changed and the entry point
     * is from a contract
     * @param quoteStatusesAllowDateChange
     * @param isFromQuote
     * @param quoteStatus
     * @param originalQuoteLines
     * @param earliestAndLatestDates
     * @returns {boolean}
     */
    checkIfSaveAllowed: function (
        quoteStatusesAllowDateChange,
        isFromQuote,
        quoteStatus,
        originalQuoteLines,
        earliestAndLatestDates
    ) {
        // TODO: fixme!!
        return true;
    },

    /**
     * Get the earliest and latest dates as well as the updated print quantities
     * @param component
     * @param versions
     * @returns {{outboundLinePrintQty: number, latestDate: *, earliestDate: *, earliestOutboundDate: *, localLinePrintQty: number, earliestLocalDate: *}}
     */
    getEarliestAndLatestDates: function(component, versions, selectedNTAsByVersion) {

        var earliestDate;
        var latestDate;
        var earliestLocalDate; // push to server to have apex update quote lines
        var earliestOutboundDate; // push to server to have apex update quote lines
        var localLinePrintQty = 0; // push to server to have apex update quote lines
        var outboundLinePrintQty = 0; // push to server to have apex update quote lines
        var bulkLinePrintQty = 0; // push to server to have apex update quote lines
        var supplementsLinePrintQty = 0; // push to server to have apex update quote lines

        versions.forEach(function(version) {

            if(version.bulkQty) {
                bulkLinePrintQty += version.bulkQty;
            }

            if(version.supplementsQty) {
                supplementsLinePrintQty += version.supplementsQty;
            }

            var selectedNTAs = selectedNTAsByVersion[version.key];

            Object.keys(selectedNTAs.local).forEach(function(key) {
                selectedNTAs.local[key].selectedNTAData.forEach(function(jobAndNta) {
                    // Handle
                    try {
                        var mailDate = moment(jobAndNta.job.ZVP_MailDate__c, 'YYYY-MM-DD');
                        earliestLocalDate = earliestLocalDate && earliestLocalDate.isBefore(mailDate) ? earliestLocalDate : mailDate;

                        // set earliest overall date
                        earliestDate = earliestDate && earliestDate.isBefore(earliestLocalDate) ? earliestDate : earliestLocalDate;
                        latestDate = latestDate && latestDate.isAfter(mailDate) ? latestDate : mailDate;
                    } catch(ex) { }
                    // Skip updating quantity for versions that are being deleted
                    if(version.status !== utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE) {
                        localLinePrintQty += jobAndNta.jobNta.ZVP_NTA_Qty__c;
                        if(jobAndNta.isDoubleInsert) {
                            localLinePrintQty += jobAndNta.jobNta.ZVP_NTA_Qty__c;
                        }
                    }
                });
            });

            Object.keys(selectedNTAs.outbound).forEach(function(key) {
                selectedNTAs.outbound[key].selectedNTAData.forEach(function(jobAndNta) {
                    // Get the earliest date of all selected distributions
                    try {
                       var mailDate = moment(jobAndNta.job.ZVP_MailDate__c, 'YYYY-MM-DD');
                       earliestOutboundDate = earliestOutboundDate && earliestOutboundDate.isBefore(mailDate) ? earliestOutboundDate : mailDate;
                       // set earliest overall date
                       earliestDate = earliestDate && earliestDate.isBefore(earliestOutboundDate) ? earliestDate : earliestOutboundDate;
                       latestDate = latestDate && latestDate.isAfter(mailDate) ? latestDate : mailDate;
                    } catch(ex) { }
                    // Skip updating quantity for versions that are being deleted
                    if(version.status !== utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE) {
                        outboundLinePrintQty += jobAndNta.jobNta.ZVP_NTA_Qty__c;
                        if(jobAndNta.isDoubleInsert) {
                            outboundLinePrintQty += jobAndNta.jobNta.ZVP_NTA_Qty__c;
                        }
                    }
                });
            });

        });

        return {
            earliestDate: earliestDate,
            latestDate: latestDate,
            earliestLocalDate: earliestLocalDate,
            earliestOutboundDate: earliestOutboundDate,
            localLinePrintQty: localLinePrintQty,
            outboundLinePrintQty: outboundLinePrintQty,
            bulkLinePrintQty: bulkLinePrintQty,
            supplementsLinePrintQty: supplementsLinePrintQty
        }

    },

    /**
     * Compare existing NTAs to the changed that were made
     * NOTE: in some cases this change would be listed as "pending" instead of a full delete
     * In that case, we would NOT show the NTA Selection to the user.....
     * But if someone else then adds the NTA back - how will we know it was previously committed?
     * @param selectedNTAsByVersion
     * @param existingSelectedNtas
     */
    getNtaSelectionUpsertIdsToDelete: function(existingSelectedNtas, selectedNTAsByVersion) {
        var _self = this;

        var upsertIdsToDelete = [];

        Object.keys(existingSelectedNtas).forEach(function(versionKey) {
            if(selectedNTAsByVersion[versionKey]) {
                var version = existingSelectedNtas[versionKey].version;
                /**
                 * Compare the selected NTAs for local and outbound to the initially selected NTAs
                 */
                Object.keys(existingSelectedNtas[versionKey].local).forEach(function(jobNtaId) {
                     Object.keys(selectedNTAsByVersion[versionKey].local).forEach(function(marketKey) {
                        var jobNtaStillSelected = selectedNTAsByVersion[versionKey].local[marketKey].selectedNTAs.some(function(selectedJobNtaId) { return selectedJobNtaId === jobNtaId });
                         if(!jobNtaStillSelected) {
                             upsertIdsToDelete.push(_self.getUpsertId(version.Id, jobNtaId));
                         }
                    });
                });
                Object.keys(existingSelectedNtas[versionKey].outbound).forEach(function(jobNtaId) {

                    var jobNtaStillSelected = Object.keys(selectedNTAsByVersion[versionKey].outbound).some(function(marketKey) {
                        return selectedNTAsByVersion[versionKey].outbound[marketKey].selectedNTAs.some(function(selectedJobNtaId) { return selectedJobNtaId === jobNtaId });
                    });
                    if(!jobNtaStillSelected) {
                        upsertIdsToDelete.push(_self.getUpsertId(version.Id, jobNtaId));
                    }
                });
            } else {
                // Version was deleted - server will handle nta selection deletions
            }
        });

        Object.keys(selectedNTAsByVersion).forEach(function(versionKey) {

            if(_.isObject(existingSelectedNtas[versionKey])) {
                var selectedNTAs = selectedNTAsByVersion[versionKey];
                Object.keys(selectedNTAs.local).forEach(function(key) {
                    selectedNTAs.local[key].selectedNTAs.forEach(function(jobAndNta) {

                    });
                });
                Object.keys(selectedNTAs.outbound).forEach(function(key) {
                    selectedNTAs.outbound[key].selectedNTAs.forEach(function(jobAndNta) {});
                });
            }
        });

        return upsertIdsToDelete;
    },

    getNtaOwnershipByUpsertIds: function() {

    },

    saveNtaSelections: function(component, data) {
        utils.log('saveNtaSelections()', data);
        var _self = this;
        // Unwrap data into explicit variables
        var sObjectName = data.sObjectName;
        var recordId = data.recordId;
        var bundleQuoteLine = data.bundleQuoteLine;
        var localQuoteLine = data.localQuoteLine;
        var outboundQuoteLine = data.outboundQuoteLine;
        var bulkQuoteLine = data.bulkQuoteLine;
        var versions = data.versions;
        var versionsIdsToDelete = data.versionsIdsToDelete || [];
        var ntaSelectionUpsertIdsToDelete = data.ntaSelectionUpsertIdsToDelete || [];
        var selectedNTAsByVersion = data.selectedNTAsByVersion;
        var origSalesLineHeader = data.origSalesLineHeader;
        // Ensure we clone to remove object reference to original variable
        var currentSalesLineHeader = JSON.parse(JSON.stringify(data.currentSalesLineHeader));
        var skipQuoteLineUpdates = data.skipQuoteLineUpdates || false;
        var pushQueueUpdate = data.pushQueueUpdate || false;
        var earliestDate = data.earliestDate;
        var latestDate = data.latestDate;
        var earliestLocalDate = data.earliestLocalDate;
        var earliestOutboundDate = data.earliestOutboundDate;
        var localLinePrintQty = data.localLinePrintQty;
        var outboundLinePrintQty = data.outboundLinePrintQty;
        var bulkLinePrintQty = data.bulkLinePrintQty;
        var supplementsLinePrintQty = data.supplementsLinePrintQty;

        delete currentSalesLineHeader.Quote_Lines__r;

        // placeholder for versions and NTAs
        var versionAndNtas = [];

        // Prepare versions and NTAs
        /**
         * Map version to record (instead of version wrapper)
         */
        versions.forEach(function(versionWrapper) {

            if(versionWrapper.record.Id && versionWrapper.status === utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE) {
                // record is marked as deleted - we will not commit any of the NTA selection changes
                // They will all be marked as pending delete
                versionsIdsToDelete.push(versionWrapper.record.Id);

            } else if(versionWrapper.status === utils.CONSTANTS.VERSION_STATUS.PENDING_DELETE) {
                // record was marked as delete, BUT was never created - will not take any action
                return;
            } else {
                var version = {
                    Id: versionWrapper.record.Id, // might be null
                    ZVP_Sales_Line_Header__c: versionWrapper.record.ZVP_Sales_Line_Header__c,
                    ZVP_Short_Name__c: versionWrapper.record.ZVP_Short_Name__c,
                    ZVP_Pending_Add__c: versionWrapper.record.ZVP_Pending_Add__c,
                    ZVP_Pending_Delete__c: versionWrapper.record.ZVP_Pending_Delete__c,
                    ZVP_Pending_Short_Name__c: versionWrapper.name,
                    ZVP_Pending_Bulk_Quantity__c: versionWrapper.bulkQty,
                    ZVP_Pending_Supplements_Quantity__c: versionWrapper.supplementsQty,
                };

                var versionAndNta = {
                    versionToUpsert: version,
                    ntaSelectionsToUpsert: []
                };

                var selectedNTAs = selectedNTAsByVersion[versionWrapper.key];

                Object.keys(selectedNTAs.local).forEach(function (key) {
                    selectedNTAs.local[key].selectedNTAData.forEach(function (jobAndNta) {
                        var jobNta = jobAndNta.jobNta;
                        versionAndNta.ntaSelectionsToUpsert.push({
                            ZVP_JobNTA__c: jobNta.Id,
                            ZVP_Distribution_Version__c: version.Id, // could be null - server handles
                            ZVP_Double_Insert__c: jobAndNta.isDoubleInsert,
                            ZVP_NTA_Ownership__c: Array.isArray(jobAndNta.ntaOwnership) ? jobAndNta.ntaOwnership.join(';') : null,
                        });
                    });
                });

                Object.keys(selectedNTAs.outbound).forEach(function (key) {
                    selectedNTAs.outbound[key].selectedNTAData.forEach(function (jobAndNta) {
                        var jobNta = jobAndNta.jobNta;
                        versionAndNta.ntaSelectionsToUpsert.push({
                            ZVP_JobNTA__c: jobNta.Id,
                            ZVP_Distribution_Version__c: version.Id, // could be null - server handles
                            ZVP_Double_Insert__c: jobAndNta.isDoubleInsert,
                            ZVP_NTA_Ownership__c: Array.isArray(jobAndNta.ntaOwnership) ? jobAndNta.ntaOwnership.join(';') : null,
                        });
                    });
                });

                versionAndNtas.push(versionAndNta);
            }
        });


        if(versionAndNtas.length === 1) {
            // Because there is only one version, we want to make sure bulk/supplements quantity is fully allocated
            versionAndNtas[0].versionToUpsert.ZVP_Bulk_Quantity__c = bulkLinePrintQty || 0;
            versionAndNtas[0].versionToUpsert.ZVP_Supplements_Quantity__c = supplementsLinePrintQty || 0;
        }

        // Based on CPQ_NTALightningController.SaveNtaSelectionPayload
        var params = {
            sObjectName: sObjectName,
            recordId: recordId,
            bundleQuoteLine: bundleQuoteLine,
            localQuoteLine: localQuoteLine,
            outboundQuoteLine: outboundQuoteLine,
            bulkQuoteLine: bulkQuoteLine,
            earliestDate: utils.trimTimeFromDate(earliestDate),
            latestDate: utils.trimTimeFromDate(latestDate),
            earliestLocalDate: utils.trimTimeFromDate(earliestLocalDate),
            earliestOutboundDate: utils.trimTimeFromDate(earliestOutboundDate),
            pushQueueUpdate: skipQuoteLineUpdates,
            skipQuoteLineUpdates: pushQueueUpdate,
            origSalesLineHeader: origSalesLineHeader,
            currentSalesLineHeader: currentSalesLineHeader,
            versionsIdsToDelete: versionsIdsToDelete,
            ntaSelectionUpsertIdsToDelete: ntaSelectionUpsertIdsToDelete,
            versionAndNtas: versionAndNtas,
            localLinePrintQty: localLinePrintQty,
            outboundLinePrintQty: outboundLinePrintQty,
            bulkLinePrintQty: bulkLinePrintQty,
            supplementsLinePrintQty: supplementsLinePrintQty,
        };

        utils.log('params', params);

        return this.callApex(component, 'c.saveNTASelectionsSLH', {saveNtaSelectionPayloadJSON: JSON.stringify(params)});
    },

})