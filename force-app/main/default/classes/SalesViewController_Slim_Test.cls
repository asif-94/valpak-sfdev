@IsTest
private class SalesViewController_Slim_Test {
    // Org-aligned, governor-safe scaffolding to exercise key SalesViewController entry points

    // No ID cache required; we scope by most-recent records in each test to avoid org-wide scans

    @TestSetup
    static void setup() {
        // EXACTLY mirror the existing SalesViewController_Test @TestSetup sequence (no extra PB/Account/Product scaffolding)
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new CPQ_TestUtils.testData('Clipper');
        testClpData.createClipperQuoteData('On-Page');
        Test.stopTest();

        // Immediately after CPQ creates the Quote and QuoteLines, ensure Standard PB + PBEs exist
        // for the specific products referenced by those QuoteLines. This prevents
        // STANDARD_PRICE_NOT_DEFINED while preserving the original setup semantics.
        // Guard: ensure Standard Price Book is active to avoid STANDARD_PRICE_NOT_DEFINED from CPQ utilities
        // and ensure each Product used by CPQ utilities has a Standard PricebookEntry. We DO NOT create
        // any custom pricebook or custom prices; we only ensure baseline Standard PBEs exist.
        try {
            Pricebook2 stdPb = [SELECT Id, IsActive FROM Pricebook2 WHERE IsStandard = true LIMIT 1];
            if (!stdPb.IsActive) {
                stdPb.IsActive = true;
                update stdPb;
            }
            // Insert missing Standard PBEs for products referenced by recent Quote Lines, if any
            List<Id> prodIds = new List<Id>();
            for (SBQQ__QuoteLine__c ql : [SELECT SBQQ__Product__c FROM SBQQ__QuoteLine__c WHERE SBQQ__Product__c != null ORDER BY CreatedDate DESC LIMIT 200]) {
                prodIds.add(ql.SBQQ__Product__c);
            }
            if (!prodIds.isEmpty()) {
                // Find which of these products already have a Standard PBE
                // Build a Set of Product2Ids that already have a Standard PBE
                Set<Id> haveStd = new Set<Id>();
                for (PricebookEntry pbeStd : [SELECT Product2Id FROM PricebookEntry WHERE Pricebook2Id = :stdPb.Id AND Product2Id IN :prodIds]) {
                    haveStd.add(pbeStd.Product2Id);
                }
                List<PricebookEntry> toInsert = new List<PricebookEntry>();
                for (Id pid : prodIds) {
                    if (!haveStd.contains(pid)) {
                        toInsert.add(new PricebookEntry(Pricebook2Id = stdPb.Id, Product2Id = pid, UnitPrice = 1, IsActive = true));
                    }
                }
                if (!toInsert.isEmpty()) insert toInsert;
            }
        } catch (Exception ignore) {
            // If not found by IsStandard, try by name (org locale differences)
            List<Pricebook2> byName = [SELECT Id, IsActive FROM Pricebook2 WHERE Name = 'Standard Price Book' LIMIT 1];
            if (!byName.isEmpty() && !byName[0].IsActive) {
                Pricebook2 pb = byName[0];
                pb.IsActive = true;
                update pb;
            }
        }

        // Create NTA data and selections (post-StopTest per original), now that Standard PBEs exist
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();

        // Quote status flips
        SBQQ__Quote__c qt = [SELECT Id, SBQQ__Status__c FROM SBQQ__Quote__c ORDER BY CreatedDate DESC LIMIT 1];
        qt.SBQQ__Status__c = 'Approved';
        update qt;
        qt.SBQQ__Status__c = 'Accepted';
        update qt;

        // Distribution Version flags (scoped updates only)
        List<ZVP_Distribution_Version__c> lstdv = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c
            FROM ZVP_Distribution_Version__c
        ];
        for (ZVP_Distribution_Version__c dvx : lstdv) {
            dvx.ZVP_Pending_Add__c = false;
            dvx.ZVP_Pending_Delete__c = false;
        }
        if (!lstdv.isEmpty()) update lstdv;

