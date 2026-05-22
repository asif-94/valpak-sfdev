@IsTest
public class VariantCalculatorTest {
   
    @TestSetup
    static void setup() {
        Test.startTest();
        //create quote and accept contract
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createQuoteData();
		Test.stopTest(); //use so limits aren't hit

        testData.manuallyCreateOrder();
        testData.activateOrder();

        //insert variants 
        ZVP_Variant__c var = new ZVP_Variant__c();
        var.ZVP_Start_Date__c = date.newInstance(2023, 06, 01);
        var.ZVP_End_Date__c = date.newInstance(2099, 12, 31);
        var.ZVP_From_Quantity__c = 1;
        var.ZVP_To_Quantity__c = 99999;
        var.ZVP_Default__c = true;
        //var.ZVP_Product__c = null;
        var.ZVP_Promotion__c = 'Standard';
        var.ZVP_Variant__c = 'Standard Printing Price [1]';
        insert var;
    }
    
    @IsTest
    static void qlVariant() {
        system.debug('EB ql Variant test');
        SBQQ__QuoteLine__c ql = [SELECT Id, SBQQ__Product__c
        FROM SBQQ__QuoteLine__c
        WHERE SBQQ__Quantity__c > 0
        LIMIT 1];
        Id recordId = ql.Id;
        string variant;

        ZVP_Variant__c var = [SELECT Id, ZVP_Product__c FROM ZVP_Variant__c LIMIT 1];
        var.ZVP_Product__c = ql.SBQQ__Product__c;
        update var;
        
        system.debug('recordId: ' + recordId);
        variant = VariantCalculator.getVariant('Quote Line', recordId, null);
        system.debug('variant: ' + variant);
    }


    @IsTest
    static void opVariant() {
		system.debug('EB op Variant test');
        OrderItem op = [SELECT Id
        FROM OrderItem
        WHERE Quantity > 0
        LIMIT 1];
        Id recordId = op.Id;
        string variant;

        system.debug('recordId: ' + recordId);
        variant = VariantCalculator.getVariant('Order Product', recordId, null);
        system.debug('variant: ' + variant);

    }
}