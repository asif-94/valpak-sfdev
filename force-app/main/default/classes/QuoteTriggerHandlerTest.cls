@isTest
public class QuoteTriggerHandlerTest {
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        Test.startTest();

        testData.createQuoteData(); 
      //  testData.createChargentData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        Test.stopTest();
    }
    
    @IsTest
    public static void testChargentOrderCreation() {

        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        List<PricebookEntry> pbe = [Select id, Name, ZVP_Auto_Ad_Request_Case__c
                        from PricebookEntry 
                        where ProductCode = 'CP44' ];
        for (PricebookEntry p: pbe) {
            p.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbe;

        //opportunity.StageName = 'Closed Won';
        quote.SBQQ__Status__c = 'Accepted';

        update quote;
        update opportunity;

        Test.startTest();

        ChargentBase__Gateway__c activeCCgateway = [SELECT Id, ChargentBase__Active__c FROM ChargentBase__Gateway__c];
        List<SBQQ__QuoteLine__c> quoteLines = [SELECT Id, SBQQ__Quantity__c FROM SBQQ__QuoteLine__c];


        List<ChargentOrders__ChargentOrder__c> orders = [SELECT Id, ChargentOrders__Gateway__c, ChargentOrders__Charge_Amount__c, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c];

        System.assert(orders.size() == 1, 'order failed to create on quote acceptance'); //asert the order is created
        System.assertEquals( orders[0].ChargentOrders__Account__c, quote.SBQQ__Account__c);
        System.assertEquals(activeCCgateway.Id, orders[0].ChargentOrders__Gateway__c);
        //System.assertEquals(5.00, orders[0].ChargentOrders__Charge_Amount__c);

        Test.stopTest();
    }

    @isTest
    public static void testdelQL() {
        

        Test.startTest();
        SBQQ__QuoteLine__c quoteLine = [
                SELECT
                        Id,Name from SBQQ__QuoteLine__c
                        where ZVP_Sales_Line_Header__c <> null 
                        limit 1];
        delete quoteLine;
        Test.stopTest();
    }
    @isTest
    public static void testdelQLAll() {
        
        List<SBQQ__QuoteLine__c> quoteLines = [SELECT Id,Name from SBQQ__QuoteLine__c  ];
        try {
             delete quoteLines;
        } catch (Exception e) {
            
        }
       
    }
    @isTest
    public static void testZeroQL() {
        List<SBQQ__QuoteLine__c> lstQl = [  SELECT
                        Id,Name from SBQQ__QuoteLine__c
                    limit 10];
        for (SBQQ__QuoteLine__c ql: lstQl )
            ql.SBQQ__Quantity__c = 0;

        update lstQl;
    }
        @isTest
    public static void testUpdateOrder() {

        QuoteTriggerHandler qth = new QuoteTriggerHandler();

        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];

        //opportunity.StageName = 'Closed Won';
        quote.SBQQ__Status__c = 'Accepted';

        update quote;
        update opportunity;

        Test.startTest();

        List<ChargentOrders__ChargentOrder__c> orderList = [
            SELECT Id, ChargentOrders__Account__c, ChargentOrders__Gateway__c, ZVP_Payment_Collection_Type__c  //rich update missing value here
            FROM ChargentOrders__ChargentOrder__c
            WHERE ZVP_Primary__c = true
            AND ChargentOrders__Account__c = :quote.SBQQ__Account__c
        ];

        Map<String, List<SObject>> chargentOrderByAcctId = CPQ_Utils.getMapWithListFromSObjectListPropAny(orderList, 'ChargentOrders__Account__c');
        Map<Id, List<ChargentOrders__ChargentOrder__c>> chargentOrdersByAccountId = new Map<Id, List<ChargentOrders__ChargentOrder__c>>();
        for(String key : chargentOrderByAcctId.keySet()) {
            chargentOrdersByAccountId.put(key, (List<ChargentOrders__ChargentOrder__c>) chargentOrderByAcctId.get(key));
        }


        SBQQ__QuoteLine__c quoteLine = [
            SELECT
                Id,
                SBQQ__BillingType__c,
                SBQQ__BillingFrequency__c,
                SBQQ__ChargeType__c,
                SBQQ__CustomerPrice__c,
                SBQQ__DefaultSubscriptionTerm__c,
                SBQQ__Description__c,
                SBQQ__EndDate__c,
                SBQQ__ListPrice__c,
                SBQQ__NetPrice__c,
                SBQQ__Number__c,
                SBQQ__OptionLevel__c,
                SBQQ__OptionType__c,
                SBQQ__OriginalPrice__c,
                SBQQ__PackageTotal__c,
                SBQQ__PartnerPrice__c,
                SBQQ__PriceEditable__c,
                SBQQ__PricebookEntryId__c,
                SBQQ__PricingMethod__c,
                SBQQ__ProductOption__c,
                SBQQ__Product__c,
                SBQQ__ProrateMultiplier__c,
                SBQQ__ProratedListPrice__c,
                SBQQ__ProratedPrice__c,
                SBQQ__Quantity__c,
                SBQQ__Quote__c,
                SBQQ__RegularPrice__c,
                SBQQ__RequiredBy__c,
                SBQQ__SpecialPrice__c,
                SBQQ__StartDate__c,
                SBQQ__SubscriptionBase__c,
                SBQQ__SubscriptionScope__c,
                SBQQ__SubscriptionTerm__c,
                SBQQ__UpliftAmount__c,
                SBQQ__Uplift__c,
                ZVP_Aggregate_Quantity__c,
                ZVP_Aggregated_Quantity__c,

                ZVP_Call_Tracking_Type__c,
                ZVP_Discount_Promotion__c,
                ZVP_Distribution_Type__c,
                ZVP_Do_Not_Fire__c,
                ZVP_Has_NTA_Update__c,

                ZVP_Print_Dist_Qty__c,
                ZVP_Quantity_Increments__c,
                ZVP_Rate_Card_Price__c,
                ZVP_Estimated_Tax__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__RequiredBy__c = null
            LIMIT 1
        ];
        SBQQ__QuoteLine__c newQuoteLine = quoteLine.clone();
        newQuoteLine.SBQQ__ComponentTotal__c = 1000;
        newQuoteLine.SBQQ__NetPrice__c = 0;
        newQuoteLine.SBQQ__Number__c += 1;
        newQuoteLine.SBQQ__Source__c = quoteLine.id;
        QuoteTriggerHandler.bypass(qth.getHandlerName());

        insert newQuoteLine;

         
        qth.accountById = new Map<Id, Account>([SELECT Id, ZVP_Franchise__c,
                    (SELECT Credit_Card__c, ChargentBase__Active__c, Is_Primary__c
                        FROM Gateways__r)
                FROM Account
                WHERE Id = :quote.SBQQ__Account__c]);
        qth.chargentOrdersByAccountId = chargentOrdersByAccountId;
        qth.quoteLinesByQuote = new Map<Id, List<SBQQ__QuoteLine__c>>{
            newQuoteLine.SBQQ__Quote__c => new List<SBQQ__QuoteLine__c>{newQuoteLine}
        };
        qth.updateOrder(quote);

        List<ChargentOrders__ChargentOrder__c> orders = [SELECT Id, ChargentOrders__Gateway__c, ChargentOrders__Charge_Amount__c, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c];


        Test.stopTest();
    }
    @isTest
    public static void testPostAmendment() {


        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        Set<Id> ids = new Set<Id>();
        ids.add(quote.id);
        test.startTest();
            QuoteLineTriggerHandler.PostAmendtmentProcess(ids);
        test.stopTest();

    }

    @isTest
    public static void testPostRenewal() {

        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        Set<Id> ids = new Set<Id>();
        List<SBQQ__QuoteLine__c> qls = [SELECT Id,SBQQ__Number__c, Name, ZVP_Distribution_Type__c,SBQQ__ProductCode__c,
        SBQQ__ProductFamily__c, ZVP_Sales_Line_Header__c,
        SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,SBQQ__EffectiveStartDate__c,
        SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
        SBQQ__RequiredBy__r.SBQQ__StartDate__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c,
        ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,
        SBQQ__RenewedSubscription__c, SBQQ__RequiredBy__r.SBQQ__RenewedSubscription__c,
        SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RenewedSubscription__c,
        SBQQ__RenewedAsset__c  , SBQQ__RenewedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c,
        SBQQ__RenewedAsset__r.SBQQ__RequiredBySubscription__c ,
        ZVP_Franchise_Id__c, ZVP_Account_Name__c, 
        ZVP_Line_Needs_Sales_Line_Header__c ,
        SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c,
        SBQQ__Product__r.SBQQ__SubscriptionType__c , SBQQ__Product__r.SBQQ__ChargeType__c, 
        SBQQ__Product__r.SBQQ__SubscriptionPricing__c
    FROM SBQQ__QuoteLine__c
    WHERE SBQQ__Quote__c IN :ids
    order by SBQQ__Number__c];
        ids.add(quote.id);
        test.startTest();
            QuoteLineTriggerHandler.PostRenewedProcess(ids);
            QuoteLineTriggerHandler.CopyForwardDistributionOnRenewal(qls);
            for (SBQQ__QuoteLine__c ql: qls ){
                ql.ZVP_Sales_Line_Header__c = null;
            }
            QuoteLineTriggerHandler.createNewSLHforQL(qls);
            
        test.stopTest();
    
    }
    @isTest
    public static void testbulkSupp() {


        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        List<SBQQ__QuoteLine__c> lstQuoteLines = [select Id, Name , SBQQ__Quantity__c from SBQQ__QuoteLine__c];
        for ( SBQQ__QuoteLine__c ql: lstQuoteLines){
            ql.SBQQ__Quantity__c += 1;
        }
        test.startTest();
            update lstQuoteLines;
        test.stopTest();
        
    }

    @isTest
    public static void testSurcharge() {
            
        List<SBQQ__Quote__c> renewedQuotes = [ select id, Name, ZVP_Post_Process_Progress__c,
                ZVP_Run_Calculator_Now__c,SBQQ__Status__c,
                SBQQ__PriceBook__c,
                SBQQ__Account__r.ZVP_Franchise__c
                from SBQQ__Quote__c
                ];
            delete [ select id FROM SBQQ__QuoteLine__c
                    where SBQQ__ProductCode__c = 'Surcharge'];

            List<SBQQ__QuoteLine__c> renewedQuoteLines = [
            SELECT Id,SBQQ__Number__c, Name, ZVP_Distribution_Type__c,SBQQ__ProductCode__c,
            SBQQ__ProductFamily__c, ZVP_Sales_Line_Header__c,
            SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,SBQQ__EffectiveStartDate__c,
            SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
            SBQQ__RequiredBy__r.SBQQ__StartDate__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c,
            ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,
            SBQQ__RenewedSubscription__c, SBQQ__RenewedAsset__c  , ZVP_Franchise_Id__c, ZVP_Account_Name__c, 
            ZVP_Line_Needs_Sales_Line_Header__c ,
            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c
            FROM SBQQ__QuoteLine__c
            
            order by SBQQ__Number__c
            ];

            for (SBQQ__QuoteLine__c ql: renewedQuoteLines ){
                ql.SBQQ__StartDate__c = date.newInstance(2022, 1, 20);
            }
            Update renewedQuoteLines;
            test.startTest();
                
                List<SBQQ__QuoteLine__c> surchargeQuoteLines = New List<SBQQ__QuoteLine__c> ();
                surchargeQuoteLines = QuoteLineTriggerHandler.add_missProdCode(renewedQuotes[0], renewedQuoteLines, 'Surcharge' );
                system.debug('surchargeQuoteLines:' + JSON.serialize( surchargeQuoteLines));
            test.stopTest();
    }

    @isTest
    public static void test_Add_Surcharges() {
       
        Test.startTest();
        List<SBQQ__Quote__c> lstQuotes = [ select id, Name, ZVP_Post_Process_Progress__c,
                ZVP_Run_Calculator_Now__c,SBQQ__Status__c,
                SBQQ__PriceBook__c,
                SBQQ__Account__r.ZVP_Franchise__c
                from SBQQ__Quote__c
                ];
        delete [ select id FROM SBQQ__QuoteLine__c
                    where SBQQ__ProductCode__c = 'Surcharge'];
        for ( SBQQ__Quote__c qt: lstQuotes){
            qt.ZVP_Add_Surcharges__c = true;
        }
        update lstQuotes;
        Test.stopTest();
    }


    @isTest
    public static void testProcessHandling() {
            
        List<SBQQ__Quote__c> renewedQuotes = [ select id, Name, ZVP_Post_Process_Progress__c,
                ZVP_Run_Calculator_Now__c,SBQQ__Status__c,
                SBQQ__PriceBook__c,
                SBQQ__Account__r.ZVP_Franchise__c
                from SBQQ__Quote__c
                ];
            delete [ select id FROM SBQQ__QuoteLine__c
                    where SBQQ__ProductCode__c = 'Processing_Handling_Fee'];

            Product2 phf = new Product2(
                Name = 'Processing and Handling Fee',
                Description = 'Processing and Handling Fee',
                Family = 'Other',
                IsActive = true,
                ProductCode = 'Processing_Handling_Fee',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetConversion__c = 'One per unit',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Tabs',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'One-time',
                ZVP_Non_Promotional_Price__c = true,
                ZVP_Commissionable__c = true,
                ZVP_Default_Commission_Group__c = '');
        insert phf;
        PricebookEntry testPbEntry = new PricebookEntry();
        testPbEntry.Pricebook2Id = Test.getStandardPricebookId();
        testPbEntry.Product2Id = phf.Id;
        testPbEntry.UnitPrice = 10;
        testPbEntry.IsActive = true;
        insert testPbEntry;

            List<SBQQ__QuoteLine__c> renewedQuoteLines = [
            SELECT Id,SBQQ__Number__c, Name, ZVP_Distribution_Type__c,SBQQ__ProductCode__c,
            SBQQ__ProductFamily__c, ZVP_Sales_Line_Header__c,
            SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,SBQQ__EffectiveStartDate__c,
            SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
            SBQQ__RequiredBy__r.SBQQ__StartDate__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c,
            ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,
            SBQQ__RenewedSubscription__c, SBQQ__RenewedAsset__c  , ZVP_Franchise_Id__c, ZVP_Account_Name__c, 
            ZVP_Line_Needs_Sales_Line_Header__c ,
            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c
            FROM SBQQ__QuoteLine__c
            
            order by SBQQ__Number__c
            ];

            for (SBQQ__QuoteLine__c ql: renewedQuoteLines ){
                ql.SBQQ__StartDate__c = date.newInstance(2022, 1, 20);
            }
            Update renewedQuoteLines;
            test.startTest();
                
                List<SBQQ__QuoteLine__c> surchargeQuoteLines = New List<SBQQ__QuoteLine__c> ();
                surchargeQuoteLines = QuoteLineTriggerHandler.add_missProdCode(renewedQuotes[0], renewedQuoteLines, 'Processing_Handling_Fee' );
                system.debug('surchargeQuoteLines:' + JSON.serialize( surchargeQuoteLines));
            test.stopTest();
    }

    @isTest
    public static void test_bacthDistSum() {
        Test.startTest();
        Set<Id> slhIds = new Set<Id>();
        for (ZVP_Sales_Line_Header__c slh: [Select Id from ZVP_Sales_Line_Header__c]){
            slhIds.add(slh.id);
        }
        Database.executeBatch(new BatchDistSummarytoSLH(slhIds), 1);
        Test.stopTest();

    }
    @isTest
    public static void test_DeleteBulk() {

        List<SBQQ__QuoteLine__c> lstQLs = [ SELECT Id,SBQQ__Number__c, Name, 
            ZVP_Distribution_Type__c,SBQQ__ProductCode__c,
            SBQQ__ProductFamily__c, ZVP_Sales_Line_Header__c,
            SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,SBQQ__EffectiveStartDate__c,
            SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
            SBQQ__RequiredBy__r.SBQQ__StartDate__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c,
            ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,
            SBQQ__RenewedSubscription__c, SBQQ__RenewedAsset__c  , ZVP_Franchise_Id__c, ZVP_Account_Name__c, 
            ZVP_Line_Needs_Sales_Line_Header__c ,
            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c
            FROM SBQQ__QuoteLine__c
            
            order by SBQQ__Number__c
        ];
        for ( SBQQ__QuoteLine__c ql: lstQLs){
            if ( ql.ZVP_Distribution_Type__c == 'Local')
                ql.ZVP_Distribution_Type__c = 'Bulk';
            else 
                ql.ZVP_Distribution_Type__c = 'Supplements';
        }
        update lstQLs;
       

        Test.startTest();
        delete [ select id FROM SBQQ__QuoteLine__c where ZVP_Distribution_Type__c = 'Bulk' ];

        Test.stopTest();
    }
    @isTest
    public static void testApproveQuote() {

        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        
        List<PricebookEntry> pbes = [select Id,ProductCode, ZVP_Auto_Ad_Request_Case__c from PricebookEntry
                where ProductCode = 'CP44' ];
        for( PricebookEntry pbe : pbes){
            pbe.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbes;

        Test.startTest();
            quote.SBQQ__Status__c = 'Approved';
            update quote;
        Test.stopTest();
    }

    @isTest
    public static void testDataReqUpdateQL() {

        SBQQ__QuoteLine__c quoteLine = [
                SELECT Id,Name, SBQQ__ProductCode__c, SBQQ__Quote__r.SBQQ__Account__c,
                    ZVP_Data_Request_Case_Num_Entry__c, ZVP_List_Request__c
                from SBQQ__QuoteLine__c
                        where SBQQ__ProductCode__c = 'CP44'
                        limit 1];
        ZVP_List_Request__c dr = new ZVP_List_Request__c();
        dr.ZVP_Account__c = quoteLine.SBQQ__Quote__r.SBQQ__Account__c;
        insert dr;
        Test.startTest();
            quoteLine.ZVP_Data_Request_Case_Num_Entry__c = dr.Name;
            Update quoteLine;
            quoteLine.ZVP_Data_Request_Case_Num_Entry__c = null;
            Update quoteLine;
        Test.stopTest();
    }

    @isTest
    public static void testAdReqUpdateQL() {

        SBQQ__QuoteLine__c quoteLine = [
                SELECT Id,Name, SBQQ__ProductCode__c, 
                ZVP_Product_Display__c,SBQQ__Quote__r.SBQQ__Account__c,SBQQ__StartDate__c,
                    ZVP_Data_Request_Case_Num_Entry__c, ZVP_List_Request__c,
                    SBQQ__Quote__c
                from SBQQ__QuoteLine__c
                        where SBQQ__ProductCode__c = 'CP44'
                        limit 1];
                        Case pc = new Case();
                        pc.subject = 'Ads Parent' + quoteLine.ZVP_Product_Display__c;
                        pc.Type = 'Artwork - Ad Request';
                        pc.AccountId = quoteLine.SBQQ__Quote__r.SBQQ__Account__c;
                        pc.ZVP_Quote__c = quoteLine.SBQQ__Quote__c;
                        pc.ZVP_Material_Codes__c = quoteLine.SBQQ__ProductCode__c;
                        pc.RecordTypeId = Util.getRecordType('ZVP_AD_Request_Parent');
        insert pc;

        Test.startTest();
            quoteLine.ZVP_Ad_Request_Case_Num_Entry__c = pc.CaseNumber;
            Update quoteLine;
            quoteLine.ZVP_Ad_Request_Case_Num_Entry__c = null;
            Update quoteLine;
        Test.stopTest();
    }


    
    @IsTest
    public static void testAdReqAmendment() {
        Set<Id> qtIds = new Set<Id>();

        
        // Create Art Work Line
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        SBQQ__QuoteLine__c quoteLine = [       SELECT
                        Id,Name , SBQQ__StartDate__c
                        from SBQQ__QuoteLine__c
                        
                        limit 1];

        List<PricebookEntry> pbe = [Select id, Name, Product2Id
                        from PricebookEntry 
                        where ProductCode = 'Artwork_Initiation_Fee' ];
         
        SBQQ__QuoteLine__c qlArt = new SBQQ__QuoteLine__c();
        qlArt.SBQQ__Quote__c = quote.id;
        qlArt.SBQQ__Product__c = pbe[0].Product2Id;
        qlArt.SBQQ__Quantity__c = 1;
        qlArt.SBQQ__StartDate__c = quoteLine.SBQQ__StartDate__c;
        qlArt.SBQQ__PricebookEntryId__c = pbe[0].id;
        insert qlArt;


        
        SBQQ__Quote__c quote2 = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        List<PricebookEntry> pbe2 = [Select id, Name, ZVP_Auto_Ad_Request_Case__c
                        from PricebookEntry 
                        where ProductCode = 'CP44' ];
        for (PricebookEntry p: pbe2) {
            p.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbe;

        //opportunity.StageName = 'Closed Won';
        quote2.SBQQ__Status__c = 'Accepted';
        update quote2;
        
        qtIds.add(quote2.Id);
        QuoteTriggerHandler.AutoAdRequestCreate_now(qtIds); 
        QuoteTriggerHandler.AutoAdRequestCreate_now(qtIds); 

        Test.startTest();
        quote.SBQQ__Type__c = 'Amendment';
        update quote;

        List<SBQQ__QuoteLine__c> lstQl = [select id, Name, SBQQ__Quantity__c FROM SBQQ__QuoteLine__c where SBQQ__Quote__c =: quote2.Id];
        for ( SBQQ__QuoteLine__c ql : lstQl){
            ql.SBQQ__Quantity__c = 0;
        }
        update lstQl;

        
        qtIds.add(quote2.Id);
        QuoteTriggerHandler.AutoAdRequestCreate_now(qtIds); 

        Test.stopTest();
    }
    
    
    
    

}