@isTest
private class BatchAutoAdRequestCaseforContractsTest {

    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        testData.SetBillToContact();

        CPQ_TestUtils.createChargentOrder(
            testData.account,
            testData.chargentGateway,
            testData.contact
        );

        testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        List<PricebookEntry> pbes = [
            SELECT Id, ZVP_Auto_Ad_Request_Case__c
            FROM PricebookEntry
            WHERE ProductCode = 'CP44'
        ];
        for (PricebookEntry pbe : pbes) {
            pbe.ZVP_Auto_Ad_Request_Case__c = true;
        }
        if (!pbes.isEmpty()) {
            update pbes;
        }

        // Push QuoteLine start dates into the future so the resulting
        // Subscriptions satisfy the batch filter SBQQ__StartDate__c > TODAY.
        // SBQQ__Subscription__c.SBQQ__StartDate__c is calculated, so it must
        // come from the source QuoteLine.
        List<SBQQ__QuoteLine__c> qls = [SELECT Id, SBQQ__StartDate__c FROM SBQQ__QuoteLine__c];
        Date futureStart = Date.today().addDays(30);
        for (SBQQ__QuoteLine__c ql : qls) {
            ql.SBQQ__StartDate__c = futureStart;
        }
        if (!qls.isEmpty()) {
            update qls;
        }

        // Wrap order creation + activation + contracting in startTest/stopTest:
        // - resets governor limits so the cascading flows have room
        // - flushes SBQQ's contract-creation queueable so Contracts + Subscriptions
        //   actually exist by the time tests run.
        Test.startTest();

        testData.manuallyCreateOrder();

        // Push Order EndDate far enough out so OrderItem auto-recalculated
        // EndDate (ServiceDate + SubscriptionTerm) stays within the Order range.
        // Update the in-memory testData.order so activateOrder() doesn't
        // overwrite the EndDate during its own update.
        testData.order.EndDate = futureStart.addYears(2);
        update testData.order;

        // SBQQ derives Subscription.SBQQ__StartDate__c from OrderItem dates
        // after the Order exists. Push OrderItem ServiceDate forward so the
        // contracted Subscriptions satisfy the batch filter
        // SBQQ__StartDate__c > TODAY.
        List<OrderItem> ois = [SELECT Id, ServiceDate FROM OrderItem];
        for (OrderItem oi : ois) {
            oi.ServiceDate = futureStart;
        }
        if (!ois.isEmpty()) {
            update ois;
        }

        testData.activateOrder();

        // Force contract creation (false → true toggle mirrors the project's
        // working pattern in bkgjob_Contract_PostalRate_Increase_Test).
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

