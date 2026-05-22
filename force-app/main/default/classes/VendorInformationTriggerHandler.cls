public with sharing class VendorInformationTriggerHandler extends TriggerHandler {
	
    public VendorInformationTriggerHandler() {

    }
    
    //overrides
    protected override void beforeInsert() {
        //generate random key for request
        for(ZVP_Vendor_Information__c ven : (List<ZVP_Vendor_Information__c>)Trigger.New){
            ven.ZVP_Vendor_Request_Key__c = generateRandomString.generateRandomString(120);            
        }   
        
    }
    
    protected override void afterInsert() {}
    
    protected override void beforeUpdate() {}
    
    protected override void afterUpdate() {}
    
}