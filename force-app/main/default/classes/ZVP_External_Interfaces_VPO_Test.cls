@isTest
public class ZVP_External_Interfaces_VPO_Test {
    @testSetup
    static void Setup(){
        
        Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createQuoteData();
        Test.stopTest();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();
        

        testData.manuallyCreateOrder();
        testData.activateOrder();
        testData.createChargentData();
    }

    private static void SetUpMock(string name, Integer statusCode){
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource(name);
        mock.setStatusCode(statusCode);
        mock.setHeader('Content-Type', 'application/json'); 
        Test.setMock(HttpCalloutMock.class, mock);        
    }    
    static testMethod void ChargentPaymentTest() {
        SetUpMock('EmptyServiceResponse', 200);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Chargent Transaction';
        queueRecord.ZVP_Action_Type__c = 'Update Transaction';
        ChargentOrders__Transaction__c trans = [SELECT Id , ChargentOrders__Credit_Card_Type__c, ChargentOrders__Type__c,
                        CurrencyIsoCode
                    FROM ChargentOrders__Transaction__c];
        trans.ChargentOrders__Credit_Card_Type__c = 'Electron';
        update trans;

        queueRecord.ZVP_Related_Record_Id__c = trans.Id;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);


        Test.startTest();
        List<ZVP_QO_INTERFACE__c> newPaymentResults = ZVP_External_Interfaces_VPO_Chargent.SendNewTransactions(queueRecords);
        Test.stopTest();
        
