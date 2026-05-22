/**
 * Created by austinturner on 4/30/18.
 */

trigger trg_JobNtaSelection on ZVP_Job_NTA_Selection__c (before insert, before update, after insert, after update, after delete, after undelete) {

 //   if(!JobNtaSelectionTriggerHelper.hasRun) {
        new JobNtaSelectionTriggerHelper().run();
 //   }


}