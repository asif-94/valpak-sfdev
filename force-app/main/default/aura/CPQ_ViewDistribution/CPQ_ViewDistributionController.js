({
    doInit: function(component, event, helper) {

        helper.callApex(component, 'c.getNtaDistCustomSettings')
        .then(function(distCustomSettings) {
            utils.SHOW_LOG = distCustomSettings.ZVP_NTA_Distribution_Debug_Logging__c;
            utils.logInit();
        })
        .catch(function(err) { });

        var recordId = component.get('v.recordId');
        component.set('v.loading', true);

        var sObjectName = component.get('v.sObjectName');
        var isClassicUi = component.get('v.isClassicUi');

        if(sObjectName === utils.CONSTANTS.SOBJECT_NAMES.CONTRACT) {

            // helper.getNtaSelectionsForContract(component, recordId)
            helper.callApex(component, 'c.getNtaSelectionsForContract', {contractId: recordId})
            .then(function(subscriptionData) {
                subscriptionData = helper.createSubscriptionData(subscriptionData);
                var ntaDistData = helper.prepareDataFromSubscriptions(subscriptionData, sObjectName, recordId, isClassicUi);
                utils.log('ntaDistData', ntaDistData);
                component.set('v.ntaDistData', ntaDistData);
                component.set('v.loading', false);
            })
            .catch(function(err) {
                utils.log('ERR', err);
                component.set('v.loading', false);
                component.set('v.hasError', true);
                component.set('v.errorMessage', 'There was an error processing the distribution data, please contact a Valpak administrator. Error: ' + err.message);
            });

            helper.checkForOpenAmendmentQuotes(component, recordId)
            .then(function(openAmendmentQuotes) {
                // DEPRECATED - Distribution remains unlocked during open amendments
                // component.set('v.allowDistUpdate', openAmendmentQuotes.length === 0);
                component.set('v.openAmendmentQuotes', openAmendmentQuotes);
            })
            .catch(function(err) {
                component.set('v.hasError', true);
                component.set('v.errorMessage', 'There was an error checking for open amendment quotes, please contact an administrator for assistance. Error: ' + err.message);
            });
        } else if(sObjectName === utils.CONSTANTS.SOBJECT_NAMES.QUOTE) {

            // helper.getNtaSelectionsForQuote(component, recordId)
            helper.callApex(component, 'c.getNtaSelectionsForQuote', {quoteId: recordId})
            .then(function(quoteLineData) {
                quoteLineData = helper.createQuoteLineData(quoteLineData)
                var ntaDistData = helper.prepareDataFromQuoteLines(component,quoteLineData, sObjectName, recordId, isClassicUi);
                utils.log('ntaDistData', ntaDistData);
                component.set('v.ntaDistData', ntaDistData);
                component.set('v.loading', false);
            })
            .catch(function(err) {
                utils.log('ERR', err);
                component.set('v.loading', false);
                component.set('v.hasError', true);
                component.set('v.errorMessage', 'There was an error processing the distribution data, please contact a Valpak administrator. Error: ' + err.message);
            });

            helper.isQuoteDistChangeLocked(component, recordId)
            .then(function(isQuoteLocked) {
                if(isQuoteLocked) {
                    component.set('v.allowDistUpdate', false);
                }
            })
            .catch(function(err) {
                component.set('v.hasError', true);
                component.set('v.errorMessage', 'There was an error checking the quote status, please contact an administrator for assistance. Error: ' + err.message);
            });

        } else {
            component.set('v.hasError', true);
            component.set('v.errorMessage', 'This component does not support ' + sObjectName + '.');
        }


    },

    navigateToQuote: function(component, event, helper) {
        var navEvt = $A.get("e.force:navigateToSObject");
        navEvt.setParams({
            "recordId": event.target.id,
            isredirect: true,
        });
        navEvt.fire();
    },


    navigateToQuote: function(component, event, helper) {
        var navEvt = $A.get("e.force:navigateToSObject");
        navEvt.setParams({
            "recordId": event.target.id,
            isredirect: true,
        });
        navEvt.fire();
    },

    onCancel: function(component, event, helper) {
    var qleURL = component.get('v.qleURL');
    if ( qleURL === undefined){
        qleURL = '/lightning/r/SBQQ__Quote__c/' + component.get('v.recordId') + '/view';
    }
    //qleURL = 'https://valpak--sfdev--sbqq.sandbox.vf.force.com/apex/sb?id=a32040000002IqF#quote/le?qId=a32040000002IqF';
    qleURL = qleURL.replace('--c','--sbqq');
    window.location.replace(qleURL);
    }

})