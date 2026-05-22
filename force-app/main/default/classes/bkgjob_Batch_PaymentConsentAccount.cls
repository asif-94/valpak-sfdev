/*
 * Created by Elle Baird 8/26/2022
 * 
 * Code will batch process Payment Consent missing Chargent Order/ Account lookup and set
 * 
 * 
 */

public without sharing class bkgjob_Batch_PaymentConsentAccount implements Database.batchable<SObject> {

	public string query;

    public bkgjob_Batch_PaymentConsentAccount() {
        query = 'SELECT id, ZVP_Account__c, ZVP_Chargent_Order__c, ZVP_Original_Chargent_Order_Id__c ' +
                'FROM ZVP_Payment_Consent__c  ' +
                'WHERE ZVP_Chargent_Order__c = NULL ' +
                'OR ZVP_Account__c = NULL ' ;
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        //system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<ZVP_Payment_Consent__c> lstPayCon) {
      
        set<Id> coIds = CPQ_Utils.getIdSetFromList(lstPayCon, 'ZVP_Original_Chargent_Order_Id__c');
        map<Id, ChargentOrders__ChargentOrder__c> chargOrdMap = new map<Id, ChargentOrders__ChargentOrder__c>([
            SELECT Id, ChargentOrders__Account__c
            FROM ChargentOrders__ChargentOrder__c
            WHERE Id in :coIds
        ]);
        
        for(ZVP_Payment_Consent__c pc : lstPayCon){
            ChargentOrders__ChargentOrder__c co = chargOrdMap.get(pc.ZVP_Original_Chargent_Order_Id__c);
            if(co<>null){
                pc.ZVP_Chargent_Order__c = co.Id;
                pc.ZVP_Account__c = co.ChargentOrders__Account__c;
            }
        }
        update lstPayCon;
    }    
                      
    public void finish(Database.BatchableContext BC) {
    }
    
}