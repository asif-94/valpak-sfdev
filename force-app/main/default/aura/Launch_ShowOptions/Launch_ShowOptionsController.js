/**
 * Created by pmelech on 9/26/2019.
 */

({
    doInit: function(component, event, helper) {
        helper.getExistingLaunchCampaigns(component);
        helper.getLaunchURL(component);
        //TODO: redirect to launch if no results
    },

    createNewLaunchCampaign: function (component, event, helper) {
        component.set('v.loading', true);
        helper.createNewLaunchCampaign(component);
    },

    closeModal: function(component, event, helper){
        helper.closeModal();
    },

    redirectToLaunchCampaign: function (component, event, helper) {
        helper.redirectToLaunchCampaign(component, event.target.id);
    }

});