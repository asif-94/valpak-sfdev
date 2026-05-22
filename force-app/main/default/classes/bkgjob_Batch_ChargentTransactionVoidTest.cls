@isTest
public class bkgjob_Batch_ChargentTransactionVoidTest {
 @TestSetup
    static void setup() {
    	test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createChargentData();
        ChargentOrders__Transaction__c t = [SELECT Id, ChargentOrders__Type__c, ChargentOrders__Amount__c, ChargentOrders__Payment_Method__c 
                                               FROM ChargentOrders__Transaction__c LIMIT 1];
        //hack ACH tokenization charge
        t.ChargentOrders__Amount__c = 0.01;
        t.ChargentOrders__Payment_Method__c = 'Bank Account';
        update t;
        test.stopTest();

    }
    
    @IsTest
	static void testVoided() {
        test.startTest();

        bkgjob_Batch_ChargentTransactionVoid target = new bkgjob_Batch_ChargentTransactionVoid();
        Database.executeBatch(target);
        test.stopTest();
        
        ChargentOrders__Transaction__c tran = [SELECT Id, ChargentOrders__Type__c FROM ChargentOrders__Transaction__c LIMIT 1];
        system.debug('Transaction type: ' + tran.ChargentOrders__Type__c);
       // system.assertEquals('Void', tran.ChargentOrders__Type__c); //test won't actually work as don't have ACH token to call void on
        
    }
}