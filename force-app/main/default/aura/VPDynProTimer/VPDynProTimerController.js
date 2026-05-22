({
    doInit : function(component, event, helper) {


        //console.log("id: ", component.get("v.recordId"));
        //console.log("sObjectName: ", component.get("v.sObjectName"));
        console.log("Title: ", component.get("v.title"));

        // Call Backend to Validate License Feature
        var action = component.get("c.checkValidLicense");
        action.setCallback(this, function(response){
            console.log('License:' + response.getReturnValue());
            component.set("v.isLicenseValid", response.getReturnValue());
            if ( component.get("v.isLicenseValid") == false) {
                component.set("v.licenceerror", "License Expired. Contact Salesforce Admin");
                //return;
                component.set("v.fieldsToDisplay", "Id");
            }
            helper.getrecordsData(component, event, helper);

        });
        $A.enqueueAction(action);
    } ,

    changePage: function(cmp, event, helper){
        console.log('change Page');
        if(event.getParam("tableName") == "Timer-Table"){
            cmp.set("v.pageNo",  event.getParam("pageNo"));
            cmp.set("v.dispSize",  event.getParam("dispSize"));
            console.debug("current Page Number: "+cmp.get("v.pageNo"));
            helper.dispMethod(cmp);
        }
    }
})