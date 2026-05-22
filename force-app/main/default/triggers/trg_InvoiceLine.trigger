/**
 * Created by austinturner on 10/1/18.
 */

trigger trg_InvoiceLine on blng__InvoiceLine__c (before insert, after insert) {

    new InvoiceLineTriggerHandler().run();

}