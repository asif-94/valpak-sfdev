/*
 * Created by Elle Baird 11/21/2019
 * 
 * Code will batch process payment consents based on hold end date and effective end date
 * Run in early AM
 * 
 * 03-06-2020 Elle Baird Update consent to completed after effective end date passes
 * 05-27-2020 Elle Baird Update hold to created on hold end date
 * 
 */

public without sharing class bkgjob_Batch_PaymentConsent implements Database.batchable<SObject> {

	public string query;

    public bkgjob_Batch_PaymentConsent() {
        query = 'SELECT Id, Name, ZVP_Consent_Status__c, ZVP_Effective_End_Date__c, ZVP_Hold_End_Date__c ' +
                'FROM ZVP_Payment_Consent__c ' +
                'WHERE ZVP_Consent_Status__c <> \'Completed\'  ' +
            		'AND ZVP_Consent_Status__c <> \'Canceled\'  ' +
                	'AND (ZVP_Effective_End_Date__c < TODAY OR ZVP_Hold_End_Date__c < TODAY OR ZVP_Hold_End_Date__c = TODAY)' 
				;
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<ZVP_Payment_Consent__c> lstpc ) {
        for(ZVP_Payment_Consent__c pc : lstpc){
            if(pc.ZVP_Effective_End_Date__c < system.today())
                pc.ZVP_Consent_Status__c = 'Completed';
            else{
                pc.ZVP_Consent_Status__c = 'Created';
                pc.ZVP_Hold_End_Date__c = null;
            }            
        }
        update lstpc;
    }    
                        
    public void finish(Database.BatchableContext BC) {
        System.debug('Finish process Started');
    }
    
}