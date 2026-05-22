@isTest
public class bkgjob_Batch_ChargentRecurringPrepTest {

	// Create test chargent orders to be updated by the batch job.
    @TestSetup
    static void setup() {
		CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
		testData.createChargentData();
        
		//account control
		ZVP_Account_Control__c ac = testData.accountControl;
        ac.ZVP_Recurring_Verification_Required__c = TRUE;
        update ac;
              
        //chargent order
        ChargentOrders__ChargentOrder__c co = testData.chargentOrder;
        co.ZVP_Payment_Collection_Type__c = 'Recurring Fixed Amount';
        co.ChargentOrders__Manual_Charge__c = TRUE;
		co.ChargentOrders__Payment_Status__c = 'Recurring';
        co.ChargentOrders__Payment_Start_Date__c = Date.today();
        co.ChargentOrders__Payment_End_Date__c = Date.today();
        co.ChargentOrders__Payment_Frequency__c = 'Once';
        co.ChargentOrders__Payment_Stop__c = 'Date';
        co.ChargentOrders__Next_Transaction_Date__c = Date.today();
        co.ZVP_Recurring_Verified__c = FALSE;
        update co;
    }
    
    @IsTest
	static void testNotVerified() {
		Test.startTest();
            bkgjob_Batch_ChargentRecurringPrep c = new bkgjob_Batch_ChargentRecurringPrep();
            Database.executeBatch(c);
		Test.stopTest();

	// Verify accounts updated
	ChargentOrders__ChargentOrder__c[] coUpdatedList = [SELECT Id,Name,ChargentOrders__Payment_Status__c  FROM ChargentOrders__ChargentOrder__c];
	System.assertEquals(coUpdatedList[0].ChargentOrders__Payment_Status__c, 'Stopped');
	}
}