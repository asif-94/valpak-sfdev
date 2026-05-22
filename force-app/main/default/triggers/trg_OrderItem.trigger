/**
 * Created by aturner on 4/26/18.
 */

trigger trg_OrderItem on OrderItem (before insert, after insert, before update, after update) {

    new OrderItemTriggerHandler().run();

}