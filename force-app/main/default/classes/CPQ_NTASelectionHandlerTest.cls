/**
 * Created by aturner on 2.14.19.
 * TESTS:
 *  - CPQ_NTASelectionHandler
 *  - QuoteLineTriggerHandler (only specific methods, (delete sales lines headers when quote line is deleted))
 */
@IsTest
private class CPQ_NTASelectionHandlerTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();

        Test.stopTest();

        testData.createNTAData(10);
        testData.createNtaSelectionsForQuote();

//        testData.manuallyCreateOrder();
//        testData.activateOrder();
//
//
//        // force contract creation
//        testData.order.SBQQ__Contracted__c = false;
//        update testData.order;
//        testData.order.SBQQ__Contracted__c = true;
//        update testData.order;

    }

    @IsTest
    static void commitDistributionPendingAdd() {
        List<SBQQ__Quote__c> quotes = (List<SBQQ__Quote__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__Quote__c', '');

        ZVP_Distribution_Version__c distVersion = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            LIMIT 1
        ];
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
        ];

        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            ntaSelection.ZVP_Pending_Add__c = true;
        }
        update ntaSelections;

        distVersion.ZVP_Pending_Add__c = true;
        distVersion.ZVP_Pending_Delete__c = false;
        distVersion.ZVP_Pending_Short_Name__c = 'TEST';
        distVersion.ZVP_Pending_Bulk_Quantity__c = 10000;
        distVersion.ZVP_Pending_Supplements_Quantity__c = 10000;
        update distVersion;

        System.assert(ntaSelections.size() > 0);

        System.debug('distVersion: ' + distVersion);
        System.debug('ntaSelections: ' + ntaSelections);

        CPQ_NTASelectionHandler.commitDistribution(quotes);

        List<ZVP_Distribution_Version__c> distVersionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            WHERE Id = :distVersion.Id AND (
                ZVP_Pending_Add__c = true OR
                ZVP_Pending_Delete__c = true OR
                ZVP_Pending_Short_Name__c = 'TEST' OR
                ZVP_Pending_Bulk_Quantity__c = 10000 OR
                ZVP_Pending_Supplements_Quantity__c = 10000
            )
        ];
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Pending_Add__c = true OR ZVP_Pending_Delete__c = true
        ];

        System.debug('distVersionsAfterCommit: ' + distVersionsAfterCommit);
        System.debug('ntaSelectionsAfterCommit: ' + ntaSelectionsAfterCommit);

        System.assertEquals(1, distVersionsAfterCommit.size());
        System.assertEquals(0, ntaSelectionsAfterCommit.size());


    }


    @IsTest
    static void commitDistributionNtaPendingDelete() {
        List<SBQQ__Quote__c> quotes = (List<SBQQ__Quote__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__Quote__c', '');

        ZVP_Distribution_Version__c distVersion = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c LIMIT 1
        ];
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
        ];

        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            ntaSelection.ZVP_Pending_Add__c = false;
            ntaSelection.ZVP_Pending_Delete__c = true;
        }

        update ntaSelections;

        System.debug('distVersion: ' + distVersion);
        System.debug('ntaSelections: ' + ntaSelections);




        System.assert(ntaSelections.size() > 0);

        CPQ_NTASelectionHandler.commitDistribution(quotes);

        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c

        ];

        System.debug('ntaSelectionsAfterCommit: ' + ntaSelectionsAfterCommit);


        System.assertEquals(0, ntaSelectionsAfterCommit.size());

    }

    @IsTest
    static void commitDistributionVersionPendingDelete() {
        List<SBQQ__Quote__c> quotes = (List<SBQQ__Quote__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__Quote__c', '');

        ZVP_Distribution_Version__c distVersion = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c LIMIT 1
        ];
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Distribution_Version__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
        ];

        distVersion.ZVP_Pending_Add__c = false;
        distVersion.ZVP_Pending_Delete__c = true;
        update distVersion;

        System.debug('distVersion: ' + distVersion);
        System.debug('ntaSelections: ' + ntaSelections);


        System.assert(ntaSelections.size() > 0);


        CPQ_NTASelectionHandler.commitDistribution(quotes);

        // Should be deleted
        List<ZVP_Distribution_Version__c> distVersionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Distribution_Version__c
            WHERE Id = :distVersion.Id
        ];

        // Should have been deleted from version deletion
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__c = :distVersion.Id
        ];

        System.debug('distVersionsAfterCommit: ' + distVersionsAfterCommit);
        System.debug('ntaSelectionsAfterCommit: ' + ntaSelectionsAfterCommit);

        System.assertEquals(0, distVersionsAfterCommit.size());
        System.assertEquals(0, ntaSelectionsAfterCommit.size());

    }



    @IsTest
    static void revertDistributionPendingAddNtas() {

        List<SBQQ__Quote__c> quotes = (List<SBQQ__Quote__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__Quote__c', '');

        ZVP_Distribution_Version__c distVersion = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            LIMIT 1
        ];
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c




        ];

        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            ntaSelection.ZVP_Pending_Add__c = true;
        }
        update ntaSelections;

        distVersion.ZVP_Pending_Add__c = false;
        distVersion.ZVP_Pending_Delete__c = false;
        distVersion.ZVP_Pending_Short_Name__c = 'TEST';
        distVersion.ZVP_Pending_Bulk_Quantity__c = 10000;
        distVersion.ZVP_Pending_Supplements_Quantity__c = 10000;
        update distVersion;

        System.assert(ntaSelections.size() > 0);

        System.debug('distVersion: ' + distVersion);
        System.debug('ntaSelections: ' + ntaSelections);

        CPQ_NTASelectionHandler.revertDistribution(quotes);

        // All pending fields should have been removed
        List<ZVP_Distribution_Version__c> distVersionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            WHERE Id = :distVersion.Id AND (
                ZVP_Pending_Add__c = true
                OR ZVP_Pending_Delete__c = true
                OR ZVP_Pending_Short_Name__c != null
                OR ZVP_Pending_Bulk_Quantity__c != null
                OR ZVP_Pending_Supplements_Quantity__c != null
            )
        ];

        // Should have been deleted from version deletion
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__c = :distVersion.Id
        ];

        System.debug('distVersionsAfterCommit: ' + distVersionsAfterCommit);
        System.debug('ntaSelectionsAfterCommit: ' + ntaSelectionsAfterCommit);

        System.assertEquals(0, distVersionsAfterCommit.size());
        System.assertEquals(0, ntaSelectionsAfterCommit.size());


    }

    @IsTest
    static void revertDistributionPendingAddVersions() {

        List<SBQQ__Quote__c> quotes = (List<SBQQ__Quote__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__Quote__c', '');

        ZVP_Distribution_Version__c distVersion = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c


            LIMIT 1
        ];
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
        ];

        distVersion.ZVP_Pending_Add__c = true;
        update distVersion;

        System.assert(ntaSelections.size() > 0);



        System.debug('distVersion: ' + distVersion);
        System.debug('ntaSelections: ' + ntaSelections);


        CPQ_NTASelectionHandler.revertDistribution(quotes);

        // Should be deleted
        List<ZVP_Distribution_Version__c> distVersionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Distribution_Version__c
            WHERE Id = :distVersion.Id
        ];


        // Should have been deleted from version deletion
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__c = :distVersion.Id
        ];

        System.debug('distVersionsAfterCommit: ' + distVersionsAfterCommit);
        System.debug('ntaSelectionsAfterCommit: ' + ntaSelectionsAfterCommit);

        System.assertEquals(0, distVersionsAfterCommit.size());
        System.assertEquals(0, ntaSelectionsAfterCommit.size());

    }

    @IsTest
    static void revertDistributionPendingDeleteVersions() {

        List<SBQQ__Quote__c> quotes = (List<SBQQ__Quote__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__Quote__c', '');

        ZVP_Distribution_Version__c distVersion = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            LIMIT 1
        ];
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
        ];

        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            ntaSelection.ZVP_Pending_Add__c = false;
            ntaSelection.ZVP_Pending_Delete__c = true;
        }
        update ntaSelections;

        distVersion.ZVP_Pending_Add__c = false;
        distVersion.ZVP_Pending_Delete__c = true;
        distVersion.ZVP_Pending_Short_Name__c = 'TEST';
        distVersion.ZVP_Pending_Bulk_Quantity__c = 10000;
        distVersion.ZVP_Pending_Supplements_Quantity__c = 10000;
        update distVersion;

        System.assert(ntaSelections.size() > 0);

        System.debug('distVersion: ' + distVersion);
        System.debug('ntaSelections: ' + ntaSelections);

        CPQ_NTASelectionHandler.revertDistribution(quotes);

        // All pending fields should have been removed
        List<ZVP_Distribution_Version__c> distVersionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            WHERE Id = :distVersion.Id AND (
                ZVP_Pending_Add__c = true
                OR ZVP_Pending_Delete__c = true
                OR ZVP_Pending_Short_Name__c != null
                OR ZVP_Pending_Bulk_Quantity__c != null
                OR ZVP_Pending_Supplements_Quantity__c != null
            )
        ];

        // Should have been deleted from version deletion
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterCommit = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__c = :distVersion.Id
            AND ZVP_Pending_Delete__c = true
        ];

        System.debug('distVersionsAfterCommit: ' + distVersionsAfterCommit);
        System.debug('ntaSelectionsAfterCommit: ' + ntaSelectionsAfterCommit);

        System.assertEquals(0, distVersionsAfterCommit.size());
        System.assertEquals(0, ntaSelectionsAfterCommit.size());


    }
