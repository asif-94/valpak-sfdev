@IsTest
private class ListRequestTriggerHandler_Test {
    @TestSetup
    static void setup() {
        Test.startTest();
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        Account p1 = TestFactory.CreateFranchiseProspectAccount(f1, true);

        ZVP_List_Request__c lr1 = new ZVP_List_Request__c();
        lr1.ZVP_Subject__c = 'Test1';
        lr1.ZVP_Account__c = p1.id;
        lr1.ZVP_List_Type__c = 'Life Event';
        lr1.ZVP_Zip_Code_Selections__c = '34698,34697';
        insert lr1;
        Test.stopTest();
    }

@IsTest
    static void testUpdateLR() {
        Test.startTest();
            ZVP_List_Request__c lr = [select id, Name, ZVP_Zip_Code_Selections__c from  ZVP_List_Request__c limit 1 ];
            lr.ZVP_Zip_Code_Selections__c += ' 33773';
            update lr;

            lr.ZVP_Zip_Code_Selections__c = '33333';
            update lr;      // Remove Previously added
 

        Test.stopTest();
    }

}