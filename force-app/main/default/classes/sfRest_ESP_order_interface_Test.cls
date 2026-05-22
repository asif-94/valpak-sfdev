@IsTest
private class sfRest_ESP_order_interface_Test {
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
    static void ESPOrderIntfTest() { 
 
    
        id slhid ;
        Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];
        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id, ZVP_Sales_Line_Header__c from OrderItem limit 2]){
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = OrderCont.ZVP_Contract__c;
            ops.ZVP_Origin_Order_Product__c = op.id;
            ops.ZVP_Latest_Order_Product__c = op.id;
            lstops.add(ops);
            if ( op.ZVP_Sales_Line_Header__c <> null )
                slhid = op.ZVP_Sales_Line_Header__c;
        }
        insert lstops;

        List<OrderItem> lstOp = [Select Id,  ZVP_Desoto_Scenario__c from OrderItem];
        for ( OrderItem op: lstOp){
            op.ZVP_Desoto_Scenario__c = 123;

        }
        update lstOp;


        list<ZVP_Job_NTA_Selection__c> lstDist = [select Id,Name, ZVP_NTA_Desc__c, ZVP_JobNTA__r.Name,
        ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c , 
        ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c,    
        ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, ZVP_JobNTA__r.ZVP_Projected_Quantity__c, 
        ZVP_JobNTA__r.ZVP_Legacy_Issue__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c,
        ZVP_Sales_Line_Header__c,
        ZVP_Distribution_Version__r.ZVP_Short_Name__c,
        ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber,
        ZVP_Distribution_Version__r.ZVP_Ad_Request__c, 
        ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status,
        ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c ,
        ZVP_Prior_Ad_Request__c, ZVP_Prior_Ad_Request__r.CaseNumber
        from ZVP_Job_NTA_Selection__c 
            where ZVP_Sales_Line_Header__c <> null ];
        for ( ZVP_Job_NTA_Selection__c jns: lstDist){
            jns.ZVP_Pending_Add__c = false;
            jns.ZVP_Pending_Delete__c = false;
            list<ZVP_Job_NTA_Selection__c> lstJns = new list<ZVP_Job_NTA_Selection__c>();
            lstJns.add(jns);
            sfRest_ESP_order_interface.issuedata issue = New sfRest_ESP_order_interface.issuedata(lstJns);
        }

        Update lstDist;

        system.debug(JSON.serialize(lstDist));
            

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

        SBQQ__Quote__c qt = [Select id, Name, SBQQ__Status__c, ZVP_Primary_Contact__c,SBQQ__PrimaryContact__c,
            SBQQ__Opportunity2__c from SBQQ__Quote__c Limit 1];
        qt.ZVP_Primary_Contact__c = [Select id from Contact limit 1]?.Id;
        qt.SBQQ__PrimaryContact__c = qt.ZVP_Primary_Contact__c;
        qt.SBQQ__Status__c = 'Approved';
        update qt;

        Test.startTest();

        List<sfRest_ESP_order_interface.OrderProductData> lstOpd = 
		sfRest_ESP_order_interface.getOrderProducts(OrderCont.ZVP_Contract__c,slhid,'Approved');
        system.debug(JSON.serialize(lstOpd));
        
        sfRest_ESP_order_interface.fill_shiptoData(lstOpd[0], ordLoc);

        Test.stopTest();

    }
}