/**
 * Created by akantipu on 8/5/2020.
 */

trigger trg_ContentDocumentLink on ContentDocumentLink (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    new ContentDocumentLinkTriggerHandler().run();
}