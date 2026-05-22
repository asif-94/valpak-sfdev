@IsTest 
public with sharing class bkgjob_Batch_InboundClippSalesTest {
   
    @TestSetup
    static void setup() {
        Test.startTest();
 
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
 
        testData.createQuoteData();
   
        Test.stopTest();

        //create cco account
        Account ccoFranchiseAccount = CPQ_TestUtils.createFranchiseAccount(false);
        ccoFranchiseAccount.AccountNumber = '3073';
        ccoFranchiseAccount.ZVP_Acct_Sales_Org_571__c = true;
        ccoFranchiseAccount.Name = 'CCO Accounts Receivable';
        ccoFranchiseAccount.ZVP_Franchise_Using_Billing__c = true;
        insert ccoFranchiseAccount;
        System.debug(LoggingLevel.WARN, 'ccoFranchiseAccount: ' + ccoFranchiseAccount);
   
        
        Account ccoAccount = CPQ_TestUtils.createAccount(ccoFranchiseAccount, false);
        ccoAccount.Name = 'CCO Accounts Receivable';
        ccoAccount.zvp_external_id__c = '45678';
        insert ccoAccount;
        System.debug(LoggingLevel.WARN, 'ccoAccount: ' + ccoAccount);


        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;
        
        List<product2> p = new list<product2>([select id from product2 limit 1]);
        
        //Valpak__c custom settings
       	Valpak__c vpc = Valpak__c.getOrgDefaults();
        vpc.ZVP_Clearing_Account_Other__c = p[0].id;
        vpc.ZVP_Allow_for_Doubtful_Accounts_PC_Req__c = p[0].id;
        vpc.ZVP_Billing_AR_Clearing__c = p[0].id;
        vpc.ZVP_Accrued_Intermarket_Fees_Payable__c = p[0].id;
        vpc.ZVP_Clearing_Account_Other__c = p[0].id;
        vpc.ZVP_Trade_Barter_Expense__c = p[0].id;
        vpc.ZVP_Discounts_Returns_Allowances__c = p[0].id;
        vpc.ZVP_Collection_Fees__c = p[0].id;
        vpc.ZVP_Sales_Tax__c = p[0].id;
        vpc.ZVP_No_Revenue_Adjustment__c  = p[0].id;
        vpc.ZVP_LF_Site_Discount__c =  p[0].id;
        update vpc; 
        
    }


    @IsTest
    static void test_newInsert() {
        
        Contract con = [SELECT Id, EndDate, SBQQ__Quote__c, Status, ZVP_Rerun_OrdProdSummary__c, AccountId, Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c, SBQQ__Quote__r.SBQQ__RegularAmount__c 
                        FROM Contract LIMIT 1];
        
        //create OPS
        set<Id> cIdSet = new Set<Id>();
        cIdSet.add(con.Id);
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(cIdSet);
        
        list<ZVP_Order_Product_Summary__c> opsList = new list<ZVP_Order_Product_Summary__c>([SELECT Id, ZVP_Origin_Order_Product__c, 
            ZVP_Clipp_Batch_Id__c, ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c,
            ZVP_Origin_Order_Product__r.ZVP_Clipp_Offer_Id__c
            FROM ZVP_Order_Product_Summary__c]);
        for(ZVP_Order_Product_Summary__c ops : opsList){
            system.debug('ops Id: ' + ops.Id);
            system.debug('ops ZVP_Origin_Order_Product__c: ' + ops.ZVP_Origin_Order_Product__c);
            system.debug('ops ZVP_Origin_Order_Product__r.ZVP_Clipp_Offer_Id__c: ' + ops.ZVP_Origin_Order_Product__r.ZVP_Clipp_Offer_Id__c);
            
        }
        ZVP_Order_Product_Summary__c ops = opsList[0];
        ops.ZVP_Clipp_Batch_Id__c = '456';
 		update ops;
        
        //create inbound queue records
        list<ZVP_Inbound_Queue__c> lstQueue = new list<ZVP_Inbound_Queue__c>();
        ZVP_Inbound_Queue__c iq1 = new ZVP_Inbound_Queue__c();
        iq1.ZVP_Queue_Type__c = 'ClippSales';
        iq1.ZVP_Deal_Id__c = 123;
        iq1.ZVP_OPS_Id__c = null; 
        iq1.ZVP_Batch_Id__c = '456';
        iq1.ZVP_Transaction_ID__c = '789';
        iq1.ZVP_Purchase_DateTime__c = datetime.now();
        iq1.ZVP_Certificate_Quantity__c  = 2; 
        iq1.ZVP_Total_Price__c = 20.00;
        iq1.ZVP_Payment_Method_Type__c = 'Groupon';
        iq1.ZVP_Amount_Paid__c = 15.00; 
        iq1.ZVP_Transaction_Type__c = 'Payment';
        iq1.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq1.ZVP_Billing_Records_Status__c = 'NEW';
		lstQueue.add(iq1);
        
        ZVP_Inbound_Queue__c iq2 = new ZVP_Inbound_Queue__c();
        iq2.ZVP_Queue_Type__c = 'ClippSales';
        iq2.ZVP_Deal_Id__c = 787;
        iq2.ZVP_OPS_Id__c = opsList[1].Id; 
        iq2.ZVP_Batch_Id__c = '963';
        iq2.ZVP_Transaction_ID__c = '852';
        iq2.ZVP_Purchase_DateTime__c = datetime.now();
        iq2.ZVP_Certificate_Quantity__c = 2; 
        iq2.ZVP_Total_Price__c = 20.00;
        iq2.ZVP_Payment_Method_Type__c = 'Card';
        iq2.ZVP_Amount_Paid__c = 15.00; 
        iq2.ZVP_Transaction_Type__c = 'Payment';
        iq2.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq2.ZVP_Billing_Records_Status__c = 'NEW';
		lstQueue.add(iq2);
          
        insert lstQueue;
 
        Test.startTest();

        //call clipp sales job
        bkgjob_Batch_InboundClippSales target = new bkgjob_Batch_InboundClippSales();
        Database.executeBatch(target);
        Test.stopTest();

        //check status
        ZVP_Inbound_Queue__c iq1Update = [SELECT Id, ZVP_Certificate_Transaction_Status__c, ZVP_Billing_Records_Status__c FROM ZVP_Inbound_Queue__c WHERE Id = :iq1.Id];
        system.debug('ZVP_Certificate_Transaction_Status__c: ' + iq1Update.ZVP_Certificate_Transaction_Status__c);
        system.debug('ZVP_Billing_Records_Status__c: ' + iq1Update.ZVP_Billing_Records_Status__c);
        
        
        //do refund after payment has been processed
        list<ZVP_Inbound_Queue__c> lstQueue2 = new list<ZVP_Inbound_Queue__c>();
        ZVP_Inbound_Queue__c iq3 = new ZVP_Inbound_Queue__c();
        iq3.ZVP_Queue_Type__c = 'ClippSales';
        iq3.ZVP_Deal_Id__c = 123;
        iq3.ZVP_OPS_Id__c = null; 
        iq3.ZVP_Batch_Id__c = '456';
        iq3.ZVP_Transaction_ID__c = '789';
        iq3.ZVP_Purchase_DateTime__c = datetime.now();
        iq3.ZVP_Certificate_Quantity__c  = 2; 
        iq3.ZVP_Total_Price__c = 20.00;
        iq3.ZVP_Payment_Method_Type__c = 'Card';
        iq3.ZVP_Amount_Paid__c = 15.00; 
        iq3.ZVP_Transaction_Type__c = 'Refund';
        iq3.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq3.ZVP_Billing_Records_Status__c = 'NEW';
		lstQueue2.add(iq3);
        /*
        ZVP_Inbound_Queue__c iq4 = new ZVP_Inbound_Queue__c();
        iq4.ZVP_Queue_Type__c = 'ClippSales';
        iq4.ZVP_Deal_Id__c = 787;
        iq4.ZVP_OPS_Id__c = opsList[1].Id; 
        iq4.ZVP_Batch_Id__c = '963';
        iq4.ZVP_Transaction_ID__c = '852';
        iq4.ZVP_Purchase_DateTime__c = datetime.now();
        iq4.ZVP_Certificate_Quantity__c = 2; 
        iq4.ZVP_Total_Price__c = 20.00;
        iq4.ZVP_Payment_Method_Type__c = 'Card';
        iq4.ZVP_Amount_Paid__c = 15.00; 
        iq4.ZVP_Transaction_Type__c = 'Refund';
        iq4.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq4.ZVP_Billing_Records_Status__c = 'NEW';
		lstQueue2.add(iq4);
        */  
        insert lstQueue2;
        
        //call clipp sales job
        bkgjob_Batch_InboundClippSales target2 = new bkgjob_Batch_InboundClippSales();
        Database.executeBatch(target2);
       
        //check status
        ZVP_Inbound_Queue__c iq3Update = [SELECT Id, ZVP_Certificate_Transaction_Status__c, ZVP_Billing_Records_Status__c FROM ZVP_Inbound_Queue__c WHERE Id = :iq3.Id];
        system.debug('ZVP_Certificate_Transaction_Status__c: ' + iq3Update.ZVP_Certificate_Transaction_Status__c);
        system.debug('ZVP_Billing_Records_Status__c: ' + iq3Update.ZVP_Billing_Records_Status__c);
        

    }
    
    @IsTest
    static void test_newRefund() {
        
        Contract con = [SELECT Id, EndDate, SBQQ__Quote__c, Status, ZVP_Rerun_OrdProdSummary__c, AccountId, Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c, SBQQ__Quote__r.SBQQ__RegularAmount__c 
                        FROM Contract LIMIT 1]; 
        
        //create OPS
        set<Id> cIdSet = new Set<Id>();
        cIdSet.add(con.Id);
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(cIdSet);
        
        list<ZVP_Order_Product_Summary__c> opsList = new list<ZVP_Order_Product_Summary__c>([SELECT Id, ZVP_Origin_Order_Product__c, ZVP_Origin_Order_Product__r.ZVP_Clipp_Offer_Id__c
            FROM ZVP_Order_Product_Summary__c]);
        for(ZVP_Order_Product_Summary__c ops : opsList){
            system.debug('ops Id: ' + ops.Id);
            system.debug('ops ZVP_Origin_Order_Product__c: ' + ops.ZVP_Origin_Order_Product__c);
            system.debug('ops ZVP_Origin_Order_Product__r.ZVP_Clipp_Offer_Id__c: ' + ops.ZVP_Origin_Order_Product__r.ZVP_Clipp_Offer_Id__c);
        }

        //update order products with ZVP_Clipp_Offer_Id__c
        OrderItem oi = [SELECT Id, ZVP_Clipp_Offer_Id__c
                        FROM OrderItem 
                        WHERE Id = :opsList[0].ZVP_Origin_Order_Product__c ];
        oi.ZVP_Clipp_Offer_Id__c = '123';
        update oi;
        system.debug('oi ID: ' + oi.Id);
        
		//refund will error as no payment
        list<ZVP_Inbound_Queue__c> lstQueue2 = new list<ZVP_Inbound_Queue__c>();
        ZVP_Inbound_Queue__c iq3 = new ZVP_Inbound_Queue__c();
        iq3.ZVP_Queue_Type__c = 'ClippSales';
        iq3.ZVP_Deal_Id__c = 123;
        iq3.ZVP_OPS_Id__c = null; 
        iq3.ZVP_Batch_Id__c = '456';
        iq3.ZVP_Transaction_ID__c = '789';
        iq3.ZVP_Purchase_DateTime__c = datetime.now();
        iq3.ZVP_Certificate_Quantity__c  = 2; 
        iq3.ZVP_Total_Price__c = 20.00;
        iq3.ZVP_Payment_Method_Type__c = 'Payment';
        iq3.ZVP_Amount_Paid__c = 15.00; 
        iq3.ZVP_Transaction_Type__c = 'Refund';
        iq3.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq3.ZVP_Billing_Records_Status__c = 'NEW';
		lstQueue2.add(iq3);
        
        ZVP_Inbound_Queue__c iq4 = new ZVP_Inbound_Queue__c();
        iq4.ZVP_Queue_Type__c = 'ClippSales';
        iq4.ZVP_Deal_Id__c = 787;
        iq4.ZVP_OPS_Id__c = opsList[1].Id; 
        iq4.ZVP_Batch_Id__c = '963';
        iq4.ZVP_Transaction_ID__c = '852';
        iq4.ZVP_Purchase_DateTime__c = datetime.now();
        iq4.ZVP_Certificate_Quantity__c = 2; 
        iq4.ZVP_Total_Price__c = 20.00;
        iq4.ZVP_Payment_Method_Type__c = 'Card';
        iq4.ZVP_Amount_Paid__c = 15; 
        iq4.ZVP_Transaction_Type__c = 'Fake type';
        iq4.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq4.ZVP_Billing_Records_Status__c = 'NEW';
		lstQueue2.add(iq4);
          
        insert lstQueue2; 
        
        Test.startTest();
        //call clipp sales job
        bkgjob_Batch_InboundClippSales target2 = new bkgjob_Batch_InboundClippSales();
        Database.executeBatch(target2);
        Test.stopTest();
       
        //check status
        ZVP_Inbound_Queue__c iq3Update = [SELECT Id, ZVP_Certificate_Transaction_Status__c, ZVP_Billing_Records_Status__c FROM ZVP_Inbound_Queue__c WHERE Id = :iq3.Id];
        system.debug('ZVP_Certificate_Transaction_Status__c: ' + iq3Update.ZVP_Certificate_Transaction_Status__c);
        system.debug('ZVP_Billing_Records_Status__c: ' + iq3Update.ZVP_Billing_Records_Status__c);
    }

}