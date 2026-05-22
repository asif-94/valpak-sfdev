/**
 * Created by austinturner on 10/12/18.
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
            if(component.get('v.simpleRecord').ChargentOrders__Payment_Method__c == 'Check (Paper)') {
                component.set('v.message', 'Use Log Reversal button to process paper check and cash refunds.');
                component.set('v.isError', true);
            }
            
            if(component.get('v.simpleRecord').ChargentOrders__Amount_available_for_Refund__c <= 0) {
                component.set('v.message', 'This payment has already been fully refunded.');
                component.set('v.isError', true);
            }
        }
    },

    onSave: function(component, event, helper) {
        // Need to create refund
        var params = {transactionId: component.get('v.simpleRecord').Id, amount: component.get('v.amount')};
        component.set('v.loading', true);
        component.set('v.isError', false);
        component.set('v.message', null);

        utils.log('params', params);
        helper.callApex(component, {name: 'processRefund', params})
        .then(function(refundResults) {
            utils.log(refundResults);
            component.set('v.loading', false);
            component.set('v.message', refundResults.Message.replace('\r\n', ' '));

            component.set('v.isError', refundResults.Status !== 'OK');
        })
        .catch(function(err) {
            utils.log('err', err);
            component.set('v.loading', false);
            component.set('v.isError', true);
            component.set('v.message', 'There was an error processing the refund, please contact a Valpak Administrator');
        });
    },
})