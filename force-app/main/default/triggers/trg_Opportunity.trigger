/**
 * Created by akantipu on 5/8/2020.
 */

trigger trg_Opportunity on Opportunity (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
    new OpportunityTriggerHandler().run();
}