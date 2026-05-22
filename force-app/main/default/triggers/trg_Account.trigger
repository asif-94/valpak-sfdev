/**
 * Created by akantipu on 11/26/2019.
 */

trigger trg_Account on Account (before insert, before update, before delete, after insert, after update, after delete, after undelete) {

    new AccountTriggerHandler().run();

}