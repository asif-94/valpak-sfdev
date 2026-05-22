/**
 * Created by aturner on 6/10/18.
 */
@IsTest
private class AssetTriggerHandlerTest {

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


    @IsTest
    static void testAddContractIdToAsset() {
        System.debug('testAddContractIdToAsset');

        Test.startTest();
        AssetTriggerHandler ath = new AssetTriggerHandler();
        // All data created and triggers run during @TestSetup
        List<Contract> contracts = [SELECT Id FROM Contract];
        List<Order> orders = [SELECT Id,ZVP_Contract__c FROM Order];

        orders[0].ZVP_Contract__c = contracts[0].Id;
        update orders;


        List<Asset> assets = [SELECT Id, ZVP_Contract__c FROM Asset];
        ath.addContractIdToAsset(assets);
        List<Asset> assetsWithContractIdAdded = [SELECT Id, ZVP_Contract__c FROM Asset WHERE ZVP_Contract__c = null];

        Test.stopTest();

        System.assert(contracts.size() > 0);
        System.assert(assets.size() > 0);
        System.assertEquals(0, assetsWithContractIdAdded.size());

    }

    @IsTest
    static void testRevisedAsset() {
        System.debug('testRevisedAsset');
        // Just running for code coverage - logic is tested specifically for CPQ_NTASelectionHandler elsewhere

        Test.startTest();

        List<Asset> assets = (List<Asset>) CPQ_TestUtils.queryRecordsWithallFields('Asset', '');
        Asset newAsset = assets[0].clone();
        insert newAsset;

        assets[0].SBQQ__RevisedAsset__c = newAsset.Id;
        update assets[0];

        Test.stopTest();

    }
    
    @IsTest
    static void testUpdatedQuoteLine() {
        System.debug('testRevisedAsset');
        // Just running for code coverage

        Test.startTest();

        List<Asset> assets = (List<Asset>) CPQ_TestUtils.queryRecordsWithallFields('Asset', '');
        assets[0].SBQQ__LatestQuoteLine__c = null;
        update assets[0];

        Test.stopTest();

    }    


}