@isTest
public class bkgjob_Batch_PaymentConsentTest {

	// Create test payment consent to be updated by the batch job.
    @TestSetup
    static void setup() {
		CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
		testData.createChargentData();
        
		//account control
		Account a = testData.account;
              
        //chargent order
        ChargentOrders__ChargentOrder__c co = testData.chargentOrder;
        
        //create payment consent
		ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        //pc.ZVP_Account__c = a.Id;
        pc.ZVP_Consent_Status__c = 'Active';
        pc.ZVP_Effective_End_Date__c = date.newInstance(1950, 7, 24);
        insert pc;
    }
    
    @IsTest
	static void testExpired() {
		Test.startTest();
            bkgjob_Batch_PaymentConsent c = new bkgjob_Batch_PaymentConsent();
            Database.executeBatch(c);
		Test.stopTest();

	// Verify consent updated
	ZVP_Payment_Consent__c[] pcUpdatedList = [SELECT Id,Name,ZVP_Consent_Status__c  FROM ZVP_Payment_Consent__c];
	System.assertEquals(pcUpdatedList[0].ZVP_Consent_Status__c, 'Completed');
	}
}