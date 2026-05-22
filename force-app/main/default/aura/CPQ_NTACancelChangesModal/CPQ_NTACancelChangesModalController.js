/**
 * Created by austinturner on 4/9/18.
 */
({
    activateModal: function(component, event, helper) {
        component.set('v.active', event.getParam('arguments').isActive);
        component.set('v.quoteId', event.getParam('arguments').quoteId);
        component.set('v.sObjectName', event.getParam('arguments').sObjectName);
        component.set('v.recordId', event.getParam('arguments').recordId);
        component.set('v.isClassicUi', event.getParam('arguments').isClassicUi);
    },

    closeModal: function(component, event, helper) {
        if(!component.get('v.isLoading')) {
            component.set('v.active', false);
        }
    },

    onConfirm: function(component, event, helper) {
        // redirect
        var sObjectName = component.get('v.sObjectName');
        var recordId = component.get('v.recordId');
        var quoteId = component.get('v.quoteId');

        if(component.get('v.isClassicUi')) {
            window.location.replace('/apex/c__CPQ_ViewDistributionModal?id=' + quoteId + '&skipWarningMsg=true');
        } else {
            var urlEvent;
            if(sObjectName && recordId) {
                urlEvent = $A.get("e.force:navigateToSObject");
                urlEvent.setParams({ recordId: recordId });
            } else {
                urlEvent = $A.get("e.force:navigateToURL");
                urlEvent.setParams({ url: '/apex/sbqq__sb?id=' + quoteId });
            }
            urlEvent.fire();
        }

    },
})