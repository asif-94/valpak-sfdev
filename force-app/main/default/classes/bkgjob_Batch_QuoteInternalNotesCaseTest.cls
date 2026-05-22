/*
 * Created by Elle Baird 8/12/2022 
 * 
 * 
 */
@IsTest 
public class bkgjob_Batch_QuoteInternalNotesCaseTest {
	 
    @TestSetup
    static void setup() {
    	test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        Account a = testData.franchiseAccount;
        a.ZVP_Automatic_Cases__c = TRUE;
        update a;
        
        testData.createQuoteData();
        //add internal notes
        SBQQ__Quote__c q = [SELECT Id, ZVP_Internal_Notes__c FROM SBQQ__Quote__c LIMIT 1][0];
        q.ZVP_Internal_Notes__c = 'Some internal note goes here';
        Update q;
        //accept quote
        testData.markQuoteAccepted();
        test.stopTest();

    }
    
    @IsTest
	static void testCaseCreated() {
        test.startTest();
		
        bkgjob_Batch_QuoteInternalNotesCase target = new bkgjob_Batch_QuoteInternalNotesCase();
        Database.executeBatch(target);
        test.stopTest();
        
        Case caseNotes = [SELECT Id, ZVP_Quote__c, Type FROM Case LIMIT 1];
        system.debug('type: ' + caseNotes.Type);
        system.assertEquals('Orders - Internal Notes', caseNotes.Type);
        
    }
}