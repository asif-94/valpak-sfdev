/**
 * Created by akantipu on 5/29/2019.
 */
@IsTest
private class  ZVP_Call_Custom_RollUp_Test {
    public  static Datetime lrun = System.now() - 10000;
    @TestSetup
    static void setup() {
        Test.startTest();
        Account f = TestFactory.CreateFranchiseAccount('9999');
        Account a2 = TestFactory.CreateFranchiseProspectAccount(f,true);
        List<Contact> lstCont = new List<Contact>();
        for ( Integer i=0; i < 10; i++) {
            Contact c2 = TestFactory.CreateContact(a2, false);
            c2.FirstName = 'Test' + i;
            c2.LastName = 'Last ' + i;
            c2.ZVP_Billing_Contact__c = true;
            c2.MailingPostalCode = '3331' + i;
            c2.Email = i + 'contact@yaya.com';
            lstCont.add(c2);
        }
        insert lstCont;

        ZVP_Rollup_Setup__c s = new ZVP_Rollup_Setup__c(
                ZVP_RollUp_Key__c = 'Test_Contacts_Rollup',
                ZVP_Active__c = true,
                ZVP_Child_Object__c ='Contact',
                ZVP_Child_Object_Field__c = 'Id',
                ZVP_Child_Object_Filter__c = null,
                ZVP_Lookup_Field__c = 'AccountId',
                ZVP_Parent_Object__c = 'Account',
                Parent_Object_Field__c = 'ZVP_Billing_Contacts__c',
                ZVP_Function__c = 'Count' ,
                ZVP_RollUp_Last_Run__c = null
        );
        insert s;

        Test.stopTest();

    }

    @IsTest
    static void testRollup1() {
        List<ZVP_Call_Custom_RollUp.Request> reqs = new List<ZVP_Call_Custom_RollUp.Request>();
        for ( Contact c: [select id, Name, AccountId from Contact]){
            ZVP_Call_Custom_RollUp.Request r = new ZVP_Call_Custom_RollUp.Request();
            r.parentId = c.AccountId;
            r.RollUpKey = 'Test_Contacts_Rollup';
            reqs.add(r);
        }
        Test.startTest();

        ZVP_Call_Custom_RollUp.Call_Custom_RollUp(reqs);

        Test.stopTest();
    }

    @IsTest
    static void testRollup2() {
        list<Account> lstAct = new List<Account>();
        List<Contact> lstCont = [select id, Name, AccountId, Account.blng__BillToContact__c
            from Contact Limit 1];
        for ( Contact c: lstCont){
            c.ZVP_Billing_Contact__c = false;
            c.Account.blng__BillToContact__c = null;
            lstAct.add(c.Account);
        }
        update lstCont;
        update lstAct;

        List<ZVP_Call_Custom_RollUp.Request> reqs = new List<ZVP_Call_Custom_RollUp.Request>();
        for ( Contact c: lstCont){
            ZVP_Call_Custom_RollUp.Request r = new ZVP_Call_Custom_RollUp.Request();
            r.parentId = c.AccountId;
            r.RollUpKey = 'Test_Contacts_Rollup';
            reqs.add(r);
        }
        Test.startTest();

        ZVP_Call_Custom_RollUp.Call_Custom_RollUp(reqs);

        Test.stopTest();
    }

    @IsTest
    static void testRollup_recordids() {
        List<ZVP_Call_Custom_RollUp.Request> reqs = new List<ZVP_Call_Custom_RollUp.Request>();
        for ( Contact c: [select id, Name, AccountId from Contact]){
            ZVP_Call_Custom_RollUp.Request r = new ZVP_Call_Custom_RollUp.Request();
            r.recordId = c.id;
            r.RollUpKey = 'Test_Contacts_Rollup';
            reqs.add(r);
        }
        Test.startTest();

        ZVP_Call_Custom_RollUp.Call_Custom_RollUp(reqs);

        Test.stopTest();
    }

