/**
 * Created by akantipu on 5/11/2020.
 */

@IsTest
private class OpportunityLineItemTriggerHandler_Test {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        TestFactory.Setup_NS_TestData();        // NS Data Setup
        Test.StopTest();

    }

    @IsTest
    static void test_updateOpptLine() {
        Test.startTest();
        List<OpportunityLineItem> lstOptLineItems = [select Id, Name
                        from OpportunityLineItem
                        where ZVP_Oppt_Record_Type_Name__c = 'ZVP_National_Sales_Opportunity'];
        for ( OpportunityLineItem ol: lstOptLineItems){
            ol.ZVP_Insert_Price__c = 5;
            ol.ZVP_Print_Price__c = 10;
        }
        update lstOptLineItems;
        Test.StopTest();
    }
}