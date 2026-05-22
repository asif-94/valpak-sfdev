/**
 * Created by akantipu on 6/1/2020.
 */
trigger trg_Job on ZVP_Job__c (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    new JobTriggerHandler().run();
}