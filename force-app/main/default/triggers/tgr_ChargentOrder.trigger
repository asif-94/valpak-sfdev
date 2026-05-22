trigger tgr_ChargentOrder on ChargentOrders__ChargentOrder__c (before insert, before update, after insert, after update, before delete, after undelete) {
    new ChargentOrderTriggerHandler().run();
}