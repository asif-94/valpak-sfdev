/**
 * Created by austinturner on 11/1/18.
 */

@IsTest
private class ZVP_LightningDataServiceControllerTest {

    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createChargentData();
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
        


    }

    /**
     * Just for code coverage - no logic needs to be tested as the methods don't do anything aside from query and return the data
     */
    @IsTest
    static void testBasicMethods() {
        test.startTest();
        ZVP_LightningDataServiceController.isLoggingEnabled();
        ZVP_LightningDataServiceController.getNtaDistCustomSettings();
        ZVP_LightningDataServiceController.getOrderItems(CPQ_TestUtils.getFakeId(Order.getSObjectType()));
        ZVP_LightningDataServiceController.getContractsForAccount(CPQ_TestUtils.getFakeId(Account.getSObjectType()));
        test.stopTest();
    }

    @IsTest
    static void test_getCombinedBundles() {
test.startTest();
        List<OrderItem> allOrderItemsOnContract = new List<OrderItem>();

        Id tempOrderItemId = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType());

        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = null
        ));


        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = null
        ));


        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = allOrderItemsOnContract[0].Id
        ));


        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = allOrderItemsOnContract[0].Id
        ));


        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = allOrderItemsOnContract[3].Id
        ));

        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = allOrderItemsOnContract[3].Id,
            SBQQ__RequiredBy__c = allOrderItemsOnContract[4].Id
        ));

        // This one is out of order to test all code paths
        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = tempOrderItemId,
            SBQQ__RequiredBy__c = allOrderItemsOnContract[4].Id
        ));

        allOrderItemsOnContract.add(new OrderItem(
            Id = tempOrderItemId,
            SBQQ__RevisedOrderProduct__c = allOrderItemsOnContract[3].Id,
            SBQQ__RequiredBy__c = allOrderItemsOnContract[5].Id
        ));

        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = allOrderItemsOnContract[1].Id
        ));

        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = allOrderItemsOnContract[1].Id
        ));

        Map<Id, List<OrderItem>> combinedBundles = ZVP_LightningDataServiceController.getCombinedBundlesLogic(allOrderItemsOnContract);

        System.debug('allOrderItemsOnContract: ' + JSON.serialize(allOrderItemsOnContract));
        System.debug('combinedBundles: ' + JSON.serialize(combinedBundles));

        System.assertEquals(2, combinedBundles.keySet().size());

        System.assert(combinedBundles.containsKey(allOrderItemsOnContract[0].Id));
        System.assert(combinedBundles.containsKey(allOrderItemsOnContract[1].Id));

        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[2].Id));
        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[3].Id));
        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[4].Id));
        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[5].Id));
        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[6].Id));
        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[7].Id));
        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[8].Id));
        System.assert(!combinedBundles.containsKey(allOrderItemsOnContract[9].Id));

        System.assertEquals(7, combinedBundles.get(allOrderItemsOnContract[0].Id).size());
        System.assertEquals(3, combinedBundles.get(allOrderItemsOnContract[1].Id).size());

        // THESE ARE FOR UNIT TEST COVERAGE ONLY - NOTHING TO TEST, AS ALL LOGIC IS TESTED ABOVE
        ZVP_LightningDataServiceController.getCombinedBundles(CPQ_TestUtils.getFakeId(Order.getSObjectType()), 'Order', null);
        ZVP_LightningDataServiceController.getCombinedBundles(CPQ_TestUtils.getFakeId(Contract.getSObjectType()), 'Contract', null);
        test.stopTest();
    }


    @IsTest
    static void test_saveOrderItems() {
        // TODO: needs order with lines
        test.startTest();
        List<OrderItem> orderItems = [SELECT Id, Description FROM OrderItem];
        for(OrderItem op : orderItems) {
            op.Description = 'TEST';
        }
        ZVP_LightningDataServiceController.saveOrderItems(JSON.serialize(orderItems));
        Integer count = [SELECT count() FROM OrderItem WHERE Description != null];
        System.assertEquals(count, orderItems.size());
        test.stopTest();
    }

    @IsTest
    static void test_processRefundSuccess() {
        // needs chargent stuff setup
        test.startTest();
        ChargentOrders__Transaction__c chargentTransaction = [SELECT Id, ChargentOrders__Response_Status__c FROM ChargentOrders__Transaction__c];
        Map<String, Object> response = ZVP_LightningDataServiceController.processRefund(chargentTransaction.Id, 100);

        chargentTransaction.ChargentOrders__Bank_Transfer_Settlement_Date__c = Date.today().addDays(-3);

        update chargentTransaction;

        System.assertNotEquals(response.get('Message'), null);
        System.assertEquals(response.get('exception'), null);
        test.stopTest();
    }

    @IsTest
    static void test_processRefundFailure() {
        // needs chargent stuff setup
        test.startTest();
        ChargentOrders__Transaction__c chargentTransaction = [SELECT Id, ChargentOrders__Amount__c FROM ChargentOrders__Transaction__c];
        Map<String, Object> response = ZVP_LightningDataServiceController.processRefund(chargentTransaction.Id, 100);

        chargentTransaction.ChargentOrders__Type__c = 'Void';
        update chargentTransaction;

        System.assertNotEquals(null, response.get('Message'));
        System.assertNotEquals('OK', response.get('Status'));
        test.stopTest();
    }

    @IsTest
    static void test_markOrderAsPrimary() {
        // needs chargent stuff setup
        test.startTest();
        ChargentOrders__ChargentOrder__c existingOrder = [
            SELECT Id, ChargentOrders__Account__c, ZVP_Primary__c, ChargentOrders__Gateway__c, 
                ChargentOrders__Card_Month_Indicator__c, ChargentOrders__Card_Year_Indicator__c
            FROM ChargentOrders__ChargentOrder__c LIMIT 1
        ];
        existingOrder.ZVP_Primary__c = true;

        ChargentOrders__ChargentOrder__c newOrder = existingOrder.clone(false, true);
        newOrder.ZVP_Primary__c = false;
        newOrder.ZVP_Payment_Collection_Type__c = 'Other (Manual)';

        update existingOrder;
        insert newOrder;
        ZVP_LightningDataServiceController.markOrderAsPrimary(existingOrder.ChargentOrders__Account__c, existingOrder.id);
        test.stopTest();
/*
        ZVP_LightningDataServiceController.markOrderAsPrimary(existingOrder.ChargentOrders__Account__c, newOrder.Id);

        System.assertEquals([
            SELECT Id, ZVP_Primary__c FROM ChargentOrders__ChargentOrder__c WHERE Id = :existingOrder.Id
        ].ZVP_Primary__c, false);

        System.assertEquals([
            SELECT Id, ZVP_Primary__c FROM ChargentOrders__ChargentOrder__c WHERE Id = :newOrder.Id
        ].ZVP_Primary__c, true);
*/
    }
    @IsTest
    static void test_OverRideBillAllow() {
        Test.startTest();
        Boolean b = ZVP_LightningDataServiceController.isOverRideBillingDatesAllowed();
        Test.stopTest();
    }

    @IsTest
    static void test_getRevisedBundles() {
    test.startTest();
        List<OrderItem> allOrderItemsOnContract = new List<OrderItem>();

        Id tempOrderItemId = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType());

        allOrderItemsOnContract.add(new OrderItem(
            Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()),
            SBQQ__RevisedOrderProduct__c = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())
        ));


        Map<Id, List<OrderItem>> combinedBundles = ZVP_LightningDataServiceController.getCombinedBundlesLogic(allOrderItemsOnContract);

        test.stopTest();
    }
    
    @isTest 
    static void test_InvoiceNow(){
        datetime schDateTime = system.now().addMinutes(2);
        Date myDate = date.newinstance(schDateTime.year(), schDateTime.month(), schDateTime.day());
        blng__InvoiceScheduler__c invsch = new blng__InvoiceScheduler__c(
        	blng__InvoiceBatches__c = 'ZVP Batch',
            Name = 'ADHOC Invoice Scheduler Run',
            blng__StartDateTime__c = schDateTime,
            blng__TargetDate__c = myDate,
            blng__InvoiceDate__c = myDate,
            blng__Type__c = 'Once'
        );
        insert invsch;
        //system.debug('inv sched id: ' + invsch.Id);
        
        List<OrderItem> orderItems = [SELECT Id, blng__InvoiceRunProcessingStatus__c, blng__OverrideNextBillingDate__c, Order.AccountId FROM OrderItem];
        date todayDate = date.today();
        system.debug('orderitem size: ' + orderItems.size());
        id acctId = null;
        for(OrderItem op : orderItems) {
            op.blng__OverrideNextBillingDate__c = todayDate;
            op.blng__InvoiceRunProcessingStatus__c= 'Pending Billing'; 
            acctId = op.Order.AccountId;
        }
        update orderItems;
                
        Boolean result = ZVP_LightningDataServiceController.invoiceNow(acctId);
        system.assert(result);
        
    }
    
    @IsTest
    static void testGetPaymentConsentsByContract() {
        Contract c = [SELECT Id,AccountId FROM Contract LIMIT 1];
        
          ChargentOrders__ChargentOrder__c co = [SELECT Id FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        
         //create Payment Request for consent
        ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c();
                pr.Account__c = c.AccountId;
                pr.ChargentOrders__ChargentOrder__c = co.Id;
                pr.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
                pr.ZVP_Send_Consent_Summary_Email__c = true;
                pr.ZVP_Contract__c = c.Id;
                pr.ZVP_Request_Source__c = 'Manual';
        		pr.ZVP_Recurring_Charge_Amount__c = 2.51;
        		pr.ZVP_One_Time_Charge_Amount__c = 2.51;
        		pr.ChargentOrders__Status__c = 'Paid'; //skip having to update later
		insert pr; 
        
        //create payment consent
		ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        pc.ZVP_Account__c = c.AccountId;
        pc.ZVP_Payment_Recurrence__c = 'One Time';
        pc.ZVP_Consent_Status__c = 'Completed';
        pc.ZVP_Effective_End_Date__c = system.today().addDays(2);
        pc.ZVP_Contract__c = c.Id;
        insert pc;
        
        ZVP_Payment_Consent__c pc2 = new ZVP_Payment_Consent__c();
        pc2.ZVP_Chargent_Order__c = co.Id;
        pc2.ZVP_Original_Chargent_Order_Id__c = co.Id;
        pc2.ZVP_Account__c = c.AccountId;
        pc2.ZVP_Payment_Recurrence__c = 'One Time';
        pc2.ZVP_Consent_Status__c = 'Active';
        pc2.ZVP_Effective_End_Date__c = system.today().addDays(2);
        pc2.ZVP_Contract__c = c.Id;
        insert pc2;


        Test.startTest();
        List<ZVP_LightningDataServiceController.ContractConsentWrapper> results =
            ZVP_LightningDataServiceController.getPaymentConsents(c.Id, 'Contract');
        Test.stopTest();

        
    }
}