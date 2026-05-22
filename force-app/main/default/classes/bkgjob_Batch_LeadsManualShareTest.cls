@isTest
public class bkgjob_Batch_LeadsManualShareTest {

    @TestSetup
    static void setup() {
        User u1;
        String sdr_profileName = [select Id, Name from Profile where name like '%SDR%ISR%' Limit 1 ]?.Name;
        System.runAs(new User(Id = UserInfo.getUserId())) { 
            u1 = TestFactory.getUser(sdr_profileName, true);
        }

        Test.startTest();

        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        f1.AccountNumber = '9999';
        f1.ZVP_Franchise_Status__c = 'Owned & Operated';
        f1.ZVP_Franchise_Default_Owner__c = UserInfo.getUserId();
        update f1;

        ZVP_UserStaff__c UserStaff = TestFactory.CreateFranchiseUserStaff(f1,'0022',true);

        Lead l = TestFactory.CreateFranchiseLead(f1,false);
        l.ownerid = u1.id;
        insert l;

        Task t = New Task(WhoId = l.id,
                Subject='Test1',
                ActivityDate = system.today().addDays(-90) ,
                type='Call');
        insert t;
        t.Status = 'Completed';
        update t;           // Finish Task will set Lead Last Activity Date

        Group testGroup = new Group(Name = '9999-Programmatic Share', Type = 'Regular');
        insert testGroup;
        System.debug('Group Test:' + Util.getGrpbyName('9999-Programmatic Share'));

        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjob_Batch_LeadsManualShare' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Daily' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = '0',
                ZVP_Last_Run__c = system.today().adddays(-10),
                ZVP_Last_Run_Data_Processed__c = system.today().adddays(-10),
                Background_Job_Key__c  = 'RunTestLeadManualShare',
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;


        Test.stopTest();

    }

    @IsTest
	static void testRunBatch() {
        Test.startTest();

        bkgjob_Batch_LeadsManualShare b = new bkgjob_Batch_LeadsManualShare();
        Database.executeBatch(b);
        Test.stopTest();

    }

    @IsTest
	static void testRunProc() {
        Test.startTest();
        System.debug('Group Test2:' + Util.getGrpbyName('9999-Programmatic Share'));
        List<Lead> lstlead = [select Id, Name , LastActivityDate , Owner.Name, owner.Profile.Name, 
                                ZVP_Franchise__r.Name , ZVP_Franchise__r.AccountNumber  
                                from Lead];
        bkgjob_Batch_LeadsManualShare.run_LeadsManualShare(lstlead);
        Test.stopTest();

    }

}