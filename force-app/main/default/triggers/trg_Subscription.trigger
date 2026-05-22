/**
 * Created by aturner on 4/23/18.
 */

trigger trg_Subscription on SBQQ__Subscription__c (after insert, after update) {

    new SubscriptionTriggerHandler().run();

}