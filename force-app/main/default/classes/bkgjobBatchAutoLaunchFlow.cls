public without sharing class bkgjobBatchAutoLaunchFlow implements Database.batchable<SObject> ,  Database.RaisesPlatformEvents  {

    public String query;
    public String flowName;
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public String bkgjobKey_saved;

    public bkgjobBatchAutoLaunchFlow(String bkgjobKey) {
        current_datetime = datetime.now(); // Keep Current Time
        ZVP_Background_Job__c bkjob = [select Id, Name, Background_Job_Key__c, 
                ZVP_Str_Param_1__c, ZVP_Str_Param_2__c,
                ZVP_Query_to_Archive__c, ZVP_Active__c, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c 
            where  Background_Job_Key__c =  :bkgjobKey Limit 1];

        query =  bkjob.ZVP_Query_to_Archive__c;    
        flowName = bkjob.ZVP_Str_Param_1__c;    // Flow API Name from VP background Job
        bkgjobKey_saved = bkgjobKey;
        last_success_Datetime = bkjob.ZVP_Last_Run_Data_Processed__c;

    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    
    public void execute(Database.BatchableContext BC, List<Sobject> lstdata ) {
     // Here you Call Flow 
        //Create parameter
        Map<String, Object> flowParams = new Map<String, Object>();

        for (SObject s: lstdata ){
            flowParams.put('recordId',s.id);
        }


        // Create the Flow named in the userDefinedFlow variable
        Flow.Interview anyFlow = Flow.Interview.createInterview(flowName, flowParams);
        // Run the Flow
        anyFlow.start();
        // Retrieve a value from one of its variables
        String outputValue = (String) anyFlow.getVariableValue('outputVarName');
        System.debug('outputValue:' + outputValue);

    }

    public void finish(Database.BatchableContext BC) {
        // Set the Last Run Datetime back to bkg Job to Keep track Processed Date Time
        ZVP_Background_Job__c bkjobupd = [select Id, Name, Background_Job_Key__c, 
            ZVP_Str_Param_1__c, ZVP_Str_Param_2__c,
            ZVP_Query_to_Archive__c, ZVP_Active__c, ZVP_Last_Run_Data_Processed__c
        from ZVP_Background_Job__c 
        where  Background_Job_Key__c = :bkgjobKey_saved Limit 1];

        if ( bkjobupd.ZVP_Query_to_Archive__c.contains('last_success_Datetime') ){
            bkjobupd.ZVP_Last_Run_Data_Processed__c = current_datetime;
            update bkjobupd;
        }
        System.debug('Finished processing');

    }
    

/* Run Following to Execute Once
	Database.executeBatch(new bkgjobBatchAutoLaunchFlow('query'), 1);
*/
    
}