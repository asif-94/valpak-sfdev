@IsTest 
public with sharing class bkgjob_Batch_OPSAmountPaidTest {
    
    @TestSetup
    static void setup() {
        Test.startTest();


        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        Account fran = testData.franchiseAccount;
        fran.ZVP_Billing_Start_Date__c = date.today().addYears(-3);
        update fran;

        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;
        
        testData.manuallyCreateInvoice();

    }


    @IsTest
    static void test_newInvLines() {
        Test.startTest();

        //post invoice. Can't do in setup as too fast
        blng__Invoice__c inv = [
            SELECT Id, blng__Balance__c,blng__InvoiceStatus__c, blng__ARStatus__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
  
        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;

        //create OPS
        Contract con = [SELECT Id, EndDate, SBQQ__Quote__c, Status, ZVP_Rerun_OrdProdSummary__c, AccountId, Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c, SBQQ__Quote__r.SBQQ__RegularAmount__c 
                        FROM Contract LIMIT 1];
        bkgjob_OrderProduct_Summary ops = new bkgjob_OrderProduct_Summary(con.Id);
        Database.executeBatch(ops);

        //call amount job
        bkgjob_Batch_OPSAmountPaid target = new bkgjob_Batch_OPSAmountPaid();
        Database.executeBatch(target);
        Test.stopTest();
    }
}