@isTest
public with sharing class bkgjob_Batch_QuoteTimeTrackingTest {
  
    //test setup creates a clipper test object and creates an opportunity
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();

        Test.stopTest();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

    }

@IsTest
    public static void testExecute() {
        //update quote last submit for approval
        SBQQ__Quote__c quote = [SELECT Id, ZVP_Last_Submit_for_Approval_Datetime__c FROM SBQQ__Quote__c LIMIT 1];
        quote.ZVP_Last_Submit_for_Approval_Datetime__c = System.now();
        update quote;
        
        Test.startTest();
        bkgjob_Batch_QuoteTimeTracking batch = new bkgjob_Batch_QuoteTimeTracking();
        Database.executeBatch(batch);
        Test.stopTest();
    }
}