({
	ContactsUpdate : function(component, event, helper) {
       // console.log('Contacts Data:' + component.get("v.tabledatacontacts" ));
        console.log('ContactsUpdate');

        if ( component.get("v.tabledatacontacts" ) == '') {
           // window.alert( component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' No Contatcs Data File Loaded');
           helper.showToast(component,'Error', component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' No Contatcs Data File Loaded', 'sticky', 'error');
        }
        
        console.log( component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' Data Update Process Started...')
        //console.log(JSON.stringify(component.get("v.tabledatacontacts")));
        var action = component.get("c.updateContactsData");
        action.setParams({
            franchiseid: component.get("v.selectedFranId"),
            selectedTab: component.get("v.selectedTab"),
            selectedItem: component.get("v.selectedItem") ,
            contactsData: component.get("v.tabledatacontacts")   
        });
        action.setCallback(this, function(result){

            let state = result.getState();
            console.log(state);
            if (state === "SUCCESS") {
                helper.showToast(component,'Success', 'Process Queued:' + result.getReturnValue(), 'sticky', 'success');
             // helper.showToast(component,'Success', 'Process Completed', 'dismissable', 'success');
            }
            else if (state === "ERROR") {
                let errors = result.getError();
                console.log(errors);
                //window.alert(errors[0].message);
                helper.showToast(component,'Error', errors[0].message, 'sticky', 'error');
            }
            component.set('v.spinner', false);
        });
        $A.enqueueAction(action);
        
	},
 
    loadfuturePayCredits: function(component, event, helper) {
        console.log('loadfuturePayCredits' + component.get("v.datafuturepay"));

        if ( component.get("v.datafuturepay") == '') {
            helper.showToast(component,'Error', component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' No Future Payment File Loaded', 'sticky', 'error');
            return;
        }

        console.log( component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' Data Update Process Started...')
        
        var action = component.get("c.loadfuturePayCredits");
        action.setParams({
            franchiseid: component.get("v.selectedFranId"),
            selectedTab: component.get("v.selectedTab"),
            selectedItem: component.get("v.selectedItem") ,
            datafuturepay: component.get("v.datafuturepay")
        });
        action.setCallback(this, function(result){

            let state = result.getState();
        console.log(state);
        if (state === "SUCCESS") {
            helper.showToast(component,'Success', 'Process Completed', 'dismissable', 'success');
        }
        else if (state === "ERROR") {
            let errors = result.getError();
            console.log(errors);
            //window.alert(errors[0].message);
            helper.showToast(component,'Error', errors[0].message, 'sticky', 'error');
        }
        component.set('v.spinner', false);
    });
        $A.enqueueAction(action);

    },

    load_arbalance : function(component, event, helper) {
        console.log('load_arbalance');
        if ( component.get("v.dataarbalance" ) == '') {

            helper.showToast(component,'Error', component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' No AR balance Data File Loaded', 'sticky', 'error');
        }

        console.log( component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' Data Update Process Started...')

        var action = component.get("c.loadpast_arbalance");
        action.setParams({
            franchiseid: component.get("v.selectedFranId"),
            selectedTab: component.get("v.selectedTab"),
            selectedItem: component.get("v.selectedItem") ,
            arbalanceLines: component.get("v.dataarbalance")
        });
        action.setCallback(this, function(result){

            let state = result.getState();
            console.log(state);
            if (state === "SUCCESS") {
                helper.showToast(component,'Success', 'Process Queued:' + result.getReturnValue(), 'sticky', 'success');
            }
            else if (state === "ERROR") {
                let errors = result.getError();
                console.log(errors);
                //window.alert(errors[0].message);
                helper.showToast(component,'Error', errors[0].message, 'sticky', 'error');
            }
            component.set('v.spinner', false);
        });
        $A.enqueueAction(action);

    },
    Load_UserStaffDefCommission : function(component, event, helper) {
        console.log('Load_UserStaffDefCommission');
        if ( component.get("v.datadefcommissions" ) == '') {

            helper.showToast(component,'Error', component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' No Staff Default Commissions File Loaded', 'sticky', 'error');
        }

        console.log( component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' Data Update Process Started...')

        var action = component.get("c.load_userstaff_def_comm");
        action.setParams({
            franchiseid: component.get("v.selectedFranId"),
            selectedTab: component.get("v.selectedTab"),
            selectedItem: component.get("v.selectedItem") ,
            defCommLines: component.get("v.datadefcommissions")
        });
        action.setCallback(this, function(result){

            let state = result.getState();
            console.log(state);
            if (state === "SUCCESS") {
                helper.showToast(component,'Success', 'Upload Completed.' , 'sticky', 'success');
            }
            else if (state === "ERROR") {
                let errors = result.getError();
                console.log(errors);
                //window.alert(errors[0].message);
                helper.showToast(component,'Error', errors[0].message, 'sticky', 'error');
            }
            component.set('v.spinner', false);
        });
        $A.enqueueAction(action);

    },
    

    process_apex_step : function(component, event, helper) {

        component.set('v.spinner', true);

        console.log('process_apex_step');
    console.log( component.get("v.selectedTab") + '->' + component.get("v.selectedItem") + ' Data Update Process Started...')

    var action = component.get("c.process_apex_step");
    action.setParams({
        franchiseid: component.get("v.selectedFranId"),
        selectedTab: component.get("v.selectedTab"),
        selectedItem: component.get("v.selectedItem"),
        dateParam1: component.get("v.dateParam1"),
        dateParam2: component.get("v.dateParam2"),
        booleanParam: component.get("v.booleanParam")
    });
    action.setCallback(this, function(result){

        let state = result.getState();
        console.log(state);
        if (state === "SUCCESS") {
            let returnValue = result.getReturnValue();
            helper.showToast(component, 'Success', 'Process Completed.' + returnValue , 'sticky', 'success');
        }
        else if (state === "ERROR") {
            let errors = result.getError();
            console.log(errors);
            //window.alert(errors[0].message);
            helper.showToast(component,'Error', errors[0].message, 'sticky', 'error');
        }
        component.set('v.spinner', false);
    });
    $A.enqueueAction(action);

},
    showToast : function(component, title, message, mode, type) {
        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "mode" : mode,
            "title": title,
            "message": message,
            "type" : type 
        });
        component.set('v.spinner', false);
            toastEvent.fire();
    }
    
})