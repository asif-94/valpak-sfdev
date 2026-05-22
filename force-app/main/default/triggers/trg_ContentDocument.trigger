trigger trg_ContentDocument on ContentDocument (before insert, before update, before delete, after insert, after update, after delete) {
    new ContentDocumentTriggerHandler().run();

}