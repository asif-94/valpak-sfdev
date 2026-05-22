trigger tgr_DebitNote on blng__DebitNote__c (before insert, before update, after insert, after update, before delete, after undelete) {
    new DebitNoteTriggerHandler().run();
}