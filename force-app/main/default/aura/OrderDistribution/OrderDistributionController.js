({
    doInit : function(component, event, helper) {
        

        console.log('Record Id:' +  component.get("v.recordId")  );

        var action = component.get("c.getOrderDistribution");
        action.setParams({"objectId": component.get("v.recordId")});
        action.setCallback(this, function(response) {
            var state = response.getState();
            console.log('state:' + state);
            if (state === "SUCCESS") {
                console.log("From server: "
                    + response.getReturnValue()
                    + '\n' + JSON.stringify(response.getReturnValue()));

            
            if ( response.getReturnValue() != null) {


            component.set("v.OrderDistList",  JSON.parse(response.getReturnValue()));
            component.set("v.totalRecords", component.get("v.OrderDistList").length)  ;
            var pageSize = component.get("v.pageSize");
            var totalPages = Math.ceil(component.get("v.totalRecords") / pageSize);
            
            component.set("v.totalPages",totalPages);
            console.log('Total Records:' + component.get("v.totalRecords"));
            helper.getpaginationList(component, 1); 
            }
            }
            else if (state === "INCOMPLETE") {
                alert("Continuation action is INCOMPLETE");
            }
            else if (state === "ERROR") {
                var errors = response.getError();
                if (errors) {
                    if (errors[0] && errors[0].message) {
                        console.log("Error message: " +
                                errors[0].message);
                    }
                } else {
                    console.log("Unknown error");
                }
            }
        });
        // Enqueue action that returns a continuation
        $A.enqueueAction(action);

/*
        var action = component.get("c.getOrderDistribution");  
		action.setParams({"objectId": component.get("v.recordId")});
        
        action.setCallback(this, function(response) {
            //debugger; // the JS debugger will pause here
            var status = response.getState();
            console.log('Return Status:' + status);
            console.log('Return Results 1:' + JSON.stringify(response.getReturnValue()));
            if(status !== "SUCCESS") {
            var errors = response.getError(); 
               if (errors) {   
                if (errors[0] && errors[0].message) { 
                // alert("Error From server: " + errors[0].message);
                console.log("Error message: " +  errors[0].message); 
              } 
            
              } else { 
                console.log("Unknown error"); 
            
              }                 
             return;
            }
            console.log('Return Results:' + JSON.stringify(response.getReturnValue()));
            
            if(response.getReturnValue() == undefined ||
               response.getReturnValue() == null )
             return;
            
            component.set("v.OrderDistList",  response.getReturnValue());
            component.set("v.totalRecords", component.get("v.OrderDistList").length)  ;
            var pageSize = component.get("v.pageSize");
            var totalPages = Math.ceil(component.get("v.totalRecords") / pageSize);
            
            component.set("v.totalPages",totalPages);
            console.log('Total Records:' + component.get("v.totalRecords"));
            helper.getpaginationList(component, 1); 
            
         });
        $A.enqueueAction(action);
        */
    },
    
	first : function(component, event, helper) 
    {
        helper.getpaginationList(component, 1);
 	},
 	
    next : function(component, event, helper) 
    {
 
        var currentPage = component.get("v.currentPage");
         currentPage++;
        helper.getpaginationList(component, currentPage);
 	},
 	
    previous : function(component, event, helper) 
    {
      var currentPage = component.get("v.currentPage");
         currentPage--;
        helper.getpaginationList(component, currentPage);
 	},
 	
	last : function(component, event, helper) 
    {
        helper.getpaginationList(component, component.get("v.totalPages"));
 	}    
})