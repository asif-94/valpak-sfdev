/**
 * Created by akantipu on 6/2/2020.
 */
@IsTest
private class JobNtaTriggerHandler_Test {

    @TestSetup
    static void setup() {
        Test.startTest();

        QuoteLineTriggerHandler.SaveFromDistribution = true;

        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();

        testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();
        
        
         testData.manuallyCreateOrder();
         testData.activateOrder();


    // force contract creation
    testData.order.SBQQ__Contracted__c = false;
    update testData.order;
    testData.order.SBQQ__Contracted__c = true;
    update testData.order;

        Test.stopTest();
    }

    @IsTest
    static void testJNDeleye() {
        List<ZVP_JobNTA__c> jns = [
                select Id, ZVP_Delete_Flag__c, ZVP_Projected_Quantity__c 
                from ZVP_JobNTA__c
                limit 10        ];
            Integer count = 0;
        for (ZVP_JobNTA__c jn : jns) {
            if ( count == 0){
                jn.ZVP_Delete_Flag__c = true;
            }
            else {
                jn.ZVP_Projected_Quantity__c += 5000;
            }
            
            count++;
        }
        update jns;


    }
}