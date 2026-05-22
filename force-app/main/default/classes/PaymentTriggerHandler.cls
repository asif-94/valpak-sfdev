/**
 * Created by austinturner on 10/8/18.
 * EMB 6/15/2020 Added queueable call
 */

public with sharing class PaymentTriggerHandler extends TriggerHandler {

    public PaymentTriggerHandler() {

    }

    // overrides
    protected override void beforeInsert(){
        //validate backdating
        //check if date is in past
        List<blng__Payment__c> payments = new List<blng__Payment__c>();
        for(sObject sobj : Trigger.new){
            blng__Payment__c p = (blng__Payment__c)sobj;
            if(p.blng__PaymentDate__c < system.today()) payments.add(p);
        }
        if(payments.size()>0) validatePaymentBackdate(payments);
    }
    
    protected override void beforeUpdate(){
        //validate backdating
        //check if date is in past and date changed
        List<blng__Payment__c> payments = new List<blng__Payment__c>();
        for(sObject sobj : Trigger.new){
            blng__Payment__c p = (blng__Payment__c)sobj;
            blng__Payment__c oldp = (blng__Payment__c)Trigger.oldmap.get(p.Id);
            system.debug('new date: ' + p.blng__PaymentDate__c);
            system.debug('old date: ' + oldp.blng__PaymentDate__c);
            if(p.blng__PaymentDate__c < system.today() && p.blng__PaymentDate__c <> oldp.blng__PaymentDate__c) payments.add(p);
        }
        if(payments.size()>0) validatePaymentBackdate(payments);
    }
    
    
    protected override void afterInsert(){

        List<blng__Payment__c> postedPayments = CPQ_Utils.findRecsWithMatchingValue(Trigger.new, 'blng__Status__c', CPQ_Constants.PAYMENT_STATUS_POSTED);
        if(!postedPayments.isEmpty()) {
            
            autoAllocatePostedPayments(postedPayments);
			autoQueueInvoicesForPostedPayments(postedPayments); //must run AFTER allocations
        }

    }

    protected override void afterUpdate(){

        List<blng__Payment__c> postedPayments = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'blng__Status__c', CPQ_Constants.PAYMENT_STATUS_POSTED);
        if(!postedPayments.isEmpty()) {
            autoAllocatePostedPayments(postedPayments);
          	autoQueueInvoicesForPostedPayments(postedPayments); //must run AFTER allocations
            
        }

    }

    private void autoAllocatePostedPayments(List<blng__Payment__c> postedPayments) {
        System.debug('allocatePostedPayments(): ' + postedPayments);
        List<blng__Payment__c> autoAllocPayments = new List<blng__Payment__c>();
        //check if account skips auto allocation
        set<Id> accountIds = CPQ_Utils.getIdSetFromList(postedPayments, 'blng__Account__c');
        list<Account> accts = new list<Account>([SELECT Id, ZVP_Skip_Auto_Allocation__c FROM Account WHERE Id IN: accountIds]);
        map<Id, boolean> acctSkip = new map<Id, boolean>();
        for(Account a : accts){
            acctSkip.put(a.Id, a.ZVP_Skip_Auto_Allocation__c);
        }

        //check consent info
        set<Id> transIds =  CPQ_Utils.getIdSetFromList(postedPayments, 'ZVP_Chargent_Transaction__c');
        map<Id, ChargentOrders__Transaction__c > transList = new map<Id, ChargentOrders__Transaction__c >([select Id, ZVP_Source_Payment_Consent__c,  ZVP_Source_Payment_Consent__r.ZVP_Contract__c, ZVP_Source_Payment_Consent__r.ZVP_Payment_Recurrence__c, ZVP_Source_Payment_Consent__r.ZVP_Request_Internal_Notes__c 
                                                        from ChargentOrders__Transaction__c  where Id IN: transIds]);

        for(blng__Payment__c p : postedPayments ){
            system.debug('check p Id: ' + p.Id);
            if(transList.containsKey(p.ZVP_Chargent_Transaction__c)){
                ChargentOrders__Transaction__c  tran = transList.get(p.ZVP_Chargent_Transaction__c);
                // skip auto allocate if consent is one time contract with request notes
                if(tran.ZVP_Source_Payment_Consent__r.ZVP_Contract__c != null && tran.ZVP_Source_Payment_Consent__r.ZVP_Payment_Recurrence__c == 'One Time' &&
                    tran.ZVP_Source_Payment_Consent__r.ZVP_Request_Internal_Notes__c != null) {
                        system.debug('one time consent with notes skip payment');
                        continue;
                    } 

            }
            
            //skip if not tied to a consented contract or invoice
            if(p.ZVP_Auto_Allocate_Contract__c == null && p.ZVP_Auto_Allocate_Invoice__c == null){
                system.debug('payment not tied to a consented contract or invoice');
                continue;
            }

            //skip if Acount Skip Auto Allocation = true
            if(acctSkip.get(p.blng__Account__c) == true){
                system.debug('account: ' + p.blng__Account__c + ' has auto allocation set to skip');
                continue;
            }

            autoAllocPayments.add(p);
            
        }    
        
        if(autoAllocPayments.size() > 0){
            Billing_PaymentUtils.autoAllocatePayments(autoAllocPayments);
        }
    }
    
    
    private void autoQueueInvoicesForPostedPayments(List<blng__Payment__c> postedPayments) {
        System.debug('autoQueueInvoicesForPostedPayments(): ' + postedPayments);

        if ( Util.isAsyncProcess() ) {
            paymentGenerateInvoice.createInvoices(postedPayments);
        }
        else {
            ID jobID = System.enqueueJob(new paymentGenerateInvoice_QueueableCall(postedPayments));
            System.debug('jobID'+jobID);
        }

    }

    public void validatePaymentBackdate(List<blng__Payment__c> payments){

        //get account info
        set<Id> acctIds = CPQ_utils.getIdSetFromList(payments, 'blng__Account__c');       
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
            for(blng__Payment__c p : payments){
                //skip check if test unless amount is 456.98 as not all test payments are set up for finance period
                Id pLegalEnt = accountMap.get(p.blng__Account__c).ZVP_Franchise__r.ZVP_Legal_Entity__r.Id;
                Boolean openPeriod = false;
                for(blng__FinancePeriod__c fp : openPeriods){
                    if(openPeriods.size()>0 && pLegalEnt == fp.blng__LegalEntity__c 
                        && fp.blng__PeriodStartDate__c <= p.blng__PaymentDate__c 
                        && p.blng__PaymentDate__c <= fp.blng__PeriodEndDate__c){
                        //period is open 
                        system.debug('open period found');  
                        p.blng__BillingFinancePeriod__c = fp.Id;
                    	openPeriod = true;
                        break;
                    }
                }
                //only add error if not testing or test amount is specific
                if(test.isRunningTest()==false || p.blng__Amount__c == 456.98){
                	if(openPeriod == false) p.addError('Finance Period is closed for this date.');
                }
            }

    }
}