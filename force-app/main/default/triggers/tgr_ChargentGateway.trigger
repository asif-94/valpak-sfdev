trigger tgr_ChargentGateway on ChargentBase__Gateway__c (before insert, before update, after insert, after update, before delete, after undelete) {
	new ChargentGatewayTriggerHandler().run();
}