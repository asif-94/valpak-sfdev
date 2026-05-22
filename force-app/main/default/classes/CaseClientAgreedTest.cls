@IsTest
public class CaseClientAgreedTest {
	
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData(); //creates account and userstaff for running user
        testData.createQuoteData();
        Account fran = [SELECT Id, ZVP_Regional_Sales_Associate__c FROM Account WHERE Type = 'Franchise'][0];
        //create RSA
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User']; 
        User u = new User(Alias = 'standt12', Email='standarduser@valpak.com.invalid', 
            EmailEncodingKey='UTF-8', LastName='Testing12', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='standarduser132@testorg.com', IsActive = true);
		insert u;
        
        fran.ZVP_Regional_Sales_Associate__c = u.id;
        update fran;
                      

    }
    
    @isTest
    static void testClientAgreedCase() {
        Test.startTest();
        //get quote
        SBQQ__Quote__c q = [SELECT ID, SBQQ__Account__c FROM SBQQ__Quote__c LIMIT 1][0];
        
        //create client agreed case      
        Case c = New Case();
        c.subject = 'Test 1';
        c.description = 'Desc';
        c.Type = 'Client Agreed';
        c.ZVP_Quote__c = q.Id;
        c.RecordTypeId = Util.getRecordType('ZVP_Franchise_Operations');
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        Insert c;
		
        List<Id> caseList = new List<Id>();
		caseList.add(c.Id);        
		CaseClientAgreed.processClientAgreedCase(caseList);
        Test.stopTest();
        
        //check status is pending approval
        list<Case> pendingCases = [SELECT Id FROM Case wHERE Status = 'Pending Approval'];
        system.assertequals(pendingCases.size(), 1);
    }
}