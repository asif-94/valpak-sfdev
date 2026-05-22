({
	doInit : function(component, event, helper) {



		component.set('v.columns', helper.getColumnDefinitions());
		component.set('v.NTAcolumns', helper.getNTAColumnDefinitions());

		component.set("v.mailFromFilter", $A.localizationService.formatDate(Date() , "YYYY-MM-DD" ));
		var d = new Date(); 
		d.setDate(d.getDate()+30); 
		component.set("v.mailToFilter", $A.localizationService.formatDate(d, "YYYY-MM-DD"));

		var action = component.get("c.fetchUser");
        action.setCallback(this, function(response) {
            var state = response.getState();
            if (state === "SUCCESS") {
            var userInfo = response.getReturnValue();
			component.set("v.userInfo", userInfo);
			if (userInfo.VPO_All_Staff_Ids__c && userInfo.VPO_All_Staff_Ids__c != ''){
				component.set("v.marketFilter", userInfo.VPO_All_Staff_Ids__c.substring(0,4));
				var d = new Date(); 
				d.setDate(d.getDate()+90); 
				component.set("v.mailToFilter", $A.localizationService.formatDate(d, "YYYY-MM-DD"));
			}
			    	
			helper.getjobsData(component, event, helper);
            }
        });
	 	$A.enqueueAction(action);


        
        
	},
   onFilterChange: function(component, event, helper) {
	if (component.get("v.includeNTAs") == true){
			helper.getjobNTAsData(component, event, helper);	
		}
	else{
       helper.getjobsData(component, event, helper);
		}
   	},

	handleSort: function(component, event, helper) {
        helper.handleSort(component, event, helper);
    },

	handleCopy: function(component, event, helper) {
		helper.handleCopy(component, event, helper);
	}



})