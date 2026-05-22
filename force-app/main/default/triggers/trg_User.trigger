trigger trg_User on User (before insert, before update, before delete,
                            after insert, after update) {

    new UserTriggerHandler().run();

}