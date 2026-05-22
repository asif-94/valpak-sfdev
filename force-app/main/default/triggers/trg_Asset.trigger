/**
 * Created by austinturner on 5/16/18.
 */

trigger trg_Asset on Asset (before insert, after insert, before update, after update) {

    new AssetTriggerHandler().run();

}