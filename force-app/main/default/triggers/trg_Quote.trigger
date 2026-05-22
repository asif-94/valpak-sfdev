trigger trg_Quote on SBQQ__Quote__c (before insert, before update, after insert, after update, before delete, after undelete) {
    //all logic for this trigger is contained in the QuoteTriggerHandler
    new QuoteTriggerHandler().run();
}