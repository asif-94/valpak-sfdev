/**
 * Created by austin.turner on 2019-05-13.
 */

({
    doInit: function(component, event, helper) {
        component.set('v.AccountSelected', false);
        var selectedvalues = component.get('v.values');
        var bundleAccountId = component.get('v.bundleAccountId');
        //console.log('selectedvalues ' + selectedvalues );
        //console.log('bundleAccountId ' + bundleAccountId );
        if (selectedvalues.includes(bundleAccountId) ) {
            component.set('v.AccountSelected', true); 
        }
        component.set('v.previousValues', selectedvalues);
       // helper.copyValuesToPrevValues(component, selectedvalues)
    },
    toggle: function(component, event, helper) {
        
        var id = component.get('v.id');
        console.log('toggle ' + id  );
        var openNtaOwnershipPopoverId = component.get('v.openNtaOwnershipPopoverId');
        // if already open, close - if not open then indicate this is the active popover
        if( openNtaOwnershipPopoverId === id) {
            component.set('v.openNtaOwnershipPopoverId', null);
        } else {
            component.set('v.openNtaOwnershipPopoverId', id);
        }
    },

    handleChange: function(component, event, helper) {
        var values = event.getParam('value');

        //component.set('v.errormessage','');
        if (values.length === 0) {
            values.push('');
        }

        /**
         * Remove "All" if there are multiple items selected
        
        if (values.length > 1) {
            var allJustAdded = helper.allWasJustAdded(component, values);
            if(allJustAdded) {
                values = [''];
            } else {
                var containsAll = helper.containsAll(values);
                if(containsAll) {
                    values = values.filter(helper.notAllPredicateFn);
                }
            }
        }
        */ 
        var previousValues = component.get('v.previousValues');
        var bundleAccountId = component.get('v.bundleAccountId');
        let Newadded = values.filter(x => !previousValues.includes(x));
        let Oldremoved = previousValues.filter(x => !values.includes(x));
        console.log('Newadded ' + Newadded);
        console.log('Oldremoved ' + Oldremoved);
        console.log('bundleAccountId ' + bundleAccountId);
        if ( (Newadded.length > 0 && ! Newadded.includes(bundleAccountId) ) ||
            (Oldremoved.length > 0 && ! Oldremoved.includes(bundleAccountId) ) ){
            values = previousValues;        // Assign Back
            alert('Other Account Changes NOT Allowed.' ); 
            //component.set('v.errormessage','Other Account Changes NOT Allowed.' );
            
            /*
            var toastEvent = $A.get("e.force:showToast");
            toastEvent.setParams({
                "title": "NTA Ownership",
                "type" : "error",
                "mode": "dismissible",
                "message": "Other Account Changes NOT Allowed."
            });
            toastEvent.fire();
            */
        }
        

        component.set('v.values', values);
        component.set('v.previousValues', values);
        //helper.copyValuesToPrevValues(component, values);
        // fire change event to tell parent the data changed
        $A.enqueueAction(component.get('v.onchange'));
    },
/*
    handleNtaOwnershipAction: function(component, event, helper) {
        var params = event.getParams();
        if(params.action === 'opened' && component.get('v.visible') && params.id !== component.get('v.id')) {
            component.set('v.visible', false);
        }
    },
    */
});