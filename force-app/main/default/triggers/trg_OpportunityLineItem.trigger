/**
 * Created by akantipu on 5/11/2020.
 */

trigger trg_OpportunityLineItem on OpportunityLineItem (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    new OpportunityLineItemTriggerHandler().run();
}