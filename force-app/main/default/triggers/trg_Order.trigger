/**
 * Created by austinturner on 5/10/18.
 */

trigger trg_Order on Order (before insert, after insert,before update, after update) {

    new OrderTriggerHandler().run();

}