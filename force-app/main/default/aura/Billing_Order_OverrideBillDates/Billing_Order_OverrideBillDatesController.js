/**
 * Created by austinturner on 10/4/18.
 */
({
    doInit: function(component, event, helper) {

        helper.initLog(component);
        helper.checkAuthorization(component);
        helper.initData(component);

    },

    handleRecordIdChange: function(component, event, helper) {
        component.set('v.loading', true);
        component.set('v.errorMessage', null);
        helper.initData(component, event.getParam("value"));
    },

    onDateChange: function(component, event, helper) {
        var params = event.getParams();
        var items = component.get('v.orderItemTree');
        var foundItem = items.find(function(item) { return item.id === params.id });
        helper.setOverrideOnChildrenAndRevisions(helper, foundItem, params.value);

        component.set('v.orderItemTree', items);
    },

    onCheck: function(component, event, helper) {
        var includeCompl = component.get('v.includeCompleted');
        console.log('oncheck includeCompl' + includeCompl);
        var items = component.get('v.orderItemTreeAll');
        helper.filterCompleted(component, items, includeCompl);
    },

    onUndo: function(component, event, helper) {
        component.set('v.errorMessage', null);
        var items = component.get('v.orderItemTree');
        helper.onUndo(component, helper, items);
        component.set('v.orderItemTree', items);
    },

    onSave: function(component, event, helper) {
        component.set('v.errorMessage', null);
        var items = component.get('v.orderItemTree');
        component.set('v.loading', true);

        helper.save(component, helper, items);
    },
    onInvoiceNow: function(component, event, helper) {
        
        component.set('v.loading', true);
        helper.InvoiceNow(component, event, helper);
        
    },
})