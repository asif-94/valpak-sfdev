({
    doInit : function(component) {
        var action = component.get("c.MyEvent");   

        // get the value for Label field, if empty then default it to 'My Events'
        var isEmptyHeading = $A.util.isEmpty(component.get("v.heading"));
        if (isEmptyHeading) {
            component.set("v.heading","Valpak My Events");
         }

        action.setCallback(this, function(a) {
            console.log(a.getReturnValue());
            component.set("v.Events", a.getReturnValue());
         });
        $A.enqueueAction(action);
    },
    
    newEvent : function(component, event, helper) {
      var createRecordEvent = $A.get("e.force:createRecord");
        createRecordEvent.setParams({
            "entityApiName":  "Event",
            "recordTypeId": "012d0000000SxdtAAC"
        });
    	createRecordEvent.fire();
    },
    changeFilter:function(component,event){
        var action = component.get("c.EventByFilter");
        var selectCmp = component.find("selection");
        var selectVal = selectCmp.get("v.value");
        console.log('Selected Value '+selectVal);
        action.setParams({
          "fltr": selectVal
          
        });
        action.setCallback(this, function(a) {
            console.log(a.getReturnValue());
            component.set("v.Events", a.getReturnValue());
        });
        $A.enqueueAction(action);
        
    }
    
})