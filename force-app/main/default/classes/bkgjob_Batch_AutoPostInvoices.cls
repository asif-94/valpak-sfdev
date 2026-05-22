/*
 * Created by Elle Baird 6/15/2020
 * 
 * Code will batch process Invoices and auto post
 * If CCO AR invoice then trigger create pdf
 * Replaced Post Non-Billable Invoices scheduled flow
 * 
 * Run every 2 hours to coincide with invoice schedulers
 * 
 */

public without sharing class bkgjob_Batch_AutoPostInvoices implements Database.batchable<SObject> {

	public string query;

    public bkgjob_Batch_AutoPostInvoices() {
        query = 'SELECT Id, blng__InvoiceStatus__c, ZVP_Account_External_ID__c, ZVP_Non_Billable_Invoice__c, CreatedDate, blng__Account__r.Name, ZVP_Mass_Action_Process__c ' +
				'FROM blng__Invoice__c ' +
				'WHERE blng__InvoiceStatus__c = \'Draft\' '+ 
            	' AND (blng__Account__r.ZVP_External_ID__c <> null OR blng__Account__r.ZVP_Legacy_Acct_ID__c <> null OR blng__Account__r.ZVP_Franchise__r.AccountNumber = \'3073\') ' +
             	' AND blng__Account__r.ZVP_Billing_Document_Lines_Display__c <> null ' +
            	' AND blng__Account__r.ZVP_NTA_Presentation_Type__c <> null ' +
            	' AND CreatedDate > :FiveHoursAgo ' +
            	' AND (ZVP_Invoice_Delivery_Method__c <> \'Email\' OR  blng__Account__r.blng__BillToContact__r.Email <> null)' ;
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        //system.debug('Query' + query);
        datetime FiveHoursAgo = datetime.now() - (1/4.8);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<blng__Invoice__c> lstInv) {
        for(blng__Invoice__c is : lstInv){
            is.blng__InvoiceStatus__c = 'Posted';
            if(is.blng__Account__r.Name == 'CCO Accounts Receivable') is.ZVP_Mass_Action_Process__c = 'Create PDF';
        }
        update lstInv;
    }    
                      
    public void finish(Database.BatchableContext BC) {
    }
    
}