trigger trg_Refund on blng__Refund__c (before insert, before update, after insert, after update) {
    new RefundTriggerHandler().run();
}