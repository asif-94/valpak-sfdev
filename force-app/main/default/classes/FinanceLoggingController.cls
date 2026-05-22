public with sharing class FinanceLoggingController {

    @AuraEnabled(cacheable=false)
    public static string getFinanceTransactions(Date asOfDate, ID franId, String view, String useDate){
        
        system.debug('as of date: '+ asOfDate);
        system.debug('franId: ' + franId);
        system.debug('view: ' + view);
        system.debug('use date: ' + useDate);
       
        //call background job and pass ID back to LWC
        bkgjob_Batch_FinanceLoggingController bkgjob = new bkgjob_Batch_FinanceLoggingController(asOfDate, franId, view, useDate);
        Id batchProcessId = Database.executeBatch(bkgjob, 200);
        
        return batchProcessId;

    }
}