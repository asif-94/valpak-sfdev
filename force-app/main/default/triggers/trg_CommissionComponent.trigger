trigger trg_CommissionComponent on ZVP_Commission_Component__c (before insert, before update, after insert, after update) {

   new CommissionComponentTriggerHandler().run();

}