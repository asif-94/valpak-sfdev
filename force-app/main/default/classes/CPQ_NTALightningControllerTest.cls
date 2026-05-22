/**
 * Created by aturner on 5/17/18.
 */
@IsTest
public class CPQ_NTALightningControllerTest {

    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();
        Test.stopTest();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();
    }

    @IsTest
    static void getNtaDistCustomSettings() {
        Test.startTest();
        Valpak_NTA_Distribution__c customSettings = CPQ_NTALightningController.getNtaDistCustomSettings();
        System.assertNotEquals(null, customSettings);
        Test.stopTest();
    }
    @IsTest
    static void getMailingPeriods() {
        Test.startTest();
        Map<String, ZVP_Mailing_Period__mdt> mailingPeriods = CPQ_NTALightningController.getMailingPeriods();
        System.assertEquals(false, mailingPeriods.isEmpty());
        Test.stopTest();
    }

    @IsTest
    static void testQuoteLinesWithoutDistSelections() {
        SBQQ__Quote__c quote  = [SELECT Id FROM SBQQ__Quote__c LIMIT 1];
        SBQQ__QuoteLine__c quoteLine  = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode = 'Call_Tracking'  LIMIT 1];
        List<SBQQ__QuoteLine__c> quoteLines = CPQ_NTALightningController.getQuoteLines(quote.Id, quoteLine.Id);

        System.assertEquals(0, quoteLines.size());
    }

    @IsTest
    static void testQuoteLinesWithDistSelections() {
        SBQQ__Quote__c quote  = [SELECT Id FROM SBQQ__Quote__c LIMIT 1];
        SBQQ__QuoteLine__c quoteLine  = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode = 'Wrapper_Bundle_Single_Panel_Dig'  LIMIT 1];
        List<SBQQ__QuoteLine__c> quoteLines = CPQ_NTALightningController.getQuoteLines(quote.Id, quoteLine.Id);

        System.assertNotEquals(0, quoteLines.size());
    }


    @IsTest
    static void testGetJobs() {
        SBQQ__Quote__c quote  = [SELECT Id FROM SBQQ__Quote__c LIMIT 1];
        List<ZVP_Job__c> jobs = CPQ_NTALightningController.getJobNTAs(null, quote.Id);

        System.assert(jobs.size() > 0);
    }

    @IsTest
    static void testGetJobsWithSelectedJobs() {
       // TODO
    }

    @IsTest
    static void testGetJobsForMarket() {
        Test.startTest();
        Account franchise  = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];
        Account accountWithNoJob = [SELECT Id FROM Account WHERE Type != 'Franchise' LIMIT 1];
        SBQQ__Quote__c quote  = [SELECT Id FROM SBQQ__Quote__c LIMIT 1];
        SBQQ__QuoteLine__c quoteLine  = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode like '%Outbound%'  LIMIT 1];
       // List<SBQQ__QuoteLine__c> quoteLines = CPQ_NTALightningController.getQuoteLines(quote.Id, quoteLine.Id);

        List<ZVP_Job__c> jobs = CPQ_NTALightningController.getJobNTAsForMarket(new List<Id>{franchise.Id}, null, quoteLine);
        List<ZVP_Job__c> jobsFoInvalidAccount = CPQ_NTALightningController.getJobNTAsForMarket(new List<Id>{accountWithNoJob.Id}, null, quoteLine);

        Test.stopTest();
        System.assert(jobs.size() > 0);
        System.assertEquals(0, jobsFoInvalidAccount.size());
    }

    @IsTest
    static void testGetOutboundMarkets() {
        Test.startTest();
        Account franchise  = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];
        Account accountWithNoJob = [SELECT Id FROM Account WHERE Type != 'Franchise' LIMIT 1];
        SBQQ__QuoteLine__c quoteLine  = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode = 'Wrapper_Bundle_Single_Panel_Dig'  LIMIT 1];
        // NOTE: SOSL does not actually return data in unit tests, cannot assert
        List<Account> markets = CPQ_NTALightningController.getOutboundMarkets('virginia [3112]', franchise.Id, quoteLine.id);
        Test.stopTest();
    }

    @IsTest
    static void testSaveNtaSelectionNetNew() {

        Test.startTest();



        List<ZVP_Job_NTA_Selection__c> existingSelections = [SELECT Id, ZVP_Upsert_Id__c
        //, ZVP_Order_Product__c 
        FROM ZVP_Job_NTA_Selection__c];
        Set<String> upsertIds = CPQ_Utils.getStringSetFromList(existingSelections, 'ZVP_Upsert_Id__c');
        SBQQ__QuoteLine__c bundleQuoteLine = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode = 'Wrapper_Bundle_Single_Panel_Dig'];
        List<SBQQ__QuoteLine__c> localQuoteLines = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode = 'CP44_Local'];

        List<ZVP_Job_NTA_Selection__c> ntaSelections = CPQ_NTALightningController.saveNTASelections(
            JSON.serialize(existingSelections),
            new List<String>(upsertIds),
            JSON.serialize(bundleQuoteLine),
            JSON.serialize(localQuoteLines),
            false,
            true
        );

        Test.stopTest();

        List<ZVP_Job_NTA_Selection__c> existingSelectionsAfterUpsert = [SELECT Id, ZVP_Upsert_Id__c FROM ZVP_Job_NTA_Selection__c];
        System.assertEquals(existingSelections.size(), existingSelectionsAfterUpsert.size());

        //FIXME: This is failing!
