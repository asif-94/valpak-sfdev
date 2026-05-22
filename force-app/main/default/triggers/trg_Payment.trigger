/**
 * Created by austinturner on 10/8/18.
 */

trigger trg_Payment on blng__Payment__c (before insert, before update, after insert, after update) {

    new PaymentTriggerHandler().run();

}