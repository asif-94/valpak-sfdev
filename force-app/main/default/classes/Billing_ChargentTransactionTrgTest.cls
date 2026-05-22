/***************************************************************************
 * Name: 
 * Purpose: Create SF payments from Chargent transactions
 * Change Log:
 * 11/01/18		Austin Turner	Created
 * 
 * Notes:
 * 8/8/2019 Elle Baird Why does test have all the asserts commented out? ATG? Commented out in dev and prod, but not test.
 * 
 * 
 * 
 ***************************************************************************/

@IsTest
private class Billing_ChargentTransactionTrgTest {
    public  static Datetime lrun = System.now() - 10000;
    @TestSetup
    static void setup() {
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);

        Test.stopTest();
    }


    @IsTest
    static void test_insertNewChargeTransaction() {
        Test.startTest();

        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            ),
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_AUTH,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions;

        List<blng__Payment__c> newPayments = [SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c, blng__Amount__c FROM blng__Payment__c];

      //  System.assertEquals(0, previousPaymentCount);
      //  System.assertEquals(1, newPayments.size());

     //   System.assertEquals(chargentOrder.Id, newPayments[0].ZVP_Chargent_Order__c);
     //   System.assertEquals(transactions[0].Id, newPayments[0].ZVP_Chargent_Transaction__c);
     //   System.assertEquals(50, newPayments[0].blng__Amount__c);

        Test.stopTest();
    }

    @IsTest
    static void test_insertNewChargeTransactionUsingBillingFalse() {
        Test.startTest();

        // Set franchise as use-billing=false and re-assign new franchise to account
        Account account = [SELECT Id, ZVP_Franchise__c FROM Account WHERE type != 'Franchise' LIMIT 1];
        Account franchise = CPQ_TestUtils.createFranchiseAccount(false);
        franchise.ZVP_Franchise_Using_Billing__c = false;
        franchise.AccountNumber = '123';
        insert franchise;

        //account.ZVP_Franchise__c = franchise.Id;
        //update account;

        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            ),
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_AUTH,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions;

        List<blng__Payment__c> newPayments = [SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c, blng__Amount__c FROM blng__Payment__c];

       // System.assertEquals(0, previousPaymentCount);

        // Ensure that using billing flag is honored
     //   System.assertEquals(0, newPayments.size());

        Test.stopTest();
    }

    @IsTest
    static void test_chargePriorAuthedTransaction() {
        Test.startTest();

        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_AUTH,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions;

        List<blng__Payment__c> newPayments = [SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c FROM blng__Payment__c];

      //  System.assertEquals(0, previousPaymentCount);
      //  System.assertEquals(0, newPayments.size());

        transactions[0].ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE;
        update transactions[0];

        Integer countAfterAuthApproved = [SELECT count() FROM blng__Payment__c];

      //  System.assertEquals(newPayments.size() + 1, countAfterAuthApproved);


        Test.stopTest();
    }

    @IsTest
    static void test_newlyApprovedTransactions() {
        Test.startTest();

        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = 'Manual Check',
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check (Paper)',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions;

        List<blng__Payment__c> newPayments = [SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c FROM blng__Payment__c];

      //  System.assertEquals(0, previousPaymentCount);
      //  System.assertEquals(0, newPayments.size());

        transactions[0].ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED;
        update transactions[0];

        Integer countAfterAuthApproved = [SELECT count() FROM blng__Payment__c];

     //   System.assertEquals(newPayments.size() + 1, countAfterAuthApproved);


        Test.stopTest();
    }

    @IsTest
    static void test_newlyChargedAndNewlyApprovedTransactions() {
        Test.startTest();

        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_AUTH,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            ),
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = 'Manual Check',
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check (Paper)',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions;

        List<blng__Payment__c> newPayments = [SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c FROM blng__Payment__c];

      //  System.assertEquals(0, previousPaymentCount);
      //  System.assertEquals(0, newPayments.size());

        transactions[0].ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE;
        transactions[1].ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED;
        update transactions;

        Integer countAfterAuthApproved = [SELECT count() FROM blng__Payment__c];

       // System.assertEquals(newPayments.size() + 2, countAfterAuthApproved);


        Test.stopTest();
    }

    @IsTest
    static void test_voidTransaction() {
        Test.startTest();

        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions;

        List<blng__Payment__c> newPayments = [SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c FROM blng__Payment__c];

     //   System.assertEquals(0, previousPaymentCount);
     //   System.assertEquals(1, newPayments.size());

        transactions[0].ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_STATUS_VOID;

        Test.stopTest(); // required to allow payment id to be added to the transaction

        update transactions[0];


        transactions = [
            SELECT
                ChargentOrders__Response_Status__c,
                ChargentOrders__Type__c,
                ChargentOrders__Account__c,
                ChargentOrders__Amount__c,
                ChargentOrders__Payment_Method__c,
                ChargentOrders__Order__c,
                ZVP_Salesforce_Billing_Payment__c
            FROM ChargentOrders__Transaction__c
        ];

        List<blng__Refund__c> refunds = [
            SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c, blng__Amount__c, blng__Status__c
            FROM blng__Refund__c
        ];

        System.debug(JSON.serialize(refunds));

        //System.assertEquals(refunds.size(), 1);

       // System.assertEquals(newPayments[0].Id, transactions[0].ZVP_Salesforce_Billing_Payment__c);
       // System.assertEquals(chargentOrder.Id, refunds[0].ZVP_Chargent_Order__c);
       // System.assertEquals(transactions[0].Id, refunds[0].ZVP_Chargent_Transaction__c);
       // System.assertEquals(CPQ_Constants.PAYMENT_STATUS_POSTED, refunds[0].blng__Status__c);
      //  System.assertEquals(50, refunds[0].blng__Amount__c);

    }

    @IsTest
    static void test_refundTransaction() {
        Test.startTest();

        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            ),
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = -50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions[0];

        List<blng__Payment__c> newPayments = [SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c FROM blng__Payment__c];

        //System.assertEquals(0, previousPaymentCount);
       // System.assertEquals(1, newPayments.size());


        Test.stopTest();

        insert transactions[1];
        transactions[1].ZVP_Original_Transaction__c = transactions[0].Id;
        update transactions[1];


        List<blng__Refund__c> refunds = [
            SELECT Id, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c, blng__Amount__c, blng__Status__c
            FROM blng__Refund__c
        ];

      //  System.assertEquals(refunds.size(), 1);