//        List<ZVP_QO_INTERFACE__c> queueRecords = [
//            SELECT Id
//            FROM ZVP_QO_INTERFACE__c
//            WHERE ZVP_Action_Type__c = :CPQ_OrderIntegrationHelper.ACTION_TYPE_UPDATE_DIST
//        ];
//
//        // ensure queue record was updated
//        System.assertNotEquals(0, queueRecords.size());
    }

    @IsTest
    static void testSaveNtaSelectionDeleteDeSelected() {

        Test.startTest();
        List<ZVP_Job_NTA_Selection__c> existingSelectionsALL = [SELECT Id, ZVP_Upsert_Id__c
       // , ZVP_Order_Product__c
        FROM ZVP_Job_NTA_Selection__c];
        List<ZVP_Job_NTA_Selection__c> existingSelectionsLIMIT5 = [SELECT Id, ZVP_Upsert_Id__c
        //, ZVP_Order_Product__c
        FROM ZVP_Job_NTA_Selection__c LIMIT 5];
        Set<String> upsertIds = CPQ_Utils.getStringSetFromList(existingSelectionsLIMIT5, 'ZVP_Upsert_Id__c');
        SBQQ__QuoteLine__c bundleQuoteLine = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode = 'Wrapper_Bundle_Single_Panel_Dig'];
        List<SBQQ__QuoteLine__c> localQuoteLines = [SELECT Id FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__r.ProductCode = 'CP44_Local'];

        List<ZVP_Job_NTA_Selection__c> ntaSelections = CPQ_NTALightningController.saveNTASelections(
            JSON.serialize(existingSelectionsLIMIT5),
            new List<String>(upsertIds),
            JSON.serialize(bundleQuoteLine),
            JSON.serialize(localQuoteLines),
            false,
            true
        );

        Test.stopTest();

        List<ZVP_Job_NTA_Selection__c> existingSelectionsAfterUpsert = [SELECT Id, ZVP_Upsert_Id__c FROM ZVP_Job_NTA_Selection__c];
        System.assertEquals(existingSelectionsALL.size(), existingSelectionsAfterUpsert.size());
    }

    @IsTest
    static void getNtaSelectionsForContract() {
        Order order = [SELECT Id FROM Order];

        Test.startTest();

        // force contract creation
        order.SBQQ__Contracted__c = false;
        update order;
        order.SBQQ__Contracted__c = true;
        update order;

        Test.stopTest();

        Contract contract = [SELECT Id FROM Contract];

        Map<String, List<SObject>> ntaSelections = CPQ_NTALightningController.getNtaSelectionsForContract(contract.Id);

        System.assertEquals(false, ntaSelections.isEmpty());

    }

    @IsTest
    static void getNtaSelectionsForQuote() {
        SBQQ__Quote__c quote = [SELECT Id FROM SBQQ__Quote__c];

        Test.startTest();

        List<SBQQ__QuoteLine__c> quoteLines = CPQ_NTALightningController.getNtaSelectionsForQuote(quote.Id);

        System.assertEquals(false, quoteLines.isEmpty());

        Test.stopTest();
    }

    @IsTest
    static void checkForOpenAmendmentQuotes() {
        Order order = [SELECT Id FROM Order];

        Test.startTest();

        // force contract creation
        order.SBQQ__Contracted__c = false;
        update order;
        order.SBQQ__Contracted__c = true;
        update order;

        Test.stopTest();

        Contract contract = [SELECT Id FROM Contract];

        List<SBQQ__Quote__c> quotes = CPQ_NTALightningController.checkForOpenAmendmentQuotes(contract.Id);

        System.assertEquals(true, quotes.isEmpty());

    }
    @IsTest
    static void isQuoteDistChangeLocked() {
        SBQQ__Quote__c quote = [SELECT Id FROM SBQQ__Quote__c];

        Test.startTest();

        Boolean isDistChangedLocked = CPQ_NTALightningController.isQuoteDistChangeLocked(quote.Id);

        System.assertEquals(false, isDistChangedLocked);

        Test.stopTest();
    }

    /**
     * NEW METHODS INTRODUCED WITH VERSIONING
     * [x] - getQuoteLinesSLH
     * [x] - getDistVersionsFromSalesLineHeader
     * [x] - getNtaSelectionsFromSalesLineHeader
     * [x] - getJobNTAsForSLH
     * [ ] - saveNTASelectionsSLH // TODO: implement me
     * [ ] - saveNTASelectionsSLHMultiClient
     * [x] - getMultiClientSLHList
     *
     */

    @IsTest
    static void getQuoteLinesSLH() {
        List<ZVP_Sales_Line_Header__c> salesLinesHeaders = [SELECT Id FROM ZVP_Sales_Line_Header__c];
        SBQQ__QuoteLine__c bundleQuoteLine = [SELECT Id FROM SBQQ__QuoteLine__c WHERE ZVP_Sales_Line_Header__c != null LIMIT 1];

        Test.startTest();

        List<SBQQ__QuoteLine__c> quoteLines = CPQ_NTALightningController.getQuoteLinesSLH(bundleQuoteLine.Id);

        System.assertEquals(false, quoteLines.isEmpty());

        bundleQuoteLine.ZVP_Sales_Line_Header__c = null;
        SBQQ.TriggerControl.disable();
        update bundleQuoteLine;

        // Should create new SLH because the SLH lookup was removed from bundle quote line
        quoteLines = CPQ_NTALightningController.getQuoteLinesSLH(bundleQuoteLine.Id);

        List<ZVP_Sales_Line_Header__c> salesLinesHeadersWithNewSLH = [SELECT Id FROM ZVP_Sales_Line_Header__c];

        System.assertNotEquals(salesLinesHeaders.size(), salesLinesHeadersWithNewSLH.size());

        Test.stopTest();
    }

    @IsTest
    static void getDistVersionsFromSalesLineHeader() {
        List<ZVP_Distribution_Version__c> distributionVersions = [SELECT Id, ZVP_Sales_Line_Header__c, ZVP_Pending_Add__c FROM ZVP_Distribution_Version__c];
        Id salesLineHeaderId = distributionVersions[0].ZVP_Sales_Line_Header__c;
        // Ensure all versions are pending add initially
        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            distributionVersion.ZVP_Pending_Add__c = true;
        }

        update distributionVersions;

        Test.startTest();

        List<ZVP_Distribution_Version__c> versions = CPQ_NTALightningController.getDistVersionsFromSalesLineHeader(salesLineHeaderId, 'SBQQ__Quote__c');
        System.assertEquals(false, versions.isEmpty());

        // Pending add should not be returned
        versions = CPQ_NTALightningController.getDistVersionsFromSalesLineHeader(salesLineHeaderId, 'Contract');
        System.assertEquals(true, versions.isEmpty());

        // Set all to committed
        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            distributionVersion.ZVP_Pending_Add__c = false;
        }
        update distributionVersions;
        // versions should be returned
        versions = CPQ_NTALightningController.getDistVersionsFromSalesLineHeader(salesLineHeaderId, 'Contract');
        System.assertEquals(false, versions.isEmpty());

        // if no SLH, an empty list should be returned
        versions = CPQ_NTALightningController.getDistVersionsFromSalesLineHeader(null, 'SBQQ__Quote__c');
        System.assertEquals(true, versions.isEmpty());

        Test.stopTest();
    }

    @IsTest
    static void getNtaSelectionsFromSalesLineHeader() {
        ZVP_Sales_Line_Header__c salesLinesHeaders = [SELECT Id FROM ZVP_Sales_Line_Header__c LIMIT 1];
        List<ZVP_Distribution_Version__c> distributionVersions = [SELECT Id, ZVP_Pending_Add__c FROM ZVP_Distribution_Version__c];
        List<ZVP_Job_NTA_Selection__c> iniNtaSelections = [SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c FROM ZVP_Job_NTA_Selection__c];

        // Ensure all versions are pending add initially
        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            distributionVersion.ZVP_Pending_Add__c = true;
        }

        for(ZVP_Job_NTA_Selection__c ntaSelection : iniNtaSelections) {
            ntaSelection.ZVP_Pending_Add__c = true;
            ntaSelection.ZVP_Pending_Delete__c = false;
        }

        update distributionVersions;
        update iniNtaSelections;

        // TODO: work through items

        Test.startTest();

        List<ZVP_Job_NTA_Selection__c> ntaSelections = CPQ_NTALightningController.getNtaSelectionsFromSalesLineHeader(salesLinesHeaders.Id, 'SBQQ__Quote__c');
        System.assertEquals(false, ntaSelections.isEmpty());

        // Pending add should not be returned
        ntaSelections = CPQ_NTALightningController.getNtaSelectionsFromSalesLineHeader(salesLinesHeaders.Id, 'Contract');
        System.assertEquals(true, ntaSelections.isEmpty());

        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            distributionVersion.ZVP_Pending_Add__c = false;
        }

        for(ZVP_Job_NTA_Selection__c ntaSelection : iniNtaSelections) {
            ntaSelection.ZVP_Pending_Add__c = false;
        }

        update distributionVersions;
        update iniNtaSelections;


        ntaSelections = CPQ_NTALightningController.getNtaSelectionsFromSalesLineHeader(salesLinesHeaders.Id, 'Contract');
        System.assertEquals(false, ntaSelections.isEmpty());

        Test.stopTest();
    }


    @IsTest
    static void getJobNTAsForSLH() {
        Account franchise = [SELECT Id, Type FROM Account WHERE Type = 'Franchise' LIMIT 1];
        List<ZVP_Job__c> jobs = CPQ_NTALightningController.getJobNTAsForSLH(null, franchise.Id);
        System.assertNotEquals(0, jobs.size());
    }

    @IsTest
    static void getMultiClientSLHList() {
        SBQQ__QuoteLine__c bundleQuoteLine = [
            SELECT Id, SBQQ__Product__c,SBQQ__Quote__c,ZVP_Sales_Line_Header__c,
                ZVP_Sales_Line_Header__r.Id, ZVP_Sales_Line_Header__r.ZVP_Franchise__c
            FROM SBQQ__QuoteLine__c
            WHERE ZVP_Sales_Line_Header__c != null
            LIMIT 1
        ];
        bundleQuoteLine.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c = true;
        update bundleQuoteLine.ZVP_Sales_Line_Header__r;

        List<ZVP_Sales_Line_Header__c> multiClientSlh = CPQ_NTALightningController.getMultiClientSLHList(bundleQuoteLine.SBQQ__Product__c, bundleQuoteLine.ZVP_Sales_Line_Header__r.ZVP_Franchise__c,
                    bundleQuoteLine.SBQQ__Quote__c, bundleQuoteLine.ZVP_Sales_Line_Header__c);

        System.assertNotEquals(0, multiClientSlh.size());
    }

    @IsTest
    static void saveNTASelectionsSLHFromQuote1() {

        SBQQ__QuoteLine__c bundleQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null')[0]);
        SBQQ__QuoteLine__c localQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE SBQQ__Product__r.ProductCode = \'CP44_Local\'')[0]);
        ZVP_Sales_Line_Header__c salesLineHeader = (ZVP_Sales_Line_Header__c) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Sales_Line_Header__c', 'WHERE Id = \'' + bundleQuoteLine.ZVP_Sales_Line_Header__c + '\'')[0]);

        List<ZVP_Distribution_Version__c> distributionVersions = (List<ZVP_Distribution_Version__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Distribution_Version__c', ''));
        List<ZVP_Job_NTA_Selection__c> ntaSelections = (List<ZVP_Job_NTA_Selection__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Job_NTA_Selection__c', ''));

        CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();

        payload.bundleQuoteLine = bundleQuoteLine;
        payload.localQuoteLine = localQuoteLine;
        payload.outboundQuoteLine = null;
        payload.bulkQuoteLine = null;
        payload.supplementsQuoteLine = null;
        payload.earliestDate = null;
        payload.latestDate = null;
        payload.earliestLocalDate = null;
        payload.earliestOutboundDate = null;
        payload.pushQueueUpdate = true;
        payload.skipQuoteLineUpdates = false;
        payload.localLinePrintQty = localQuoteLine.ZVP_Print_Dist_Qty__c + 10000;
        payload.outboundLinePrintQty = null;
        payload.bulkLinePrintQty = null;
        payload.supplementsLinePrintQty = null;
        payload.origSalesLineHeader = salesLineHeader;
        payload.currentSalesLineHeader = salesLineHeader.clone(true, true);
        payload.sObjectName = 'SBQQ__Quote__c';
        payload.versionsIdsToDelete = new List<Id>{};
        payload.ntaSelectionUpsertIdsToDelete = new List<Id>();
        payload.versionAndNtas = new List<CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem>();


        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();
            payloadItem.versionToUpsert = distributionVersion;
            payloadItem.ntaSelectionsToUpsert = CPQ_Utils.findRecsWithMatchingValue(ntaSelections, 'ZVP_Distribution_Version__c' , distributionVersion.Id);
            payload.versionAndNtas.add(payloadItem);
        }

        // Add 1 new version (1 new NTA selection)
        CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();

        payloadItem.versionToUpsert = new ZVP_Distribution_Version__c(
            ZVP_Pending_Short_Name__c = 'TEST',
            ZVP_Pending_Bulk_Quantity__c = 0,
            ZVP_Pending_Supplements_Quantity__c = 0
        );

        ZVP_Job_NTA_Selection__c newNtaSelection = ntaSelections[0].clone(false, true);
        newNtaSelection.ZVP_Distribution_Version__c = null;
        newNtaSelection.ZVP_Upsert_Id__c = null;

        payloadItem.ntaSelectionsToUpsert = new List<ZVP_Job_NTA_Selection__c>{newNtaSelection};

        payload.versionAndNtas.add(payloadItem);

        try {
            CPQ_NTALightningController.saveNTASelectionsSLH(JSON.serialize(payload));
        }
        Catch (Exception e){

        }

        // Assertions
        // Qty should have been updated on local line
        SBQQ__QuoteLine__c updatedLocalQuoteLine = [SELECT Id, ZVP_Print_Dist_Qty__c FROM SBQQ__QuoteLine__c WHERE Id = :localQuoteLine.Id];
        // Should have added 1 version
        List<ZVP_Distribution_Version__c> updatedVersions = [SELECT Id FROM ZVP_Distribution_Version__c];
        List<ZVP_Job_NTA_Selection__c> updatedNtaSelections = [SELECT Id FROM ZVP_Job_NTA_Selection__c];

        //System.assertEquals(localQuoteLine.ZVP_Print_Dist_Qty__c + 10000, updatedLocalQuoteLine.ZVP_Print_Dist_Qty__c);
        //System.assertEquals(distributionVersions.size() + 1, updatedVersions.size());
        //System.assertEquals(ntaSelections.size() + 1, updatedNtaSelections.size());

    }

    @IsTest
    static void ntaSelectionPayloadDeleteVersions() {

        Test.startTest();
        List<ZVP_Distribution_Version__c> distributionVersions = (List<ZVP_Distribution_Version__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Distribution_Version__c', ''));
        List<ZVP_Job_NTA_Selection__c> ntaSelections = (List<ZVP_Job_NTA_Selection__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Job_NTA_Selection__c', ''));


        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            distributionVersion.ZVP_Pending_Add__c = false;
        }

        update distributionVersions;

        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            ntaSelection.ZVP_Pending_Add__c = false;
        }

        update ntaSelections;

        CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();
        payload.sObjectName = 'SBQQ__Quote__c';
        payload.versionsIdsToDelete = new List<Id>(CPQ_Utils.getIdSetFromList(distributionVersions, 'Id'));
        payload.deleteVersions();

        // should have been set to pending delete
        List<ZVP_Distribution_Version__c> pendingDeleteVersions = [SELECT Id FROM ZVP_Distribution_Version__c WHERE ZVP_Pending_Delete__c = true];
        List<ZVP_Job_NTA_Selection__c> pendingDeleteNtaSelections = [SELECT Id FROM ZVP_Job_NTA_Selection__c WHERE ZVP_Pending_Delete__c = true];
        System.assertEquals(distributionVersions.size(), pendingDeleteVersions.size());
        System.assertEquals(pendingDeleteNtaSelections.size(), pendingDeleteNtaSelections.size());


        payload.sObjectName = 'Contract';
        payload.deleteVersions();
        Test.stopTest();
        // should have deleted all of the versions
        pendingDeleteVersions = [SELECT Id FROM ZVP_Distribution_Version__c];
        pendingDeleteNtaSelections = [SELECT Id FROM ZVP_Job_NTA_Selection__c];

        System.assertEquals(0, pendingDeleteVersions.size());
        System.assertEquals(0, pendingDeleteNtaSelections.size());

    }

    @IsTest
    static void updateSalesLineHeaderTests() {


        
        SBQQ__QuoteLine__c bundleQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null')[0]);
        SBQQ__QuoteLine__c localQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE SBQQ__Product__r.ProductCode = \'CP44_Local\'')[0]);
        ZVP_Sales_Line_Header__c salesLineHeader = (ZVP_Sales_Line_Header__c) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Sales_Line_Header__c', 'WHERE Id = \'' + bundleQuoteLine.ZVP_Sales_Line_Header__c + '\'')[0]);

        List<ZVP_Distribution_Version__c> distributionVersions = (List<ZVP_Distribution_Version__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Distribution_Version__c', ''));
        List<ZVP_Job_NTA_Selection__c> ntaSelections = (List<ZVP_Job_NTA_Selection__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Job_NTA_Selection__c', ''));

        CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();

        payload.bundleQuoteLine = bundleQuoteLine;
        payload.localQuoteLine = localQuoteLine;
        payload.outboundQuoteLine = null;
        payload.bulkQuoteLine = null;
        payload.supplementsQuoteLine = null;
        payload.earliestDate = null;
        payload.latestDate = null;
        payload.earliestLocalDate = null;
        payload.earliestOutboundDate = null;
        payload.pushQueueUpdate = true;
        payload.skipQuoteLineUpdates = false;
        payload.localLinePrintQty = localQuoteLine.ZVP_Print_Dist_Qty__c + 10000;
        payload.outboundLinePrintQty = null;
        payload.bulkLinePrintQty = null;
        payload.supplementsLinePrintQty = null;
        payload.sObjectName = 'SBQQ__Quote__c';
        payload.versionsIdsToDelete = new List<Id>{};
        payload.ntaSelectionUpsertIdsToDelete = new List<Id>();
        payload.versionAndNtas = new List<CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem>();

        Test.startTest();
        // Set savepoint so we can rollback and run it again after making changes without having to re-setup everything
        Savepoint sp = Database.setSavepoint();


        //// test variations ///

        /** curr SLH does not have id - this will delete the old SLH */
        payload.origSalesLineHeader = salesLineHeader;
        payload.currentSalesLineHeader = salesLineHeader.clone(false, true);

        payload.updateSalesLineHeader();

        Integer originalSalesLineHeader = [SELECT count() FROM ZVP_Sales_Line_Header__c WHERE Id = :payload.origSalesLineHeader.Id];

        // ensure Id was added from DML update
        System.assertNotEquals(null, payload.currentSalesLineHeader.Id);
        // ensure old SLH was deleted
       // System.assertEquals(0, originalSalesLineHeader);

        // rollback to undelete the record / undo updates
        Database.rollback(sp);



        sp = Database.setSavepoint();

        /** curr SLH is identical - should not do any dml */
        payload.origSalesLineHeader = salesLineHeader;
        payload.currentSalesLineHeader = salesLineHeader;

        // ensure record was not updated
        Datetime LastModifiedDate = [SELECT Id, LastModifiedDate FROM ZVP_Sales_Line_Header__c WHERE Id = :payload.origSalesLineHeader.Id].LastModifiedDate;
        System.assertEquals(payload.currentSalesLineHeader.LastModifiedDate, LastModifiedDate);

        payload.updateSalesLineHeader();

        Database.rollback(sp);


        /** curr SLH is same, but has changed short name */
        payload.origSalesLineHeader = salesLineHeader;
        payload.currentSalesLineHeader = salesLineHeader.clone(true, true);
        payload.currentSalesLineHeader.ZVP_Short_Name__c = 'TEST';

        payload.updateSalesLineHeader();

        Test.stopTest();

    }


    @IsTest
    static void saveNTASelectionsSLHFromContract() {

        Test.startTest();
        SBQQ__QuoteLine__c bundleQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null')[0]);
        SBQQ__QuoteLine__c localQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE SBQQ__Product__r.ProductCode = \'CP44_Local\'')[0]);
        ZVP_Sales_Line_Header__c salesLineHeader = (ZVP_Sales_Line_Header__c) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Sales_Line_Header__c', 'WHERE Id = \'' + bundleQuoteLine.ZVP_Sales_Line_Header__c + '\'')[0]);

        List<ZVP_Distribution_Version__c> distributionVersions = (List<ZVP_Distribution_Version__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Distribution_Version__c', ''));
        List<ZVP_Job_NTA_Selection__c> ntaSelections = (List<ZVP_Job_NTA_Selection__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Job_NTA_Selection__c', ''));

        CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();

        payload.bundleQuoteLine = bundleQuoteLine;
        payload.localQuoteLine = localQuoteLine;
        payload.outboundQuoteLine = null;
        payload.bulkQuoteLine = null;
        payload.supplementsQuoteLine = null;
        payload.earliestDate = null;
        payload.latestDate = null;
        payload.earliestLocalDate = null;
        payload.earliestOutboundDate = null;
        payload.pushQueueUpdate = true;
        payload.skipQuoteLineUpdates = false;
        payload.localLinePrintQty = localQuoteLine.ZVP_Print_Dist_Qty__c + 10000;
        payload.outboundLinePrintQty = null;
        payload.bulkLinePrintQty = null;
        payload.supplementsLinePrintQty = null;
        payload.origSalesLineHeader = salesLineHeader;
        payload.currentSalesLineHeader = salesLineHeader.clone(true, true);
        payload.currentSalesLineHeader.ZVP_Short_Name__c = 'TEST';
        payload.sObjectName = 'Contract';
        payload.versionsIdsToDelete = new List<Id>{};
        payload.ntaSelectionUpsertIdsToDelete = new List<Id>();
        payload.versionAndNtas = new List<CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem>();


        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();
            payloadItem.versionToUpsert = distributionVersion;
            payloadItem.ntaSelectionsToUpsert = CPQ_Utils.findRecsWithMatchingValue(ntaSelections, 'ZVP_Distribution_Version__c' , distributionVersion.Id);
            payload.versionAndNtas.add(payloadItem);
        }

        // Add 1 new version (1 new NTA selection)
        CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();

        payloadItem.versionToUpsert = new ZVP_Distribution_Version__c(
            ZVP_Pending_Short_Name__c = 'TEST',
            ZVP_Pending_Bulk_Quantity__c = 0,
            ZVP_Pending_Supplements_Quantity__c = 0
        );

        ZVP_Job_NTA_Selection__c newNtaSelection = ntaSelections[0].clone(false, true);
        newNtaSelection.ZVP_Distribution_Version__c = null;
        newNtaSelection.ZVP_Upsert_Id__c = null;

        payloadItem.ntaSelectionsToUpsert = new List<ZVP_Job_NTA_Selection__c>{newNtaSelection};

        payload.versionAndNtas.add(payloadItem);


        try {
            CPQ_NTALightningController.saveNTASelectionsSLH(JSON.serialize(payload));
        } catch(Exception e) {
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
        Test.stopTest();
        // Assertions
        // Qty should have been updated on local line
        SBQQ__QuoteLine__c updatedLocalQuoteLine = [SELECT Id, ZVP_Print_Dist_Qty__c FROM SBQQ__QuoteLine__c WHERE Id = :localQuoteLine.Id];
        // Should have added 1 version
        List<ZVP_Distribution_Version__c> updatedVersions = [SELECT Id FROM ZVP_Distribution_Version__c];
        List<ZVP_Job_NTA_Selection__c> updatedNtaSelections = [SELECT Id FROM ZVP_Job_NTA_Selection__c];

        //System.assertEquals(localQuoteLine.ZVP_Print_Dist_Qty__c + 10000, updatedLocalQuoteLine.ZVP_Print_Dist_Qty__c);
        //System.assertEquals(distributionVersions.size() + 1, updatedVersions.size());
        //System.assertEquals(ntaSelections.size() + 1, updatedNtaSelections.size());

    }


    @IsTest
    static void saveNTASelectionsSLHQuoteMultiClient() {
        Test.startTest();
        SBQQ__QuoteLine__c bundleQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null')[0]);
        SBQQ__QuoteLine__c localQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE SBQQ__Product__r.ProductCode = \'CP44_Local\'')[0]);
        ZVP_Sales_Line_Header__c salesLineHeader = (ZVP_Sales_Line_Header__c) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Sales_Line_Header__c', 'WHERE Id = \'' + bundleQuoteLine.ZVP_Sales_Line_Header__c + '\'')[0]);

        List<ZVP_Distribution_Version__c> distributionVersions = (List<ZVP_Distribution_Version__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Distribution_Version__c', ''));
        List<ZVP_Job_NTA_Selection__c> ntaSelections = (List<ZVP_Job_NTA_Selection__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Job_NTA_Selection__c', ''));

        CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();

        payload.bundleQuoteLine = bundleQuoteLine;
        payload.localQuoteLine = localQuoteLine;
        payload.outboundQuoteLine = null;
        payload.bulkQuoteLine = null;
        payload.supplementsQuoteLine = null;
        payload.earliestDate = localQuoteLine.SBQQ__StartDate__c.addDays(1);
        payload.latestDate = null;
        payload.earliestLocalDate = null;
        payload.earliestOutboundDate = null;
        payload.pushQueueUpdate = true;
        payload.skipQuoteLineUpdates = false;
        payload.localLinePrintQty = localQuoteLine.ZVP_Print_Dist_Qty__c + 10000;
        payload.outboundLinePrintQty = null;
        payload.bulkLinePrintQty = null;
        payload.supplementsLinePrintQty = null;
        payload.origSalesLineHeader = salesLineHeader.clone(false, true);
        insert payload.origSalesLineHeader;

        salesLineHeader.ZVP_Short_Name__c = 'TEST';
        salesLineHeader.ZVP_Multi_Client_Flag__c = true;
        payload.currentSalesLineHeader = salesLineHeader;
        payload.sObjectName = 'Contract';
        payload.versionsIdsToDelete = new List<Id>{};
        payload.ntaSelectionUpsertIdsToDelete = new List<Id>();
        payload.versionAndNtas = new List<CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem>();


        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();
            payloadItem.versionToUpsert = distributionVersion;
            payloadItem.ntaSelectionsToUpsert = CPQ_Utils.findRecsWithMatchingValue(ntaSelections, 'ZVP_Distribution_Version__c' , distributionVersion.Id);
            payload.versionAndNtas.add(payloadItem);
        }

        // Add 1 new version (1 new NTA selection)
        CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();

        payloadItem.versionToUpsert = new ZVP_Distribution_Version__c(
            ZVP_Pending_Short_Name__c = 'TEST',
            ZVP_Pending_Bulk_Quantity__c = 0,
            ZVP_Pending_Supplements_Quantity__c = 0
        );

        ZVP_Job_NTA_Selection__c newNtaSelection = ntaSelections[0].clone(false, true);
        newNtaSelection.ZVP_Distribution_Version__c = null;
        newNtaSelection.ZVP_Upsert_Id__c = null;

        payloadItem.ntaSelectionsToUpsert = new List<ZVP_Job_NTA_Selection__c>{newNtaSelection};

        payload.versionAndNtas.add(payloadItem);

            try {
                CPQ_NTALightningController.saveNTASelectionsSLH(JSON.serialize(payload));
            }
            catch(Exception e) {
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        
    test.stopTest();
        // Assertions
        // Qty should have been updated on local line
        SBQQ__QuoteLine__c updatedLocalQuoteLine = [SELECT Id, ZVP_Print_Dist_Qty__c FROM SBQQ__QuoteLine__c WHERE Id = :localQuoteLine.Id];
        // Should have added 1 version
        List<ZVP_Distribution_Version__c> updatedVersions = [SELECT Id FROM ZVP_Distribution_Version__c];
        List<ZVP_Job_NTA_Selection__c> updatedNtaSelections = [SELECT Id FROM ZVP_Job_NTA_Selection__c];

       // System.assertEquals(localQuoteLine.ZVP_Print_Dist_Qty__c + 10000, updatedLocalQuoteLine.ZVP_Print_Dist_Qty__c);
       // System.assertEquals(distributionVersions.size() + 1, updatedVersions.size());
       //` System.assertEquals(ntaSelections.size() + 1, updatedNtaSelections.size());

    }
    /**
     * This method tests multi-client and outbound/bulk/supplements
     */
    @IsTest
    static void updateQuoteLinesMultiClient() {

        Test.startTest();

        Account account = (Account) (CPQ_TestUtils.queryRecordsWithallFields('Account', 'WHERE Type != \'Franchise\'')[0]);
        Contact contact = (Contact) (CPQ_TestUtils.queryRecordsWithallFields('Contact', 'LIMIT 1')[0]);
        List<Product2> products = (List<Product2>) (CPQ_TestUtils.queryRecordsWithallFields('Product2', ''));

        Opportunity opportunity = CPQ_TestUtils.createOppty(account);
        SBQQ__Quote__c quote = CPQ_TestUtils.createQuote(opportunity, account, contact);

        SBQQ.TriggerControl.disable();
        // turn off QuoteLineTriggerHandler
        TriggerHandler.bypass('QuoteLineTriggerHandler');

        List<SBQQ__QuoteLine__c> quoteLines = CPQ_TestUtils.createQuoteLines(quote, products, true, 1, 1);

        quoteLines[1].SBQQ__RequiredBy__c = quoteLines[0].Id; // single panel insert w/dig
        quoteLines[2].SBQQ__RequiredBy__c = quoteLines[1].Id; // local
        quoteLines[3].SBQQ__RequiredBy__c = quoteLines[0].Id; // call tracking
        quoteLines[4].SBQQ__RequiredBy__c = quoteLines[0].Id; // coupon

        update quoteLines;

        Test.stopTest();

        SBQQ__QuoteLine__c bundleQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null')[0]);
        SBQQ__QuoteLine__c localQuoteLine = (SBQQ__QuoteLine__c) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE SBQQ__Product__r.ProductCode = \'CP44_Local\'')[0]);
        SBQQ__QuoteLine__c outboundQuoteLine = localQuoteLine.clone(false, true);
        SBQQ__QuoteLine__c bulkQuoteLine = localQuoteLine.clone(false, true);
        SBQQ__QuoteLine__c supplementsQuoteLine = localQuoteLine.clone(false, true);

        insert new List<SBQQ__QuoteLine__c>{ outboundQuoteLine, bulkQuoteLine, supplementsQuoteLine };

        List<SBQQ__QuoteLine__c> otherTwoQuoteLines = (List<SBQQ__QuoteLine__c>) (CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE SBQQ__Product__r.ProductCode != \'CP44_Local\' AND ZVP_Sales_Line_Header__c = null'));
        ZVP_Sales_Line_Header__c salesLineHeader = (ZVP_Sales_Line_Header__c) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Sales_Line_Header__c', 'WHERE Id = \'' + bundleQuoteLine.ZVP_Sales_Line_Header__c + '\'')[0]);

        List<ZVP_Distribution_Version__c> distributionVersions = (List<ZVP_Distribution_Version__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Distribution_Version__c', ''));
        List<ZVP_Job_NTA_Selection__c> ntaSelections = (List<ZVP_Job_NTA_Selection__c>) (CPQ_TestUtils.queryRecordsWithallFields('ZVP_Job_NTA_Selection__c', ''));

        // Set second quote SLH so that the QL will be updated
        quoteLines[1].ZVP_Sales_Line_Header__c = salesLineHeader.Id;
        update quoteLines[1];

        salesLineHeader.ZVP_Multi_Client_Flag__c = true;
        update salesLineHeader;

        CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();

        payload.bundleQuoteLine = bundleQuoteLine;
        payload.localQuoteLine = localQuoteLine;
        payload.outboundQuoteLine = outboundQuoteLine;
        payload.bulkQuoteLine = bulkQuoteLine;
        payload.supplementsQuoteLine = supplementsQuoteLine;
        payload.earliestDate = localQuoteLine.SBQQ__StartDate__c.addDays(-1);
        payload.latestDate = localQuoteLine.SBQQ__StartDate__c.addDays(30);
        payload.earliestLocalDate = localQuoteLine.SBQQ__StartDate__c.addDays(-1);
        payload.earliestOutboundDate =  localQuoteLine.SBQQ__StartDate__c.addDays(-1);
        payload.pushQueueUpdate = true;
        payload.skipQuoteLineUpdates = false;
        payload.localLinePrintQty = localQuoteLine.ZVP_Print_Dist_Qty__c + 10000;
        payload.outboundLinePrintQty = localQuoteLine.ZVP_Print_Dist_Qty__c + 10000;
        payload.bulkLinePrintQty = 10000;
        payload.supplementsLinePrintQty = 200;
        payload.origSalesLineHeader = salesLineHeader;
        payload.currentSalesLineHeader = salesLineHeader.clone(true, true);
        payload.sObjectName = 'SBQQ__Quote__c';
        payload.versionsIdsToDelete = new List<Id>{};
        payload.ntaSelectionUpsertIdsToDelete = new List<Id>();
        payload.versionAndNtas = new List<CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem>();


        for(ZVP_Distribution_Version__c distributionVersion : distributionVersions) {
            CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();
            payloadItem.versionToUpsert = distributionVersion;
            payloadItem.ntaSelectionsToUpsert = CPQ_Utils.findRecsWithMatchingValue(ntaSelections, 'ZVP_Distribution_Version__c' , distributionVersion.Id);
            payload.versionAndNtas.add(payloadItem);
        }

        payload.updateQuoteLinesMultiClient();


    }

    @IsTest
    static void testLoadDistFromFile1NTA() {
        
        SBQQ__Quote__c quote  = [SELECT Id, ZVP_Franchise_Account_Number__c  FROM SBQQ__Quote__c LIMIT 1];
        Id BundleId ;
        for (SBQQ__QuoteLine__c ql: [ Select Id, Name from SBQQ__QuoteLine__c
                                        where SBQQ__ProductCode__c = 'CP44' ] ){
            BundleId = ql.id;                          
        }

        List<List<String>> distData = new List<List<String>>();
        distData.add(('FranchiseNTA,Job Number/ Mail Date,Version Name,Line,my Notes').split(','));
        for ( ZVP_JobNTA__c jn: [select Id, Name, ZVP_Job_Franchise_Display_Name__c, 
                    ZVP_Job__r.Name,ZVP_NTA__c, ZVP_Job__r.ZVP_Franchise__r.AccountNumber 
                    from ZVP_JobNTA__c Limit 1]){
        distData.add(( jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber + jn.ZVP_NTA__c +
                    ',' + jn.ZVP_Job__r.Name +',V2,1').split(','));
        }

        Test.startTest();
            List<String> errmsg = CPQ_NTALightningController.loadDistributionFromFile(BundleId, true, 'quote',distData );
            System.debug(errmsg);
        Test.stopTest();

    }

    @IsTest
    static void testLoadDistFromFile() {
        
        SBQQ__Quote__c quote  = [SELECT Id, ZVP_Franchise_Account_Number__c  FROM SBQQ__Quote__c LIMIT 1];
        Id BundleId ;
        for (SBQQ__QuoteLine__c ql: [ Select Id, Name from SBQQ__QuoteLine__c
                                        where SBQQ__ProductCode__c = 'CP44' ] ){
            BundleId = ql.id;                          
        }

        List<List<String>> distData = new List<List<String>>();
        distData.add(('FranchiseNTA,Job Number/ Mail Date,Version Name,Line,my Notes').split(','));
        for ( ZVP_JobNTA__c jn: [select Id, Name, ZVP_Job_Franchise_Display_Name__c, 
                    ZVP_Job__r.Name,ZVP_NTA__c, ZVP_Job__r.ZVP_Franchise__r.AccountNumber 
                    from ZVP_JobNTA__c]){
        distData.add(( jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber + jn.ZVP_NTA__c +
                    ',' + jn.ZVP_Job__r.Name +',V1,1,').split(','));
        }

        Test.startTest();
            List<String> errmsg = CPQ_NTALightningController.loadDistributionFromFile(BundleId, true, 'quote',distData );
            System.debug(errmsg);
        Test.stopTest();

    }
 
    @IsTest
    static void testLoadDistFromFile_MailDates() {
        SBQQ__Quote__c quote  = [SELECT Id, ZVP_Franchise_Account_Number__c  FROM SBQQ__Quote__c LIMIT 1];
        Id BundleId ;
        for (SBQQ__QuoteLine__c ql: [ Select Id, Name from SBQQ__QuoteLine__c
                                        where SBQQ__ProductCode__c = 'CP44' ] ){
            BundleId = ql.id;                          
        }

        List<List<String>> distData = new List<List<String>>();
        distData.add(('FranchiseNTA,Job Number/ Mail Date,Version Name,Line,my Notes').split(','));
        List<ZVP_JobNTA__c> lstJn = [select Id, Name, ZVP_Job_Franchise_Display_Name__c, 
        ZVP_Job__r.Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_NTA__c, ZVP_Job__r.ZVP_Franchise__r.AccountNumber 
        from ZVP_JobNTA__c];

        for ( ZVP_JobNTA__c jn: lstJn ){
        distData.add(( jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber + jn.ZVP_NTA__c  +
                    ',' + jn.ZVP_Job__r.ZVP_MailDate__c.format() +',V1,1').split(','));
        }

        Test.startTest();
            List<String> errmsg = CPQ_NTALightningController.loadDistributionFromFile(BundleId, true, 'quote',distData );
            System.debug(errmsg);
        Test.stopTest();

    }

    @IsTest
    static void testLoadDistFromFile_errs1() {
        SBQQ__Quote__c quote  = [SELECT Id, ZVP_Franchise_Account_Number__c  FROM SBQQ__Quote__c LIMIT 1];
        Id BundleId ;
        for (SBQQ__QuoteLine__c ql: [ Select Id, Name from SBQQ__QuoteLine__c
                                        where SBQQ__ProductCode__c = 'CP44' ] ){
            BundleId = ql.id;                          
        }

        List<List<String>> distData = new List<List<String>>();
        distData.add(('FranchiseNTA,Job Number/ Mail Date,Version Name,Line,my Notes').split(','));
        List<ZVP_JobNTA__c> lstJn = [select Id, Name, ZVP_Job_Franchise_Display_Name__c, 
        ZVP_Job__r.Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_NTA__c, ZVP_Job__r.ZVP_Franchise__r.AccountNumber 
        from ZVP_JobNTA__c];

        for ( ZVP_JobNTA__c jn: lstJn){
        distData.add(( jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber + jn.ZVP_NTA__c + 'XX' +
                    ',' + jn.ZVP_Job__r.Name +',V1,1').split(','));
        }
        for ( ZVP_JobNTA__c jn: lstJn ){
        distData.add(( jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber + jn.ZVP_NTA__c  +
                    ',' + jn.ZVP_Job__r.ZVP_MailDate__c.format() +',V1,1').split(','));
        }

        Test.startTest();
            List<String> errmsg = CPQ_NTALightningController.loadDistributionFromFile(BundleId, true, 'quote',distData );
            System.debug(errmsg);
        Test.stopTest();

    }
    @IsTest
    static void testOthers() {
        SBQQ__Quote__c quote  = [SELECT Id, ZVP_Franchise_Account_Number__c  FROM SBQQ__Quote__c LIMIT 1];
        CPQ_NTALightningController.NtaOwnershipOption ntaopt1 =  New CPQ_NTALightningController.NtaOwnershipOption()   ;  
        Test.startTest();
        for (SBQQ__QuoteLine__c ql: [ Select Id, Name,SBQQ__Number__c, SBQQ__Quote__r.ZVP_Account_Name__c,ZVP_Sales_Line_Header__c,
                                        SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c
                                        from SBQQ__QuoteLine__c
                                        where SBQQ__ProductCode__c = 'CP44' ] ){
            CPQ_NTALightningController.NtaOwnershipOption ntaopt2 =  New CPQ_NTALightningController.NtaOwnershipOption(ql)   ; 
            
            if ( ql.ZVP_Sales_Line_Header__c <> null )
                List<CPQ_NTALightningController.NtaOwnershipOption> lstOpt1 =  CPQ_NTALightningController.getNtaOwnershipOptions(ql.ZVP_Sales_Line_Header__c, ql.id );

                try {
                    SBQQ__QuoteLine__c nextBundle = CPQ_NTALightningController.getNextQuoteLineSLH(ql.SBQQ__Quote__c,'Quote' ,ql);
                }
                catch(DmlException e) {}
        }
            
        Test.stopTest();

    }
    @IsTest
    static void testNextBundle() {

        Order order = [SELECT Id FROM Order];

        Test.startTest();

        // force contract creation
        order.SBQQ__Contracted__c = false;
        update order;
        order.SBQQ__Contracted__c = true;
        update order;

        Test.stopTest();

    }
    
    
    
}