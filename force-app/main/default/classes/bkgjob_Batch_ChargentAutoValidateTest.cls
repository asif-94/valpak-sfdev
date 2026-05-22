@isTest
public with sharing class bkgjob_Batch_ChargentAutoValidateTest {
    
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
		ChargentBase__Gateway__c chargentGateway = testData.chargentGateway;
        Account account = testData.account;
     
        //set chargent up on recurring
        ChargentOrders__ChargentOrder__c chargent = new ChargentOrders__ChargentOrder__c();
        chargent.ChargentOrders__Account__c = account.Id;
        chargent.ChargentOrders__Gateway__c = chargentGateway.Id;
        chargent.ZVP_Recurring_Verified__c = false;
        chargent.ChargentOrders__Payment_Status__c = 'Recurring';
        chargent.ChargentOrders__Charge_Amount__c = 3;
        chargent.ZVP_Payment_Collection_Type__c = 'Recurring Fixed Amount';
        chargent.ChargentOrders__Payment_Frequency__c = 'Monthly';
        chargent.ChargentOrders__Payment_Stop__c = 'Date';
        chargent.ChargentOrders__Charge_Date__c = string.valueof(system.today().day()).leftPad(2,'0');
		system.debug('charge date' + chargent.ChargentOrders__Charge_Date__c);
        chargent.ChargentOrders__Payment_Start_Date__c = system.today();
        chargent.ChargentOrders__Payment_End_Date__c = system.today().addDays(5);
        chargent.ChargentOrders__Manual_Charge__c = true;
        insert chargent;
        
        testData.createQuoteData();

        Test.stopTest();
		System.debug('Quote created');
        
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();
		System.debug('NTAs created');
        
        testData.manuallyCreateOrder();
        testData.activateOrder();
        System.debug('Order activated');

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        System.debug('Contracted false');
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;
        System.debug('Contracted true');

      

        

    }


    @IsTest
    static void testVerifyOneTime() {
       	System.debug('testVerify');
        ChargentOrders__ChargentOrder__c co = [SELECT Id FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        
        Contract con = [SELECT Id, AccountId FROM Contract LIMIT 1];

        //create PR for consent
        ChargentOrders__Payment_Request__c payreq2 = new ChargentOrders__Payment_Request__c();
        payreq2.Account__c = con.AccountId;
        payreq2.ChargentOrders__ChargentOrder__c = co.Id;
        payreq2.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
        payreq2.ZVP_Send_Consent_Summary_Email__c = true;
        payreq2.ZVP_Contract__c = con.Id;
        payreq2.ZVP_Request_Source__c = 'Manual';
        payreq2.ZVP_Recurring_Charge_Amount__c = 2.51;
        payreq2.ZVP_One_Time_Charge_Amount__c = 2.51;
        payreq2.ChargentOrders__Status__c = 'Paid'; //skip having to update later
        payreq2.ZVP_Pay_Schedule__c = 'Before';
        insert payreq2; 

        //create payment consent
        ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        pc.ZVP_Account__c = con.AccountId;
        pc.ZVP_Payment_Recurrence__c = 'One Time';
        pc.ZVP_Consent_Status__c = 'Active';
        pc.ZVP_One_Time_Charge_Amount__c = 3;
        pc.ZVP_One_Time_Requested_Date__c = system.today();
        pc.ZVP_Effective_End_Date__c = system.today().addDays(2);
        pc.ZVP_Contract__c = con.Id;
        pc.ZVP_Payment_Request__c = payreq2.Id;
        
        insert pc;


        Test.startTest();
        bkgjob_Batch_ChargentAutoValidate c = new bkgjob_Batch_ChargentAutoValidate();
            Database.executeBatch(c);
		Test.stopTest();

    }

    /*
    @IsTest
    static void testAmendment() {
       	System.debug('testAmendment');
        
        
        
        ChargentOrders__ChargentOrder__c co = [SELECT Id FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        
        Contract con = [SELECT Id, AccountId FROM Contract LIMIT 1];
        List<OrderItem> orderItems = [SELECT Id, OrderId FROM OrderItem WHERE Order.ZVP_Contract__c =: con.Id];
        Order orig = [SELECT Id, OwnerId from Order WHERE Id = :orderItems[0].OrderId limit 1];
        Order o = CPQ_TestUtils.createRevisedOrder(orig, orderItems);

        //create PR for consent
        ChargentOrders__Payment_Request__c payreq2 = new ChargentOrders__Payment_Request__c();
        payreq2.Account__c = con.AccountId;
        payreq2.ChargentOrders__ChargentOrder__c = co.Id;
        payreq2.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
        payreq2.ZVP_Send_Consent_Summary_Email__c = true;
        payreq2.ZVP_Contract__c = con.Id;
        payreq2.ZVP_Request_Source__c = 'Manual';
        payreq2.ZVP_Recurring_Charge_Amount__c = 2.51;
        payreq2.ZVP_One_Time_Charge_Amount__c = 2.51;
        payreq2.ChargentOrders__Status__c = 'Paid'; //skip having to update later
        payreq2.ZVP_Pay_Schedule__c = 'Before';
        insert payreq2; 

        //create payment consent
        ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Account__c = con.AccountId;
        pc.ZVP_Payment_Recurrence__c = 'One Time';
        pc.ZVP_Consent_Status__c = 'Active';
        pc.ZVP_One_Time_Charge_Amount__c = 3;
        pc.ZVP_One_Time_Requested_Date__c = system.today();
        pc.ZVP_Effective_End_Date__c = system.today().addDays(2);
        pc.ZVP_Contract__c = con.Id;
        pc.ZVP_Payment_Request__c = payreq2.Id;
        
        insert pc;

	
        
        
        Test.startTest();
        bkgjob_Batch_ChargentAutoValidate c = new bkgjob_Batch_ChargentAutoValidate();
            Database.executeBatch(c);
		Test.stopTest();

    }
    */
    @IsTest
    static void testVerifyRecurring() {
       	System.debug('testVerify');
        ChargentOrders__ChargentOrder__c co = [SELECT Id FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        
        Contract con = [SELECT Id, AccountId FROM Contract LIMIT 1];



        //create PR for consent
        ChargentOrders__Payment_Request__c payreq = new ChargentOrders__Payment_Request__c();
        payreq.Account__c = con.AccountId;
        payreq.ChargentOrders__ChargentOrder__c = co.Id;
        payreq.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
        payreq.ZVP_Send_Consent_Summary_Email__c = true;
        payreq.ZVP_Contract__c = con.Id;
        payreq.ZVP_Request_Source__c = 'Manual';
        payreq.ZVP_Recurring_Charge_Amount__c = 2.51;
        payreq.ZVP_One_Time_Charge_Amount__c = 2.51;
        payreq.ChargentOrders__Status__c = 'Paid'; //skip having to update later
        payreq.ZVP_Pay_Schedule__c = 'After';
        
        insert payreq; 

       
 list<string> preferredDateStrings = new list<string>();
            preferredDateStrings.add('Zero');
            preferredDateStrings.add('1st');
            preferredDateStrings.add('2nd');
            preferredDateStrings.add('3rd');
            preferredDateStrings.add('4th');
            preferredDateStrings.add('5th');
            preferredDateStrings.add('6th');
            preferredDateStrings.add('7th');
            preferredDateStrings.add('8th');
            preferredDateStrings.add('9th');
            preferredDateStrings.add('10th');
            preferredDateStrings.add('11th');
            preferredDateStrings.add('12th');
            preferredDateStrings.add('13th');
            preferredDateStrings.add('14th');
            preferredDateStrings.add('15th');
            preferredDateStrings.add('16th');
            preferredDateStrings.add('17th');
            preferredDateStrings.add('18th');
            preferredDateStrings.add('19th');
            preferredDateStrings.add('20th');
            preferredDateStrings.add('21st');
            preferredDateStrings.add('22nd');
            preferredDateStrings.add('23rd');
            preferredDateStrings.add('24th');
            preferredDateStrings.add('25th');
            preferredDateStrings.add('26th');
            preferredDateStrings.add('27th');
            preferredDateStrings.add('28th');
            preferredDateStrings.add('29th');
            preferredDateStrings.add('30th');
            preferredDateStrings.add('31st');




        //create payment consent
        ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        pc.ZVP_Account__c = con.AccountId;
        pc.ZVP_Payment_Recurrence__c = 'Fixed Recurring';
        pc.ZVP_Consent_Status__c = 'Active';
        pc.ZVP_Recurring_Charge_Amount__c = 3;
       // pc.ZVP_One_Time_Requested_Date__c = system.today();
        pc.ZVP_Effective_End_Date__c = system.today().addDays(2);
        pc.ZVP_Contract__c = con.Id;
        pc.ZVP_Payment_Request__c = payreq.Id;
        pc.ZVP_Preferred_Billing_Date_Day__c = preferredDateStrings.get((system.today().day()));
        
        insert pc;


        Test.startTest();
        bkgjob_Batch_ChargentAutoValidate c = new bkgjob_Batch_ChargentAutoValidate();
            Database.executeBatch(c);
		Test.stopTest();

    }

    
}