@isTest
public class bkgjob_Batch_ChargentRecurringPostTest {

	// Create test chargent orders to be updated by the batch job.
    @TestSetup
    static void setup() {
		CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
		testData.createChargentData();
        
        //make transaction be recurring so picked up by roll up
        ChargentOrders__Transaction__c ct = testData.chargentTransaction;
        ct.ChargentOrders__Recurring__c = TRUE;
        ct.ChargentOrders__Gateway_Date__c = datetime.newInstance(2030,10,1); //just needs to be greater than today
        update ct;
            
        //chargent order
        ChargentOrders__ChargentOrder__c co = testData.chargentOrder;
		co.ChargentOrders__Payment_Status__c = 'Recurring';
        co.ChargentOrders__Payment_Start_Date__c = Date.today();
        co.ChargentOrders__Payment_End_Date__c = Date.today();
        co.ChargentOrders__Payment_Frequency__c = 'Monthly';
        co.ChargentOrders__Payment_Stop__c = 'Date';
        co.ZVP_Recurring_Verified__c = TRUE;
        update co;
    }
    
    @IsTest
	static void testNotVerified() {
		Test.startTest();
            bkgjob_Batch_ChargentRecurringPost c = new bkgjob_Batch_ChargentRecurringPost();
            Database.executeBatch(c);
		Test.stopTest();

	// Verify chargent orders updated
	ChargentOrders__ChargentOrder__c[] coUpdatedList = [SELECT Id,Name,ZVP_Recurring_Verified__c  FROM ChargentOrders__ChargentOrder__c];
	System.assertEquals(FALSE, coUpdatedList[0].ZVP_Recurring_Verified__c);
	}
}