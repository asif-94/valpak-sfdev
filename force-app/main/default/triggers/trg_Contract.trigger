/**
 * Created by austinturner on 5/10/18.
 */

trigger trg_Contract on Contract (before insert, before update, before delete, after insert, after update, after delete, after undelete) {

    new ContractTriggerHandler().run();

}