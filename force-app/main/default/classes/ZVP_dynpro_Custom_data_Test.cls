/**
 * Created by akantipu on 4/14/2020.
 */
@IsTest
private class ZVP_dynpro_Custom_data_Test {
    @TestSetup
    static void setup() {
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();

        Test.stopTest();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();


        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

        testData.manuallyCreateInvoice();

    }

    @IsTest
    static void testQuotes() {
        SBQQ__Quote__c qt = [Select Id, Name from SBQQ__Quote__c limit 1];
        List<SObject> qts = ZVP_dynpro_Custom_data.getData( 'SBQQ__Quote__c', qt.id, null, null,'');

    }

    @IsTest
    static void testUserWhused1() {

        List<SObject> u1 = ZVP_dynpro_Custom_data.getData( 'User', UserInfo.getUserId(), null,null, 'GroupMember_on_User');
        List<SObject> u2 = ZVP_dynpro_Custom_data.getData( 'User', UserInfo.getUserId(), null,null, 'UserLogin_on_User');
        List<SObject> u3 = ZVP_dynpro_Custom_data.getData( 'User', UserInfo.getUserId(), null,null, 'GroupEmail_on_User');
        List<SObject> u4 = ZVP_dynpro_Custom_data.getData( 'User', UserInfo.getUserId(), null,null, 'FranchiseRecords_on_User');

    }
    @IsTest
    static void testInvComm() {
        blng__Invoice__c inv = [Select Id, Name from blng__Invoice__c limit 1];
        List<SObject> invComms = ZVP_dynpro_Custom_data.getData( 'blng__Invoice__c', inv.id, null, null,'');

    }
    @IsTest
    static void testOpenCases() {

        List<SObject> invComms = ZVP_dynpro_Custom_data.getData( 'User', UserInfo.getUserId(), null, null,'My_Open_Cases_on_Flow');

    }
    @IsTest
    static void testNetSubonContract() {
        Contract cont = [Select Id, Name from Contract Limit 1];
        List<SBQQ__Subscription__c> lstSubc = [select Id, Name,   SBQQ__Product__r.Name, SBQQ__Product__r.ProductCode,  CreatedDate,
        SBQQ__SubscriptionStartDate__c, SBQQ__Quantity__c,SBQQ__NetPrice__c, ZVP_Package_Total__c,  ZVP_Quote_Name__c,
            SBQQ__QuoteLine__r.Name, SBQQ__Number__c, SBQQ__RevisedSubscription__c  
        from SBQQ__Subscription__c];
        system.debug('lstSubc:' + lstSubc);
        List<SObject> netSubs = ZVP_dynpro_Custom_data.getData( 'Contract', cont.id, null, cont.id,'Contract_Net_Sales_Subscriptions');
    }
    @IsTest
    static void testLRSiblings() {
        Account pros = [Select Id, Name from Account where type != 'Franchise'  Limit 1];
        ZVP_List_Request__c lr1 = new ZVP_List_Request__c();
        lr1.ZVP_Subject__c = 'Test1';
        lr1.ZVP_Program_Start_Date__c = date.today();
        lr1.ZVP_Account__c = pros.id;
        lr1.ZVP_List_Type__c = 'Life Event';
        lr1.ZVP_Start_Year__c = 2022;
        lr1.ZVP_Start_Month__c  = '1';
        lr1.ZVP_Week__c = '1';
        insert lr1;

        List<SObject> netSubs = ZVP_dynpro_Custom_data.getData( 'ZVP_List_Request__c', lr1.id, null, null,'Life_Event_Siblings_on_LR');
    }
    
    @isTest
    static void testOPSAlloc() {
    	//create OPS
    	Contract cont = [Select Id, Name from Contract Limit 1];
        set<Id> cIds = new set<Id>();
        cIds.add(cont.Id);
      //  system.debug('contract: ' + cont.Id);
     //   list<orderitem> orditems = new list<orderitem>([SELECT Id FROM OrderItem]);
     //   system.debug('order item count: ' + orditems.size());
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);
        
        //get OPS id
        ZVP_Order_Product_Summary__c ops = [SELECT Id FROM ZVP_Order_Product_Summary__c LIMIT 1];
        system.debug('ops id: ' + ops.Id);
        List<SObject> netAllocs = ZVP_dynpro_Custom_data.getData( 'ZVP_Order_Product_Summary__c', ops.id, null, null,'OPS_Bundle_Allocations');
        List<SObject> listofAdRequest = ZVP_dynpro_Custom_data.getData( 'ZVP_Order_Product_Summary__c', ops.id, null, null,'OPS_AdRequest');
    }

}