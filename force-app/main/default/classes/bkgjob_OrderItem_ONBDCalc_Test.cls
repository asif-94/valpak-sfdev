@IsTest
private class     bkgjob_OrderItem_ONBDCalc_Test {

    private static Account account;
 
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
      //  CPQ_TestUtils.createZVPVPBillingSchedule(testData.franchiseAccount);
     //   CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        CPQ_TestUtils.createJobsWithNtas(testData.franchiseAccount, 10, date.today(), 200);

        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();

      //  testData.manuallyCreateInvoice();
    }
    @IsTest
    static void testonbd_new() {
		List<Product2> prods = [select id, ZVP_Invoice_Offset_From_Date__c from product2];
            for(product2 p : prods){
                p.ZVP_Invoice_Offset_From_Date__c = 'Mail Date';
            }
        update prods;
        List<OrderItem> ops = [select id, ServiceDate, blng__InvoiceRunProcessingStatus__c,
                                            Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c,
                               				order.ZVP_Contract__r.EndDate
                                    from OrderItem];
        for(OrderItem op : ops){
        	system.debug('OPs:' +  op);
        }
        
      //  list<Account> expectedAccounts = [SELECT Id FROM Account WHERE type = 'Client'];
     //   system.debug('expectedAccounts ' + expectedAccounts.size());
        
        Test.startTest();
        Database.executeBatch(new bkgjob_OrderItem_ONBDCalc(), 200);
        Test.stopTest();

    }
   
}