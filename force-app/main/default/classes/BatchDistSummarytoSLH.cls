public without sharing class BatchDistSummarytoSLH implements Database.batchable<SObject>   {

    Set<Id> ids = new Set<ID>();
    public String query = 'Select Id from ZVP_Sales_Line_Header__c where ID in :ids ';
 
    public BatchDistSummarytoSLH(Set<Id> ids) {
        this.ids = ids;       
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    
    public void execute(Database.BatchableContext BC, List<ZVP_Sales_Line_Header__c> lstdata ) {
     // This  is main Logic of Records in This Batch
        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(lstdata, 'id');
        JobNtaSelectionTriggerHelper.run_DistSummary_on_SLH_Now(slhIds);
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');

    }
    
 
/* Run Following to Execute Once
	Database.executeBatch(new BatchDistSummarytoSLH(), 1);
*/
    
}