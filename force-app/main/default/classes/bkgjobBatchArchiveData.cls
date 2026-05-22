public without sharing class bkgjobBatchArchiveData implements Database.batchable<SObject> , Database.RaisesPlatformEvents  {

    public String query;

    //public bkgjobBatchArchiveData() {
    //    query =   'Select Id from User Limit 1 where Name = \'dummy\'';          
    //}

    public bkgjobBatchArchiveData(String q) {
        query =  q;          
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    //public void execute(SchedulableContext sc) {
    //    Database.executeBatch(new bkgjobBatchArchiveData(), 1);
    //}

    
    public void execute(Database.BatchableContext BC, List<Sobject> lstdata ) {
     // Here you delete the Recordds as Many as Possible
        Database.DeleteResult[] DR_Dels = Database.delete(lstdata,false);
      //  delete lstdata;
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');

    }
    

/* Run Following to Execute Once
	Database.executeBatch(new bkgjobBatchArchiveData('query'), 1);
*/
    
}