/**
 * Created by austinturner on 10/24/18.
 */
({

    doInit: function(component, event, helper) {

        helper.callApex(component, {name: 'isLoggingEnabled'})
        .then(function(isLoggingEnabled) {
            utils.SHOW_LOG = isLoggingEnabled;
            utils.logInit();
        })
        .catch(function(err) { });
    },

    recordUpdated: function(component, event, helper) {
        var changeType = event.getParams().changeType;

        if (changeType === "LOADED") {
            component.set('v.recAlreadyPrimary', component.get('v.simpleRecord').ZVP_Primary__c);
        }
    },

    onSave: function(component, event, helper) {

        component.set('v.loading', true);
        var chargentOrder = component.get('v.simpleRecord');

        var params = {
            accountId: chargentOrder.ChargentOrders__Account__c,
            orderId: chargentOrder.Id,
        };

        helper.callApex(component, {name: 'markOrderAsPrimary', params})
        .then(function() {

            // Record already saved, but we want to be sure the other items on the page also know about change
            component.set('v.simpleRecord', component.get('v.simpleRecord').ZVP_Primary__c = true);
            component.find("recordHandler").saveRecord($A.getCallback(function(saveResult) {
                $A.get("e.force:closeQuickAction").fire();
                component.set('v.loading', false);
            }));
        })
        .catch(function(err) {
            utils.log('err', err);
            component.set('v.error', 'There was an error setting this record as primary.');
            component.set('v.loading', false);

        });

    },

})