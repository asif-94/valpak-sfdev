/**
 * Created by aturner on 5/17/18.
 */
@IsTest
private class SubscriptionTriggerHandlerTest {

    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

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

    }

    // TODO: removed code from

    @IsTest
    static void updateContractWithLatestEndDate() {

        // test that code ran
        List<SBQQ__Subscription__c> subscriptions = [SELECT Id FROM SBQQ__Subscription__c];
        List<Contract> allContracts = [SELECT Id FROM Contract];
        List<Contract> allContractsWithoutLatestSubEndData = [SELECT Id, ZVP_Latest_Subscription_End_Date__c FROM Contract WHERE ZVP_Latest_Subscription_End_Date__c = null];

        System.assertNotEquals(0, subscriptions.size());
        System.assertNotEquals(0, allContracts.size());
        System.assertEquals(0, allContractsWithoutLatestSubEndData.size());

    }


}