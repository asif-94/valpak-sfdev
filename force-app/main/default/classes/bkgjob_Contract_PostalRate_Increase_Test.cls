@isTest
public with sharing class bkgjob_Contract_PostalRate_Increase_Test {
    @TestSetup
    static void setup() {
        Test.startTest();
        
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
    
        testData.createQuoteData();

        Test.stopTest();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

    }

    @IsTest
    public static void TestBatchStart() {
        test.startTest();

        Contract c1 = [select Id, ContractNumber, ZVP_Postal_Increase_Process__c
                from Contract limit 1];
        c1.ZVP_Postal_Increase_Process__c = 'Start';
        update c1;
        Database.executeBatch(new bkgjob_Contract_PostalRate_Increase('Start',c1.ContractNumber, c1.ContractNumber), 1);
        test.stopTest();
        Set<Id> CIds = new Set<Id>();
        CIds.add(c1.id);
        
    }

    @IsTest
    public static void TestSubMethods() {
        test.startTest();

        Set<Id> CIds = new Set<Id>();

        Contract c1 = [select Id, ContractNumber, ZVP_Postal_Increase_Process__c
                from Contract limit 1];
        c1.ZVP_Postal_Increase_Process__c = 'Start';
        update c1;
            CIds.add(c1.id);
        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_Start(CIds);
       // bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_PostAmend(CIds, system.today());
        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_Approval(CIds);
        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_ClientAgreed(CIds);
        test.stopTest();
 
    }

    @IsTest
    public static void TestPostAmendment() {
        test.startTest();

        Set<Id> CIds = new Set<Id>();

        Contract c1 = [select Id, ContractNumber, ZVP_Postal_Increase_Process__c
                from Contract limit 1];
            CIds.add(c1.id);
        SBQQ__Quote__c qt = [select Id, Name , SBQQ__MasterContract__c, SBQQ__Type__c, SBQQ__Status__c 
                            from SBQQ__Quote__c  limit 1];
        qt.SBQQ__Type__c = 'Amendment';
        qt.SBQQ__Status__c = 'Draft';
        qt.SBQQ__MasterContract__c = c1.id;
        update  qt;
        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_PostAmend(CIds, system.today());
        test.stopTest();
        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_Approval(CIds);

    }
    @IsTest
    public static void TestRateIncreaseByMonth() {
        test.startTest();

        Contract c1 = [select Id, ContractNumber, ZVP_Postal_Increase_Process__c
                from Contract limit 1];
        c1.ZVP_Postal_Increase_Process__c = 'Start';
        update c1;

        Database.executeBatch(new bkgjob_Contract_PostalRate_Increase('Start',c1.ContractNumber, c1.ContractNumber ), 1);
        test.stopTest();
        Set<Id> CIds = new Set<Id>();
        CIds.add(c1.id);

    }

    @IsTest
    public static void TestPostalIncrease2() {
        test.startTest();

        Set<Id> CIds = new Set<Id>();

        
        Contract c1 = [select Id, ContractNumber, ZVP_Postal_Increase_Process__c
                from Contract limit 1];
            CIds.add(c1.id);
        SBQQ__Quote__c qt = [select Id, Name , SBQQ__MasterContract__c, SBQQ__Type__c, SBQQ__Status__c 
                            from SBQQ__Quote__c  limit 1];
        qt.SBQQ__Type__c = 'Amendment';
        qt.SBQQ__Status__c = 'Draft';
        qt.SBQQ__MasterContract__c = c1.id;
        update  qt;

        List<SBQQ__QuoteLine__c> QuoteLinesAll = [Select  Id, SBQQ__Number__c, 
        SBQQ__StartDate__c, SBQQ__ProductCode__c, SBQQ__ProductFamily__c, 
        SBQQ__ListPrice__c, ZVP_Distribution_Type__c  
        from SBQQ__QuoteLine__c
        where SBQQ__Quote__r.SBQQ__Type__c = 'Amendment'
        and SBQQ__Quote__r.SBQQ__Status__c = 'Draft'
        and SBQQ__Quote__r.ZVP_Post_Process_Progress__c = false 
        order by SBQQ__Number__c desc 
        ];
        for ( SBQQ__QuoteLine__c ql:QuoteLinesAll ){
            if ( ql.SBQQ__ProductCode__c.contains('Local'))
                ql.ZVP_Distribution_Type__c = 'Local' ;
                if ( ql.SBQQ__ProductCode__c.contains('Outbound'))
                ql.ZVP_Distribution_Type__c = 'Outbound' ;

            if ( ql.ZVP_Distribution_Type__c == 'Local' || ql.ZVP_Distribution_Type__c == 'Outbound'){
                ql.SBQQ__ListPrice__c = 100;
            }
        }
        update QuoteLinesAll;
        system.debug('QuoteLinesAll:' + QuoteLinesAll);

        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_PostAmend(CIds, system.today());
        test.stopTest();
        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_Approval(CIds);

    }

    @IsTest
    public static void TestPostalClientAgree() {
 
        Set<Id> CIds = new Set<Id>();

    
        Contract c1 = [select Id, ContractNumber, ZVP_Postal_Increase_Process__c
                from Contract limit 1];
            CIds.add(c1.id);
        SBQQ__Quote__c qt = [select Id, Name , SBQQ__MasterContract__c, SBQQ__Type__c, SBQQ__Status__c 
                            from SBQQ__Quote__c  limit 1];
        qt.SBQQ__Type__c = 'Amendment';
        qt.SBQQ__Status__c = 'Approved';
        qt.SBQQ__MasterContract__c = c1.id;
        update  qt;

        test.startTest();
        bkgjob_Contract_PostalRate_Increase b1 = new bkgjob_Contract_PostalRate_Increase('Test', '1', '9999');
        bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_ClientAgreed(CIds);
        test.stopTest();
    }

    
    @IsTest
    public static void TestQueueStart() {
        test.startTest();

        Contract c1 = [select Id, ContractNumber, ZVP_Postal_Increase_Process__c
                from Contract limit 1];
        c1.ZVP_Postal_Increase_Process__c = 'Start';
        update c1;
        
        List<Id> recordIds = new List<Id>();
        recordIds.add(c1.Id);
        

    // Chain Queueable from first record in scope
    if (!recordIds.isEmpty()) {
        System.enqueueJob(new bkjob_q_PostalRateIncreate_StartAmend('Start', recordIds));
        }

        test.stopTest();
        
        
    }

}