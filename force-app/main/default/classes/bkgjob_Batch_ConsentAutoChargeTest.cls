@isTest
public class bkgjob_Batch_ConsentAutoChargeTest {
 @TestSetup
    static void setup() {
    	test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createChargentData();
        ChargentOrders__ChargentOrder__c co = testData.chargentOrder;
        co.ChargentOrders__Charge_Amount__c = 10.00;
        update co;

        Account acct = testData.account;
        ChargentOrders__Payment_Request__c pr = testData.chargentPaymentRequest;
        //create consent with status auto charge
        ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        pc.ZVP_One_Time_Charge_Amount__c = 10.00;
        pc.ZVP_Account__c = acct.Id;
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Payment_Request__c = pr.Id;
        pc.ZVP_Consent_Status__c = 'Auto Charge Pending';

        insert pc;
        test.stopTest();

    }
    
    @IsTest
	static void testAutoCharge() {
        test.startTest();

        bkgjob_Batch_ConsentAutoCharge target = new bkgjob_Batch_ConsentAutoCharge();
        Database.executeBatch(target);
        test.stopTest();
        
        ChargentOrders__Transaction__c tran = [SELECT Id, ChargentOrders__Type__c FROM ChargentOrders__Transaction__c LIMIT 1];
        system.debug('Transaction id: ' + tran.Id);

    }
}