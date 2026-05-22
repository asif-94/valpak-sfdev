/**
 * Created by pmelech on 11/8/2019.
 */
@IsTest
public with sharing class bkgjob_Batch_InvoiceGeneration_Test {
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

        System.debug('testData: ' + JSON.serialize(testData));

        /*
        Account f = TestFactory.CreateFranchiseAccount('9999');
        Account a2 = TestFactory.CreateFranchiseProspectAccount(f,true);
        Contact c2 = TestFactory.CreateContact(a2, false);
        c2.ZVP_Billing_Contact__c = true;
        insert c2;

         */
    }

    @IsTest
    public static void TestInvoiceRunPrint() {
        blng__Invoice__c invoice = [SELECT Id FROM blng__Invoice__c LIMIT 1];
        invoice.ZVP_Mass_Action_Process__c = 'Print';
        update invoice;


        List<ZVP_QO_INTERFACE__c> outqs = [SELECT Id FROM ZVP_QO_INTERFACE__c];
        System.debug('TESTING UNIT TESTS: ' + outqs.size());


        ZVP_QO_INTERFACE__c outQueue = new ZVP_QO_INTERFACE__c( ZVP_Queue_Type__c = 'Invoice' ,
                                                                Status__c = 'NEW',
                                                                ZVP_Action_Type__c = 'Invoice',
                                                                ZVP_Data_Param_1__c = '9999',
                                                                ZVP_Related_Record_Id__c = invoice.id,
                                                                ZVP_Process_Attempts__c = 0);
        insert outQueue;


        test.startTest();

        bkgjob_Batch_InvoiceGeneration target = new bkgjob_Batch_InvoiceGeneration();
        target.ProcessQueueRecords(new List<ZVP_QO_INTERFACE__c>{outQueue});


        ZVP_QO_INTERFACE__c outQueueResult = [  Select Id, Status__c, ZVP_Action_Type__c, ZVP_Data_Param_1__c, ZVP_Related_Record_Id__c
                                                FROM ZVP_QO_INTERFACE__c
                                                LIMIT 1];
        system.debug('Out Queue Results:' + outQueueResult);

        test.stopTest();

    }

    @IsTest
    public static void TestInvoiceRunEmail() {
        
        blng__Invoice__c invoice = [SELECT Id FROM blng__Invoice__c LIMIT 1];
        invoice.ZVP_Mass_Action_Process__c = 'Email';
        update invoice;

        ZVP_QO_INTERFACE__c outQueue = new ZVP_QO_INTERFACE__c( ZVP_Queue_Type__c = 'Invoice' ,
                Status__c = 'NEW',
                ZVP_Action_Type__c = 'Invoice',
                ZVP_Data_Param_1__c = '9999',
                ZVP_Related_Record_Id__c = invoice.id,
                ZVP_Process_Attempts__c = 0);
        insert outQueue;


        test.startTest();

        bkgjob_Batch_InvoiceGeneration target = new bkgjob_Batch_InvoiceGeneration();
        target.ProcessQueueRecords(new List<ZVP_QO_INTERFACE__c>{outQueue});


        ZVP_QO_INTERFACE__c outQueueResult = [  Select Id, Status__c, ZVP_Action_Type__c, ZVP_Data_Param_1__c, ZVP_Related_Record_Id__c
        FROM ZVP_QO_INTERFACE__c
        LIMIT 1];
        system.debug('Out Queue Results:' + outQueueResult);

        test.stopTest();

    }
}