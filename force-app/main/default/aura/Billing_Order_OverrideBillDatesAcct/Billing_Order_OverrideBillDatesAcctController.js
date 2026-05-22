/**
 * Created by aturner on 10/25/18.
 */
({
    doInit: function(component, event, helper) {

        helper.callApex(component, {name: 'isLoggingEnabled'})
        .then(function(isLoggingEnabled) {
            utils.SHOW_LOG = isLoggingEnabled;
            utils.logInit();
        })
        .catch(function(err) { });

        helper.callApex(component, {name: 'getContractsForAccount', params: {accountId: component.get('v.recordId')}})
        .then(function(contracts) {
            console.log('contracts', contracts);
            contracts = contracts.map(function(contract) {
                return {
                    Id: contract.Id,
                    label: contract.ContractNumber + ' (' + contract.StartDate + ' - ' + contract.EndDate + ')',
                    record: contract,
                }
            })

            if(contracts.length > 0) {
                component.set('v.contracts', contracts);
                component.set('v.activeContract', contracts[0].Id);
            } else {
                component.set('v.errorMessage', 'There are no contracts for this account.');
            }
            component.set('v.loading', false);
        })
        .catch(function(err) {
            component.set('v.loading', false);
            component.set('v.errorMessage', 'There was an error loading the contracts for this account. Please contact an administrator');
            console.log(ex);
        });
    },

    onChange: function (component, event, helper) {
        component.set('v.activeContract', component.find('select').get('v.value'));
    },


})