/*
    @IsTest
    static void createSLHIfNeeded() {
        // TODO: @samuel - this should be the multi-client version, and createSLHIfNeeded() should be deprecated

    }
    */
/*
    @IsTest
    static void setPrintQuantityOnAmendmentQuoteLines() {
        List<SBQQ__QuoteLine__c> quoteLines = (List<SBQQ__QuoteLine__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null');
        // remove all dist quantities to ensure they are populated
        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            quoteLine.ZVP_Print_Dist_Qty__c = null;
        }
        SBQQ.TriggerControl.disable();
        update quoteLines;
        SBQQ.TriggerControl.enable();

        Set<Id> amendedQuoteIds = CPQ_Utils.getIdSetFromList(quoteLines, 'SBQQ__Quote__c');
        //CPQ_NTASelectionHandler.setPrintQuantityOnAmendmentQuoteLines(quoteLines);
        CPQ_NTASelectionHandler.setPrintQuantityOnAmendmentQL(amendedQuoteIds) ;

        quoteLines = (List<SBQQ__QuoteLine__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null');
        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            System.assertNotEquals(null, quoteLine.ZVP_Print_Dist_Qty__c);
        }
    }
*/
    @IsTest
    static void deleteDistOnQuoteLineDelete() {
        List<SBQQ__QuoteLine__c> quoteLines = [SELECT Id FROM SBQQ__QuoteLine__c];
        List<ZVP_Sales_Line_Header__c> salesLinesHeaders = [SELECT Id FROM ZVP_Sales_Line_Header__c];
        List<ZVP_Distribution_Version__c> distVersions = [SELECT Id FROM ZVP_Distribution_Version__c];
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [SELECT Id FROM ZVP_Job_NTA_Selection__c];
        Set<Id> salesLineHeaders = CPQ_Utils.getIdSetFromList(salesLinesHeaders, 'Id');

        System.assertNotEquals(0, salesLinesHeaders.size());
        System.assertNotEquals(0, distVersions.size());
        System.assertNotEquals(0, ntaSelections.size());
        try {
            CPQ_NTASelectionHandler.deleteDistOnQuoteLineDelete(salesLineHeaders, new Set<Id>()); 
        } catch (Exception e) {
            
        }
        

        List<ZVP_Sales_Line_Header__c> salesLinesHeadersAfterDelStillInUse = [SELECT Id FROM ZVP_Sales_Line_Header__c];
        List<ZVP_Distribution_Version__c> distVersionsAfterDelStillInUse = [SELECT Id FROM ZVP_Distribution_Version__c];
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterDelStillInUse = [SELECT Id FROM ZVP_Job_NTA_Selection__c];

        System.assertNotEquals(0, salesLinesHeadersAfterDelStillInUse.size());
        System.assertNotEquals(0, distVersionsAfterDelStillInUse.size());
        System.assertNotEquals(0, ntaSelectionsAfterDelStillInUse.size());

        // This invokes code to perform delete
        Test.startTest();
        SBQQ.TriggerControl.disable();
        try {
             delete quoteLines;
        } catch (Exception e) {
            
        }
       
        Test.stopTest();

        List<ZVP_Sales_Line_Header__c> salesLinesHeadersAfterDel = [SELECT Id FROM ZVP_Sales_Line_Header__c];
        List<ZVP_Distribution_Version__c> distVersionsAfterDel = [SELECT Id FROM ZVP_Distribution_Version__c];
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsAfterDel = [SELECT Id FROM ZVP_Job_NTA_Selection__c];
/*
        System.assertEquals(0, salesLinesHeadersAfterDel.size());
        System.assertEquals(0, distVersionsAfterDel.size());
        System.assertEquals(0, ntaSelectionsAfterDel.size());
*/
    }
    @IsTest
    static void TestSLH1() {
        List<SBQQ__QuoteLine__c> quoteLines2 = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> quoteLines3 = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> quoteLinesUpd = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> quoteLines = (List<SBQQ__QuoteLine__c>) CPQ_TestUtils.queryRecordsWithallFields('SBQQ__QuoteLine__c', 'WHERE ZVP_Sales_Line_Header__c != null');

        Test.startTest();
        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            quoteLine.ZVP_Print_Dist_Qty__c = null;
            CPQ_NTASelectionHandler.findSLHInTransactionsAncestors(quoteLine);
            CPQ_NTASelectionHandler.addToprocessedSiblings(quoteLine);
            CPQ_NTASelectionHandler.isTopLinePresentInTransaction(quoteLine);
            CPQ_NTASelectionHandler.fetchSLHIdFromAncestor(quoteLine);
        }
        
        CPQ_NTASelectionHandler.createSLHForQuoteLines(quoteLines,quoteLinesUpd);
        CPQ_NTASelectionHandler.createSLHForChildQuoteLines(quoteLines,quoteLinesUpd);
        CPQ_NTASelectionHandler.processQuoteLinesAncestorTransactionCheck(quoteLines,quoteLines2, quoteLines3,quoteLinesUpd);
        
        
       
        CPQ_NTASelectionHandler.findSLHInDatabaseAncestors(quoteLines,quoteLines2, quoteLinesUpd);
        
        CPQ_NTASelectionHandler.processQuoteLinesNeedingSiblingTransactionCheck(quoteLines,quoteLines2, quoteLines3,quoteLinesUpd);
        CPQ_NTASelectionHandler.findSLHInDatabaseSiblings(quoteLines,quoteLines2, quoteLinesUpd);
        
        

        Test.stopTest();
    }

}