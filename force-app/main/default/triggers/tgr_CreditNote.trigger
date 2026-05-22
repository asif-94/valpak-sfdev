trigger tgr_CreditNote on blng__CreditNote__c (before insert, before update, after insert, after update, before delete, after undelete) {
    
    	new CreditNoteTriggerHandler().run();
}