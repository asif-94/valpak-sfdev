/*
 * Created by Elle Baird 11/21/2019
 * 
 * Code will batch process Chargent Orders set on recurring where users did not verify in time
 * and set Payment Status to Stopped
 * 
 * Run BEFORE Chargent recurring batch vp background job on SAME day aka around 1AM
 * 
 */

public without sharing class bkgjob_Batch_ChargentRecurringPrep implements Database.batchable<SObject> {

	public string query;

    public bkgjob_Batch_ChargentRecurringPrep() {
        query = 'SELECT Id, Name, ChargentOrders__Payment_Status__c, ZVP_Recurring_Verified__c, ' +
            		'ChargentOrders__Next_Transaction_Date__c  ' +
                'FROM ChargentOrders__ChargentOrder__c ' +
                'WHERE ChargentOrders__Payment_Status__c = \'Recurring\'  ' +
                	'AND ChargentOrders__Next_Transaction_Date__c <= TODAY ' +
            		'AND ZVP_Recurring_Verified__c = FALSE ' +
            		'AND ChargentOrders__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Recurring_Verification_Required__c = TRUE ';
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        //system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<ChargentOrders__ChargentOrder__c> lstco ) {
        for(ChargentOrders__ChargentOrder__c c : lstco){
            c.ChargentOrders__Payment_Status__c = 'Stopped';            
        }
        update lstco;
    }    
                        
    public void finish(Database.BatchableContext BC) {
    }
    
}