    @IsTest
    static void testRollup_countUnique() {
        ZVP_Rollup_Setup__c s = [select id, Name , ZVP_Function__c
                        from ZVP_Rollup_Setup__c
                        where ZVP_RollUp_Key__c = 'Test_Contacts_Rollup'];
        s.ZVP_Function__c = 'Count Unique';
        update (SObject) s;

        List<ZVP_Call_Custom_RollUp.Request> reqs = new List<ZVP_Call_Custom_RollUp.Request>();
        for ( Contact c: [select id, Name, AccountId from Contact]){
            ZVP_Call_Custom_RollUp.Request r = new ZVP_Call_Custom_RollUp.Request();
            r.recordId = c.id;
            r.RollUpKey = 'Test_Contacts_Rollup';
            reqs.add(r);
        }
        Test.startTest();

        ZVP_Call_Custom_RollUp.Call_Custom_RollUp(reqs);

        Test.stopTest();
    }

    @IsTest
    static void testRollup_strconcat() {
        ZVP_Rollup_Setup__c s = [select id, Name , ZVP_Function__c
        from ZVP_Rollup_Setup__c
        where ZVP_RollUp_Key__c = 'Test_Contacts_Rollup'];
        s.ZVP_Function__c = 'Concatenate';
        s.ZVP_Child_Object_Field__c = 'Email';
        s.Parent_Object_Field__c = 'ZVP_Billing_Contact_Email_Addresses__c';
        update s;

        List<ZVP_Call_Custom_RollUp.Request> reqs = new List<ZVP_Call_Custom_RollUp.Request>();
        for ( Contact c: [select id, Name, AccountId from Contact]){
            ZVP_Call_Custom_RollUp.Request r = new ZVP_Call_Custom_RollUp.Request();
            r.recordId = c.id;
            r.RollUpKey = 'Test_Contacts_Rollup';
            reqs.add(r);
        }
        Test.startTest();

        ZVP_Call_Custom_RollUp.Call_Custom_RollUp(reqs);

        Account a2 = [Select id
               , ZVP_Billing_Contact_Email_Addresses__c
        from Account
                    where type = 'Prospect' limit 1];
        system.debug('Account 2:' + a2);

        Test.stopTest();
    }

    @IsTest
    static void testRollup_strconcat_Unq() {
        ZVP_Rollup_Setup__c s = [select id, Name , ZVP_Function__c
        from ZVP_Rollup_Setup__c
        where ZVP_RollUp_Key__c = 'Test_Contacts_Rollup'];
        s.ZVP_Function__c = 'Concatenate Unique';
        s.ZVP_Child_Object_Field__c = 'Email';
        s.Parent_Object_Field__c = 'ZVP_Billing_Contact_Email_Addresses__c';
        update s;

        List<ZVP_Call_Custom_RollUp.Request> reqs = new List<ZVP_Call_Custom_RollUp.Request>();
        List<Contact> lstCont = new List<Contact>();
        for ( Contact c: [select id, Name, AccountId from Contact]){
            ZVP_Call_Custom_RollUp.Request r = new ZVP_Call_Custom_RollUp.Request();
            r.recordId = c.id;
            r.RollUpKey = 'Test_Contacts_Rollup';
            reqs.add(r);
            c.Email = 'a@b.com';
            lstCont.add(c);
        }
        update lstCont;
        Test.startTest();

        ZVP_Call_Custom_RollUp.Call_Custom_RollUp(reqs);

        Account a2 = [Select id
                , ZVP_Billing_Contact_Email_Addresses__c
        from Account
        where type = 'Prospect' limit 1];
        system.debug('Account 2:' + a2);

        Test.stopTest();
    }

    @IsTest
    static void testRollup_bulk() {
        ZVP_Rollup_Setup__c s = [select id, Name , ZVP_Function__c,
                ZVP_Child_Object_Field__c, Parent_Object_Field__c, ZVP_RollUp_Last_Run__c,
                ZVP_Last_N_Days_Modified__c
        from ZVP_Rollup_Setup__c
        where ZVP_RollUp_Key__c = 'Test_Contacts_Rollup'];

        s.ZVP_Function__c = 'Concatenate Unique';
        s.ZVP_Child_Object_Field__c = 'Email';
        s.Parent_Object_Field__c = 'ZVP_Billing_Contact_Email_Addresses__c';
        s.ZVP_RollUp_Last_Run__c = system.now() - 10000;
        update s;

        List<Contact> lstCont = new List<Contact>();
        for ( Contact c: [select id, Name, AccountId from Contact]){

            c.Email = 'a@b.com';
            lstCont.add(c);
        }
        update lstCont;
        Test.startTest();

        ZVP_Call_Custom_RollUp.Bulk_RollUp_Call('Test_Contacts_Rollup');



        Test.stopTest();
    }

