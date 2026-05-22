/**
 * Created by akantipu on 8/5/2020.
 */
@IsTest
private class ContentDocumentLinkTriggerHandlerTest {
@TestSetup
static void setup() {
        System.debug('setup');
        Test.startTest();

        //create AD request case
       // Account f = TestFactory.CreateFranchiseAccount('9000');
       // Account pros = TestFactory.CreateFranchiseProspectAccount(f,true);
       

        //create client agreed case   
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData(); //creates account and userstaff for running user
        testData.createQuoteData();
       
        Account pros = [select id , Name from Account where type = 'Client' Limit 1];
         Case c = New Case();
        c.Status = 'Open';
        c.subject = 'Test 1';
        c.description = 'Desc';
        c.ZVP_Material_Codes__c = 'CP44';
        c.AccountId = pros.Id;
        c.RecordTypeId = Util.getRecordType('ZVP_AD_Request_Record_Type');
        Insert c;

                
        Test.stopTest();
    }

    @IsTest
    static void addFiletoAdCase() {

        Test.startTest();
        Case c = [Select Id, CaseNumber, Description, ZVP_Details__c from Case WHERE subject = 'Test 1' limit 1];
        c.description = 'Test Desc 1';
        c.ZVP_Details__c = 'Test Details';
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
        delete cdl;             // Delete also so Cover Delete Code
        Test.stopTest();
    }
    
    @IsTest
    static void addFiletoClientAgreedCase() {

        Test.startTest();
        SBQQ__Quote__c q = [SELECT ID, SBQQ__Account__c FROM SBQQ__Quote__c LIMIT 1][0];
        
        Case c2 = New Case();
        c2.subject = 'Test 2';
        c2.description = 'Desc';
        c2.Type = 'Client Agreed';
        c2.ZVP_Quote__c = q.Id;
        c2.RecordTypeId = Util.getRecordType('ZVP_Franchise_Operations');
        c2.ZVP_Requestor_User__c = UserInfo.getUserId();
        Insert c2;
        
        Case c = [Select Id, CaseNumber, Description, ZVP_Details__c from Case WHERE subject = 'Test 2' limit 1];
        c.description = 'Test Desc 2';
        c.ZVP_Details__c = 'Test Details';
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
    }
    
    }