/**
 * Created by austin.turner on 2019-02-25.
 */
({
    doInit: function(component, event, helper) {

    },

    onToggleExpand: function(component, event, helper) {

        var commissionsModelRow = component.get('v.commissionsModelRow');
        commissionsModelRow.expanded = !commissionsModelRow.expanded;

        component.set('v.commissionsModelRow', commissionsModelRow);
    },

    copyToRemaining: function(component, event, helper) {
        utils.log('copyToRemaining()', event);
        var key = event.getParams().key;
        var commissionsModelRow = component.get('v.commissionsModelRow');

    },

    /**
     * Handler for event: CPQ_CommissionManagementDetailAction_EV
     * @param component
     * @param event
     *  Params: action (req), parentKey (req), detailKey (optional, based on action)
     * @param helper
     */
    handleDetailAction: function(component, event, helper) {
        utils.log('handleDetailAction', event.getParams().action, event.getParams());
        var commissionsModelRow = component.get('v.commissionsModelRow');
        var params = event.getParams();
        var action = params.action;
        var parentKey = params.parentKey;
        var detailKey = params.detailKey; // could be null

        var commissionsLineRow = commissionsModelRow.lines.find(function(currLine) {
            return currLine.key === parentKey;
        });

        // If clone, there will be additional lineRows to check
        var additionalCommissionsLineRowsToCheckforDirty = [];

        if (action === 'add') {
            var lastDetail = commissionsLineRow.details[commissionsLineRow.details.length - 1];
            var newDetail = JSON.parse(JSON.stringify(lastDetail));
            newDetail.key = '' + commissionsLineRow.nextDetailKey;
            newDetail.staffId = null;
            newDetail.staffName = null;
            newDetail.responsibilityPercent = '0';
            newDetail.overridePercent = null;
            newDetail.defaultplanPercent = null;
            newDetail.supplementalStaff = false;
            newDetail.staffSalesDetail = undefined;
            newDetail.selectedStaff = undefined;

            commissionsLineRow.details.push(newDetail);

            commissionsLineRow.nextDetailKey++;

            // If unified and not expanded, copy delete to remaining items
            if(commissionsModelRow.unifiedDetailLines && !commissionsModelRow.expanded) {
                helper.copyToRemaining(commissionsModelRow, 0);
            } else {
                commissionsModelRow.unifiedDetailLines = helper.checkIfUnifiedDetailLines(commissionsModelRow);
            }

        } else if (action === 'delete') {

            var detail = commissionsLineRow.details.find(function(detail) {
                return detail.key === detailKey;
            });

            if (detail.staffSalesDetail && detail.staffSalesDetail.Id) {
                // ensure no duplicate ids ever get added to list
                commissionsLineRow.detailIdsToDelete = _.union(commissionsLineRow.detailIdsToDelete, [detail.staffSalesDetail.Id]);
            }
            commissionsLineRow.details = commissionsLineRow.details.filter(function(detail) {
                return detail.key !== detailKey;
            });
            helper.validateRespPercentageAmounts(commissionsLineRow);

            // If unified and not expanded, copy delete to remaining items
            if(commissionsModelRow.unifiedDetailLines && !commissionsModelRow.expanded) {
                helper.copyToRemaining(commissionsModelRow, 0);
            } else {
                commissionsModelRow.unifiedDetailLines = helper.checkIfUnifiedDetailLines(commissionsModelRow);
            }

        } else if (action === 'clone') {

            var currIdx = commissionsModelRow.lines.findIndex(function(currItem) {
                return currItem.key === parentKey;
            });
            if (currIdx > -1) {
                helper.copyToRemaining(commissionsModelRow, currIdx);
                additionalCommissionsLineRowsToCheckforDirty = commissionsModelRow.lines.slice(currIdx + 1);
            }
            if(currIdx === 0) {
                commissionsModelRow.unifiedDetailLines = true;
            }
        } else if (action === 'change') {
            helper.validateRespPercentageAmounts(commissionsLineRow);
            // Data changed - If lines are unified and collapsed, copy values
            if(commissionsModelRow.unifiedDetailLines && !commissionsModelRow.expanded) {
                helper.copyToRemaining(commissionsModelRow, 0);
            } else {
                commissionsModelRow.unifiedDetailLines = helper.checkIfUnifiedDetailLines(commissionsModelRow);
            }
        } else {
            utils.warn('Invalid action, ignoring', action);
            return;
        }


        var oldIsDirtyVal = commissionsLineRow.isDirty;
        var isDirty = false;
        commissionsLineRow.isDirty = helper.checkIfDirty(commissionsModelRow, commissionsLineRow);
        isDirty = commissionsLineRow.isDirty;
        // If cloned, check all subsequent lines to see if clone updated lines
        additionalCommissionsLineRowsToCheckforDirty.forEach(function(currLine) {
            currLine.isDirty = helper.checkIfDirty(commissionsModelRow, currLine);
            if(currLine.isDirty) {
                isDirty = true;
            }
        });
        // This is used to indicate the number of rows the line should span (to show the date to the left of all detail rows)
        // deleted items are hidden, so this compensates for that case - if visibleDetailRows is null/undefined, then the detail length is used
        commissionsLineRow.visibleDetailRows = commissionsLineRow.details.filter(function(detail) { return !detail.flaggedForDelete}).length;

        utils.log('commissionsLineRow:', commissionsLineRow);
        utils.log('commissionsLineRow.details:', commissionsLineRow.details);

        component.set('v.commissionsModelRow', commissionsModelRow);

        if (oldIsDirtyVal !== isDirty) {
            utils.log('firing CPQ_CommissionManagementChanged_EV');
            component.getEvent('CPQ_CommissionManagementChanged_EV').fire();
        }

    }

});