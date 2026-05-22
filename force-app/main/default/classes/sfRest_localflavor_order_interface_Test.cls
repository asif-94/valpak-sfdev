@IsTest
private class sfRest_localflavor_order_interface_Test {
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
    static void LCLFLVOrderIntfTest() { 
 
    
        id slhid ;
        Order OrderCont = [SELECT Id, AccountId, ZVP_Contract__c FROM Order Limit 1];
        List<ZVP_Order_Product_Summary__c> lstops = new List<ZVP_Order_Product_Summary__c>();
        for ( OrderItem op: [select Id, ZVP_Sales_Line_Header__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c
                from OrderItem  limit 3]){

            if ( op.ZVP_Sales_Line_Header__c <> null )
                slhid = op.ZVP_Sales_Line_Header__c;

            if ( op.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null )
                slhid = op.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            ops.ZVP_Account__c = OrderCont.AccountId;
            ops.ZVP_Contract__c = OrderCont.ZVP_Contract__c;
            ops.ZVP_Sales_Line_Header__c = slhid;
            ops.ZVP_Origin_Order_Product__c = op.id;
            ops.ZVP_Latest_Order_Product__c = op.id;
            lstops.add(ops);
            
        }
        insert lstops;

        //create OPS
        Contract cont = [Select Id, Name from Contract Limit 1];
        set<Id> cIds = new set<Id>();
        cIds.add(cont.Id);

        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);
/*
        list<ZVP_Job_NTA_Selection__c> lstDist = [select Id,Name, ZVP_NTA_Desc__c, ZVP_JobNTA__r.Name, 
                ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c,    
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, ZVP_JobNTA__r.ZVP_Projected_Quantity__c, 
                ZVP_JobNTA__r.ZVP_Legacy_Issue__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c,
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Is_Deleted__c,
                ZVP_Sales_Line_Header__c
        from ZVP_Job_NTA_Selection__c  
            where ZVP_Sales_Line_Header__c = :slhid
            and ZVP_Sales_Line_Header__c <> null ];
        for ( ZVP_Job_NTA_Selection__c jns: lstDist){
            jns.ZVP_Pending_Add__c = false;
            jns.ZVP_Pending_Delete__c = false;
            sfRest_localflavor_order_interface.issuedata issue = New sfRest_localflavor_order_interface.issuedata(jns);
        }

        Update lstDist;

        system.debug(JSON.serialize(lstDist));
            */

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
        Id opsId = [Select id from   ZVP_Order_Product_Summary__c 
                        where ZVP_Product_Code__c in ('CL-CCODEAL') ]?.Id;
        List<sfRest_localflavor_order_interface.OrderProductData> lstOpd = 
		sfRest_localflavor_order_interface.getOrderProducts(OrderCont.ZVP_Contract__c,opsId,'Approved');
        system.debug(JSON.serialize(lstOpd));
        

        Test.stopTest();

    }
    @IsTest
    static void ClippOrderIntfTest2() { 
 
        //create OPS
        Contract cont = [Select Id, Name from Contract Limit 1];
        set<Id> cIds = new set<Id>();
        cIds.add(cont.Id);

        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);

        Test.startTest();
        List<ZVP_Order_Product_Summary__c> lstOps = [select id, isdeleted, name, currencyisocode,
            createddate, createdbyid, lastmodifieddate,LastModifiedBy.Name, lastmodifiedbyid, systemmodstamp, 
            ZVP_Clipp_Batch_Id__c, 
            zvp_contract__c, ZVP_Contract__r.ZVP_Clipp_Offer_Id__c,
            zvp_quantity__c, zvp_product_code__c,
            ZVP_Root_QL_Number_1__c, zvp_start_date__c, zvp_end_date__c, 
            zvp_total_price__c, zvp_franchise_name__c, zvp_graphic_order_status__c, zvp_list_order_status__c,
            zvp_atf_status__c, zvp_sales_line_header__c,
            ZVP_Latest_Order_Product__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
            zvp_origin_order_product__c, zvp_pre_payment_completed__c, 
            ZVP_Canceled_Bundles__c, 
            ZVP_Origin_Order_Product__r.Product2.ProductCode, 
            ZVP_Origin_Order_Product__r.Product2.ZVP_External_ID__c, 
            ZVP_Contract__r.ContractNumber, ZVP_Contract__r.StartDate, ZVP_Contract__r.EndDate,
            ZVP_Account__c,
            ZVP_Account__r.Name, ZVP_Account__r.ZVP_Legacy_Acct_ID__c, 
            ZVP_Account__r.ZVP_Clipp_Business_Id__c,
            ZVP_Account__r.ZVP_Business_Write_Up__c,
            ZVP_Account__r.Type, 
            ZVP_Account__r.BillingStreet,  ZVP_Account__r.BillingCity, ZVP_Account__r.BillingState, ZVP_Account__r.BillingPostalCode, ZVP_Account__r.BillingCountry, 
            ZVP_Account__r.Phone, ZVP_Account__r.Website, 
            ZVP_Account__r.ZVP_NAIC__r.NAIC__c,
            ZVP_Account__r.ZVP_NAIC__r.Name,
            ZVP_Account__r.ZVP_NAIC__r.ZVP_Category_Brand__c,
            ZVP_Account__r.ZVP_VIC_Category1__c, ZVP_Account__r.ZVP_VIC_Category2__c, ZVP_Account__r.ZVP_VIC_Category3__c,
            ZVP_Account__r.ZVP_Franchise__c,
            ZVP_Account__r.ZVP_Franchise__r.AccountNumber  ,
            ZVP_Account__r.ZVP_Franchise__r.Name,
            
            ZVP_Origin_Order_Product__r.Product2.Family,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive, 
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c ,
            ZVP_Contract__r.Owner.Name,
            ZVP_Contract__r.OwnerId ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Phone,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Email,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Name,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Location_Based_Deal__c, 
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Options__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Price__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Value__c
        from ZVP_Order_Product_Summary__c ];

        for (ZVP_Order_Product_Summary__c ops: lstOps ){
            sfRest_localflavor_order_interface.OrderProductData opsd = new sfRest_localflavor_order_interface.OrderProductData(ops);
        }
        

        Test.stopTest();

    }

}