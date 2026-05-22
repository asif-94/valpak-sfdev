@IsTest
private class sfRest_ClipperBookPagesAPITest {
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
    static void BookPagesAPITest()  { 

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
        List<sfRest_ClipperBookPagesAPI.BookData> lstbd = sfRest_ClipperBookPagesAPI.getBookPages(lstjn[0].ZVP_Legacy_Issue__c);
        String RetSts = sfRest_ClipperPaginationStatusAPI.setBookPaginationStatus(lstjn[0].ZVP_Legacy_Issue__c, 'Send to Proof');
        String RetSts2 = sfRest_ClipperPaginationStatusAPI.setBookPaginationStatus('BadIssue', 'Send to Proof');
        Test.stopTest();
    }
    

}