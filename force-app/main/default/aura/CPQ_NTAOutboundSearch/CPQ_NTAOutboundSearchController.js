/**
 * Created by austinturner on 3/13/18.
 */
({
    doInit: function(component, event, helper) {

    },

    handleComboEvent: function(component, event, helper) {
        var params = event.getParams();
        utils.log('handleComboEvent - params', params);

        if(params.type === 'searchTermChanged') {
            component.set('v.comboLoading', true);
            var localFranchiseAcctId = component.get('v.localFranchiseAcctId') || null;
            var bundleQuoteLineId = component.get('v.bundleQuoteLineId') || null;
            helper.searchAccounts(component, params.searchTerm, localFranchiseAcctId, bundleQuoteLineId)
            .then(function(data) {
                component.set('v.items', data.map(function(rec) {
                    return {
                        record: rec,
                        name: rec.Id,
                        label: rec.ZVP_Franchise_Display_Name__c,
                    }
                }));
                component.set('v.comboLoading', false);
            })
            .catch(function(err) {
                utils.error('Error searching accounts', err);
                component.set('v.comboLoading', false);
            });
        } else if (params.type === 'selectedItemChanged') {
            component.set('v.comboLoading', false);
            if(params.selectedItem) {
                var franchiseAccountIds = [params.selectedItem.name];
                $A.get("e.c:CPQ_EV_OutboundMarketSelected").setParams({franchiseAccountIds: franchiseAccountIds, type: component.get('v.type')}).fire();
            }
        }
    },
})