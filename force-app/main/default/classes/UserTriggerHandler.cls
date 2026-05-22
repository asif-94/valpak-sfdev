public without sharing class  UserTriggerHandler extends TriggerHandler{

    //------------------ Constructor---------------------------------------------//
        public UserTriggerHandler() {
    
        }
    
    
    //------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('UserTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);
             
    
        }
    
    
    //------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('UserTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('UserTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);

        }
    
    
    //------------------ before delete---------------------------------------------//
        protected override void beforedelete() {
          //  System.debug('UserTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
         //   System.debug('UserTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('UserTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);
            Auto_Assign_Permission_SetsGroups(Trigger.new, null, null);
        }
    
    //------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('UserTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('UserTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
            Auto_Assign_Permission_SetsGroups(Trigger.new, Trigger.old, Trigger.oldMap);

            //check if commission plans need update and queue if needed
            assignCommissionPlanForUsers(Trigger.new, Trigger.oldMap);

        }
    
    
    //------------------ after delete---------------------------------------------//
        protected override void afterdelete() {
        //    System.debug('UserTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
        //    System.debug('UserTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ after undelete------------------------------------------//
        protected override void afterundelete() {
         //   System.debug('UserTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
         //   System.debug('UserTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }
  

    @TestVisible
    Private void Auto_Assign_Permission_SetsGroups(List<User> lstnew, List<User> lstold, Map<Id, Sobject> oldMap){
 
        // Find what Users have to Process
        Set<String> usrPfs = New Set<String>();
        Set<Id> UsersPS = New Set<Id>();
        Set<Id> UsersEngage = New Set<Id>();
        Set<Id> UsersFranSts = New Set<Id>();
        //Set<Id> UsersFranNum = New Set<Id>();
        Set<Id> usrIds = new Set<Id>();
        for (User u: lstnew){
            if ( u.User_License_Type__c <> 'Salesforce') Continue;
                // Up on Insert
            usrIds.add(u.id);
            usrPfs.add(u.Profile_Name__c);
            if ( Trigger.isInsert ) {
                UsersPS.add(u.id);
                UsersEngage.add(u.id);
                UsersFranSts.add(u.id);
                continue;
            }
                // Up on Status or Profile Change
            User oldLine = (User)oldMap.get(u.Id);
            if ( u.IsActive <> oldLine.IsActive || 
                u.ProfileId <> oldLine.ProfileId ||
                u.division <> oldLine.Division ) {
                    UsersPS.add(u.id); 
                    UsersEngage.add(u.id);
                    UsersFranSts.add(u.id);  
            }
                // Up on Engage License Date Change
            if ( u.ZVP_Engage_License_Date__c <> oldLine.ZVP_Engage_License_Date__c){
                UsersEngage.add(u.id);  
            }
              // Up on VPO Staff Ids Change
            if ( u.VPO_All_Staff_Ids__c <> oldLine.VPO_All_Staff_Ids__c){
                UsersFranSts.add(u.id);  
            }
        } // Users

        if (UsersPS.size() == 0 && UsersEngage.size() == 0 && UsersFranSts.size() == 0 ) 
            return;

        // Read Master Data
        Map<String,PermissionSet> PSMap = new Map<String,PermissionSet>(); 
        for(PermissionSet ps: [select Id, Name, Label , IsCustom , Description from  PermissionSet] ){
            PSMap.put(ps.Name, ps); 
        }

        List<PermissionSetAssignment> lstPSA = new List<PermissionSetAssignment>();
        lstPSA = [select Id, AssigneeId,  PermissionSetGroup.DeveloperName, PermissionSetId,  PermissionSet.Name, Assignee.Name 
                        from PermissionSetAssignment 
                        where AssigneeId in :usrIds];
        List<ZVP_Auto_PS_Assignment__mdt> psmdt = new List<ZVP_Auto_PS_Assignment__mdt>();
        psmdt = [ select Id,Label,  Profile_Name__c,  PS_Name__c,
                    Franchise_Status__c,  Engage_License__c
                    from ZVP_Auto_PS_Assignment__mdt 
                    where Profile_Name__c in :usrPfs 
                    ];
        system.debug('psmdt:' + psmdt);
        List<ZVP_UserStaff__c> lstUsrStf = new List<ZVP_UserStaff__c>();
        lstUsrStf = [select Id, ZVP_User__c, ZVP_Account__r.ZVP_Franchise_s_Status__c  
                        from ZVP_UserStaff__c where ZVP_User__c in :usrIds];

        List<PermissionSetAssignment> lstPSAInsert = new List<PermissionSetAssignment>();
        List<PermissionSetAssignment> lstPSAdelete = new List<PermissionSetAssignment>();
        // Now Process Data
        for (User u: lstnew)   {

            system.debug('User:' + u.Name + u.isActive + u.ZVP_Engage_License_Date__c + u.Profile_Name__c  );
            
                if ( u.IsActive == false){
                    Delete [Select Id from PermissionSetAssignment
                    where AssigneeId = :u.id 
                    and ( Not PermissionSet.Name Like 'X00%' )] ;     
                    continue;
                }
                // For Active Logins Add New Permission Sets , if not already exists
                    // Auto PSA 
                    if (UsersPS.contains(u.id) ){
                    for(ZVP_Auto_PS_Assignment__mdt md :psmdt){
                        if ( md.Profile_Name__c <> u.Profile_Name__c) Continue;

                        if ( md.Engage_License__c == true || 
                             md.Franchise_Status__c <> null) Continue;    // Skip Engage/Fran Filter

                             // Find if Already Assigned
                        if ( isPSAlreadyAssigned(u, PSMap.get(md.PS_Name__c), lstPSA ) <> null)
                            continue;

                        PermissionSetAssignment newpsa = new PermissionSetAssignment();
                        newpsa.AssigneeId = u.id;
                        newpsa.PermissionSetId = PSMap.get(md.PS_Name__c)?.id;
                        lstPSAInsert.add(newpsa);
                    } // all MetaData
                }   // Auto PS

                // Auto Engage PSA
                if (UsersEngage.contains(u.id) ){

                    for(ZVP_Auto_PS_Assignment__mdt md :psmdt){
                        if ( md.Profile_Name__c <> u.Profile_Name__c) Continue;

                        if ( md.Engage_License__c == false) Continue;    // Skip NON Engage Filter
                        // Find if Already Assigned
                        PermissionSetAssignment psaTemp = isPSAlreadyAssigned(u,PSMap.get(md.PS_Name__c), lstPSA  );
                        if ( psaTemp <> null){
                            if ( u.ZVP_Engage_License_Date__c == null)
                                lstPSAdelete.add(psaTemp);
                            continue;
                        }
                        // Add New PS when License Date Set
                        if ( u.ZVP_Engage_License_Date__c <> null){
                            PermissionSetAssignment newpsa = new PermissionSetAssignment();
                            newpsa.AssigneeId = u.id;
                            newpsa.PermissionSetId = PSMap.get(md.PS_Name__c)?.id;
                            lstPSAInsert.add(newpsa);
                        }
                        
                    }       // all MetaData

                }   // Engage

                // Franchise Status
                if (UsersFranSts.contains(u.id) ){

                    for(ZVP_Auto_PS_Assignment__mdt md :psmdt){
                        if ( md.Profile_Name__c <> u.Profile_Name__c) Continue;

                        if ( md.Franchise_Status__c == null) Continue;    // Skip NON Fran Filter
                        // Fran Status Match Franchise Found for User
                        Boolean franStsMatchUserFound = false;
                        for(ZVP_UserStaff__c us: lstUsrStf){
                            if ( us.ZVP_Account__r.ZVP_Franchise_s_Status__c == md.Franchise_Status__c) {
                                franStsMatchUserFound = true;
                                break;
                            } 
                        }
                        if ( franStsMatchUserFound == false) continue;  // Not Match to Fran Status

                        // Find if Already Assigned
                        if ( isPSAlreadyAssigned(u, PSMap.get(md.PS_Name__c), lstPSA  ) <> null)
                            continue;

                        PermissionSetAssignment newpsa = new PermissionSetAssignment();
                        newpsa.AssigneeId = u.id;
                        newpsa.PermissionSetId = PSMap.get(md.PS_Name__c)?.id;
                        lstPSAInsert.add(newpsa);
                    }       // all MetaData

                }   // Engage


            
        }   // for all Users  
        UserPermissionSetsUpdateQ updatePSJob = new UserPermissionSetsUpdateQ(lstPSAInsert, lstPSAdelete);
        ID jobID = System.enqueueJob(updatePSJob);
        /*
        if ( lstPSAInsert.size() > 0 && !Test.isRunningTest()){
            system.debug('Auto Assign Final List:' + lstPSAInsert);
            insert lstPSAInsert;
        }
        if ( lstPSAdelete.size() > 0 && !Test.isRunningTest() ){
            delete lstPSAdelete;
        }  
        */
    }   // AUto PS Class

    @TestVisible
    private PermissionSetAssignment isPSAlreadyAssigned(User u, PermissionSet ps,
                                    List<PermissionSetAssignment> lstPSA  ){
        Boolean alreadyexists = false;
        PermissionSetAssignment psaRecord = new PermissionSetAssignment();
        for (PermissionSetAssignment psa: lstPSA ){
            if ( psa.AssigneeId == u.id && psa.PermissionSetId == ps?.id){
                    alreadyexists = true;
                    psaRecord = psa;
                    break;  
                }
        }
        if ( alreadyexists)
            return psaRecord;
        else  
            return null;

        }


    public void assignCommissionPlanForUsers( list<User> users, map<Id, sObject> oldMap){

        //both fields must be set with valid date change
        set<Id> userIdsComm = new set<Id>();
        for(User u : users){
            if(u.ZVP_Commission_Plan_Assignment__c <> null && u.ZVP_Commission_Plan_Effective_Date__c <> null){
                User oldUser = (User)oldMap.get(u.Id);

                if(oldUser.ZVP_Commission_Plan_Effective_Date__c == null){
                    //date was null and now set
                    userIdsComm.add(u.Id);
                } else if(oldUser.ZVP_Commission_Plan_Effective_Date__c < u.ZVP_Commission_Plan_Effective_Date__c){
                    //new date must be after prev value
                    //plan assignment may or may not have changed
                    userIdsComm.add(u.Id);
                }
            }
        }

        if(userIdsComm.size()>0){
            if ( Util.isAsyncProcess() ) {
                    AssignCommissionPlans.AssignCommissionPlans( userIdsComm , 'User');
            }
            else {
                ID jobID = System.enqueueJob(new AssignCommissionPlans_QueueableCall(userIdsComm, 'User'));
                System.debug('jobID'+jobID);
            }       
        } 
    }
    

}   // user Trigger Handler