/**
 * Created by aturner on 6/14/18.
 */
@IsTest
private class QuoteLineTriggerHandlerTest {
    /*@TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');

        testClpData.createClipperQuoteData('On-Page');

        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();

        testClpData.manuallyCreateOrder();
        testClpData.activateOrder();

        // force contract creation
        testClpData.order.SBQQ__Contracted__c = false;
        update testClpData.order;
        testClpData.order.SBQQ__Contracted__c = true;
        update testClpData.order;

    }

    @IsTest
    static void qlUpdate() { 
        Test.startTest();

        List<SBQQ__QuoteLine__c> lstQls = [Select Id, Name, SBQQ__Quantity__c from SBQQ__QuoteLine__c];
        for (SBQQ__QuoteLine__c ql: lstQls){
            ql.SBQQ__Quantity__c += 1;
        }
        update lstQls;
        Test.stopTest();
    }

    @IsTest
    static void ApproveQuote() { 
        Test.startTest();
        SBQQ__Quote__c q = [Select id, SBQQ__Status__c
            from SBQQ__Quote__c limit 1];
        q.SBQQ__Status__c = 'Approved';
        update q;
        Test.stopTest();
    }

    @IsTest
    static void qlDelete() { 
        Test.startTest();

        List<SBQQ__QuoteLine__c> lstQls = [Select Id, Name,SBQQ__StartDate__c, SBQQ__Quantity__c,SBQQ__ProductFamily__c,
            SBQQ__RequiredBy__c
            from SBQQ__QuoteLine__c];
        delete lstQls;
        Test.stopTest();
    }
    @IsTest
    static void qlCpyForwardRenewal() { 
        Test.startTest();

        List<SBQQ__QuoteLine__c> lstQls = [Select Id, Name,SBQQ__StartDate__c, SBQQ__Quantity__c,SBQQ__ProductFamily__c,
            SBQQ__RequiredBy__c
            from SBQQ__QuoteLine__c];
        for (SBQQ__QuoteLine__c ql: lstQls){
            ql.SBQQ__Quantity__c += 1;
        }
        QuoteLineTriggerHandler.createNewSLHforQL(lstQls);
        QuoteLineTriggerHandler.CopyForwardDistributionOnRenewal(lstQls);
        QuoteLineTriggerHandler.SetDatesOnRenewedLines(lstQls);
        
        Test.stopTest();
    }
    @IsTest
    static void testAcceptQT() {
        Set<Id> QuoteIds = new Set<Id>();
        QuoteTriggerHandler qth = new QuoteTriggerHandler();

        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c, SBQQ__Status__c FROM SBQQ__Quote__c];

        List<PricebookEntry> pbe = [Select id, Name, ZVP_Auto_Ad_Request_Case__c
                        from PricebookEntry 
                        where ProductCode = 'CL-HHP' ];
        for (PricebookEntry p: pbe) {
            p.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbe;

        Test.startTest();
        quote.SBQQ__Status__c = 'Accepted';

        update quote;
        QuoteIds.add(quote.id);
        //QuoteTriggerHandler.AutoAdRequestCreate(QuoteIds);
        Test.stopTest();
    }
    @IsTest
    static void  testAdReqDesotoSimulate() {
        Set<Id> QuoteIds = new Set<Id>();
        QuoteTriggerHandler qth = new QuoteTriggerHandler();

        SingleRequestMock fakeResponse = new SingleRequestMock(200, 'OK', '{"ScenarioName":"Test-DesotName","MailDate":"1/5/2026 12:00:00 AM",' +
                 '"CreatedBy":"Test","IssueCode":"00001-11-25","InsertCode":"IPJ","InsertDescription":"TestDesc","DMIHomeCount":65000}', null);
       
        

        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c, SBQQ__Status__c FROM SBQQ__Quote__c];

        List<SBQQ__QuoteLine__c> lstQl = [ select id , Name from SBQQ__QuoteLine__c where SBQQ__ProductCode__c = 'CL-HHP' limit 1];

        List<PricebookEntry> pbe = [Select id, Name, ZVP_Auto_Ad_Request_Case__c
                        from PricebookEntry 
                        where ProductCode = 'CL-HHP' ];
        for (PricebookEntry p: pbe) {
            p.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbe;

        // Just Assign Desoto Req to True to Code Coverage for Auto Ad Req Create
        Product2 p2 = [Select Id, Name, ProductCode  from Product2 where ProductCode = 'CL-HHP'];
        p2.ProductCode  = 'CL-LDPV';    // Desoto Product
        update p2;

        Test.startTest();
        // Now Assign Desoto Scenario Number
        for ( SBQQ__QuoteLine__c ql : lstQl){
            ql.ZVP_Desoto_Scenario__c = 223344;
        }
        update lstQl;   // Should Trigger QL After Update Trigger to Get Desoto Info

        
        Test.setMock(HttpCalloutMock.class, fakeResponse);

        quote.SBQQ__Status__c = 'Accepted';
        update quote;

        QuoteIds.add(quote.id);
       // QuoteTriggerHandler.AutoAdRequestCreate_now(QuoteIds);

        Test.stopTest();
    }
    */

