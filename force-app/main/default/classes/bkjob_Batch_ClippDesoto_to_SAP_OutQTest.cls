@IsTest
public class bkjob_Batch_ClippDesoto_to_SAP_OutQTest {

    public  static Datetime lrun = System.now() - 10000;
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');

        testClpData.createClipperQuoteData('On-Page');

        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();
        
        // Update Job NTA Selection Product
        SBQQ__QuoteLine__c ql = [select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c,  SBQQ__Quantity__c,SBQQ__Product__c,  ZVP_Distribution_Type__c  
                            from SBQQ__QuoteLine__c where SBQQ__ProductCode__c = 'CL-HHP'];
                            
        List<ZVP_Job_NTA_Selection__c> lstjns = [select id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Product__c from ZVP_Job_NTA_Selection__c];
        for ( ZVP_Job_NTA_Selection__c jns: lstjns ){
            jns.ZVP_Product__c = ql.SBQQ__Product__c;
            jns.ZVP_Pending_Add__c = false;
            jns.ZVP_Pending_Delete__c = false;
        }
        update lstjns;

        List<ZVP_Job__c> lstJobs = new List<ZVP_Job__c>();
        for ( ZVP_Job__c j: [select id, Name, ZVP_Brand__c, ZVP_MailDate__c, ZVP_Delete_Flag__c from ZVP_Job__c]){
            j.ZVP_Brand__c = 'Clipp [01]';
            j.ZVP_MailDate__c = system.today().addDays(30);
            lstJobs.add(j);
        }
        update lstJobs;

        testClpData.manuallyCreateOrder();
        testClpData.activateOrder();

