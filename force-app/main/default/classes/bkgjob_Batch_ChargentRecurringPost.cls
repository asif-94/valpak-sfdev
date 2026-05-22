/*
 * Created by Elle Baird 11/27/2019
 * 
 * Code will batch process Chargent Orders set on recurring where recurring verified checkbox needs to be cleared out
 * 
 * Run AFTER Chargent recurring batch vp background job
 * 
 */

public without sharing class bkgjob_Batch_ChargentRecurringPost implements Database.batchable<SObject> {

	public string query;

    public bkgjob_Batch_ChargentRecurringPost() {
        query = 'SELECT Id, Name, ChargentOrders__Payment_Status__c, ZVP_Recurring_Verified_Date__c, ' +
            		'ChargentOrders__Last_Recurring_Transaction__c, ZVP_Recurring_Verified__c  ' +
                'FROM ChargentOrders__ChargentOrder__c ' +
                'WHERE ZVP_Recurring_Charge_After_Verify__c = TRUE  ' +
            		'AND ZVP_Recurring_Verified__c = TRUE ' 
            		;
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        //system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<ChargentOrders__ChargentOrder__c> lstco ) {
        for(ChargentOrders__ChargentOrder__c c : lstco){
            c.ZVP_Recurring_Verified__c = FALSE;            
        }
        update lstco;
    }    
                        
    public void finish(Database.BatchableContext BC) {
    }
    
}