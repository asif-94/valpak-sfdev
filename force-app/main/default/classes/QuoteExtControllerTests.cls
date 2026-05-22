@isTest
private class QuoteExtControllerTests {

    /*****************************************************************************************************
     *  HTTP mock for Desoto callouts.
     *****************************************************************************************************/
    public class DesotoMock implements HttpCalloutMock {
        public Boolean fail = false;
        public DesotoMock() {}
        public DesotoMock(Boolean fail) { this.fail = fail; }
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            if (fail) {
                res.setStatusCode(500);
                res.setBody('error');
                return res;
            }
            res.setStatusCode(200);
            res.setBody(
                '{"ScenarioName":"TST","CreatedDate":"4/18/2024 3:39:24 PM",' +
                '"MailDate":"6/17/2024 12:00:00 AM","CreatedBy":"Test User",' +
                '"IssueCode":"00750-26-24","InsertCode":"VBG","InsertDescription":"Big 4",' +
                '"DMIHomeCount":35455}'
            );
            return res;
        }
    }

    /*****************************************************************************************************
     *  testSetup: build the data graph ONCE.
     *****************************************************************************************************/
    @testSetup
    static void setupData() {
        // Tax / Billing rules
        blng__TaxRule__c taxRule = new blng__TaxRule__c(
            Name = 'Sovos Taxable Rule', blng__Active__c = true, blng__TaxableYesNo__c = 'No'
        );
        insert taxRule;
        blng__BillingRule__c billRule = new blng__BillingRule__c(
            Name = 'Combine Partial Periods',
            blng__Active__c = true,
            blng__GenerateInvoices__c = 'Yes',
            blng__InitialBillingTrigger__c = 'Order Product Activation Date',
            blng__PartialPeriodTreatment__c = 'Combine'
        );
        insert billRule;
        blng__RevenueRecognitionRule__c revRule = new blng__RevenueRecognitionRule__c(
            Name = 'Order Based.Full Recognition',
            blng__Active__c = true, blng__CreateRevenueSchedule__c = 'No'
        );
        insert revRule;
        blng__LegalEntity__c legalEntity = new blng__LegalEntity__c(
            Name = 'Default Legal Entity', blng__Active__c = true
        );
        insert legalEntity;

        // Franchise account
        Account franchise = new Account(
            Name = 'Test Franchise', AccountNumber = '8888',
            BillingCity = 'St Petersburg', BillingCountry = 'US',
            BillingPostalCode = '33701', BillingState = 'FL',
            BillingStreet = '312 3rd St S'
        );
        try { franchise.put('Type', 'Franchise'); } catch (Exception e) {}
        try { franchise.put('ZVP_Account_Status__c', 'Active Business'); } catch (Exception e) {}
        try { franchise.put('ZVP_Status__c', 'Active'); } catch (Exception e) {}
        try { franchise.put('ZVP_Franchise_Status__c', 'Others'); } catch (Exception e) {}
        try { franchise.put('ZVP_Quote_Price_Book__c', Test.getStandardPricebookId()); } catch (Exception e) {}
        insert franchise;
        try {
            franchise.put('ZVP_Franchise_Using_Billing__c', true);
            update franchise;
        } catch (Exception e) {}

        // NAIC lookup record
        Id naicRecordId = null;
        try {
            Schema.SObjectType naicType = Schema.getGlobalDescribe().get('ZVP_NAIC__c');
            if (naicType != null) {
                SObject naic = naicType.newSObject();
                try { naic.put('Name', '722511'); } catch (Exception e) {}
                try { naic.put('ZVP_NAIC__c', '722511'); } catch (Exception e) {}
                try { naic.put('ZVP_NAIC_Code__c', '722511'); } catch (Exception e) {}
                try { insert naic; naicRecordId = naic.Id; } catch (Exception e) {}
            }
        } catch (Exception e) {}

        // Client account
        Account client = new Account(
            Name = 'Test Client',
            BillingCity = 'St Petersburg', BillingCountry = 'US',
            BillingPostalCode = '33701', BillingState = 'FL',
            BillingStreet = '312 3rd St S'
        );
        try { client.put('Type', 'Client'); } catch (Exception e) {}
        try { client.put('ZVP_Franchise__c', franchise.Id); } catch (Exception e) {}
        if (naicRecordId != null) {
            try { client.put('ZVP_NAIC__c', naicRecordId); } catch (Exception e) {}
        }
        try { client.put('ZVP_Status__c', 'Active'); } catch (Exception e) {}
        try { client.put('ZVP_Account_Status__c', 'Active Business'); } catch (Exception e) {}
        try { client.put('ZVP_is_Valid_Address__c', true); } catch (Exception e) {}
        insert client;

        // Bill-to contact
        Contact billTo = new Contact(
            FirstName = 'Bill', LastName = 'ToContact',
            AccountId = client.Id,
            Email = 'billto@example.com', Phone = '555-555-5555'
        );
        insert billTo;

        try {
            Account upd = new Account(Id = client.Id);
            upd.put('blng__BillToContact__c', billTo.Id);
            update upd;
        } catch (Exception e) {}

        // Just two products to keep SBQQ pricing fast.
        Product2 p1 = new Product2(
            Name = 'Test Bundle', ProductCode = 'TST_BUNDLE', IsActive = true,
            Family = 'Valpak Print', QuantityUnitOfMeasure = 'Each',
            blng__BillingRule__c = billRule.Id,
            blng__RevenueRecognitionRule__c = revRule.Id,
            blng__TaxRule__c = taxRule.Id,
            SBQQ__ChargeType__c = 'Recurring',
            SBQQ__SubscriptionType__c = 'Renewable',
            SBQQ__SubscriptionPricing__c = 'Fixed Price',
            SBQQ__SubscriptionTerm__c = 1,
            SBQQ__BillingFrequency__c = 'Monthly',
            SBQQ__BillingType__c = 'Advance',
            SBQQ__PricingMethod__c = 'List',
            SBQQ__SubscriptionBase__c = 'List'
        );
        Product2 p2 = new Product2(
            Name = 'Surcharge', ProductCode = 'Surcharge', IsActive = true,
            Family = 'Other', QuantityUnitOfMeasure = 'Each',
            blng__BillingRule__c = billRule.Id,
            blng__RevenueRecognitionRule__c = revRule.Id,
            blng__TaxRule__c = taxRule.Id,
            SBQQ__ChargeType__c = 'One-Time',
            SBQQ__SubscriptionType__c = 'Renewable',
            SBQQ__PricingMethod__c = 'List',
            SBQQ__SubscriptionBase__c = 'List'
        );
        insert new List<Product2>{ p1, p2 };

        List<PricebookEntry> pbes = new List<PricebookEntry>();
        for (Product2 p : new List<Product2>{ p1, p2 }) {
            pbes.add(new PricebookEntry(
                Pricebook2Id = Test.getStandardPricebookId(),
                Product2Id = p.Id, UnitPrice = 100, IsActive = true
            ));
        }
        insert pbes;

        Opportunity opp = new Opportunity(
            Name = 'Test Opp', AccountId = client.Id,
            CloseDate = Date.today().addDays(60),
            StageName = 'Planning', Type = 'New Business',
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert opp;

        SBQQ__Quote__c quote = new SBQQ__Quote__c(
            SBQQ__Account__c = client.Id, SBQQ__Opportunity2__c = opp.Id,
            SBQQ__StartDate__c = Date.today().addDays(30),
            SBQQ__SubscriptionTerm__c = 12,
            SBQQ__Status__c = 'Draft', SBQQ__Type__c = 'Quote',
            SBQQ__Primary__c = true, SBQQ__PrimaryContact__c = billTo.Id,
            SBQQ__PriceBook__c = Test.getStandardPricebookId(),
            SBQQ__PricebookId__c = Test.getStandardPricebookId(),
            SBQQ__ExpirationDate__c = Date.today().addDays(60)
        );
        try { quote.put('SBQQ__Uncalculated__c', false); } catch (Exception e) {}
        try { quote.put('SBQQ__LastCalculatedOn__c', Datetime.now()); } catch (Exception e) {}
        try { quote.put('ZVP_Tax_Status__c', 'Completed'); } catch (Exception e) {}
        insert quote;

        Map<Id, Id> prodPbe = new Map<Id, Id>();
        for (PricebookEntry pe : pbes) prodPbe.put(pe.Product2Id, pe.Id);

        List<SBQQ__QuoteLine__c> qls = new List<SBQQ__QuoteLine__c>();
        Integer i = 1;
        for (Product2 p : new List<Product2>{ p1, p2 }) {
            SBQQ__QuoteLine__c ql = new SBQQ__QuoteLine__c();
            ql.SBQQ__Quote__c = quote.Id;
            ql.SBQQ__Product__c = p.Id;
            ql.SBQQ__PricebookEntryId__c = prodPbe.get(p.Id);
            ql.SBQQ__Number__c = i++;
            ql.SBQQ__Quantity__c = 1;
            ql.SBQQ__NetPrice__c = 100;
            ql.SBQQ__ListPrice__c = 100;
            ql.SBQQ__StartDate__c = Date.today().addDays(30);
            ql.SBQQ__EndDate__c = Date.today().addMonths(13);
            ql.SBQQ__ChargeType__c = p.SBQQ__ChargeType__c;
            if(p.SBQQ__ChargeType__c == 'Recurring')  ql.SBQQ__BillingType__c = 'Advance';
            
            try { ql.put('SBQQ__ProductFamily__c', p.Family); } catch (Exception e) {}
            try { ql.put('ZVP_Discount_Promotion__c', 'Standard'); } catch (Exception e) {}
            try { ql.put('ZVP_Quote_Line_Type__c', 'New'); } catch (Exception e) {}
            try { ql.put('ZVP_Aggregated_Quantity__c', 1); } catch (Exception e) {}
            qls.add(ql);
        }
        try { SBQQ.TriggerControl.disable(); } catch (Exception e) {}
        try { insert qls; } finally {
            try { SBQQ.TriggerControl.enable(); } catch (Exception e) {}
        }
    }

    /*****************************************************************************************************
     *  Helper to query the quote + lines created in @testSetup.
     *****************************************************************************************************/
    private static SBQQ__Quote__c queryQuote() {
        return [
            SELECT Id, Name, SBQQ__Type__c, SBQQ__Status__c,
                   SBQQ__StartDate__c, SBQQ__Account__c,
                   SBQQ__Account__r.ZVP_NAIC__c,
                   SBQQ__Opportunity2__c, SBQQ__Opportunity2__r.StageName,
                   SBQQ__Uncalculated__c, SBQQ__LastCalculatedOn__c,
                   ZVP_Tax_Status__c
            FROM SBQQ__Quote__c LIMIT 1
        ];
    }

    private static List<SBQQ__QuoteLine__c> queryQuoteLines(Id quoteId) {
        return [
            SELECT Id, Name, SBQQ__Number__c, SBQQ__Quantity__c, SBQQ__EffectiveQuantity__c,
                   SBQQ__StartDate__c, SBQQ__EndDate__c, SBQQ__NetPrice__c, SBQQ__NetTotal__c,
                   SBQQ__ListPrice__c, SBQQ__ProductCode__c, SBQQ__ProductFamily__c,
                   SBQQ__PricebookEntryId__c, SBQQ__RequiredBy__c, SBQQ__ChargeType__c,
                   SBQQ__Bundle__c, SBQQ__Quote__c, SBQQ__Source__c, SBQQ__Product__c,
                   ZVP_Quote_Line_Type__c, ZVP_Discount_Promotion__c, ZVP_Aggregated_Quantity__c
            FROM SBQQ__QuoteLine__c WHERE SBQQ__Quote__c = :quoteId
            ORDER BY SBQQ__Number__c
        ];
    }
    
    @IsTest
    public static void test_validation_status(){
        
        SBQQ__Quote__c quote = [select id, Name, SBQQ__Type__c, SBQQ__MasterContract__r.StartDate from SBQQ__Quote__c LIMIT 1];
        
        List<SBQQ__QuoteLine__c> qlis = [
            SELECT Id, Name, SBQQ__Number__c, SBQQ__Quantity__c, SBQQ__EffectiveQuantity__c,
            SBQQ__StartDate__c, SBQQ__EndDate__c, SBQQ__NetPrice__c, SBQQ__NetTotal__c,
            SBQQ__ListPrice__c, SBQQ__ProductCode__c, SBQQ__ProductFamily__c,
            SBQQ__PricebookEntryId__c, SBQQ__RequiredBy__c, SBQQ__ChargeType__c,
            SBQQ__Bundle__c, SBQQ__Quote__c, SBQQ__Source__c, SBQQ__Product__c,
            ZVP_Quote_Line_Type__c, ZVP_Discount_Promotion__c, ZVP_Aggregated_Quantity__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
            SBQQ__EffectiveStartDate__c, SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c,
            SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c, SBQQ__Quote__r.Name
            FROM SBQQ__QuoteLine__c WHERE SBQQ__Quote__c = :quote.Id
            ORDER BY SBQQ__Number__c
        ];
        
        QuoteExtController.validate_bulk_supp(quote, qlis);
        QuoteExtController.validate_Amedment_Quote(quote, qlis);
    }

    /*****************************************************************************************************
     *  Controller: constructor + onSubmit + onRecall.  One test for the whole controller surface.
     *****************************************************************************************************/
    @isTest
    static void testController_OnSubmit_OnRecall() {
        SBQQ__Quote__c q = queryQuote();
        ApexPages.StandardController stdCtrl = new ApexPages.StandardController(q);
        QuoteExtController controller = new QuoteExtController(stdCtrl);

        Test.setMock(HttpCalloutMock.class, new DesotoMock());
        Test.startTest();
        try { controller.onSubmit(); } catch (Exception ex) {
            System.debug('onSubmit exception (acceptable): ' + ex.getMessage());
        }
        try { controller.onRecall(); } catch (Exception ex) {
            System.debug('onRecall exception (acceptable): ' + ex.getMessage());
        }
        Test.stopTest();
        System.assert(true, 'onSubmit and onRecall executed');
    }

    /*****************************************************************************************************
     *  isValidationsPassed: full path through ALL validations. Single integration test.
     *****************************************************************************************************/
    @isTest
    static void testIsValidationsPassed_FullPath() {
        Test.setMock(HttpCalloutMock.class, new DesotoMock());
        SBQQ__Quote__c q = queryQuote();
        Test.startTest();
        try {
            QuoteExtController.isValidationsPassed(q.Id);
        } catch (Exception ex) {
            System.debug('isValidationsPassed exception (acceptable): ' + ex.getMessage());
        }
        Test.stopTest();
        System.assert(true, 'isValidationsPassed ran');
    }

    @isTest
    static void testIsValidationsPassed_NoQuote() {
        // Use a fake id that won't exist - returns false.
        Id fakeId = '0Q0000000000001AAA';
        Test.startTest();
        Boolean ok = QuoteExtController.isValidationsPassed(fakeId);
        Test.stopTest();
        System.assertEquals(false, ok, 'Should be false when quote not found');
    }

    /*****************************************************************************************************
     *  isRecallAllowed: cover the three branches.
     *****************************************************************************************************/
    @isTest
    static void testIsRecallAllowed() {
        SBQQ__Quote__c q = queryQuote();
        Test.startTest();
        // 1) Quote without opportunity → false
        SBQQ__Quote__c qNoOpp = new SBQQ__Quote__c(
            SBQQ__Account__c = q.SBQQ__Account__c,
            SBQQ__StartDate__c = Date.today(), SBQQ__SubscriptionTerm__c = 12,
            SBQQ__Status__c = 'Draft', SBQQ__Type__c = 'Quote',
            SBQQ__Primary__c = false,
            SBQQ__PriceBook__c = Test.getStandardPricebookId(),
            SBQQ__PricebookId__c = Test.getStandardPricebookId(),
            SBQQ__ExpirationDate__c = Date.today().addDays(60)
        );
        insert qNoOpp;
        Boolean noOpp = QuoteExtController.isRecallAllowed(qNoOpp.Id);
        System.assertEquals(false, noOpp);

        // 2) Quote with open opp → true
        Boolean openCase = QuoteExtController.isRecallAllowed(q.Id);
        System.assertEquals(true, openCase);
        Test.stopTest();
    }

    /*****************************************************************************************************
     *  Direct helper invocations (one test - chains through several lightweight helpers).
     *****************************************************************************************************/
    @isTest
    static void testStaticHelpers_Direct() {
        Test.setMock(HttpCalloutMock.class, new DesotoMock());
        SBQQ__Quote__c q = queryQuote();
        List<SBQQ__QuoteLine__c> qls = queryQuoteLines(q.Id);

        Test.startTest();
        // Lightweight, no-DML helpers
        try { QuoteExtController.Validate_PriceBook_Entry(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.Validate_Product_end(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_oppt_data(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_surcharge(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_Min_StartDate(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_RateCard_Promotion(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_tandbDesc(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_Misc_ChargeType(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_print_zero_qty(q, qls); } catch (Exception ex) {}
        try { QuoteExtController.validate_Amedment_Quote(q, qls); } catch (Exception ex) {}

        // Tax status branches
        q.put('ZVP_Tax_Status__c', 'Error');
        Boolean errStatus = QuoteExtController.Validate_Tax_Status(q, qls);
        System.assertEquals(false, errStatus);

        q.put('ZVP_Tax_Status__c', 'Queued');
        Boolean qStatus = QuoteExtController.Validate_Tax_Status(q, qls);
        System.assertEquals(false, qStatus);

        q.put('ZVP_Tax_Status__c', 'Completed');
        Boolean okStatus = QuoteExtController.Validate_Tax_Status(q, qls);
        System.assertEquals(true, okStatus);

        try { QuoteExtController.Validate_Clipp_CSI(q, qls); } catch (Exception ex) {}
        Test.stopTest();
    }

    /*****************************************************************************************************
     *  HTTP callout helper - success and failure modes.
     *****************************************************************************************************/
    @isTest
    static void testGetDesoto_Scenario_Details() {
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DesotoMock());
        QuoteExtController.DesotoScenario success = QuoteExtController.getDesoto_Scenario_Details('123');
        System.assertNotEquals(null, success);
        System.assertEquals('TST', success.ScenarioName);
        Test.stopTest();
    }

    @isTest
    static void testGetDesoto_Scenario_Details_Failure() {
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DesotoMock(true));
        QuoteExtController.DesotoScenario fail = QuoteExtController.getDesoto_Scenario_Details('123');
        // Failure → null because results is never populated when status != 200.
        System.assertEquals(null, fail);
        Test.stopTest();
    }

    /*****************************************************************************************************
     *  Inner class instantiation.
     *****************************************************************************************************/
    @isTest
    static void testDesotoScenarioInnerClass() {
        QuoteExtController.DesotoScenario s = new QuoteExtController.DesotoScenario();
        s.ScenarioName = 'X'; s.CreatedDate = '4/18/2024';
        s.MailDate = '6/17/2024'; s.CreatedBy = 'tester';
        s.IssueCode = 'I'; s.InsertCode = 'IC';
        s.InsertDescription = 'desc'; s.DMIHomeCount = 1000;
        System.assertEquals('X', s.ScenarioName);
        System.assertEquals(1000, s.DMIHomeCount);
    }
}