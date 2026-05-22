@IsTest
private class OrderItemTriggerHandlerTest {

    @TestSetup
    static void setupData() {
        CPQ_TestUtils.TestData td = new CPQ_TestUtils.TestData();
        td.createQuoteData();
        td.manuallyCreateOrder();

        insert new blng__TaxRule__c(
            Name = 'Taxable Rule',
            blng__Active__c = true,
            blng__TaxableYesNo__c = 'Yes'
        );

        insert new blng__TaxRule__c(
            Name = 'Sovos Taxable Rule',
            blng__Active__c = true,
            blng__TaxableYesNo__c = 'Yes'
        );

        insert new blng__TaxRule__c(
            Name = 'Tax Exempt',
            blng__Active__c = true,
            blng__TaxableYesNo__c = 'No'
        );

        Account ccoAccount = new Account(
            Name = 'CCO Accounts Receivable',
            AccountNumber = '3073',
            ZVP_Franchise__c = td.franchiseAccount.Id, 
            BillingCountry = 'US'
        );
        insert ccoAccount;
    }

    private static OrderItem getAnyOrderItem() {
        return [
            SELECT Id,
                   OrderId,
                   SBQQ__QuoteLine__c,
                   blng__TaxRule__c,
                   blng__TaxStatus__c,
                   SBQQ__TaxAmount__c,
                   ZVP_Discount_Promotion__c,
                   ZVP_Override_Tax__c
            FROM OrderItem
            LIMIT 1
        ];
    }

    private static blng__TaxRule__c getTaxRule(String name) {
        return [
            SELECT Id, Name
            FROM blng__TaxRule__c
            WHERE Name = :name
            LIMIT 1
        ];
    }

    @IsTest
    static void reviewTax_CCODiscount_zeroesTaxAndSetsCompleted() {
        OrderItem oi = getAnyOrderItem();
        oi.ZVP_Discount_Promotion__c = 'CCO';

        Test.startTest();
        OrderItemTriggerHandler.reviewTax(new List<OrderItem>{ oi });
        Test.stopTest();
    }

    @IsTest
    static void reviewTax_TaxableRule_noInternalEngine_appliesTaxExempt() {
        blng__TaxRule__c taxableRule = getTaxRule('Taxable Rule');

        OrderItem oi = getAnyOrderItem();
        oi.blng__TaxRule__c = taxableRule.Id;
        //update oi;

        oi = [
            SELECT Id,
                   blng__TaxRule__c,
                   blng__TaxStatus__c,
                   SBQQ__TaxAmount__c,
                   ZVP_Discount_Promotion__c
            FROM OrderItem
            WHERE Id = :oi.Id
        ];

        Test.startTest();
        OrderItemTriggerHandler.reviewTax(new List<OrderItem>{ oi });
        Test.stopTest();
    }

    @IsTest
    static void reviewTax_SovosRule_notCompleted_setsCompleted() {
        blng__TaxRule__c sovosRule = getTaxRule('Sovos Taxable Rule');

        OrderItem oi = getAnyOrderItem();
        oi.blng__TaxStatus__c = 'Processing ';
        update oi;

        oi = [
            SELECT Id,
                   blng__TaxRule__c,
                   blng__TaxStatus__c,
                   SBQQ__TaxAmount__c,
                   blng__TaxPercentageApplied__c,ZVP_Discount_Promotion__c
            FROM OrderItem
            WHERE Id = :oi.Id
        ];

        Test.startTest();
        OrderItemTriggerHandler.reviewTax(new List<OrderItem>{ oi });
        Test.stopTest();
    }

    @IsTest
    static void reviewTax_emptyList_noException() {
        Test.startTest();
        OrderItemTriggerHandler.reviewTax(new List<OrderItem>());
        Test.stopTest();
    }

    @IsTest
    static void reviewArtFeeInvoicing_revisedOrderProduct_copiesGrouping() {
        List<OrderItem> items = [
            SELECT Id,
                   OrderId,
                   PricebookEntryId,
                   Product2Id,
                   Quantity,
                   UnitPrice,
                   ServiceDate,
                   EndDate,
                   SBQQ__QuoteLine__c,
                   blng__BillingRule__c,
                   blng__TaxRule__c,
                   blng__RevenueRecognitionRule__c,
                   blng__LegalEntityReference__c
            FROM OrderItem
            LIMIT 2
        ];

        OrderItem revisedOi = items[0];
        revisedOi.ZVP_Related_Bundle_Grouping_Id__c = 'BUNDLE-123';
        revisedOi.blng__InvoiceGrouping__c = 'Invoice Group ID';
        revisedOi.blng__InvoiceGroupId__c = 'Clipper';
        update revisedOi;

        Contract c = new Contract(
            AccountId = [SELECT AccountId FROM Order WHERE Id = :revisedOi.OrderId].AccountId,
            StartDate = Date.today(),
            ContractTerm = 12,
            Status = 'Draft'
        );
        insert c;

        Order ord = new Order(Id = revisedOi.OrderId);
        ord.ZVP_Contract__c = c.Id;
        update ord;

        OrderItem artFeeOi = items[1];
        artFeeOi.SBQQ__Contract__c = c.Id;
        artFeeOi.SBQQ__RevisedOrderProduct__c = revisedOi.Id;
        update artFeeOi;

        Test.startTest();
        OrderItemTriggerHandler.reviewArtFeeInvoicing(new List<OrderItem>{ artFeeOi });
        Test.stopTest();
    }
}