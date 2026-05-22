/**
 * Created by austin.turner on 2019-03-01.
 */
({

    onToggleExpand: function(component, event, helper) {
        component.getEvent('CPQ_CommissionManagementExpand_EV').fire();
    },

    addDetail: function(component, event, helper) {

        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'add',
            parentKey: component.get('v.commissionsLineRow').key,
        }).fire();

    },

    deleteDetail: function(component, event, helper) {

        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'delete',
            parentKey: component.get('v.commissionsLineRow').key,
            detailKey: component.get('v.commissionDetailRow').key,
        }).fire();

    },

    copyToRemaining: function(component, event, helper) {

        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'clone',
            parentKey: component.get('v.commissionsLineRow').key,
            detailKey: component.get('v.commissionDetailRow').key,
        }).fire();
    },

    // UNUSED - Commented code in component template
    onSupplementalStaff: function(component, event, helper) {
        var commissionDetailRow = component.get('v.commissionDetailRow');
        if(commissionDetailRow.supplementalStaff) {
            commissionDetailRow.responsibilityPercent = 100;
        }
        component.set('v.commissionDetailRow', commissionDetailRow);
        // validate percentage of all detail rows and check if dirty
        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'change',
            parentKey: component.get('v.commissionsLineRow').key,
            detailKey: component.get('v.commissionDetailRow').key,
        }).fire();
    },

    onRespPercentChange: function(component, event, helper) {
        // validate percentage of all detail rows and check if dirty
        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'change',
            parentKey: component.get('v.commissionsLineRow').key,
            detailKey: component.get('v.commissionDetailRow').key,
        }).fire();
    },

    onOverridePercentage: function(component, event, helper) {
        // validate percentage of all detail rows and check if dirty
        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'change',
            parentKey: component.get('v.commissionsLineRow').key,
            detailKey: component.get('v.commissionDetailRow').key,
        }).fire();
    },

    onDateChange: function(component, event, helper) {
        // validate percentage of all detail rows and check if dirty
        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'change',
            parentKey: component.get('v.commissionsLineRow').key,
            detailKey: component.get('v.commissionDetailRow').key,
        }).fire();
    },
    onNotesChange: function(component, event, helper) {
        // validate percentage of all detail rows and check if dirty
        component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
            action: 'change',
            parentKey: component.get('v.commissionsLineRow').key,
            detailKey: component.get('v.commissionDetailRow').key,
        }).fire();
    },

    

    handleComboEvent: function(component, event, helper) {
        utils.log('handleComboEvent', event);
        var commissionDetailRow = component.get('v.commissionDetailRow');
        var params = event.getParams();
        if(params.type === 'searchTermChanged') {
            return;
        }
        var fireEvent = false;

        if(params.selectedItem) {
            fireEvent = true;
            commissionDetailRow.staffId = params.selectedItem.name;
            commissionDetailRow.staffName = params.selectedItem.label;
            commissionDetailRow.selectedStaff = params.selectedItem;
            component.set('v.commissionDetailRow', commissionDetailRow);

            // validate percentage of all detail rows and check if dirty

        } else if(commissionDetailRow.staffId) {
            fireEvent = true;
            commissionDetailRow.staffId = null;
            commissionDetailRow.staffName = null;
            commissionDetailRow.selectedStaff = null;
            component.set('v.commissionDetailRow', commissionDetailRow);
        }

        if(fireEvent) {
            component.getEvent('CPQ_CommissionManagementDetailAction_EV').setParams({
                action: 'change',
                parentKey: component.get('v.commissionsLineRow').key,
                detailKey: component.get('v.commissionDetailRow').key,
            }).fire();
        }
    }
    
    /*,

    handleStaffChange: function (cmp, event) {
        // This will contain the string of the "value" attribute of the selected option
        var params = event.getParams();
        console.log('params: ' + JSON.stringify(params));
        var selectedOptionValue = event.getParam("value");

        console.log('selectedOption: ' + selectedOptionValue)
    }
*/


});