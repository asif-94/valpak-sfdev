/*
 * Created by Elle Baird 4/2/2020
 * 
 * Code will batch process Invoice Snapshots that need owner updated as owner is reporting snapshot run as user
 * 
 * Run AFTER reporting snapshot around 11:30pm
 * 
 */

public without sharing class bkgjob_Batch_InvoiceSnapshot implements Database.batchable<SObject> {

	public string query;

    public bkgjob_Batch_InvoiceSnapshot() {
        query = 'SELECT Id, OwnerId, ZVP_Account__r.OwnerId ' +
				'FROM ZVP_Invoice_Snapshot__c ' +
				'WHERE ZVP_Needs_Owner_Update__c = TRUE ';
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        //system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<ZVP_Invoice_Snapshot__c> lstIs ) {
        for(ZVP_Invoice_Snapshot__c is : lstIs){
            is.OwnerId = is.ZVP_Account__r.OwnerId;            
        }
        update lstIs;
    }    
                      
    public void finish(Database.BatchableContext BC) {
    }
    
}