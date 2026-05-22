@isTest
public class AccountingBillingsControllerTest {
	@TestSetup
    static void setup() {
    Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();

        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();
        testData.manuallyCreateInvoice();
        
        blng__Invoice__c inv = [SELECT Id
            ,blng__InvoiceDate__c
            ,blng__InvoiceStatus__c
            ,blng__TotalAmount__c
            ,blng__Account__c
            FROM blng__Invoice__c LIMIT 1][0];
	//	system.debug('set up invoice: ' + inv.blng__TotalAmount__c);        
		inv.blng__InvoiceStatus__c = 'Posted';
        update inv;
    }
    
        @IsTest
    static void test_billings(){
        List<AccountingBillingsController.Billing> invList = new List<AccountingBillingsController.Billing>();
       // Date todayDate = date.today();
       	blng__Invoice__c inv = [SELECT Id, blng__Account__r.ZVP_Franchise__c FROM blng__Invoice__c LIMIT 1][0];
        invList = AccountingBillingsController.getBillings(null, null, inv.blng__Account__r.ZVP_Franchise__c);
        system.assertEquals(1, invList.size());
    }
    
    
}