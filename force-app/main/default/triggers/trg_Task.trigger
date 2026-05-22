Trigger trg_Task on Task (before insert, before update, after insert, after update, before delete) {
    new TaskTriggerHandler().run();
}