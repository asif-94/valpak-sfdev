public without sharing class bkgjob_Batch_ChargentTransactionVoid implements Database.batchable<SObject>, Database.AllowsCallouts {
public string query;

    public bkgjob_Batch_ChargentTransactionVoid() {
        query = 'SELECT Id ' +
				'FROM ChargentOrders__Transaction__c ' +
				'WHERE ChargentOrders__Amount__c = 0.01 '+ 
            	' AND ChargentOrders__Type__c =  \'Charge\' ' +
            	' AND ChargentOrders__Response_Status__c = \'Approved\' ' +
            	' AND ChargentOrders__Payment_Method__c IN (\'Bank Account\',  \'Check\') ' +
            	' AND CreatedDate = TODAY '
            ;
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<ChargentOrders__Transaction__c> trans) {
        for(ChargentOrders__Transaction__c t : trans){
            system.debug('trans to void: ' + t.Id);
            ChargentOrders.TChargentOperations.VoidTransaction_Click(t.Id);  
        }
    }    
                      
    public void finish(Database.BatchableContext BC) {
    }
    
}