    @IsTest
    static void testRollup_bulkDays() {
        ZVP_Rollup_Setup__c s = [select id, Name , ZVP_Function__c,
                ZVP_Child_Object_Field__c, Parent_Object_Field__c, ZVP_RollUp_Last_Run__c,
                ZVP_Last_N_Days_Modified__c
        from ZVP_Rollup_Setup__c
        where ZVP_RollUp_Key__c = 'Test_Contacts_Rollup'];

        s.ZVP_Function__c = 'Concatenate Unique';
        s.ZVP_Child_Object_Field__c = 'Email';
        s.Parent_Object_Field__c = 'ZVP_Billing_Contact_Email_Addresses__c';
        s.ZVP_RollUp_Last_Run__c = system.now() - 10000;
        s.ZVP_Last_N_Days_Modified__c = 30; // 30 Days Last Modified
        update s;


        List<Contact> lstCont = new List<Contact>();
        for ( Contact c: [select id, Name, AccountId from Contact]){

            c.Email = 'a1@b.com';
            lstCont.add(c);
        }
        update lstCont;
        Test.startTest();

        ZVP_Call_Custom_RollUp.Bulk_RollUp_Call('Test_Contacts_Rollup');



        Test.stopTest();
    }

    @IsTest
    static void testRollup_bulkDays_multiple() {
        ZVP_Rollup_Setup__c s = [select id, Name , ZVP_Function__c,
                ZVP_Child_Object_Field__c, Parent_Object_Field__c, ZVP_RollUp_Last_Run__c,
                ZVP_Last_N_Days_Modified__c
        from ZVP_Rollup_Setup__c
        where ZVP_RollUp_Key__c = 'Test_Contacts_Rollup'];

        s.ZVP_Function__c = 'Count';
        s.ZVP_Child_Object_Field__c = 'Email,Name';
        s.Parent_Object_Field__c = 'ZVP_Billing_Contacts__c , AnnualRevenue';
        s.ZVP_RollUp_Last_Run__c = system.now() - 10000;
        s.ZVP_Last_N_Days_Modified__c = 30; // 30 Days Last Modified
        update s;


        List<Contact> lstCont = new List<Contact>();
        for ( Contact c: [select id, Name, AccountId from Contact]){

            c.Email = 'a3@yaya.com';
            lstCont.add(c);
        }
        update lstCont;
        Test.startTest();

        ZVP_Call_Custom_RollUp.Bulk_RollUp_Call('Test_Contacts_Rollup');

        Test.stopTest();
    }

    @IsTest
    public static void testQueRollup() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'QueueableBulkRollUp' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Queue',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = 'Test_Contacts_Rollup',
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Test.startTest();
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
        Test.stopTest();
    }
    @IsTest
    public static void testBatchRollup() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobBatchRollUp' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = 'Test_Contacts_Rollup',
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Test.startTest();
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
        Test.stopTest();
    }
    @IsTest
    public static void testBulkRollup() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();

        

        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobHandlerBulkRollUp' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Immediate',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = 'Test_Contacts_Rollup',
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Test.startTest();
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
        Test.stopTest();
    }

    @IsTest
    public static void testFlowCall() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobBatchAutoLaunchFlow' ,
                Background_Job_Key__c = 'RunCaseCaseClientSupportOwner_Flow',
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Batch_Size__c = 1,
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = 'Case_Client_Support_Owner',
                ZVP_Last_Run__c = lrun,
                ZVP_Query_to_Archive__c = 'Select Id from Contact Limit 1',
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Test.startTest();
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
        Test.stopTest();
    }

    @IsTest
    public static void testBulkRollup2() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();

        

        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobHandlerBulkRollUp' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Immediate',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = 'Test_Contacts_Rollup',
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Test.startTest();
        Type t;
        t = Type.forName('bkgjobHandlerBulkRollUp');
        bkgjobHandlerInterface v = (bkgjobHandlerInterface)t.newInstance();
        v.ProcessData();   
        Test.stopTest();
    }


}