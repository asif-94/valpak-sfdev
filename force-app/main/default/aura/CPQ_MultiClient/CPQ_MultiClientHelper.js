/**
 * Created by aturner on 2019-03-26.
 */
({
    callApex: function(component, methodName, params) {
        return new Promise(
            $A.getCallback(function(resolve, reject) {
                var action = component.get(methodName);

                if (params) {
                    action.setParams(params);
                }

                action.setCallback(this, function(results) {
                    utils.log(methodName + ' results', results);
                    if (results.getState() === 'SUCCESS') {
                        utils.log('results:', results.getReturnValue());
                        resolve(results.getReturnValue());
                    } else if (results.getState() === 'ERROR') {
                        utils.log('getQuoteLines() ERROR', results.getError());
                        $A.log('Errors', results.getError());
                        reject(results.getError());
                    }
                });
                $A.enqueueAction(action);
            })
        );
    },

    fetchSalesLineHeaders: function(component) {
        var productId = component.get('v.productId');
        var franchiseId = component.get('v.franchiseId');
        var recordId = component.get('v.recordId');
        var salesLineHeader = component.get('v.salesLineHeader');
        var existingSlhId = salesLineHeader && salesLineHeader.ZVP_Multi_Client_Flag__c ? salesLineHeader.Id : null;

        utils.log('productId', productId);
        utils.log('franchiseId', franchiseId);
        utils.log('recordId', recordId);
        
        var helper = this;

        this.callApex(component, 'c.getMultiClientSLHList', {
            productId: productId,
            franchiseId: franchiseId,
            recordId:recordId,
            currSlhId:salesLineHeader.Id
        })
            .then(function(slhList) {
                utils.log('sales line headers', slhList);

                var filteredSLHList = slhList.filter(function(slh) {
                    return slh.Quote_Lines__r != null;
                });

                utils.log('filtered slh list', filteredSLHList);

                var options = filteredSLHList.map(function(slh) {
                    return {
                        name: slh.Id,
                        label: slh.ZVP_Short_Name__c,
                        record: slh,
                        hasAcceptedQuotes: slh.Quote_Lines__r.some(function(ql) {
                            return ql.SBQQ__Quote__r.SBQQ__Status__c === 'Accepted';
                        }),
                        class: ''
                    };
                });

                utils.log('slh options', options);
                component.set('v.existingSLHListOptions', options);

                /**
                 * If the current SLH is a multi-client deal, find the option in the list and set as selected item
                 */
                if (existingSlhId) {
                    var selectedItem = options.find(function(slh) {
                        return slh.name === existingSlhId;
                    });
                    component.set('v.selectedItem', selectedItem);
                    component.set('v.radioValue', 'existingmcdeal');
                }
            })
            .catch(function(err) {
            });
    }
});