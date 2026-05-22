public without sharing class bkgjob_Batch_QuoteTimeTracking implements  Database.batchable<SObject> {
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
   
    //get quotes
    //don't want to do just last modified as would circularly process. limit to submit for approval aka done adding quote lines and distribution
    public String query = 'SELECT Id, ZVP_First_Quote_Line_Added_Datetime__c, ZVP_First_Quote_Line_Added_By__c, ZVP_Last_Quote_Line_Added_Datetime__c, ' +
        'ZVP_Last_Quote_Line_Added_By__c, ZVP_First_Distribution_Added_Datetime__c, ZVP_First_Distribution_Added_By__c,  ' +
        'ZVP_Last_Distribution_Added_Datetime__c, ZVP_Last_Distribution_Added_By__c, ZVP_Last_Submit_for_Approval_Datetime__c, CreatedDate ' +
        'FROM SBQQ__Quote__c ' +
        'WHERE ZVP_Last_Submit_for_Approval_Datetime__c > :last_success_Datetime ';
                   
    public bkgjob_Batch_QuoteTimeTracking() {
        current_datetime = datetime.now(); // Keep Current Time

        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunQuoteTimeTracking'];
        if ( bkgjobs.size() > 0) {
            last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        } else{
            //2 days ago
            last_success_Datetime = DateTime.now().addDays(-2);
        }
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
		        
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<SBQQ__Quote__c> quoteList) {
       
        System.enqueueJob(new QuoteTimeTracking_QueueableCall(quoteList));
         
    }   // Batch Execute End

    public void finish(Database.BatchableContext BC) {
         // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
        if ( current_datetime != null) {
            List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunQuoteTimeTracking'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;
        
        }

        System.debug('Finished processing');
       
    }
}