public without sharing class bkgjobBatchVPOrdersRollup implements Database.batchable<SObject> {

    public string query;
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public string query1 = 'select Id, Name from Account ' +
            ' where id in ( select ZVP_Account__c   from Order__c ' + 
            '               where LastModifiedDate >= :last_success_Datetime ' +
                                ' and RecordType.DeveloperName = \'ZVP_Franchise_Order\' )'  ;

    public bkgjobBatchVPOrdersRollup() {

        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
                                                from ZVP_Background_Job__c
                                                where Background_Job_Key__c  = 'RunBatchVPOrdersRollup'];
        if ( bkgjobs.size() > 0) {
            last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        }

        current_datetime = datetime.now(); // Keep Cuurent Time

        query = query1;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Account> accts ) {
        Set<Id> acctIds = CPQ_Utils.getIdSetFromList(accts, 'Id');
        new OrdersRollupSummary().summarizeOrders(acctIds);

    }   // End of Execution

    public void finish(Database.BatchableContext BC) {
        // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
                                    from ZVP_Background_Job__c
                                    where Background_Job_Key__c  = 'RunBatchVPOrdersRollup'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
        }
        update bkgjobs;
        System.debug('Finish process Started');
    }

}