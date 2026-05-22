/**
 * Created by austin.turner on 2019-01-29.
 */
({
    onSave: function(component, event, helper) {
        return new Promise($A.getCallback(function (resolve, reject) {

            var params = event.getParam('arguments');
            utils.log('onSave', params);

            var bundleQuoteLine = params.data.bundleQuoteLine;
            var localQuoteLine = params.data.localQuoteLine;
            var outboundQuoteLine = params.data.outboundQuoteLine;
            var bulkQuoteLine = params.data.bulkQuoteLine;
            var supplementsQuoteLine = params.data.supplementsQuoteLine;

            var sObjectName = params.data.sObjectName;
            var recordId = params.data.recordId;        // Current Id
            var versions = params.data.versions;
            var selectedNTAsByVersion = params.data.selectedNTAsByVersion;
            var existingSelectedNtas = params.data.existingSelectedNtas || {};
            var versionsIdsToDelete = params.data.versionsIdsToDelete || [];
            var origSalesLineHeader = params.data.origSalesLineHeader;
            var currentSalesLineHeader = params.data.currentSalesLineHeader;
            var quoteStatusesAllowDateChange = params.data.quoteStatusesAllowDateChange;
            var isFromQuote = params.data.isFromQuote;
            var originalQuoteLines = params.data.originalQuoteLines;
            var skipQuoteLineUpdates = params.data.skipQuoteLineUpdates;
            var pushQueueUpdate = params.data.pushQueueUpdate;
            var quoteStatus = params.data.quoteStatus;
            var versionError;
            // Check Version Names are Not Blank and Not V1,V2,...(if more than 1
            /*
            versions.forEach(function(version) {
                if ( !version.name ){
                    versionError = 'Version Name required. Fill Correct Version Name:' + version.key;
                }

            });
            if (versionError){
                return reject({
                    code: 'NO_SAVE_ALLOWED',
                    message:versionError
                });
                exit;
            }

        */

            /*
            if ( versions && versions.length >= 1){
                versions.forEach(function(version) {
                    if ( !version.name || version.name.length < 2) {
                        versionError = 'Version Name must be a minimum of two characters. Fix Version Name:'  + version.key;
                    }
                  //  if ( version.name.toUpperCase().search(/V[0-9]/g) === 0 ){
                  //      versionError = 'Invalid Version Names(V1,V2...Not Allowed). Fix Version Name:'  + version.key;
                  //  }

                });
            }
            */

            versions.forEach(function(version) {
                if ( !version.name ) {
                    versionError = 'Version Name is Required for Line : '  + version.key;
                }
            });
            if (versionError){
                return reject({
                    code: 'NO_SAVE_ALLOWED',
                    message: versionError
                });
                exit;
            }


            var earliestAndLatestDates = helper.getEarliestAndLatestDates(component, versions, selectedNTAsByVersion);

            var saveAllowed = helper.checkIfSaveAllowed(
                quoteStatusesAllowDateChange,
                isFromQuote,
                quoteStatus,
                originalQuoteLines,
                earliestAndLatestDates
            );

            if(!saveAllowed) {
                var errorMessage = isFromQuote
                    ? 'The changes you have made would cause a change to the start or end dates of one or more quote lines. This change is not allowed for the current quote status. Please change the status to Draft before making this change.'
                    : 'The changes you have made would cause a change to the start or end dates. This change is not allowed for a finalized contract. Please perform an amendment to make this change.';

                return reject({
                    code: 'NO_SAVE_ALLOWED',
                    message: errorMessage
                });
            } else {

                // TODO: populate ntaSelectionIdsToDelete
                var ntaSelectionUpsertIdsToDelete = helper.getNtaSelectionUpsertIdsToDelete(existingSelectedNtas, selectedNTAsByVersion);
                utils.log('ntaSelectionUpsertIdsToDelete', ntaSelectionUpsertIdsToDelete);

                helper.saveNtaSelections(component, {
                    bundleQuoteLine: bundleQuoteLine,
                    localQuoteLine: localQuoteLine,
                    outboundQuoteLine: outboundQuoteLine,
                    bulkQuoteLine: bulkQuoteLine,
                    supplementsQuoteLine: supplementsQuoteLine,
                    sObjectName: sObjectName,
                    recordId: recordId,
                    versions: versions,
                    selectedNTAsByVersion: selectedNTAsByVersion,
                    versionsIdsToDelete: versionsIdsToDelete,
                    ntaSelectionUpsertIdsToDelete: ntaSelectionUpsertIdsToDelete,
                    origSalesLineHeader: origSalesLineHeader,
                    currentSalesLineHeader: currentSalesLineHeader,
                    skipQuoteLineUpdates: skipQuoteLineUpdates,
                    pushQueueUpdate: pushQueueUpdate,
                    earliestDate: earliestAndLatestDates.earliestDate,
                    latestDate: earliestAndLatestDates.latestDate,
                    earliestLocalDate: earliestAndLatestDates.earliestLocalDate,
                    earliestOutboundDate: earliestAndLatestDates.earliestOutboundDate,
                    localLinePrintQty: earliestAndLatestDates.localLinePrintQty,
                    outboundLinePrintQty: earliestAndLatestDates.outboundLinePrintQty,
                    bulkLinePrintQty: earliestAndLatestDates.bulkLinePrintQty,
                    supplementsLinePrintQty: earliestAndLatestDates.supplementsLinePrintQty
                })
                .then(function(results) {
                    resolve(results);
                })
                .catch(function(err) {
                    utils.log('Error saving NTA Selections', err);
                    reject(err);
                });
            }

        }));
    }
});