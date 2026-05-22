public without sharing class bkgjob_PremiumAdCaseSharing implements Database.batchable<SObject> {
    
    //for ad req and ad req parent cases and support level is premium, set account owner as requestor user and add as case team member
    //includes ad request cases and ad request parent cases with support level is premium
    //excludes those already with requestor as case team member
    //remove old requestor user as case team member when update
    //run on insert, account owner change, requestor user change, support level change
    
    Set<Id> caseIds = new Set<ID>();
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    
    public Integer rowsLimit;
    public Integer Records_per_Queue;
    public String query = 'SELECT Id, ZVP_Requestor_User__c, OwnerId, ZVP_Support_Level__c, Account.OwnerId  ' +
                               ' FROM Case ' +
                               ' WHERE Id IN : caseIds ' ;
    
    public bkgjob_PremiumAdCaseSharing() {

        current_datetime = datetime.now(); // Keep Current Time
        ZVP_Background_Job__c bk = new ZVP_Background_Job__c();
        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c,
            ZVP_Select_Rows_Limit__c, ZVP_Records_per_Queue__c 
            from ZVP_Background_Job__c
        where Background_Job_Key__c  = 'RunPremiumCaseSharing'];
        if ( bkgjobs.size() > 0) {
        	last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        	bk = bkgjobs[0];
            rowsLimit = (Integer) bk.ZVP_Select_Rows_Limit__c;
        	Records_per_Queue = (Integer) bk.ZVP_Records_per_Queue__c;
        } else if(Test.isRunningTest()){
            last_success_Datetime = datetime.now().addDays(-1);
            rowsLimit = 10000;
            Records_per_Queue = 10;
        }
        
        List<Case> lstRec = [SELECT Id, ZVP_Requestor_User__c, OwnerId, ZVP_Support_Level__c, Account.OwnerId, LastModifiedDate  
                                    from Case 
                                    where Accountid <> null
                                    and ZVP_Record_Type__c IN ('AD Request Parent', 'AD Request')
                                    and ( LastModifiedDate > :last_success_Datetime OR (ZVP_Support_Level__c = 'Premium' AND ZVP_Account_Owner_is_Requestor__c = false))
                                    order by LastModifiedDate 
                                    limit :rowsLimit];

        if ( lstRec.size() > 0){
            this.caseIds = CPQ_Utils.getIdSetFromList(lstRec, 'Id');
        
        Integer records = lstRec.size() - 1;
        if (records >= 0 ) {
            current_datetime = lstRec[records].LastModifiedDate;
            }
        }   // lst SD

    }



    public bkgjob_PremiumAdCaseSharing(Set<Id> caseIds) {
        this.caseIds = caseIds;
    }
    public bkgjob_PremiumAdCaseSharing(Id caseId) {
        this.caseIds.add(caseId);
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<Case> lstCases) {
        List<Id> scopeRecordIds = new List<Id>();
        for (Case c : lstCases) {
            scopeRecordIds.add(c.Id);
        }
       
          
        System.enqueueJob(new bkgjob_PremiumAdCaseSharing_q(scopeRecordIds, Records_per_Queue));
    }   // Execute

    // Main Logic to Process Job NTAs 
    public static void calcPremiumCaseSharing(Set<Id> caseIds) {
        //get cases to process
        List<Case> lstCases = [SELECT Id, ZVP_Requestor_User__c, OwnerId, ZVP_Support_Level__c, Account.OwnerId, AccountId  
                                FROM Case 
                                WHERE Id IN : caseIds];


        //get account history to determine prev owner
        set<Id> acctIds = CPQ_Utils.getIdSetFromList(lstCases, 'AccountId');
        map<Id, Id> mapAcctIdPrevOwner = new map<Id, Id>();
        List<AccountHistory> lstHist = [SELECT CreatedDate, OldValue, NewValue, AccountId 
                                FROM AccountHistory 
                                WHERE AccountId IN :acctids
                                AND Field = 'Owner'
                                ORDER BY CreatedDate]; //must be ordered

        for(AccountHistory ah : lstHist) {
            if(String.ValueOf(ah.OldValue).left(3)=='005') mapAcctIdPrevOwner.put(ah.AccountId, (Id)ah.OldValue);
        }
        
        //Get current case team members
        List<CaseTeamMember> lstCaseTeam = [SELECT Id, MemberId, ParentId, TeamRoleId 
                                FROM CaseTeamMember 
                                WHERE ParentId IN : caseIds];

        map<Id, List<CaseTeamMember>> mapCaseTeam = new map<Id, List<CaseTeamMember>>();
        for(CaseTeamMember ctm : lstCaseTeam) {
            List<CaseTeamMember> tempList = new List<CaseTeamMember>();
            if(mapCaseTeam.containsKey(ctm.ParentId)) {
                 tempList= mapCaseTeam.get(ctm.ParentId);
            } 
            tempList.add(ctm);
            mapCaseTeam.put(ctm.ParentId, tempList);
        }


        //Get case team member role Id                        
        List<CaseTeamRole> lstRoles = [SELECT Id, AccessLevel, Name 
                                FROM CaseTeamRole
                                WHERE Name = 'Owner' ];

        //loop cases
        //if premium then check if account owner is case team member and insert
        //if premium then check if prev account is case team member and delete
        //if standard then check if account owner is case team member and delete
        List<CaseTeamMember> insertCTM = new List<CaseTeamMember>();
        List<CaseTeamMember> deleteCTM = new List<CaseTeamMember>();
        List<Case> updateCase = new list<Case>();
        for(Case c : lstCases) {
            if(c.ZVP_Support_Level__c == 'Premium'){ 
                //owner change
                if(c.Account.OwnerId <> c.ZVP_Requestor_User__c) {
                    //update case requestor
                    c.ZVP_Requestor_User__c = c.Account.OwnerId;
                    updateCase.add(c);

                    //add case team member
                    if(!mapCaseTeam.containsKey(c.Id)) {
                        insertCTM.add(new CaseTeamMember(
                            ParentId = c.Id,
                            MemberId = c.Account.OwnerId,
                            TeamRoleId = lstRoles[0].Id
                            ));
                    } else {
                     //loop current team members
                        list<CaseTeamMember> currMembList = mapCaseTeam.get(c.Id);
                        Boolean ownerIsMember = false;
                        Id prevOwnerId = mapAcctIdPrevOwner.get(c.AccountId);
                        for(CaseTeamMember ctm : currMembList) {
                            if(ctm.MemberId == c.Account.OwnerId) {
                                ownerIsMember = true;
                            } 
                            else if(ctm.MemberId == prevOwnerId) {
                                deleteCTM.add(ctm);
                            }
                        }
                        //add new account owner to case team
                        if(ownerIsMember == false) {
                            insertCTM.add(new CaseTeamMember(
                                ParentId = c.Id,
                                MemberId = c.Account.OwnerId,
                                TeamRoleId = lstRoles[0].Id
                            ));
                        }   
                    }
                } else if(!mapCaseTeam.containsKey(c.Id)) {
                    //brand new case where owner is already requestor but not a team member
                    insertCTM.add(new CaseTeamMember(
                        ParentId = c.Id,
                        MemberId = c.Account.OwnerId,
                        TeamRoleId = lstRoles[0].Id
                    ));
                }
                
            } else{
                //standard - delete account owner if team member
                if(mapCaseTeam.containsKey(c.Id)) {
                    //loop current team members
                    list<CaseTeamMember> currMembList = mapCaseTeam.get(c.Id);
                    for(CaseTeamMember ctm : currMembList) {
                        if(ctm.MemberId == c.Account.OwnerId) {
                            deleteCTM.add(ctm);
                        }
                    }
                }
            }
        }

        //update cases
        if(updateCase.size() > 0) {
            update updateCase;
        }

        //insert case team members
        if(insertCTM.size() > 0) {
            insert insertCTM;
        }

        //delete case team members
        if(deleteCTM.size() > 0) {
            delete deleteCTM;
        }


    }
 
    public void finish(Database.BatchableContext BC) {
        if ( current_datetime != null) {
            List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunPremiumCaseSharing'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;
        }
        System.debug('Finished processing');

    }

 //   Database.executeBatch(new bkgjob_PremiumAdCaseSharing('<CaseIds>'), 1);


}