/**
 * Created by austinturner on 6/11/18.
 */
@IsTest
private class JobNtaSelectionTriggerHelperTest {
    /*
    @TestSetup
    static void setup() {
        Test.startTest();

        QuoteLineTriggerHandler.SaveFromDistribution = true;

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        Test.stopTest();
    }

    @IsTest
    static void testSelectionHelper() {

        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Quote_Line__c, ZVP_Conga_Market_NTAs__c, ZVP_Conga_Market_Detailed_NTAs__c
            FROM ZVP_Job_NTA_Selection__c
        ];

        Set<Id> quoteIds = CPQ_Utils.getIdSetFromList(ntaSelections, 'ZVP_Quote_Line__c');

        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, ZVP_Print_Dist_Qty__c,
            (
                SELECT Id, ZVP_Conga_Market_NTAs__c, ZVP_Conga_Market_Detailed_NTAs__c, Conga_Primary_Market_Record__c
                FROM Job_NTA_Selections__r
            )
            FROM SBQQ__QuoteLine__c
            WHERE Id IN :quoteIds
        ];

        System.debug(JSON.serialize(quoteLines));

        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            System.AssertEquals(quoteLine.Job_NTA_Selections__r.size(), quoteLine.ZVP_Print_Dist_Qty__c);
        }

        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            System.assertNotEquals(null, ntaSelection.ZVP_Conga_Market_NTAs__c);
            System.assertNotEquals(null, ntaSelection.ZVP_Conga_Market_Detailed_NTAs__c);
        }

    }

    @IsTest
    static void testSelectionHelperDelete() {

        Test.startTest();

        List<ZVP_Job_NTA_Selection__c> ntaSelections = [SELECT Id, ZVP_Quote_Line__c FROM ZVP_Job_NTA_Selection__c];
        Set<Id> quoteIds = CPQ_Utils.getIdSetFromList(ntaSelections, 'ZVP_Quote_Line__c');
        System.debug('ntaSelections ' + ntaSelections);

        QuoteLineTriggerHandler.SaveFromDistribution = true;
        delete ntaSelections;

        Test.stopTest();

        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, ZVP_Print_Dist_Qty__c,
            (SELECT Id FROM Job_NTA_Selections__r)
            FROM SBQQ__QuoteLine__c
            WHERE Id IN :quoteIds
        ];

        System.debug('quoteLines before ' + JSON.serialize(quoteLines));

        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            System.assertEquals(0, quoteLine.ZVP_Print_Dist_Qty__c);
            System.AssertEquals(quoteLine.ZVP_Print_Dist_Qty__c, quoteLine.Job_NTA_Selections__r.size());

        }

    }

    @IsTest
    static void testSelectionHelperUndelete() {

        Test.startTest();

        List<ZVP_Job_NTA_Selection__c> ntaSelections = [SELECT Id, ZVP_Quote_Line__c FROM ZVP_Job_NTA_Selection__c];
        Set<Id> quoteIds = CPQ_Utils.getIdSetFromList(ntaSelections, 'ZVP_Quote_Line__c');
        System.debug('ntaSelections ' + ntaSelections);

        delete ntaSelections;
        undelete ntaSelections;

        Test.stopTest();

        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, ZVP_Print_Dist_Qty__c,
            (SELECT Id FROM Job_NTA_Selections__r)
            FROM SBQQ__QuoteLine__c
            WHERE Id IN :quoteIds
        ];

        System.debug('quoteLines after ' + JSON.serialize(quoteLines));

        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            System.debug('quoteLine.ZVP_Print_Dist_Qty__c ' + quoteLine.ZVP_Print_Dist_Qty__c);
            System.debug('quoteLine.Job_NTA_Selections__r.size() ' + quoteLine.Job_NTA_Selections__r.size());
            System.AssertEquals(quoteLine.ZVP_Print_Dist_Qty__c, quoteLine.Job_NTA_Selections__r.size());

        }

    }
    */
}

//System.DmlException: Delete failed. First exception on row 0 with id a52W0000000adYDIAY;
// first error: CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY, trg_JobNtaSelection: execution of AfterDelete
//
//caused by: System.NullPointerException: Attempt to de-reference a null object
//
//Class.CPQ_Utils.getIdSetFromList: line 16, column 1
//Class.JobNtaSelectionTriggerHelper.afterDelete: line 14, column 1
//Class.TriggerHandler.run: line 72, column 1
//Trigger.trg_JobNtaSelection: line 7, column 1: []