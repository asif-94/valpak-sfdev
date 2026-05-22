@isTest
private class bkjob_QuoteRenewalBatchProcessTest {
    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');


        testClpData.createClipperQuoteData('On-Page');
        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();
         
        Account Fran = [Select Id, Name, ZVP_Franchise_Auto_Renew__c from Account where type = 'Franchise' limit 1];
        Fran.ZVP_Franchise_Auto_Renew__c = true;
        Update Fran;

        List<Product2> prods = [select id, Name, ZVP_Auto_Renew__c from Product2 where isActive = true ];
        for ( Product2 p: prods){
            p.ZVP_Auto_Renew__c = true;
        }
        update prods;
        

    }
    @isTest
    static void myUnitTest1() {
       
        Opportunity opp = [Select Id, Name, ZVP_Auto_Renew__c from Opportunity limit 1];
        opp.ZVP_Auto_Renew__c = true;
        update opp;

        SBQQ__Quote__c qt = [Select id, Name,SBQQ__Status__c,SBQQ__Account__c, SBQQ__Type__c  from SBQQ__Quote__c Limit 1];
        qt.SBQQ__Type__c = 'Renewal';
        update qt;


        Test.startTest();
        Database.executeBatch(new bkjob_QuoteRenewalBatchProcess(), 1);
        Test.stopTest();
    }
    @isTest
    static void myUnitTestCalc() {
        Test.startTest();

        Opportunity opp = [Select Id, Name, ZVP_Auto_Renew__c from Opportunity limit 1];
        opp.ZVP_Auto_Renew__c = true;
        update opp;

        SBQQ__Quote__c qt = [Select id, Name,SBQQ__Status__c,SBQQ__Account__c,ZVP_Post_Process_Progress__c,
                    ZVP_Price_Calculation_Runs__c, SBQQ__Type__c  from SBQQ__Quote__c Limit 1];
        qt.ZVP_Post_Process_Progress__c = false;
        qt.ZVP_Price_Calculation_Runs__c = 5;
        qt.SBQQ__Type__c = 'Renewal';
        update qt;

        

        Database.executeBatch(new bkjob_QuoteRenewalBatchProcess(), 1);
        Test.stopTest();
    }

     @isTest
    static void myUnitTestAccept() {
        Test.startTest();

        Opportunity opp = [Select Id, Name, ZVP_Auto_Renew__c from Opportunity limit 1];
        opp.ZVP_Auto_Renew__c = true;
        update opp;

        SBQQ__Quote__c qt = [Select id, Name,SBQQ__Status__c,SBQQ__Account__c,ZVP_Post_Process_Progress__c,
                    ZVP_Price_Calculation_Runs__c, SBQQ__Type__c  from SBQQ__Quote__c Limit 1];
        qt.ZVP_Post_Process_Progress__c = false;
        qt.ZVP_Price_Calculation_Runs__c = 5;
        qt.SBQQ__Status__c = 'Approved';
        qt.SBQQ__Type__c = 'Renewal';
        update qt;
        
        Database.executeBatch(new bkjob_QuoteRenewalBatchProcess(), 1);
        Test.stopTest();
    }

      @isTest
    static void myUnitTestApprovalReq() {
        Test.startTest();

        Opportunity opp = [Select Id, Name, ZVP_Auto_Renew__c from Opportunity limit 1];
        opp.ZVP_Auto_Renew__c = true;
        update opp;

        SBQQ__Quote__c qt = [Select id, Name,SBQQ__Status__c,SBQQ__Account__c,ZVP_Post_Process_Progress__c,
                    ZVP_Price_Calculation_Runs__c, SBQQ__Type__c  from SBQQ__Quote__c Limit 1];
        qt.ZVP_Post_Process_Progress__c = false;
        qt.ZVP_Price_Calculation_Runs__c = 5;
        qt.ZVP_Approval_Required__c = true;
        qt.SBQQ__Type__c = 'Renewal';
        update qt;
        
        Database.executeBatch(new bkjob_QuoteRenewalBatchProcess(), 1);
        Test.stopTest();
    }


}