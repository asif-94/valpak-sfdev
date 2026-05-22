/**
 * Created by akantipu on 9/16/2020.
 */
@IsTest
private class OutQueueTriggerHandlerTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();
        testData.manuallyCreateOrder();
        testData.activateOrder();

 // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;
        Test.stopTest();

        Contract cont = [Select Id from Contract Limit 1];
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();

        ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
        oq1.ZVP_Queue_Type__c = 'Contract';
        oq1.ZVP_Action_Type__c = 'New Contract';
        oq1.ZVP_Related_Record_Id__c = cont.id; // UserInfo.getUserId();
        oq1.Status__c = 'NEW';
        queueRecords.add(oq1);

        ZVP_QO_INTERFACE__c oq2 = new ZVP_QO_INTERFACE__c();
        oq2.ZVP_Queue_Type__c = 'Chargent Transaction';
        oq2.ZVP_Action_Type__c = 'New Transaction';
        oq2.ZVP_Related_Record_Id__c = UserInfo.getUserId();
        oq2.Status__c = 'NEW';
        queueRecords.add(oq2);

        insert queueRecords;
    }

    @isTest
    static void updateOutQueue() {
        Test.startTest();
        List<ZVP_QO_INTERFACE__c> queueRecords = [SELECT Id, ZVP_Queue_Type__c, ZVP_Action_Type__c, ZVP_Related_Record_Id__c,
                Status__c,
                ZVP_Error_Message__c, ZVP_Sent_Timestamp__c, ZVP_Process_Attempts__c
        FROM ZVP_QO_INTERFACE__c];
        for ( ZVP_QO_INTERFACE__c oq: queueRecords ){
            oq.Status__c = 'REPROCESS';
        }
        update queueRecords;
        Test.stopTest();
    }

    @isTest
    static void updateContractSuccess() {
        Account Fran = [Select Id, Name , ZVP_VPO_Order_Automation__c
                            from Account where Type = 'Franchise' Limit 1 ];
        Fran.ZVP_VPO_Order_Automation__c = true;
        update Fran;

        ZVP_Valpak_Interfaces_Control__mdt intfcontl = [select Id, Label, Active__c    
                            from ZVP_Valpak_Interfaces_Control__mdt 
                where DeveloperName = 'SF_VPO_Auto_Order_Interface'];
        intfcontl.Active__c = true;
       // update intfcontl;
        Test.startTest();
        List<ZVP_QO_INTERFACE__c> queueRecords = [SELECT Id, ZVP_Queue_Type__c, ZVP_Action_Type__c, ZVP_Related_Record_Id__c,
                Status__c,
                ZVP_Error_Message__c, ZVP_Sent_Timestamp__c, ZVP_Process_Attempts__c
        FROM ZVP_QO_INTERFACE__c];
        for ( ZVP_QO_INTERFACE__c oq: queueRecords ){
            oq.Status__c = 'SUCCESS';
        }
        update queueRecords;
        Test.stopTest();
    }

    @isTest
    static void updateDistSuccess() {
        Account Fran = [Select Id, Name , ZVP_VPO_Order_Automation__c
                            from Account where Type = 'Franchise' Limit 1 ];
        Fran.ZVP_VPO_Order_Automation__c = true;
        update Fran;

        ZVP_Valpak_Interfaces_Control__mdt intfcontl = [select Id, Label, Active__c    
                            from ZVP_Valpak_Interfaces_Control__mdt 
                where DeveloperName = 'SF_VPO_Auto_Dist_Update_Intf'];
        intfcontl.Active__c = true;
       // update intfcontl;
        Test.startTest();
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        // Change Queue Type
        OrderItem oi = [Select id from OrderItem WHERE ZVP_Sales_Line_Header__c <> null Limit 1];

        ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
        oq1.ZVP_Queue_Type__c = 'Contract';
        oq1.ZVP_Action_Type__c = 'Updated Distribution';
        oq1.ZVP_Related_Record_Id__c = oi.id; 
        oq1.Status__c = 'NEW';
        queueRecords.add(oq1);

        Insert queueRecords;

        for ( ZVP_QO_INTERFACE__c oq: queueRecords ){
            oq.Status__c = 'SUCCESS';
        }
        update queueRecords;

        Test.stopTest();
    }

    @isTest
    static void updateAmendmentSuccess() {
        Account Fran = [Select Id, Name , ZVP_VPO_Order_Automation__c
                            from Account where Type = 'Franchise' Limit 1 ];
        Fran.ZVP_VPO_Order_Automation__c = true;
        update Fran;

        ZVP_Valpak_Interfaces_Control__mdt intfcontl = [select Id, Label, Active__c    
                            from ZVP_Valpak_Interfaces_Control__mdt 
                where DeveloperName = 'SF_VPO_Auto_Amendment_Intf'];
        intfcontl.Active__c = true;
        //update intfcontl;

        Test.startTest();
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        // Change Queue Type
        OrderItem oi = [Select id, OrderId from OrderItem WHERE ZVP_Sales_Line_Header__c <> null Limit 1];

        ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
        oq1.ZVP_Queue_Type__c = 'Contract';
        oq1.ZVP_Action_Type__c = 'Amended Contract';
        oq1.ZVP_Related_Record_Id__c = oi.OrderId;  // Order Id
        oq1.Status__c = 'NEW';
        queueRecords.add(oq1);

        Insert queueRecords;

        for ( ZVP_QO_INTERFACE__c oq: queueRecords ){
            oq.Status__c = 'SUCCESS';
        }
        update queueRecords;

        Test.stopTest();
    }
    
}