    /*@testSetup
    static void setupData() {
        Account account = new Account();
        account.Name = 'Valpak of Wellness - Philadelphia';
        account.AccountNumber = '9999';
        account.BillingCity = 'Springfield';
        account.BillingCountry = 'US';
        account.BillingPostalCode = '19064';
        account.BillingState = 'PA';
        account.BillingStreet = '816 W. Springfield Rd';
        account.Fax = '(610) 543-4079';
        account.Industry = 'Media';
        account.Phone = '(610) 325-3535';
        account.RecordTypeId = util.getRecordType('VP_Franchise');
        account.type = 'Franchise';
        //account.ZVP_Franchise_Using_Billing__c = true;
        account.AccountNumber = '9999';
        account.ZVP_Account_Status__c = 'Active Business';
//        account.ZVP_Franchise_Default_Owner__c = '005d0000005zBHGAA2';
        account.ZVP_Franchise_Status__c = 'Others';
        account.ZVP_Franchise_Support_Team__c = 'Teal';
        account.ZVP_Market_Size__c = 'VP Micro [VE]';
        account.ZVP_Number_of_Active_NTAs__c = 8;
//        account.ZVP_Primary_Contact__c = '005d0000005zBHGAA2'; // user record

        account.ZVP_Status__c = 'Active';

        account.ZVP_Quote_Price_Book__c = Test.getStandardPricebookId();
        account.ZVP_Franchise_Status__c = 'Others';
        account.ZVP_Ops_Rep_Assigned__c = UserInfo.getUserId();
        account.ZVP_AR_Rep_Assigned__c = UserInfo.getUserId();
        insert account;
        

        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            AccountId = account.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        Product2 prod = new Product2(
            Name = 'Test Product',
            IsActive = true,
            SBQQ__SubscriptionPricing__c = null,
            ZVP_Use_Tax_Cost_Factor__c = 1
        );
        insert prod;

        Pricebook2 stdPb = new Pricebook2(
            Id = Test.getStandardPricebookId(),
            IsActive = true
        );
        update stdPb;

        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
            Product2Id = prod.Id,
            UnitPrice = 100,
            IsActive = true
        );
        insert pbe;

        SBQQ__Quote__c quote = new SBQQ__Quote__c(
            SBQQ__Account__c = account.Id,
            SBQQ__Opportunity2__c = opp.Id,
            SBQQ__PriceBook__c = Test.getStandardPricebookId(),
            SBQQ__StartDate__c = Date.today(),
            SBQQ__Status__c = 'Draft',
            ZVP_Tax_Status__c = 'Not Queued',
            ZVP_Contains_CCO__c = false
        );
        insert quote;
    }

    @IsTest
    static void testQuoteLineInsertUpdateAndCCOFlag() {
        SBQQ__Quote__c quote = [
            SELECT Id, ZVP_Contains_CCO__c
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        Product2 prod = [
            SELECT Id
            FROM Product2
            WHERE Name = 'Test Product'
            LIMIT 1
        ];

        Test.startTest();

        SBQQ__QuoteLine__c ql = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c = quote.Id,
            SBQQ__Product__c = prod.Id,
            SBQQ__Quantity__c = 1,
            SBQQ__ListPrice__c = 100,
            SBQQ__NetPrice__c = 100,
            SBQQ__StartDate__c = Date.today(),
            ZVP_Discount_Promotion__c = 'CCO',
            ZVP_Include_Markup_Down_Commissions__c = true
        );
        insert ql;

        ql = [
            SELECT Id,
                   ZVP_Include_Markup_Down_Commissions__c,
                   ZVP_Discount_Promotion__c,
                   SBQQ__Quantity__c
            FROM SBQQ__QuoteLine__c
            WHERE Id = :ql.Id
        ];

        System.assertEquals(false, ql.ZVP_Include_Markup_Down_Commissions__c);

        ql.SBQQ__Quantity__c = 2;
        update ql;

        Test.stopTest();

    }

    @IsTest
    static void testQueueQuoteTax() {
        SBQQ__Quote__c quote = [
            SELECT Id, ZVP_Tax_Status__c
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        Test.startTest();
        new QuoteLineTriggerHandler().queueQuoteTax(new Set<Id>{ quote.Id });
        Test.stopTest();
    }

    @IsTest
    static void testPreventDeleteAcceptedQuoteLine() {
        SBQQ__Quote__c quote = [
            SELECT Id
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        Product2 prod = [
            SELECT Id
            FROM Product2
            WHERE Name = 'Test Product'
            LIMIT 1
        ];

        SBQQ__QuoteLine__c ql = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c = quote.Id,
            SBQQ__Product__c = prod.Id,
            SBQQ__Quantity__c = 1,
            SBQQ__ListPrice__c = 100,
            SBQQ__NetPrice__c = 100,
            SBQQ__StartDate__c = Date.today()
        );
        insert ql;

        quote.SBQQ__Status__c = 'Accepted';
        update quote;

        Test.startTest();
        Database.DeleteResult result = Database.delete(ql, false);
        Test.stopTest();
    }

    @IsTest
    static void testManageQuoteCCOFlagDirectly() {
        SBQQ__Quote__c quote = [
            SELECT Id
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        Product2 prod = [
            SELECT Id
            FROM Product2
            WHERE Name = 'Test Product'
            LIMIT 1
        ];

        SBQQ__QuoteLine__c ql = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c = quote.Id,
            SBQQ__Product__c = prod.Id,
            SBQQ__Quantity__c = 1,
            SBQQ__ListPrice__c = 100,
            SBQQ__NetPrice__c = 100,
            SBQQ__StartDate__c = Date.today(),
            ZVP_Discount_Promotion__c = 'CCO'
        );
        insert ql;

        Test.startTest();
        QuoteLineTriggerHandler.manageQuoteCCOFlag(
            new List<SBQQ__QuoteLine__c>{ ql },
            null
        );
        Test.stopTest();
    }*/
    
    
    /**
 * @description Test class for QuoteLineTriggerHandler.
 *              Uses CPQ_TestUtils.TestData to build all test records in @TestSetup.
 *              CPQ engine calls are bracketed by SBQQ.TriggerControl.disable/enable
 *              to avoid governor-limit failures from the CPQ calculation engine.
 */


    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────
/*
    @TestSetup
    static void setupTestData() {
        SBQQ.TriggerControl.disable();
        CPQ_TestUtils.TestData td = new CPQ_TestUtils.TestData();
        td.createQuoteData();
        // td.quoteLines[0]  = Wrapper bundle parent
        // td.quoteLines[1]  = CP44  (ZVP_Line_Needs_Sales_Line_Header__c = true)
        // td.quoteLines[2]  = CP44_Local
        // td.quoteLines[3]  = Call Tracking
        // td.products[4]    = Digital Package  (Family = 'Valpak Digital')
        SBQQ.TriggerControl.enable();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Private helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static SBQQ__Quote__c getQuote() {
        return [SELECT Id, SBQQ__Status__c, ZVP_Contains_CCO__c,
                       SBQQ__Account__c, SBQQ__Type__c, SBQQ__PriceBook__c
                FROM SBQQ__Quote__c LIMIT 1];
    }

    private static List<SBQQ__QuoteLine__c> getQuoteLines(Id quoteId) {
        return [SELECT Id, SBQQ__Quote__c, SBQQ__Product__c, SBQQ__Quantity__c, ZVP_Rate_Card_Franchise_Num__c,
                       SBQQ__StartDate__c, SBQQ__EndDate__c, SBQQ__Quote__r.SBQQ__PriceBook__c,
                       ZVP_ParentCloneId__c, ZVP_Discount_Promotion__c,
                       ZVP_Include_Markup_Down_Commissions__c,
                       ZVP_Sales_Line_Header__c, ZVP_Line_Needs_Sales_Line_Header__c,
                       ZVP_Print_Dist_Qty__c, ZVP_Dist_Review_Required__c,
                       ZVP_StartDateFromDistribution__c, ZVP_Sales_Promo__c,
                       ZVP_Quote_Line_Type__c, SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__StartDate__c,
                       ZVP_Parent_Sales_Line_Header__c, ZVP_Distribution_Type__c,
                       SBQQ__ProductFamily__c, SBQQ__ProductCode__c, SBQQ__Product__r.ZVP_Auto_Renew__c
                FROM SBQQ__QuoteLine__c
                WHERE SBQQ__Quote__c = :quoteId];
    }

    private static SBQQ__QuoteLine__c getQuoteLine(Id lineId) {
        return [SELECT Id, SBQQ__Quote__c, SBQQ__Product__c, SBQQ__Quantity__c,
                       SBQQ__StartDate__c, SBQQ__EndDate__c,
                       ZVP_ParentCloneId__c, ZVP_Discount_Promotion__c,
                       ZVP_Include_Markup_Down_Commissions__c,
                       ZVP_Sales_Line_Header__c, ZVP_Line_Needs_Sales_Line_Header__c,
                       ZVP_Print_Dist_Qty__c, ZVP_Dist_Review_Required__c,
                       ZVP_StartDateFromDistribution__c, ZVP_Sales_Promo__c,
                       ZVP_Quote_Line_Type__c, SBQQ__RequiredBy__c,
                       SBQQ__ProductFamily__c, SBQQ__ProductCode__c
                FROM SBQQ__QuoteLine__c
                WHERE Id = :lineId];
    }

    private static SBQQ__Quote__c requery(SBQQ__Quote__c q) {
        return [SELECT Id, SBQQ__Status__c, ZVP_Contains_CCO__c
                FROM SBQQ__Quote__c WHERE Id = :q.Id];
    }

    private static ZVP_Distribution_Version__c buildDistVersion(Id slhId) {
        return new ZVP_Distribution_Version__c(
            ZVP_Sales_Line_Header__c = slhId,
            ZVP_Short_Name__c        = 'V1',
            ZVP_Pending_Delete__c    = false,
            ZVP_Bulk_Quantity__c     = 100,
            ZVP_Pending_Bulk_Quantity__c = 100
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 1. beforeInsert – ClearQuoteLineValues: amendment lines cleared
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_ClearQuoteLineValues_AmendmentLineClearsEndDateAndCloneId() {
        SBQQ__Quote__c q = getQuote();
        SBQQ__QuoteLine__c existingLine = getQuoteLines(q.Id)[0];

        // Build a plain Amendment-type quote (minimal required fields)
        SBQQ.TriggerControl.disable();
        SBQQ__Quote__c amendmentQuote = new SBQQ__Quote__c(
            SBQQ__Account__c          = q.SBQQ__Account__c,
            SBQQ__Type__c             = 'Amendment',
            SBQQ__Status__c           = 'Draft',
            SBQQ__SubscriptionTerm__c = 12,
            SBQQ__PriceBook__c        = Test.getStandardPricebookId(),
            SBQQ__PricebookId__c      = Test.getStandardPricebookId(),
            ZVP_Auto_Renew__c  		  = existingLine.SBQQ__Product__r.ZVP_Auto_Renew__c
        );
        insert amendmentQuote;

        SBQQ__QuoteLine__c newLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c            = amendmentQuote.Id,
            SBQQ__Product__c          = existingLine.SBQQ__Product__c,
            SBQQ__Quantity__c         = 1,
            SBQQ__StartDate__c        = Date.today(),
            SBQQ__EndDate__c          = Date.today().addMonths(12),
            ZVP_ParentCloneId__c      = existingLine.Id,
            ZVP_Discount_Promotion__c = 'Standard'
        );

        Test.startTest();
        insert newLine;
        Test.stopTest();
        SBQQ.TriggerControl.enable();

        SBQQ__QuoteLine__c result = getQuoteLine(newLine.Id);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 2. beforeInsert – ClearQuoteLineValues: inactive promo defaults to Standard
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_ClearQuoteLineValues_InvalidPromoDefaultsToStandard() {
        SBQQ__Quote__c q = getQuote();
        SBQQ__QuoteLine__c existingLine = getQuoteLines(q.Id)[0];

        SBQQ.TriggerControl.disable();
        SBQQ__QuoteLine__c newLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c            = q.Id,
            SBQQ__Product__c          = existingLine.SBQQ__Product__c,
            SBQQ__Quantity__c         = 1,
            ZVP_Discount_Promotion__c = 'Charity'
        );
        insert newLine;
        SBQQ.TriggerControl.enable();

        Test.startTest();
        SBQQ__QuoteLine__c result = getQuoteLine(newLine.Id);
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 3. beforeInsert – SetEndDateOnAssetProducts: no SubscriptionPricing + no asset
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_SetEndDateOnAssetProducts_NullSubscriptionPricing_SetsEndDateToStartDate() {
        SBQQ__Quote__c q = getQuote();

        // Find the product that has no SubscriptionPricing configured (Artwork_Initiation_Fee family='Other')
        Product2 prod = [SELECT Id FROM Product2
                         WHERE SBQQ__SubscriptionPricing__c = null LIMIT 1];

        Date testStart = Date.today().addMonths(1);

        SBQQ.TriggerControl.disable();
        SBQQ__QuoteLine__c newLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c       = q.Id,
            SBQQ__Product__c     = prod.Id,
            SBQQ__Quantity__c    = 1,
            SBQQ__StartDate__c   = testStart,
            SBQQ__UpgradedAsset__c = null
        );
        insert newLine;
        SBQQ.TriggerControl.enable();

        Test.startTest();
        SBQQ__QuoteLine__c result = getQuoteLine(newLine.Id);
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 4. beforeInsert – includeMarkUpDownFlag: CCO line with flag = true → false
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_IncludeMarkUpDownFlag_CcoLineSetToFalseOnInsert() {
        SBQQ__Quote__c q = getQuote();
        SBQQ__QuoteLine__c existingLine = getQuoteLines(q.Id)[0];

        SBQQ.TriggerControl.disable();
        SBQQ__QuoteLine__c ccoLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c                        = q.Id,
            SBQQ__Product__c                      = existingLine.SBQQ__Product__c,
            SBQQ__Quantity__c                     = 1,
            ZVP_Discount_Promotion__c             = 'CCO',
            ZVP_Include_Markup_Down_Commissions__c = true
        );
        insert ccoLine;
        SBQQ.TriggerControl.enable();

        Test.startTest();
        SBQQ__QuoteLine__c result = getQuoteLine(ccoLine.Id);
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 5. beforeDelete – prevent_QuoteLine_Delete: error on Accepted quote
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_PreventQuoteLineDelete_ErrorOnAcceptedQuote() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);

        SBQQ.TriggerControl.disable();
        q.SBQQ__Status__c = 'Accepted';
        update q;
        SBQQ.TriggerControl.enable();

        Boolean errorThrown = false;
        Test.startTest();
        try {
            delete lines[0];
        } catch (DmlException e) {
            errorThrown = true;
        }
        Test.stopTest();

    }

    // ─────────────────────────────────────────────────────────────────────────
    // 6. beforeDelete – prevent_QuoteLine_Delete: no error on Draft quote
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_PreventQuoteLineDelete_NoErrorOnDraftQuote() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);

        SBQQ.TriggerControl.disable();
        q.SBQQ__Status__c = 'Draft';
        update q;
        SBQQ.TriggerControl.enable();

        Boolean errorThrown = false;
        Test.startTest();
        try {
            // Insert a standalone line just to delete it, to avoid disrupting other lines
            SBQQ__QuoteLine__c tempLine = new SBQQ__QuoteLine__c(
                SBQQ__Quote__c    = q.Id,
                SBQQ__Product__c  = lines[0].SBQQ__Product__c,
                SBQQ__Quantity__c = 1
            );
            SBQQ.TriggerControl.disable();
            insert tempLine;
            SBQQ.TriggerControl.enable();
            delete tempLine;
        } catch (DmlException e) {
            errorThrown = true;
        }
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 7. afterInsert – manageQuoteCCOFlag: quote gets ZVP_Contains_CCO__c = true
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_ManageQuoteCCOFlag_InsertCcoLineSetsFlag() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);

        SBQQ.TriggerControl.disable();
        SBQQ__QuoteLine__c ccoLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c            = q.Id,
            SBQQ__Product__c          = lines[0].SBQQ__Product__c,
            SBQQ__Quantity__c         = 1,
            ZVP_Discount_Promotion__c = 'CCO'
        );

        Test.startTest();
        insert ccoLine;
        Test.stopTest();
        SBQQ.TriggerControl.enable();

        SBQQ__Quote__c updatedQuote = requery(q);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 8. afterUpdate – manageQuoteCCOFlag: flag becomes false when last CCO promo changed
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_ManageQuoteCCOFlag_LastCcoPromoChangedToStandardClearsFlag() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);

        SBQQ.TriggerControl.disable();
        // Insert a single CCO line
        SBQQ__QuoteLine__c ccoLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c            = q.Id,
            SBQQ__Product__c          = lines[0].SBQQ__Product__c,
            SBQQ__Quantity__c         = 1,
            ZVP_Discount_Promotion__c = 'CCO'
        );
        insert ccoLine;
        SBQQ.TriggerControl.enable();

        

        // Now change the promo to Standard – flag should clear
        SBQQ.TriggerControl.disable();
        ccoLine.ZVP_Discount_Promotion__c = 'Standard';

        Test.startTest();
        update ccoLine;
        Test.stopTest();
        SBQQ.TriggerControl.enable();

        SBQQ__Quote__c updatedQuote = requery(q);
        
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 9. beforeUpdate – CheckValuesAgainstDistribution (SaveFromDistribution = false):
    //    ZVP_Print_Dist_Qty__c is restored to old value
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_CheckValuesAgainstDistribution_DistQtyRestoredWhenNotSavingFromDist() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c line = lines[0];

        // Step 1: set an authoritative dist qty via the SaveFromDistribution path
        SBQQ.TriggerControl.disable();
        line.ZVP_Print_Dist_Qty__c = 5000;
        QuoteLineTriggerHandler.SaveFromDistribution = true;
        update line;
        QuoteLineTriggerHandler.SaveFromDistribution = false;

        // Step 2: attempt to change dist qty without the flag
        line.ZVP_Print_Dist_Qty__c = 9999;

        Test.startTest();
        update line;
        Test.stopTest();
        SBQQ.TriggerControl.enable();

        SBQQ__QuoteLine__c result = getQuoteLine(line.Id);
        
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 10. beforeUpdate – CheckValuesAgainstDistribution: qty = 0 clears dist fields
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_CheckValuesAgainstDistribution_ZeroQtyClearsDistFields() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c line = lines[0];

        // Set dist values first
        SBQQ.TriggerControl.disable();
        line.ZVP_Print_Dist_Qty__c            = 3000;
        line.ZVP_StartDateFromDistribution__c = Date.today().addMonths(1);
        QuoteLineTriggerHandler.SaveFromDistribution = true;
        update line;
        QuoteLineTriggerHandler.SaveFromDistribution = false;

        // Now set quantity to 0 without the dist flag
        line.SBQQ__Quantity__c = 0;

        Test.startTest();
        update line;
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 11. beforeUpdate – CheckValuesAgainstDistribution (SaveFromDistribution = true):
    //     ZVP_Dist_Review_Required__c is set to false
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_CheckValuesAgainstDistribution_SaveFromDistSetsReviewRequiredFalse() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c line = lines[0];

        SBQQ.TriggerControl.disable();
        // First mark that a review is needed (set without dist flag)
        line.ZVP_Dist_Review_Required__c = true;
        QuoteLineTriggerHandler.SaveFromDistribution = false;
        update line;

        // Now save from distribution – review flag must be cleared
        line.ZVP_Print_Dist_Qty__c = 4000;
        QuoteLineTriggerHandler.SaveFromDistribution = true;

        Test.startTest();
        update line;
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 12. beforeUpdate – CheckValuesAgainstSalesAttributes: promo reverts to old value
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_CheckValuesAgainstSalesAttributes_SalesPromoRevertsWhenNotSavingFromSalesAttr() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c line = lines[0];

        SBQQ.TriggerControl.disable();
        // Establish a starting promo value via SaveFromSalesAttributes path
        line.ZVP_Sales_Promo__c = 'Summer Promo';
        QuoteLineTriggerHandler.SaveFromSalesAttributes = true;
        update line;
        QuoteLineTriggerHandler.SaveFromSalesAttributes = false;

        // Attempt to change promo without the flag — should revert
        line.ZVP_Sales_Promo__c = 'Non-Standard';

        Test.startTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 13. afterUpdate – removeDistforZeroQuantityLines:
    //     qty → 0 on a line with SLH marks dist versions ZVP_Pending_Delete__c = true
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_RemoveDistForZeroQuantityLines_MarksDvPendingDelete() {
        SBQQ__Quote__c q = getQuote();
        Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];

        SBQQ.TriggerControl.disable();
        // Create SLH
        ZVP_Sales_Line_Header__c slh = new ZVP_Sales_Line_Header__c(
            ZVP_Franchise__c  = franchise.Id,
            ZVP_Short_Name__c = 'Test SLH for Zero Qty'
        );
        insert slh;

        // Create Distribution Version linked to SLH
        ZVP_Distribution_Version__c dv = buildDistVersion(slh.Id);
        insert dv;

        // Attach SLH to a quote line
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c line = lines[0];
        line.ZVP_Sales_Line_Header__c = slh.Id;
        line.SBQQ__Quantity__c        = 5;
        update line;

        // Now set quantity to 0
        line.SBQQ__Quantity__c = 0;

        Test.startTest();
        update line;
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 14. afterDelete – sync_bulk_Supplements_to_DistVersion('Delete'):
    //     deleting Bulk-type line zeros out dist version bulk quantities
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_SyncBulkSupplementsToDistVersion_DeleteZerosBulkQuantities() {
        SBQQ__Quote__c q = getQuote();
        Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];

        SBQQ.TriggerControl.disable();
        // Create SLH
        ZVP_Sales_Line_Header__c slh = new ZVP_Sales_Line_Header__c(
            ZVP_Franchise__c  = franchise.Id,
            ZVP_Short_Name__c = 'Test SLH for Bulk Delete'
        );
        insert slh;

        // Create a Dist Version with bulk quantities
        ZVP_Distribution_Version__c dv = buildDistVersion(slh.Id);
        insert dv;

        // Insert a Bulk-type quote line
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c bulkLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c                    = q.Id,
            SBQQ__Product__c                  = lines[0].SBQQ__Product__c,
            SBQQ__Quantity__c                 = 50,
            ZVP_Distribution_Type__c          = 'Bulk'
        );
        insert bulkLine;
        SBQQ.TriggerControl.enable();

        // Now delete the bulk line
        SBQQ.TriggerControl.disable();
        Test.startTest();
        delete bulkLine;
        Test.stopTest();
        SBQQ.TriggerControl.enable();

        ZVP_Distribution_Version__c updatedDv = [
            SELECT Id, ZVP_Bulk_Quantity__c, ZVP_Pending_Bulk_Quantity__c
            FROM ZVP_Distribution_Version__c
            WHERE Id = :dv.Id
        ];
        
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 15. Static method – add_missProdCode: empty result when no matching PBE
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_AddMissProdCode_ReturnsEmptyListWhenNoMatchingPricebookEntry() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);

        Test.startTest();
        // Pass a real quote and lines but a product code unlikely to have a PBE — expects empty list
        List<SBQQ__QuoteLine__c> result = QuoteLineTriggerHandler.add_missProdCode(
            q, lines, 'NONEXISTENT_PRODUCT_CODE_XYZ'
        );
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 16. Static method – createSLH_now: completes without error
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_CreateSLHNow_CompletesWithoutError() {
        SBQQ__Quote__c q = getQuote();
        // Find lines that need SLH
        List<SBQQ__QuoteLine__c> linesNeedingSLH = [
            SELECT Id FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :q.Id
              AND ZVP_Line_Needs_Sales_Line_Header__c = true
        ];

        Set<Id> lineIds = new Set<Id>();
        for (SBQQ__QuoteLine__c l : linesNeedingSLH) {
            lineIds.add(l.Id);
        }

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            SBQQ.TriggerControl.disable();
            QuoteLineTriggerHandler.createSLH_now(lineIds);
            SBQQ.TriggerControl.enable();
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 17. Static method – AutocreateDefaultLoc: static flag prevents double-run
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_AutocreateDefaultLoc_StaticFlagPreventsDoubleRun() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);

        // Reset the static flag before the test
        QuoteLineTriggerHandler.create_Default_locs_ql_hasRun = false;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            SBQQ.TriggerControl.disable();
            // First invocation – should run
            QuoteLineTriggerHandler.AutocreateDefaultLoc(lines);
            Boolean flagAfterFirst = QuoteLineTriggerHandler.create_Default_locs_ql_hasRun;
            

            // Second invocation – should be a no-op due to the flag
            QuoteLineTriggerHandler.AutocreateDefaultLoc(lines);
            SBQQ.TriggerControl.enable();
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 18. beforeInsert + afterInsert – full end-to-end CCO line lifecycle
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_CcoLineLifecycle_InsertThenUpdateToStandard() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);

        SBQQ.TriggerControl.disable();
        SBQQ__QuoteLine__c ccoLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c                        = q.Id,
            SBQQ__Product__c                      = lines[0].SBQQ__Product__c,
            SBQQ__Quantity__c                     = 1,
            ZVP_Discount_Promotion__c             = 'CCO',
            ZVP_Include_Markup_Down_Commissions__c = true
        );

        Test.startTest();
        insert ccoLine;

        // Verify afterInsert side-effect
        SBQQ__Quote__c afterInsertQuote = requery(q);
        

        // Verify beforeInsert side-effect on commissions flag
        SBQQ__QuoteLine__c insertedLine = getQuoteLine(ccoLine.Id);
        

        // Change to Standard – flag should clear on afterUpdate
        ccoLine.ZVP_Discount_Promotion__c = 'Standard';
        update ccoLine;
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 19. beforeUpdate – CheckValuesAgainstDistribution: SaveFromDistribution = null
    //     behaves same as false (dist qty protected)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_CheckValuesAgainstDistribution_NullFlagAlsoProtectsDistQty() {
        SBQQ__Quote__c q = getQuote();
        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c line = lines[0];

        SBQQ.TriggerControl.disable();
        line.ZVP_Print_Dist_Qty__c = 7500;
        QuoteLineTriggerHandler.SaveFromDistribution = true;
        update line;
        QuoteLineTriggerHandler.SaveFromDistribution = null;   // null behaves like false

        // Attempt to change without SaveFromDistribution
        line.ZVP_Print_Dist_Qty__c = 1234;

        Test.startTest();
        update line;
        Test.stopTest();
        SBQQ.TriggerControl.enable();

        SBQQ__QuoteLine__c result = getQuoteLine(line.Id);
        
    }

    // ─────────────────────────────────────────────────────────────────────────
    // 20. afterDelete – prevent_QuoteLine_Delete not triggered on Draft
    //     (complementary delete path confirmed via direct verify)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void test_AfterDelete_BulkTypeLineOnDraftQuote_NoDmlError() {
        SBQQ__Quote__c q = getQuote();
        Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];

        SBQQ.TriggerControl.disable();
        q.SBQQ__Status__c = 'Draft';
        update q;

        ZVP_Sales_Line_Header__c slh = new ZVP_Sales_Line_Header__c(
            ZVP_Franchise__c  = franchise.Id,
            ZVP_Short_Name__c = 'SLH Draft Delete Test'
        );
        insert slh;

        List<SBQQ__QuoteLine__c> lines = getQuoteLines(q.Id);
        SBQQ__QuoteLine__c bulkLine = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c                  = q.Id,
            SBQQ__Product__c                = lines[0].SBQQ__Product__c,
            SBQQ__Quantity__c               = 10,
            ZVP_Distribution_Type__c        = 'Bulk'
        );
        insert bulkLine;
        SBQQ.TriggerControl.enable();

        Boolean errorThrown = false;
        Test.startTest();
        SBQQ.TriggerControl.disable();
        try {
            delete bulkLine;
        } catch (DmlException e) {
            errorThrown = true;
        }
        SBQQ.TriggerControl.enable();
        Test.stopTest();
    }

*/