       // System.assertEquals(1, newPaymentResults.size());
      //  System.assertEquals('', newPaymentResults[0].ZVP_Error_Message__c);
      //  System.assertEquals('SUCCESS', newPaymentResults[0].Status__c);
      //  System.assertEquals('', newPaymentResults[0].ZVP_Error_Message__c );
    }
    
    static testMethod void ChargentPaymentTestRefund() {
        SetUpMock('EmptyServiceResponse', 200);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Chargent Transaction';
        queueRecord.ZVP_Action_Type__c = 'Update Transaction';
        ChargentOrders__Transaction__c trans = [SELECT Id , ChargentOrders__Credit_Card_Type__c, ChargentOrders__Type__c,
                            ChargentOrders__Payment_Method__c,
                        CurrencyIsoCode
                    FROM ChargentOrders__Transaction__c];
        trans.ChargentOrders__Type__c = 'Refund';
        trans.ChargentOrders__Payment_Method__c = 'Check (Paper)';
        update trans;

        queueRecord.ZVP_Related_Record_Id__c = trans.Id;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);


        Test.startTest();
        List<ZVP_QO_INTERFACE__c> newPaymentResults = ZVP_External_Interfaces_VPO_Chargent.SendNewTransactions(queueRecords);
        Test.stopTest();

    }
    static testMethod void NewContractTest() {

        List<Product2> lstProd = [Select Id, Name, ZVP_Send_to_VPO__c from Product2];
        for (Product2 p: lstProd){
            p.ZVP_Send_to_VPO__c = true;
        }
        update lstProd;

        SetUpMock('EmptyServiceResponse', 200);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Contract';
        queueRecord.ZVP_Action_Type__c = 'New Contract';
        Order o = [Select Id, ZVP_Contract__c From Order Limit 1];
        queueRecord.ZVP_Related_Record_Id__c = o.ZVP_Contract__c;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);
        //insert queueRecords;
        //Util.wait(1000);    // so Records will Pick and Process

        Test.startTest();
        Database.executeBatch( new ZVP_External_Interfaces(), 1);
       // List<ZVP_QO_INTERFACE__c> newContractResults = ZVP_External_Interfaces_VPO_CPQOrders.SendNewContracts(queueRecords);
        Test.stopTest();
        
        ZVP_External_Interfaces.SendMaxRetryRecordsErrorEmail(queueRecords);
        //ZVP_External_Interfaces.GetEnvironment();
       // System.assertEquals(1, newContractResults.size());
       // System.assertEquals('SUCCESS', newContractResults[0].Status__c);
       // System.assertEquals('', newContractResults[0].ZVP_Error_Message__c );
    }

    static testMethod void NewAmendmentTest() {
        SetUpMock('EmptyObjectServiceResponse', 200);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        //queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Contract';
        queueRecord.ZVP_Action_Type__c = 'Amended Contract';
        Order o = [Select Id, ZVP_Contract__c From Order Limit 1];
        queueRecord.ZVP_Related_Record_Id__c = o.Id;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);
        //insert queueRecords;
        //Util.wait(1000);    // so Records will Pick and Process

        Test.startTest();
        Database.executeBatch( new ZVP_External_Interfaces(), 1);
        //List<ZVP_QO_INTERFACE__c> newAmendmentResults = ZVP_External_Interfaces_VPO_CPQOrders.SendAmendmentOrders(queueRecords);
        Test.stopTest();
        
        //System.assertEquals(1, newAmendmentResults.size());
       // System.assertEquals('SUCCESS', newAmendmentResults[0].Status__c);
       // System.assertEquals('', newAmendmentResults[0].ZVP_Error_Message__c );
    }
    
    static testMethod void UpdatedDistributionTest() {
        SetUpMock('EmptyObjectServiceResponse', 200);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        //queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Contract';
        queueRecord.ZVP_Action_Type__c = 'Updated Distribution';
        OrderItem oi = [Select Id From OrderItem Where Product2.Family = 'Valpak Print' And ZVP_Sales_Line_Header__c != null Limit 1];
        queueRecord.ZVP_Related_Record_Id__c = oi.Id;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);

        //insert queueRecords;
        Test.startTest();
        Database.executeBatch( new ZVP_External_Interfaces(), 1);
        //List<ZVP_QO_INTERFACE__c> updatedDistributionResults = ZVP_External_Interfaces_VPO_CPQOrders.SendDistributionChanges(queueRecords);
        Test.stopTest();
        
       // System.assertEquals(1, updatedDistributionResults.size());
       // System.assertEquals('SUCCESS', updatedDistributionResults[0].Status__c);
       // System.assertEquals('', updatedDistributionResults[0].ZVP_Error_Message__c );
    }
      
    static testMethod void ChargentPaymentTest_ServiceFailed() {
        SetUpMock('EmptyServiceResponse', 500);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Chargent Transaction';
        queueRecord.ZVP_Action_Type__c = 'Update Transaction';
        ChargentOrders__Transaction__c trans = [SELECT Id FROM ChargentOrders__Transaction__c];
        queueRecord.ZVP_Related_Record_Id__c = trans.Id;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);
        //insert queueRecords;
        Test.startTest();
        Database.executeBatch( new ZVP_External_Interfaces(), 1);
        //List<ZVP_QO_INTERFACE__c> newPaymentResults = ZVP_External_Interfaces_VPO_Chargent.SendNewTransactions(queueRecords);
        Test.stopTest();
        
        //System.assertEquals(1, newPaymentResults.size());
        //System.assertEquals('ERROR', newPaymentResults[0].Status__c);
        //System.assertNotEquals('', newPaymentResults[0].ZVP_Error_Message__c );
    }
    
    static testMethod void NewContractTest_ServiceFailed() {
        SetUpMock('EmptyServiceResponse', 500);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Contract';
        queueRecord.ZVP_Action_Type__c = 'New Contract';
        Order o = [Select Id, ZVP_Contract__c From Order Limit 1];
        queueRecord.ZVP_Related_Record_Id__c = o.ZVP_Contract__c;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);
        
        Test.startTest();
        List<ZVP_QO_INTERFACE__c> newContractResults = ZVP_External_Interfaces_VPO_CPQOrders.SendNewContracts(queueRecords);
        Test.stopTest();
        
       // System.assertEquals(1, newContractResults.size());
      //  System.assertEquals('ERROR', newContractResults[0].Status__c);
      //  System.assertNotEquals('', newContractResults[0].ZVP_Error_Message__c );
    }
     
    static testMethod void NewAmendmentTest_ServiceFailed() {
        SetUpMock('EmptyObjectServiceResponse', 500);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Contract';
        queueRecord.ZVP_Action_Type__c = 'Amended Contract';
        Order o = [Select Id, ZVP_Contract__c From Order Limit 1];
        queueRecord.ZVP_Related_Record_Id__c = o.Id;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);
        
        Test.startTest();
        List<ZVP_QO_INTERFACE__c> newAmendmentResults = ZVP_External_Interfaces_VPO_CPQOrders.SendAmendmentOrders(queueRecords);
        Test.stopTest();
        
       // System.assertEquals(1, newAmendmentResults.size());
      //  System.assertEquals('ERROR', newAmendmentResults[0].Status__c);
       // System.assertEquals('ERROR', newAmendmentResults[0].Status__c);
      //  System.assertNotEquals('', newAmendmentResults[0].ZVP_Error_Message__c );
    }
    
    static testMethod void UpdatedDistributionTest_ServiceFailed() {
        SetUpMock('EmptyObjectServiceResponse', 500);
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        ZVP_QO_INTERFACE__c queueRecord = new ZVP_QO_INTERFACE__c();
        queueRecord.Status__c = 'NEW';
       // queueRecord.Status__c = 'NEW';
        queueRecord.ZVP_Queue_Type__c = 'Contract';
        queueRecord.ZVP_Action_Type__c = 'Updated Distribution';
        OrderItem oi = [Select Id From OrderItem Where Product2.Family = 'Valpak Print' And ZVP_Sales_Line_Header__c != null Limit 1];
        queueRecord.ZVP_Related_Record_Id__c = oi.Id;
        queueRecord.ZVP_Error_Message__c = '';
        queueRecords.add(queueRecord);
        
        Test.startTest();
        List<ZVP_QO_INTERFACE__c> updatedDistributionResults = ZVP_External_Interfaces_VPO_CPQOrders.SendDistributionChanges(queueRecords);
        Test.stopTest();
        
      //  System.assertEquals(1, updatedDistributionResults.size());
      //  System.assertEquals('ERROR', updatedDistributionResults[0].Status__c);
       // System.assertEquals('ERROR', updatedDistributionResults[0].Status__c);
     //   System.assertNotEquals('', updatedDistributionResults[0].ZVP_Error_Message__c );
    }
 
    static testMethod void TestMisc() {

        List<Product2> lstProd = [Select Id, Name, ZVP_Send_to_VPO__c from Product2];
        for (Product2 p: lstProd){
            p.ZVP_Send_to_VPO__c = true;
        }
        update lstProd;

       
        Order ord = [Select Id, Name, SBQQ__Quote__r.Name,OrderNumber,
        ZVP_Contract__r.Account.ZVP_Valpak_Org_ID__c,
        ZVP_Contract__r.Account.ZVP_Franchise_ID__c,
        ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
        ZVP_Contract__r.StartDate, EndDate, EffectiveDate,
        ZVP_Contract__r.EndDate,
        ZVP_Client_Agreed_without_e_Signature__c,
        ZVP_Quote_Notes__c,
        ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c,
        ZVP_Internal_Notes__c
                from Order Limit 1];

        Test.startTest();                
        for ( OrderItem oi: [SELECT Id, OrderItemNumber, SBQQ__OrderedQuantity__c, UnitPrice, ServiceDate, EndDate, ZVP_Discount_Promotion__c, SBQQ__QuotedListPrice__c,
        ZVP_Print_and_Hold__c, ZVP_Selective_Targeting__c, ZVP_Imprinting__c, ZVP_Call_Tracking_Type__c, ZVP_Optimization_Service__c,
        ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c, SBQQ__RevisedOrderProduct__c, SBQQ__RequiredBy__c, 
        ZVP_Sales_Line_Header__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
        SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c, 
        SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c,
        SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, OrderId, Order.ZVP_Contract__c, Product2.ProductCode, Product2.Name, 
        Product2.Family, Product2.ZVP_Send_to_VPO__c,Product2.ZVP_Product_Type__c,
        Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
        Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
        SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c
        FROM OrderItem ]){
            ZVP_External_Interfaces_VPO_CPQOrders ex = new ZVP_External_Interfaces_VPO_CPQOrders();
            ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper dw = new ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper(oi);
            List<ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper> lstdw = New List<ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper> ();
            lstdw.add(dw);
            ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistContractContract exti = new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistContractContract(ord,lstdw);

            ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistProductLineItemContract lineItem;
            lineItem = new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistMiscellaneousProductLineItemContract(oi);
            //ex.VPOOrderWorklistProductLineItemContract(oi);
        }
        
        Test.stopTest();
    }

    static testMethod void TestOthers() {

        List<Product2> lstProd = [Select Id, Name,Family, ZVP_Send_to_VPO__c from Product2];
        for (Product2 p: lstProd){
            p.ZVP_Send_to_VPO__c = true;
            p.Family = 'Other';         // Change Famly to Cover Code Coverage
        }
        update lstProd;

       
        Order ord = [Select Id, Name, SBQQ__Quote__r.Name,OrderNumber,
        ZVP_Contract__r.Account.ZVP_Valpak_Org_ID__c,
        ZVP_Contract__r.Account.ZVP_Franchise_ID__c,
        ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
        ZVP_Contract__r.StartDate, EndDate, EffectiveDate,
        ZVP_Contract__r.EndDate,
        ZVP_Client_Agreed_without_e_Signature__c,
        ZVP_Quote_Notes__c,
        ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c,
        ZVP_Internal_Notes__c
                from Order Limit 1];

        Test.startTest();                
        for ( OrderItem oi: [SELECT Id, OrderItemNumber, SBQQ__OrderedQuantity__c, UnitPrice, ServiceDate, EndDate, ZVP_Discount_Promotion__c, SBQQ__QuotedListPrice__c,
        ZVP_Print_and_Hold__c, ZVP_Selective_Targeting__c, ZVP_Imprinting__c, ZVP_Call_Tracking_Type__c, ZVP_Optimization_Service__c,
        ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c, SBQQ__RevisedOrderProduct__c, SBQQ__RequiredBy__c, 
        ZVP_Sales_Line_Header__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
        SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c, 
        SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c,
        SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, OrderId, Order.ZVP_Contract__c, Product2.ProductCode, Product2.Name, 
        Product2.Family, Product2.ZVP_Send_to_VPO__c,Product2.ZVP_Product_Type__c,
        Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
        Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
        SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c
    FROM OrderItem ]){
            ZVP_External_Interfaces_VPO_CPQOrders ex = new ZVP_External_Interfaces_VPO_CPQOrders();
            ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper dw = new ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper(oi);
            List<ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper> lstdw = New List<ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper> ();
            lstdw.add(dw);
            ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistContractContract exti = new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistContractContract(ord,lstdw);

            ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistProductLineItemContract lineItem;
            lineItem = new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistMiscellaneousProductLineItemContract(oi);
            //ex.VPOOrderWorklistProductLineItemContract(oi);
        }
        
        Test.stopTest();
    }
    static testMethod void TestSolo() {

        List<Product2> lstProd = [Select Id, Name,Family, ZVP_Send_to_VPO__c from Product2];
        for (Product2 p: lstProd){
            p.ZVP_Send_to_VPO__c = true;
            p.Family = 'Solo';         // Change Famly to Cover Code Coverage
        }
        update lstProd;

       
        Order ord = [Select Id, Name, SBQQ__Quote__r.Name,OrderNumber,
        ZVP_Contract__r.Account.ZVP_Valpak_Org_ID__c,
        ZVP_Contract__r.Account.ZVP_Franchise_ID__c,
        ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
        ZVP_Contract__r.StartDate, EndDate, EffectiveDate,
        ZVP_Contract__r.EndDate,
        ZVP_Client_Agreed_without_e_Signature__c,
        ZVP_Quote_Notes__c,
        ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c,
        ZVP_Internal_Notes__c
                from Order Limit 1];

        Test.startTest();                
        for ( OrderItem oi: [SELECT Id, OrderItemNumber, SBQQ__OrderedQuantity__c, UnitPrice, ServiceDate, EndDate, ZVP_Discount_Promotion__c, SBQQ__QuotedListPrice__c,
        ZVP_Print_and_Hold__c, ZVP_Selective_Targeting__c, ZVP_Imprinting__c, ZVP_Call_Tracking_Type__c, ZVP_Optimization_Service__c,
        ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c, SBQQ__RevisedOrderProduct__c, SBQQ__RequiredBy__c, 
        ZVP_Sales_Line_Header__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
        SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c, 
        SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c,
        SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, OrderId, Order.ZVP_Contract__c, Product2.ProductCode, Product2.Name, 
        Product2.Family, Product2.ZVP_Send_to_VPO__c,Product2.ZVP_Product_Type__c,
        Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
        Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
        SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c
        FROM OrderItem  ]){
            ZVP_External_Interfaces_VPO_CPQOrders ex = new ZVP_External_Interfaces_VPO_CPQOrders();
            ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper dw = new ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper(oi);
            List<ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper> lstdw = New List<ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper> ();
            lstdw.add(dw);
            ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistContractContract exti = new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistContractContract(ord,lstdw);

            ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistProductLineItemContract lineItem;
            lineItem = new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistMiscellaneousProductLineItemContract(oi);
            //ex.VPOOrderWorklistProductLineItemContract(oi);
        }
        
        Test.stopTest();
        ZVP_External_Interfaces.SendErrorEmail('Test');
    }
	
	@IsTest    
    public static void test_VersionWrapper(){
        ZVP_Distribution_Version__c dv = new ZVP_Distribution_Version__c(
            Id = fakeId(ZVP_Distribution_Version__c.SObjectType, 1),
            ZVP_Bulk_Quantity__c = 1,
            ZVP_Supplements_Quantity__c = 1,
            ZVP_Short_Name__c = 'test'
        );
        
        ZVP_External_Interfaces_VPO_CPQOrders.VersionWrapper vw = new ZVP_External_Interfaces_VPO_CPQOrders.VersionWrapper(dv);
        
        
        OrderItem oi = new OrderItem(
            Id = fakeId(OrderItem.SObjectType, 1),
            OrderId = fakeId(Order.SObjectType, 1),
            SBQQ__RequiredBy__c = fakeId(OrderItem.SObjectType, 2),
            ZVP_Sales_Line_Header__c = fakeId(ZVP_Sales_Line_Header__c.SObjectType, 1)
        );
        
        // Fake Order
        Order ord = new Order(
            Id = fakeId(Order.SObjectType, 1),
            ZVP_Contract__c = fakeId(Contract.SObjectType, 1)
        );
        
        // Fake Franchise Account
        Account franchise = new Account(
            Id = '001000000000001AAA',
            ZVP_VPO_Order_Automation__c = true
        );
        
        // Fake Customer Account
        Account acc = new Account(
            Id = '001000000000002AAA'
        );
        
        acc.putSObject('ZVP_Franchise__r', franchise);
        ord.putSObject('Account', acc);
        
        // Fake Quote Line
        SBQQ__QuoteLine__c ql = new SBQQ__QuoteLine__c(
            Id = fakeId(SBQQ__QuoteLine__c.SObjectType, 1),
            ZVP_Distribution_Type__c = 'Local',
            ZVP_Sales_Line_Header__c = fakeId(ZVP_Sales_Line_Header__c.SObjectType, 1)
        );
        
        // Attach relationships to OrderItem
        //oi.putSObject('Order', ord);
        //oi.putSObject('SBQQ__QuoteLine__r', ql);
        
        ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper dw = new ZVP_External_Interfaces_VPO_CPQOrders.DistributionWrapper(oi);
        
        ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistDistributionChangeContract dc =
            new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistDistributionChangeContract(dw);

        ZVP_Job__c job = new ZVP_Job__c(
            Id = fakeId(ZVP_Job__c.SObjectType, 1),
            Name = 'JOB-001'
        );
        
        ZVP_JobNTA__c jobNta = new ZVP_JobNTA__c(
            Id = fakeId(ZVP_JobNTA__c.SObjectType, 1),
            ZVP_NTA__c = 'Test NTA'
        );
        
        ZVP_Job_NTA_Selection__c ntaSelection = new ZVP_Job_NTA_Selection__c(
            Id = fakeId(ZVP_Job_NTA_Selection__c.SObjectType, 1),
            ZVP_Is_Deleted__c = false,
            ZVP_Double_Insert__c = true
        );
        
        ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistPrintDistributionSelectionContract sel =
            new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistPrintDistributionSelectionContract(ntaSelection);
        
        ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistPrintDistributionVersionContract versionContract =
            new ZVP_External_Interfaces_VPO_CPQOrders.VPOOrderWorklistPrintDistributionVersionContract(vw);
        
    }
    
    private static Id fakeId(Schema.SObjectType sobjectType, Integer num) {
        String prefix = sobjectType.getDescribe().getKeyPrefix();
        return (Id)(prefix + String.valueOf(num).leftPad(12, '0'));
    }
}