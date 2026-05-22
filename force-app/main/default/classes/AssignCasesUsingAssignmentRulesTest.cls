@isTest
public class AssignCasesUsingAssignmentRulesTest {

        @TestSetup
    static void setup() {

        Test.startTest();

        TestFactory.CreateNewProduct('SOLO4X6TA','SOLO');
        Account fran = TestFactory.CreateFranchiseAccount('9999');
        Account pros = TestFactory.CreateFranchiseClientAccount(fran, '99990123', true);

        Test.stopTest();
    }
    
    @IsTest
    public static void testCaseAssignment() {

        Account pros = [select Id, Name from Account where type = 'Client' Limit 1];

        Test.startTest();

        Case c = New Case();
        c.RecordTypeId =  Util.getRecordType('ZVP_Franchise_Operations');
        c.Subject = 'Test 1';
        c.Description = 'Test Desc';
        c.type = 'Manual Supplements';
        c.AccountId = pros.id;
        c.ZVP_Requestor_User__c = UserInfo.getUserId();

        insert c;
        
        List<Id> cases = new list<Id>();
        cases.add(c.Id);
        
        AssignCasesUsingAssignmentRules.CaseAssign(cases);
        
        Test.stopTest();
    }
}