trigger trg_UserDefaults on ZVP_User_Defaults__c  (before insert, before update, before delete, after insert, after update, after delete, after undelete) {
        new UserDefaultsTriggerHandler().run();
    }