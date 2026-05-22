@isTest
public class bkgjob_Batch_InvoiceSnapshotTest {

    @TestSetup
    static void setup() {
        //create invoice snapshot
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        Account a = testData.account;
        
        User u = [SELECT Id FROM User WHERE Name = 'SFINT'];
        
        ZVP_Invoice_Snapshot__c invSn = new ZVP_Invoice_Snapshot__c();
        invSn.ZVP_Account__c = a.Id;
        invSn.OwnerId = u.Id;
        
        insert invSn;
    }
    
    @IsTest
	static void testOwnerUpdated() {
    	Test.startTest();
            bkgjob_Batch_InvoiceSnapshot c = new bkgjob_Batch_InvoiceSnapshot();
            Database.executeBatch(c);
		Test.stopTest();
        
        //assert
        ZVP_Invoice_Snapshot__c[] invUpdatedList = [SELECT Id, OwnerId, ZVP_Needs_Owner_Update__c  FROM ZVP_Invoice_Snapshot__c];
		System.assertEquals(invUpdatedList[0].ZVP_Needs_Owner_Update__c, FALSE);
    }

}