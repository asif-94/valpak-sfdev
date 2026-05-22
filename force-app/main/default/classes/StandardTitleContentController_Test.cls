@isTest
public class StandardTitleContentController_Test {
	
    @testSetup
    static void Setup(){

        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createQuoteData();

        Test.stopTest();

    }
    
    static testMethod void QuoteTemplateTest() {  
        SBQQ__Quote__c quote = [select Id from SBQQ__Quote__c limit 1]; 
        
        Test.startTest();
        StandardTitleContentController target = new StandardTitleContentController(quote.Id);
        
        // Adding for coverage    
        Boolean ia = target.IsAmendment;
        String t = target.Title;        
        
        Test.stopTest();    
    }
}