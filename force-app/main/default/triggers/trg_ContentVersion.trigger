trigger trg_ContentVersion on ContentVersion (before insert, after insert, after update, before update) {

    new ContentVersionTriggerHandler().run();
}