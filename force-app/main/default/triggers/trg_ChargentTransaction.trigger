/**
 * Created by austinturner on 10/8/18.
 */

trigger trg_ChargentTransaction on ChargentOrders__Transaction__c (before insert, before update, after insert, after update) {

     new Billing_ChargentTransactionTrgHandler().run();

}