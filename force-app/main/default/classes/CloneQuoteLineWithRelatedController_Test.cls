@isTest
public class CloneQuoteLineWithRelatedController_Test {
    @testSetup
    static void Setup(){
        Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();
        Test.stopTest();
    }
    @IsTest
    public static void CloneQuoteLineTest() {
        SBQQ__Quote__c quote = [SELECT Id FROM SBQQ__Quote__c limit 1];
        quote.SBQQ__Primary__c = false;
        quote.ZVP_Frequency__c = 2;
        Database.update(quote);        
        List<SBQQ__QuoteLine__c> quoteLinesBefore = [SELECT Id, Name FROM SBQQ__QuoteLine__c Order by SBQQ__Number__c];
        System.debug(LoggingLevel.WARN, 'before lines: ' + JSON.serialize(quoteLinesBefore));
        
        Test.startTest();
        CloneQuoteLineWithRelatedController target = new CloneQuoteLineWithRelatedController(quote.Id);
        List<SelectOption> bundles = target.findListBundles();
        bundles = target.getListBundles();
        target.selectedBundle = quoteLinesBefore[0].Name;
        target.Quote = target.GetQuote(quote.id);
        target.CloneLinesWithRelated();
        Test.stopTest();
    
       // List<SBQQ__QuoteLine__c> quoteLinesAfter= [SELECT Id FROM SBQQ__QuoteLine__c];
       // System.debug(LoggingLevel.WARN, 'after lines: ' + JSON.serialize(quoteLinesAfter));
       // System.assert(quoteLinesAfter.size() > quoteLinesBefore.size() );
    }
    @IsTest
    public static void CloneQuoteLineTest2() {
        SBQQ__Quote__c quote = [SELECT Id FROM SBQQ__Quote__c limit 1];
        List<SBQQ__QuoteLine__c> quoteLinesBefore = [SELECT Id, Name FROM SBQQ__QuoteLine__c Order by SBQQ__Number__c];


        Test.startTest();
            ApexPages.currentPage().getParameters().put('qid', String.valueOf(quote.Id));
            CloneQuoteLineWithRelatedController  target = new CloneQuoteLineWithRelatedController();
            target.selectedBundle = quoteLinesBefore[0].Name;
            target.Quote = target.GetQuote(quote.id);
            target.Quote.ZVP_Frequency__c = 2;
			target.CloneLinesWithRelated();
        Test.stopTest();
    }

    @IsTest
    public static void CloneQuoteLineTest3() {
        SBQQ__Quote__c quote = [SELECT Id, ZVP_Franchise_Account_Number__c FROM SBQQ__Quote__c limit 1];
        List<SBQQ__QuoteLine__c> quoteLinesBefore = [SELECT Id, Name FROM SBQQ__QuoteLine__c Order by SBQQ__Number__c];

        System.debug('Qt Fran:' + quote.ZVP_Franchise_Account_Number__c);

        List<CloneQuoteLineWithRelatedController.jobWrapper> lcljobs2 = new List<CloneQuoteLineWithRelatedController.jobWrapper>();
        for (ZVP_Job__c j: [     select Id , Name ,ZVP_NumberofNTAs__c, ZVP_Mail_Date_Formatted__c, ZVP_MailDate__c, 
                ZVP_InhomeDt1__c,ZVP_MP_Year_Month__c, ZVP_Franchise_ID__c  
                from ZVP_Job__c   ] ){
                    System.debug('Job:' + j.ZVP_MailDate__c);
                }

        Test.startTest();
            ApexPages.currentPage().getParameters().put('qid', String.valueOf(quote.Id));
            CloneQuoteLineWithRelatedController  target = new CloneQuoteLineWithRelatedController();
            target.doloadinit();
            target.findListBundles();
            target.selectedBundle = quoteLinesBefore[0].Name;
            target.change();

            target.jobs_start_date = System.today().addDays(-1);
            target.findlocal_jobs();

            target.Quote = target.GetQuote(quote.id);
            target.Quote.ZVP_Frequency__c = 2;
			target.CloneLinesWithRelated();

            target.Solo_Cal_name = 'ZVP_C3-Solo Schedule';
            target.determine_solo_Event_date(target.QuoteLines);    // Just for Code Coverage

            
        
        Test.stopTest();
    }
    @IsTest
    public static void CloneQuoteLineTestKeepSameDates() {
        SBQQ__Quote__c quote = [SELECT Id FROM SBQQ__Quote__c limit 1];
        List<SBQQ__QuoteLine__c> quoteLinesBefore = [SELECT Id, Name FROM SBQQ__QuoteLine__c Order by SBQQ__Number__c];

        Test.startTest();
            ApexPages.currentPage().getParameters().put('qid', String.valueOf(quote.Id));
            CloneQuoteLineWithRelatedController  target = new CloneQuoteLineWithRelatedController();
            target.selectedBundle = quoteLinesBefore[0].Name;
            target.keepSameStDate = true;
            target.Quote = target.GetQuote(quote.id);
            target.Quote.ZVP_Frequency__c = 2;
			target.CloneLinesWithRelated();
        Test.stopTest();
    }


}