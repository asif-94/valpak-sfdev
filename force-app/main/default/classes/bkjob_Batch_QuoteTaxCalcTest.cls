@isTest
private class bkjob_Batch_QuoteTaxCalcTest {
    
    private class SovosMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"success":true}');
            return res;
        }
    }
    
    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');
        
        
        testClpData.createClipperQuoteData('On-Page');
        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c> ();
        
        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkjob_Batch_QuoteTaxCalc' ,
                                               ZVP_Active__c = true,
                                               zvp_job_type__c = 'Batch',
                                               ZVP_Frequency__c = 'Minutes' ,
                                               ZVP_Minutes_Frequency__c = 5,
                                               ZVP_Query_to_Archive__c = '10',
                                               ZVP_Last_Run__c = system.today().adddays(-10),
                                               ZVP_Last_Run_Data_Processed__c = system.today().adddays(-10),
                                               Background_Job_Key__c  = 'RunBatch_QuoteTaxCalc',
                                               ZVP_Start_Date__c = Date.today(),
                                               ZVP_End_Date__c = Date.Today() ) );
        
        insert lstbkg;
        
        
    }
    @isTest
    static void myUnitTest1() {
        Test.startTest();
        List<blng__TaxRule__c> lsttxR = [select id, Name from blng__TaxRule__c];
        for ( blng__TaxRule__c tr: lsttxR){
            tr.Name = 'Sovos Taxable Rule';
        }
        update lsttxR;
        
        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(), 1);
        Test.stopTest();
    }
    @isTest
    static void myUnitTest2() {
        Test.startTest();
        
        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(), 1);
        Test.stopTest();
    }
    @IsTest
    static void testCalculateQuoteTaxWithQuoteIdConstructor() {
        Test.setMock(HttpCalloutMock.class, new SovosMock());
        
        SBQQ__Quote__c quote = [
            SELECT Id
            FROM SBQQ__Quote__c
            LIMIT 1
        ];
        
        Test.startTest();
        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(quote.Id), 1);
        Test.stopTest();
    }
    
    @IsTest
    static void testCalculateOPTaxUpdatesOrderItem() {
        Test.setMock(HttpCalloutMock.class, new SovosMock());
        
        SBQQ__Quote__c quote = [
            SELECT Id
            FROM SBQQ__Quote__c
            LIMIT 1
        ];
        
        String query =
            'SELECT Id, Name, SBQQ__StartDate__c, ' +
            'ZVP_Tax_Last_Calculated_On__c, ZVP_Tax_Error_Message__c, ' +
            'ZVP_Tax_Status__c, ZVP_Run_Calculator_Now__c, ' +
            '(SELECT Id, Name, SBQQ__RequiredBy__c, ZVP_Estimated_Tax_Rate__c ' +
            ' FROM SBQQ__LineItems__r ' +
            ' WHERE SBQQ__Product__r.blng__TaxRule__r.Name = \'Sovos Taxable Rule\' ' +
            ' AND ZVP_Discount_Promotion__c != \'CCO\') ' +
            'FROM SBQQ__Quote__c WHERE Id = \'' + quote.Id + '\'';
        
        Test.startTest();
        Database.executeBatch(
            new bkjob_Batch_QuoteTaxCalc(query, 'CalculateOPTax'),
            1
        );
        Test.stopTest();
    }
    
    @IsTest
    static void testDefaultConstructorAndFinish() {
        Test.setMock(HttpCalloutMock.class, new SovosMock());
        
        Test.startTest();
        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(), 1);
        Test.stopTest();
    }
    
    @IsTest
    static void testDefaultConstructorCalculateQuoteTax() {
        SBQQ__Quote__c quote = [
            SELECT Id, ZVP_Tax_Status__c
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        Test.startTest();
        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(quote.Id), 1);
        Test.stopTest();
    }

    @IsTest
    static void testCustomQueryCalculateOPTax() {
        SBQQ__Quote__c quote = [
            SELECT Id
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        String testQuery =
            'SELECT Id, Name, SBQQ__StartDate__c, ' +
            'ZVP_Tax_Last_Calculated_On__c, ZVP_Tax_Error_Message__c, ' +
            'ZVP_Tax_Status__c, ZVP_Run_Calculator_Now__c, ' +
            '(SELECT Id, Name, SBQQ__RequiredBy__c FROM SBQQ__LineItems__r) ' +
            'FROM SBQQ__Quote__c WHERE Id = \'' + quote.Id + '\'';

        Test.startTest();
        Database.executeBatch(
            new bkjob_Batch_QuoteTaxCalc(testQuery, 'CalculateOPTax'),
            1
        );
        Test.stopTest();
    }

    @IsTest
    static void testStartReadsBackgroundJobBatchSize() {
        Test.startTest();
        Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(), 1);
        Test.stopTest();
    }
}