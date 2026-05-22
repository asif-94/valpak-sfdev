/**
 * Created by akantipu on 3/30/2020.
 */
@IsTest
private class ZVP_dynpro_Distribution_data_Test {

    @TestSetup
    static void setup() {
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        Test.stopTest();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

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
    static void testQuoteDist() {

        SBQQ__Quote__c qt = [Select Id, Name from SBQQ__Quote__c limit 1];
        List<SObject> dist = ZVP_dynpro_Distribution_data.getData( 'SBQQ__Quote__c', qt.id, null, null,'');

    }
    @IsTest
    static void testOrderDist() {

        Order o = [Select Id, Name from Order  limit 1];
        List<SObject> dist = ZVP_dynpro_Distribution_data.getData( 'Order', o.id, null, null,'');

    }

    @IsTest
    static void testContractDist() {

        Contract cont = [Select Id, Name from Contract limit 1];
        List<SObject> dist = ZVP_dynpro_Distribution_data.getData( 'Contract', cont.id, null, null,'');

    }

    @IsTest
    static void testInvDist() {

        blng__Invoice__c inv = [Select Id, Name from blng__Invoice__c limit 1];
        List<SObject> dist = ZVP_dynpro_Distribution_data.getData( 'blng__Invoice__c', inv.id, null, null,'');

    }

    @IsTest
    static void testQInvLineDist() {

        blng__InvoiceLine__c invl = [Select Id, Name from blng__InvoiceLine__c
        where  blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c <> null
        limit 1];
        List<SObject> dist = ZVP_dynpro_Distribution_data.getData( 'blng__InvoiceLine__c', invl.id, null, null,'');

    }
    @IsTest
    static void testAccountDist() {

        SBQQ__Quote__c qt = [Select Id, Name, SBQQ__Account__c from SBQQ__Quote__c limit 1];
        List<SObject> dist = ZVP_dynpro_Distribution_data.getData( 'Account', qt.SBQQ__Account__c, null, null,'');

    }

}