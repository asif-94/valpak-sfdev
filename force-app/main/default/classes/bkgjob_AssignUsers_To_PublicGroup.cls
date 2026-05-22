public without sharing class bkgjob_AssignUsers_To_PublicGroup implements Database.batchable<SObject> {

    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public String query  ;
    public String bkgKey = 'RunAssignUsers_To_PublicGroup';

    public bkgjob_AssignUsers_To_PublicGroup() {
        current_datetime = datetime.now(); // Keep Cuurent Time

        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
        where Background_Job_Key__c  = :bkgKey];
            if ( bkgjobs.size() > 0) {
        last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        }
        Query = 'select Id, Name, ZVP_Active__c, ZVP_User__r.IsActive , ZVP_User__c, ' + 
            ' ZVP_Account__r.AccountNumber , LastModifiedDate, ZVP_Account__r.ZVP_Franchise_Status__c ' + 
            ' from ZVP_UserStaff__c where ZVP_User__c <> null  ' +
            ' and LastModifiedDate >= :last_success_Datetime';

    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<ZVP_UserStaff__c> lstustf) {
        List<GroupMember> grpMembers = new List<GroupMember>();
        List<GroupMember> grpMemdel = new List<GroupMember>();
        for (ZVP_UserStaff__c us: lstustf ){

            string grpName = us.ZVP_Account__r.AccountNumber + '-Programmatic Share';
            Id gId = [select id , Name , type from Group 
                    where type = 'Regular' 
                    and Name =:grpName Limit 1]?.Id;
            if ( gId == null ) continue;
            Id OwnedMktGrpId = [ select id , Name , type from Group 
                        where type = 'Regular' 
                        and Name = 'Owned Market User Group' Limit 1]?.Id;

            if ( us.ZVP_Active__c && us.ZVP_User__r.IsActive){ // UserStf & User Active
                GroupMember gm = new GroupMember();
                gm.UserOrGroupId = us.ZVP_User__c;
                gm.GroupId = gId;
                grpMembers.add(gm);
            }
            else {
            
                Id userId = us.ZVP_User__c;
                for (GroupMember gm2: [select Id from GroupMember where GroupId = :gId
                                            and UserOrGroupId = :userId ] ){
                    grpMemdel.add(gm2);   
                    }
            }
            if ( us.ZVP_Active__c && us.ZVP_Account__r.ZVP_Franchise_Status__c == 'Owned & Operated' ){  
                GroupMember gm2 = new GroupMember();
                gm2.UserOrGroupId = us.ZVP_User__c;
                gm2.GroupId = OwnedMktGrpId;
                grpMembers.add(gm2);
            }
            else {
                Id userId = us.ZVP_User__c;
                for (GroupMember gm2: [select Id from GroupMember where GroupId = :OwnedMktGrpId
                                            and UserOrGroupId = :userId ] ){
                    grpMemdel.add(gm2);   
                    }
            }
        }   // for all UStf
        if ( grpMembers.size() > 0)
            upsert grpMembers;
        if ( grpMemdel.size() > 0)
            delete grpMemdel;
    }


    public void finish(Database.BatchableContext BC) {
         // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
        if ( current_datetime <> null){ 
        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = :bkgKey];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;
        }
        System.debug('Finished processing');
      
    }

}