/**
 * Created by akantipu on 1/12/2020.
 */

trigger trg_UserStaff on ZVP_UserStaff__c (before insert, before update, before delete, after insert, after update) {

    new UserStaffTriggerHandler().run();

}