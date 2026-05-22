/**
 * Created by austinturner on 10/1/18.
 */

public with sharing class InvoiceLineTriggerHandler extends TriggerHandler {

    public InvoiceLineTriggerHandler() {

    }

    //overrides
    protected override void beforeInsert(){
    //    SetDefaultCommissionRateFromAccountOwner();
    }


    protected override void afterInsert() {
        // populateInvoiceDataOnNtaSelection(Trigger.new);
		List<blng__InvoiceLine__c> digProdinvoiceLines = new List<blng__InvoiceLine__c>();
        List<blng__InvoiceLine__c> nonDigProdinvoiceLines = new List<blng__InvoiceLine__c>();

        //update due date on invoice using IL
		List<blng__InvoiceLine__c> invoiceLines = [SELECT Id 
                                                   ,blng__Invoice__c
                                                   ,blng__OrderProduct__r.ServiceDate
                                                   ,blng__OrderProduct__r.Product2.ZVP_Product_Type__c
                                                   FROM blng__InvoiceLine__c 
                                                   WHERE Id IN: Trigger.newMap.keySet()
                                                   AND blng__OrderProduct__r.SBQQ__RequiredBy__c = ''];
		
        if(invoicelines.size()>0) populateDueDate(invoiceLines);

    }	

 
     
    @TestVisible
    public void populateDueDate(List<blng__InvoiceLine__c> invoiceLines) {
        //get invoice info
		Set<String> invoiceIds = CPQ_Utils.getStringSetFromList(invoiceLines, 'blng__Invoice__c');
        List<blng__Invoice__c> invoices = [SELECT Id, blng__DueDate__c FROM blng__Invoice__c WHERE Id IN: invoiceIds];
        
        //get min start date
        map<Id, Date> mapInvDueDate = new map<Id, Date>();
        for(blng__InvoiceLine__c il : invoiceLines){
          //  system.debug('il.blng__OrderProduct__r.ServiceDate ' + il.blng__OrderProduct__r.ServiceDate);
            if(mapInvDueDate.containsKey(il.blng__Invoice__c)){
                //check min
                if(il.blng__OrderProduct__r.ServiceDate < mapInvDueDate.get(il.blng__Invoice__c)) mapInvDueDate.put(il.blng__Invoice__c, il.blng__OrderProduct__r.ServiceDate);
            } else{
                mapInvDueDate.put(il.blng__Invoice__c, il.blng__OrderProduct__r.ServiceDate);
            }
            
        }

        //prep invoice update
        for(blng__Invoice__c inv : invoices){
            inv.blng__DueDate__c = mapInvDueDate.get(inv.Id);
        }

        update invoices;
    }




}