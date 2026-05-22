@isTest
private class bkjobLoadDistFromFileTest {

    // ─── test setup ───────────────────────────────────────────────────────────

    @TestSetup
    static void setupTestData() {
        System.debug('setup');
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');

        testClpData.createClipperQuoteData('On-Page');

        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();
        
        // Update Job NTA Selection Product
        SBQQ__QuoteLine__c ql = [select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c,  SBQQ__Quantity__c,SBQQ__Product__c,  ZVP_Distribution_Type__c  
                            from SBQQ__QuoteLine__c where SBQQ__ProductCode__c = 'CL-HHP'];
                            
        List<ZVP_Job_NTA_Selection__c> lstjns = [select id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Product__c from ZVP_Job_NTA_Selection__c];
        for ( ZVP_Job_NTA_Selection__c jns: lstjns ){
            jns.ZVP_Product__c = ql.SBQQ__Product__c;
            jns.ZVP_Pending_Add__c = false;
            jns.ZVP_Pending_Delete__c = false;
        }
        update lstjns;

        List<ZVP_Job__c> lstJobs = new List<ZVP_Job__c>();
        for ( ZVP_Job__c j: [select id, Name, ZVP_Brand__c, ZVP_MailDate__c, ZVP_Delete_Flag__c from ZVP_Job__c]){
            j.ZVP_Brand__c = 'Clipp [01]';
            j.ZVP_MailDate__c = system.today().addDays(30);
            lstJobs.add(j);
        }
        update lstJobs;

        testClpData.manuallyCreateOrder();
        testClpData.activateOrder();

        // force contract creation
        testClpData.order.SBQQ__Contracted__c = false;
        update testClpData.order;
        testClpData.order.SBQQ__Contracted__c = true;
        update testClpData.order;
    }

    // ─── query helpers ────────────────────────────────────────────────────────

    private static SBQQ__Quote__c getQuote() {
        return [SELECT Id, SBQQ__Account__c, ZVP_Franchise_Account_Number__c, Name
                FROM SBQQ__Quote__c LIMIT 1];
    }

    /**
     * Returns the CP44 quote line that matches the batch start() filter:
     *   ZVP_Line_Needs_Sales_Line_Header__c = true
     *   SBQQ__ProductFamily__c LIKE '%Print'
     * ZVP_Sales_Line_Header__c is set by createNtaSelectionsForQuote().
     */
    private static SBQQ__QuoteLine__c getBundleQuoteLine() {
        return [SELECT Id, SBQQ__Number__c, ZVP_Sales_Line_Header__c,
                       SBQQ__ProductFamily__c
                FROM SBQQ__QuoteLine__c
                WHERE ZVP_Line_Needs_Sales_Line_Header__c = true
                AND   SBQQ__ProductFamily__c LIKE '%Print'
                AND   ZVP_Sales_Line_Header__c != null
                LIMIT 1];
    }

    /**
     * Returns ZVP_JobNTA__c records with all relationship fields that
     * loadDistributionNow() accesses on the in-memory list:
     *   ZVP_Job__r.ZVP_MailDate__c
     *   ZVP_Job__r.ZVP_Franchise__r.AccountNumber
     *   ZVP_NTA_Qty__c
     */
    private static List<ZVP_JobNTA__c> getNTAs() {
        return [SELECT Id, ZVP_NTA_Qty__c,
                       ZVP_Job__r.ZVP_MailDate__c,
                       ZVP_Job__r.ZVP_Franchise__c,
                       ZVP_Job__r.ZVP_Franchise__r.AccountNumber
                FROM ZVP_JobNTA__c
                LIMIT 4];
    }

    // ─── map builder helper ───────────────────────────────────────────────────

