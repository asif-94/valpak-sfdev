public without sharing class  UserDefaultsTriggerHandler extends TriggerHandler{

    //------------------ Constructor---------------------------------------------//
        public UserDefaultsTriggerHandler() {
    
        }
    
    
    //------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('UserDefaultsTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);
    
            
    
        }
    
    
    //------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('UserDefaultsTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('UserDefaultsTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ before delete---------------------------------------------//
        protected override void beforedelete() {
          //  System.debug('UserDefaultsTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
         //   System.debug('UserDefaultsTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('UserDefaultsTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);
            create_Approves(Trigger.New, null); 
        }
    
    //------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('UserDefaultsTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('UserDefaultsTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
            create_Approves(Trigger.New, Trigger.oldMap);
        }
    
    
    //------------------ after delete---------------------------------------------//
        protected override void afterdelete() {
        //    System.debug('UserDefaultsTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
        //    System.debug('UserDefaultsTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ after undelete------------------------------------------//
        protected override void afterundelete() {
         //   System.debug('UserDefaultsTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
         //   System.debug('UserDefaultsTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }
    //---------------------------------------------------------------------------//
    @TestVisible
    private void create_Approves(List<ZVP_User_Defaults__c> lstuserDefaults, Map<Id, Sobject> oldMap){
        list<ZVP_User_Defaults__c> lstUd = new List<ZVP_User_Defaults__c>();
        Set<Id> ApprrIds = new Set<ID>();
        for ( ZVP_User_Defaults__c ud: lstuserDefaults) {

            if ( ud.ZVP_Approver1__c <> null)
                ApprrIds.add(ud.ZVP_Approver1__c);            
            if ( ud.ZVP_Approver2__c <> null)
                ApprrIds.add(ud.ZVP_Approver2__c);
            if ( ud.ZVP_Delegated_User__c <> null)
                ApprrIds.add(ud.ZVP_Delegated_User__c);
        }

        // Find List of Users Did Not Have Approver Record Already
        List<sbaa__Approver__c> lstApprover = new List<sbaa__Approver__c>();
        for ( User u: [select Id, Name from User 
            where IsActive = true 
            and id in :ApprrIds
            and id NOT in ( select   sbaa__User__c from sbaa__Approver__c )]){
                sbaa__Approver__c apr =  new sbaa__Approver__c();
                apr.Name = u.Name;
                apr.sbaa__User__c  = u.id;
                lstApprover.add(apr);
            }
        if (lstApprover.size() > 0){   // Create New Approver Record
            insert lstApprover;
        }
    }   // Cre Approvers

        }   // Oppt Trigger Handler