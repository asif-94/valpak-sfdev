@isTest
public class AccountingPaymentsControllerTest {
  
    @TestSetup
    static void setup() {
    Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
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
        update vpc; 
        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();
        testData.manuallyCreateInvoice();
        
        ChargentOrders__ChargentOrder__c chargentOrder = [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
        //get payment first so will auto allocate
        ChargentOrders__Transaction__c tran = new ChargentOrders__Transaction__c(
                ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
                ChargentOrders__Type__c = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
                ChargentOrders__Account__c = chargentOrder.ChargentOrders__Account__c,
                ChargentOrders__Amount__c = 500.00,
                ChargentOrders__Payment_Method__c = 'Check',
                ChargentOrders__Order__c = chargentOrder.Id,
                ChargentOrders__Gateway_Date__c = system.today()
            );
		insert tran;
            
        blng__Invoice__c inv = [SELECT Id
            ,blng__InvoiceDate__c
            ,blng__InvoiceStatus__c
            ,blng__TotalAmount__c
            ,blng__Account__c
            FROM blng__Invoice__c LIMIT 1][0];
		system.debug('set up invoice: ' + inv.blng__TotalAmount__c);        
		inv.blng__InvoiceStatus__c = 'Posted';
        update inv;
        

        //create debit note
        blng__DebitNote__c dn = new blng__DebitNote__c();
        dn.blng__Account__c = chargentOrder.ChargentOrders__Account__c;
        dn.ZVP_Amount__c = 50.00;
        dn.blng__Status__c = 'Draft';
        dn.blng__DebitNoteDate__c = system.today();
        dn.ZVP_Debit_Adjustment_Type__c = 'Sales Price Increase';
        dn.blng__DebitNoteSourceAction__c = 'Manual';
        insert dn;
        
        //post debit note
        blng__DebitNote__c debn = [SELECT Id, blng__Status__c FROM blng__DebitNote__c WHERE Id = :dn.Id LIMIT 1];
        debn.blng__Status__c = 'Posted';
        update debn;
        
        blng__DebitNoteLine__c dnl = [SELECT Id FROM blng__DebitNoteLine__c LIMIT 1];
        
        //create allocation
        blng__Payment__c pay = [SELECT Id FROM blng__Payment__c LIMIT 1];
        blng__PaymentAllocationDebitNoteLine__c padnl = new blng__PaymentAllocationDebitNoteLine__c();
        padnl.blng__Amount__c = 10.00;
        padnl.blng__DebitNoteLine__c = dnl.Id;
        padnl.blng__Payment__c = pay.Id;
        padnl.blng__Type__c = 'Allocation';
        insert padnl;
        
    }
    
    @IsTest
    static void test_payments(){
        List<AccountingPaymentsController.PaymentSummary> psList = new List<AccountingPaymentsController.PaymentSummary>();
       // Date todayDate = date.today();
       	blng__Invoice__c inv = [SELECT Id, blng__Account__r.ZVP_Franchise__c FROM blng__Invoice__c LIMIT 1][0];
        psList = AccountingPaymentsController.getPayments(null, null, inv.blng__Account__r.ZVP_Franchise__c);
        system.assertEquals(1, psList.size());
    }
    
    @isTest
    static void testCreatePaymentSummary() {

        // Fake related data
        Account franchise = new Account(
            Name = 'Test Franchise',
            AccountNumber = 'FR-100'
        );

        Account acc = new Account(
            Id = fakeId(Account.SObjectType),
            Name = 'Test Account'
        );
        
        blng__Payment__c payment = new blng__Payment__c(
            Id = fakeId(blng__Payment__c.SObjectType),
            blng__Account__c = acc.Id,
            blng__Account__r = acc,
            blng__PaymentDate__c = Date.today()
        );
        
        blng__Invoice__c invoice = new blng__Invoice__c(
            Id = fakeId(blng__Invoice__c.SObjectType)
        );

        blng__InvoiceLine__c invoiceLine = new blng__InvoiceLine__c(
            blng__Invoice__c = invoice.Id,
            blng__Invoice__r = invoice
        );

        blng__PaymentAllocationInvoiceLine__c pail =
            new blng__PaymentAllocationInvoiceLine__c(
                ZVP_Allocation_Date__c = System.now(),
                blng__Payment__c = payment.Id,
                blng__Payment__r = payment,
                blng__InvoiceLine__r = invoiceLine
            );

        String curKey = 'TESTKEY';
        Date createDate = Date.today();

        Test.startTest();

        AccountingPaymentsController.createPaymentSummary(
                pail,
                curKey,
                createDate
            );

        Test.stopTest();
    }
private static Id fakeId(Schema.SObjectType sobjectType) {
    return Id.valueOf(
        sobjectType.getDescribe().getKeyPrefix() + '000000000001'
    );
}
    
}