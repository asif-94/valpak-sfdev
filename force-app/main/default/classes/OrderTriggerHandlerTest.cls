/**
 * Created by aturner on 5/17/18.
 * 
 */
@IsTest
private class OrderTriggerHandlerTest {
    public  static Datetime lrun = System.now() - 10000;
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();
        id LocalProductId = [select id from Product2 where name = 'Local' limit 1].id;
        List<SBQQ__QuoteLine__c> lstQl = [select id, Name,SBQQ__ProductCode__c, ZVP_Distribution_Type__c from SBQQ__QuoteLine__c];
        for (SBQQ__QuoteLine__c ql: lstQl) {
            if ( ql.SBQQ__ProductCode__c.contains('Local'))
                ql.ZVP_Distribution_Type__c = 'Local';
        } 
        update lstQl;

        Test.stopTest();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        List<ZVP_Distribution_Version__c> lstdv = [select id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c from ZVP_Distribution_Version__c];
        for ( ZVP_Distribution_Version__c dv : lstdv) {
               dv.ZVP_Pending_Add__c = false;
               dv.ZVP_Pending_Delete__c = false;    

        }
        update lstdv;

        List<ZVP_Job_NTA_Selection__c> lstJNS = [select id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Product__c
             from ZVP_Job_NTA_Selection__c];
        for ( ZVP_Job_NTA_Selection__c jns : lstJNS) {
               jns.ZVP_Pending_Add__c = false;
               jns.ZVP_Pending_Delete__c = false;
               jns.ZVP_Product__c = LocalProductId;
        }
        update lstJNS;

        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;
    }

    @IsTest
    static void addContractIdToOrder() {
        // setup method creates all the data


        Test.startTest();

        List<Order> orders = [SELECT Id FROM Order];

        // force contract creation
        orders[0].SBQQ__Contracted__c = false;
        update orders[0];
        orders[0].SBQQ__Contracted__c = true;
        update orders[0];

        Test.stopTest();

        List<Order> ordersWithoutContractId = [SELECT Id FROM Order WHERE ZVP_Contract__c = null];

        System.assertNotEquals(0, orders.size());
        System.assertEquals(0, ordersWithoutContractId.size());

    }

    @IsTest
    static void addContractIdToOrderManualMethodCall() {
        // setup method creates all the data


        Test.startTest();

        OrderTriggerHandler oth = new OrderTriggerHandler();
        List<Order> orders = [SELECT Id FROM Order];
        orders[0].Type = 'Amendment';
        oth.addContractIdToOrder(orders);

    }
    @IsTest
    static void OrdeProductSummCall() {
    
        Contract contract = [Select id,Status from Contract limit 1 ];
        system.debug('contract:' + contract);
        //List<Order> orders = [SELECT Id, ZVP_Contract__c FROM Order];
        ZVP_Background_Job__c bkg1 = new ZVP_Background_Job__c (
            Background_Job_Key__c  = 'RunSFDC_OrderProduct_Summary',
            ZVP_Apex_Class_Name__c = 'bkgjob_OrderProduct_Summary',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes' ,
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c =  system.now(),
            ZVP_Last_Run_Data_Processed__c = lrun,
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.Today(),
            ZVP_Select_Rows_Limit__c = 1000,
            ZVP_Records_per_Queue__c = 1   
            );
        insert bkg1;

        Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];
        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id, ServiceDate from OrderItem limit 2]){
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = contract.Id;
            ops.ZVP_Start_Date__c = op.ServiceDate;
            ops.ZVP_Origin_Order_Product__c = op.id;
            lstops.add(ops);
        }
        insert lstops;

        Test.startTest();
        Database.executeBatch(new bkgjob_OrderProduct_Summary(), 1);      
        Test.stopTest();

    }
    @IsTest
    static void OrdeProductSummCall2() {
        Set<Id> cids = new Set<Id>();
        Contract contract = [Select id,Status from Contract limit 1 ];
        cids.add(contract.Id);

        Test.startTest();
            Database.executeBatch(new bkgjob_OrderProduct_Summary(contract.Id), 1);      
        Test.stopTest();

        Database.executeBatch(new bkgjob_OrderProduct_Summary(cids), 1);  
    }
    
    @IsTest
    static void OrderSummaryIntfTest() {
 
    

        Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];
        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id from OrderItem limit 2]){
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = OrderCont.ZVP_Contract__c;
            ops.ZVP_Origin_Order_Product__c = op.id;
            lstops.add(ops);
        }
        insert lstops;
            
        Test.startTest();