        // Update Job NTA Selection Product for CL-HHP quote line
        // Update Job NTA Selection Product as in the original test
        SBQQ__QuoteLine__c qlHhp = [SELECT Id, SBQQ__Product__c FROM SBQQ__QuoteLine__c WHERE SBQQ__ProductCode__c = 'CL-HHP' LIMIT 1];
        List<ZVP_Job_NTA_Selection__c> lstjns = [SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Product__c FROM ZVP_Job_NTA_Selection__c];
        for (ZVP_Job_NTA_Selection__c j : lstjns) {
            j.ZVP_Product__c = qlHhp.SBQQ__Product__c;
            j.ZVP_Pending_Add__c = false;
            j.ZVP_Pending_Delete__c = false;
        }
        if (!lstjns.isEmpty()) update lstjns;

        // Update recent Jobs only (brand, date)
        List<ZVP_Job__c> lstJobs = new List<ZVP_Job__c>();
        for (ZVP_Job__c jx : [SELECT Id, ZVP_Brand__c, ZVP_MailDate__c, ZVP_Delete_Flag__c FROM ZVP_Job__c]) {
            jx.ZVP_Brand__c = 'Clipp [01]';
            jx.ZVP_MailDate__c = System.today().addDays(30);
            lstJobs.add(jx);
        }
        if (!lstJobs.isEmpty()) update lstJobs;

        // Order/Contract flow
        testClpData.manuallyCreateOrder();
        // Assign RequiredBy chain for OrderItem (scoped)
        List<OrderItem> oiList = [SELECT Id, SBQQ__RequiredBy__c FROM OrderItem ORDER BY CreatedDate ASC LIMIT 20];
        if (oiList.size() > 1) {
            Id rootId = oiList[0].Id;
            for (Integer i = 1; i < oiList.size(); i++) {
                oiList[i].SBQQ__RequiredBy__c = rootId;
            }
            update oiList;
        }
        testClpData.activateOrder();

        // Force contract creation by toggling order flags
        if (testClpData.order != null) {
            testClpData.order.SBQQ__Contracted__c = false; update testClpData.order;
            testClpData.order.SBQQ__Contracted__c = true; update testClpData.order;
        }

        // Background job registrations (scoped to two needed keys)
        ZVP_Background_Job__c bkgOps = new ZVP_Background_Job__c(
            Background_Job_Key__c  = 'RunSFDC_OrderProduct_Summary',
            ZVP_Apex_Class_Name__c = 'bkgjob_OrderProduct_Summary',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes',
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c = System.now(),
            ZVP_Last_Run_Data_Processed__c = System.now().addDays(-1),
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.today()
        );
        insert bkgOps;

