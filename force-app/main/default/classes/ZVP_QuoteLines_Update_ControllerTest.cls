@isTest
public with sharing class ZVP_QuoteLines_Update_ControllerTest {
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

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

    }

    @IsTest
    public static void TestQLUpdateReprocess() {
        Contract cont = [ select Id, Name from Contract Limit 1];
        cont.SBQQ__PreserveBundleStructureUponRenewals__c = true;
        update cont;

        SBQQ__Quote__c qt = [select Id, Name , SBQQ__MasterContract__c, SBQQ__Type__c, SBQQ__Status__c 
        from SBQQ__Quote__c  limit 1];
        qt.SBQQ__Type__c = 'Amendment';
        qt.SBQQ__Status__c = 'Draft';
        qt.SBQQ__MasterContract__c = cont.id;
        update  qt;

        SBQQ__Subscription__c subc = [ Select Id, Name from SBQQ__Subscription__c where ZVP_Sales_Line_Header__c <> null ];
        List<SBQQ__QuoteLine__c> lstQl = [Select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c,
            ZVP_Line_Needs_Sales_Line_Header__c,ZVP_Quote_Line_Type__c,
        SBQQ__ProductCode__c,  SBQQ__ProductName__c, SBQQ__StartDate__c, SBQQ__ListPrice__c, SBQQ__Quantity__c, ZVP_Sales_Line_Header__c, 
        SBQQ__RequiredBy__r.SBQQ__Number__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c ,SBQQ__UpgradedQuantity__c, SBQQ__PriorQuantity__c 
        from SBQQ__QuoteLine__c ];
        for ( SBQQ__QuoteLine__c ql: lstQl){
            system.debug('QL: ' + ql);
            ql.SBQQ__PriorQuantity__c  = 0;
            ql.SBQQ__UpgradedSubscription__c = subc.id;
            ql.SBQQ__UpgradedQuantity__c = 10;     // So It will not be New Lines
        }
        update lstQl;




        test.startTest();
            
        PageReference myVfPage = Page.ZVP_QuoteLines_Update;
        Test.setCurrentPage(myVfPage);

        ApexPages.currentPage().getParameters().put('id',qt.id);

        ZVP_QuoteLines_Update_Controller qlc = new ZVP_QuoteLines_Update_Controller();
        List<SBQQ__QuoteLine__c> lstQl2 = [Select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c,
            ZVP_Line_Needs_Sales_Line_Header__c,ZVP_Quote_Line_Type__c,
        SBQQ__ProductCode__c,  SBQQ__ProductName__c, SBQQ__StartDate__c, SBQQ__ListPrice__c, SBQQ__Quantity__c,SBQQ__EffectiveQuantity__c,
        ZVP_Sales_Line_Header__c, 
        SBQQ__RequiredBy__r.SBQQ__Number__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c ,SBQQ__UpgradedQuantity__c
        from SBQQ__QuoteLine__c ];
            for ( SBQQ__QuoteLine__c ql: lstQl2){
                ZVP_QuoteLines_Update_Controller.wrapQuoteLine wql = new ZVP_QuoteLines_Update_Controller.wrapQuoteLine(ql);
                wql.selected = true;
                qlc.wrapQLList.add(wql);
            }


        PageReference myVfPage1 = qlc.processReplace();
        PageReference myVfPage2 = qlc.processDecommission();
        qlc.captureButtonClick();
        qlc.back();
        test.stopTest();


    }
}