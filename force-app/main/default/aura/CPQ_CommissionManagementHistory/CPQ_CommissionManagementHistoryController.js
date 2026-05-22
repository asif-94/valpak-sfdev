/**
 * Created by aturner on 2019-04-03.
 */
({
    doInit: function(component, event, helper) {

        var recordId = component.get('v.recordId');
        var sObjectName = component.get('v.sObjectName');

        if (recordId && sObjectName) {
            helper.callApex(component, 'c.getStaffSalesDetailHistory', {recordId: recordId, sObjectName: sObjectName})
                .then(function(staffDetailHistory) {
                    var data = helper.buildHistoryData(staffDetailHistory);
                    utils.log('history data', data);
                    component.set('v.data', data);
                    component.set('v.loading', false);
                })
                .catch(function(err) {
                    utils.log('Error fetching history', err);
                    component.set('v.loading', false);
                });
        }
    },

});