        Test.stopTest();
    }

    @IsTest
    static void testBatchDefaultConstructorCreatesAdRequestCases() {
        prepareContractAndSubscriptionData();

        Test.startTest();
        Database.executeBatch(new BatchAutoAdRequestCaseforContracts(), 1);
        Test.stopTest();

        assertAdRequestCasesCreated();
    }

    @IsTest
    static void testBatchContractNumberConstructorCreatesAdRequestCases() {
        prepareContractAndSubscriptionData();

        List<Contract> contracts = [
            SELECT Id, ContractNumber FROM Contract LIMIT 1
        ];
        System.assert(!contracts.isEmpty(),
            'Setup should have produced a contract.');

        Test.startTest();
        Database.executeBatch(
            new BatchAutoAdRequestCaseforContracts(contracts[0].ContractNumber, null),
            1
        );
        Test.stopTest();

        assertAdRequestCasesCreated();
    }

    @IsTest
    static void testBatchFranchiseNumberConstructorCreatesAdRequestCases() {
        prepareContractAndSubscriptionData();

        Account fran = [
            SELECT Id, AccountNumber
            FROM Account
            WHERE Type = 'Franchise'
            LIMIT 1
        ];
        fran.AccountNumber = '0000003271';
        update fran;

        Test.startTest();
        Database.executeBatch(
            new BatchAutoAdRequestCaseforContracts(null, fran.AccountNumber),
            1
        );
        Test.stopTest();

        assertAdRequestCasesCreated();
    }

    @IsTest
    static void testCreateAdReqCasesStaticMethod() {
        prepareContractAndSubscriptionData();

        List<SBQQ__Subscription__c> subs = getEligibleSubscriptions();
        System.assert(!subs.isEmpty(),
            'Test data should produce at least one eligible subscription.');

        Test.startTest();
        BatchAutoAdRequestCaseforContracts.createAdReqCases(subs);
        Test.stopTest();

        assertAdRequestCasesCreated();
    }

    @IsTest
    static void testBatchWithNoMatchingContractDoesNothing() {
        prepareContractAndSubscriptionData();

        Integer casesBefore = [
            SELECT COUNT() FROM Case WHERE Type = 'Artwork - Ad Request'
        ];

        Test.startTest();
        Database.executeBatch(
            new BatchAutoAdRequestCaseforContracts('NO_MATCH_CONTRACT', null),
            1
        );
        Test.stopTest();

        Integer casesAfter = [
            SELECT COUNT() FROM Case WHERE Type = 'Artwork - Ad Request'
        ];
        System.assertEquals(casesBefore, casesAfter,
            'No ad request cases should be created when contract number does not match.');
    }

    // ---------- helpers ----------

    private static void prepareContractAndSubscriptionData() {
        List<Account> frans = [
            SELECT Id, AccountNumber, ZVP_External_Id__c
            FROM Account
            WHERE Type = 'Franchise'
            LIMIT 1
        ];
        if (!frans.isEmpty()) {
            frans[0].AccountNumber = '0000003271';
            update frans[0];
        }

        List<Order> orders = [
            SELECT Id, SBQQ__Contracted__c FROM Order LIMIT 1
        ];
        if (!orders.isEmpty() && !orders[0].SBQQ__Contracted__c) {
            orders[0].SBQQ__Contracted__c = true;
            update orders[0];
        }

        List<ZVP_Sales_Line_Header__c> slhs = [
            SELECT Id FROM ZVP_Sales_Line_Header__c LIMIT 1
        ];
        if (slhs.isEmpty()) {
            return;
        }

        // Create a Distribution Version on the SLH so the batch's child-case
        // creation loop (fill_CaseFields per DV) gets exercised. Only insert
        // if one isn't already present from a prior call.
        Integer existingDvCount = [
            SELECT COUNT() FROM ZVP_Distribution_Version__c
            WHERE ZVP_Sales_Line_Header__c = :slhs[0].Id
            AND ZVP_Ad_Request__c = NULL
            AND ZVP_Pending_Add__c = false
            AND ZVP_Pending_Delete__c = false
        ];
        if (existingDvCount == 0) {
            insert new ZVP_Distribution_Version__c(
                ZVP_Sales_Line_Header__c = slhs[0].Id,
                ZVP_Short_Name__c = 'Test DV',
                ZVP_Pending_Add__c = false,
                ZVP_Pending_Delete__c = false
            );
        }

        List<SBQQ__Subscription__c> subs = [
            SELECT Id, ZVP_Sales_Line_Header__c, ZVP_Ad_Request__c
            FROM SBQQ__Subscription__c
        ];
        for (SBQQ__Subscription__c sub : subs) {
            sub.ZVP_Sales_Line_Header__c = slhs[0].Id;
            sub.ZVP_Ad_Request__c = null;
        }
        if (!subs.isEmpty()) {
            update subs;
        }
    }

    private static List<SBQQ__Subscription__c> getEligibleSubscriptions() {
        return [
            SELECT Id, Name, SBQQ__StartDate__c, ZVP_Sales_Line_Header__c,
                   SBQQ__Product__r.ProductCode,
                   SBQQ__Contract__r.Account.Owner.IsActive,
                   SBQQ__Contract__r.Account.OwnerId,
                   SBQQ__Contract__r.AccountId,
                   SBQQ__Contract__r.ContractNumber,
                   ZVP_Ad_Request__c, ZVP_Ad_Request__r.ZVP_Record_Type__c,
                   SBQQ__OrderProduct__c,
                   SBQQ__OrderProduct__r.ZVP_Ad_Request__c,
                   SBQQ__OrderProduct__r.SBQQ__QuoteLine__c,
                   SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Ad_Request__c,
                   SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c,
                   SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Discount_Promotion__c,
                   SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Ad_Req_Material_Code__c,
                   SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Product_Display__c
            FROM SBQQ__Subscription__c
            WHERE SBQQ__Product__c IN (
                SELECT Product2Id FROM PricebookEntry
                WHERE ZVP_Auto_Ad_Request_Case__c = TRUE
            )
            AND SBQQ__StartDate__c > TODAY
            AND SBQQ__TerminatedDate__c = NULL
            AND SBQQ__RevisedSubscription__c = NULL
            AND ZVP_Ad_Request__c = NULL
        ];
    }

    private static void assertAdRequestCasesCreated() {
        List<Case> parentCases = [
            SELECT Id, Subject, Type
            FROM Case
            WHERE Type = 'Artwork - Ad Request'
            AND Subject LIKE 'Ads Parent%'
            AND ParentId = NULL
        ];
        System.assert(!parentCases.isEmpty(),
            'Batch should create at least one parent Ad Request case with subject starting with "Ads Parent".');

        Set<Id> parentIds = (new Map<Id, Case>(parentCases)).keySet();

        List<Case> childCases = [
            SELECT Id, Status
            FROM Case
            WHERE Type = 'Artwork - Ad Request'
            AND ParentId IN :parentIds
        ];
        for (Case c : childCases) {
            System.assertEquals('Pending Rep Action', c.Status,
                'Child ad request case should be Pending Rep Action.');
        }

        List<SBQQ__Subscription__c> updatedSubs = [
            SELECT Id, ZVP_Ad_Request__c
            FROM SBQQ__Subscription__c
            WHERE ZVP_Ad_Request__c IN :parentIds
        ];
        System.assert(!updatedSubs.isEmpty(),
            'Subscriptions should be linked to parent ad request cases.');
    }
}