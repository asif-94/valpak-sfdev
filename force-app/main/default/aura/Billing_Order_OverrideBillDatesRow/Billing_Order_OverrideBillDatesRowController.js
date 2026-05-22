/**
 * Created by austinturner on 10/4/18.
 */
({
    onDateChange: function(component, event, helper) {

        var item = component.get('v.item');
        var overrideDate = event.getSource().get('v.value');

        var params = { id: item.id, value: overrideDate }
        component
        .getEvent('Billing_Order_OverrideBillDatesChanged')
        .setParams(params)
        .fire();

    },
})