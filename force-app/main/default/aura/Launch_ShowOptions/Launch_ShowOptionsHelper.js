/**
 * Created by pmelech on 9/26/2019.
 */

({
    getLaunchURL: function(component){
        var action = component.get('c.GetLaunchURL');

        action.setCallback(this, function(results) {
            if (results.getState() === 'SUCCESS') {
                var launchURL = results.getReturnValue();
                console.log(launchURL);
                component.set('v.launchURL', launchURL);
            } else {
                console.log('getLaunchURL ERROR', results.getError());
                $A.log('Errors', results.getError());
                let errors = results.getError();
                console.log(errors);
                let message = errors[0].message;
                component.set('v.errorMessage', message + '\n\r' +
                    'There was an error while initialing this screen. Please contact a Valpak Administrator.' );
            }
        });

        $A.enqueueAction(action);
    },

    getExistingLaunchCampaigns: function (component) {
        var action =component.get('c.GetExistingLaunchCampaignsByRecordId');

        action.setParams({
            'recordId': component.get('v.recordId'),
            'recordTypeName': component.get('v.sObjectName')
        });

        action.setCallback(this, function(results) {
            if (results.getState() === 'SUCCESS') {
                var launchCampaigns = results.getReturnValue();
                component.set('v.launchCampaigns', launchCampaigns);
                if( launchCampaigns.length < 1 ){
                    this.createNewLaunchCampaign(component);
                }else{
                    component.set('v.loading', false);
                }
            } else {
                console.log('GetExistingLaunchCampaignsByAccountId ERROR', results.getError());
                $A.log('Errors', results.getError());
                let errors = results.getError();
                console.log(errors);
                let message = errors[0].message;
                component.set('v.errorMessage', message + '\n\r' +
                    'There was an error locating Launch campaigns. Please contact a Valpak Administrator.' );
            }
        });

        $A.enqueueAction(action);
    },

    createNewLaunchCampaign: function (component) {
        var action = component.get('c.CreateNewLaunchCampaign');

        action.setParams({
            'recordId': component.get('v.recordId'),
            'recordTypeName': component.get('v.sObjectName')
        });

        action.setCallback(this, function(results) {
            if (results.getState() === 'SUCCESS') {
                var launchId = results.getReturnValue();
                console.log(launchId);

                this.redirectToLaunchCampaign(component, launchId);

                this.closeModal();
            } else {
                console.log('createNewLaunchCampaign ERROR', results.getError());
                $A.log('Errors', results.getError());
                let errors = results.getError();
                console.log(errors);
                let message = errors[0].message;
                component.set('v.errorMessage', message + '\n\r' +
                    'There was an error creating a new Launch campaign. Please contact a Valpak Administrator.' );
                component.set('v.loading', false);
            }
        });

        $A.enqueueAction(action);
    },


    redirectToLaunchCampaign: function(component, launchId) {
        var urlEvent = $A.get('e.force:navigateToURL');
        urlEvent.setParams({
            'url': component.get("v.launchURL") + '/market?id=' + launchId
        });
        urlEvent.fire();
    },


    closeModal: function(){
        $A.get("e.force:closeQuickAction").fire();
    }
});