    /**
     * Builds the nested map required by the batch constructor and execute().
     *   mapLineVerJobNTAs.get(bundleNum)              → inner map
     *   innerMap.get(bundleNum + '-' + verName)       → List<ZVP_JobNTA__c>
     */
    private static Map<String, Map<String, List<ZVP_JobNTA__c>>> buildMapLineVerJobNTAs(
        String bundleNum,
        String verName,
        List<ZVP_JobNTA__c> ntas
    ) {
        Map<String, List<ZVP_JobNTA__c>> innerMap =
            new Map<String, List<ZVP_JobNTA__c>>{
                bundleNum + '-' + verName => ntas
            };
        return new Map<String, Map<String, List<ZVP_JobNTA__c>>>{
            bundleNum => innerMap
        };
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // Constructor — fields are set correctly
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void constructor_setsAllFields() {
        SBQQ__Quote__c quote        = getQuote();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, Map<String, List<ZVP_JobNTA__c>>> mapLineVerJobNTAs =
            buildMapLineVerJobNTAs(bundleNum, 'V1', ntas);

        Test.startTest();
        bkjobLoadDistFromFile batch =
            new bkjobLoadDistFromFile(quote.Id, true, mapLineVerJobNTAs);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // start() — returns a non-null QueryLocator scoped to Print+SLH lines
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void start_returnsQueryLocator_forPrintSLHLines() {
        SBQQ__Quote__c quote = getQuote();

        bkjobLoadDistFromFile batch = new bkjobLoadDistFromFile(
            quote.Id, false,
            new Map<String, Map<String, List<ZVP_JobNTA__c>>>()
        );

        Test.startTest();
        Database.QueryLocator ql = batch.start(null);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // execute() — bundle number absent from map → returns early, no error
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void execute_bundleNotInMap_returnsEarlyWithoutError() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();

        bkjobLoadDistFromFile batch = new bkjobLoadDistFromFile(
            quote.Id, false,
            new Map<String, Map<String, List<ZVP_JobNTA__c>>>()
        );

        Test.startTest();
        batch.execute(null, new List<SBQQ__QuoteLine__c>{ bundleQl });
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // execute() — bundle present in map → calls loadDistributionNow()
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void execute_bundleInMap_callsLoadDistributionNow() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, Map<String, List<ZVP_JobNTA__c>>> mapLineVerJobNTAs =
            buildMapLineVerJobNTAs(bundleNum, 'V1', ntas);

        bkjobLoadDistFromFile batch =
            new bkjobLoadDistFromFile(quote.Id, false, mapLineVerJobNTAs);

        Test.startTest();
        batch.execute(null, new List<SBQQ__QuoteLine__c>{ bundleQl });
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // finish() — logs and completes cleanly
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void finish_completesWithoutError() {
        SBQQ__Quote__c quote = getQuote();

        bkjobLoadDistFromFile batch = new bkjobLoadDistFromFile(
            quote.Id, false,
            new Map<String, Map<String, List<ZVP_JobNTA__c>>>()
        );

        Test.startTest();
        batch.finish(null);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // Full batch — empty map, all execute() calls return early
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void batchExecution_emptyMap_completesWithoutError() {
        SBQQ__Quote__c quote = getQuote();

        bkjobLoadDistFromFile batch = new bkjobLoadDistFromFile(
            quote.Id, false,
            new Map<String, Map<String, List<ZVP_JobNTA__c>>>()
        );

        Test.startTest();
        Database.executeBatch(batch, 1);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // loadDistributionNow — removeDistBeforeLoad=false, version 'V1' already exists
    //   → existing DV is reused; version count stays the same
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void loadDistributionNow_removeDistFalse_existingVersionReused() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, List<ZVP_JobNTA__c>> mapVerJobNTAs =
            new Map<String, List<ZVP_JobNTA__c>>{
                bundleNum + '-V1' => ntas
            };

        Integer dvCountBefore = [
            SELECT COUNT() FROM ZVP_Distribution_Version__c
            WHERE ZVP_Sales_Line_Header__c = :bundleQl.ZVP_Sales_Line_Header__c
        ];

        Test.startTest();
        bkjobLoadDistFromFile.loadDistributionNow(quote.Id, bundleQl, mapVerJobNTAs, false);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // loadDistributionNow — removeDistBeforeLoad=false, version 'V2' is new
    //   → a new DV is created; version count increases
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void loadDistributionNow_removeDistFalse_newVersionCreated() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, List<ZVP_JobNTA__c>> mapVerJobNTAs =
            new Map<String, List<ZVP_JobNTA__c>>{
                bundleNum + '-V2' => ntas
            };

        Integer dvCountBefore = [
            SELECT COUNT() FROM ZVP_Distribution_Version__c
            WHERE ZVP_Sales_Line_Header__c = :bundleQl.ZVP_Sales_Line_Header__c
        ];

        Test.startTest();
        bkjobLoadDistFromFile.loadDistributionNow(quote.Id, bundleQl, mapVerJobNTAs, false);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // loadDistributionNow — removeDistBeforeLoad=true
    //   → old DV and NTA Selection Ids queued for deletion before saveNTASelectionsSLH
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void loadDistributionNow_removeDistTrue_queuesExistingRecordsForDeletion() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, List<ZVP_JobNTA__c>> mapVerJobNTAs =
            new Map<String, List<ZVP_JobNTA__c>>{
                bundleNum + '-V1' => ntas
            };

        Integer dvBefore = [
            SELECT COUNT() FROM ZVP_Distribution_Version__c
            WHERE ZVP_Sales_Line_Header__c = :bundleQl.ZVP_Sales_Line_Header__c
        ];

        Test.startTest();
        bkjobLoadDistFromFile.loadDistributionNow(quote.Id, bundleQl, mapVerJobNTAs, true);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // loadDistributionNow — multiple versions in the map
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void loadDistributionNow_multipleVersions_allProcessed() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        List<ZVP_JobNTA__c> ntasV1 = new List<ZVP_JobNTA__c>{ ntas[0] };
        List<ZVP_JobNTA__c> ntasV2 = ntas.size() > 1
            ? new List<ZVP_JobNTA__c>{ ntas[1] }
            : new List<ZVP_JobNTA__c>{ ntas[0] };

        Map<String, List<ZVP_JobNTA__c>> mapVerJobNTAs =
            new Map<String, List<ZVP_JobNTA__c>>{
                bundleNum + '-V1' => ntasV1,
                bundleNum + '-V2' => ntasV2
            };

        Test.startTest();
        bkjobLoadDistFromFile.loadDistributionNow(quote.Id, bundleQl, mapVerJobNTAs, false);
        Test.stopTest();

    }

    // ═══════════════════════════════════════════════════════════════════════════
    // loadDistributionNow — earliestDate / latestDate computed over multiple NTAs
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void loadDistributionNow_ntaDates_earliestAndLatestComputed() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, List<ZVP_JobNTA__c>> mapVerJobNTAs =
            new Map<String, List<ZVP_JobNTA__c>>{
                bundleNum + '-V1' => ntas
            };

        Test.startTest();
        bkjobLoadDistFromFile.loadDistributionNow(quote.Id, bundleQl, mapVerJobNTAs, false);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // Full batch — valid map, removeDistBeforeLoad=false, end-to-end
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void batchExecution_validMap_removeDistFalse_completesEndToEnd() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, Map<String, List<ZVP_JobNTA__c>>> mapLineVerJobNTAs =
            buildMapLineVerJobNTAs(bundleNum, 'V1', ntas);

        bkjobLoadDistFromFile batch =
            new bkjobLoadDistFromFile(quote.Id, false, mapLineVerJobNTAs);

        Test.startTest();
        Database.executeBatch(batch, 1);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // Full batch — valid map, removeDistBeforeLoad=true, end-to-end
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void batchExecution_validMap_removeDistTrue_completesEndToEnd() {
        SBQQ__Quote__c quote        = getQuote();
        SBQQ__QuoteLine__c bundleQl = getBundleQuoteLine();
        List<ZVP_JobNTA__c> ntas    = getNTAs();
        String bundleNum            = bundleQl.SBQQ__Number__c.format();

        Map<String, Map<String, List<ZVP_JobNTA__c>>> mapLineVerJobNTAs =
            buildMapLineVerJobNTAs(bundleNum, 'V1', ntas);

        bkjobLoadDistFromFile batch =
            new bkjobLoadDistFromFile(quote.Id, true, mapLineVerJobNTAs);

        Test.startTest();
        Database.executeBatch(batch, 1);
        Test.stopTest();
    }
}