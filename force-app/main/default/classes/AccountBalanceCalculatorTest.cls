@isTest
public with sharing class AccountBalanceCalculatorTest {
    public AccountBalanceCalculatorTest() {

    }

    @TestSetup
    static void setup() {
        Test.startTest();


        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();

        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();

        testData.manuallyCreateInvoice();

        System.debug('testData: ' + JSON.serialize(testData));
        
        Account a = testData.account;
        a.Name = 'CCO Accounts Receivable';
        a.Type = 'Client';
        a.ZVP_Skip_Auto_Allocation__c = true;
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_1_30_Days_Balance__c = 110;
        a.ZVP_31_60_Days_Balance__c = 220;
        a.ZVP_61_90_Days_Balance__c = 330;
        a.ZVP_90_Days_Balance__c = 440;
        update a;
        
        //create payment
        blng__Payment__c payment = CPQ_TestUtils.createPayment(testData.account, 3, 'Draft', null, null);
        
		//insert DN and CN
        List<product2> p = new list<product2>([select id from product2 limit 1]);        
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
        vpc.ZVP_Account_Balances_Incremental_lastrun__c = datetime.now().addDays(-1);
        update vpc; 
        
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c8 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Sales Price Decrease', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c8;
        
        blng__debitNote__c d = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'NSF Remove Payment', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d;
        
        

    }

    @IsTest
    static void test_AccountBalanceIncremental() {
        Test.startTest();
        blng__Invoice__c inv = [
            SELECT Id, blng__Balance__c,blng__InvoiceDate__c,blng__InvoiceStatus__c, blng__ARStatus__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        system.debug('Invoice Status Before: ' + inv.blng__InvoiceStatus__c);      
        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;
        
        blng__creditNote__c cn = [select Id, blng__Status__c from blng__creditNote__c where blng__Status__c = 'Draft' limit 1];
        cn.blng__Status__c = 'Posted';
        system.debug('cn id: ' + cn.Id);
        update cn; 
        
        blng__Payment__c payment = [select Id, blng__Status__c from blng__Payment__c where blng__Status__c = 'Draft' limit 1];
        payment.blng__Status__c = 'Posted';
        system.debug('payment Id: ' + payment.Id);
        update payment;
        
        blng__debitNote__c dn = [select Id, blng__Status__c from blng__debitNote__c where blng__Status__c = 'Draft' limit 1];
        dn.blng__Status__c = 'Posted';
        update dn; 
        
        bkgjob_Batch_AccountBalancesIncremental target = new bkgjob_Batch_AccountBalancesIncremental();
        Database.executeBatch(target);

        Test.stopTest();
    }

    @IsTest
    static void test_AccountBalanceAll() {
        Test.startTest();
        blng__Invoice__c inv = [
            SELECT Id, blng__Balance__c,blng__InvoiceStatus__c, blng__ARStatus__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        system.debug('Invoice Status Before: ' + inv.blng__InvoiceStatus__c);
        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;

		blng__creditNote__c cn = [select Id, blng__Status__c from blng__creditNote__c where blng__Status__c = 'Draft' limit 1];
        cn.blng__Status__c = 'Posted';
        system.debug('cn id: ' + cn.Id);
        update cn; 
        
        blng__Payment__c payment = [select Id, blng__Status__c from blng__Payment__c where blng__Status__c = 'Draft' limit 1];
        payment.blng__Status__c = 'Posted';
        system.debug('payment Id: ' + payment.Id);
        update payment;
        
        blng__debitNote__c dn = [select Id, blng__Status__c from blng__debitNote__c where blng__Status__c = 'Draft' limit 1];
        dn.blng__Status__c = 'Posted';
        update dn; 
        
        bkgjob_Batch_AccountBalancesAll target = new bkgjob_Batch_AccountBalancesAll();
        Database.executeBatch(target);

        Test.stopTest();
    }
    
    @IsTest
    static void test_AccountBalancePaidOff() {
        Test.startTest();
        
        bkgjob_Batch_AccountBalancesAll target = new bkgjob_Batch_AccountBalancesAll();
        Database.executeBatch(target);

        Test.stopTest();
    }

}