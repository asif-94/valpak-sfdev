/**
 * Created by akantipu on 6/1/2020.
 */
trigger trg_JobNta on ZVP_JobNTA__c (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    new JobNtaTriggerHandler().run();
}