public without sharing class bkgjobBatchSample1 implements Database.batchable<SObject> , Schedulable  {
 
    public String query;

    public bkgjobBatchSample1() {
        query =   'Select Id from User Limit 1';          
    }

    public bkgjobBatchSample1(String q) {
        query =  q;          
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

   public void execute(SchedulableContext sc) {
       Database.executeBatch(new bkgjobBatchSample1(), 1);
    }

    
    public void execute(Database.BatchableContext BC, List<Sobject> lstdata ) {
	 // This  is main Logic of Records in This Batch
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');

    }
    
 
/* Run Following to Execute Once
	Database.executeBatch(new bkgjobBatchSample1(), 1);
*/
    
}