// Call Order Product Summary Extract, for Testing Use Valpak Print
        List<sfRest_OrderProductsInterface.OrderProductData> lstOpd = 
		sfRest_OrderProductsInterface.getOrderProducts(OrderCont.ZVP_Contract__c,null,'Valpak Print');
        system.debug(JSON.serialize(lstOpd));	

        Test.stopTest();

    }
    
    @IsTest
    static void TestAccountProductRateBatch() {
        
        Contract contract = [Select id,Status from Contract limit 1 ];
        system.debug('contract:' + contract);
        //List<Order> orders = [SELECT Id, ZVP_Contract__c FROM Order];
        ZVP_Background_Job__c bkg1 = new ZVP_Background_Job__c (
            Background_Job_Key__c  = 'AccountProductRate',
            ZVP_Apex_Class_Name__c = 'bkgjob_AccountProductRate',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes' ,
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c =  system.now(),
            ZVP_Last_Run_Data_Processed__c = lrun,
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.Today(),
            ZVP_Select_Rows_Limit__c = 1000,
            ZVP_Records_per_Queue__c = 1     
            );
        insert bkg1;

        Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];
        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id, ServiceDate, Product2Id   from OrderItem limit 5]){
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = contract.Id;
            ops.ZVP_Start_Date__c = op.ServiceDate;
            ops.ZVP_Origin_Order_Product__c = op.id;
            ops.ZVP_Quantity__c = 1;
            ops.ZVP_Total_Price__c = 1;
            lstops.add(ops);
        }
        insert lstops;

        List<ZVP_Account_Product_Rate__c> lstapr = new List<ZVP_Account_Product_Rate__c>();
        for ( OrderItem op: [select Id, ServiceDate,Product2Id   from OrderItem limit 1]){
        ZVP_Account_Product_Rate__c apr = new ZVP_Account_Product_Rate__c();
        apr.ZVP_Account__c = OrderCont.AccountId;
        apr.ZVP_Product__c = op.Product2Id  ;
        apr.ZVP_Start_Date__c = op.ServiceDate;
        lstapr.add(apr);
        }
        insert lstapr;

        Test.startTest();
        Database.executeBatch(new bkgjob_AccountProductRate(), 1);      
        Test.stopTest();

    }

    @IsTest
    static void Test_VPOAuto_OrderInterface() {
        // setup method creates all the data

        List<Order> orders = [SELECT Id, ZVP_Contract__c ,AccountId,  Account.ZVP_Franchise__c  
            FROM Order];
        Id ContractId = orders[0].ZVP_Contract__c;
        Id OrderId = orders[0].id;
        Id actId = orders[0].AccountId;

        // Create New Staff
        Id franId =  orders[0].Account.ZVP_Franchise__c;
        Account f1 = [select id, Name, AccountNumber from Account where id = :FranId];
        ZVP_UserStaff__c userStaff1 = TestFactory.CreateFranchiseUserStaff(f1,'0023',true);
        ZVP_Staff_Sales_Header__c header = new ZVP_Staff_Sales_Header__c();
        insert header;

         // insert detail record with initial values
        ZVP_Staff_Sales_Detail__c detail = new ZVP_Staff_Sales_Detail__c();
        detail.ZVP_Staff_Sales_Header__c = header.Id;
        detail.ZVP_UserStaff__c = userStaff1.Id;
        detail.ZVP_Start_Date__c = Date.today().addDays(-2);
        detail.ZVP_End_Date__c = Date.today().addDays(1);
        detail.ZVP_Percentage_Responsible__c = 100;
        detail.ZVP_Override_Commission__c = 0;
        detail.ZVP_Commission_Type__c = 'Sales Rep';
        insert detail;


        List<OrderItem> lstOp = [select Id,   OrderItemNumber,ZVP_Sales_Line_Header__c,
        ZVP_Staff_Sales_Header__c,  ServiceDate ,
            ZVP_Product_Code__c 
        from OrderItem where OrderId = :OrderId and ZVP_Sales_Line_Header__c <> null];
        Id SlhId = lstOp[0].ZVP_Sales_Line_Header__c;

        // Update SS Header to All Lines
        for ( OrderItem op: lstOp ){
           // if ( op.ZVP_Product_Code__c.contains('Local'))
            op.ZVP_Staff_Sales_Header__c = header.id;
        }
        update lstOp;

        Order__c vo = new Order__c();
        vo.Name = '3261001234-1';
        vo.ZVP_Product__c = 'CP44';
        vo.ZVP_Sales_Line_Header__c = SlhId;
        vo.ZVP_Graphic_Order__c = '3261001234';
        vo.ZVP_Account__c = actId;
        vo.ZVP_Print_Account__c = actId;
        insert vo;

        Test.startTest();
        sfRest_VPOAuto_OrderInterface.sfIntfwrapper intfData = sfRest_VPOAuto_OrderInterface.getSFOrderData (ContractId,SlhId,'Amended Contract');
        System.debug('intfData:' +JSON.serialize( intfData));

        Test.stopTest();
        
    }

    @IsTest
    static void SalesDistTestCall() {
    
        Contract contract = [Select id,Status from Contract limit 1 ];
        system.debug('contract:' + contract);
        //List<Order> orders = [SELECT Id, ZVP_Contract__c FROM Order];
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

        Test.startTest();
        Database.executeBatch(new bkgjob_Sales_Distribution(), 10);      
        Test.stopTest();

    }

     @IsTest
    static void JobNTASummaryTestCall() {
    
        Contract contract = [Select id,Status from Contract limit 1 ];
         Set<Id> CIds = New Set<Id>();
        CIds.add(contract.id);

        system.debug('contract:' + contract);
        //List<Order> orders = [SELECT Id, ZVP_Contract__c FROM Order];
        ZVP_Background_Job__c bkg1 = new ZVP_Background_Job__c (
            Background_Job_Key__c  = 'RunJobNTA_Summary',
            ZVP_Apex_Class_Name__c = 'bkgjob_JobNTA_Summary',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes' ,
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c =  system.now(),
            ZVP_Last_Run_Data_Processed__c = lrun,
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.Today(),
            ZVP_Batch_Size__c   = 200,
            ZVP_Select_Rows_Limit__c = 1000,
            ZVP_Records_per_Queue__c = 100     
            );
        insert bkg1;
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);
        
        bkgjob_Sales_Distribution.OrderProduct_Summary(CIds);
       
        Test.startTest();
        Database.executeBatch(new bkgjob_JobNTA_Summary(), 100);
    //Test Coverage for Salesview Envelope Details: CP 8/14    
        Date mailDate;

        // Fetch  Mail Date
        ZVP_Sales_Distribution__c dist = [
            SELECT Id, ZVP_Mail_Date__c
            FROM ZVP_Sales_Distribution__c
            LIMIT 1
        ];
mailDate = dist.ZVP_Mail_Date__c;
         List<SalesViewController.EnvelopeRecord>  EnvelopeDetails = 
            SalesViewController.getEnvelopeDetails('All', maildate, maildate, null, 'All');
        Test.stopTest();

    }
}