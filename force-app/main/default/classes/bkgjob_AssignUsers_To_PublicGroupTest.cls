@isTest
public class bkgjob_AssignUsers_To_PublicGroupTest {

    @TestSetup
    static void setup() {

        Test.startTest();

        Account f1 = TestFactory.CreateFranchiseAccount('9999');

        ZVP_UserStaff__c UserStaff = TestFactory.CreateFranchiseUserStaff(f1,'0022',true);

        Group testGroup = new Group(Name = '9999-Programmatic Share', Type = 'Regular');
        insert testGroup;
        Group testOwnedMktGroup = new Group(Name = 'Owned Market User Group', Type = 'Regular');
        insert testOwnedMktGroup;


        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjob_AssignUsers_To_PublicGroup' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = '0',
                ZVP_Last_Run__c = system.today().adddays(-10),
                ZVP_Last_Run_Data_Processed__c = system.today().adddays(-10),
                Background_Job_Key__c  = 'RunAssignUsers_To_PublicGroup',
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;


        Test.stopTest();

    }

    @IsTest
	static void testRunBatch() {
        Test.startTest();

        bkgjob_AssignUsers_To_PublicGroup b = new bkgjob_AssignUsers_To_PublicGroup();
        Database.executeBatch(b,1);
        Test.stopTest();

    }

    @IsTest
	static void testRunBatch2() {
        Test.startTest();
        ZVP_UserStaff__c usf = [select Id, Name, ZVP_Active__c, ZVP_User__r.IsActive , ZVP_User__c,  
                        ZVP_Account__r.AccountNumber , LastModifiedDate      
                        from ZVP_UserStaff__c Limit 1];
        usf.ZVP_Active__c = false;
        update usf;

        bkgjob_AssignUsers_To_PublicGroup b = new bkgjob_AssignUsers_To_PublicGroup();
        Database.executeBatch(b,1);
        Test.stopTest();

    }


}