        // force contract creation
        testClpData.order.SBQQ__Contracted__c = false;
        update testClpData.order;
        testClpData.order.SBQQ__Contracted__c = true;
        update testClpData.order;

    }

    /*@IsTest
    static void SAPOrderIntfTest() { 
       
        Contract cont = [select id, ZVP_Rerun_OrdProdSummary__c from Contract limit 1];
        cont.ZVP_Rerun_OrdProdSummary__c = true;
        update cont;
    Test.startTest();
        List<ZVP_Job__c> jobs = [select Id, Name, ZVP_ONPAGE_LEGACY_PRN_DLN__c from ZVP_Job__c];
        for ( ZVP_Job__c job : jobs) {
            job.ZVP_ONPAGE_LEGACY_PRN_DLN__c = system.today().addDays(-1);
        }
        update jobs;

        List<ZVP_JobNTA__c> jns = [select id , Name, ZVP_Set_Pages__c from ZVP_JobNTA__c];
        for (ZVP_JobNTA__c jn: jns ){
            jn.ZVP_Set_Pages__c = 20;
        }
        update jns;
        
        Id jobId = Database.executeBatch(new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue(), 100);
    Test.stopTest();
    }

    
    @IsTest
    static void SalesDistTestCall() {
    
        Contract contract = [Select id,Status from Contract limit 1 ];
        system.debug('contract:' + contract);
        set<Id> cIds = new set<Id>();
        cIds.add(contract.Id);
        ZVP_Background_Job__c bkg1 = new ZVP_Background_Job__c (
            Background_Job_Key__c  = 'RunSFDC_Sales_Distribution',
            ZVP_Apex_Class_Name__c = 'bkgjob_Sales_Distribution',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes' ,
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c =  system.now(),
            ZVP_Last_Run_Data_Processed__c = lrun,
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.Today(),
            ZVP_Select_Rows_Limit__c = 1000,
            ZVP_Records_per_Queue__c = 10     
            );
        insert bkg1;

        Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];
        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id, ServiceDate from OrderItem ]){
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = contract.Id;
            ops.ZVP_Start_Date__c = op.ServiceDate;
            ops.ZVP_Origin_Order_Product__c = op.id;
            ops.ZVP_Latest_Order_Product__c = op.id;
            lstops.add(ops);
        }
        insert lstops;

         bkgjob_Sales_Distribution.OrderProduct_Summary(CIds) ;

        Test.startTest();
       
        ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
        oq1.ZVP_Queue_Type__c = 'Clipp Distribution';
        oq1.ZVP_Action_Type__c = 'Approved';
        oq1.ZVP_Related_Record_Id__c = 'Test';
        oq1.Status__c = 'NEW';
        insert oq1;
        
        Set<Id> JNIds = CPQ_Utils.getIdSetFromList([Select id from ZVP_JobNTA__c], 'Id');
        Id jobId = Database.executeBatch(new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue(JNIds), 100);     
        Test.stopTest();

    }*/

    
    @IsTest
    static void DesotoTestCall() {
    
        Contract contract = [Select id,Status, ZVP_Rerun_OrdProdSummary__c from Contract limit 1 ];
        contract.ZVP_Rerun_OrdProdSummary__c = true;
        update contract;

        system.debug('contract:' + contract);
        set<Id> cIds = new set<Id>();
        cIds.add(contract.Id);
 
        Test.startTest();
       
        ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
        oq1.ZVP_Queue_Type__c = 'Clipp Distribution';
        oq1.ZVP_Action_Type__c = 'Approved';
        oq1.ZVP_Related_Record_Id__c = 'Test';
        oq1.Status__c = 'NEW';
        insert oq1;
        
        Set<Id> JNIds = CPQ_Utils.getIdSetFromList([Select id from ZVP_JobNTA__c], 'Id');
        bkjob_Batch_ClippDesoto_to_SAP_OutQueue bkJobDesoto = new bkjob_Batch_ClippDesoto_to_SAP_OutQueue();
        Id jobId = Database.executeBatch(new bkjob_Batch_ClippDesoto_to_SAP_OutQueue(JNIds), 100);  
           
        Test.stopTest();

        bkjob_Batch_ClippDesoto_to_SAP_OutQueue.processJObNTA([Select id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Processed_Time_Desoto_to_SAP__c
                     from ZVP_JobNTA__c]);

    }

    /***********************************/
    /*@TestSetup
    static void setupData() {
        ZVP_Job__c job = new ZVP_Job__c(
            Name = 'Test Clipper Job',
            ZVP_is_Clipper_Magazine__c = true,
            ZVP_MailDate__c = Date.today().addDays(10)
        );
        insert job;

        ZVP_JobNTA__c nta = new ZVP_JobNTA__c(
            Name = 'Test NTA',
            ZVP_Job__c = job.Id,
            ZVP_Delete_Flag__c = false,
            ZVP_is_Sub_NTA__c = false,
            ZVP_Set_Pages__c = 1,
            ZVP_Processed_Time_Dist_to_SAP__c = null
        );
        insert nta;
    }

    @IsTest
    static void testBatchCreatesDistributionQueue() {
        ZVP_JobNTA__c nta = [
            SELECT Id, ZVP_Processed_Time_Dist_to_SAP__c
            FROM ZVP_JobNTA__c
            LIMIT 1
        ];

        Test.startTest();
        Database.executeBatch(
            new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue(new Set<Id>{ nta.Id }),
            200
        );
        Test.stopTest();
    }

    @IsTest
    static void testDuplicateDistributionQueueIsSkipped() {
        ZVP_JobNTA__c nta = [
            SELECT Id
            FROM ZVP_JobNTA__c
            LIMIT 1
        ];

        insert bkjob_Batch_ClippOrdDist_to_SAP_OutQueue.newOutQueue(
            'Clipp Distribution',
            'Approved',
            String.valueOf(nta.Id),
            ''
        );

        Test.startTest();
        new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue()
            .processJObNTA(new List<ZVP_JobNTA__c>{ nta });
        Test.stopTest();
    }

    @IsTest
    static void testNewOutQueueHelper() {
        bkjob_Batch_ClippDesoto_to_SAP_OutQueue bkJobDesoto = new bkjob_Batch_ClippDesoto_to_SAP_OutQueue();
        ZVP_QO_INTERFACE__c queueRec =
            bkjob_Batch_ClippOrdDist_to_SAP_OutQueue.newOutQueue(
                'Clipp Order',
                'Approved',
                '001000000000001AAA',
                'a00000000000001AAA'
            );

        
    }*/


}