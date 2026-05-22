@IsTest
public with sharing class ZVP_QuoteLine_SalesAttributes_Test {
    @TestSetup
    static void setup() {

        
        System.debug('setup');
        Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
      //  testData.createChargentData();
        testData.createQuoteData();

        Test.stopTest();
        
        //insert variants 
        ZVP_Variant__c var = new ZVP_Variant__c();
        var.ZVP_Start_Date__c = date.newInstance(2023, 06, 01);
        var.ZVP_End_Date__c = date.newInstance(2099, 12, 31);
        var.ZVP_From_Quantity__c = 1;
        var.ZVP_To_Quantity__c = 99999;
        //var.ZVP_Product__c = null;
        var.ZVP_Promotion__c = 'Standard';
        var.ZVP_Variant__c = 'Standard Printing Price [1]';
        insert var;
    }

    @IsTest
        static void testSetAttribute() {
            SBQQ__QuoteLine__c qtline = [Select Id , Name, SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c
                from SBQQ__QuoteLine__c 
            where SBQQ__ProductFamily__c = 'Valpak Print'
            and ZVP_Distribution_Type__c = null   
            and (Not SBQQ__ProductCode__c like 'Wrapper%' )  limit 1  ];

            ZVP_Sales_Attributes_Setup__c sas = new ZVP_Sales_Attributes_Setup__c();
            sas.ZVP_Attribute_Key__c = 'Sales Promo' ;
            sas.ZVP_Start_Date__c = date.valueOf('2000-01-01');
            sas.ZVP_End_Date__c = date.valueOf('2099-01-01');
            sas.ZVP_Option_Value__c = 'PlusOne Summer Sale';
            sas.ZVP_Franchise__c = qtline.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c;
            insert sas;

        test.startTest();

        PageReference myVfPage = Page.ZVP_QuoteLine_SalesAttributes;
        Test.setCurrentPage(myVfPage);

        ApexPages.currentPage().getParameters().put('id',qtline.Id);

        ZVP_QuoteLine_SalesAttributesController cont = new ZVP_QuoteLine_SalesAttributesController();
        List<selectOption> selopt = cont.getslsPromo() ;
        cont.save();

        test.stopTest();
    }

}