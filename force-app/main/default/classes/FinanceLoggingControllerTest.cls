@isTest
public class FinanceLoggingControllerTest {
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
        
        blng__Invoice__c inv = [SELECT Id
            ,blng__InvoiceDate__c
            ,blng__InvoiceStatus__c
            ,blng__TotalAmount__c
            FROM blng__Invoice__c LIMIT 1][0];
		system.debug('set up invoice: ' + inv.blng__TotalAmount__c);        
		inv.blng__InvoiceStatus__c = 'Posted';
        update inv;
        
        //create payment 
        blng__Payment__c payment = CPQ_TestUtils.createPayment(testData.account, inv.blng__TotalAmount__c/2, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);       
        
        //create credit note
        List<product2> p = new list<product2>([select id from product2 limit 1]);
        
        //Valpak__c vpc = new Valpak__c();
        //vpc = CPQ_TestUtils.createValpakCustomSettings();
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
        update vpc; 
        
        Account acct = testData.account;
        blng__creditNote__c c = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Add Payment', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c;
        
        c.blng__Status__c = 'Posted';
        update c;
        
        //create debit note
        blng__debitNote__c d = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'NSF Remove Payment', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d;
        d.blng__Status__c = 'Posted';
        update d;
        
        //allocate payment to invoice line
        blng__InvoiceLine__c invLine = [SELECT Id
            ,blng__Invoice__c
            ,blng__Subtotal__c
            ,blng__Balance__c
            FROM blng__InvoiceLine__c WHERE blng__Invoice__c =: inv.Id and blng__Balance__c > 0 LIMIT 1][0];
        system.debug('set up invoice line: ' + invLine.blng__Subtotal__c);
        blng__PaymentAllocationInvoiceLine__c payApp = new blng__PaymentAllocationInvoiceLine__c(
            blng__Payment__c = payment.Id,
            blng__InvoiceLine__c = invLine.Id,
            blng__Amount__c = invLine.blng__Subtotal__c/2,
            blng__Type__c = 'Allocation'
        );
        insert payApp;
      
               
        //allocate debit note line to invoice line
        blng__DebitNoteLine__c debitLine = [SELECT Id
            ,blng__DebitNote__c
            ,blng__TotalAvailableForAllocation__c
            FROM blng__DebitNoteLine__c WHERE blng__DebitNote__c =: d.Id LIMIT 1][0];
        system.debug('set up debit line: ' + debitLine.blng__TotalAvailableForAllocation__c);
        blng__DebitNoteAllocation__c dnlApp = new blng__DebitNoteAllocation__c(
            blng__DebitNoteLine__c = debitLine.Id,
            blng__InvoiceLine__c = invLine.Id,
            blng__Amount__c = debitLine.blng__TotalAvailableForAllocation__c/2,
            blng__DebitNote__c = d.Id,
            blng__Type__c = 'Allocation'
        );
        insert dnlApp;
       
        //allocate credit to invoice
        blng__CreditNoteLine__c creditLine = [SELECT Id
            ,blng__CreditNote__c
            ,blng__Balance__c
            FROM blng__CreditNoteLine__c WHERE blng__CreditNote__c =: c.Id LIMIT 1][0];
        system.debug('set up credit line: ' + creditLine.blng__Balance__c);
        blng__CreditNoteAllocation__c cnlApp = new blng__CreditNoteAllocation__c(
            blng__CreditNoteLine__c = creditLine.Id,
            blng__InvoiceLine__c = invLine.Id,
            blng__Amount__c = creditLine.blng__Balance__c/2,
            blng__Type__c = 'Allocation'
        );
        insert cnlApp;

        //allocated debit note line to credit note line
        blng__DebitNoteAllocationCreditNoteLine__c dnlApp2 = new blng__DebitNoteAllocationCreditNoteLine__c(
            blng__DebitNoteLine__c = debitLine.Id,
            blng__CreditNoteLine__c = creditLine.Id,
            blng__Amount__c = debitLine.blng__TotalAvailableForAllocation__c/4,
            blng__DebitNote__c = d.Id,
            blng__Type__c = 'Allocation'
        );
        insert dnlApp2;

        //allocate payment to debit note line
        blng__PaymentAllocationDebitNoteLine__c payApp2 = new blng__PaymentAllocationDebitNoteLine__c(
            blng__Payment__c = payment.Id,
            blng__DebitNoteLine__c = debitLine.Id,
            blng__Amount__c = d.ZVP_Amount__c/4,
            blng__Type__c = 'Allocation'
        );
        insert payApp2;
        
    }
    
    @IsTest
    static void test_asOfDateDetailed(){
        system.debug('test_asOfDateDetailed');
        string batchId;
        Date useDate = date.today();
        useDate = useDate.addDays(60);
        batchId = FinanceLoggingController.getFinanceTransactions(useDate, null, 'Detailed', 'Due Date');
        system.debug('batchId: ' + batchId);
        system.assertNotEquals(null, batchId);
    }
    
    @IsTest
    static void test_asOfDateDetailedAged1(){
        system.debug('test_asOfDateDetailed1');
        string batchId;
        Date useDate = date.today();
        useDate = useDate.addDays(60);
        batchId = FinanceLoggingController.getFinanceTransactions(useDate, null, 'Detailed', 'Record Date');
        system.debug('batchId: ' + batchId);
        system.assertNotEquals(null, batchId);
    }
    
        @IsTest
    static void test_asOfDateDetailedAged2(){
        system.debug('test_asOfDateDetailed2');
        string batchId;
        Date useDate = date.today();
        useDate = useDate.addDays(90);
        batchId = FinanceLoggingController.getFinanceTransactions(useDate, null, 'Detailed', 'Record Date');
        system.debug('batchId: ' + batchId);
        system.assertNotEquals(null, batchId);
    }
    
            @IsTest
    static void test_asOfDateDetailedAged3(){
        system.debug('test_asOfDateDetailed3');
        string batchId;
        Date useDate = date.today();
        useDate = useDate.addDays(120);
        batchId = FinanceLoggingController.getFinanceTransactions(useDate, null, 'Detailed', 'Record Date');
        system.debug('batchId: ' + batchId);
        system.assertNotEquals(null, batchId);
    }
    
    @IsTest
    static void test_asOfDateDetailedAged4(){
        system.debug('test_asOfDateDetailed4');
        string batchId;
        Date useDate = date.today();
        useDate = useDate.addDays(150);
        batchId = FinanceLoggingController.getFinanceTransactions(useDate, null, 'Detailed', 'Record Date');
        system.debug('batchId: ' + batchId);
        system.assertNotEquals(null, batchId);
    }
    
    
    
    @IsTest
    static void test_asOfDateClient(){
        system.debug('test_asOfDateClient');
        string batchId;
        Date useDate = date.today();
        useDate = useDate.addDays(150);
        batchId = FinanceLoggingController.getFinanceTransactions(useDate, null, 'Client Summary', 'Record Date');
        system.debug('batchId: ' + batchId);
        system.assertNotEquals(null, batchId);
    }
}