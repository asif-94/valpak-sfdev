/**
 * Created by akantipu on 5/20/2020.
 */
@IsTest
private class bkgjob_Quote_Archive_Process_Test {
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        Test.startTest();

        testData.createQuoteData();

        Test.stopTest();
    }
    @IsTest
    static void testBatchCall_1() {

        Test.startTest();
        bkgjob_Quote_Archive_Process bProcess = new bkgjob_Quote_Archive_Process(0,-1);
        Database.executeBatch(bProcess,1);
        Test.stopTest();
    }

    @IsTest
    static void testBatchCall_0() {

        List<SBQQ__Quote__c> lstQt = [select Id, Name, SBQQ__StartDate__c, SBQQ__Type__c,
            SBQQ__Status__c,  SBQQ__Opportunity2__c, 
            ZVP_Days_since_last_Modified__c  
            from SBQQ__Quote__c];
            System.debug('lstQt:' + lstQt);
        Test.startTest();
        
        bkgjob_Quote_Archive_Process bProcess = new bkgjob_Quote_Archive_Process(1,-1);
        bProcess.Archive_Quotes(lstQt);
       // Database.executeBatch(bProcess);
        Test.stopTest();
    }
    @IsTest
    static void testBatchCall_2() {

        Test.startTest();
        bkgjob_Quote_Archive_Process bProcess = new bkgjob_Quote_Archive_Process();
        Database.executeBatch(bProcess);
        Test.stopTest();
    }

}