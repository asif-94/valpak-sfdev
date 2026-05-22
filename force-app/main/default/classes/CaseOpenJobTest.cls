@IsTest
public with sharing class CaseOpenJobTest {
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData(); //creates account

        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User']; 
        User u = new User(Alias = 'standt12', Email='standarduser@valpak.com.invalid', 
            EmailEncodingKey='UTF-8', LastName='Testing12', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='standarduser132@testorg.com', IsActive = true);
		insert u;

        account fran = testData.franchiseAccount;
        fran.ZVP_Regional_Leader__c = u.Id;
        update fran;
    }

    @isTest
    static void testOpenJobCase() {

        Account a = [select id from account where type <> 'franchise'];

        //create open job case      
        Case c = New Case();
        c.subject = 'Test 1';
        c.description = 'Desc';
        c.Type = 'Open Job';
        c.AccountId = a.Id;
        c.RecordTypeId = Util.getRecordType('ZVP_Franchise_Operations');
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        Insert c;

        List<Id> caseList = new List<Id>();
        caseList.add(c.Id);        
        CaseOpenJob.processOpenJobCase(caseList);

        //check status is pending approval
        list<Case> pendingCases = [SELECT Id FROM Case wHERE Status = 'Pending Approval'];
        system.assertequals(pendingCases.size(), 1);

    }
}