public with sharing class FranchiseBillingTransition_UserStfComm_b implements Database.batchable<SObject> {

    Id franAccountid;
    String emailbody = '';

    
    public String query =  'select Id, Name, ZVP_Account__c, ' +
                ' ZVP_Account_Control__c, ZVP_User__c, ZVP_Active__c, ZVP_Staff_Position__c, ZVP_Override_Commission_Plan_Assignment__c, ZVP_Override_Commission_Plan_EffectDate__c ' +
                ' from ZVP_UserStaff__c ' +
                ' where ZVP_Account__c = :franAccountid ' +
                ' and ZVP_Active__c = true ' +
                ' and ZVP_User__r.IsActive = true ' ;

    public FranchiseBillingTransition_UserStfComm_b(Id franchiseid, String selectedTab,
                                                    String selectedItem ){
        franAccountid = franchiseid;
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<ZVP_UserStaff__c> lstuserStaff) {

        //UserStaffTriggerHandler.assign_default_Compensation_plan(lstuserStaff);
        UserStaffTriggerHandler.assignCommissionPlan(lstuserStaff, null);
    }

    public void finish(Database.BatchableContext BC) {

        emailbody += 'User Commission Template Assignment Completed.';
        System.debug('Finished processing');
        Util.sendMail(UserInfo.getUserEmail(),Util.getFranbyId(franAccountid).Name + ' - User Commission Plan',
                        emailbody);
    }


}