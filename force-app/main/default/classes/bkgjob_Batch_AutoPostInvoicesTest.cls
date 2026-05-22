@isTest
public class bkgjob_Batch_AutoPostInvoicesTest {

    @TestSetup
    static void setup() {
    	test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.SetBillToContact();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();

        testData.manuallyCreateInvoice();
        
        blng__Invoice__c inv = [SELECT Id, blng__InvoiceStatus__c FROM blng__Invoice__c LIMIT 1];

    }
    
    @IsTest
	static void testStatusUpdated() {
        test.startTest();
        bkgjob_Batch_AutoPostInvoices target = new bkgjob_Batch_AutoPostInvoices();
        Database.executeBatch(target);
        test.stopTest();
        
        blng__Invoice__c inv = [SELECT Id, blng__InvoiceStatus__c FROM blng__Invoice__c LIMIT 1];
        system.assertEquals('Posted', inv.blng__InvoiceStatus__c);
        
    }
    
}