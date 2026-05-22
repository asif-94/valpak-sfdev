@IsTest
private class SalesViewController_Test {
    /*private static CPQ_TestUtils.TestData createContractedSaleData() {
        CPQ_TestUtils.TestData td = new CPQ_TestUtils.TestData();
        
        td.createQuoteData(10, 100);
        td.createNTAData(2);
        td.createNtaSelectionsForQuote();
        
        td.markQuoteAccepted();
        td.manuallyCreateOrder();
        td.activateOrder();
        
        List<Contract> contracts = [
            SELECT Id, AccountId, ContractNumber, OwnerId
            FROM Contract
            LIMIT 1
        ];
        
        if (contracts.isEmpty()) {
            Contract con = new Contract(
                AccountId = td.account.Id,
                StartDate = Date.today(),
                ContractTerm = 12,
                Status = 'Draft',
                OwnerId = UserInfo.getUserId()
            );
            insert con;
            
            con.Status = 'Activated';
            update con;
            
            td.contract = con;
        } else {
            td.contract = contracts[0];
        }
        
        return td;
    }*/
    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');
        testClpData.createClipperQuoteData('On-Page');
        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();
        
        SBQQ__Quote__c qt = [Select id, Name,SBQQ__Status__c  from SBQQ__Quote__c Limit 1];
        qt.SBQQ__Status__c = 'Approved';
        update qt;
        qt.SBQQ__Status__c = 'Accepted';
        update qt;
        
        
        
        List<ZVP_Distribution_Version__c> lstdv = [select id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c from ZVP_Distribution_Version__c];
        for ( ZVP_Distribution_Version__c dv : lstdv) {
            dv.ZVP_Pending_Add__c = false;
            dv.ZVP_Pending_Delete__c = false;    
            
        }
        update lstdv;
        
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
        // Assign Parent Id Relation 
        List<OrderItem> lstOps = [select id, SBQQ__RequiredBy__c from OrderItem];
        Integer counter = -1;
        for ( OrderItem orderItem : lstOps) {
            counter++;
            System.debug(LoggingLevel.WARN, 'orderItem: ' + orderItem);
            if ( counter == 0)  continue;
            orderItem.SBQQ__RequiredBy__c = lstOps[0].Id;
        }
        update lstOps;
        testClpData.activateOrder();
        
        // force contract creation
        testClpData.order.SBQQ__Contracted__c = false;
        update testClpData.order;
        testClpData.order.SBQQ__Contracted__c = true;
        update testClpData.order;
        
        
        
        
        ZVP_Background_Job__c bkg1 = new ZVP_Background_Job__c (
            Background_Job_Key__c  = 'RunSFDC_OrderProduct_Summary',
            ZVP_Apex_Class_Name__c = 'bkgjob_OrderProduct_Summary',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes' ,
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c =  system.now(),
            ZVP_Last_Run_Data_Processed__c = system.now() - 10000,
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.Today()   
        );
        insert bkg1;
        
