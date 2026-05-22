@isTest
private class VPMailingScheduleController_Test {
    @TestSetup
    static void setup() {
        Test.startTest();
        Account f = TestFactory.CreateFranchiseAccount('9999');
         List<ZVP_Job__c> crejobs = new List<ZVP_Job__c>();
        for ( Integer i = 0; i < 20 ; i++){
            ZVP_Job__c j = new ZVP_Job__c();
            j.Name = i.format();
            j.ZVP_Franchise__c = f.id;
            j.zvp_maildate__c = date.valueOf('2026-01-01')  + i;
            j.ZVP_Sig_LOFDT__c = date.valueOf('2025-12-15')  + i;
            crejobs.add(j);
        }
    insert crejobs;
    List<ZVP_JobNTA__c> crejobsNTAs = new List<ZVP_JobNTA__c>();
        for ( ZVP_Job__c j : crejobs){
            ZVP_JobNTA__c jn = new ZVP_JobNTA__c();
            jn.Name = j.Name + '-' + 'AA';
            jn.ZVP_Job__c = j.id;
            jn.ZVP_NTA_Qty__c = 100;
            jn.ZVP_NTA_Desc__c = 'Test NTA Desc' + j.Name;
            crejobsNTAs.add(jn);
        }
        insert crejobsNTAs;

        Test.StopTest();
    }

    //public static Account f = TestFactory.CreateFranchiseAccount('9999');
 
    @isTest static void test_method_user() {
        test.startTest();
         User u =  VPMailingScheduleController.fetchUser();
         test.stopTest();
    }

    @isTest static void test_method_home() {
       
    test.startTest();
        List<VPMailingScheduleController.jobData> jobs = VPMailingScheduleController.getMailingSchedule(null, null,null, '2026-01-01','2026-12-31','All');
    test.stopTest();
    }
    @isTest static void test_method_fran() {
       
    Account f = [select id, Name from Account where AccountNumber = '9999' limit 1];
    test.startTest();
        List<VPMailingScheduleController.jobData> jobs = VPMailingScheduleController.getMailingSchedule(f.id, '9999',null, '2026-01-01','2026-12-31','All');
        List<ZVP_JobNTA__c> jobsNTAs = VPMailingScheduleController.getMailingScheduleNTAs(f.id, '9999',null, '2026-01-01','2026-12-31','All');
    test.stopTest();
    }
    @isTest static void test_method_client() {
        Account f = [select id, Name from Account where AccountNumber = '9999' limit 1];
    Account a2 = TestFactory.CreateFranchiseProspectAccount(f,true);
    test.startTest();
        List<VPMailingScheduleController.jobData> jobs = VPMailingScheduleController.getMailingSchedule(a2.id, '9999',null, '2026-01-01','2026-12-31','All');
    test.stopTest();
    }
    @isTest static void test_method_lead() {
    Account f = [select id, Name from Account where AccountNumber = '9999' limit 1];
    Lead l1 = TestFactory.CreateFranchiseLead( f,  true);
    test.startTest();
        List<VPMailingScheduleController.jobData> jobs = VPMailingScheduleController.getMailingSchedule(l1.id, '9999', null, '2026-01-01','2026-12-31','All');
         List<ZVP_JobNTA__c> jobsNTAs = VPMailingScheduleController.getMailingScheduleNTAs(l1.id, '9999',null, '2026-01-01','2026-12-31','All');
    test.stopTest();
    }
    
    @isTest static void test_zipSearch() {
         Account f = [select id, Name from Account where AccountNumber = '9999' limit 1];
    Lead l1 = TestFactory.CreateFranchiseLead( f,  true);
    test.startTest();
        List<VPMailingScheduleController.jobData> jobs = VPMailingScheduleController.getMailingSchedule(l1.id, '9999', '33773', '2026-01-01','2026-12-31','All');
         List<ZVP_JobNTA__c> jobsNTAs = VPMailingScheduleController.getMailingScheduleNTAs(l1.id, '9999','33773', '2026-01-01','2026-12-31','All');
    test.stopTest();
    }

}