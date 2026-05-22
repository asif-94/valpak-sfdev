/**
 * Created by akantipu on 11/14/2019.
 */

@IsTest
private class QuoteLineOutputController_Test {

    @TestSetup
    static void setup() {

        test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createQuoteData();
        test.stopTest();

    }


    @IsTest
    static void testBehavior1() {
        test.startTest();
        SBQQ__Quote__c qt = [ Select id from SBQQ__Quote__c limit 1];
        QuoteLineOutputController cout = new QuoteLineOutputController();
        String aurl = cout.getApprovalURL();
        cout.varquoteId = qt.id;
        List<SBQQ__QuoteLine__c> lstQl = cout.getQuoteLines();
        test.stopTest();
    }
}