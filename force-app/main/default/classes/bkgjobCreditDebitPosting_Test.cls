@IsTest 
public with sharing class bkgjobCreditDebitPosting_Test {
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

        List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();

/*
        lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkgjobCreditDebitPosting' ,
                ZVP_Active__c = true,
                zvp_job_type__c = 'Batch',
                ZVP_Frequency__c = 'Minutes' ,
                ZVP_Minutes_Frequency__c = 5,
                ZVP_Str_Param_1__c = 'blng__CreditNote__c',
                ZVP_Str_Param_2__c = '10',
                ZVP_Last_Run__c = system.today().adddays(-10),
                ZVP_Last_Run_Data_Processed__c = system.today().adddays(-10),
                Background_Job_Key__c  = 'RunCreditDebitPosting-CreditNote',
                ZVP_Start_Date__c = Date.today(),
                ZVP_End_Date__c = Date.Today() ) );

        insert lstbkg;
*/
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
    //lstQueue.add(iq1);
    insert iq1;

    // Create Credit Note
    blng__CreditNote__c  cr = new blng__CreditNote__c ();
    cr.blng__Account__c = con.AccountId;
    cr.ZVP_Credit_Adjustment_Type__c = 'Misc Credit';
    cr.blng__Status__c = 'Draft';
 //   cr.blng__CreditNoteSourceAction__c = 'Negative Lines Conversion';
    cr.ZVP_Source_Inbound_Queue__c = iq1.id;
    cr.ZVP_Amount__c = 5.00;
    cr.blng__CreditNoteDate__c = system.today();
    
    insert cr;


    test.startTest();
    try {
        Database.executeBatch(new bkgjobCreditDebitPosting());
    } catch (Exception e) {
        
    }
    

    test.stopTest();

    }
}