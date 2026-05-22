@isTest
public class bkgjob_Batch_ContractPaymentRequestTest {

    // Create test payment consent to be read by the batch job. 
    @TestSetup
    static void setup() {
		System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
		ChargentBase__Gateway__c chargentGateway = testData.chargentGateway;
        Account account = testData.account;

      	ChargentOrders__ChargentOrder__c chargentOrder = new ChargentOrders__ChargentOrder__c();
        chargentOrder.ChargentOrders__Account__c = account.Id;
        chargentOrder.ChargentOrders__Gateway__c = chargentGateway.Id;
        chargentOrder.ChargentOrders__Card_Month_Indicator__c = '01';
        chargentOrder.ChargentOrders__Card_Year_Indicator__c = '01';
        chargentOrder.ZVP_Primary__c = true;
        chargentOrder.ZVP_Payment_Collection_Type__c = CPQ_Constants.PMT_COLL_TYPE_STANDARD;
        chargentOrder.ChargentOrders__Manual_Charge__c = true;

        insert chargentOrder;  
        
      
        
        testData.createQuoteData();
     //   testData.createChargentData();//elle temp
        

        Test.stopTest();
        

    //    testData.createNTAData(2);
   //     testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();

		system.debug('elle 1');
        
        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;
        
        system.debug('elle 2');
		
        
       
    }
    
    @IsTest
	static void testAdditionalCreated() {
       
        //put here as contract not created yet in setup - too slow
        Contract con = [SELECT Id, EndDate, SBQQ__Quote__c, Status, ZVP_Rerun_OrdProdSummary__c, AccountId, Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c, SBQQ__Quote__r.SBQQ__RegularAmount__c 
                        FROM Contract LIMIT 1];
    	system.debug('elle3 contract end date' + con.EndDate);   
        system.debug('elle3 fran on consent ' + con.Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c);
        system.debug('elle3 status ' + con.Status);
        
        //async too slow
        //
        con.Status = 'Activated';
        update con;
        
        ChargentOrders__ChargentOrder__c co = [SELECT Id FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        
        //manually create first PR as contract activation async and takes too long
        ChargentOrders__Payment_Request__c payreq = new ChargentOrders__Payment_Request__c();
                payreq.Account__c = con.AccountId;
                payreq.ChargentOrders__ChargentOrder__c = co.Id;
                payreq.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
                payreq.ZVP_Send_Consent_Summary_Email__c = true;
                payreq.ZVP_Contract__c = con.Id;
                payreq.ZVP_Request_Source__c = 'Manual';
        		payreq.ZVP_Recurring_Charge_Amount__c = 2.50;
        		payreq.ZVP_One_Time_Charge_Amount__c = 2.50;
		insert payreq; 
        
        //create OPS
        bkgjob_OrderProduct_Summary ops = new bkgjob_OrderProduct_Summary(con.Id);
        Database.executeBatch(ops);
        
        //con.ZVP_Rerun_OrdProdSummary__c = true;
        //update con;
               
        
        //cancel all requests - async mayyy catch up here
        list<ChargentOrders__Payment_Request__c> prs = [SELECT Id, ZVP_Contract__c, Account__c, ChargentOrders__ChargentOrder__c, ChargentOrders__Status__c  
                                                        FROM ChargentOrders__Payment_Request__c];
   		
        for(ChargentOrders__Payment_Request__c pr : prs){
            system.debug('elle4 ' + pr.Id);
            //cancel for other reason
            pr.ChargentOrders__Status__c = 'Canceled';
            pr.ZVP_Cancel_Reason__c = 'Other';
        }
        update prs;
      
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
		insert payreq2; 
        
        //create payment consent
		ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        pc.ZVP_Account__c = con.AccountId;
        pc.ZVP_Payment_Recurrence__c = 'One Time';
        pc.ZVP_Consent_Status__c = 'Completed';
        pc.ZVP_Effective_End_Date__c = system.today().addDays(2);
        pc.ZVP_Contract__c = con.Id;
        insert pc;
        
        system.debug('elle New consent: ' + pc.Id);
        
        
        //based on async timing could have initial PR created AFTER cancel them so background job will NOT insert new request
        Test.startTest();
            bkgjob_Batch_ContractPaymentRequest c = new bkgjob_Batch_ContractPaymentRequest();
            Database.executeBatch(c);
		Test.stopTest();
		
        
        
	// Verify - will either be initial bc async caught up and bkgjob knows to NOT insert another or canceled both in time and bkgjob creates additional 
	ChargentOrders__Payment_Request__c[] prList = [SELECT Id, ZVP_Contract__c, ZVP_Request_Source__c  FROM ChargentOrders__Payment_Request__c WHERE ZVP_Request_Status__c = 'Pending Rep Action' ];
	system.debug('elle9: ' + prList[0].ZVP_Contract__c);
    System.assert(prList.size()>0); //could be 1 or 2 depending on timing
	}    
    
}