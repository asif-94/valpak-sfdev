/**
 * Created by austinturner on 5/25/18.
 */

trigger trq_QuoteLine on SBQQ__QuoteLine__c (before insert, after insert, before update, before delete , after update, after delete) {

    new QuoteLineTriggerHandler().run();

}