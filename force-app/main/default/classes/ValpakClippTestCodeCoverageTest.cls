@isTest
public class ValpakClippTestCodeCoverageTest {

//-----------------------------------------------------------------------------------//
     @TestSetup
    public static void setup() {
        System.debug('setup');
        
        Account franchiseAccount = createFranchiseandProspect('3920');
         franchiseAccount.ZVP_Franchise_Using_Billing__c = true;
            update franchiseAccount;

        CPQ_TestUtils.createValpakCustomSettings();
        CPQ_TestUtils.createBillingPrefix();
        CPQ_TestUtils.createBillingConfigs();
        CPQ_TestUtils.createbillingRules();
        CPQ_TestUtils.createAccountControl(franchiseAccount, true); 

        // Create Sovos Tax Rule 
         blng__TaxRule__c taxRule = new blng__TaxRule__c(
            Name = 'Sovos Taxable Rule',
            blng__Active__c = true,
            blng__TaxableYesNo__c = 'Yes' 
        );
        insert taxRule;

        createUserStaff(franchiseAccount);
         
        createClipperProductsAsBundle();

        createRateCards(franchiseAccount);

        createProjectons(franchiseAccount, 3, 666111); // Create Fran NTA/Routes and Job NTAs 3920

        Account clippFran =  TestFactory.createFranchiseAccount('4611');
        clippFran.ZVP_Acct_Sales_Org_571__c  = true;
        update clippFran;
        createProjectons(clippFran, 3, 666222); // Create Fran NTA/Routes and Job NTAs 4611

        Test.startTest();

        //createQuote('CP44_Loocal,CL-HHP,CL-IJIP'); // Create Quote with Bundle Products
        createQuote('Wrapper_Bundle_Single_Panel_Dig,CL-HHP,CL-IJIP,CL-SMARTDISP,Artwork_Initiation_Fee'); // Create Quote with Bundle Products
       


        Test.stopTest();
    }
     
//-----------------------------------------------------------------------------------//
/*
   @isTest
    public static void  test0() {
        Test.startTest();
         
       
        Order ord = createOrder();
        createOrderItems(ord);

            system.debug('test0 Quote:' +  [select id , Name from SBQQ__Quote__c limit 1] );
            system.debug('test0 Order:' + ord); 
             
        Test.stopTest();
    }
*/
//-----------------------------------------------------------------------------------//
    @isTest
    public static void quickQuote_Test1() {
        
         List<SBQQ__QuoteLine__c> qtLines = [
                select Id, Name, CreatedDate,  SBQQ__StartDate__c,SBQQ__EndDate__c,
                SBQQ__ProductCode__c, SBQQ__ProductFamily__c,  
                SBQQ__RequiredBy__c,ZVP_Distribution_Type__c,SBQQ__RequiredBy__r.SBQQ__StartDate__c,   
                SBQQ__Number__c ,SBQQ__Bundle__c,
                SBQQ__Quantity__c, SBQQ__EffectiveQuantity__c,ZVP_Print_Dist_Qty__c,
                ZVP_Print_Quantity__c,  ZVP_Line_Needs_Sales_Line_Header__c, 
                ZVP_StartDateFromDistribution__c,ZVP_Quote_Line_Type__c,
                ZVP_Sales_Line_Header__c  , SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.ZVP_Multclient__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c, 
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c,
                SBQQ__RequiredBy__r.SBQQ__Product__c,SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                ZVP_Aggregated_Quantity__c,
                SBQQ__ListPrice__c, SBQQ__Discount__c, SBQQ__TotalDiscountAmount__c, SBQQ__NetTotal__c,
                SBQQ__PricebookEntryId__c , ZVP_Is_Start_Date_less_Prod_Min_Start__c, 
                SBQQ__Product__r.ZVP_Min_Start_Date__c ,ZVP_Discount_Promotion__c, ZVP_Promo_Applied__c,
                ZVP_Misc_Charge_Type__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_NAIC__c,
                SBQQ__Quote__r.SBQQ__Account__c,
                SBQQ__Source__c, SBQQ__Quote__r.Name,
                SBQQ__EffectiveStartDate__c, SBQQ__EffectiveEndDate__c,
                SBQQ__UpgradedAsset__c,SBQQ__UpgradedSubscription__c,
                SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c, 
                SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c, 
                SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__StartDate__c,   
                SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__EndDate__c,
                SBQQ__UpgradedAsset__r.SBQQ__ListPrice__c , 
                SBQQ__UpgradedSubscription__r.SBQQ__ListPrice__c,
                SBQQ__RequiredBy__r.SBQQ__Quantity__c,
                SBQQ__RequiredBy__r.ZVP_Bundle_Deal_Name__c,
                SBQQ__Product__r.ZVP_Quantity_Increments__c,
                ZVP_Desoto_Scenario__c, ZVP_is_Desoto_Scenario_Req__c,
                ZVP_Product_Display__c, ZVP_Bundle_Deal_Name__c,
                SBQQ__Product__r.ZVP_is_Save_Wrap_onPage__c,
                ZVP_Account_Id__c,
                ZVP_Rate_Card_Used__c , ZVP_Non_Promotional_Price__c, ZVP_Rate_Card_Lookup_Promotion__c, ZVP_Rate_Card_Used__r.ZVP_Discount_Promo__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c
                from SBQQ__QuoteLine__c 
                 
                order by SBQQ__Number__c  
        ];
        system.debug('Quote Lines:' + JSON.serialize(qtLines) );
         
        Test.startTest();
        Account pros = [Select id, Name from Account where Type = 'Prospect' Limit 1];
        
        SimpleQuoteController.SimpleQuoteDefaults qqdef = SimpleQuoteController.getDefaults(pros.id);
        
       

        Test.stopTest();
    }

//-----------------------------------------------------------------------------------//
    @isTest
    public static void  quote_submitTest() {
        Test.startTest();
            SBQQ__Quote__c quote = [select id, name,SBQQ__StartDate__c,
                        SBQQ__MasterContract__c,
                        SBQQ__MasterContract__r.StartDate,
                        SBQQ__MasterContract__r.EndDate,
                        SBQQ__Type__c,
                        SBQQ__Status__c,
                        SBQQ__Opportunity2__r.StageName,
                        SBQQ__Uncalculated__c, SBQQ__LastCalculatedOn__c  ,
                        ZVP_Run_Calculator_Now__c,
                        SBQQ__Account__r.blng__BillToContact__c,
                        SBQQ__Account__r.blng__BillToContact__r.Email, 
                        SBQQ__Account__r.blng__BillToContact__r.Phone,
                        SBQQ__Account__r.BillingStreet, SBQQ__Account__r.BillingCity, 
                        SBQQ__Account__r.BillingState, SBQQ__Account__r.BillingPostalCode, 
                        SBQQ__Account__r.BillingCountry,
                        SBQQ__Account__r.ZVP_NAIC__c,
                        SBQQ__Account__r.ZVP_Status__c,
                        ZVP_Trade_and_Barter_Description__c,
                        ZVP_Sales_Campaign__r.Name,
                        ZVP_VDA_Exception_Quote__c,
                        SBQQ__Account__c,
                        SBQQ__Account__r.ZVP_Franchise__c,
                        SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Status__c,
                        ZVP_Location_Based_Deal__c,
                        ZVP_Tax_Status__c 
                        from SBQQ__Quote__c limit 1];
            quote.ZVP_Run_Calculator_Now__c = !quote.ZVP_Run_Calculator_Now__c;
            update quote;

            

             List<SBQQ__QuoteLine__c> qtLines = [
                select Id, Name, CreatedDate,  SBQQ__StartDate__c,SBQQ__EndDate__c,
                SBQQ__ProductCode__c, SBQQ__ProductFamily__c,  
                SBQQ__RequiredBy__c,ZVP_Distribution_Type__c,SBQQ__RequiredBy__r.SBQQ__StartDate__c,   
                SBQQ__Number__c ,SBQQ__Bundle__c,
                SBQQ__Quantity__c, SBQQ__EffectiveQuantity__c,ZVP_Print_Dist_Qty__c,
                ZVP_Print_Quantity__c,  ZVP_Line_Needs_Sales_Line_Header__c, 
                ZVP_StartDateFromDistribution__c,ZVP_Quote_Line_Type__c,
                ZVP_Sales_Line_Header__c  , SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.ZVP_Multclient__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c, 
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c,
                SBQQ__RequiredBy__r.SBQQ__Product__c,SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                ZVP_Aggregated_Quantity__c,
                SBQQ__ListPrice__c, SBQQ__Discount__c, SBQQ__TotalDiscountAmount__c, SBQQ__NetTotal__c,
                SBQQ__PricebookEntryId__c , ZVP_Is_Start_Date_less_Prod_Min_Start__c, 
                SBQQ__Product__r.ZVP_Min_Start_Date__c ,ZVP_Discount_Promotion__c, ZVP_Promo_Applied__c,
                ZVP_Misc_Charge_Type__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_NAIC__c,
                SBQQ__Quote__r.SBQQ__Account__c,
                SBQQ__Source__c, SBQQ__Quote__r.Name,
                SBQQ__EffectiveStartDate__c, SBQQ__EffectiveEndDate__c,
                SBQQ__UpgradedAsset__c,SBQQ__UpgradedSubscription__c,
                SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c, 
                SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c, 
                SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__StartDate__c,   
                SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__EndDate__c,
                SBQQ__UpgradedAsset__r.SBQQ__ListPrice__c , 
                SBQQ__UpgradedSubscription__r.SBQQ__ListPrice__c,
                SBQQ__RequiredBy__r.SBQQ__Quantity__c,
                SBQQ__RequiredBy__r.ZVP_Bundle_Deal_Name__c,
                SBQQ__Product__r.ZVP_Quantity_Increments__c,
                ZVP_Desoto_Scenario__c, ZVP_is_Desoto_Scenario_Req__c,
                ZVP_Product_Display__c, ZVP_Bundle_Deal_Name__c,
                SBQQ__Product__r.ZVP_is_Save_Wrap_onPage__c,
                ZVP_Account_Id__c,
                ZVP_Rate_Card_Used__c , ZVP_Non_Promotional_Price__c, ZVP_Rate_Card_Lookup_Promotion__c, ZVP_Rate_Card_Used__r.ZVP_Discount_Promo__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c
                from SBQQ__QuoteLine__c 
                where SBQQ__Quote__c = :quote.Id
                order by SBQQ__Number__c  
        ];
        // QuoteTriggerHandler.getDefaultCCGatewayId(quote);
         



        for ( SBQQ__QuoteLine__c ql: qtLines){
            if ( ql.SBQQ__StartDate__c == null ) ql.SBQQ__StartDate__c = system.Today().AddDays(30);
            if ( ql.SBQQ__StartDate__c < quote.SBQQ__StartDate__c){
                quote.SBQQ__StartDate__c = ql.SBQQ__StartDate__c;
            }
        }
        update QtLines;
        update quote;


            QuoteExtController con = new QuoteExtController(new ApexPages.StandardController(quote));
            PageReference pr = con.onSubmit();

            try {QuoteExtController.validate_RateCard_Promotion(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_Min_StartDate(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_tandbDesc(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_Solo_Dates(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_dist_qty(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_print_zero_qty(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_Misc_ChargeType(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_bulk_supp(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_oppt_data(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_PriceBook_Entry(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_Product_end(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.validate_surcharge(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_Promotion(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_PlusOneDeadline(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_Deadline(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_OrderLocations(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_Desoto_Scenarios(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_Inventory_Checks(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_CCO_Checks(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_Clipper_Print_Checks(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_SaveWrap_Checks(quote,qtLines);} catch (Exception e) {}
            try {QuoteExtController.Validate_Tax_Status(quote,qtLines);} catch (Exception e) {} 
            try {QuoteExtController.validate_Amedment_Quote(quote,qtLines);} catch (Exception e) {}


   
 
        Test.stopTest();

        
        

    }
//-----------------------------------------------------------------------------------//
    @isTest
    public static void QuoteTaxCalc() {
        List<SBQQ__Quote__c> lstQttoPass = New List<SBQQ__Quote__c>();
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c> ();
        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkjob_Batch_QuoteTaxCalc' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Query_to_Archive__c = '10',
                ZVP_Last_Run__c = system.today().adddays(-10),
                ZVP_Last_Run_Data_Processed__c = system.today().adddays(-10),
                Background_Job_Key__c  = 'RunBatch_QuoteTaxCalc',
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
/*
        for ( ZVP_Rate_Card__c rc: [Select ZVP_Franchise_Account__c	,ZVP_ATGExternalId__c	,ZVP_Discount_Promo__c	,ZVP_End_Date__c	,
                    ZVP_Franchise_ID__c	,ZVP_From_Frequency__c	,ZVP_From_Qty_Per_Rate_Qty__c	,ZVP_From_Quantity__c	,ZVP_Product_Code__c	,
                    ZVP_Product__c	,ZVP_Rate_Blank__c	,ZVP_Rate_Per_Pc__c	,ZVP_Rate_Per_Qty__c	,ZVP_Rate__c	,ZVP_Start_Date__c	,
                    ZVP_To_Frequency__c	,ZVP_To_Qty_Per_Rate_Qty__c	,ZVP_To_Quantity__c	,ZVP_Rate_Card_Franchise_Num__c	,ZVP_Sales_Campaign_Formula__c	,
                    ZVP_Sales_Campaign__c	,ZVP_Maximum_Rate__c	,ZVP_Minimum_Rate__c	,ZVP_Rate_Card_Approval_Required__c	,ZVP_Percentage_Rate__c	,
                        ZVP_Franchise_Status__c	
                    from ZVP_Rate_Card__c where ZVP_Product_Code__c = 'CL-HHP' Limit 20]  ){
            system.debug('Rate Card:' + JSON.serialize(rc) );
        }
*/
        SBQQ__Quote__c quote = [select id, Name, SBQQ__Status__c, SBQQ__Opportunity2__c from SBQQ__Quote__c limit 1];
        quote.ZVP_Tax_Status__c = 'Queued';
        update quote;

        lstQttoPass.add(quote);
        /*
        for ( SBQQ__QuoteLine__c ql: [Select Id, Name,ZVP_Product_Display__c,ZVP_Aggregated_Quantity__c, SBQQ__EffectiveQuantity__c,SBQQ__StartDate__c, ZVP_Discount_Promotion__c, SBQQ__ListPrice__c, SBQQ__NetTotal__c,
                     ZVP_Rate_Card_Franchise_Num__c,ZVP_Rate_Card_Lookup_Promotion__c,ZVP_Rate_Card_Product_Code__c,ZVP_Rate_Card_Lookup_Date__c,
                      ZVP_Rate_Card_Used__c, SBQQ__Quote__r.ZVP_Frequency__c , SBQQ__Quote__r.ZVP_Sales_Campaign_Formula__c
                       from SBQQ__QuoteLine__c]){
        system.debug('Quote Line:' + ql);
        }
        */
// Setup Mock HTTP Call 
/*
        SingleRequestMock fakeResponse = new SingleRequestMock(200,
                                                 'OK',
                                                 '[{"Key": "Value"}]',
                                                 null);
        Test.setMock(HttpCalloutMock.class, fakeResponse);
        */
         StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockSingleGeoCode'); 
        mock.setStatusCode(200);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(quote.Id), 10);
        
        Test.stopTest();
       // SovosTaxEngineClass.calculateQuoteTax(lstQttoPass, new Set<Id>(),true);
    }
//-----------------------------------------------------------------------------------//
  @isTest
    public static void QuoteTaxCalcOPTax() {
        String query = 'SELECT Id, Name, SBQQ__StartDate__c,ZVP_Tax_Last_Calculated_On__c , ZVP_Tax_Error_Message__c, ZVP_Tax_Status__c, ZVP_Run_Calculator_Now__c, ' +
            ' ( select Id, Name, SBQQ__RequiredBy__c from SBQQ__LineItems__r  ' + 
                ' where SBQQ__Product__r.blng__TaxRule__r.Name = \'Sovos Taxable Rule\' and ZVP_Discount_Promotion__c != \'CCO\' ) ' +
            ' FROM SBQQ__Quote__c ';
  
         StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockSingleGeoCode'); 
        mock.setStatusCode(200);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

       
       Test.startTest();
       SBQQ__Quote__c quote = [select id, Name, SBQQ__Status__c, SBQQ__Opportunity2__c from SBQQ__Quote__c limit 1];
       quote.SBQQ__Status__c = 'Accepted';
       quote.SBQQ__Primary__c  = true;
       update quote;        // Accept Quote

        
       Opportunity opt = [select id, Name, SBQQ__Ordered__c from Opportunity limit 1];
       opt.SBQQ__Ordered__c = true;
       opt.SBQQ__PrimaryQuote__c = quote.Id;
       update opt;      // Order Oppt
       

       // Create Order and Order Lines manually because Quote Accept Order Creation is not running in test context for some reason 
        Order order = createOrder();
        createOrderItems(order);

        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc( query, 'CalculateOPTax' ), 1);
        Test.stopTest();
       
    }
//-----------------------------------------------------------------------------------//    
    @isTest
    public static void QuoteAccept_Order() {
       
        delete [ select id from ChargentOrders__ChargentOrder__c ];
         
        //delete [ select id from SBQQ__QuoteLine__c  where SBQQ__ProductFamily__c = 'Solo' ];

        Account acc = [select id, Name, ZVP_Standard_Art_Setup__c from Account where type = 'Prospect' limit 1];
        acc.ZVP_Standard_Art_Setup__c = true;
        update acc;

        Test.startTest();
       SBQQ__Quote__c quote = [select id, Name, SBQQ__Status__c, SBQQ__Opportunity2__c from SBQQ__Quote__c limit 1];
       quote.SBQQ__Status__c = 'Accepted';
       update quote;        // Accept Quote

      
    // REenqueue Auto Ad Request Creation for Clipp after Quote Accept to cover that code as well
        Set<Id> ApprovedqtIds = New Set<Id>();
        ApprovedqtIds.add(quote.Id);
        QuoteTriggerHandler.AutoAdRequestCreate_Now(ApprovedqtIds) ;

            // Order and Contract Creation after Quote Accept

       Opportunity opt = [select id, Name, SBQQ__Ordered__c from Opportunity limit 1];
       opt.SBQQ__Ordered__c = true;
       update opt;      // Order Oppt
      
       // Create Order and Order Lines manually because Quote Accept Order Creation is not running in test context for some reason 
        Order order = createOrder();
        createOrderItems(order);  

       List<Order> ordList = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1];
        for ( Order ord : ordList){
            system.debug('Order Found:' + JSON.serialize( ord ) );
            ord.status = 'Activated';
            ord.SBQQ__ContractingMethod__c = 'Single Contract';
            ord.SBQQ__PriceCalcStatus__c = 'Not Needed';
            ord.SBQQ__Contracted__c = false;
        }
         update ordList;      // Activate Order

         Util.wait(3000);  
          List<Order> ordList2 = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1]; 
        for ( Order ord : ordList2){
            system.debug('Order 2 Found:' + JSON.serialize( ord ) );
            ord.SBQQ__Contracted__c = true;
        }
       update ordList2;      // Create Contract

       
      

       Util.wait(3000);    // Hope Contract Created in 10 Seconds

        List<Contract> contList = [select id, ZVP_Rerun_OrdProdSummary__c from Contract limit 1];
        for (Contract cont : contList) {
            system.debug('Contract Found:' + JSON.serialize( cont ) );
            cont.ZVP_Rerun_OrdProdSummary__c = true;
        }
        update contList;

         Test.stopTest(); 

        bkgjob_JobNTA_Summary.CalcMagazineSummary(CPQ_Utils.getIdSetFromList([select id from ZVP_JobNTA__c ], 'Id'));       // Job NTA Magzine Summary 
        bkgjob_JobNTA_Summary.CalcEnvelopeSummary(CPQ_Utils.getIdSetFromList([select id from ZVP_JobNTA__c ], 'Id'));

         Id jobId = Database.executeBatch(new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue( CPQ_Utils.getIdSetFromList([select id from ZVP_JobNTA__c ], 'Id')), 100);


 
             List<SalesViewController.adreqData> adReqList = 
                SalesViewController.getadReqData('All','All', null, 'All', System.today().addDays(-60), System.today().addDays(60), New List<String>(),'All',null);

            

    }  

    //-----------------------------------------------------------------------------------//    
    @isTest
    public static void AdreqCaseforContracts() {
       
        
        Test.startTest();
       
      
       // Create Order and Order Lines manually because Quote Accept Order Creation is not running in test context for some reason 
        Order order = createOrder();
        createOrderItems(order);  

       List<Order> ordList = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1];
        for ( Order ord : ordList){
            system.debug('Order Found:' + JSON.serialize( ord ) );
            ord.status = 'Activated';
            ord.SBQQ__ContractingMethod__c = 'Single Contract';
            ord.SBQQ__PriceCalcStatus__c = 'Not Needed';
            ord.SBQQ__Contracted__c = false;
        }
         update ordList;      // Activate Order

         Util.wait(3000);  
          List<Order> ordList2 = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1]; 
        for ( Order ord : ordList2){
            system.debug('Order 2 Found:' + JSON.serialize( ord ) );
            ord.SBQQ__Contracted__c = true;
        }
       update ordList2;      // Create Contract

       
      

       Util.wait(3000);    // Hope Contract Created in 10 Seconds

        ZVP_Sales_Line_Header__c slh = [select Id from ZVP_Sales_Line_Header__c Limit 1];
        String query = 'SELECT Id, Name, SBQQ__StartDate__c,ZVP_Sales_Line_Header__c, SBQQ__Product__r.ProductCode, ' +
            'SBQQ__Contract__r.Account.Owner.IsActive, SBQQ__Contract__r.Account.OwnerId, SBQQ__Contract__r.AccountId, ' +
            'SBQQ__Contract__r.ContractNumber, ZVP_Ad_Request__c, ZVP_Ad_Request__r.ZVP_Record_Type__c, ' +
            'SBQQ__OrderProduct__r.ZVP_Ad_Request__c, SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Ad_Request__c, ' +
            'SBQQ__OrderProduct__c, SBQQ__OrderProduct__r.SBQQ__QuoteLine__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Discount_Promotion__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Ad_Req_Material_Code__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Product_Display__c ' +
            'FROM SBQQ__Subscription__c ' +
            'WHERE SBQQ__TerminatedDate__c = NULL ' +
            'AND SBQQ__RevisedSubscription__c = NULL ' ;
            List<SBQQ__Subscription__c> lstSub = Database.query(query);
            system.debug('Subscriptions Found:' + JSON.serialize(lstSub) );
            
            for ( SBQQ__Subscription__c sub :lstSub ){
                sub.ZVP_Sales_Line_Header__c = slh.id;
                sub.ZVP_Ad_Request__c = null;
            }
            BatchAutoAdRequestCaseforContracts.createAdReqCases(Database.query(query));
         

         Test.stopTest(); 
 

    }  

//-----------------------------------------------------------------------------------//    
    @isTest
    public static void SalesViewTest() {
       
         Test.startTest();
         SBQQ__Quote__c quote = [select id, Name, SBQQ__Status__c, SBQQ__Opportunity2__c, SBQQ__Primary__c  from SBQQ__Quote__c limit 1];
       quote.SBQQ__Status__c = 'Accepted';
       quote.SBQQ__Primary__c = true;   
       update quote;        // Accept Quote

       // Create Order and Order Lines manually because Quote Accept Order Creation is not running in test context for some reason 
        Order order = createOrder();
        createOrderItems(order);

       
      // Util.wait(3000);   

       List<Order> ordList = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1];
        for ( Order ord : ordList){
            system.debug('Order Found:' + JSON.serialize( ord ) );
            ord.status = 'Activated';
            ord.SBQQ__ContractingMethod__c = 'Single Contract';
            ord.SBQQ__PriceCalcStatus__c = 'Not Needed';
            ord.SBQQ__Contracted__c = false;
        }
         update ordList;      // Activate Order

       //  Util.wait(3000);  
          List<Order> ordList2 = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1]; 
        for ( Order ord : ordList2){
            system.debug('Order 2 Found:' + JSON.serialize( ord ) );
            ord.SBQQ__Contracted__c = true;
        }
       update ordList2;      // Create Contract

       
      

      // Util.wait(3000);    // Hope Contract Created in 10 Seconds

        List<Contract> contList = [select id, ZVP_Rerun_OrdProdSummary__c from Contract limit 1];
        for (Contract cont : contList) {
            system.debug('Contract Found:' + JSON.serialize( cont ) );
            cont.ZVP_Rerun_OrdProdSummary__c = true;
        }
        update contList;

         Test.stopTest(); 
 


          salesViewController.getUserMarketFranchiseIds( UserInfo.getUserId() );
 
            List<SalesViewController.SalesDistribution> slsdists = 
            SalesViewController.getMailingSales('All','All', null, 'All', System.today().addDays(-60), System.today().addDays(60), New List<String>(), 'All', null, 'All');
        
            List<SalesViewController.MagazineSummary>  magSumm = 
            SalesViewController.getMagazineSummary('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null, 'All', 'All');
        
            List<SalesViewController.MagazineAvailability>  magAvail = 
            SalesViewController.getMagazineAvailability('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null,'All');
         
             List<SalesViewController.MagazineAllocation>  magAllocSum = 
            SalesViewController.getMagazineAllocation('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null, 'All');
          
            List<ZVP_JobNTA__c>  envSumm = 
            SalesViewController.getEnvelopeSummary('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null, 'All');

            for (SalesViewController.MagazineSummary ms : magSumm)  {
                ms.isSelected = true;
                
            }
          List<SalesViewController.MagazineSummary>  magSummRes0 =   SalesViewController.magazineBookCloseOpen(magSumm, 'Validate');
          List<SalesViewController.MagazineSummary>  magSummRes1 =   SalesViewController.magazineBookCloseOpen(magSumm, 'Close');
          // Mimick the Digest book
           for (SalesViewController.MagazineSummary ms : magSumm)  {
            ms.bookCloseStatus = 'Closed';
           }
          
          
          List<SalesViewController.MagazineSummary>  magSummRes2 =   SalesViewController.magazineBookCloseOpen(magSumm, 'Re-Open');

          // Mimick the Digest book
           for (SalesViewController.MagazineSummary ms : magSumm)  {
                ms.Brand = 'Digest';
                ms.bookCloseStatus = 'Re-Open';
                ms.isSelected = true;
                ms.Count_Front = 1;
                ms.Count_Back = 1;
                ms.tot_pages = 24;
            }
            List<SalesViewController.MagazineSummary>  magSummRes3 =   SalesViewController.magazineBookCloseOpen(magSumm, 'Close');
            

    }  

//-----------------------------------------------------------------------------------//    
    @isTest
    public static void Quote_Solo_Accept() {
      
        
        delete [ select id from Opportunity ];  // Delete All Quotes/Oppt First
         
         Test.startTest();

        createQuote('SOLO_Postcard_6x9_Saturated'); // Create Quote with Solo Product
           
       SBQQ__Quote__c quote = [select id, Name, SBQQ__Status__c, SBQQ__Opportunity2__c from SBQQ__Quote__c limit 1];
       quote.SBQQ__Status__c = 'Accepted';
       update quote;        // Accept Quote

      
    // REenqueue Auto Ad Request Creation for Clipp after Quote Accept to cover that code as well
        Set<Id> ApprovedqtIds = New Set<Id>();
        ApprovedqtIds.add(quote.Id);
        QuoteTriggerHandler.AutoAdRequestCreate_Now(ApprovedqtIds) ;

        Test.StopTest();
        
    }     
//-----------------------------------------------------------------------------------//    
    @isTest
    public static void quote_Line_CodeCoverage() {

        
         
         Test.startTest();
         Set<Id> acctIds = CPQ_Utils.getIdSetFromList([select id from Account where Type = 'Prospect' ], 'Id');
         QuoteLineTriggerHandler.createDefaultLoc_now(acctIds); // Create Default LOC for Franchise to cover that code in Quote Line Trigger
 
         List<SBQQ__QuoteLine__c> qtLines = [SELECT Id,SBQQ__Number__c, Name, ZVP_Distribution_Type__c,SBQQ__ProductCode__c,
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
        FROM SBQQ__QuoteLine__c  ];
       //  QuoteLineTriggerHandler.CopyForwardDistributionOnRenewal(qtLines); // Copy Forward Distribution Logic on Renewal in Quote Line Trigger
 
         for ( SBQQ__QuoteLine__c ql: qtLines){
            ql.SBQQ__Quantity__c = 0;
            }
        update qtLines;  // Update Quote Lines to cover zero quantity logic in Quote Line Trigger
            try { 
            delete [ select id from SBQQ__QuoteLine__c];  // Delete All Quote Lines First to Cover QL Delete Logic  
                    
                    delete [ select id from Opportunity ];  // Delete All Quotes/Oppt First
            }
            catch (Exception e){
                system.debug('Exception in Quote Line Trigger:' + e.getMessage() );
            }
                    


        



        Test.StopTest();
        
    }    
//-----------------------------------------------------------------------------------//    
    @isTest
    public static void quote_Line_PostAmendRenew() {

        
         
         Test.startTest();
         
         Set<Id> QuoteIds = CPQ_Utils.getIdSetFromList([select id from SBQQ__Quote__c ], 'Id');
         QuoteLineTriggerHandler.PostAmendtmentProcess(QuoteIds);

         QuoteLineTriggerHandler.PostRenewedProcess(QuoteIds);
        
        Test.StopTest();
        
    }    

    
//-----------------------------------------------------------------------------------//
    @isTest
    public static void AutoERepeateTestNewLogic() {

        Test.startTest();

        

        List<ZVP_Job__c> jobs = [select id, Name, ZVP_SIG_APPR_PRFDT__c from ZVP_Job__c];
        List<ZVP_Job__c> Newjobs = new List<ZVP_Job__c>();

        for ( ZVP_Job__c j: jobs){
            j.ZVP_SIG_APPR_PRFDT__c = Util.addBusinessDays(system.today(), 10);

            ZVP_Job__c jnew = j.clone();
            Newjobs.add(jnew);
        }
        update jobs;

        insert Newjobs;

        bkgjob_AutoERepeate_AdRequests autoJob = new bkgjob_AutoERepeate_AdRequests(  );
        Database.executeBatch( autoJob, 10 );

        Test.StopTest();
    }


//-----------------------------------------------------------------------------------//
    @isTest
    public static void AutoERepeateTest() {
         
         
       
        Test.startTest();
       SBQQ__Quote__c quote = [select id, Name, SBQQ__Status__c,SBQQ__Account__c, SBQQ__Opportunity2__c, ZVP_Run_Calculator_Now__c from SBQQ__Quote__c limit 1];
       quote.SBQQ__Status__c = 'Accepted';
       update quote;        // Accept Quote

        util.wait(2000); // Wait for 2 seconds to let the async processes run after quote acceptance
       
        List<Case> lstCases = [select Id, CaseNumber, Status, Priority, account.Name, ZVP_Material_Codes__c , ZVP_Earliest_Service_Date__c  ,
                                ZVP_Art_Deadline__c , ZVP_Quote__c        
                                from Case where ZVP_Record_Type__c = 'AD Request'];
        system.debug('lstCases==>'+ JSON.serialize( lstCases ) );  
                                    
         for ( Case cs: lstCases){
            system.debug('Existing AD Request Case Found:' + JSON.serialize( cs ) );
            cs.ZVP_Earliest_Approved_Prf_Deadline__c = system.today().addDays(15);
            cs.ZVP_Earliest_Service_Date__c = system.today().addDays(30);
         }  
        update lstCases;

        List<ZVP_Distribution_Version__c> lstDistVer = [select Id, Name, ZVP_Sales_Line_Header__c,  
            ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
            ZVP_Pending_Bulk_Quantity__c,
            ZVP_Ad_Request__c,  ZVP_Ad_Request__r.Status, ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,
            ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c 
        from ZVP_Distribution_Version__c  ];
        List<ZVP_Job_NTA_Selection__c > lstjns = [select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Job__c, ZVP_Mail_Date__c, 
                ZVP_Approved_Prf_Deadline__c,ZVP_Distribution_Version__c,
                ZVP_JobNTA__r.ZVP_Legacy_Issue__c
            from ZVP_Job_NTA_Selection__c ];
            system.debug('jns==>'+ JSON.serialize( lstjns ) );

        // Create AD Request Cases with past deadlines to test Auto E-Repeat Batch Job
            List<Case> newCases = new List<Case>();
            for ( case cs: lstCases){
                Case newCase = new Case();
                newCase.AccountId = cs.AccountId;
                newCase.RecordTypeId = util.getRecordType('ZVP_AD_Request_Record_Type');
                newCase.Subject = 'Test AD Request for Auto E-Repeat';
                newCase.Status = 'Completed';
                newCase.Priority = 'High';
                newCase.ZVP_Quote__c = cs.ZVP_Quote__c;
                newCase.ZVP_Material_Codes__c = cs.ZVP_Material_Codes__c;
                newCase.ZVP_Earliest_Approved_Prf_Deadline__c = system.today().addDays(-15);
                newCase.ZVP_Earliest_Service_Date__c = system.today().addDays(-10);
                newCase.ZVP_External_Graphic_ID__c = 'CL'  ;
                newCase.ZVP_Graphic_Links__c = 'http://testurl.com';
                newCases.add(newCase);
            }

        insert newCases;
        List<ZVP_Distribution_Version__c> dvsInsert = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Job_NTA_Selection__c> jnsInsert = new List<ZVP_Job_NTA_Selection__c>();
        List<Case> insertedCases = [select Id, CaseNumber, Status, Priority, account.Name, ZVP_Material_Codes__c , ZVP_Earliest_Service_Date__c  ,
                                ZVP_Art_Deadline__c , ZVP_External_Graphic_ID__c        
                                from Case where Status = 'Completed'   ];
        system.debug('insertedCases==>'+ JSON.serialize( insertedCases ) );
        Set<Id> csIds = New Set<Id>();
        for( Case cs: insertedCases){
            cs.ZVP_External_Graphic_ID__c = 'CL' + cs.CaseNumber;  // Follow Nuxeo Naming Convention
            csIds.add(cs.id);
        }
        update insertedCases;
         
        for ( ZVP_Distribution_Version__c dv : lstDistVer){
            system.debug('Distribution Version Found:' + JSON.serialize( dv ) );
            if ( dv.ZVP_Ad_Request__c == null ) continue;
            ZVP_Distribution_Version__c dvnew = new ZVP_Distribution_Version__c();
                String prodCode = '';
                dvnew = dv.clone();
                if ( dv.ZVP_Short_Name__c.contains('Clipp') ) 
                     prodCode = 'CL-HHP';
                else 
                     prodCode = 'CP44';
                for ( Case cs: insertedCases){
                    if ( cs.ZVP_Material_Codes__c.contains(prodCode) ){
                        dvnew.ZVP_Ad_Request__c = cs.Id;
                        break;
                    }
                }
                dvnew.ZVP_Short_Name__c = 'Test Short Name';
                dvnew.ZVP_Pending_Short_Name__c = 'Test Pending Short Name';
                dvnew.ZVP_Pending_Add__c = true;
                dvnew.ZVP_Pending_Delete__c = false;
                dvnew.ZVP_Pending_Bulk_Quantity__c = 1000; 

                dvsInsert.add(dvnew);

                
            
        }
       
        insert dvsInsert;   // Insert Comp DVs

        for ( ZVP_Distribution_Version__c dv : lstDistVer){
            system.debug('Distribution Version Found:' + JSON.serialize( dv ) );
            if ( dv.ZVP_Ad_Request__c == null ) continue;
            for ( ZVP_Job_NTA_Selection__c  jns: lstjns ){
                    if ( jns.zvp_Distribution_Version__c != dv.Id ) Continue;
                        ZVP_Job_NTA_Selection__c  jnsnew = new ZVP_Job_NTA_Selection__c ();
                        jnsnew = jns.clone();
                          if ( dv.ZVP_Short_Name__c.contains('Clipp') ) 
                                jnsnew.zvp_Distribution_Version__c = dvsInsert[1].Id;
                            else 
                                jnsnew.zvp_Distribution_Version__c = dvsInsert[0].Id;
                        jnsInsert.add(jnsnew);
                    }
                
        }
    
        insert jnsInsert;   // Insert Comp JNS

        // Create VPO RFO Orders for Comp DVs
        List<Order__c> ordersToInsert = new List<Order__c>();
        for ( ZVP_Distribution_Version__c dv : dvsInsert){
           
           
            Order__c ord = new Order__c();
            ord.Name = 'Test-' + dv.Name;
            ord.ZVP_Distribution_Version__c = dv.Id;
            ord.ZVP_Sales_Line_Header__c = dv.ZVP_Sales_Line_Header__c;
            ord.ZVP_Account__c = quote.SBQQ__Account__c;
            ord.ZVP_Print_account__c = quote.SBQQ__Account__c;
            ord.ZVP_Graphic_Status__c = 'RFO';
           
            ordersToInsert.add(ord);
        }
        insert ordersToInsert;
        
        List<ZVP_Job__c> jobs = [select id, Name, ZVP_SIG_APPR_PRFDT__c from ZVP_Job__c];
        ZVP_Job__c j1 = new ZVP_Job__c();
        ZVP_Job__c j2 = new ZVP_Job__c();
        for ( ZVP_Job__c j: jobs){
            j.ZVP_SIG_APPR_PRFDT__c = Util.addBusinessDays(Date.today(), 7);
            if ( j1 == null ) j1 = j;
            if ( j2 == null ) j2 = j;
            
        }
        update jobs;

        bkgjob_AutoERepeate_AdRequests autoJob = new bkgjob_AutoERepeate_AdRequests(  );
        Database.executeBatch( autoJob, 100 );
        
         /*
        bkgjob_AutoERepeate_AdRequests.getCompletedCaseIds(j1);
        bkgjob_AutoERepeate_AdRequests.validateATPDeadline(j1);
        bkgjob_AutoERepeate_AdRequests.getOpenCaseIds(j1);
        bkgjob_AutoERepeate_AdRequests.processAutoERepeat(j1,null);
        bkgjob_AutoERepeate_AdRequests.queryOpenCases(csIds);
        bkgjob_AutoERepeate_AdRequests.queryCompletedCases(csIds);
        
        bkgjob_AutoERepeate_AdRequests.buildAccountCaseMap(insertedCases);
        bkgjob_AutoERepeate_AdRequests.extractSalesLineHeaderIds(insertedCases);
        bkgjob_AutoERepeate_AdRequests.queryVPOOrders( CPQ_Utils.getIdSetFromList([ Select Id from ZVP_Sales_Line_Header__c ], 'Id'));

        bkgjob_AutoERepeate_AdRequests.logError('Outbound Queue Error', 'Batch', 'Test');
        bkgjob_AutoERepeate_AdRequests.logMessage(insertedCases[0].CaseNumber, 'CP44',  insertedCases[0].CaseNumber, 'Test');
         bkgjob_AutoERepeate_AdRequests.setValpakReference(insertedCases[0], insertedCases[0], New Map<Id, Order__c>());
         */

       Test.stopTest(); 


    }    
//-----------------------------------------------------------------------------------//
   
   @isTest
    public static void AutoERepeateTest2() {
         
         
       
        Test.startTest();
       SBQQ__Quote__c quote = [select id, Name, SBQQ__Status__c,SBQQ__Account__c, SBQQ__Opportunity2__c, ZVP_Run_Calculator_Now__c from SBQQ__Quote__c limit 1];
       quote.SBQQ__Status__c = 'Accepted';
       update quote;        // Accept Quote

        util.wait(2000); // Wait for 2 seconds to let the async processes run after quote acceptance
       
        List<Case> lstCases = [select Id, CaseNumber, Status, Priority, account.Name, ZVP_Material_Codes__c , ZVP_Earliest_Service_Date__c  ,
                                ZVP_Art_Deadline__c , ZVP_Quote__c        
                                from Case where ZVP_Record_Type__c = 'AD Request'];
        system.debug('lstCases==>'+ JSON.serialize( lstCases ) );  
                                    
         for ( Case cs: lstCases){
            system.debug('Existing AD Request Case Found:' + JSON.serialize( cs ) );
            cs.ZVP_Earliest_Approved_Prf_Deadline__c = system.today().addDays(15);
            cs.ZVP_Earliest_Service_Date__c = system.today().addDays(30);
         }  
        update lstCases;

       bkgjob_AutoERepeate_AdRequests autoJob = new bkgjob_AutoERepeate_AdRequests( [select id from ZVP_job__c limit 1].Id  );
        Database.executeBatch( autoJob, 100 );
        
       Test.stopTest(); 


    }   

//-----------------------------------------------------------------------------------//
    @isTest
    public static void pricingAppContTest1() {
       
        Campaign camp = new Campaign(Name = 'Neighborly Preferred Vendor Program', Type = 'Valpak', Status = 'Planned');
        insert camp;

        Account pros = [Select id, Name from Account where Type = 'Prospect' Limit 1];
       
        
        Id valpakMailingFranid ;
        Id ClippMailingFranid ;
        List<PricingAppController.rateCard> rateCards = PricingAppController.getStandardRateCards() ;    
        // Product Search Test
        system.debug('getMarketsJobNTAs:' +  PricingAppController.getMarketsJobNTAs('CP44', null) );

        List<Account> accList = PricingAppController.getAccounts(null);
        system.debug('accList==>' + JSON.serialize( accList));

        // SOSL returns no records in test context unless we seed it with
        // Test.setFixedSearchResults. Seed with the franchise business
        // accounts created in @testSetup so the SOSL branch returns rows.
        List<Account> franForSearch = [
            SELECT Id FROM Account
            WHERE ZVP_Record_Type_Name__c = 'ZVP_Franchise_Business_Account'
              AND ZVP_Franchise__r.Name <> null
              AND ZVP_Is_Blocked__c = false
        ];
        List<Id> fixedSearchIds = new List<Id>();
        for (Account a : franForSearch) fixedSearchIds.add(a.Id);
        Test.setFixedSearchResults(fixedSearchIds);

        List<Account> accList2 = PricingAppController.getAccounts('Test');
        system.debug('accList2==>' + JSON.serialize( accList2));

        // Cover the < 2 char early-return branch
        List<Account> accListShort = PricingAppController.getAccounts('a');
        // Cover the reserved-character sanitization branch
        List<Account> accListSpecial = PricingAppController.getAccounts('Te+st&Co');





    Test.startTest();

        List<ZVP_JobNTA__c> lstjobNTA = [select Id, Name, ZVP_Job__r.Name, ZVP_NTA__c , 
                                ZVP_Job__r.ZVP_Franchise__r.AccountNumber  ,
                                ZVP_Job__r.ZVP_Franchise__c,
                                ZVP_Franchise_NTA__c, ZVP_Job__r.ZVP_MailDate__c,
                                ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                                ZVP_NTA_Qty__c,
                                ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c 
                            from ZVP_JobNTA__c 
                            where ZVP_Job__r.Name in ( '666222','666111' )] ;
        List<PricingAppController.productCart> cartItems = new List<PricingAppController.productCart>();
        for ( PricingAppController.rateCard rc : rateCards){
            PricingAppController.productCart pc = new PricingAppController.productCart();
            pc.productCode = rc.productCode;
            pc.startDate = date.today();
            pc.promotion = 'Standard';
            pc.discountPer = 0;
            pc.numberofMailings = 1;
            switch on rc.productCode {
                
                when 'CL-HHP' {
                    pc.quantity = 100000;
                    pc.discountPer = 5;
                    pc.numberofMailings = 2;

                     List<PricingAppController.distverJobNTA> lstdistverJobNTA = new List<PricingAppController.distverJobNTA>();
                    for ( ZVP_JobNTA__c jn : lstjobNTA){
                                if ( jn.ZVP_Job__r.Name != '666222' )  continue;







                        PricingAppController.distverJobNTA dvj = new PricingAppController.distverJobNTA();
                        dvj.Version = 'CV-' + rc.productCode;
                        dvj.jobNTAName = jn.Name;
                        lstdistverJobNTA.add(dvj);
                        clippMailingFranid = jn.ZVP_Job__r.ZVP_Franchise__c;
                    }
                    pc.distribution = lstdistverJobNTA;
                }
                
                when  'Wrapper_Bundle_Single_Panel_Dig' {      
                    pc.quantity = 30000;
                    pc.discountPer = 10;
                    // Pass CP44 Job NTAs for Distribution Version Creation in Calculate Rates Method
                    List<PricingAppController.distverJobNTA> lstdistverJobNTA = new List<PricingAppController.distverJobNTA>();
                    for ( ZVP_JobNTA__c jn :lstjobNTA ){
                         if ( jn.ZVP_Job__r.Name != '666111' )  continue;







                        PricingAppController.distverJobNTA dvj = new PricingAppController.distverJobNTA();
                        dvj.Version = 'V-' + rc.productCode.left(20) ;
                        dvj.jobNTAName = jn.Name;
                        lstdistverJobNTA.add(dvj);
                        valpakMailingFranid = jn.ZVP_Job__r.ZVP_Franchise__c;
                    }
                    pc.distribution = lstdistverJobNTA;
                }
               // when 'DAP44-C' {
                //    pc.quantity = 100000;
               // }
                when 'CL-SMARTDISP' {
                    pc.quantity = 100;
                }
                   
                when 'Artwork_Initiation_Fee' {
                    pc.quantity = 1;
                }
                     
                when else {
                    continue;
                }
            }
            
            cartItems.add(pc);
        }
        List<PricingAppController.productCart> updatedCart = PricingAppController.calculateRatesforCart(cartItems, 'Calculate', 'Test', null);
        system.debug('updatedCart==>' + JSON.serialize( updatedCart));
       
        
        List<PricingAppController.productCart> updatedCartVal = PricingAppController.performCartValidation(cartItems, pros.id );

      
       
    // Product + Franchise Search Test
        system.debug('getMarketsJobNTAs1:' +  PricingAppController.getMarketsJobNTAs('CP44', valpakMailingFranid) );
        system.debug('getMarketsJobNTAs2:' +  PricingAppController.getMarketsJobNTAs('CL-HHP', clippMailingFranid) );
/*      Setup already using Create Quote using Priceing App Contrioller, so Code should Covber there 
        String qtmsg = PricingAppController.createQuote(cartItems, pros.Id);
        system.debug('qtmsg==>' + qtmsg);
        */
        //bkjob_PricingAppQuote.finishQuoteUpdateAndCalc([Select Id from SBQQ__Quote__c limit 1]?.Id);
        //Database.executeBatch(new bkjob_PricingAppQuote(null, [Select Id from SBQQ__Quote__c limit 1]?.Id, 'FinishQuote'), 1);
        Test.stopTest();

    }      
//-----------------------------------------------------------------------------------//
    public static Account createFranchiseandProspect(String accountNumber){
        Account fran =  TestFactory.createFranchiseAccount(accountNumber);

        fran.ZVP_Franchise_Status__c = 'Owned & Operated';
        fran.ZVP_Franchise_Support_Team__c = 'Teal';
        fran.ZVP_Market_Size__c = 'VP Micro [VE]';
        fran.ZVP_Number_of_Active_NTAs__c = 8;
        fran.ZVP_Status__c = 'Active';

        fran.ZVP_Quote_Price_Book__c = Test.getStandardPricebookId();
        fran.ZVP_Ops_Rep_Assigned__c = UserInfo.getUserId();
        fran.ZVP_AR_Rep_Assigned__c = UserInfo.getUserId();

        update fran;

        // Create a Default Gate Way
        ChargentBase__Gateway__c activeCCgateway = new ChargentBase__Gateway__c();
        activeCCgateway.Credit_Card__c = true;
        activeCCgateway.Is_Primary__c = true;
        activeCCgateway.ChargentBase__Active__c = true;
        activeCCgateway.ZVP_Franchise__c = fran.Id;
        activeCCgateway.ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck';
        activeCCgateway.ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount';
		activeCCgateway.ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card';
        activeCCgateway.ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card';
        
        insert activeCCgateway;

        
       // Create Prospect, Chargent Order , Contact and Assign Bill to & NAIC 
        Account pros =  TestFactory.createFranchiseProspectAccount(fran,false);
        pros.Name += ' - Valpak Clipp Test ';
        insert pros;

        ChargentOrders__ChargentOrder__c orderOne = new ChargentOrders__ChargentOrder__c(ChargentOrders__Account__c = pros.Id, ZVP_Primary__c = true);
        insert orderOne;

        Contact con = TestFactory.createContact(pros,false);
        con.ZVP_Billing_Contact__c=true;
        insert con;

        ZVP_NAIC__c naic = TestFactory.CreateNAIC('1234', false);
        naic.ZVP_Valassis_Account_Number__c = '6241265';
        insert naic;

        pros.blng__BillToContact__c = con.id;
        pros.ZVP_BillToContact__c = con.id;
        pros.ZVP_Status__c = 'Active';
        pros.ZVP_NAIC__c = naic.id;

        update pros;

        return fran;
    }
//-----------------------------------------------------------------------------------//
    public static void  createUserStaff(Account franchiseAccount) {
        ZVP_Account_Control__c zVPAccountControl = [select Id, Name from ZVP_Account_Control__c limit 1];

        ZVP_UserStaff__c zVPUserStaff = new ZVP_UserStaff__c();
        zVPUserStaff.Name = franchiseAccount.accountNumber + '0001';
        zVPUserStaff.ZVP_Account__c = franchiseAccount.Id;
        zVPUserStaff.ZVP_Account_Control__c = zVPAccountControl.Id;
        zVPUserStaff.ZVP_Active__c = true;
        zVPUserStaff.ZVP_Hire_Date__c = Date.newInstance(2018, 1, 1);
        zVPUserStaff.ZVP_Primary_ID__c = 'Y';
        zVPUserStaff.ZVP_Staff_Position__c = 'Sales Representative[S]';
        zVPUserStaff.ZVP_Staff_Type__c = 'Full Time[FT]';

        // Select the franchise owner as the user for this record to allow the value to be defaulted on quote creation
       // zVPUserStaff.ZVP_User__c = [SELECT Id, OwnerId FROM Account WHERE Id = :franchiseAccount.Id].OwnerId;
        zVPUserStaff.ZVP_User__c = UserInfo.getUserId();
    
            insert zVPUserStaff;
        
  
    }
//-----------------------------------------------------------------------------------//

    public static void createClipperProductsAsBundle() {
        // Load default billing/tax rules
        blng__billingRule__c billingRule = [SELECT Id FROM blng__billingRule__c LIMIT 1];
        blng__RevenueRecognitionRule__c revenueRule = [SELECT Id FROM blng__RevenueRecognitionRule__c LIMIT 1];
        blng__TaxRule__c taxRuleNo = [SELECT Id FROM blng__TaxRule__c WHERE blng__TaxableYesNo__c = 'No' LIMIT 1];
        blng__TaxRule__c taxRuleYes = [SELECT Id FROM blng__TaxRule__c WHERE blng__TaxableYesNo__c = 'Yes' LIMIT 1];

         List<Product2> products = new List<Product2>{
                new Product2(
                    ProductCode = 'DAP44-C',
                    Name = 'PlusOne',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = null, 
                    SBQQ__AssetConversion__c = 'One per unit',
                    SBQQ__BillingFrequency__c = null, 
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = 'Always',
                    SBQQ__ConfigurationType__c = 'Allowed',
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = false,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 15,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = 'Fixed Price',
                    SBQQ__SubscriptionTerm__c = 1,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -10,
                    ZVP_Invoice_Offset_From_Date__c = 'Start Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = true,
                    ZVP_Deadline_Type__c = 'PlusOne',
                    ZVP_Promos_Allowed__c = 'Standard, Dining',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = false,
                    ZVP_Default_Commission_Group__c = null,
                    ZVP_Allow_in_Ad_Request__c = 3,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = false,
                    ZVP_Product_Type__c = 'Print[1]',
                    blng__billingRule__c = billingRule.Id,
                    blng__RevenueRecognitionRule__c = revenueRule.Id,
                    blng__TaxRule__c = taxRuleNo.Id
                    ),
                    new Product2(
                        ProductCode = 'DAP44-C_Local',
                        Name = 'Local',
                        Family = 'Valpak Print',
                        IsActive = true,
                        QuantityUnitOfMeasure = 'Printed Pieces',
                        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                        SBQQ__AssetConversion__c = 'One per quote line',
                        SBQQ__BillingFrequency__c = null,
                        SBQQ__BillingType__c = null,
                        SBQQ__BlockPricingField__c = 'Quantity',
                        SBQQ__ChargeType__c = 'One-Time',
                        SBQQ__ConfigurationEvent__c = null,
                        SBQQ__ConfigurationType__c = null,
                        SBQQ__DefaultQuantity__c = 1,
                        SBQQ__OptionLayout__c = null,
                        SBQQ__PriceEditable__c = true,
                        SBQQ__PricingMethod__c = 'List',
                        SBQQ__QuantityScale__c = 0,
                        SBQQ__SortOrder__c = null,
                        SBQQ__SubscriptionBase__c = 'List',
                        SBQQ__SubscriptionPricing__c = null,
                        SBQQ__SubscriptionTerm__c = 1,
                        SBQQ__SubscriptionType__c = 'Renewable',
                        ZVP_Quantity_Increments__c = 10000,
                        ZVP_Invoice_Offset_Number_Days__c = -10,
                        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
                        ZVP_Line_Needs_Sales_Line_Header__c = false,
                        ZVP_Deadline_Type__c = 'PlusOne',
                        ZVP_Promos_Allowed__c = 'Standard, Dining',
                        ZVP_Brands_Allowed__c = null,
                        ZVP_Commissionable__c = true,
                        ZVP_Default_Commission_Group__c = 'PlusOne',
                        ZVP_Allow_in_Ad_Request__c = null,
                        ZVP_Versioning__c = false,
                        ZVP_Send_to_VPO__c = true,
                        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                    ),
                    new Product2(
                        ProductCode = 'DAP44-C_Outbound',
                        Name = 'Outbound',
                        Family = 'Valpak Print',
                        IsActive = true,
                        QuantityUnitOfMeasure = 'Printed Pieces',
                        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                        SBQQ__AssetConversion__c = 'One per quote line',
                        SBQQ__BillingFrequency__c = null,
                        SBQQ__BillingType__c = null,
                        SBQQ__BlockPricingField__c = 'Quantity',
                        SBQQ__ChargeType__c = 'One-Time',
                        SBQQ__ConfigurationEvent__c = null,
                        SBQQ__ConfigurationType__c = null,
                        SBQQ__DefaultQuantity__c = 1,
                        SBQQ__OptionLayout__c = null,
                        SBQQ__PriceEditable__c = true,
                        SBQQ__PricingMethod__c = 'List',
                        SBQQ__QuantityScale__c = 0,
                        SBQQ__SortOrder__c = null,
                        SBQQ__SubscriptionBase__c = 'List',
                        SBQQ__SubscriptionPricing__c = null,
                        SBQQ__SubscriptionTerm__c = 1,
                        SBQQ__SubscriptionType__c = 'Renewable',
                        ZVP_Quantity_Increments__c = 10000,
                        ZVP_Invoice_Offset_Number_Days__c = -10,
                        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
                        ZVP_Line_Needs_Sales_Line_Header__c = false,
                        ZVP_Deadline_Type__c = 'PlusOne',
                        ZVP_Promos_Allowed__c = 'Standard, Dining',
                        ZVP_Brands_Allowed__c = null,
                        ZVP_Commissionable__c = true,
                        ZVP_Default_Commission_Group__c = 'PlusOne',
                        ZVP_Allow_in_Ad_Request__c = null,
                        ZVP_Versioning__c = false,
                        ZVP_Send_to_VPO__c = true,
                        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                    ),
                    new Product2(
                        ProductCode = 'DAP44-C_Postage',
                        Name = 'Postage/Handling',
                        Family = 'Valpak Print',
                        IsActive = true,
                        QuantityUnitOfMeasure = null,
                        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                        SBQQ__AssetConversion__c = 'One per quote line',
                        SBQQ__BillingFrequency__c = null,
                        SBQQ__BillingType__c = null,
                        SBQQ__BlockPricingField__c = 'Quantity',
                        SBQQ__ChargeType__c = 'One-Time',
                        SBQQ__ConfigurationEvent__c = null,
                        SBQQ__ConfigurationType__c = null,
                        SBQQ__DefaultQuantity__c = 1,
                        SBQQ__OptionLayout__c = null,
                        SBQQ__PriceEditable__c = true,
                        SBQQ__PricingMethod__c = 'List',
                        SBQQ__QuantityScale__c = 0,
                        SBQQ__SortOrder__c = null,
                        SBQQ__SubscriptionBase__c = 'List',
                        SBQQ__SubscriptionPricing__c = null,
                        SBQQ__SubscriptionTerm__c = null,
                        SBQQ__SubscriptionType__c = 'Renewable',
                        ZVP_Quantity_Increments__c = null,
                        ZVP_Invoice_Offset_Number_Days__c = -10,
                        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
                        ZVP_Line_Needs_Sales_Line_Header__c = false,
                        ZVP_Deadline_Type__c = 'PlusOne',
                        ZVP_Promos_Allowed__c = 'Standard, Dining',
                        ZVP_Brands_Allowed__c = null,
                        ZVP_Commissionable__c = true,
                        ZVP_Default_Commission_Group__c = 'Postage',
                        ZVP_Allow_in_Ad_Request__c = null,
                        ZVP_Versioning__c = false,
                        ZVP_Send_to_VPO__c = true,
                        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                    ),
                    new Product2(
                        ProductCode = 'DAP44-C_EXT',
                        Name = 'Supplements',
                        Family = 'Valpak Print',
                        IsActive = true,
                        QuantityUnitOfMeasure = 'Printed Pieces',
                        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                        SBQQ__AssetConversion__c = 'One per quote line',
                        SBQQ__BillingFrequency__c = null,
                        SBQQ__BillingType__c = null,
                        SBQQ__BlockPricingField__c = 'Quantity',
                        SBQQ__ChargeType__c = 'One-Time',
                        SBQQ__ConfigurationEvent__c = null,
                        SBQQ__ConfigurationType__c = null,
                        SBQQ__DefaultQuantity__c = 1,
                        SBQQ__OptionLayout__c = null,
                        SBQQ__PriceEditable__c = true,
                        SBQQ__PricingMethod__c = 'List',
                        SBQQ__QuantityScale__c = 0,
                        SBQQ__SortOrder__c = null,
                        SBQQ__SubscriptionBase__c = 'List',
                        SBQQ__SubscriptionPricing__c = null,
                        SBQQ__SubscriptionTerm__c = 200,
                        SBQQ__SubscriptionType__c = 'Renewable',
                        ZVP_Quantity_Increments__c = 200,
                        ZVP_Invoice_Offset_Number_Days__c = -10,
                        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
                        ZVP_Line_Needs_Sales_Line_Header__c = false,
                        ZVP_Deadline_Type__c = 'PlusOne',
                        ZVP_Promos_Allowed__c = 'Standard, Dining',
                        ZVP_Brands_Allowed__c = null,
                        ZVP_Commissionable__c = true,
                        ZVP_Default_Commission_Group__c = 'PlusOne',
                        ZVP_Allow_in_Ad_Request__c = null,
                        ZVP_Versioning__c = false,
                        ZVP_Send_to_VPO__c = true,
                        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                    ),
                new Product2(
                    ProductCode = 'Wrapper_Bundle_Single_Panel_Dig',
                    Name = 'Single Panel Insert 2-Sided w/Dig',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = null,
                    SBQQ__AssetConversion__c = 'One per unit',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = 'Always',
                    SBQQ__ConfigurationType__c = 'Allowed',
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = false,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 2,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = 'Fixed Price',
                    SBQQ__SubscriptionTerm__c = 1,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = true,
                    ZVP_Deadline_Type__c = 'Signature',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece, CCO',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = false,
                    ZVP_Default_Commission_Group__c = null,
                    ZVP_Allow_in_Ad_Request__c = 1,
                    ZVP_Versioning__c = true,
                    ZVP_Send_to_VPO__c = false,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id,
                        ZVP_Pricing_App_Category__c = 'Valpak'
                ),
                new Product2(
                    ProductCode = 'CP44',
                    Name = 'Single Panel Insert 2-Sided',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = null,
                    SBQQ__AssetConversion__c = 'One per unit',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = 'Always',
                    SBQQ__ConfigurationType__c = 'Allowed',
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = false,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 2,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = 'Fixed Price',
                    SBQQ__SubscriptionTerm__c = 1,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = true,
                    ZVP_Deadline_Type__c = 'Signature',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece, CCO',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = false,
                    ZVP_Default_Commission_Group__c = null,
                    ZVP_Allow_in_Ad_Request__c = 1,
                    ZVP_Versioning__c = true,
                    ZVP_Send_to_VPO__c = false,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id,
                        ZVP_Pricing_App_Category__c = 'Valpak'
                ),
                new Product2(
                    ProductCode = 'CP44-C',
                    Name = 'Single Panel, 2-Sided, Cardstock',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = null,
                    SBQQ__AssetConversion__c = 'One per unit',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = 'Always',
                    SBQQ__ConfigurationType__c = 'Allowed',
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = false,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 26,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = 'Fixed Price',
                    SBQQ__SubscriptionTerm__c = 1,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = true,
                    ZVP_Deadline_Type__c = 'NonCore',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = false,
                    ZVP_Default_Commission_Group__c = null,
                    ZVP_Allow_in_Ad_Request__c = 2,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = false,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44_Local',
                    Name = 'Local',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 3,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 10000,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = 'Signature',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece, CCO',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Local',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44_Outbound',
                    Name = 'Outbound',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 0,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 10000,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = 'Signature',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece, CCO',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Outbound',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44_BLK',
                    Name = 'Bulk',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 0,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 10000,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = 'Signature',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Bulk',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44_EXT',
                    Name = 'Supplements',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 0,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 200,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 200,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = null,
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Supplement',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44-C_Local',
                    Name = 'Local',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 0,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 10000,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = 'NonCore',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Local',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44-C_Outbound',
                    Name = 'Outbound',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 0,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 10000,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = 'NonCore',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Outbound',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44-C_BLK',
                    Name = 'Bulk',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 0,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 10000,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 10000,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = 'NonCore',
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Bulk',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
                new Product2(
                    ProductCode = 'CP44-C_EXT',
                    Name = 'Supplements',
                    Family = 'Valpak Print',
                    IsActive = true,
                    QuantityUnitOfMeasure = 'Printed Pieces',
                    SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                    SBQQ__AssetConversion__c = 'One per quote line',
                    SBQQ__BillingFrequency__c = null,
                    SBQQ__BillingType__c = null,
                    SBQQ__BlockPricingField__c = 'Quantity',
                    SBQQ__ChargeType__c = 'One-Time',
                    SBQQ__ConfigurationEvent__c = null,
                    SBQQ__ConfigurationType__c = null,
                    SBQQ__DefaultQuantity__c = 1,
                    SBQQ__OptionLayout__c = null,
                    SBQQ__PriceEditable__c = true,
                    SBQQ__PricingMethod__c = 'List',
                    SBQQ__QuantityScale__c = 0,
                    SBQQ__SortOrder__c = 0,
                    SBQQ__SubscriptionBase__c = 'List',
                    SBQQ__SubscriptionPricing__c = null,
                    SBQQ__SubscriptionTerm__c = 200,
                    SBQQ__SubscriptionType__c = 'Renewable',
                    ZVP_Quantity_Increments__c = 200,
                    ZVP_Invoice_Offset_Number_Days__c = -8,
                    ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                    ZVP_Line_Needs_Sales_Line_Header__c = false,
                    ZVP_Deadline_Type__c = null,
                    ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
                    ZVP_Brands_Allowed__c = null,
                    ZVP_Commissionable__c = true,
                    ZVP_Default_Commission_Group__c = 'Valpak Supplement',
                    ZVP_Allow_in_Ad_Request__c = null,
                    ZVP_Versioning__c = false,
                    ZVP_Send_to_VPO__c = true,
                    ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
                ),
    new Product2(
        ProductCode = 'SOLO_Creative_Design',
        Name = 'Creative Design',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Solo',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Postage_Saturated',
        Name = 'Postage Saturated',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Postage',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Postage_Targeted',
        Name = 'Postage Targeted',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Postage',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Postcard_4x6_New_Mover',
        Name = 'Postcard 4x6 New Mover',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Solo',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ) ,
    new Product2(
        ProductCode = 'SOLO_Postcard_6x9_Saturated',
        Name = 'Postcard 6x9 Saturated',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 33,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Solo',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Postcard_6x9_Targeted',
        Name = 'Postcard 6x9 Targeted',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 34,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Solo',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'Wrapper_SOLO',
        Name = 'Solo Postcards',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Default',
        SBQQ__AssetConversion__c = 'One per unit',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Allowed',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Tabs',
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 14,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = 'Fixed Price',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Postage_LifeEvent',
        Name = 'Postage Life Event',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Postage',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Campaign_Setup',
        Name = 'Postcard Set Up Fee',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = 'Solo',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'Solo_Cancelation_Fee',
        Name = 'Solo Cancelation Fee',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = 'Fixed Price',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = null,
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Postcard_6x9_Life_Event',
        Name = 'Postcard 6x9 Life Event',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 35,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Life Event',
        ZVP_Allow_in_Ad_Request__c = 35,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'SOLO_Processing_Fee',
        Name = 'Solo Processing Fee',
        Family = 'Solo',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = 0,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'Solo',
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = 'Life Event',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Solo[5]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ),
    new Product2(
        ProductCode = 'Artwork_Initiation_Fee',
        Name = 'Campaign Set Up Fee',
        Family = 'Other',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = null,
        SBQQ__AssetConversion__c = 'One per unit',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Disabled',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = null,
        SBQQ__SortOrder__c = 1,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = 'Fixed Price',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'One-time',
        ZVP_Quantity_Increments__c = null,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece, CCO',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Surcharge',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Other[0]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id,
                        ZVP_Pricing_App_Category__c  = 'Other'
    ),
    new Product2(
        ProductCode = 'Processing_Handling_Fee',
        Name = 'Processing and Handling Fee',
        Family = 'Other',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Charity, Dining, Entertainment/Retail, Standard, Frequency Incentive, Valpak Piece, CCO',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = 0,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = true,
        ZVP_Product_Type__c = 'Miscellaneous[4]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleNo.Id
    ) ,
    new Product2(
        ProductCode = 'CL-Processing_Handling_Fee',
        Name = 'Processing and Handling Fee',
        Family = 'Other',
        IsActive = true,
        QuantityUnitOfMeasure = null,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 0,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 0,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard, Dining, CCO',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = 0,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Miscellaneous[4]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CTCONVIRZA',
        Name = 'Call Tracking',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 5,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Clipper Call Tracking',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'CallTracking[3]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-INDIG',
        Name = 'Insert - Digest Size',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp Digest [03]',
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 59,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ), 
    new Product2(
        ProductCode = 'CL-ONPAGE',
        Name = 'Clipp On Page',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Allowed',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Tabs',
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SortOrder__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = 'Fixed Price',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = true,
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = true,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-FCOVER',
        Name = 'Front Cover',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01]',
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 40,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-FP',
        Name = 'Full Page',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Allowed',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01]',
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 41,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id,
                        ZVP_Pricing_App_Category__c = 'Clipp'
    ),
    new Product2(
        ProductCode = 'CL-BCOVER',
        Name = 'Back Cover',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SortOrder__c = null,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = null,
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01]',
        ZVP_Commissionable__c = true,
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 45,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-DIGITAL',
        Name = 'ValpakClipp Digital',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BillingFrequency__c = null,
        SBQQ__BillingType__c = null,
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Allowed',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Tabs',
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SortOrder__c = 5,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = 'Fixed Price',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1,
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = null,
        ZVP_Commissionable__c = false,
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Versioning__c = false,
        ZVP_Send_to_VPO__c = false,
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-2PS',
        Name = '2 Page Spread',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Allowed',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01]',
        ZVP_Default_Commission_Group__c = 'On Page 2 Page Spread',
        ZVP_Allow_in_Ad_Request__c = 44,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-HHP',
        Name = 'Half Page',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Allowed',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01]',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 43,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id,
                        ZVP_Pricing_App_Category__c  = 'Clipp'
    ),
    new Product2(
        ProductCode = 'CL-OFFPAGE',
        Name = 'Clipp Off Page',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = 'Always',
        SBQQ__ConfigurationType__c = 'Allowed',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Tabs',
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SortOrder__c = 2,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionPricing__c = 'Fixed Price',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = true,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = null,
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LOCFLAVOR',
        Name = 'Clipp Online Coupon',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1,
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Line_Needs_Sales_Line_Header__c = false,
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = null,
        ZVP_Default_Commission_Group__c = 'Clipper Online Coupon',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-WFC',
        Name = 'Wrap Front Cover',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Brands_Allowed__c = 'Save [16]',
        ZVP_Default_Commission_Group__c = 'Wrap',
        ZVP_Allow_in_Ad_Request__c = 60,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-WBC',
        Name = 'Wrap Back Cover',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Brands_Allowed__c = 'Save [16]',
        ZVP_Default_Commission_Group__c = 'Wrap',
        ZVP_Allow_in_Ad_Request__c = 61,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-WP02',
        Name = 'Wrap Page 2',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Brands_Allowed__c = 'Save [16]',
        ZVP_Default_Commission_Group__c = 'Wrap',
        ZVP_Allow_in_Ad_Request__c = 62,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-WP03',
        Name = 'Wrap Page 3',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Brands_Allowed__c = 'Save [16]',
        ZVP_Default_Commission_Group__c = 'Wrap',
        ZVP_Allow_in_Ad_Request__c = 63,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-WTPS',
        Name = 'Wrap Two Page Spread',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__ConfigurationEvent__c = null,
        SBQQ__ConfigurationType__c = null,
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Quantity_Increments__c = 1000,
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Brands_Allowed__c = 'Save [16]',
        ZVP_Default_Commission_Group__c = 'Wrap',
        ZVP_Allow_in_Ad_Request__c = 64,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) , 
    new Product2(
        ProductCode = 'CL-CI8P',
        Name = 'Center Insert 8 Panels',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01], Clipp Dining Guide [08], Parade of Homes [12], Prestigious Living [13]',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 66,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LI2P',
        Name = 'Custom Loose Insert 2 Pages',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01], Clipp Dining Guide [08], Parade of Homes [12], Prestigious Living [13]',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 65,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LDPC',
        Name = 'LDP-C Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01], Clipp Dining Guide [08], Parade of Homes [12], Prestigious Living [13]',
        ZVP_Default_Commission_Group__c = 'LDP - C',
        ZVP_Allow_in_Ad_Request__c = 89,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LDPV',
        Name = 'LDP-V Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'LDP - V',
        ZVP_Allow_in_Ad_Request__c = 91,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-VEIP',
        Name = 'Vertical Extended Inside Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01], Clipp Dining Guide [08], Parade of Homes [12], Prestigious Living [13]',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 87,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-EIP',
        Name = 'Extended Inside Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01], Clipp Dining Guide [08], Parade of Homes [12], Prestigious Living [13]',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 86,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-JIP',
        Name = 'Jumbo Inside Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01], Clipp Dining Guide [08], Parade of Homes [12], Prestigious Living [13]',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 88,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-VEM',
        Name = 'Vertical Extended Menu',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Brands_Allowed__c = 'Clipp [01], Clipp Dining Guide [08], Parade of Homes [12], Prestigious Living [13]',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 67,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) ,
    new Product2(
        ProductCode = 'CL-HS',
        Name = 'Half Sheet',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Save Insert',
        ZVP_Allow_in_Ad_Request__c = 69,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-MS',
        Name = 'Mega Sheet',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Save Insert',
        ZVP_Allow_in_Ad_Request__c = 70,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-VS',
        Name = 'Value Sheet',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Save Insert',
        ZVP_Allow_in_Ad_Request__c = 71,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-BF',
        Name = 'Big Four',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Save Insert',
        ZVP_Allow_in_Ad_Request__c = 68,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-PP',
        Name = 'Premium Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Save Insert',
        ZVP_Allow_in_Ad_Request__c = 85,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-PS',
        Name = 'Premium Sheet',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Save Insert',
        ZVP_Allow_in_Ad_Request__c = 72,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-SP',
        Name = 'Standard Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Save Insert',
        ZVP_Allow_in_Ad_Request__c = 84,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) ,
    new Product2(
        ProductCode = 'CL-LDPD',
        Name = 'LDP Digest Size',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'LDP - D',
        ZVP_Allow_in_Ad_Request__c = 90,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LDPP',
        Name = 'Clipp LDP Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Tabs',
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-TOAP',
        Name = 'Third of Page (1/3)',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page 1/3 Page',
        ZVP_Allow_in_Ad_Request__c = 42,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LDPVE',
        Name = 'LDP-V Express Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'LDP - V',
        ZVP_Allow_in_Ad_Request__c = 92,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CCODEAL',
        Name = 'CCO Deal',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'CCO',
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-SMARTDISP',
        Name = 'ADvantage Connect',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Digital',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id,
                        ZVP_Pricing_App_Category__c = 'Digital'
    ),
    new Product2(
        ProductCode = 'CL-CTV',
        Name = 'Connected TV',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Digital',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-MISC',
        Name = 'Clipp Misc Charge',
        Family = 'Other',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per unit',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__BillingType__c = 'Advance',
        SBQQ__ChargeType__c = 'Recurring',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Misc Charge',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'Miscellaneous[4]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-SMARTDISPWLP',
        Name = 'Digital Display with Landing Pages',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = null,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = null,
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Digital',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) ,
    new Product2(
        ProductCode = 'CL-LDPD',
        Name = 'LDP Digest Size',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'LDP - D',
        ZVP_Allow_in_Ad_Request__c = 90,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LDPP',
        Name = 'Clipp LDP Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Tabs',
        SBQQ__PriceEditable__c = false,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = null,
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-TOAP',
        Name = 'Third of Page (1/3)',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page 1/3 Page',
        ZVP_Allow_in_Ad_Request__c = 42,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LDPVE',
        Name = 'LDP-V Express Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'LDP - V',
        ZVP_Allow_in_Ad_Request__c = 92,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CCODEAL',
        Name = 'CCO Deal',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Promos_Allowed__c = 'CCO',
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-SMARTDISP',
        Name = 'ADvantage Connect',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Digital',
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CTV',
        Name = 'Connected TV',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Digital',
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-MISC',
        Name = 'Clipp Misc Charge',
        Family = 'Other',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per unit',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__BillingType__c = 'Advance',
        SBQQ__ChargeType__c = 'Recurring',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Misc Charge',
        ZVP_Product_Type__c = 'Miscellaneous[4]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) , 
    new Product2(
        ProductCode = 'CL-SMARTDISPWLP',
        Name = 'Digital Display with Landing Pages',
        Family = 'Clipper Digital',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -15,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper Digital',
        ZVP_Product_Type__c = 'DigitalProducts[6]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CC',
        Name = 'Client Copies',
        Family = 'Other',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__BillingType__c = 'Advance',
        SBQQ__ChargeType__c = 'Recurring',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 0,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Client Copies',
        ZVP_Product_Type__c = 'Other[0]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CWC',
        Name = 'Cover Wrap Card',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Start Date',
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 46,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-FPDIG',
        Name = 'Full Page Digest',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 54,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-HHPDIG',
        Name = 'Half Page Digest',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 56,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-TOAPDIG',
        Name = 'Third of a Page (1/3) Digest',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page 1/3 Page',
        ZVP_Allow_in_Ad_Request__c = 55,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) , 
    new Product2(
        ProductCode = 'CL-2PSDIG',
        Name = '2 Page Spread Digest',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page 2 Page Spread',
        ZVP_Allow_in_Ad_Request__c = 57,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-BCOVERDIG',
        Name = 'Back Cover Digest',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 58,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-FCOVERDIG',
        Name = 'Front Cover Digest',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 53,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-FCOVERSP',
        Name = 'Front Cover Specialty',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 47,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) ,
    new Product2(
        ProductCode = 'CL-FPSP',
        Name = 'Full Page Specialty',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 48,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-HHPSP',
        Name = 'Half Page Specialty',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 50,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-2PSSP',
        Name = '2 Page Spread Specialty',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page 2 Page Spread',
        ZVP_Allow_in_Ad_Request__c = 51,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-BCOVERSP',
        Name = 'Back Cover Specialty',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page',
        ZVP_Allow_in_Ad_Request__c = 52,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-TOAPSP',
        Name = 'Third of Page (1/3) Specialty',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__OptionLayout__c = 'Sections',
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'On Page 1/3 Page',
        ZVP_Allow_in_Ad_Request__c = 49,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-IJIP',
        Name = 'Integrated Jumbo Inside Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 83,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) , 
    new Product2(
        ProductCode = 'CL-IVEIP',
        Name = 'Integrated Vertical Extended Inside Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 82,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-ICI8P',
        Name = 'Integrated Center Insert 8 Panels',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 77,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-ILI2P',
        Name = 'Integrated Custom Loose Insert 2 Pages',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 76,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-IEIP',
        Name = 'Integrated Extended Inside Postcard',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 81,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-IVEM',
        Name = 'Integrated Vertical Extended Menu',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Printed Pieces',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Off Page Insert',
        ZVP_Allow_in_Ad_Request__c = 78,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-LDP_Postage',
        Name = 'LDP Postage',
        Family = 'Clipper Print',
        IsActive = true,
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__ChargeType__c = 'One-Time',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        ZVP_Invoice_Offset_Number_Days__c = -10,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard,Dining,CCO',
        ZVP_Default_Commission_Group__c = 'Clipper Postage',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'Print[1]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CSILS',
        Name = 'CSI Non Envelope format',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__BillingType__c = 'Advance',
        SBQQ__ChargeType__c = 'Recurring',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper CSI',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'Other[0]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ),
    new Product2(
        ProductCode = 'CL-CSIMM',
        Name = 'CSI Envelope format',
        Family = 'Clipper Print',
        IsActive = true,
        QuantityUnitOfMeasure = 'Each',
        SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
        SBQQ__AssetConversion__c = 'One per quote line',
        SBQQ__BlockPricingField__c = 'Quantity',
        SBQQ__BillingType__c = 'Advance',
        SBQQ__ChargeType__c = 'Recurring',
        SBQQ__DefaultQuantity__c = 1,
        SBQQ__PriceEditable__c = true,
        SBQQ__PricingMethod__c = 'List',
        ZVP_Quantity_Increments__c = 1000,
        SBQQ__QuantityScale__c = 3,
        SBQQ__SubscriptionBase__c = 'List',
        SBQQ__SubscriptionTerm__c = 1,
        SBQQ__SubscriptionType__c = 'Renewable',
        ZVP_Invoice_Offset_Number_Days__c = -8,
        ZVP_Deadline_Type__c = 'OffPage',
        ZVP_Promos_Allowed__c = 'Standard',
        ZVP_Default_Commission_Group__c = 'Clipper CSI',
        ZVP_Allow_in_Ad_Request__c = null,
        ZVP_Product_Type__c = 'Other[0]',
                        blng__billingRule__c = billingRule.Id,
                        blng__RevenueRecognitionRule__c = revenueRule.Id,
                        blng__TaxRule__c = taxRuleYes.Id
    ) 

                };
 


        // Insert Products
        if(!products.isEmpty()){
            insert products;
            System.debug(products.size() + ' products inserted.');
        }

        // Create Pricebook Entries
        List<PricebookEntry> pbes = new List<PricebookEntry>();
        string autoAdReqAllowProdCodes = 'CP44, DAP44-C, CL-HHp, CL-FP, SOLO_Postcard_6x9_Saturated'; // Comma-separated product codes that allow auto ad requests
        for(Product2 p : products){
            boolean isAutoAdReq = false;
            if ( autoAdReqAllowProdCodes.contains(p.ProductCode) ){
                isAutoAdReq = true;
            }
            pbes.add(new PricebookEntry(
                Pricebook2Id = Test.getStandardPricebookId(),
                Product2Id = p.Id,
                UnitPrice = 0,
                IsActive = true,
                ZVP_Auto_Ad_Request_Case__c = isAutoAdReq,
                ZVP_ATGExternalId__c = p.Id
            ));
        }
        insert pbes;

        // Product Bundles (using lists instead of delimited strings)
        List<SBQQ__ProductOption__c> productOptions = new List<SBQQ__ProductOption__c>();
        productOptions.addAll(createBundle(new List<String>{'CP44','CP44_Local','CP44_Outbound','CP44_BLK','CP44_EXT'}));
        productOptions.addAll(createBundle(new List<String>{'CP44-C','CP44-C_Local','CP44-C_Outbound','CP44-C_BLK','CP44-C_EXT'}));
        productOptions.addAll(createBundle(new List<String>{'DAP44-C','DAP44-C_Local','DAP44-C_Outbound','DAP44-C_EXT','DAP44-C_Postage'}));
        productOptions.addAll(createBundle(new List<String>{'CL-ONPAGE','CL-HHP','CL-LOCFLAVOR','CL-Processing_Handling_Fee'}));
        productOptions.addAll(createBundle(new List<String>{'CL-OFFPAGE','CL-IJIP','CL-LOCFLAVOR'}));
        productOptions.addAll(createBundle(new List<String>{'CL-OFFPAGE','CL-IJIP','CL-LOCFLAVOR'}));
        productOptions.addAll(createBundle(new List<String>{'CL-DIGITAL','CL-SMARTDISP'}));

        productOptions.addAll(createBundle(new List<String>{'Wrapper_SOLO','SOLO_Postcard_6x9_Saturated','SOLO_Postage_Saturated','SOLO_Creative_Design'}));
        productOptions.addAll(createBundle(new List<String>{'Wrapper_Bundle_Single_Panel_Dig','CP44','CP44_Local','CP44_Outbound'}));
       

        // Add more bundles as needed...

        insert productOptions;
        System.debug(productOptions.size() + ' product options inserted.');
    }

    // Refactored bundle creation
    public static List<SBQQ__ProductOption__c> createBundle(List<String> productCodes){
        List<SBQQ__ProductOption__c> prodOpts = new List<SBQQ__ProductOption__c>();
        for(Integer i = 1; i < productCodes.size(); i++){
            String parentCode = productCodes[0];
            if ( productCodes[0] == 'Wrapper_Bundle_Single_Panel_Dig' && i >= 2 ) 
                parentCode = productCodes[1]; // Set the second product as parent for options after the first two
            String childCode = productCodes[i];
            String distType;
            Product2 p = util.getProductbyCode(childCode);

            if ( p.ZVP_is_Desoto_Scenario_Req__c == false){
                if(childCode.contains('_Local')) distType = 'Local';
                if(childCode.contains('_Outbound') || childCode.startsWith('CL-')) distType = 'Outbound';
            }

            if(childCode == 'CL-CCODEAL' || childCode == 'CL-LOCFLAVOR' ) 
                distType = null;
            Boolean isAggregateQty = false;
            if ( distType != null ) isAggregateQty = true;

            prodOpts.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = Util.getProductbyCode(parentCode).Id,
                SBQQ__Number__c = i,
                SBQQ__OptionalSKU__c = Util.getProductbyCode(childCode).Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = childCode == 'CP44' ? true : false, // Select CP44 by default in its bundle
                ZVP_Distribution_Type__c = distType,
                ZVP_Aggregate_Quantity__c = isAggregateQty ,
                SBQQ__Type__c = 'Related Product'
            ));
        }
        return prodOpts;
    }

/***************************************************************************************************/ 

//------------------------------------------------------------------------------------------------//
public static void createRateCards(Account fran){

    List<String> promotions = new List<String>{ 'Standard', 'Dining', 'CCO' };

            // Create a list to hold the Rate Card records
    List<ZVP_Rate_Card__c> rateCards = new List<ZVP_Rate_Card__c>();
    
    //Account fran = [Select Id, Name from Account where AccountNumber = '3920' Limit 1];
    // Query all active products (you can add filters if needed)
    Integer counter = 1;
    List<Product2> lstProd = [SELECT Id, Name, ProductCode, Family, ZVP_Product_Group2__c FROM Product2 WHERE IsActive = TRUE];
    system.debug('Products Count:' + lstProd.size());
    for (Product2 p : lstProd) {
        Decimal qty = 1;
        if ( p.Family == 'Valpak Print' ){
            qty = 10000;
        }else if ( p.ZVP_Product_Group2__c == 'Clipp OnPage' ){
            qty = 50000;
            
        }else if ( p.ZVP_Product_Group2__c == 'Clipp OffPage' ){
            qty = 5000;
            
        }
        for (String pro : promotions) {
            rateCards.add(
                new ZVP_Rate_Card__c(
                    Name = 'RC-' + p.ProductCode + '-' + pro + '-' + counter++,
                    ZVP_Product__c = p.Id,
                    ZVP_Discount_Promo__c = pro,
                    ZVP_Franchise_Account__c = fran.id,
                    ZVP_Rate__c = 10.11,
                    ZVP_Percentage_Rate__c = 1,
                    ZVP_Rate_Per_Qty__c = 1000,
                    ZVP_Start_Date__c = Date.newInstance(2019, 1, 1),
                    ZVP_End_Date__c = Date.newInstance(2999, 12, 31),
                    ZVP_From_Quantity__c = qty,
                    ZVP_To_Quantity__c = 99999999,
                    ZVP_From_Frequency__c = 1,
                    ZVP_To_Frequency__c = 999,
                    ZVP_Rate_Card_Approval_Required__c = false
                )
            );
        }   // Promos
    }   // Products
    system.debug('Rate Card Record To Insert' + rateCards.size());

    // Insert all Rate Card records at once
    if ( rateCards.size() > 0){
        
        insert rateCards;
    }
        

    System.debug('Created ' + rateCards.size() + ' Rate Card records.');
    /*
    system.debug('Rate Cards:' + [SELECT Id,Name, ZVP_Rate_Card_Franchise_Num__c, 
                        ZVP_Product_Code__c, ZVP_Discount_Promo__c, ZVP_Rate__c 
                        from ZVP_Rate_Card__c ]);

    */
    }   // Rate Cards
//------------------------------------------------------------------------------------------------//   
    public static void createProjectons(Account fran, Integer numJobs, Integer job){

        Boolean isClipper = fran.ZVP_Acct_Sales_Org_571__c; // if this is True is Clipper Mailer

       sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef intfdata = new sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef();
        intfdata.franNtas = new List<sfRest_FranchiseNTADefinitions_Interface.franNTAdata>();
        intfdata.franNtaRoutes = new List<sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata>();
        // Create 5 NTAs A1-A5 for Franchise
        for ( integer i = 1; i <= 5; i++){
            sfRest_FranchiseNTADefinitions_Interface.franNTAdata nta1 = new sfRest_FranchiseNTADefinitions_Interface.franNTAdata();
            nta1.FRANCHISE = fran.ZVP_External_Id__c;
            nta1.NTA = 'A' + i;
            nta1.NTA_STATUS = 'A';
            nta1.PRIM_ZIPCD = '3373' + i;
            nta1.NTA_NAME = 'Test ' + nta1.NTA;
            nta1.LONGITUDE_X = 0.6758;
            nta1.LATITUDE_Y = 44.0012133;
            nta1.NTA_QTY = 10000;
            nta1.EXTERNAL_ID = '00001'; // Book
            
            intfdata.franNtas.add(nta1);

            if ( isClipper ) {
                for ( integer j = 1; j <= 3; j++){
                    sfRest_FranchiseNTADefinitions_Interface.franNTAdata nta2 = new sfRest_FranchiseNTADefinitions_Interface.franNTAdata();
                    nta2.FRANCHISE = nta1.FRANCHISE;
                    nta2.NTA = nta1.NTA + j;
                    nta2.NTA_STATUS = 'A';
                    nta2.NTA_NAME = nta1.NTA_NAME + ' ' + j;
                    nta2.PARENT_NTA = nta1.NTA;
                    nta2.NTA_QTY = 5000;
                    intfdata.franNtas.add(nta2);
                }
            }

            

        }
        Integer k = 1;
        for ( sfRest_FranchiseNTADefinitions_Interface.franNTAdata ntad: intfdata.franNtas){
            sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata ntaR2 = new sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata();
            ntaR2.FRANCHISE = ntad.FRANCHISE;
            ntaR2.NTA = ntad.NTA;
            ntaR2.ZIP_CODE = ntad.PRIM_ZIPCD;
            ntaR2.CARRIER_RT = 'R0' + k;
            ntaR2.CARR_COUNT =  k * 100;
            ntaR2.TXJCD = '00001399' + k;
            
            intfdata.franNtaRoutes.add(ntaR2);
            k = k + 1;
        }
        
         sfRest_FranchiseNTADefinitions_Interface.IntfPost(fran.ZVP_External_Id__c, intfdata);
        sfRest_FranchiseNTADefinitions_Interface.IntfPost(fran.ZVP_External_Id__c, intfdata);   // Call 2nd Time to Get Update the Code Coverage

         // Create Jobs for this Market
         List<ZVP_Job__c> jobs = new List<ZVP_Job__c>();
        Date startDate = system.today();
        for(Integer i = 0; i < numJobs; i++) {
            jobs.add(new ZVP_Job__c(
                Name = (job + i).format().replace(',','') ,
                ZVP_Country__c = 'US',
                ZVP_Franchise__c = fran.Id,
                ZVP_InsDeadline_DT__c = Datetime.now().addMinutes(720),
                ZVP_JobQuantity__c = 50000,
                ZVP_JobStatus__c = 'Approved[1]',
                ZVP_MP_CYCLE__c = 100,
                ZVP_MP_MONTH__c = startDate.month(),
                ZVP_MP_YEAR__c = startDate.year(),
                ZVP_MailDate__c = startDate,
                ZVP_NumberofNTAs__c = 5,
                ZVP_ONPAGE_LEGACY_PRN_DLN__c = system.today().addDays(-1),
                ZVP_OPP_LEGACY_PRN_DLN__c = system.today().addDays(-1)
            ));
            startDate = startDate.addMonths(1);
        }

        insert jobs;

        // Crate Job NTAs for this Market
         List<ZVP_JobNTA__c> zVPJobNTAs = new List<ZVP_JobNTA__c>();

        for (ZVP_Job__c j: jobs){
            for ( ZVP_FranchiseNTA__c n: [Select id, Name,ZVP_NTA__c, ZVP_Legacy_Id__c from ZVP_FranchiseNTA__c where ZVP_Franchise__c = :fran.Id]){
         zVPJobNTAs.add(new ZVP_JobNTA__c(
                    Name = j.name + '-' + n.ZVP_NTA__c,
                    ZVP_Env_MATNR__c = 'E00001',
                    ZVP_JOBNTA_Status__c = 'Approved[1]',
                    ZVP_Job__c = j.Id,
                    ZVP_NTA_Desc__c = 'Test NTA:' + n.Name,
                    ZVP_NTA_Qty__c = 10000,
                    ZVP_Legacy_Issue__c = '09999-12-35',
                    ZVP_Projected_Quantity__c = 12500,
                    ZVP_NTA__c = n.ZVP_NTA__c
            ));
            }
        }

        insert zVPJobNTAs;

    }
//------------------------------------------------------------------------------------------------//    
    public static SBQQ__Quote__c createQuote( String bundleProducts){
        SBQQ__Quote__c qt = new SBQQ__Quote__c();
        // Now Create Quote for Prospect
        Account pros = [Select id, Name from Account where Type = 'Prospect' Limit 1];

        // Create Variant Record for Standard Promo
        ZVP_Variant__c var = new ZVP_Variant__c();
        var.ZVP_Start_Date__c = date.newInstance(2020, 01, 01);
        var.ZVP_End_Date__c = date.newInstance(2099, 12, 31);
        var.ZVP_From_Quantity__c = 1;
        var.ZVP_To_Quantity__c = 99999;
        var.ZVP_Default__c = true;
        var.ZVP_Product__c = util.getProductbyCode('CP44').Id;
        var.ZVP_Promotion__c = 'Standard';
        var.ZVP_Variant__c = 'Standard Printing Price [1]';
        insert var;
       
        // Create Desoto Bundle
         
        SingleRequestMock fakeResponse = new SingleRequestMock(200, 'OK', '{"ScenarioName":"Test-DesotName","MailDate":"11/17/2025 12:00:00 AM",' +
                 '"CreatedBy":"Test","IssueCode":"00001-11-25","InsertCode":"IPJ","InsertDescription":"TestDesc","DMIHomeCount":65000}', null);
        Test.setMock(HttpCalloutMock.class, fakeResponse);

        
        Set<String> prodCodesReq = new Set<String>(bundleProducts.split(','));
        
        List<PricingAppController.productCart> cartItems = new List<PricingAppController.productCart>();

        for ( Product2 prod : [Select Id, ProductCode from Product2 where ProductCode IN :prodCodesReq] ){

            PricingAppController.productCart pc = new PricingAppController.productCart();
            pc.productCode = prod.ProductCode;
            pc.startDate = date.today();
            pc.promotion = 'Standard';
            pc.discountPer = 0;
            pc.numberofMailings = 1;
            switch on prod.ProductCode {
                
                when 'CL-HHP' {
                    pc.quantity = 100000;
                    pc.discountPer = 5;
                    pc.numberofMailings = 2;

                     List<PricingAppController.distverJobNTA> lstdistverJobNTA = new List<PricingAppController.distverJobNTA>();
                    for ( ZVP_JobNTA__c jn : [select Id, Name, ZVP_Job__r.Name, ZVP_NTA__c , 
                                ZVP_Job__r.ZVP_Franchise__r.AccountNumber  ,
                                ZVP_Job__r.ZVP_Franchise__c,
                                ZVP_Franchise_NTA__c, ZVP_Job__r.ZVP_MailDate__c,
                                ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                                ZVP_NTA_Qty__c,
                                ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c 
                            from ZVP_JobNTA__c 
                            where ZVP_Job__r.Name = '666222'] ){
                        PricingAppController.distverJobNTA dvj = new PricingAppController.distverJobNTA();
                        dvj.Version = 'CV-' + prod.ProductCode;
                        dvj.jobNTAName = jn.Name;
                        lstdistverJobNTA.add(dvj);
                       // clippMailingFranid = jn.ZVP_Job__r.ZVP_Franchise__c;
                    }
                    pc.distribution = lstdistverJobNTA;
                }
                
                when  'Wrapper_Bundle_Single_Panel_Dig' {      
                    pc.quantity = 30000;
                    pc.discountPer = 10;
                    // Pass CP44 Job NTAs for Distribution Version Creation in Calculate Rates Method
                    List<PricingAppController.distverJobNTA> lstdistverJobNTA = new List<PricingAppController.distverJobNTA>();
                    for ( ZVP_JobNTA__c jn : [select Id, Name, ZVP_Job__r.Name, ZVP_NTA__c , 
                                ZVP_Job__r.ZVP_Franchise__r.AccountNumber  ,
                                ZVP_Job__r.ZVP_Franchise__c,
                                ZVP_Franchise_NTA__c, ZVP_Job__r.ZVP_MailDate__c,
                                ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                                ZVP_NTA_Qty__c,
                                ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c 
                            from ZVP_JobNTA__c 
                            where ZVP_Job__r.Name = '666111'] ){
                        PricingAppController.distverJobNTA dvj = new PricingAppController.distverJobNTA();
                        dvj.Version = 'V-' + prod.ProductCode.left(20) ;
                        dvj.jobNTAName = jn.Name;
                        lstdistverJobNTA.add(dvj);
                        //valpakMailingFranid = jn.ZVP_Job__r.ZVP_Franchise__c;
                    }
                    pc.distribution = lstdistverJobNTA;
                }
               // when 'DAP44-C' {
                //    pc.quantity = 100000;
               // }
                when 'CL-SMARTDISP' {
                    pc.quantity = 100;
                }
                   
                when 'Artwork_Initiation_Fee' {
                    pc.quantity = 1;
                }
                     
                when 'CL-IJIP' {
                    pc.quantity = 65000;
                }
                when else {
                    continue;
                }
            }
            
            cartItems.add(pc);
        }
        List<PricingAppController.productCart> updatedCart = PricingAppController.calculateRatesforCart(cartItems, 'Calculate', 'Test', null);
        system.debug('updatedCart==>' + JSON.serialize( updatedCart));
        
       
        String qtmsg = PricingAppController.createQuote(cartItems, pros.Id);
        system.debug('qtmsg==>' + qtmsg);      
        if ( qtmsg.contains('Success') ) {
           qt = [select id, Name from SBQQ__Quote__c  limit 1][0];
        }

        return qt;
       
        
/*
        
        // Start Fill Up L1-L3 Quote Lines as per User Input Requests
        List<SBQQ__QuoteLine__c> L1quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L2quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L3quoteLines = new LIst<SBQQ__QuoteLine__c>();
         Id headerProductId;
        String headerProductCode ;
        Id lineProductId;
        String lineProductCode;
        Integer Line_number = 0;

        // Create Valpak Bundle
        Id quoteId =  SimpleQuoteController.CreateOpptandQuote(pros.Id, 1, null);

        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('SBQQ__ProductOption__c') +
                ' ,SBQQ__ConfiguredSKU__r.Name,SBQQ__ConfiguredSKU__r.ProductCode, SBQQ__OptionalSKU__r.Name, SBQQ__OptionalSKU__r.ProductCode' +
                ' ,SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c, SBQQ__OptionalSKU__r.Family ' +
                ' , SBQQ__OptionalSKU__r.ZVP_is_Desoto_Scenario_Req__c' + 
                ' FROM  SBQQ__ProductOption__c ' + ' where SBQQ__ConfiguredSKU__r.IsActive = true ' +
                'order by SBQQ__ConfiguredSKU__c, SBQQ__Number__c ';

        List<SBQQ__ProductOption__c> prodOptions =  Database.query(soql);

        Map<String, List<SObject>> mapProdOpt = CPQ_Utils.getMapWithListFromSObjectListPropAny(prodOptions,'SBQQ__ConfiguredSKU__c');


        SBQQ__Quote__c Quote = [ select id, Name, SBQQ__PriceBook__c, CurrencyIsoCode ,ZVP_Run_Calculator_Now__c,
                    SBQQ__Account__r.ZVP_Franchise__c, ZVP_Account_Name__c,
                    SBQQ__Account__r.ZVP_Franchise__r.AccountNumber,
                    ZVP_Is_New_Client_for_Artwork__c, ZVP_Franchise_Status__c
                    from SBQQ__Quote__c
                        where id = :quoteId];

         Map<Id,PricebookEntry> pbeMap = new Map<Id,PricebookEntry>();
        for ( PricebookEntry pe: [select  id, Name, Product2Id
                            from PricebookEntry 
                            where Pricebook2Id = :Quote.SBQQ__PriceBook__c
                            and CurrencyIsoCode   = 'USD' 
                            and IsActive = true 
                            and Product2.IsActive = true ]){
            pbeMap.put(pe.Product2Id, pe);
        }
        
       
        //String bundleProducts = ; //,SOLO_Postcard_6x9_Saturated';    // These are the Test Quote Bundle Products 
        decimal bundleNumber = 0;
        for( SBQQ__ProductOption__c opt:prodOptions) {
            if ( bundleProducts.contains(opt.SBQQ__OptionalSKU__r.ProductCode) ) {
                    bundleNumber++;
                    headerProductId = opt.SBQQ__ConfiguredSKU__c;
                headerProductCode = opt.SBQQ__ConfiguredSKU__r.ProductCode; 
                if ( opt.SBQQ__OptionalSKU__r.ProductCode.contains('_Local')){  // For Local Options Select Parent Product as Selection
                    lineProductId = opt.SBQQ__ConfiguredSKU__c;
                    lineProductCode = opt.SBQQ__ConfiguredSKU__r.ProductCode; 
                }
                else {
                    lineProductId = opt.SBQQ__OptionalSKU__c;
                    lineProductCode = opt.SBQQ__OptionalSKU__r.ProductCode; 
                }
                
                }   // Cp44
                else {
                    continue;
                }
            
                // Add Level 1 Line (This Could be Wrapper or Print Product)
         
        SBQQ__QuoteLine__c ql1 = SimpleQuoteController.get_newql(Quote, util.getProductbyId(headerProductId));
        ql1.SBQQ__PricebookEntryId__c = pbeMap.get(ql1.SBQQ__Product__c).Id;
        Long currentTimeMillis = System.currentTimeMillis();
        String cloneId1 = Quote.Id + '-' + currentTimeMillis + '-' + Line_number;
        ql1.ZVP_ParentCloneId__c = cloneId1;
        ql1.SBQQ__Number__c = Line_number++;
        L1quoteLines.add(ql1);

        // Add Level 2 Lines (This Could be Print Product or Loc/Outbound Options)
        Id level2_productId;
        
        List<SBQQ__ProductOption__c> lstProdOpt = (LIst<SBQQ__ProductOption__c>) mapProdOpt.get(headerProductId);
        for ( SBQQ__ProductOption__c optChild: lstProdOpt ) {

            system.debug('L1 Opt Sku :' + util.getProductbyId(optChild.SBQQ__OptionalSKU__c));
            if ( pbeMap.get(optChild.SBQQ__OptionalSKU__c) == null)  continue;  // Not Valid Price Book Entry 
            SBQQ__QuoteLine__c ql2 = SimpleQuoteController.get_newql(Quote, util.getProductbyId(optChild.SBQQ__OptionalSKU__c));
            ql2.SBQQ__PricebookEntryId__c = pbeMap.get(ql2.SBQQ__Product__c).Id;
            // If Wrapper and Print Product Pre-selected then set to Not Selected so Program will Select Required
            if ( headerProductCode.contains('Wrapper_') && optChild.SBQQ__OptionalSKU__r.Family.contains('Print') && optChild.SBQQ__Selected__c ){
                optChild.SBQQ__Selected__c = false;
            }
            // Use Opt Quatity if Default Option Selected
            if ( optChild.SBQQ__Selected__c)
                ql2.SBQQ__Quantity__c = optChild.SBQQ__Quantity__c;
            else
                ql2.SBQQ__Quantity__c = 0;

            if ( headerProductCode.contains('Wrapper_')){
                if (optChild.SBQQ__OptionalSKU__r.ProductCode == lineProductCode  ) {
                    // L2 Print Product
                    level2_productId = optChild.SBQQ__OptionalSKU__c;
                    ql2.SBQQ__Quantity__c = 1;
                }
            }		// Wraper
            else {
                // Non Wrapper Lines All
                system.debug('Not Wrapper Line:' + optChild.SBQQ__OptionalSKU__r.ProductCode );
                if (optChild.SBQQ__OptionalSKU__r.ProductCode == lineProductCode  || optChild.SBQQ__ConfiguredSKU__r.ProductCode == lineProductCode ) {
                    if ( optChild.ZVP_Distribution_Type__c == 'Local' )
                        ql2.SBQQ__Quantity__c = 1;
                    if ( optChild.ZVP_Distribution_Type__c == 'Outbound' )
                        ql2.SBQQ__Quantity__c = 1;
                    if ( optChild.SBQQ__OptionalSKU__r.ZVP_is_Desoto_Scenario_Req__c){  // Desoto Product
                        ql2.SBQQ__Quantity__c = 65;
                        ql2.ZVP_Desoto_Scenario__c = 123456;
                    }
                }
               
            }
            if ( ql2.SBQQ__Quantity__c == 0) Continue; // Only Qty > 0 Lines
            ql2.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);

            String cloneId2 = Quote.Id + '-' + currentTimeMillis + '-' + Line_number;
            ql2.ZVP_ParentCloneId__c = cloneId2;
            ql2.SBQQ__Number__c = Line_number++;
            ql2 = simpleQuoteController.set_option_value(ql2, optChild);       // Set all Option Values
            ql2.SBQQ__OptionLevel__c = 1;
            ql2.SBQQ__ListPrice__c = 10;   // Set List Price to 10 for Easy Validation of Rate Card Discount
            
            
           
           

            ql2.ZVP_Aggregated_Quantity__c = ql2.SBQQ__Quantity__c   * optChild.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c;  // Set Aggregated Quantity for Local/Outbound Options


            L2quoteLines.add(ql2);
            
             
 

        //  Add Default ArtWork Initiation Fee for O&O , New Account for 1st Bundle
        if ( Quote.ZVP_Franchise_Status__c == 'Owned & Operated' &&  
            Quote.ZVP_Is_New_Client_for_Artwork__c == true && 
            Quote.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber != '3072' && 
            bundleNumber == 1){
            Id Artwork_Initiation_FeeId = [select id from Product2 where ProductCode = 'Artwork_Initiation_Fee' Limit 1]?.Id;
            if ( Artwork_Initiation_FeeId != null && pbeMap.get(Artwork_Initiation_FeeId) != null ){    // Artwork Fee is Active PBE
                 
                SBQQ__QuoteLine__c ql0 = SimpleQuoteController.get_newql(Quote, util.getProductbyId(Artwork_Initiation_FeeId));
                ql0.SBQQ__PricebookEntryId__c = pbeMap.get(ql0.SBQQ__Product__c).Id;
                Long currentTimeMillis0 = System.currentTimeMillis();
                String cloneId0 = Quote.Id + '-' + currentTimeMillis0 + '-' + Line_number;
                ql0.ZVP_ParentCloneId__c = cloneId0;
                ql0.SBQQ__Number__c = Line_number++;
                L1quoteLines.add(ql0);
            }
        }


        }      // All Opts
        
        try {
            
            SBQQ.TriggerControl.disable();
            Insert L1quoteLines;
            Insert L2quoteLines;
            Insert L3quoteLines;
            SBQQ.TriggerControl.enable();

            // Calc Quote Now
            Quote.ZVP_Run_Calculator_Now__c = !Quote.ZVP_Run_Calculator_Now__c;
            update Quote;

        } catch (Exception e) {
            System.debug(e.getMessage());
            Util.sendMail(UserInfo.getUserEmail(), 'Quote Bundle Creation Failed:' + Quote.Name, e.getMessage());
        }
        
        // Add Distribution too Print Bundles 
        List<ZVP_JobNTA__c> lstJobNTAs = [select Id, Name, ZVP_Job__r.Name, ZVP_NTA__c , 
                        ZVP_Job__r.ZVP_Franchise__r.AccountNumber  ,
                        ZVP_Job__r.ZVP_Franchise__c,
                        ZVP_Franchise_NTA__c, ZVP_Job__r.ZVP_MailDate__c,
                        ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                        ZVP_NTA_Qty__c,
                        ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c 
                    from ZVP_JobNTA__c  ];
        
        List<SBQQ__QuoteLine__c> lstQlAll = (List<SBQQ__QuoteLine__c>) (CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c','', ''));
        Map<String,Sobject> mapQLs = CPQ_Utils.getMapByProp(lstQlAll, 'Id');
 

        QuoteLineTriggerHandler.createSLH_now( CPQ_UTils.getIdSetFromList(lstQlAll, 'Id') )   ;    // Create New SLH if Req

        //Map<string, SObject> mapSLH = CPQ_Utils.getMapByProp( [select Id, Name from ZVP_Sales_Line_Header__c],'Id');
        List<ZVP_Distribution_Version__c> zVPDistributionVersions = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Job_NTA_Selection__c> ntaSelections = new List<ZVP_Job_NTA_Selection__c>();

        for ( SBQQ__QuoteLine__c ql: lstQlAll){
            if ( ql.ZVP_Line_Needs_Sales_Line_Header__c == false) continue;  // Only Lines Needed SLH
            system.debug('Quote Line:' + ql.Name);
            ql.ZVP_Print_Dist_Qty__c = 0;
            string versionName = '';
             
            if ( ql.SBQQ__ProductFamily__c == 'Clipper Print' )
                versionName = 'VClip';
            else if ( ql.SBQQ__ProductFamily__c == 'Valpak Print' )
                versionName = 'VBlue';

          

           ZVP_Distribution_Version__c zVPDistributionVersion = new ZVP_Distribution_Version__c();

           zVPDistributionVersion.ZVP_Bulk_Quantity__c = 0;

           zVPDistributionVersion.ZVP_Pending_Add__c = true;
           zVPDistributionVersion.ZVP_Pending_Bulk_Quantity__c = 0;
           zVPDistributionVersion.ZVP_Pending_Delete__c = false;
           zVPDistributionVersion.ZVP_Pending_Short_Name__c = versionName;
           zVPDistributionVersion.ZVP_Pending_Supplements_Quantity__c = 0;
            zVPDistributionVersion.ZVP_Supplements_Quantity__c = 0;


            zVPDistributionVersion.ZVP_Sales_Line_Header__c = ql.ZVP_sales_Line_Header__c;
            zVPDistributionVersion.ZVP_Short_Name__c = versionName;

            zVPDistributionVersions.add(zVPDistributionVersion);
        }
        insert zVPDistributionVersions;

        for ( SBQQ__QuoteLine__c ql: lstQlAll){
            if ( ql.ZVP_Line_Needs_Sales_Line_Header__c == false) continue;  // Only Lines Needed SLH

           


        for(ZVP_JobNTA__c jobNta : lstJobNTAs) {
            
            ZVP_Job_NTA_Selection__c zVPJobNTASelection = new ZVP_Job_NTA_Selection__c();
           
            zVPJobNTASelection.ZVP_JobNTA__c = jobNta.Id;
    
            

            
            if ( ql.SBQQ__ProductFamily__c == 'Clipper Print' && jobNta.ZVP_Job__r.Name == '666222'){
                   ntaSelections.add(zVPJobNTASelection);
                    zVPJobNTASelection.ZVP_Distribution_Version__c = zVPDistributionVersions[1].Id;
                    zVPJobNTASelection.ZVP_Upsert_Id__c = zVPDistributionVersions[1].Id + '-' + jobNta.Id;
                    ql.ZVP_Print_Dist_Qty__c += jobNta.ZVP_NTA_Qty__c;
                   
                }
                else if ( ql.SBQQ__ProductFamily__c == 'Valpak Print' && jobNta.ZVP_Job__r.Name == '666111'){
                    ntaSelections.add(zVPJobNTASelection);
                    zVPJobNTASelection.ZVP_Distribution_Version__c = zVPDistributionVersions[0].Id;
                    zVPJobNTASelection.ZVP_Upsert_Id__c = zVPDistributionVersions[0].Id + '-' + jobNta.Id;
                    ql.ZVP_Print_Dist_Qty__c += jobNta.ZVP_NTA_Qty__c;
                }
        }

         }       // QL Bundels

        System.debug(LoggingLevel.WARN, 'ntaSelections: ' + ntaSelections);

        insert ntaSelections;
 
        QuoteLineTriggerHandler.SaveFromDistribution = true;
        

        SBQQ.TriggerControl.disable();
            update lstQlAll;
        SBQQ.TriggerControl.enable();

        
       
 
        // Run Calculator 
        quote.ZVP_Run_Calculator_Now__c  = !quote.ZVP_Run_Calculator_Now__c;
        update quote;
        
        util.wait(2000); // Wait for 1 Second
        // Run Calculator  2nd Time
        quote.ZVP_Run_Calculator_Now__c  = quote.ZVP_Run_Calculator_Now__c;
        update quote;

        
        }   // 
        */

    }   // Create Quote
//------------------------------------------------------------------------------------------------//

    public static Order createOrder(){
        SBQQ__Quote__c quote =  [select id, name,SBQQ__StartDate__c, SBQQ__Opportunity2__c,
                        SBQQ__MasterContract__c,
                        SBQQ__MasterContract__r.StartDate,
                        SBQQ__MasterContract__r.EndDate,
                        SBQQ__Type__c,
                        SBQQ__Status__c,
                        SBQQ__Opportunity2__r.StageName,
                        SBQQ__Uncalculated__c, SBQQ__LastCalculatedOn__c  ,
                        ZVP_Run_Calculator_Now__c,
                        SBQQ__Account__r.blng__BillToContact__c,
                        SBQQ__Account__r.blng__BillToContact__r.Email, 
                        SBQQ__Account__r.blng__BillToContact__r.Phone,
                        SBQQ__Account__r.BillingStreet, SBQQ__Account__r.BillingCity, 
                        SBQQ__Account__r.BillingState, SBQQ__Account__r.BillingPostalCode, 
                        SBQQ__Account__r.BillingCountry,
                        SBQQ__Account__r.ZVP_NAIC__c,
                        SBQQ__Account__r.ZVP_Status__c,
                        ZVP_Trade_and_Barter_Description__c,
                        ZVP_Sales_Campaign__r.Name,
                        ZVP_VDA_Exception_Quote__c,
                        SBQQ__Account__c,
                        SBQQ__Account__r.ZVP_Franchise__c,
                        SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Status__c,
                        ZVP_Location_Based_Deal__c,
                        ZVP_Tax_Status__c 
                        from SBQQ__Quote__c limit 1];
      
            Order order = new Order();
            order.AccountId = quote.SBQQ__Account__c;
            order.BillingCity = 'St. Petersburg';
            order.BillingCountry = 'US';
            order.BillingPostalCode = '33701'; 
            order.BillingState = 'FL';
            order.BillingStreet = '312 3rd St S';
            order.CurrencyIsoCode = 'USD';
            order.EffectiveDate = Date.today();
            order.EndDate = Date.today().addMonths(12);
            order.OpportunityId = quote.SBQQ__Opportunity2__c;
            order.Pricebook2Id = Test.getStandardPricebookId();
            order.RecordTypeId = util.getRecordType('ZVP_Franchise_SF_Order');
            order.SBQQ__ContractingMethod__c = 'Single Contract';
            order.SBQQ__PaymentTerm__c = 'Net 30';
            order.SBQQ__PriceCalcStatus__c = 'Not Started';
            order.SBQQ__Quote__c = quote.Id;
            order.SBQQ__RenewalTerm__c = 1;
            order.ShippingCity = 'St. Petersburg';
            order.ShippingCountry = 'US';
            order.ShippingPostalCode = '33701';
            order.ShippingState = 'FL';
            order.ShippingStreet = '312 3rd St S';
            order.Status = 'Draft';
            order.Type = 'New';
            order.ZVP_Contract__c = null;
            order.blng__BillingDayOfMonth__c = '7';

            System.debug(LoggingLevel.WARN, 'order: ' + order);

            insert order;
            return order;

        }
public static List<OrderItem> createOrderItems(     Order order    ) {
        List<OrderItem> orderItems = new List<OrderItem>();
        List<SBQQ__QuoteLine__c> quoteLines = [SELECT Id, Name,SBQQ__StartDate__c, SBQQ__EndDate__c, SBQQ__Quantity__c, SBQQ__Product__r.blng__BillingRule__c, SBQQ__Product__r.blng__TaxRule__c, SBQQ__Product__r.blng__RevenueRecognitionRule__c,
                SBQQ__PricebookEntryId__c, SBQQ__Product__c, SBQQ__BillingFrequency__c, 
                SBQQ__RequiredBy__c,SBQQ__ListPrice__c,
                SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__c, 
                SBQQ__BillingType__c, SBQQ__ChargeType__c, SBQQ__SubscriptionPricing__c, SBQQ__SubscriptionTerm__c, SBQQ__NetPrice__c,
            ZVP_Sales_Line_Header__c,ZVP_Staff_Sales_Header__c
            FROM SBQQ__QuoteLine__c];
        
         for(SBQQ__QuoteLine__c quoteLine : quoteLines) {

            orderItems.add(new OrderItem(
                EndDate = quoteLine.SBQQ__EndDate__c,
                OrderId = order.Id,
                PricebookEntryId = quoteLine.SBQQ__PricebookEntryId__c,
                Product2Id = quoteLine.SBQQ__Product__c,
                Quantity = 1,
                SBQQ__Activated__c = true,
                SBQQ__BillingFrequency__c = quoteLine.SBQQ__BillingFrequency__c,
                SBQQ__BillingType__c = quoteLine.SBQQ__BillingType__c,
                SBQQ__BookingsIndicator__c = 'Include',
                SBQQ__ChargeType__c = quoteLine.SBQQ__ChargeType__c,
                SBQQ__ContractAction__c = 'New',
                SBQQ__ContractingMethod__c = 'Inherit',
                SBQQ__DefaultSubscriptionTerm__c = 1,
                SBQQ__OrderedQuantity__c = quoteLine.SBQQ__Quantity__c,
                SBQQ__ProrateMultiplier__c = 1,
                SBQQ__QuoteLine__c = quoteLine.Id,
                SBQQ__QuotedListPrice__c = quoteLine.SBQQ__ListPrice__c,
                SBQQ__QuotedQuantity__c = quoteLine.SBQQ__Quantity__c,
                SBQQ__Status__c = 'Activated',
                SBQQ__SubscriptionPricing__c = quoteLine.SBQQ__SubscriptionPricing__c,
                SBQQ__SubscriptionTerm__c = quoteLine.SBQQ__SubscriptionTerm__c,
                ServiceDate = quoteLine.SBQQ__StartDate__c,
                UnitPrice = quoteLine.SBQQ__NetPrice__c,
                ZVP_Sales_Line_Header__c = quoteLine.ZVP_Sales_Line_Header__c,
                ZVP_Staff_Sales_Header__c = quoteLine.ZVP_Staff_Sales_Header__c,
                blng__BillableUnitPrice__c = 0,
                blng__BillingRule__c = quoteLine.SBQQ__Product__r.blng__BillingRule__c,
                blng__HoldBilling__c = 'No',
                blng__InvoiceRunProcessingStatus__c = 'Pending Billing',
                blng__InvoiceRunStatusIndex__c = 'Pending Billing',
                blng__LegalEntityReference__c = quoteLine.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__c,
                blng__NextBillingDate__c = Date.today(),
                blng__NextChargeDate__c = Date.today(),
                blng__RevenueRecognitionRule__c = quoteLine.SBQQ__Product__r.blng__RevenueRecognitionRule__c,
                blng__TaxErrorMessage__c = 'This line is not taxable',
                blng__TaxRule__c = quoteLine.SBQQ__Product__r.blng__TaxRule__c,
                blng__TaxStatus__c = 'Warning',
                blng__UniqueId__c = order.Id +   '-' + quoteLine.Id)
            );
        }

        System.debug(LoggingLevel.WARN, 'orderItems: ' + orderItems);

        insert orderItems;
        /*
        for ( OrderItem op: orderItems){
            if ( op.id != orderItems[0].Id )
                op.SBQQ__RequiredBy__c = orderItems[0].Id;
        }
        */
        update orderItems;

        return orderItems;
    }   
//------------------------------------------------------------------------------------------------//


/*
 public class verJobNTA {
        String Version;
        String Name;
        ID Id;
    }
        */
//-----------------------------------------------------------------------------------//
/* List of Products Data Added to Test Classes , If need Have to Add more 
SELECT ProductCode,
    Name,
    Family,
    IsActive,
    
    QuantityUnitOfMeasure,
    SBQQ__AssetAmendmentBehavior__c,
    SBQQ__AssetConversion__c,
    SBQQ__BillingFrequency__c,
    SBQQ__BillingType__c,
    SBQQ__BlockPricingField__c,
    SBQQ__ChargeType__c,
    SBQQ__ConfigurationEvent__c,
    SBQQ__ConfigurationType__c,
    SBQQ__DefaultQuantity__c,
    SBQQ__OptionLayout__c,
    SBQQ__PriceEditable__c,
    SBQQ__PricingMethod__c,
    SBQQ__QuantityScale__c,
    SBQQ__SortOrder__c,
    SBQQ__SubscriptionBase__c,
    SBQQ__SubscriptionPricing__c,
    SBQQ__SubscriptionTerm__c,
    SBQQ__SubscriptionType__c,
    ZVP_Quantity_Increments__c,
    ZVP_Invoice_Offset_Number_Days__c,
    ZVP_Invoice_Offset_From_Date__c,
    ZVP_Line_Needs_Sales_Line_Header__c,
ZVP_Deadline_Type__c,
ZVP_Promos_Allowed__c,
ZVP_Brands_Allowed__c,
ZVP_Commissionable__c,
ZVP_Default_Commission_Group__c,
ZVP_Allow_in_Ad_Request__c  ,
ZVP_Versioning__c,
ZVP_Send_to_VPO__c,
ZVP_Product_Type__c
FROM
    Product2
WHERE IsActive = true
 and (  ZVP_is_Clipper__c = true or ProductCode like 'CP44%' or ProductCode like 'DAP44%' or ProductCode like '%Artwork%' or ProductCode like '%Processing%' or ProductCode like '%SOLO%'   )
 
 */

}