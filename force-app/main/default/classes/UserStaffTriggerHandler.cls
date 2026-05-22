/**
 * Created by akantipu on 1/12/2020.
 * 3/2/2021 EMB User staff delete/ inactivate logic for case team membership
 */

public class UserStaffTriggerHandler  extends TriggerHandler{

    // Constructor
    public UserStaffTriggerHandler() {


    }

    //before insert
    protected override void beforeInsert() {

        /* Assign Account and/or Account Control if Null from Other Object */
        assign_account_control(Trigger.new);
        /* Assign Next Staff Id for this Franchise , if not Passed from Interface */
        assign_next_staff_Id(Trigger.new);
    }

    //before update
    protected override void beforeupdate() {

    }

    //before delete
    protected override void beforedelete() {

    }

    //after insert
    protected override void afterinsert() {
      //  assign_default_Compensation_plan(Trigger.new);
        assignCommissionPlan(Trigger.new, null);
    }

    //after update
    protected override void afterupdate() {

        /* Insert User Defaults If did not exist already */
        create_user_defaults(Trigger.New, Trigger.oldMap);

        // Up on User Saff Activated Assign Default Commission
        List<ZVP_UserStaff__c> lstUserStaffs2 = CPQ_Utils.findRecsWithMatchingValue(Trigger.new,'ZVP_Active__c',true); //activating in different order than expected to check against user fields in method
        if (!lstUserStaffs2.isEmpty()) {
            //assign_default_Compensation_plan(lstUserStaffs2);
            assignCommissionPlan(lstUserStaffs2, Trigger.oldMap);
        }

        
        //Upon userstaff deactivation
        List<ZVP_UserStaff__c> lstUserStaffs = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'ZVP_Active__c');
        List<ZVP_UserStaff__c> lstUserStaffs4 = CPQ_Utils.findRecsWithMatchingValue(lstUserStaffs,'ZVP_Active__c',false);
        Set<Id> userIds = CPQ_Utils.getIdSetFromList(lstUserStaffs4, 'ZVP_User__c');
        if (!lstUserStaffs4.isEmpty()) {
            delete_CaseTeamMembership(lstUserStaffs4, userIds);
        }

    }

    //after delete
    protected override void afterDelete(){
        Set<Id> userIds = CPQ_Utils.getIdSetFromList(Trigger.old, 'ZVP_User__c');
        delete_CaseTeamMembership(Trigger.old, userIds);

    }

    @TestVisible
    private void assign_account_control(List<ZVP_UserStaff__c> lstuserStaff){
        for ( ZVP_UserStaff__c us: lstuserStaff) {
            if ( us.ZVP_Account_Control__c == null &&
                    us.ZVP_Account__c <> null)
                us.ZVP_Account_Control__c = util.getFranbyId(us.ZVP_Account__c).ZVP_Account_Control__c;

            if ( us.ZVP_Account_Control__c <> null &&
                    us.ZVP_Account__c == null)
                us.ZVP_Account__c = util.getAcctControlbyId(us.ZVP_Account_Control__c).ZVP_Account__c;
        }
    }

    @TestVisible
    private void assign_next_staff_Id(List<ZVP_UserStaff__c> lstuserStaff){

        set<id> accntids = new set<id>();
        List<ZVP_Account_Control__c> acl = new List<ZVP_Account_Control__c>();

        for ( ZVP_UserStaff__c us: lstuserStaff) {
            if ( us.Name <> null ) continue;        // Only when No User Staf Id Passed
            ZVP_Account_Control__c ac =  util.getAcctControlbyId(us.ZVP_Account_Control__c);
            if ( ac.ZVP_Last_Staff_Number__c == null ||
                    ac.ZVP_Last_Staff_Number__c == 0 )   {
                us.adderror('Auto Assign Next staff is Skipped. User Staff Id is required. ');
                continue;
            }

            ac.ZVP_Last_Staff_Number__c++;        // Add next Number
            us.name = ac.ZVP_Account_Number__c + util.zeropad( (long) ac.ZVP_Last_Staff_Number__c , 4);

            util.mapAcctControlId.put(ac.id, ac);
            accntids.add(ac.id);
        }   // For all User Staff
        for (id a:accntids )
            acl.add(util.getAcctControlbyId(a));

        if ( acl.size() > 0)
            update acl;         // Update Last Staff Number to Acct Control

    }       //New Acct Control

    @TestVisible
    private void create_user_defaults(List<ZVP_UserStaff__c> lstuserStaff, Map<Id, Sobject> oldMap){
        list<ZVP_User_Defaults__c> lstUd = new List<ZVP_User_Defaults__c>();

        for ( ZVP_UserStaff__c us: lstuserStaff) {

            if ( us.ZVP_User__c == null) continue;

            ZVP_UserStaff__c oldLine = (ZVP_UserStaff__c)oldMap.get(us.Id);

            if ( us.ZVP_User__c == oldLine.ZVP_User__c )
                Continue;

            if ( util.getUserDefaults(us.ZVP_Account_Control__c , us.ZVP_User__c) <> null)
                continue;           // Already Exists User Defaults so  skip to create new

            ZVP_User_Defaults__c ud = new ZVP_User_Defaults__c();
            ud.ZVP_Account_Control__c = us.ZVP_Account_Control__c;
            ud.User__c = us.ZVP_User__c;
            ud.ZVP_Threshold_Percentage__c = 0;
            lstUd.add(ud);

        } // for all User Staff
        if ( lstUd.size() > 0)
            insert lstUd;       // Insert new User Defaults
    }


    
    
    public static void assignCommissionPlan(List<ZVP_UserStaff__c> userStaffs, map<Id, sObject> oldMap){
        system.debug('assignCommissionPlan called - check if action needed');
        
        set<Id> usIds = CPQ_Utils.getIdSetFromList(userStaffs, 'Id');
        //check on billing
        List<ZVP_UserStaff__c> lstuserStaff = new list<ZVP_UserStaff__c>([  SELECT Id, ZVP_User__c, ZVP_Staff_Position__c, ZVP_Active__c,
                                                                                ZVP_Override_Commission_Plan_Assignment__c, ZVP_Override_Commission_Plan_EffectDate__c
                                                                            FROM ZVP_UserStaff__c 
                                                                            WHERE Id IN :usIds
                                                                            AND ZVP_Account__r.ZVP_Franchise_Using_Billing__c = true]);

        //check if user already has a value in Commission Plan Assignment
        //If null, then look at userstaff position and set picklist based on below and set plan effective date to 1/1/2000.  
        //If not null, then no action for user.
        set<Id> userIds = new set<Id>();
        map<Id, string> userPositionMap = new map<Id, string>(); //will use latest.  should all be the same anyways if mult
        for(ZVP_UserStaff__c us : lstuserStaff){
            if(us.ZVP_Active__c){ 
                userIds.add(us.ZVP_User__c);
                userPositionMap.put(us.ZVP_User__c, us.ZVP_Staff_Position__c);
            }
        }

        if(userIds.size()>0){
            list<User> users = [SELECT Id, ZVP_Commission_Plan_Assignment__c, ZVP_Commission_Plan_Effective_Date__c 
                                FROM User 
                                WHERE ZVP_Commission_Plan_Assignment__c = NULL 
                                AND Id IN :userIds];

            if(users.size()>0){
                system.debug('set user level commissions');
                for(User u : users){

                    string position = userPositionMap.get(u.Id);
                    switch on position {
                        when 'Inside Sales Account Executive[ISAE]', 'Inside Service Rep[ISR]' {
                            u.ZVP_Commission_Plan_Assignment__c = 'Inside Sales Account Executive';
                        }
                        when 'Inside Sales Consultant[ISC]' {
                            u.ZVP_Commission_Plan_Assignment__c = 'Inside Sales Consultant';
                        }
                        when 'Administration[AD]', 'CSR-HomeOffice[CSR]', 'Office Manager[OM]' {
                            u.ZVP_Commission_Plan_Assignment__c = 'No Commission';
                        }
                        when else{
                            u.ZVP_Commission_Plan_Assignment__c = 'Base';
                        }
                    }

                    u.ZVP_Commission_Plan_Effective_Date__c = date.newInstance(2000, 1, 1);
                }

                update users;
            }

        }

        //userstaff level commission plan
        //both assignment and date need to be set where if date is changed then must be after previous value
        set<Id> userStaffIds = new set<Id>();
        for(ZVP_UserStaff__c usf : lstuserStaff){
            if(usf.ZVP_Override_Commission_Plan_Assignment__c <> null && usf.ZVP_Override_Commission_Plan_EffectDate__c <> null){
                ZVP_UserStaff__c oldUs = (ZVP_UserStaff__c)oldMap.get(usf.Id); 
                if(oldUs == null){ 
                    //will be null if afterinsert call
                    system.debug('US comm: new userstaff with overrides set');
                    userStaffIds.add(usf.Id);
                } else if(oldUs.ZVP_Override_Commission_Plan_EffectDate__c == null){
                    //date was null and now set
                    system.debug('US comm: userstaff override set for first time');
                    userStaffIds.add(usf.Id);
                } else if(oldUs.ZVP_Override_Commission_Plan_EffectDate__c < usf.ZVP_Override_Commission_Plan_EffectDate__c ){
                    //then new date must be after prev value
                    //plan may or may not have changed
                    system.debug('US comm: userstaff override update');
                    userStaffIds.add(usf.Id);
                } 

            }
        }

        if(userStaffIds.size()>0){
            if ( Util.isAsyncProcess() ) {
                    system.debug('call AssignCommissionPlans');
                    AssignCommissionPlans.AssignCommissionPlans( userStaffIds , 'ZVP_UserStaff__c');
            }
            else {
                system.debug('call AssignCommissionPlans_QueueableCall');
                ID jobID = System.enqueueJob(new AssignCommissionPlans_QueueableCall(userStaffIds, 'ZVP_UserStaff__c'));
                System.debug('jobID'+jobID);
            }       
        } 


    }


    public void delete_CaseTeamMembership (List<ZVP_UserStaff__c> lstUserStaff, Set<Id> userIds){
        List<CaseTeamMember> toDelete = new List<CaseTeamMember>();
        
		List<ZVP_UserStaff__c> activeUserStaffs = new List<ZVP_UserStaff__c>([
            SELECT Id, ZVP_User__c, ZVP_Active__c, ZVP_Account__c FROM ZVP_UserStaff__c WHERE ZVP_Active__c = TRUE and ZVP_User__c IN: userIds]);

        //not the exact list but narrow down on users affected
        List<CaseTeamMember> userCaseTeam = new List<CaseTeamMember>([
            SELECT Id, MemberId, Parent.AccountId, Parent.Account.ZVP_Franchise__c
            FROM CaseTeamMember
            WHERE MemberId IN: userIds
            ]);

        For(ZVP_UserStaff__c us : lstUserStaff){
            Boolean skip = false;
            Id userId = us.ZVP_User__c;
            Id franchiseId = us.ZVP_Account__c;
            
            //only delete case team members if there are zero active userstaffs for that user and franchise (can have multiple)
            for(ZVP_UserStaff__c usAct : activeUserStaffs){
                if(usAct.ZVP_User__c == userId && usAct.ZVP_Account__c == franchiseId) skip = true;
            }
            
            //grab ctms for deletion
            if(skip == false){
                for(CaseTeamMember ctm : userCaseTeam){
                    if(ctm.MemberId == userId && (ctm.Parent.AccountId == franchiseId || ctm.Parent.Account.ZVP_Franchise__c == franchiseId)) toDelete.add(ctm);
                }
            }
        }

        if(toDelete.size()>0){
            delete toDelete;
        }

    }

    
    }       // End of Class