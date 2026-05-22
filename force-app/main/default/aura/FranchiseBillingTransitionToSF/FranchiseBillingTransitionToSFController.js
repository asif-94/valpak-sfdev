({
    doInit : function(component, event, helper) {

        console.log("id: ", component.get("v.recordId"));
        console.log("sObjectName: ", component.get("v.sObjectName"));

        component.set('v.spinner', true);
        
        var action = component.get("c.getAccountList");
        action.setCallback(this, function(result){
            var accounts = result.getReturnValue();
            //console.log(accounts);
            component.set("v.accounts", accounts);
            component.set("v.selectedFranId", '');
            // Let DOM state catch up.
            window.setTimeout(
                $A.getCallback( function() {
                // Now set our preferred value
                 // component.find("a_opt").set("v.value", accounts[4].Id);
                }));
        component.set('v.spinner', false);
        });
        $A.enqueueAction(action);

    },
    Franchisechange : function(component, event, helper) {
        console.log('Fran:' +  component.get("v.selectedFranId") );
        console.log('selectedTabId:' + component.get("v.selectedTab"));
        component.set('v.spinner', true);
        var action = component.get("c.getFranchiseData");
        action.setParams({
            franchiseid: component.get("v.selectedFranId"),
            selectedTab: component.get("v.selectedTab"),
            selectedItem: component.get("v.selectedItem") 
        });
        action.setCallback(this, function(result){
            var frandata = result.getReturnValue();
            console.log('frandata' + JSON.stringify(frandata));
            component.set("v.data", frandata);
            component.set('v.spinner', false);
        });
        $A.enqueueAction(action);

    },
    handleClick : function(component, event, helper) {
        console.log('Fran:' +  component.get("v.selectedFranId") );
        console.log('selectedTabId:' + component.get("v.selectedTab"));
        console.log('selectedItemId:' + component.get("v.selectedItem"));
        
		component.set("v.spinner", true);

        switch(component.get("v.selectedTab")) {

        case 'PreSteps' : 
 
            switch(component.get("v.selectedItem")) {

                case 'loadTaxTreatments' :
                   
                    helper.process_apex_step(component, event, helper)  ;
                    break;

                case 'loadGLTreatments' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;

                case 'loadBillingTreatments' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                
                case 'loadRevRecTreatments' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;


                default:
                
            }
                break;

        case 'ContactsUpdate' :
            switch(component.get("v.selectedItem")) {

            case 'UpsertContacts' :
                    helper.ContactsUpdate(component, event, helper)  ;
                    break;

            case 'AssignBillingContact' :
                helper.process_apex_step(component, event, helper)  ;
                break;
            default:
            
        }
                break;
        case 'PastARBalance':
                
            switch(component.get("v.selectedItem")) {
                case 'AccountControlBillingFlag' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                case 'AccountCopyInvoiceFlags' :
                        helper.process_apex_step(component, event, helper)  ;
                        break;                
                case 'SetUserStaffCommissionPlan' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                case 'LoadUserStaffDefCommission' :
                        helper.Load_UserStaffDefCommission(component, event, helper)  ;
                        break;                
                case 'CreateQuote' :
                    helper.load_arbalance(component, event, helper)  ;
                    break;
                case 'ApproveQuotes' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                case 'AcceptQuotes' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                case 'ActivateOrders' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                case 'CreateInvoices' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;

                case 'UpdateInvoice' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                case 'PostInvoice' :
                        helper.process_apex_step(component, event, helper)  ;
                        break;
                default:
            
                }
                break;

        case 'PaymentBalance':

            switch(component.get("v.selectedItem")) {
                case 'CreatCredit' :
                    helper.loadfuturePayCredits(component, event, helper)  ;
                    break;
                case 'PostCredit' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                default:

                }
                break;

        case 'FinalSteps':
            switch(component.get("v.selectedItem")) {
                case 'FutureOrderBillable' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;   
                case 'AssignStafftoQts' :
                    helper.process_apex_step(component, event, helper)  ;
                    break;
                case 'ItemThree' :
                    break;
                default:
            
            }
                break;
            default:
            
        }


        
    },
    loadtabledata: function(component, event, helper) {
        let eventType = event.getParam("type");
        let eventKey = event.getParam("key");
        console.log('Event type:' + eventType);
        if (eventType === "ERROR") {
            console.log(event.getParam("message"));
        }
        if (eventType === "SUCCESS") {
            console.log('fileName:' + event.getParam("fileName"));
            //console.log('table:' + event.getParam("table"));
           // console.log('tabledata:' + event.getParam("tabledata"));
            var datatable = [[],[]];
            datatable = event.getParam("tabledata");
            console.log('datatable' + datatable);
            switch (eventKey) {
                case 'CONTACTS':
                component.set("v.tabledatacontacts", datatable  );
                break;
                case 'DEFCOMMISSION':
                component.set("v.datadefcommissions", datatable  );
                break;
                case 'ARBALANCE':
                component.set("v.dataarbalance", datatable  );
                break;
                case 'FUTUREPAY':
                        component.set("v.datafuturepay", datatable  );
                        break;
                default:
                break;
            }

            //console.log('fileName:' + event.getParam("fileName") + " Success" );
           // console.log('Data:' + datatable);
          //  console.log('datatable Json:' + JSON.stringify(datatable));

            /*
            console.log('tabledata Array:' + datatable);
            for (var R = 0; R < datatable.length; R++) {
                console.log('Row:' + R + ':' + datatable[R] );
                for (var C = 0; C < datatable[R].length; C++) {
                console.log('Row:' + R + ':' + 'Col:' + C + ':' + datatable[R][C] );
                }
            }
            */
        }

    }
});