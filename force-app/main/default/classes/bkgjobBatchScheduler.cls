public with sharing class bkgjobBatchScheduler implements Database.batchable<SObject>,  Database.RaisesPlatformEvents, Database.Stateful ,
        Schedulable {
/* Developer: Adi K 4/10/2019 
Select list of bkg Jobs list Active are valid today and Call that class based on Last Run Date Time and
secured frequency
* This Job is Called from Mule Flow with SF Rest Service for Every 2 Minutes
*/
//-----------------------------------------------------------------------------------------------//    
    public List<ZVP_Background_Job__c> lstbatch = new List<ZVP_Background_Job__c>();
    public Set<Id> ApexAsyncJobsInProgress = new Set<Id>();
    public String query;
//-----------------------------------------------------------------------------------------------//
    public bkgjobBatchScheduler() {
        // Read Back ground Scheduled Classes and Run Each one to Execute batch if neeeded
        query =   'SELECT Id, Name, ZVP_Apex_Class_Name__c, ZVP_Frequency__c , ' +
                    'ZVP_Job_Type__c, ZVP_Last_Run__c, ZVP_Minutes_Frequency__c, ZVP_Batch_Size__c ,  ' +
                    ' ZVP_Schedule_Start_Time__c, ZVP_Schedule_End_Time__c, ' +
                    ' Background_Job_Key__c, ZVP_Str_Param_1__c, ZVP_Query_to_Archive__c, ' +
                    ' ZVP_Last_AsyncApexJobId__c' + 
                    ' FROM ZVP_Background_Job__c where ZVP_Active__c = true' +
                    ' and ZVP_Start_Date__c <= Today and ZVP_End_Date__c >= Today' ;
        for ( AsyncApexJob aj:  [SELECT Id  , Status  from AsyncApexJob where CreatedDate = LAST_N_DAYS:1 
                        and  Status in( 'Queued', 'Processing', 'Preparing' ,'Holding' )]){
                    ApexAsyncJobsInProgress.add(aj.id);
                        }
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }
//-----------------------------------------------------------------------------------------------//
    public void execute(Database.BatchableContext BC, List<ZVP_Background_Job__c> bkjobs) {
	
        for( ZVP_Background_Job__c bj : bkjobs) {
            if ( ApexAsyncJobsInProgress.contains(bj.ZVP_Last_AsyncApexJobId__c) ) Continue; // Already Running
            if ( run_bkgjob (bj) ) {		// Run Success
                bj.ZVP_Last_Run__c = system.now();
                
            }
            
        }

        System.debug('Bkg Jobs List' + bkjobs);

        update bkjobs;
    }
//-----------------------------------------------------------------------------------------------//
    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');
        System.debug('Batch Jobs:' + lstbatch);
        Id jobId;
        for( ZVP_Background_Job__c b: lstbatch){
            if ( b.ZVP_Apex_Class_Name__c == 'bkgjobBatchArchiveData' &&
                    b.ZVP_Query_to_Archive__c <> null){
                b.ZVP_Last_AsyncApexJobId__c = jobId = Database.executeBatch(new bkgjobBatchArchiveData(b.ZVP_Query_to_Archive__c), (integer) b.ZVP_Batch_Size__c);
            }
            else if ( b.ZVP_Apex_Class_Name__c == 'bkgjobTransferOwner' &&
                        b.ZVP_Str_Param_1__c <> null){
                b.ZVP_Last_AsyncApexJobId__c = jobId = Database.executeBatch(new bkgjobTransferOwner(b.Background_Job_Key__c), (integer) b.ZVP_Batch_Size__c);
            }   
            else if ( b.ZVP_Apex_Class_Name__c == 'bkgjobBatchRollUp' &&
                        b.ZVP_Str_Param_1__c <> null){
                b.ZVP_Last_AsyncApexJobId__c = jobId = Database.executeBatch(new bkgjobBatchRollUp(b.Background_Job_Key__c), (integer) b.ZVP_Batch_Size__c);
                
            }   
            else if ( b.ZVP_Apex_Class_Name__c == 'bkgjobBatchAutoLaunchFlow' && 
                    b.ZVP_Str_Param_1__c <> null){
                b.ZVP_Last_AsyncApexJobId__c = jobId = Database.executeBatch(new bkgjobBatchAutoLaunchFlow(b.Background_Job_Key__c), (integer) b.ZVP_Batch_Size__c);
            }   
            else {
                b.ZVP_Last_AsyncApexJobId__c = jobId = Database.executeBatch((Database.Batchable<sObject>)createInstance(b.ZVP_Apex_Class_Name__c), (integer) b.ZVP_Batch_Size__c);
            }
        }
        update lstbatch;
    }
 //-----------------------------------------------------------------------------------------------//   
    public boolean run_bkgjob(ZVP_Background_Job__c bj){
        Type t;

        if ( bj.ZVP_Last_Run__c == null)
                bj.ZVP_Last_Run__c = System.now();

        DateTime dt = DateTime.newInstance( bj.ZVP_Last_Run__c.year(),
                    bj.ZVP_Last_Run__c.month(), bj.ZVP_Last_Run__c.day(),
                    bj.ZVP_Last_Run__c.hour(), bj.ZVP_Last_Run__c.minute(),0);
            bj.ZVP_Last_Run__c = dt;        // Use Last Run Date Time w/o Seconds

        Long dt1Long =  ( bj.ZVP_Last_Run__c == null) ? system.now().getTime()
                                : bj.ZVP_Last_Run__c.getTime();
            Long dt2Long = system.now().getTime();
            Long milliseconds = dt2Long - dt1Long;
            Long seconds = milliseconds / 1000;
            Long minutes = seconds / 60;
            Long hours = minutes / 60;
            Long days = hours / 24;

        // Ristrict the Job Run Sch St and Sch End  Time, If Specified
        if ( bj.ZVP_Schedule_Start_Time__c != null ) {
            if (! ( bj.ZVP_Schedule_Start_Time__c <= system.now().Time() &&
                bj.ZVP_Schedule_End_Time__c  >= system.now().Time() ))
                return false;       // NOT With in Time Specified
        }

        if ( bj.ZVP_Frequency__c == 'Minutes' &&
                minutes < bj.ZVP_Minutes_Frequency__c) return false;  // Already ran in Last # Min
                
        if ( bj.ZVP_Frequency__c == 'Hourly' &&
                minutes <= 58) return false;  // Already ran in Last Hour
            
            
        if ( bj.ZVP_Frequency__c == 'Daily' &&                
              hours <= 23  ) return false;  // Already ran in Last Day
        
        if ( bj.ZVP_Frequency__c == 'Weekly' &&                
              days < 7  ) return false;  // Already ran in Last Week

        // Runs Once In a Month for the Same Day Based on Last Run Date Time
        if ( bj.ZVP_Frequency__c == 'Monthly' && 
            ( ( days < 28  && bj.ZVP_Last_Run__c.day() <> system.now().day() ) ||
            (bj.ZVP_Last_Run__c.date() == system.Today() ) ) ) 
                    return false;  // Already ran in Last 1 Month or Already Run Today

            
        
        if ( bj.zvp_job_type__c == 'Batch') {
                lstbatch.add(bj);
            }
        else if ( bj.zvp_job_type__c == 'Queue'){
                if ( bj.ZVP_Apex_Class_Name__c == 'QueueableBulkRollUp') {
                    ID queuejobID = System.enqueueJob( new QueueableBulkRollUp(bj.ZVP_Str_Param_1__c ) );
                    bj.ZVP_Last_AsyncApexJobId__c = queuejobID;
                } 
                else {
                    ID queuejobID = System.enqueueJob( createInstance(bj.ZVP_Apex_Class_Name__c) );
                    bj.ZVP_Last_AsyncApexJobId__c = queuejobID;
                }
                update bj;      // Update Apex Job ID
        }
        else { 
                t = Type.forName(bj.ZVP_Apex_Class_Name__c);
                bkgjobHandlerInterface v = (bkgjobHandlerInterface)t.newInstance();
                if ( bj.ZVP_Str_Param_1__c <> null )
                        v.ProcessData(bj.ZVP_Str_Param_1__c);       // Pass Immediate Str Param 1
                
                }
        
        return true;
    }
//-----------------------------------------------------------------------------------------------//
    public static Object createInstance(String clz) {
        Type typ = Type.forName(clz);
        Object instance = null;
        if (typ != null) {
            instance = typ.newInstance();
        }
    
        if (instance == null) {
            // Raise Error
        }
    
        return instance;
	}		// Create Class Instance
//-----------------------------------------------------------------------------------------------//    
    /* Run Following to Execute Once
Database.executeBatch(new bkgjobBatchScheduler(), 1);
*/
/* Run Following to Execute  Every 5 Min
system.schedule('bkg Job Scheduler: Hour + 2 Min', '0 2 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 7 Min', '0 7 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 12 Min', '0 12 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 17 Min', '0 17 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 22 Min', '0 22 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 27 Min', '0 27 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 32 Min', '0 32 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 37 Min', '0 37 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 42 Min', '0 42 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 47 Min', '0 47 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 52 Min', '0 52 * * * ?', new bkgjobBatchScheduler());
system.schedule('bkg Job Scheduler: Hour + 57 Min', '0 57 * * * ?', new bkgjobBatchScheduler());
*/
    
}