/**
 * Created by austinturner on 9/11/18.
 */

trigger trg_Invoice on blng__Invoice__c (before insert, after insert, after update, before update) {

    new InvoiceTriggerHandler().run();

}