        Database.executeBatch(new bkgjob_OrderProduct_Summary(),1);
        Set<id> contIds = CPQ_Utils.getIdSetFromList([Select id from Contract], 'Id');
        Database.executeBatch(new bkgjob_Sales_Distribution(contIds), 1);
        
    }
    @IsTest
    static void testsoql() {
        system.debug('Test Limits...');
    }
    
    @IsTest
    static void testQuotes() {
        
        
        SBQQ__Quote__c qt = [Select id, Name,SBQQ__Status__c from SBQQ__Quote__c Limit 1];
        qt.SBQQ__Status__c = 'Accepted';
        update qt;
        
        for (SBQQ__QuoteLine__c ql: [Select Id, Name ,SBQQ__RequiredBy__c, ZVP_Ad_Request__c, ZVP_Distribution_Type__c 
                                     from SBQQ__QuoteLine__c ]){
                                         system.debug('test Quotes:' + ql);
                                         if ( ql.ZVP_Ad_Request__c != null  ){
                                             ql.ZVP_Distribution_Type__c = 'Outbound';
                                             update ql;
                                         }
                                     }
        Test.startTest();
        
        List<User> lstUsers = SalesViewController.getUserOptions();
        List<SalesViewController.quotedSale> qtSales = 
            SalesViewController.getInprogressSales('All','All', null, 'All', System.today().addDays(-60), System.today().addDays(60), New List<String>(), 'All',null);
        Test.stopTest();
    }
    
    @isTest
    static void testContracted() {
        
        Test.startTest();
        Util.wait(5000); 
        List<Order> ordList1 = [SELECT Id, AccountId, ZVP_Contract__c,SBQQ__Contracted__c,Status FROM Order Limit 1];
        for ( Order ord : ordList1){
            ord.status = 'Activated';
            ord.SBQQ__ContractingMethod__c = 'Single Contract';
            ord.SBQQ__PriceCalcStatus__c = 'Not Needed';
            ord.SBQQ__Contracted__c = false;
        }
        update ordList1;      // Activate Order
        
        Util.wait(5000);  
        List<Order> ordList2 = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1]; 
        for ( Order ord : ordList2){
            ord.SBQQ__Contracted__c = true;
        }
        update ordList2;      // Create Contract
        Test.stopTest(); 
        Util.wait(5000);    // Hope Contract Created in 10 Seconds
        
        List<Product2> lstProds = [select id, Name, ZVP_Deadline_Type__c from Product2];
        for ( Product2 p: lstProds){
            p.ZVP_Deadline_Type__c = 'OnPage';
        }
        update lstProds;
        
        //create OPS
        Contract cont = [Select Id, Name from Contract Limit 1];
        set<Id> cIds = new set<Id>();
        cIds.add(cont.Id);
        
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);
        
        List<SalesViewController.contractedSale> contSales1 = New List<SalesViewController.contractedSale>();
        
        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('ZVP_Order_Product_Summary__c') +
            ' ,ZVP_Contract__r.AccountId, ZVP_Contract__r.Account.Name ' +
            ' ,ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Contract__r.ContractNumber' +
            ' ,ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
            ' ,ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
            ' ,ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' +
            ' ,ZVP_Contract__r.Owner.Name  ' +
            ' ,ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Latest_Order_Product__r.Product2.Name ' +
            ' ,ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c' +
            ' ,ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
            ' ,ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
            ' ,ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
            ' ,ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
            ' ,ZVP_Latest_Order_Product__r.Product2.ZVP_is_Save_Wrap_onPage__c' +
            ' ,ZVP_Latest_Order_Product__r.Product2.ZVP_Deadline_Type__c' +
            ' , ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Print_Quantity__c' +
            ' ,ZVP_Ad_Request__r.CaseNumber ' +
            ' From  ZVP_Order_Product_Summary__c where ZVP_Latest_Order_Product__c != null  ' ;
        list<ZVP_Order_Product_Summary__c> lstOps =  Database.query(soql);
        
        List<ZVP_Distribution_Version__c> dvs = [select Id, Name, ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Supplements_Quantity__c, 
                                                 ZVP_Bulk_Quantity__c, ZVP_Ad_Request__c, ZVP_Ad_Request__r.CaseNumber,ZVP_Sales_Line_Header__c,
                                                 ZVP_Ad_Request__r.ZVP_Art_Deadline__c,
                                                 (select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Legacy_Issue__c,  ZVP_Mail_Date__c, ZVP_Distribution_Type__c, 
                                                  ZVP_Mailer__c, ZVP_JobNTA__r.ZVP_NTA_Qty__c,  ZVP_Pending_Add__c, ZVP_Pending_Delete__c , ZVP_Sales_Line_Header__c ,
                                                  ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c  ,
                                                  ZVP_Earliest_Order_Deadline__c,ZVP_Approved_Prf_Deadline__c,
                                                  ZVP_JobNTA__r.ZVP_Job__r.ZVP_InsDeadline_DT__c,
                                                  ZVP_JobNTA__r.ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                                                  ZVP_JobNTA__r.ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                                                  ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_ATP__c,
                                                  ZVP_Product__r.ZVP_Product_Group__c, ZVP_Product__r.ProductCode
                                                  from Job_NTA_Selections__r where ZVP_Sales_Line_Header__c <> null 
                                                  and ZVP_Pending_Delete__c = false )
                                                 from ZVP_Distribution_Version__c ];
        List<Case> AdReqs = [select Id, CaseNumber, Subject, ZVP_External_Graphic_ID__c,  Status,ZVP_MDC_Option__c, ZVP_Material_Codes__c , 
                             ZVP_Earliest_Service_Date__c,ZVP_Graphic_Links__c, ParentId , AccountId,ZVP_Auto_E_Repeated__c,
                             ZVP_Quote__c,ZVP_Quote__r.Name, ZVP_Quote__r.SBQQ__Status__c,
                             Owner.Name , Account.Name, ZVP_Art_Deadline__c,
                             Account.ZVP_External_ID__c,
                             Account.ZVP_Legacy_Acct_ID__c,
                             Account.ZVP_Prediction_Score__c,
                             Account.Owner.Name,
                             Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
                             Account.ZVP_Franchise__r.AccountNumber 
                             from Case ];
        //  Test.startTest();
        for (ZVP_Order_Product_Summary__c ops: lstOps ){
            SalesViewController.contractedSale sale = new SalesViewController.contractedSale(ops, AdReqs, dvs);
        }
        List<SalesViewController.contractedSale> contSales = 
            SalesViewController.getContractedSales('All','All', null, 'All', System.today().addDays(-60), System.today().addDays(60), New List<String>(),'All',null);
        // Test.stopTest();
        
        
    }
    
    @isTest
    static void testAdReq() {
        
        Account pros = [select Id, Name from Account where type = 'Client' Limit 1];
        
        
        
        Case c = New Case();
        c.RecordTypeId =  Util.getRecordType('ZVP_AD_Request_Record_Type');
        c.Subject = 'Test Ad Req 1';
        c.Description = 'Test Desc';
        c.type = 'Artwork - Ad Request';
        c.AccountId = pros.id;
        c.ZVP_Material_Codes__c = 'CL-HHP';
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        c.ZVP_Earliest_Approved_Prf_Deadline__c = System.today(); //CP
        c.Status = 'Working'; //CP
        try {
            insert c;
            
        }
        catch(DmlException e) {
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
        
        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('Case') +
            ' ,Owner.Name , Account.Name  ' +
            ' ,Account.ZVP_External_ID__c' +
            ' ,Account.ZVP_Legacy_Acct_ID__c' +
            ' ,Account.ZVP_Prediction_Score__c' +
            ' ,Account.Owner.Name' + 
            ' ,Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c ' +
            ' ,Account.ZVP_Franchise__r.AccountNumber' +
            ' ,ZVP_Quote__r.Name, ZVP_Quote__r.SBQQ__Status__c' + 
            ' From  Case  ' ;
        list<Case> lstCases =  Database.query(soql);
        
        Test.startTest();
        
        for (Case cs: lstCases ){
            SalesViewController.adreqData adr = new SalesViewController.adreqData(cs);
        }
        
        List<SalesViewController.adreqData> adReqList = 
            SalesViewController.getadReqData('All','All', null, 'All', System.today().addDays(-60), System.today().addDays(60), New List<String>(),'All',null);
        Test.stopTest();
    }
    
    
    @IsTest
    static void testSalesDist() {
        
        Test.startTest();
        Util.wait(5000); 
        List<Order> ordList1 = [SELECT Id, AccountId, ZVP_Contract__c,SBQQ__Contracted__c,Status FROM Order Limit 1];
        for ( Order ord : ordList1){
            ord.status = 'Activated';
            ord.SBQQ__ContractingMethod__c = 'Single Contract';
            ord.SBQQ__PriceCalcStatus__c = 'Not Needed';
            ord.SBQQ__Contracted__c = false;
        }
        update ordList1;      // Activate Order
        
        Util.wait(5000);  
        List<Order> ordList2 = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1]; 
        for ( Order ord : ordList2){
            ord.SBQQ__Contracted__c = true;
        }
        update ordList2;      // Create Contract
        Test.stopTest(); 
        Util.wait(5000);    // Hope Contract Created in 10 Seconds
        
        Contract cont = [Select Id, Name from Contract Limit 1];
        system.debug('contract:' + cont);
        
        // Assign Parent Id Relation 
        List<OrderItem> lstOis = [select id, SBQQ__RequiredBy__c from OrderItem];
        Integer counter = -1;
        for ( OrderItem orderItem : lstOis) {
            counter++;
            System.debug(LoggingLevel.WARN, 'orderItem: ' + orderItem);
            if ( counter == 0)  continue;
            orderItem.SBQQ__RequiredBy__c = lstOis[0].Id;
        }
        update lstOis;
        
        //List<Order> orders = [SELECT Id, ZVP_Contract__c FROM Order];
        ZVP_Background_Job__c bkg1 = new ZVP_Background_Job__c (
            Background_Job_Key__c  = 'RunSFDC_Sales_Distribution',
            ZVP_Apex_Class_Name__c = 'bkgjob_Sales_Distribution',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes' ,
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c =  system.now(),
            ZVP_Last_Run_Data_Processed__c = System.now() - 10000,
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.Today()   
        );
        insert bkg1;
        
        Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];
        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id, ServiceDate from OrderItem ]){
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = cont.Id;
            ops.ZVP_Start_Date__c = op.ServiceDate;
            ops.ZVP_Origin_Order_Product__c = op.id;
            ops.ZVP_Latest_Order_Product__c = op.id;
            lstops.add(ops);
        }
        insert lstops;
        
        //Database.executeBatch(new bkgjob_Sales_Distribution(), 1);
        
        set<Id> cIds = new set<Id>();
        cIds.add(cont.Id);
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);
        
        bkgjob_Sales_Distribution.OrderProduct_Summary(CIds);
        
        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' + 
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c ' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c ' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c ' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;
        
        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        list<ZVP_Sales_Distribution__c> lstDist = Database.query(soql);
        for ( ZVP_Sales_Distribution__c sd: lstDist ){
            SalesViewController.EnvelopeRecord envRec = new SalesViewController.EnvelopeRecord(sd);
        }
        //update lstDist;
        
        
        // Test.startTest();
        
        for (ZVP_Sales_Distribution__c sd: lstDist ){
            SalesViewController.SalesDistribution sw =
                new SalesViewController.SalesDistribution(sd);
            SalesViewController.AllocatedSalesData aw =
                new SalesViewController.AllocatedSalesData(sd);
            SalesViewController.EnvelopeRecord ew =
                new SalesViewController.EnvelopeRecord(sd);
            system.debug('sd:' + sd);
            SalesViewController.SalesDistribution slsdist = new SalesViewController.SalesDistribution(sd);
            
        }
        
        
        
        List<SalesViewController.SalesDistribution> slsdists = 
            SalesViewController.getMailingSales('All','All', null, 'All', System.today().addDays(-60), System.today().addDays(60), New List<String>(), 'All',null, 'All');
        
        List<SalesViewController.MagazineSummary>  magSumm = 
            SalesViewController.getMagazineSummary('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null, 'All', 'All');
        
        List<ZVP_JobNTA__c>  envSumm = 
            SalesViewController.getEnvelopeSummary('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null, 'All');
        
        salesViewController.getUserMarketFranchiseIds( UserInfo.getUserId() );
        
        
        
        // Test.stopTest();
        
    } 
    
    @IsTest
    static void testMazSummary() {
        
        Test.startTest();
        Util.wait(5000); 
        List<Order> ordList1 = [SELECT Id, AccountId, ZVP_Contract__c,SBQQ__Contracted__c,Status FROM Order Limit 1];
        for ( Order ord : ordList1){
            ord.status = 'Activated';
            ord.SBQQ__ContractingMethod__c = 'Single Contract';
            ord.SBQQ__PriceCalcStatus__c = 'Not Needed';
            ord.SBQQ__Contracted__c = false;
        }
        update ordList1;      // Activate Order
        
        Util.wait(5000);  
        List<Order> ordList2 = [SELECT Id, OrderNumber, Status,SBQQ__ContractingMethod__c,SBQQ__PriceCalcStatus__c, SBQQ__Contracted__c FROM Order Limit 1]; 
        for ( Order ord : ordList2){
            ord.SBQQ__Contracted__c = true;
        }
        update ordList2;      // Create Contract
        Test.stopTest(); 
        Util.wait(5000);    // Hope Contract Created in 10 Seconds
        
        
        Contract cont = [Select Id, Name from Contract Limit 1];
        system.debug('contract:' + cont);
        set<Id> cIds = new set<Id>();
        cIds.add(cont.Id);
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);
        
        // 1. Query OPS once
        List<ZVP_Order_Product_Summary__c> lstOps = [
            SELECT Id, ZVP_Contract__c, ZVP_Origin_Order_Product__c, ZVP_Latest_Order_Product__c
            FROM ZVP_Order_Product_Summary__c
        ];
        
        // 2. Update OPS in memory
        for (ZVP_Order_Product_Summary__c ops : lstOps) {
            ops.ZVP_Origin_Order_Product__c = ops.ZVP_Latest_Order_Product__c;
        }
        update lstOps;
        
        
        // 3. Query Job NTA Selection ONCE (moved outside loop)
        List<ZVP_Job_NTA_Selection__c> lstJNS = [
            SELECT Id, ZVP_JobNTA__c
            FROM ZVP_Job_NTA_Selection__c
        ];
        
        // 4. Prepare inserts
        List<ZVP_Sales_Distribution__c> lstSD_toInsert = new List<ZVP_Sales_Distribution__c>();
        Set<Id> jnIds = new Set<Id>();
        
        for (ZVP_Order_Product_Summary__c ops : lstOps) {
            for (ZVP_Job_NTA_Selection__c jns : lstJNS) {
                
                ZVP_Sales_Distribution__c sd = new ZVP_Sales_Distribution__c();
                sd.ZVP_Contract__c = ops.ZVP_Contract__c;
                sd.ZVP_Order_Product_Summary__c = ops.Id;
                sd.ZVP_Job_NTA_Selection__c = jns.Id;
                
                lstSD_toInsert.add(sd);
                
                if (jns.ZVP_JobNTA__c != null) {
                    jnIds.add(jns.ZVP_JobNTA__c);
                }
            }
        }
        
        // 5. Bulk insert
        if (!lstSD_toInsert.isEmpty()) {
            insert lstSD_toInsert;
        }
        
        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' + 
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
            ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
            ' , ZVP_Mail_Date__c, ZVP_NTA_Qty__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
            ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;
        
        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        list<ZVP_Sales_Distribution__c> lstDist = Database.query(soql);
        
        bkgjob_JobNTA_Summary.CalcMagazineSummary(jnIds);       // Job NTA Magzine Summary Test
        
        //Test.startTest();
        date maildate;
        for (ZVP_Sales_Distribution__c sd: lstDist ){
            maildate = sd.ZVP_Mail_Date__c;
            SalesViewController.SalesDistribution slsdist = new SalesViewController.SalesDistribution(sd);
        }
        system.debug('Distribution List....'+lstDist);
        // Calc Job NTA Summaries 
        Set<Id> jobNTAIds = CPQ_Utils.getIdSetFromList([Select Id from ZVP_JobNTA__c], 'Id');
        //SalesViewController.CalcMagazineSummary(jobNTAIds);
        
        //SalesViewController.CalcEnvelopeSummary(jobNTAIds); // Env Summary
        //CP New Job Record
        // Update the related ZVP_Franchise__c record
        // 
        
        Account franchise = [
            SELECT Id, ZVP_Acct_Sales_Org_571__c
            FROM Account
            LIMIT 1
        ];
        
        franchise.ZVP_Acct_Sales_Org_571__c = true;
        update franchise;
        
        ZVP_Job__c JobRecord = [
            SELECT Id, ZVP_Franchise_ID__c
            FROM ZVP_Job__c
            LIMIT 1
        ];
        ZVP_JobNTA__c jobNTA = [
            SELECT Id,ZVP_Legacy_Issue__c,ZVP_Magazine_Sold_Pages__c 
            FROM ZVP_JobNTA__c where ZVP_Job__c =:JobRecord.Id
            LIMIT 1
        ];
        jobNTA.ZVP_Legacy_Issue__c = 'IC1';
        jobNTA.ZVP_Magazine_Sold_Pages__c = 20;
        update jobNTA;
        
        //CP
        
        List<SalesViewController.SalesDistribution> slsdists = 
            SalesViewController.getMailingSales('All','All', null, 'All', System.today().addDays(-60), System.today().addDays(60), New List<String>(), 'All', null, 'All');
        
        List<SalesViewController.MagazineSummary>  magSumm = 
            SalesViewController.getMagazineSummary('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null, 'All', 'All');
        
        List<SalesViewController.MagazineAvailability>  magAvail = 
            SalesViewController.getMagazineAvailability('All', 'All', null, 'All',System.today().addDays(-60), System.today().addDays(60), New List<String>(), null,'All');
        
        
        
    }
    
    
    
    @IsTest
    static void testMazSummaryOpenClose() {
        
        Test.startTest();
        
        List<SalesViewController.MagazineSummary> magSumm = new List<SalesViewController.MagazineSummary>();
        integer index = 0;
        for( ZVP_JobNTA__c jn : [Select Id, Name,ZVP_Job__r.ZVP_MailDate__c, ZVP_Job_Franchise_Display_Name__c , ZVP_Job__r.ZVP_Brand__c,  
                                 ZVP_Legacy_Issue__c from ZVP_JobNTA__c where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true]){
                                     
                                     SalesViewController.MagazineSummary ms1 = new SalesViewController.MagazineSummary();
                                     ms1.index = index++;
                                     ms1.key = jn.Name;
                                     ms1.MailDate = jn.ZVP_Job__r.ZVP_MailDate__c;
                                     ms1.Mailer = jn.ZVP_Job_Franchise_Display_Name__c;
                                     ms1.issueCode = jn.ZVP_Legacy_Issue__c;
                                     ms1.issueName = jn.ZVP_Legacy_Issue__c;
                                     ms1.pageGoal = 10;
                                     ms1.brand = jn.ZVP_Job__r.ZVP_Brand__c;
                                     ms1.jobNTA = jn.Name;
                                     ms1.isSelected = true;
                                     magSumm.add(ms1);
                                 }
        
        for (SalesViewController.MagazineSummary ms : magSumm)  {
            ms.isSelected = true;
            ms.setPages = 20;
            
        }
        List<SalesViewController.MagazineSummary>  magSummResset =   SalesViewController.magazineBookCloseOpen(magSumm, 'SetPages');
        List<SalesViewController.MagazineSummary>  magSummResval =   SalesViewController.magazineBookCloseOpen(magSumm, 'Validate');
        List<SalesViewController.MagazineSummary>  magSummRescls =   SalesViewController.magazineBookCloseOpen(magSumm, 'Close');
        // Mimick the Digest book
        for (SalesViewController.MagazineSummary ms : magSumm)  {
            ms.bookCloseStatus = 'Closed';
        }
        
        
        List<SalesViewController.MagazineSummary>  magSummRes2 =   SalesViewController.magazineBookCloseOpen(magSumm, 'Re-Open');
        
        // Mimick the Digest book
        for (SalesViewController.MagazineSummary ms : magSumm)  {
            ms.Brand = 'Digest';
            ms.bookCloseStatus = 'Re-Open';
            ms.isSelected = true;
            ms.Count_Front = 1;
            ms.Count_Back = 1;
            ms.tot_pages = 24;
        }
        List<SalesViewController.MagazineSummary>  magSummRes3 =   SalesViewController.magazineBookCloseOpen(magSumm, 'Close');
        
        Test.stopTest();
        
    }
    
    @IsTest
    static void testPendingSales() {
        String soqlPend = 'SELECT Id, Name, SBQQ__Quote__c, SBQQ__EffectiveStartDate__c '+
            ' ,SBQQ__Quantity__c,ZVP_Print_Quantity__c, SBQQ__NetTotal__c, ZVP_is_Desoto_Scenario_Req__c'+
            ' ,SBQQ__ProductName__c, SBQQ__ProductCode__c, ZVP_QL_Deal_Name__c' + 
            ' ,ZVP_Ad_Request__c, ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c' +
            ' ,ZVP_Bundle_Deal_Name__c, ZVP_Discount_Promotion__c, ZVP_Desoto_Scenario__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Account__r.Name ' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.Owner.Name, SBQQ__Quote__r.SBQQ__Status__c' + 
            ' ,SBQQ__Quote__r.Name, SBQQ__Quote__r.SBQQ__Type__c ' +
            ' ,SBQQ__Quote__r.Owner.Name  ' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c ' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber' +
            ' ,SBQQ__Product__r.ZVP_Product_Group__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c	';
        
        soqlPend  += ' From  SBQQ__QuoteLine__c  ' ;
        soqlPend  += ' Where SBQQ__RequiredBy__c != null ' ;        // Skip Bundle Parents
        
        Test.startTest();
        for ( SBQQ__QuoteLine__c ql: Database.query(soqlPend)){ // Read QLs
            SalesViewController.PendingSalesData pendSales = new SalesViewController.PendingSalesData(ql);
        }
        Test.stopTest();
    }
    
    
    
    @IsTest
    static void testDistVer() {
        
        List<Product2> lstProds = [select id, Name, ZVP_Deadline_Type__c from Product2];
        for ( Product2 p: lstProds){
            p.ZVP_Deadline_Type__c = 'OnPage';
        }
        update lstProds;
        
        String soql = 'SELECT Id, Name, SBQQ__Quote__c, SBQQ__EffectiveStartDate__c '+
            ' ,SBQQ__Quantity__c,ZVP_Print_Quantity__c, SBQQ__NetTotal__c, ZVP_is_Desoto_Scenario_Req__c'+
            ' ,SBQQ__ProductName__c, SBQQ__ProductCode__c, ZVP_QL_Deal_Name__c' + 
            ' ,SBQQ__Product__r.ZVP_Deadline_Type__c, SBQQ__Product__r.ZVP_is_Save_Wrap_onPage__c' +
            ' ,ZVP_Ad_Request__c, ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c, SBQQ__ProductFamily__c' +
            ' ,ZVP_Bundle_Deal_Name__c, ZVP_Discount_Promotion__c, ZVP_Desoto_Scenario__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Account__r.Name ' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.Owner.Name, SBQQ__Quote__r.SBQQ__Status__c' + 
            ' ,SBQQ__Quote__r.Name, SBQQ__Quote__r.SBQQ__Type__c ' +
            ' ,SBQQ__Quote__r.Owner.Name  ' +
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c ' +
            ' ,SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c ' +
            ' ,SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c' + 
            ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber' +
            ' ,SBQQ__Product__r.ZVP_Product_Group__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c	';
        
        soql  += ' From  SBQQ__QuoteLine__c  ' ;
        soql  += ' Where SBQQ__RequiredBy__c != null ' ;        // Skip Bundle Parents
        
        list<ZVP_Distribution_Version__c> distVers= [select Id, Name, ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Supplements_Quantity__c, 
                                                     ZVP_Bulk_Quantity__c, ZVP_Ad_Request__c, ZVP_Ad_Request__r.CaseNumber,ZVP_Sales_Line_Header__c,
                                                     (select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Legacy_Issue__c, 
                                                      ZVP_Earliest_Order_Deadline__c,ZVP_Approved_Prf_Deadline__c,
                                                      ZVP_Mail_Date__c, ZVP_Distribution_Type__c, 
                                                      ZVP_Mailer__c, ZVP_JobNTA__r.ZVP_NTA_Qty__c,  ZVP_Pending_Add__c, ZVP_Pending_Delete__c , ZVP_Sales_Line_Header__c ,
                                                      ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c  ,
                                                      ZVP_JobNTA__r.ZVP_Job__r.ZVP_InsDeadline_DT__c,
                                                      ZVP_JobNTA__r.ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                                                      ZVP_JobNTA__r.ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                                                      ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_ATP__c,
                                                      ZVP_Product__r.ZVP_Product_Group__c, ZVP_Product__r.ProductCode
                                                      from Job_NTA_Selections__r where ZVP_Sales_Line_Header__c <> null 
                                                      and ZVP_Pending_Delete__c = false )
                                                     from ZVP_Distribution_Version__c] ;
        
        Test.startTest();
        
        
        for ( SBQQ__QuoteLine__c ql: Database.query(soql)){ // Read QLs
            SalesViewController.quotedSale qlsale = new SalesViewController.quotedSale(ql, null, distVers );
        }   
        
        Test.stopTest();
    }         
    
    
    @IsTest
    static void testSalesViewControllerFilteredBranches() {
        Account client = [
            SELECT Id, Name, ZVP_Franchise__c, Owner.Name
            FROM Account
            WHERE Type = 'Client'
            LIMIT 1
        ];
        
        Account franchise = [
            SELECT Id, ZVP_Franchise_Operational_Region__c
            FROM Account
            WHERE Id = :client.ZVP_Franchise__c
            LIMIT 1
        ];
        //franchise.ZVP_Franchise_Operational_Region__c = 'East';
        //update franchise;
        
        List<String> selectedUsers = new List<String>{ client.Owner.Name };
            
            // Keep quote lines eligible for in-progress sales branch coverage.
            List<SBQQ__QuoteLine__c> quoteLines = [
                SELECT Id, ZVP_Distribution_Type__c, ZVP_Discount_Promotion__c,
                ZVP_Desoto_Scenario__c, ZVP_Sales_Line_Header__c
                FROM SBQQ__QuoteLine__c
                WHERE SBQQ__RequiredBy__c != null
            ];
        for (SBQQ__QuoteLine__c ql : quoteLines) {
            ql.ZVP_Distribution_Type__c = 'Local';
            ql.ZVP_Discount_Promotion__c = 'Standard';
            ql.ZVP_Desoto_Scenario__c = 2;
        }
        update quoteLines;
        
        List<Product2> products = [
            SELECT Id, ZVP_Product_Group__c, ZVP_Deadline_Type__c,
            ZVP_is_Save_Wrap_onPage__c
            FROM Product2
            WHERE ProductCode = 'CL-HHP'
            LIMIT 1
        ];
        for (Product2 p : products) {
            p.ZVP_Deadline_Type__c = 'OnPage';
        }
        update products;
        
        List<ZVP_Job__c> jobs = [
            SELECT Id, ZVP_is_Clipper_Magazine__c, ZVP_MailDate__c,
            ZVP_Brand__c
            FROM ZVP_Job__c
        ];
        for (ZVP_Job__c job : jobs) {
            job.ZVP_MailDate__c = Date.today().addDays(30);
            job.ZVP_Brand__c = 'Clipp [01]';
        }
        update jobs;
        
        List<ZVP_JobNTA__c> ntas = [
            SELECT Id, ZVP_Legacy_Issue__c, ZVP_Projected_Quantity__c,
            ZVP_Number_of_Pages__c, ZVP_NTA_Desc__c
            FROM ZVP_JobNTA__c
        ];
        Integer i = 0;
        for (ZVP_JobNTA__c nta : ntas) {
            i++;
            nta.ZVP_Legacy_Issue__c = 'ISS-' + i;
            nta.ZVP_Projected_Quantity__c = 10000;
            nta.ZVP_Number_of_Pages__c = 32;
            nta.ZVP_NTA_Desc__c = 'Test NTA ' + i;
        }
        update ntas;
        
        Test.startTest();
        
        System.assertNotEquals(
            null,
            SalesViewController.getInprogressSales(
                'MyAccounts', 'East', client.ZVP_Franchise__c, 'Clipper Print',
                Date.today().addDays(-60), Date.today().addDays(60),
                selectedUsers, 'Standard', client.Name
            )
        );
        
        System.assertNotEquals(
            null,
            SalesViewController.getContractedSales(
                'MyAccounts', 'East', client.ZVP_Franchise__c, 'Clipper Print',
                Date.today().addDays(-60), Date.today().addDays(60),
                selectedUsers, 'Standard', client.Name
            )
        );
        
        System.assertNotEquals(
            null,
            SalesViewController.getadReqData(
                'MyAccounts', 'East', client.ZVP_Franchise__c, 'Clipper Print',
                Date.today().addDays(-60), Date.today().addDays(60),
                selectedUsers, 'Open & Completed', client.Name
            )
        );
        
        System.assertNotEquals(
            null,
            SalesViewController.getMailingSales(
                'MyAccounts', 'East', client.ZVP_Franchise__c, 'Clipper Print',
                Date.today().addDays(-60), Date.today().addDays(60),
                selectedUsers, 'Standard', 'ISS-', 'All'
            )
        );
        
        System.assertNotEquals(
            null,
            SalesViewController.getMagazineAllocation(
                'MyAccounts', 'East', client.ZVP_Franchise__c, 'Clipper Print',
                Date.today().addDays(-60), Date.today().addDays(60),
                selectedUsers, 'ISS-', 'All'
            )
        );
        
        // Covers early return when no magazine jobs are in range.
        System.assertEquals(
            null,
            SalesViewController.getMagazineAllocation(
                'All', 'All', null, 'All',
                Date.today().addYears(5), Date.today().addYears(5).addDays(30),
                new List<String>(), null, 'All'
            )
        );
        
        Test.stopTest();
    }
    
    @IsTest
    static void testMagazineAvailability_AllCoverBranches() {
        List<ZVP_Job__c> jobs = [
            SELECT Id, ZVP_is_Clipper_Magazine__c, ZVP_MailDate__c, ZVP_Brand__c
            FROM ZVP_Job__c
        ];
        for (ZVP_Job__c j : jobs) {
            j.ZVP_MailDate__c = Date.today().addDays(30);
            j.ZVP_Brand__c = 'Clipp [01]';
        }
        update jobs;
        
        List<ZVP_JobNTA__c> ntas = [
            SELECT Id, ZVP_Legacy_Issue__c, ZVP_Projected_Quantity__c,
            ZVP_Number_of_Pages__c, ZVP_NTA_Desc__c,
            ZVP_Magazine_Client_Front__c,
            ZVP_Magazine_Client_Back__c,
            ZVP_Magazine_Client_Cover_Wrap_Card__c
            FROM ZVP_JobNTA__c
        ];
        Integer i = 0;
        for (ZVP_JobNTA__c nta : ntas) {
            i++;
            nta.ZVP_Legacy_Issue__c = 'ISS-' + i;
            nta.ZVP_Projected_Quantity__c = 10000;
            nta.ZVP_Number_of_Pages__c = 32;
            nta.ZVP_NTA_Desc__c = 'Availability Test ' + i;
            nta.ZVP_Magazine_Client_Front__c = null;
            nta.ZVP_Magazine_Client_Back__c = null;
            nta.ZVP_Magazine_Client_Cover_Wrap_Card__c = null;
        }
        update ntas;
        
        Test.startTest();
        
        System.assertNotEquals(null,
                               SalesViewController.getMagazineAvailability(
                                   'All', 'All', null, 'All',
                                   Date.today().addDays(-60), Date.today().addDays(60),
                                   new List<String>(), 'ISS-', 'All'
                               )
                              );
        
        System.assertNotEquals(null,
                               SalesViewController.getMagazineAvailability(
                                   'All', 'All', null, 'All',
                                   Date.today().addDays(-60), Date.today().addDays(60),
                                   new List<String>(), 'ISS-', 'FrontCover'
                               )
                              );
        
        System.assertNotEquals(null,
                               SalesViewController.getMagazineAvailability(
                                   'All', 'All', null, 'All',
                                   Date.today().addDays(-60), Date.today().addDays(60),
                                   new List<String>(), 'ISS-', 'BackCover'
                               )
                              );
        
        System.assertNotEquals(null,
                               SalesViewController.getMagazineAvailability(
                                   'All', 'All', null, 'All',
                                   Date.today().addDays(-60), Date.today().addDays(60),
                                   new List<String>(), 'ISS-', 'CardWrap'
                               )
                              );
        
        System.assertEquals(null,
                            SalesViewController.getMagazineAvailability(
                                'All', 'All', null, 'All',
                                Date.today().addYears(5), Date.today().addYears(5).addDays(30),
                                new List<String>(), null, 'All'
                            )
                           );
        
        Test.stopTest();
    }
    
    @IsTest
    static void testMagazineBookCloseOpen_AllActions() {
        List<ZVP_Job__c> jobs = [
            SELECT Id, ZVP_is_Clipper_Magazine__c, ZVP_MailDate__c, ZVP_Brand__c
            FROM ZVP_Job__c
        ];
        for (ZVP_Job__c j : jobs) {
            j.ZVP_MailDate__c = Date.today().addDays(30);
            j.ZVP_Brand__c = 'Clipp [01]';
        }
        update jobs;
        
        List<ZVP_JobNTA__c> ntas = [
            SELECT Id, Name, ZVP_Legacy_Issue__c, ZVP_NTA_Desc__c,
            ZVP_Job__r.ZVP_MailDate__c,
            ZVP_Job__r.ZVP_Brand__c,
            ZVP_Job_Franchise_Display_Name__c,
            ZVP_Clipper_Book_Closing_Status__c
            FROM ZVP_JobNTA__c
            WHERE ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true
        ];
        
        List<SalesViewController.MagazineSummary> summaries =
            new List<SalesViewController.MagazineSummary>();
        
        Integer idx = 0;
        for (ZVP_JobNTA__c jn : ntas) {
            SalesViewController.MagazineSummary ms =
                new SalesViewController.MagazineSummary();
            
            ms.Id = jn.Id;
            ms.index = idx++;
            ms.key = jn.Name;
            ms.MailDate = jn.ZVP_Job__r.ZVP_MailDate__c;
            ms.Mailer = jn.ZVP_Job_Franchise_Display_Name__c;
            ms.issueCode = jn.ZVP_Legacy_Issue__c;
            ms.issueName = jn.ZVP_NTA_Desc__c;
            ms.pageGoal = 10;
            ms.brand = jn.ZVP_Job__r.ZVP_Brand__c;
            ms.jobNTA = jn.Name;
            ms.isSelected = true;
            ms.Count_Front = 0;
            ms.Count_Back = 0;
            ms.tot_pages = 8;
            ms.bookCloseStatus = 'Open';
            
            summaries.add(ms);
        }
        
        Test.startTest();
        
        System.assertNotEquals(null,
                               SalesViewController.magazineBookCloseOpen(summaries, 'Validate')
                              );
        
        System.assertNotEquals(null,
                               SalesViewController.magazineBookCloseOpen(summaries, 'Close')
                              );
        
        for (SalesViewController.MagazineSummary ms : summaries) {
            ms.bookCloseStatus = 'Closed';
        }
        
        System.assertNotEquals(null,
                               SalesViewController.magazineBookCloseOpen(summaries, 'Re-Open')
                              );
        
        List<SalesViewController.MagazineSummary> notSelected =
            new List<SalesViewController.MagazineSummary>();
        for (SalesViewController.MagazineSummary ms : summaries) {
            SalesViewController.MagazineSummary cloneMs =
                new SalesViewController.MagazineSummary();
            cloneMs.Id = ms.Id;
            cloneMs.isSelected = false;
            notSelected.add(cloneMs);
        }
        
        System.assertEquals(0,
                            SalesViewController.magazineBookCloseOpen(notSelected, 'Validate').size()
                           );
        
        for (SalesViewController.MagazineSummary ms : summaries) {
            ms.brand = 'Digest';
            ms.bookCloseStatus = 'Re-Open';
            ms.isSelected = true;
            ms.Count_Front = 1;
            ms.Count_Back = 1;
            ms.tot_pages = 24;
        }
        
        System.assertNotEquals(null,
                               SalesViewController.magazineBookCloseOpen(summaries, 'Close')
                              );
        
        Test.stopTest();
    }    
    
    @IsTest
    static void testWrapper_MagazineAllocation() {
        SalesViewController.MagazineAllocation w =
            new SalesViewController.MagazineAllocation();
        
        System.assertEquals(0, w.Count_Full);
        System.assertEquals(0, w.TotalPrice);
        System.assertNotEquals(null, w.AllocatedSales);
        System.assertNotEquals(null, w.PendingSales);
    }
    
    @IsTest
    static void testWrapper_MagazineSummary() {
        SalesViewController.MagazineSummary w =
            new SalesViewController.MagazineSummary();
        
        System.assertEquals(0, w.projecetdQty);
        System.assertEquals(0, w.Count_Front);
        System.assertEquals(false, w.isSelected);
        System.assertEquals(false, w.allowBookClosing);
    }
    
    @IsTest
    static void testWrapper_MagazineAvailability() {
        SalesViewController.MagazineAvailability w =
            new SalesViewController.MagazineAvailability();
        
        w.key = 'TEST';
        w.issueCode = 'ISS-001';
        w.frontCover = 'Available';
        
        System.assertEquals(0, w.projecetdQty);
        System.assertEquals('ISS-001', w.issueCode);
    }
    
    @IsTest
    static void testWrapper_AdReqData() {
        Case c = [
            SELECT Id, CaseNumber, Status, Subject,
            ZVP_External_Graphic_ID__c, ZVP_Graphic_Links__c,
            ZVP_Material_Codes__c, ZVP_Earliest_Service_Date__c,
            ParentId, ZVP_Quote__c, ZVP_Quote__r.Name,
            ZVP_Quote__r.SBQQ__Status__c, ZVP_Auto_E_Repeated__c,
            AccountId, Account.Name, Account.ZVP_External_ID__c,
            Account.ZVP_Legacy_Acct_ID__c, Account.ZVP_Prediction_Score__c,
            Account.Owner.Name,
            Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
            Account.ZVP_Franchise__r.AccountNumber
            FROM Case
            WHERE AccountId != null
            LIMIT 1
        ];
        
        SalesViewController.adreqData w =
            new SalesViewController.adreqData(c);
        
        System.assertEquals(c.Id, w.CaseId);
        System.assertEquals(c.CaseNumber, w.CaseNumber);
    }
    
    @IsTest
    static void testWrapper_QuotedSaleAndPendingSalesData() {
        SBQQ__QuoteLine__c ql = [
            SELECT Id, Name, SBQQ__Quote__c, SBQQ__EffectiveStartDate__c,
            SBQQ__Quantity__c, ZVP_Print_Quantity__c, SBQQ__NetTotal__c,
            SBQQ__ProductName__c, SBQQ__ProductCode__c,
            ZVP_QL_Deal_Name__c, ZVP_Discount_Promotion__c,
            ZVP_is_Desoto_Scenario_Req__c, ZVP_Desoto_Scenario__c,
            SBQQ__Quote__r.SBQQ__Account__c,
            SBQQ__Quote__r.SBQQ__Account__r.Name,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c,
            SBQQ__Quote__r.SBQQ__Account__r.Owner.Name,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber,
            SBQQ__Quote__r.Name,
            SBQQ__Quote__r.SBQQ__Status__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c != null
            LIMIT 1
        ];
        
        //ql.ZVP_Print_Quantity__c = 1000;
        //ql.ZVP_is_Desoto_Scenario_Req__c = true;
        ql.ZVP_Desoto_Scenario__c = 2;
        update ql;
        
        ql = [
            SELECT Id, Name, SBQQ__Quote__c, SBQQ__EffectiveStartDate__c,
            SBQQ__Quantity__c, ZVP_Print_Quantity__c, SBQQ__NetTotal__c,
            SBQQ__ProductName__c, SBQQ__ProductCode__c,
            ZVP_QL_Deal_Name__c, ZVP_Discount_Promotion__c,
            ZVP_is_Desoto_Scenario_Req__c, ZVP_Desoto_Scenario__c,
            SBQQ__Quote__r.SBQQ__Account__c,
            SBQQ__Quote__r.SBQQ__Account__r.Name,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c,
            SBQQ__Quote__r.SBQQ__Account__r.Owner.Name,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
            SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber,
            SBQQ__Quote__r.Name,
            SBQQ__Quote__r.SBQQ__Status__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c
            FROM SBQQ__QuoteLine__c
            WHERE Id = :ql.Id
        ];
        
        SalesViewController.quotedSale qs =
            new SalesViewController.quotedSale(ql, new List<Case>(), new List<ZVP_Distribution_Version__c>());
        
        SalesViewController.PendingSalesData ps =
            new SalesViewController.PendingSalesData(ql);
        
        System.assertEquals(ql.Id, qs.Id);
        System.assertEquals(ql.Id, ps.Id);
    }
    
    @IsTest
    static void testWrapper_DistVerAndDistDataViaQuotedSale() {
        ZVP_Distribution_Version__c dv = [
            SELECT Id, ZVP_Short_Name__c, ZVP_Pending_Short_Name__c,
            ZVP_Ad_Request__c, ZVP_Ad_Request__r.CaseNumber,
            (
                SELECT Id, ZVP_JobNTA__r.Name,
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c,
                ZVP_Mailer__c, ZVP_Distribution_Type__c,
                ZVP_JobNTA__r.ZVP_Legacy_Issue__c,
                ZVP_JobNTA__r.ZVP_NTA_Qty__c,
                ZVP_Product__c,
                ZVP_Earliest_Order_Deadline__c,
                ZVP_Approved_Prf_Deadline__c
                FROM Job_NTA_Selections__r
            )
            FROM ZVP_Distribution_Version__c
            LIMIT 1
        ];
        
        //SalesViewController.distver w = new SalesViewController.distver(dv);
        
        SalesViewController.distdata d =
            new SalesViewController.distdata();
        d.jobNTA = 'Test';
        d.ntaQty = 100;
    }
    
    @IsTest
    public static void test_getEnvelopeDetails(){
        SalesViewController.getEnvelopeDetails('MyAccounts', System.now().date().addMonths(-10), System.now().date(), 'a' ,'MyMarkets');
    }
    
    /*@IsTest
    static void testWrapper_ContractedSale() {
        Contract contract = [Select id,Status, ZVP_Recalculate_Commissions__c from Contract limit 1 ];
    
        Set<Id> cIds = new Set<Id>{ contract.Id };
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(cIds);
    
        List<ZVP_Order_Product_Summary__c> opsList = [
            SELECT Id, ZVP_Contract__c, ZVP_Product_Code__c, ZVP_Start_Date__c,
                   ZVP_Quantity__c, ZVP_Total_Price_with_tax__c,
                   ZVP_Contract__r.AccountId,
                   ZVP_Contract__r.Account.Name,
                   ZVP_Contract__r.Account.ZVP_External_ID__c,
                   ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c,
                   ZVP_Contract__r.Account.ZVP_Prediction_Score__c,
                   ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c,
                   ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
                   ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber,
                   ZVP_Contract__r.ContractNumber,
                   ZVP_Contract__r.Owner.Name,
                   ZVP_Latest_Order_Product__r.Product2.Name,
                   ZVP_Latest_Order_Product__r.Product2.ZVP_is_Save_Wrap_onPage__c,
                   ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c,
                   ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c,
                   ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c,
                   ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c,
                   ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Print_Quantity__c,
                   ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,
                   ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c
            FROM ZVP_Order_Product_Summary__c
            WHERE ZVP_Latest_Order_Product__c != null
            AND ZVP_Contract__c = :contract.Id
            LIMIT 1
        ];
    
        System.assert(!opsList.isEmpty(), 'Expected an order product summary test record.');
    
        SalesViewController.contractedSale w =
            new SalesViewController.contractedSale(
                opsList[0],
                new List<Case>(),
                new List<ZVP_Distribution_Version__c>()
            );
    
        System.assertNotEquals(null, w);
    }
*/    
    @IsTest
    static void testWrapper_SalesDistributionAllocatedAndEnvelope() {
        
        
        //SalesViewController.SalesDistribution sw = new SalesViewController.SalesDistribution(sd);
        //SalesViewController.AllocatedSalesData aw =
            //new SalesViewController.AllocatedSalesData(null);
        SalesViewController.EnvelopeRecord ew =
            new SalesViewController.EnvelopeRecord(null);
    }
}