@RestResource(urlMapping='/bkgjobBatchSchedulerStart/*')
global with sharing class sfRest_bkgjobBatchSchedulerStart {
// This Class Called from Mule flow to Start VP Bkg Job Scheduler Every 2 Min
    public sfRest_bkgjobBatchSchedulerStart() {

    }

    @HttpPost
    global static void doPost(){
        Id inprogress_jobid = [SELECT Id FROM AsyncApexJob where ApexClass.Name = 'bkgjobBatchScheduler'
            and Status in ( 'Queued', 'Processing', 'Preparing' ,'Holding'  ) Limit 1]?.Id;
        System.debug('inprogress_jobid:' + inprogress_jobid);
        if ( inprogress_jobid == null){ // No Job Id then Run
            Database.executeBatch(new bkgjobBatchScheduler(), 1);
        }
        
    }
}