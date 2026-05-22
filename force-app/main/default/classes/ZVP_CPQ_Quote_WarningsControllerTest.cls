@isTest
private class ZVP_CPQ_Quote_WarningsControllerTest {
@TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
       testData.createQuoteData();
        //testData.createNTAData(2);
        //testData.createNtaSelectionsForQuote();
        Test.stopTest();
    }
    @IsTest
    public static void test1() {
 
        SBQQ__Quote__c quote = [select id, name from SBQQ__Quote__c limit 1];
     
        Test.startTest();
        //ZVP_CPQ_Quote_WarningsController con = new ZVP_CPQ_Quote_WarningsController(new ApexPages.StandardController(quote));

        PageReference pageRef = Page.ZVP_CPQ_Quote_Warnings;
        pageRef.getParameters().put('Id', String.valueOf(quote.Id));
        Test.setCurrentPage(pageRef);
        ApexPages.StandardController sc = new ApexPages.StandardController(quote);
        ZVP_CPQ_Quote_WarningsController testCont = new ZVP_CPQ_Quote_WarningsController(sc);


        Test.stopTest();
            }
}