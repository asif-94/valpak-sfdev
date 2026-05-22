trigger tgr_Rate_Card on ZVP_Rate_Card__c (before insert, before update, after insert, after update, before delete, after undelete) {
    new Rate_CardTriggerHandler().run();
}