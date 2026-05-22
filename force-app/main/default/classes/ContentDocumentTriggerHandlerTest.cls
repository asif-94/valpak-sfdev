@IsTest
public class ContentDocumentTriggerHandlerTest {
	@TestSetup
    static void setup() {
        //create ops case   
       // CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData(); //creates account and userstaff for running user
       // testData.createQuoteData();
        ValpakClippTestCodeCoverageTest.createFranchiseandProspect('9999');
        Account pros = [Select Id, Name from Account where type = 'Prospect' limit 1];
        SBQQ__Quote__c q1 = new SBQQ__Quote__c();
        q1.SBQQ__Account__c = pros.Id;
        q1.SBQQ__Opportunity2__c = null;
        q1.SBQQ__SubscriptionTerm__c = 12;
        q1.SBQQ__StartDate__c = Date.today();
        q1.SBQQ__Primary__c = true;
        insert q1;

       // SBQQ__Quote__c q = [SELECT ID, SBQQ__Account__c FROM SBQQ__Quote__c LIMIT 1][0];
        
        Case c2 = New Case();
        c2.subject = 'Test 2';
        c2.description = 'Desc';
        c2.Type = 'Reports';
        c2.ZVP_Quote__c = q1.Id;
        c2.RecordTypeId = Util.getRecordType('ZVP_Franchise_Operations');
        c2.ZVP_Requestor_User__c = UserInfo.getUserId();
        Insert c2;
    
    }
    
    @IsTest
    static void deleteFileFromCase() {
      //add file
      	Test.startTest();
        Case c = [Select Id, CaseNumber, ZVP_File_Count__c from Case WHERE subject = 'Test 2' limit 1];
        c.Status = 'Working';
        update c;

        ContentVersion contentVersion = new ContentVersion(
                Title = 'TestFile1',
                PathOnClient = 'TestFile1.jpg',
                VersionData = Blob.valueOf('Test Content'),
                IsMajorVersion = true
        );
        insert contentVersion;
        List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument Limit 1];

		//create ContentDocumentLink  record
        ContentDocumentLink cdl = New ContentDocumentLink();
        cdl.LinkedEntityId = c.id;
        cdl.ContentDocumentId = documents[0].Id;
        //cdl.shareType = 'V';
        insert cdl;

        Test.stopTest();
                  
      	//check count is 1
      	c = [Select Id, CaseNumber, ZVP_File_Count__c from Case WHERE subject = 'Test 2' limit 1];
    	system.assertEquals(c.ZVP_File_Count__c, 1);
    
    	//delete file
    	delete documents;
    
    	//check count is 0
        c = [Select Id, CaseNumber, ZVP_File_Count__c from Case WHERE subject = 'Test 2' limit 1];
    	system.assertEquals(c.ZVP_File_Count__c, 0);
        
    }
}