        // Execute summaries as in the original test
        Database.executeBatch(new bkgjob_OrderProduct_Summary(), 1);
        Set<Id> contIds = CPQ_Utils.getIdSetFromList([SELECT Id FROM Contract], 'Id');
        Database.executeBatch(new bkgjob_Sales_Distribution(contIds), 1);
    }

    @IsTest
    static void test_getUserOptions_and_InprogressSales() {
        // Scope queries by most-recent quote to avoid scanning the org
        Id recentQuoteId = [SELECT Id FROM SBQQ__Quote__c ORDER BY CreatedDate DESC LIMIT 1].Id;
        Test.startTest();
        List<User> users = SalesViewController.getUserOptions();
        List<SalesViewController.quotedSale> inprog = SalesViewController.getInprogressSales(
            'All','All', recentQuoteId, 'All', Date.today().addDays(-1), Date.today().addDays(60), new List<String>(), 'All', null
        );
        Test.stopTest();
        System.assertNotEquals(null, users, 'Users should return');
        System.assertNotEquals(null, inprog, 'In-progress sales should return (possibly empty list)');
    }

    @IsTest
    static void test_getContractedSales_min() {
        Id recentQuoteId = [SELECT Id FROM SBQQ__Quote__c ORDER BY CreatedDate DESC LIMIT 1].Id;
        Test.startTest();
        List<SalesViewController.contractedSale> res = SalesViewController.getContractedSales(
            'All','All', recentQuoteId, 'All', Date.today().addDays(-60), Date.today().addDays(60), new List<String>(), 'All', null
        );
        Test.stopTest();
        System.assertNotEquals(null, res, 'Contracted sales list should return (possibly empty list)');
    }

    @IsTest
    static void test_getadReqData() {
        Id recentQuoteId = [SELECT Id FROM SBQQ__Quote__c ORDER BY CreatedDate DESC LIMIT 1].Id;
        Test.startTest();
        List<SalesViewController.adreqData> res = SalesViewController.getadReqData(
            'All','All', recentQuoteId, 'All', Date.today().addDays(-30), Date.today().addDays(30), new List<String>(), 'All', null
        );
        Test.stopTest();
        System.assertNotEquals(null, res, 'adReqData list should return (possibly empty list)');
    }

    @IsTest
    static void test_getMailingSales_and_MagSummary() {
        Id recentQuoteId = [SELECT Id FROM SBQQ__Quote__c ORDER BY CreatedDate DESC LIMIT 1].Id;
        Test.startTest();
        List<SalesViewController.SalesDistribution> sales = SalesViewController.getMailingSales(
            'All','All', recentQuoteId, 'All', Date.today().addDays(-30), Date.today().addDays(30), new List<String>(), 'All', null, 'All'
        );
        List<SalesViewController.MagazineSummary> mags = SalesViewController.getMagazineSummary(
            'All','All', recentQuoteId, 'All', Date.today().addDays(-30), Date.today().addDays(30), new List<String>(), null, 'All', 'All'
        );
        Test.stopTest();
        System.assertNotEquals(null, sales, 'Mailing sales list should return');
        System.assertNotEquals(null, mags, 'Magazine summary list should return');
    }

    @IsTest
    static void test_magazineBookCloseOpen() {
        List<SalesViewController.MagazineSummary> listIn = new List<SalesViewController.MagazineSummary>();
        SalesViewController.MagazineSummary ms = new SalesViewController.MagazineSummary();
        ms.index = 1; ms.key = 'K'; ms.MailDate = Date.today(); ms.Mailer = 'M';
        ms.issueCode = 'IC1'; ms.issueName = 'Issue'; ms.pageGoal = 10; ms.brand = 'BrandX'; ms.jobNTA = 'J';
        ms.isSelected = true; ms.Count_Front = 1; ms.Count_Back = 1; ms.tot_pages = 24;
        listIn.add(ms);

        Test.startTest();
        List<SalesViewController.MagazineSummary> v = SalesViewController.magazineBookCloseOpen(listIn, 'Validate');
        List<SalesViewController.MagazineSummary> c = SalesViewController.magazineBookCloseOpen(listIn, 'Close');
        List<SalesViewController.MagazineSummary> r = SalesViewController.magazineBookCloseOpen(listIn, 'Re-Open');
        Test.stopTest();
        System.assertNotEquals(null, v);
        System.assertNotEquals(null, c);
        System.assertNotEquals(null, r);
    }

    @IsTest
    static void test_PendingSalesData_ctor() {
        // Query just the child quote line created in setup to avoid large datasets
        SBQQ__QuoteLine__c ql = [
            SELECT Id,
                   SBQQ__Quote__c,
                   SBQQ__Quote__r.Id,
                   SBQQ__Quote__r.SBQQ__Status__c,
                   SBQQ__Quote__r.SBQQ__Account__c,
                   SBQQ__Quote__r.SBQQ__Account__r.Id,
                   SBQQ__Quote__r.SBQQ__Account__r.Name,
                   SBQQ__RequiredBy__c,
                   SBQQ__ProductCode__c,
                   ZVP_QL_Deal_Name__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__RequiredBy__c != null
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        Test.startTest();
        SalesViewController.PendingSalesData p = new SalesViewController.PendingSalesData(ql);
        Test.stopTest();
        System.assertNotEquals(null, p, 'PendingSalesData DTO should be constructed');
    }
}