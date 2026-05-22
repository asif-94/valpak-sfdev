@isTest
public class bkgjob_Batch_ConsentCleanupTest {
	@TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
		testData.createChargentData();
        
		//account control
		Account a = testData.account;
              
        //chargent order
        ChargentOrders__ChargentOrder__c co = testData.chargentOrder;
        
        //create payment request
        ChargentOrders__Payment_Request__c pr = testData.chargentPaymentRequest;
        
        //create payment consents
		ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Payment_Request__c = pr.Id;
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        //pc.ZVP_Account__c = a.Id;
        pc.ZVP_Consent_Status__c = 'Active';
        pc.ZVP_Effective_End_Date__c = date.newInstance(1950, 7, 24);
        insert pc;
        
        ZVP_Payment_Consent__c pc2 = new ZVP_Payment_Consent__c();
        pc2.ZVP_Payment_Request__c = pr.Id;
        pc2.ZVP_Chargent_Order__c = co.Id;
        pc2.ZVP_Original_Chargent_Order_Id__c = co.Id;
        //pc2.ZVP_Account__c = a.Id;
        pc2.ZVP_Consent_Status__c = 'Active';
        pc2.ZVP_Effective_End_Date__c = date.newInstance(1950, 7, 24);
        insert pc2;
        
        //create file for second consent
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Penguins',
            PathOnClient = 'Penguins.jpg',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true
        );
        insert contentVersion;    
        List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument];
        
        //create ContentDocumentLink record 
        ContentDocumentLink cdl = New ContentDocumentLink();
        cdl.LinkedEntityId = pc2.id;
        cdl.ContentDocumentId = documents[0].Id;
        cdl.shareType = 'V';
        insert cdl;
        
        //create vp background job
        ZVP_Background_Job__c vpbj = new ZVP_Background_Job__c();
        vpbj.ZVP_Apex_Class_Name__c = 'bkgjob_Batch_ConsentCleanup';
        insert vpbj;
    }
    
    @IsTest
    static void testDupeDeleted() {
        
        Id prId = [SELECT Id FROM ChargentOrders__Payment_Request__c LIMIT 1][0].Id;
        //system.debug('EMB prId: ' + prId);
        
        Test.startTest();
            bkgjob_Batch_ConsentCleanup c = new bkgjob_Batch_ConsentCleanup();
            Database.executeBatch(c);
		Test.stopTest();
        
        list<ZVP_Payment_Consent__c> consList = [SELECT Id FROM ZVP_Payment_Consent__c WHERE ZVP_Payment_Request__c =: prId ];
        system.assertEquals(1, consList.size());
    }
    
}