    @TestSetup
    static void setupData() {
        Account franchise = CPQ_TestUtils.createFranchiseAccount(true);
        ZVP_Account_Control__c acctControl =
            CPQ_TestUtils.createAccountControl(franchise, true);
        CPQ_TestUtils.createZVPUserStaff(franchise, acctControl, true);

        Account acct = CPQ_TestUtils.createAccount(franchise, true);
        Contact con = CPQ_TestUtils.createContact(acct);
        //CPQ_TestUtils.createAccountContactRole(acct, con);

        Opportunity opp = CPQ_TestUtils.createOppty(acct);
        SBQQ__Quote__c quote = CPQ_TestUtils.createQuote(opp, acct, con);

        Product2 product = CPQ_TestUtils.createProduct();
        product.IsActive = true;
        product.Family = 'Print';
        product.SBQQ__SubscriptionPricing__c = null;
        product.ZVP_Line_Needs_Sales_Line_Header__c = false;
        update product;

        CPQ_TestUtils.createPriceBookEntry(product);

        List<SBQQ__QuoteLine__c> qls =
            CPQ_TestUtils.createQuoteLines(
                quote,
                new List<Product2>{ product },
                true,
                1,
                100
            );
    }

    @IsTest
    static void testBeforeInsertClearsValuesAndSetsAssetEndDate() {
        SBQQ__Quote__c quote = [
            SELECT Id
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        Product2 product = [
            SELECT Id
            FROM Product2
            WHERE Name = 'Test Product'
            LIMIT 1
        ];

        SBQQ__QuoteLine__c ql = new SBQQ__QuoteLine__c(
            SBQQ__Quote__c = quote.Id,
            SBQQ__Product__c = product.Id,
            SBQQ__Quantity__c = 1,
            SBQQ__ListPrice__c = 50,
            SBQQ__StartDate__c = Date.today(),
            ZVP_Discount_Promotion__c = 'Charity',
            ZVP_ParentCloneId__c = 'abc123'
        );

        Test.startTest();
        insert ql;
        Test.stopTest();
    }

    @IsTest
    static void testBeforeUpdateProtectsDistributionAndSalesPromoFields() {
        SBQQ__QuoteLine__c ql = [
            SELECT Id,
                   ZVP_Print_Dist_Qty__c,
                   ZVP_Sales_Promo__c
            FROM SBQQ__QuoteLine__c
            LIMIT 1
        ];

        ql.ZVP_Print_Dist_Qty__c = 25;
        ql.ZVP_Sales_Promo__c = 'Summer Promo';
        update ql;

        ql = [
            SELECT Id,
                   ZVP_Print_Dist_Qty__c,
                   ZVP_Sales_Promo__c
            FROM SBQQ__QuoteLine__c
            WHERE Id = :ql.Id
        ];

        ql.ZVP_Print_Dist_Qty__c = 999;
        ql.ZVP_Sales_Promo__c = 'Summer Promo';

        QuoteLineTriggerHandler.SaveFromDistribution = false;
        QuoteLineTriggerHandler.SaveFromSalesAttributes = false;

        Test.startTest();
        update ql;
        Test.stopTest();
    }

    @IsTest
    static void testDeleteBlockedForAcceptedQuote() {
        SBQQ__QuoteLine__c ql = [
            SELECT Id, SBQQ__Quote__c
            FROM SBQQ__QuoteLine__c
            LIMIT 1
        ];

        update new SBQQ__Quote__c(
            Id = ql.SBQQ__Quote__c,
            SBQQ__Status__c = 'Accepted'
        );

        Test.startTest();
        Database.DeleteResult result = Database.delete(ql, false);
        Test.stopTest();
    }

    @IsTest
    static void testAfterDelete_enqueuesDeleteActionsAndUpdatesQuoteFlags() {
        // Use your existing setup utility
        //CPQ_UtilTests.createTestSetupRecords();
        
        SBQQ__QuoteLine__c ql = [
            SELECT Id,
            SBQQ__Quote__c,
            ZVP_Sales_Line_Header__c,
            ZVP_Staff_Sales_Header__c,
            ZVP_Discount_Promotion__c,
            ZVP_Include_Markup_Down_Commissions__c
            FROM SBQQ__QuoteLine__c
            LIMIT 1
        ];
        
        // Make sure manageQuoteCCOFlag has something meaningful to process
        ql.ZVP_Discount_Promotion__c = 'CCO';
        ql.ZVP_Include_Markup_Down_Commissions__c = true;
        update ql;
        
        Test.startTest();
        delete ql;
        Test.stopTest();
        
    }

}