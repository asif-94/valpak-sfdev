@isTest
public class RolledUpLineColumnContentController_Test {

    @testSetup
    static void Setup() {

        Test.startTest();
        

        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();
        
       Test.stopTest();
    }

    static testMethod void QuoteTemplateTest() {
        SBQQ__Quote__c quote = [select Id from SBQQ__Quote__c limit 1];

        Test.startTest();
        RolledUpLineColumnContentController target = new RolledUpLineColumnContentController(quote.Id);

        // Adding for coverage

        Boolean qlf = target.QuoteLinesFound;
        String cbc = target.ChangedBackgroundColor;
        String ubc = target.UnChangedBackgroundColor;
        target.IsAmendment = true;
        target.UpdateWrappersForAmendment(target.QuoteLineWrappers, target.PreviousQuoteLineWrappers);
        Boolean nql = target.QuoteLineWrappers[0].IsNewQuoteLine;
        Boolean vqc = target.QuoteLineWrappers[0].VisibleQuantityChanged;
        Boolean upc = target.QuoteLineWrappers[0].UnitPriceChanged;
        Boolean vpc = target.QuoteLineWrappers[0].VisiblePriceChanged;



        Boolean sdp = target.QuoteLineWrappers[0].ShowDiscountPromo;
        Boolean sunitprc = target.QuoteLineWrappers[0].ShowUnitPrice;
        Boolean sqty = target.QuoteLineWrappers[0].ShowQuantity;
        Boolean vsubtot = target.QuoteLineWrappers[0].VisibleSubTotalChanged;
        Boolean vsubtot2 = target.QuoteLineWrappers[0].VisibleEstimatedTaxChanged;
        Boolean vsubtot3 = target.QuoteLineWrappers[0].VisibleTotalWithTaxPriceChanged;
        
        String autoRenewMsg = target.autoRenewMessage;

        decimal subtotprc = target.SubTotalPrice;
        Decimal estimatedTax = target.EstimatedTaxPrice;
        Decimal TotalQuotePrice = target.TotalQuotePrice;

        Test.stopTest();

       // System.assertEquals(target.QuoteLines.size(), target.TotalQuotePrice);
       // System.assertNotEquals(null, target.QuoteLineWrappers[0].VisibleQuantity);
      //  System.assert(!target.QuoteLineWrappers[0].ShowAsDistribution);

        String ntasDisplay = '';
        for (RolledUpLineColumnContentController.QuoteLineWrapper first : target.QuoteLineWrappers) {
            for (RolledUpLineColumnContentController.QuoteLineWrapper second : first.ChildLines) {
                for (RolledUpLineColumnContentController.VersionWrapper vers : second.Versions) {
                    for (RolledUpLineColumnContentController.JobWrapper job : vers.Jobs) {
                        ntasDisplay = job.NTAsDisplay;
                        break;
                    }
                }
            }
        }
       // System.assertNotEquals('', ntasDisplay);

    }
    
    static testMethod void QtAmendment() {
        SBQQ__Quote__c quote = [select Id, Name, SBQQ__Type__c from SBQQ__Quote__c limit 1];
        quote.SBQQ__Type__c = 'Amendment';
        update quote;

        Test.startTest();
        RolledUpLineColumnContentController target = new RolledUpLineColumnContentController(quote.Id);

        // Adding for coverage

        Boolean qlf = target.QuoteLinesFound;
        String cbc = target.ChangedBackgroundColor;
        String ubc = target.UnChangedBackgroundColor;
        target.IsAmendment = true;
        target.UpdateWrappersForAmendment(target.QuoteLineWrappers, target.PreviousQuoteLineWrappers);
        Boolean nql = target.QuoteLineWrappers[0].IsNewQuoteLine;
        Boolean vqc = target.QuoteLineWrappers[0].VisibleQuantityChanged;
        Boolean upc = target.QuoteLineWrappers[0].UnitPriceChanged;
        Boolean vpc = target.QuoteLineWrappers[0].VisiblePriceChanged;



        Boolean sdp = target.QuoteLineWrappers[0].ShowDiscountPromo;
        Boolean sunitprc = target.QuoteLineWrappers[0].ShowUnitPrice;
        Boolean sqty = target.QuoteLineWrappers[0].ShowQuantity;
        Boolean vsubtot = target.QuoteLineWrappers[0].VisibleSubTotalChanged;
        Boolean vsubtot2 = target.QuoteLineWrappers[0].VisibleEstimatedTaxChanged;
        Boolean vsubtot3 = target.QuoteLineWrappers[0].VisibleTotalWithTaxPriceChanged;
        
        String autoRenewMsg = target.autoRenewMessage;

        decimal subtotprc = target.SubTotalPrice;
        Decimal estimatedTax = target.EstimatedTaxPrice;
        Decimal TotalQuotePrice = target.TotalQuotePrice;

        Test.stopTest();

       // System.assertEquals(target.QuoteLines.size(), target.TotalQuotePrice);
       // System.assertNotEquals(null, target.QuoteLineWrappers[0].VisibleQuantity);
      //  System.assert(!target.QuoteLineWrappers[0].ShowAsDistribution);

        String ntasDisplay = '';
        for (RolledUpLineColumnContentController.QuoteLineWrapper first : target.QuoteLineWrappers) {
            for (RolledUpLineColumnContentController.QuoteLineWrapper second : first.ChildLines) {
                for (RolledUpLineColumnContentController.VersionWrapper vers : second.Versions) {
                    for (RolledUpLineColumnContentController.JobWrapper job : vers.Jobs) {
                        ntasDisplay = job.NTAsDisplay;
                        break;
                    }
                }
            }
        }
       // System.assertNotEquals('', ntasDisplay);

    }
}