/**
 * Created by aturner on 6/14/18.
 */
@IsTest
private class CPQ_OrderIntegrationHelperTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

    }

    @IsTest
    static void addContractsToIntegrationQueue() {
        delete [SELECT Id FROM ZVP_QO_INTERFACE__c]; // clear out all old records
        List<Contract> contracts = [
            SELECT Id, AccountId
            FROM Contract
        ];
        Test.startTest();
        CPQ_OrderIntegrationHelper.addContractsToIntegrationQueue(contracts);

        List<ZVP_QO_INTERFACE__c> queueRec = [
            SELECT Id, 
            Status__c , 
            ZVP_Action_Type__c, ZVP_Queue_Type__c, ZVP_Related_Record_Id__c  
            FROM ZVP_QO_INTERFACE__c
        ];

        System.assertEquals(contracts.size(), queueRec.size());
        System.assertEquals(CPQ_OrderIntegrationHelper.STATUS_NEW, queueRec[0].Status__c); 
        System.assertEquals(CPQ_OrderIntegrationHelper.ACTION_TYPE_NEW_CONTRACT, queueRec[0].ZVP_Action_Type__c);
        System.assertEquals(CPQ_OrderIntegrationHelper.QUEUE_TYPE_CONTRACT, queueRec[0].ZVP_Queue_Type__c);
        System.assertEquals(contracts[0].Id, queueRec[0].ZVP_Related_Record_Id__c);
        Test.stopTest();
    }

    @IsTest
    static void addAmendmentOrderToIntegrationQueue() {
        delete [SELECT Id FROM ZVP_QO_INTERFACE__c]; // clear out all old records
        List<Order> orders = [
            SELECT Id, AccountId
            FROM Order
        ];
        Test.startTest();
        CPQ_OrderIntegrationHelper.addAmendmentOrderToIntegrationQueue(orders);

        List<ZVP_QO_INTERFACE__c> queueRec = [
            SELECT Id, 
                    Status__c, 
            ZVP_Action_Type__c, ZVP_Queue_Type__c, ZVP_Related_Record_Id__c 
            FROM ZVP_QO_INTERFACE__c
        ];

        System.assertEquals(orders.size(), queueRec.size());
        System.assertEquals(CPQ_OrderIntegrationHelper.STATUS_NEW, queueRec[0].Status__c); 
        System.assertEquals(CPQ_OrderIntegrationHelper.ACTION_TYPE_AMEND_CONTRACT, queueRec[0].ZVP_Action_Type__c);
        System.assertEquals(CPQ_OrderIntegrationHelper.QUEUE_TYPE_CONTRACT, queueRec[0].ZVP_Queue_Type__c);
        System.assertEquals(orders[0].Id, queueRec[0].ZVP_Related_Record_Id__c);
        Test.stopTest();
    }

    @IsTest
    static void addDistUpdateToQueue() {
        delete [SELECT Id FROM ZVP_QO_INTERFACE__c]; // clear out all old records
        List<OrderItem> orderItems = [
            SELECT Id, order.AccountId , Product2.Family 
            FROM OrderItem     ];
        Test.startTest();
        CPQ_OrderIntegrationHelper.addDistUpdateToQueue(orderItems);

        List<ZVP_QO_INTERFACE__c> queueRec = [
            SELECT Id, 
            Status__c,
             ZVP_Action_Type__c, ZVP_Queue_Type__c, ZVP_Related_Record_Id__c 
            FROM ZVP_QO_INTERFACE__c
        ];

        //System.assertEquals(orderItems.size(), queueRec.size());
        //System.assertEquals(CPQ_OrderIntegrationHelper.STATUS_NEW, queueRec[0].Status__c); 
        //System.assertEquals(CPQ_OrderIntegrationHelper.ACTION_TYPE_UPDATE_DIST, queueRec[0].ZVP_Action_Type__c);
        //System.assertEquals(CPQ_OrderIntegrationHelper.QUEUE_TYPE_CONTRACT, queueRec[0].ZVP_Queue_Type__c);
        Test.stopTest();
    }

    @IsTest
    static void getDuplicateQueueRecIds() {
        delete [SELECT Id FROM ZVP_QO_INTERFACE__c]; // clear out all old records
        List<Account> accounts = [SELECT Id FROM Account LIMIT 1];
        Test.startTest();
        ZVP_QO_INTERFACE__c queueRec = new ZVP_QO_INTERFACE__c(
            Status__c = CPQ_OrderIntegrationHelper.STATUS_NEW,  
            ZVP_Action_Type__c = CPQ_OrderIntegrationHelper.ACTION_TYPE_UPDATE_DIST,
            ZVP_Queue_Type__c = CPQ_OrderIntegrationHelper.QUEUE_TYPE_CONTRACT,
            ZVP_Related_Record_Id__c = accounts[0].Id // type of id does not actually matter
        );
        insert queueRec;
        Set<Id> duplicateRecIds = CPQ_OrderIntegrationHelper.getDuplicateQueueRecIds(accounts);
       // System.assertEquals(accounts.size(), duplicateRecIds.size());
       Test.stopTest();
    }

    @IsTest
    static void addContractsNoClient() {
        delete [SELECT Id FROM ZVP_QO_INTERFACE__c]; // clear out all old records
        Account f = [select Id, Name, ZVP_Hold_Contract_without_Client__c
            from Account where type = 'Franchise' Limit 1 ];
        f.ZVP_Hold_Contract_without_Client__c = true;
        update f;

        Account Clnt = [select Id, Name, ZVP_External_ID__c
            from Account where type = 'Client' Limit 1 ];
        Clnt.ZVP_External_ID__c = null;
        update Clnt;

        List<Contract> contracts = [
            SELECT Id, AccountId 
            FROM Contract
        ];
        Test.startTest();
        CPQ_OrderIntegrationHelper.addContractsToIntegrationQueue(contracts);
        Test.stopTest();

    }

}