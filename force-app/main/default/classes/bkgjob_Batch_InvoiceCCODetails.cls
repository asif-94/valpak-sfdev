public without sharing class bkgjob_Batch_InvoiceCCODetails implements  Database.batchable<SObject> {
    
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
   
    //invoices are typically only 1 bundle but decommissions may have multiple as groups by contract
    public String query = 'SELECT ' +
                                'Id, ' +
                                'Name, ' +
                                'ZVP_Clipp_Offer_Id__c, ' +
                                'ZVP_Clipp_Batch_Id__c, ' +
                                '(Select Id, blng__OrderProduct__c, blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c, blng__OrderProduct__r.ZVP_Bundle_Grouping_Id__c, blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Clipp_Offer_Id__c from blng__InvoiceInvoiceLines__r WHERE ZVP_Product_Code__c = \'CL-CCODEAL\')   ' +
                            'FROM blng__Invoice__c ' +
                            'WHERE ZVP_Clipp_Offer_Id__c = null ' +
                            'AND LastModifiedDate > :last_success_Datetime ';
                   
    public bkgjob_Batch_InvoiceCCODetails() {
        current_datetime = datetime.now(); // Keep Current Time

        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunInvoiceCCODetails'];
        if ( bkgjobs.size() > 0) {
            last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        } else{
            //2 days ago
            last_success_Datetime = DateTime.now().addDays(-2);
        }
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
		if(!Test.isRunningTest()){
        query = query + 'AND blng__Account__r.Name = \'CCO Accounts Receivable\' '  ;
    	}
        
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<blng__Invoice__c> invList) {
       
        System.enqueueJob(new invoiceCCODetails_QueueableCall(invList));
         
    }   // Batch Execute End

    public void finish(Database.BatchableContext BC) {
         // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
        if ( current_datetime != null) {
            List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunInvoiceCCODetails'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;
        
        }

        System.debug('Finished processing');
       
    }
}