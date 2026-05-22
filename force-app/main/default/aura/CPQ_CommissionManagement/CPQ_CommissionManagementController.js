/**
 * Created by aturner on 2019-02-22.
 */
({
    doInit: function(component, event, helper) {
        helper.callApex(component, 'c.isAllowEditStaffAssignments', {})
            .then(function(AllowEditStaffAssignments) {
                if(AllowEditStaffAssignments) {
                    component.set('v.viewOnly', false);
                }
                helper.initializeData(component);
            })
            .catch(function() {
                helper.initializeData(component);
            });
    },

    /**
     * Reset all data back to original values
     * @param component
     * @param event
     * @param helper
     */
    onResetChanges: function(component, event, helper) {
        var resetActive = component.get('v.resetActive');
        if (!resetActive) {
            component.set('v.resetActive', true);
            // Turn of resetActive after 10 seconds if user has not confirmed
            setTimeout($A.getCallback(function() {
                if (component.get('v.resetActive')) {
                    component.set('v.resetActive', false);
                }
            }), 5000);
        } else {
            // Reset all changes
            var commissionModelsBackup = component.get('v.commissionModelsBackup');
            component.set('v.resetActive', false);
            component.set('v.isDirty', false);
            component.set('v.commissionModels', JSON.parse(JSON.stringify(commissionModelsBackup)));
        }

    },

    onSave: function(component, event, helper) {
        var recordId = component.get('v.recordId');
        var sObjectName = component.get('v.sObjectName');
        var commissionModels = component.get('v.commissionModels');
        var hasError = helper.validateSave(commissionModels);
        utils.log('hasError', hasError);

        if (hasError) {
            component.set('v.commissionModels', commissionModels);
            component.set('v.saveError', true);
            component.set('v.saveSuccess', false);
            return;
        } else {
            // Validation passed, save records
            component.set('v.loading', true);

            helper.callApex(component, 'c.saveStaffDetailRecords', {
                recordId: recordId,
                sObjectName: sObjectName,
                commissionModelsJSON: JSON.stringify(commissionModels)
            })
                .then(function(results) {
                    component.set('v.saveError', false);
                    component.set('v.saveSuccess', true);
                    component.set('v.isDirty', false);
                    component.set('v.errorMessage', null);
                    helper.initializeData(component);
                })
                .catch(function(err) {
                    component.set('v.loading', false);
                    component.set('v.errorMessage', 'There was an error saving the staff assignment records, please contact a Vaplak Administrator.');
                });
        }

    },

    /**
     * Event handler
     * All lines from each commission row are checked to see if they are dirty
     * this is used to determine if the save button is enabled
     * @param component
     * @param event
     * @param helper
     */
    onCommissionModelsChanged: function(component, event, helper) {
        var isDirty = component.get('v.isDirty');
        var commissionModels = component.get('v.commissionModels');

        var newIsDirty = commissionModels.some(function(commissionModel) {
            return commissionModel.lines.some(function(commissionModelLine) {
                return commissionModelLine.isDirty;
            });
        });
        if (isDirty !== newIsDirty) {
            utils.log('setting isDirty to', newIsDirty);
            component.set('v.isDirty', newIsDirty);
        }

    }

});