//        System.assertEquals(newPayments[0].Id, transactions[0].ZVP_Salesforce_Billing_Payment__c);
      //  System.assertEquals(chargentOrder.Id, refunds[0].ZVP_Chargent_Order__c);
      //  System.assertEquals(transactions[1].Id, refunds[0].ZVP_Chargent_Transaction__c);
      //  System.assertEquals(CPQ_Constants.PAYMENT_STATUS_POSTED, refunds[0].blng__Status__c);
     //   System.assertEquals(50, refunds[0].blng__Amount__c);


    }

    @IsTest
    public static void testBatchLastTrantoAcct() {

       
        
        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();


        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkjobLastTransaction_to_Account' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Last_Run__c = lrun,
                ZVP_Last_Run_Data_Processed__c = lrun,
                Background_Job_Key__c  = 'RunLastTransaction_toAccount',
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;

    

    ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        

// Only one transaction should create an initial SFB payment
    List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
    new ChargentOrders__Transaction__c(
        ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
        ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
        ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
        ChargentOrders__Amount__c = 50,
        ChargentOrders__Payment_Method__c = 'Check',
        ChargentOrders__Order__c = chargentOrder.Id,
        ChargentOrders__Gateway_Date__c = system.today()
    )
    };

    insert transactions;

    Test.startTest();
        Database.executeBatch(new bkgjobBatchScheduler(), 2);

        Test.stopTest();

    }
    
    @isTest
    public static void voidAchAuthorizations_test(){
        
        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        Integer previousPaymentCount = [SELECT count() FROM blng__Payment__c];

        // Only one transaction should create an initial SFB payment
        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            ),
            new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_AUTH,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 50,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            )
        };

        insert transactions;
        
        Set<Id> coSet = new Set<Id>();
        List<ChargentOrders__ChargentOrder__c> chargentOrders = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c];
        
        for(ChargentOrders__ChargentOrder__c co: chargentOrders) coSet.add(co.Id);
        
        List<Id> recordIds = new List<Id>();
        for(ChargentOrders__Transaction__c tran: transactions) recordIds.add(tran.Id);
        
        Billing_ChargentTransactionTrgHandler.voidAchAuthorizations(recordIds, coSet);
    }

//    @IsTest
//    static void test_refundSalesforceBillingPayments() {
//
//    }


}