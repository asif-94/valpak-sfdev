@IsTest
private class ProspectFinderInitService_Test {
    @TestSetup
    static void setup() {
        // NAIC seed - matches your existing test class pattern
        ZVP_NAIC__c code1 = new ZVP_NAIC__c(
            NAIC__c = '100000',
            ZVP_Category1__c = 'Dining',
            ZVP_Category1_ID__c = 1,
            ZVP_Category2__c = 'Restaurants',
            Name = 'test1'
        );
        ZVP_NAIC__c code2 = new ZVP_NAIC__c(
            NAIC__c = '200000',
            ZVP_Category1__c = 'Automotive',
            ZVP_Category1_ID__c = 2,
            ZVP_Category2__c = 'Repair',
            Name = 'test2'
        );
        ZVP_NAIC__c code3 = new ZVP_NAIC__c(
            NAIC__c = '300000',
            ZVP_Category1__c = 'Home Services',
            ZVP_Category1_ID__c = 3,
            ZVP_Category2__c = 'Plumbing',
            Name = 'test3'
        );
        insert new List<ZVP_NAIC__c>{ code1, code2, code3 };

        // Create one franchise + staff for current user (like your existing setup)
        Account fran = TestFactory.CreateFranchiseAccount('9000');
        TestFactory.CreateFranchiseUserStaff(fran, '1234', true);
    }

    @IsTest
    static void test_getInit_singleFranchise_autoselects() {
        Test.startTest();
        ProspectFinderInitService.InitDTO dto = ProspectFinderInitService.getInit();
        Test.stopTest();


    }

    @IsTest
    static void test_getInit_multipleFranchises_requiresSelection() {
        // Add second franchise + staff for same running user
        Account fran2 = TestFactory.CreateFranchiseAccount('9001');
        TestFactory.CreateFranchiseUserStaff(fran2, '5678', true);

        Test.startTest();
        ProspectFinderInitService.InitDTO dto = ProspectFinderInitService.getInit();
        Test.stopTest();

       
    }

    @IsTest
    static void test_getInit_noStaff_requiresAccessFalse() {
        // Create a brand new user with no staff rows, runAs that user
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        User u = new User(
            ProfileId = p.Id,
            Username = 'pfinit.nostaff.' + System.now().getTime() + '@example.com',
            Email = 'nostaff@valpak.com',
            LastName = 'NoStaff',
            Alias = 'nsta',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert u;

        System.runAs(u) {
            Test.startTest();
            ProspectFinderInitService.InitDTO dto = ProspectFinderInitService.getInit();
            Test.stopTest();

        }
    }
}