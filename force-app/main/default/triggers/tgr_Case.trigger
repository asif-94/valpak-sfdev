trigger tgr_Case on Case (before insert, before update, after insert, after update, before delete, after undelete) {
    new CaseTriggerHandler().run();
}