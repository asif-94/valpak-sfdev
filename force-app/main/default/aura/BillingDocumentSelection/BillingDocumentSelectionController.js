({
	doInit : function(component, event, helper) {
		//helper.setUrl(component, event);
		var docType = component.get('v.documentType');
		let recordId = component.get('v.recordId');
	//	var url = '/apex/StatementsDunningDocument?actionType=Statement+30+Day+Print&renderType=pdf&Id=' + recordId;
        var url = '/apex/StatementsDunningDocument?actionType=Statement+All+Activity+Print&renderType=pdf&statementType=ClientSummary&Id=' + recordId;

		if(docType === 'invoice'){
			var url = '/apex/InvoiceDocument?renderType=pdf&Ids=%5B"' + recordId + '"%5D';
		}

		component.set('v.url', url);
	},

	onDateRangeChange: function(component, event, helper) {
		var docRange = event.getSource().get("v.label").split(' ')[0];
        component.set("v.documentRange", docRange);
        helper.setUrl(component, event);
	},
    

    onStatementTypeChange: function(component, event, helper) { 
		var stateType = component.find("statementType").get("v.value");
        component.set("v.statementType", stateType);
      /*   if(stateType=='Client Summary'){
			//disable activity range options besides all
			component.set("v.isDisabled", true);
		} */
        helper.setUrl(component, event);
       
	}
    
 
})