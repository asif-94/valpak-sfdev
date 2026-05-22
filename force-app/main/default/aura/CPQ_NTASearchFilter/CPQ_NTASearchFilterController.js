/**
 * Created by austinturner on 3/19/18.
 */
({
    doInit: function(component, event, helper) {

        var onFilterChangeDebounce = function(component, event, helper) {
            console.log('debouncing input');
            var params = {
                jobNtaFilter: event.getSource().get('v.value'),
                mailFromFilter: component.get('v.mailFromFilter'),
                mailToFilter: component.get('v.mailToFilter'),
                showSelected: component.get('v.showSelected'),
            }
            component
            .getEvent('CPQ_EV_NTAFilterChange')
            .setParams(params)
            .fire();
        }
        window.onFilterChangeImmediate = onFilterChangeDebounce;
        window.onFilterChangeDebounce = _.debounce($A.getCallback(onFilterChangeDebounce), 100, { leading: false, maxWait: 500 });

    },

    onFilterChange: function(component, event, helper) {
        var params = {
            jobNtaFilter: component.get('v.jobNtaFilter'),
            mailFromFilter: component.get('v.mailFromFilter'),
            mailToFilter: component.get('v.mailToFilter'),
            showSelected: component.get('v.showSelected'),
        }

        if(event.getSource().get('v.name') === 'jobNtaFilter') {
//            params.jobNtaFilter = event.getSource().get('v.value');
            // Debounce user input to avoid filter delay
            window.onFilterChangeDebounce.cancel();
            window.onFilterChangeDebounce(component, event, helper);
            component.set('v.jobNtaFilter', event.getSource().get('v.value'));
            return;
        }
        if(event.getSource().get('v.name') === 'mailFromFilter') {
            params.mailFromFilter = event.getSource().get('v.value');
        }
        if(event.getSource().get('v.name') === 'mailToFilter') {
            params.mailToFilter = event.getSource().get('v.value');
        }
        if(event.getSource().get('v.name') === 'showSelected') {
            params.showSelected = event.getSource().get('v.checked');
        }
        component
        .getEvent('CPQ_EV_NTAFilterChange')
        .setParams(params)
        .fire();
    },

})