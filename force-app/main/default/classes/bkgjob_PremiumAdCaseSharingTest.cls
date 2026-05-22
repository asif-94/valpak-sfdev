@isTest
public with sharing class bkgjob_PremiumAdCaseSharingTest {
    @TestSetup
    static void setup() {
        
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();       
        Account act = [select id, ownerid from account where type <> 'Franchise' limit 1];
        
		system.debug('account owner: ' + act.OwnerId);
        Case c = new Case();
            c.ownerid = act.OwnerId;
            c.ZVP_Requestor_User__c = act.OwnerId ;
            c.subject = 'Test Ad Request';
            c.Type = 'Artwork - Ad Request';
            c.AccountId = act.Id;
            c.ZVP_Earliest_Service_Date__c = System.today();
            c.RecordTypeId = Util.getRecordType('ZVP_AD_Request_Record_Type');
            c.ZVP_Support_Level__c = 'Premium';
            c.Status = 'Pending Rep Action';
    
        insert c;
    }


    @IsTest
    public static void testNewCase() {
        Database.executeBatch(new bkgjob_PremiumAdCaseSharing(),1);
    }
    
    @IsTest
    public static void testOwnerUpdate() {
        Test.startTest();
        Database.executeBatch(new bkgjob_PremiumAdCaseSharing(),1);
        Case c = [Select Id, ZVP_Requestor_User__c, ZVP_Support_Level__c from case where subject = 'Test Ad Request' limit 1];
        c.ZVP_Support_Level__c = 'Standard';
        update c;
        
        List<CaseTeamRole> lstRoles = [SELECT Id, AccessLevel, Name 
                                FROM CaseTeamRole
                                WHERE Name = 'Owner' ];
        
        CaseTeamMember ctm = new CaseTeamMember(
                            ParentId = c.Id,
                            MemberId = c.ZVP_Requestor_User__c,
                            TeamRoleId = lstRoles[0].Id
            				);
        insert ctm;
        Database.executeBatch(new bkgjob_PremiumAdCaseSharing(),1);           
        Test.stopTest();
        
    }
    
    @IsTest
    public static void testDiffOwner() {
        //can't add diff user so just clear case requestor
        Test.startTest();
 
        Case c = [Select Id, ZVP_Requestor_User__c, ZVP_Support_Level__c from case where subject = 'Test Ad Request' limit 1];
        c.ZVP_Requestor_User__c = null;
        update c;
        
        Database.executeBatch(new bkgjob_PremiumAdCaseSharing(),1);           
        Test.stopTest();
    }
    
}