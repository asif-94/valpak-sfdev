public class RefundTriggerHandler extends TriggerHandler {
	//overrides  
    protected override void beforeInsert(){
        //check if backdated is in open finance period.  only need to consider insert as immediately posted
        //date in past?
        List<blng__Refund__c> refunds = new List<blng__Refund__c>();
        for(sObject sobj : Trigger.new){
            blng__Refund__c r = (blng__Refund__c)sobj;
            system.debug('Refund date: ' + r.blng__RefundDate__c);
            if(r.blng__RefundDate__c < system.today()) refunds.add(r);
        }
        system.debug('refund list size: ' + refunds.size());
        if(refunds.size()>0) validateRefundBackdate(refunds);
    }
    
    
    public void validateRefundBackdate(List<blng__Refund__c> refunds){

        //get account info
        set<Id> acctIds = CPQ_utils.getIdSetFromList(refunds, 'blng__Account__c');       
        Map<Id,Account> accountMap = new Map<Id, Account>([
            SELECT Id, ZVP_Franchise__c, ZVP_Franchise__r.ZVP_Legal_Entity__r.Id
            FROM Account 
            WHERE Id IN: acctIds]);
        set<Id> legalEntIds = new set<Id>();
        for(Id acctId : accountMap.keyset()){
            Account a = accountMap.get(acctId);
            legalEntIds.add(a.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id);
        }
            
                
        //get open revenue finance periods with start date less than today for affected franchises
        List<blng__FinancePeriod__c> openPeriods = new List<blng__FinancePeriod__c>([
            SELECT Id, blng__PeriodStatus__c, blng__LegalEntity__c, blng__PeriodStartDate__c, blng__PeriodEndDate__c, blng__PeriodType__c
			FROM blng__FinancePeriod__c 
			WHERE blng__PeriodStatus__c = 'Open' AND blng__PeriodStartDate__c < TODAY AND blng__PeriodType__c = 'Revenue' AND blng__LegalEntity__c IN: legalEntIds
            ORDER BY blng__LegalEntity__c, blng__PeriodStartDate__c
        ]);
        
        system.debug('open period count: ' + openPeriods.size());
        
        //check for finance period in list, if yes, then ok, else bubble up error
            for(blng__Refund__c r : refunds){
                //skip check if test unless amount is 456.98 as not all test payments are set up for finance period
                Id rLegalEnt = accountMap.get(r.blng__Account__c).ZVP_Franchise__r.ZVP_Legal_Entity__r.Id;
                Boolean openPeriod = false;  
                for(blng__FinancePeriod__c fp : openPeriods){
                    if(openPeriods.size()>0 && rLegalEnt == fp.blng__LegalEntity__c 
                        && fp.blng__PeriodStartDate__c <= r.blng__RefundDate__c 
                        && r.blng__RefundDate__c <= fp.blng__PeriodEndDate__c){
                        //period is open 
                        system.debug('open period found');  
                    	openPeriod = true;
                        break;
                    }
                }
                //only add error if not testing or test note is specific
                if(test.isRunningTest()==false || r.blng__Notes__c=='Unit Test Refund'){
                	if(openPeriod == false) r.addError('Finance Period is closed for this date.');
                }
            }

    }
    
    
    
}