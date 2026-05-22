/**
 * Created by akantipu on 9/16/2020.
 */

trigger tgr_OutQueue on ZVP_QO_INTERFACE__c (before insert, before update, after insert, after update) {
     
    new OutQueueTriggerHandler().run();

}