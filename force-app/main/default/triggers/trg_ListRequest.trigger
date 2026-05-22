trigger trg_ListRequest on ZVP_List_Request__c (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    new ListRequestTriggerHandler().run();
}