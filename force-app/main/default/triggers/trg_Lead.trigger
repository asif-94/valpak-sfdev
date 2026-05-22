/**
 * Created by akantipu on 10/15/2019.
 */

trigger trg_Lead on Lead (before insert, before update, after insert, after update, before delete) {
    new LeadTriggerHandler().run();
}