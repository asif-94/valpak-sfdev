@IsTest
private class sfRest_ClippDistSAPInterfaceTest {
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

        testClpData.manuallyCreateOrder();
        testClpData.activateOrder();

        // force contract creation
        testClpData.order.SBQQ__Contracted__c = false;
        update testClpData.order;
        testClpData.order.SBQQ__Contracted__c = true;
        update testClpData.order;
    }

    @IsTest
    static void ClippOrdDIstOutQueueTest() { 
        List<ZVP_Job__c> jobs = [select id, Name, ZVP_ONPAGE_LEGACY_PRN_DLN__c from ZVP_Job__c];
        for (ZVP_Job__c j : jobs ){
            j.ZVP_ONPAGE_LEGACY_PRN_DLN__c = system.today().addDays(-1);
        }
        update jobs;

        Test.startTest();
            Database.executeBatch(new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue(), 10);
        Test.stopTest();
    }

    @IsTest
    static void SAPDistIntfTest() { 

        Contract cont = [Select Id, Name from Contract Limit 1];
        system.debug('contract:' + cont);
        set<Id> cIds = new set<Id>();
        cIds.add(cont.Id);
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);


    list<ZVP_Order_Product_Summary__c> lstOps  = [Select Id, ZVP_Contract__c,ZVP_Origin_Order_Product__c, ZVP_Latest_Order_Product__c,
        ZVP_Contract__r.Account.ZVP_Franchise__r.Name
            from  ZVP_Order_Product_Summary__c ];

        for (ZVP_Order_Product_Summary__c ops: lstOps ){
            ops.ZVP_Origin_Order_Product__c = ops.ZVP_Latest_Order_Product__c;
            ops.ZVP_Quantity__c = 100;
        }
        update lstOps;

        List<ZVP_Job_NTA_Selection__c> lstjns = [Select id, Name, ZVP_JobNTA__r.Name,
        ZVP_JobNTA__r.ZVP_Legacy_Issue__c 
        from ZVP_Job_NTA_Selection__c];

        List<ZVP_Sales_Distribution__c> lstSD_toInsert = new List<ZVP_Sales_Distribution__c>();
        for ( ZVP_Order_Product_Summary__c ops : [Select Id, ZVP_Contract__c, ZVP_Latest_Order_Product__c,
                                            ZVP_Contract__r.Account.ZVP_Franchise__r.Name
                                            from  ZVP_Order_Product_Summary__c  limit 20])
        {
            for (ZVP_Job_NTA_Selection__c jns : lstjns){
                ZVP_Sales_Distribution__c SD = new ZVP_Sales_Distribution__c();
                sd.ZVP_Contract__c = ops.ZVP_Contract__c;
                sd.ZVP_Order_Product_Summary__c = ops.Id;
                sd.ZVP_Job_NTA_Selection__c = jns.Id;

                lstSD_toInsert.add(SD);
            }
        }
        insert lstSD_toInsert; 

        List<ZVP_JobNTA__c> lstjn = [select id, Name, ZVP_Legacy_Issue__c , ZVP_Job__r.Name, ZVP_Job__r.ZVP_MailDate__c ,
                                            ZVP_Clipper_Book_Pagination_Status__c
                                        from ZVP_JobNTA__c 
                                        where ZVP_Legacy_Issue__c != null];
        Test.startTest();
        List<sfRest_ClippDistSAPInterface.DistData> lstDist = sfRest_ClippDistSAPInterface.getdistData(lstjn[0].Id, 'Test');
 
        // Create New NTA to Test No Pcs
        ZVP_JobNTA__c jn = new ZVP_JobNTA__c();
        jn.Name = lstjn[0].Name + '2';
        jn.ZVP_Job__c = lstjn[0].ZVP_Job__c;
        insert jn;
       List<sfRest_ClippDistSAPInterface.DistData> lstDist2 = sfRest_ClippDistSAPInterface.getdistData(jn.Id, 'Test2');
  
        Test.stopTest();
    }
    

    
    @IsTest
    static void ClippOrdTest() { 
       
       
            Contract cont = [Select Id, Name, ZVP_Rerun_OrdProdSummary__c from Contract Limit 1];
            
             Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];

        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id, ZVP_Sales_Line_Header__c from OrderItem limit 2]){
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = OrderCont.ZVP_Contract__c;
            ops.ZVP_Origin_Order_Product__c = op.id;
            ops.ZVP_Latest_Order_Product__c = op.id;
            lstops.add(ops);
            
        }
        insert lstops;

        Id slhid = [select id from ZVP_Sales_Line_Header__c Limit 1]?.Id;
        
        Schema.Location loc = new Schema.Location();
        
        loc.Name = 'Test Loc';
        insert loc;
        Schema.Address locAddr = new Schema.Address();
        locAddr.street  = '1234 Main St';
        locAddr.city = 'Largo';
        locAddr.state = 'FL';
        locAddr.postalcode = '33773';
        locAddr.ParentId = loc.id;
        insert locAddr;

        loc.VisitorAddressId = locAddr.id;
        update Loc;
        

        ZVP_Order_Location__c ordLoc = new ZVP_Order_Location__c();
        ordLoc.ZVP_Sales_Line_Header__c = slhid;
        ordLoc.ZVP_Location__c = loc.id;
        insert ordLoc;

         Test.startTest();

            ZVP_Order_Product_Summary__c ops = [Select Id, Name from ZVP_Order_Product_Summary__c  Limit 1]; 
            List<sfRest_ClippOrderSAPInterface.OrderProductData> lstOpd = 
		        sfRest_ClippOrderSAPInterface.getOrderProducts(cont.Id,ops.Id);

                sfRest_ClippOrderSAPInterface.fill_shiptoData(lstOpd[0], ordLoc);

        Test.stopTest();
    }


}