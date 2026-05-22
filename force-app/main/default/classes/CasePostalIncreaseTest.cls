@IsTest
public class CasePostalIncreaseTest {
@TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData(); //creates account and userstaff for running user
     /* //hits limits  
       testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;        
        */
        
        Account fran = [SELECT Id, ZVP_Account_Control__c FROM Account WHERE Type = 'Franchise'][0];
		//update regional leader - WIP                      
		Profile p = [SELECT Id FROM Profile WHERE Name='Standard User']; 
        User u = new User(Alias = 'standt12', Email='standarduser@valpak.com.invalid', 
            EmailEncodingKey='UTF-8', LastName='Testing12', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = p.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='standarduser132@testorg.com', IsActive = true);
		insert u;
        fran.ZVP_Regional_Leader__c = u.Id;
        update fran;
        
    }
    
    @isTest
    static void testPostalIncreaseCase() {
        Test.startTest();
		Account client = [SELECT Id, ZVP_Account_Control__c FROM Account WHERE Type = 'Client'][0]; 
        system.debug('account: ' + client.Id);
        //create client agreed case      
        Case c = New Case();
        c.subject = 'Test 1';
        c.description = 'Desc';
        c.Type = 'Postal Increase';
        c.AccountId = client.Id;
     //  c.ZVP_Contract__c = con.Id;
        c.RecordTypeId = Util.getRecordType('ZVP_Franchise_Operations');
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        Insert c;
		
        List<Id> caseList = new List<Id>();
		caseList.add(c.Id);        
		CasePostalIncrease.processPostalIncreaseCase(caseList);
        Test.stopTest();
        
        //check status is pending approval
        list<Case> pendingCases = [SELECT Id FROM Case WHERE Status = 'Pending Approval'];
        system.assertequals(pendingCases.size(), 1);
    }
}