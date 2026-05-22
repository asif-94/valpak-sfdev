@IsTest
private class UserDefaultsTriggerHandlerTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        Account f = TestFactory.CreateFranchiseAccount('9999');

        Test.stopTest();


    }

    @IsTest
    static void testUserDefault() {
        Test.startTest();
        ZVP_User_Defaults__c ud = new ZVP_User_Defaults__c();
        Account Fran = [Select Id, Name, ZVP_Account_Control__c
            from Account WHERE type = 'Franchise'];
        ud.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        ud.ZVP_Approver1__c = UserInfo.getUserId();
        ud.ZVP_Approver2__c = UserInfo.getUserId();
        ud.ZVP_Delegated_User__c = UserInfo.getUserId();
        
        insert Ud;
        Test.stopTest();
    }
}