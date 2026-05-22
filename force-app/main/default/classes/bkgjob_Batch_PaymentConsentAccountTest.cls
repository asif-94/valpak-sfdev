@isTest
public class bkgjob_Batch_PaymentConsentAccountTest {
@TestSetup
    static void setup() {
    	test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createChargentData();
                     
        //chargent orders - will need to add nickname and token
        ChargentOrders__ChargentOrder__c co = testData.chargentOrder;
		co.ZVP_Payment_Method_Nickname__c = 'Unlimited Black';
        co.ChargentOrders__Tokenization__c = 'zzzzzzz';
        co.ZVP_Active_Payment_Method__c = TRUE;
        co.ChargentOrders__Billing_Address__c = '123 Sesame';
        co.ChargentOrders__Billing_City__c = 'Largo'; 
        co.ChargentOrders__Billing_State__c = 'FL';
        co.ChargentOrders__Billing_Zip_Postal__c = '33773';  
        update co;
        
        ChargentOrders__Payment_Request__c pr = [SELECT Id, ZVP_req__c FROM ChargentOrders__Payment_Request__c LIMIT 1];
        
        ZVP_Payment_Consent__c paycon = new ZVP_Payment_Consent__c();
        paycon.ZVP_Original_Chargent_Order_Id__c = co.Id;
        paycon.ZVP_Payment_Request__c = pr.Id;
        insert paycon;
    }
    
    @IsTest
	static void testAccountUpdated() {
        test.startTest();

        bkgjob_Batch_PaymentConsentAccount target = new bkgjob_Batch_PaymentConsentAccount();
        Database.executeBatch(target);
        test.stopTest();
        
        ZVP_Payment_Consent__c pc = [select id, ZVP_Account__c, ZVP_Chargent_Order__r.ChargentOrders__Account__c from ZVP_Payment_Consent__c LIMIT 1];
        system.assertEquals(pc.ZVP_Account__c, pc.ZVP_Chargent_Order__r.ChargentOrders__Account__c);
        
    }
}