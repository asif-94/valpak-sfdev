global class LoadLeadBatch implements Database.batchable<sObject>,  Database.Stateful {

global List<Lead> myLeadList;
global Integer Total_Records = 0;
global Integer Error_records;
global String err_text = '';

global LoadLeadBatch(List<Lead> objList){
    myLeadList = objList;
    Total_Records = myLeadList.size();
    Error_records = 0;
}       // Constructor
 
global List<Lead> start(Database.BatchableContext BC)
   {
   return myLeadList;
   }        // Query
 
global void execute(Database.BatchableContext BC, List<sObject> scope)
   {
   List<Lead> currLeadList;
   currLeadList = (List<Lead>) scope;
   integer loop_index = 0;
        system.debug('Before Save:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
        List<Database.UpsertResult>  saveResults = Database.upsert(currLeadList, false);
        system.debug('After Save:' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime());
        for (Database.UpsertResult saveResult : saveResults) {
        system.debug('Save Sts:' + saveResult.isSuccess() );
         if (!saveResult.isSuccess()) {
          Error_records++;
          err_text = err_text + '\n' +
                     currLeadList[loop_index].Company + ',' +
                     currLeadList[loop_index].LastName + ',';
          system.debug('Err Text:' + err_text );
          System.debug('Erros:' + Error_records + '/' + Total_Records );
          for (Database.Error error : saveResult.getErrors()) {
           err_text = err_text + error.getMessage();
          }     // Errors Lines
         }  // Error

          loop_index++;        
         } // For all Leads Upsert Results

   }        // Execute

global void finish(Database.BatchableContext BC)
   {
   string errbody;
   system.debug('Finish Err Text:' + err_text );
   System.debug('Finish Errors:' + Error_records + '/' + Total_Records );
   // Get the ID of the AsyncApexJob representing this batch job
   // from Database.BatchableContext.
   // Query the AsyncApexJob object to retrieve the current job's information.
   AsyncApexJob a = [SELECT Id, Status, NumberOfErrors, JobItemsProcessed,
      TotalJobItems, CreatedBy.Email
      FROM AsyncApexJob WHERE Id = :BC.getJobId()];
   // Send an email to the Apex job's submitter notifying of job completion.
   Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
   String[] toAddresses = new String[] {a.CreatedBy.Email};
   mail.setToAddresses(toAddresses);
   mail.setSubject('Load Leads List Status: ' + a.Status);
   errbody = 'Total Records:' + Total_Records + '\n' +
             'Total Errors : ' + Error_records + '\n' ;
   if (err_text <> '' ) {
   errbody = errbody +  '\n' +
   'Company,Last Name, Error Text' +   err_text;
   }
   mail.setPlainTextBody (errbody);

   Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
 
   }        // Finish

}       // Class