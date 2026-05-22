/**
 * Created by akantipu on 4/22/2019.
 */
@IsTest
public class bkgjobBatchScheduler_Test {

    public  static Datetime lrun = System.now() - 10000;
    @TestSetup
    static void setup() {
        Test.startTest();

        System.runAs(new User(Id = UserInfo.getUserId())) { 
            User u2 = TestFactory.getUser(Util.c_NS_Manager_Profile, true);
        }

        Account Fran = TestFactory.CreateFranchiseAccount('9999');
        Account Pros = TestFactory.CreateFranchiseClientAccount(Fran, '99990123', true);
        

        User u2 = [ Select Id, name, AccountId from User where IsActive = True
                        and Profile_Name__c = :Util.c_NS_Manager_Profile 
                    Limit 1];

        Order__c o = New Order__c(Name = '999912345', ZVP_Account__c = Pros.id,
                            ZVP_Print_Account__c = Pros.id,
                            OwnerId = u2.id,
                            ZVP_Earliest_Delivery_Date__c = system.today());
        insert o;
        Test.stopTest();


    }

    @IsTest
    public static void testSchSelf() {
        system.schedule('bkg Job: Hour - Test1', '0 0 * * * ?', new bkgjobBatchScheduler());
    }

    @IsTest
    public static void testSchAll() {

        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobHandlerSample1' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Immediate',
                ZVP_Frequency__c = 'Weekly' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;

        //Datetime dt = Datetime.now().addSeconds(30);
        //Datetime dt = Datetime.now().addMinutes(5);
       // String sch = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ' + ' ? ' + dt.year();
       // System.schedule('bkg Job Scheduler-Test: ) ', '0 0 * * * ?', new bkgjobBatchScheduler());
       // system.schedule('bkg Job: Hour + 0 Min', '0 0 * * * ?', new bkgjobBatchScheduler());
        system.schedule('bkg Job: Hour + 0 Min-Test', '0 0 * * * ?', new bkgjobBatchSample1());
      //  System.schedule('bkg Job Batch: ) ', sch, new bkgjobBatchSample1());

        ID queuejobID = System.enqueueJob( bkgjobBatchScheduler.createInstance('bkgjobQueueSample1') );

        Type t;
        t = Type.forName('bkgjobHandlerSample1');
        bkgjobHandlerInterface v = (bkgjobHandlerInterface)t.newInstance();
        v.ProcessData();

    }

    @IsTest
    public static void testBatchJobMin() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobBatchSample1' ,
                ZVP_Active__c = true,
                ZVP_Job_Type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }

    @IsTest
    public static void testBatchJobHourly() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobBatchSample1' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Hourly' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }
    @IsTest
    public static void testBatchJobdaily() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobBatchSample1' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Daily' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today(),
                ZVP_Schedule_Start_Time__c =  Time.newInstance(00, 30, 2, 20),
                ZVP_Schedule_End_Time__c = Time.newInstance(23, 30, 2, 20) ));

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }
    @IsTest
    public static void testBatchJobWeekly() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobBatchSample1' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Weekly' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }

    @IsTest
    public static void testBatchJobQue() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobQueueSample1' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Queue',
                ZVP_Frequency__c = 'Hourly' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }

    @IsTest
    public static void testBatchJobImmed() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobHandlerSample1' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Immediate',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 30,
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }
    @IsTest
    public static void testBatchOwneTransfer() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobTransferOwner' ,
                Background_Job_Key__c = 'runTestOwnerTransfer',
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = 'Order__c',
                ZVP_Str_Param_2__c = 'ZVP_Account__r',
                ZVP_Query_to_Archive__c = 'and ZVP_Account__r.LastModifiedDate = LAST_N_DAYS:10',
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }
    @IsTest
    public static void testRestSch() {
        sfRest_bkgjobBatchSchedulerStart.doPost();
    }
    
    @IsTest
    public static void testBatchMonthly() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();

        lrun = System.now().addMonths(-2);
        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobQueueSample1' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Queue',
                ZVP_Frequency__c = 'Monthly' ,
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchScheduler(), 1);
    }
    
    @IsTest
    public static void testVPOOrderRollUp() {
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();

        lrun = System.now().addMonths(-1);
        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobBatchVPOrdersRollup' ,
                Background_Job_Key__c  = 'RunBatchVPOrdersRollup',
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Last_Run__c = lrun,
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
        Database.executeBatch(new bkgjobBatchVPOrdersRollup(), 1);
    }

}