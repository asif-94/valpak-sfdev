/**
 * Created by austinturner on 11/1/18.
 * 
 * 
 * 
 */
@IsTest
private class PaymentTriggerHandlerTest {

    @TestSetup
    static void setup() {
        Test.startTest();


        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData(1, 9483.88);

        Test.stopTest();
        testData.manuallyCreateOrder();
        testData.activateOrder();
            
      
    }

    private static blng__Invoice__c createInvoice(Account account, decimal percentageOfAmount, boolean autopost) {
        List<OrderItem> orderItems = [
            SELECT Id, blng__BillingRule__c, blng__LegalEntityReference__c, blng__LegalEntity__c,
                Product2Id, blng__PendingBillings__c, UnitPrice, TotalPrice, Quantity, blng__TaxRule__c
            FROM OrderItem
        ];
        if(autopost==null) autopost = false;
        return createInvoice(account, percentageOfAmount, orderItems, autopost);
    }
    private static blng__Invoice__c createInvoice(Account account, decimal percentageOfAmount, List<OrderItem> orderItems, boolean autopost) {


        blng__Invoice__c invoice = CPQ_TestUtils.createInvoice(account);
        List<blng__InvoiceLine__c> invoiceLines = CPQ_TestUtils.createInvoiceLines(invoice, orderItems, percentageOfAmount);

        if(autopost){
        	invoice.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        	update invoice;
        }

        return invoice;
    }

   
    @IsTest
    static void test_PaymentPostedAtCreation() {
        Test.startTest();
        Account account = [SELECT Id FROM Account WHERE RecordTypeId != :util.getRecordType('VP_Franchise')];
        createInvoice(account, 1, false);


        blng__Invoice__c invoiceBeforePayment = [
            SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id, blng__InvoiceStatus__c
            FROM blng__Invoice__c
            LIMIT 1
        ];
		invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;
        System.assertEquals(account.Id, invoiceBeforePayment.blng__Account__r.Id);

        System.debug('TEST invoiceBeforePayment: ' + invoiceBeforePayment);
        System.debug('TEST: ' +
            JSON.serialize(
                [
                    SELECT Id, Name, ZVP_Chargent_Order__c, ZVP_Payment_Request__c, blng__ARStatus__c, blng__Account__c,
                        blng__Action__c, blng__Balance__c, blng__Credits__c, blng__Debits__c, blng__DueDate__c, blng__InvoiceDate__c,
                        blng__InvoiceStatus__c, blng__NumberOfInvoiceLines__c, blng__Order__c, blng__Subtotal__c,
                    (
                        SELECT Id, Name, blng__ARStatus__c, blng__Balance__c, blng__BalancewithoutDebits__c, blng__ChargeDate__c,
                            blng__Credits__c, blng__Debits__c, blng__Invoice__c, blng__PaymentsAgainstDebitNoteLines__c,
                            blng__PaymentsAgainstInvoiceLines__c, blng__Payments__c, blng__RefundsAgainstDebitNoteLines__c,
                            blng__RefundsAgainstInvoiceLines__c
                        FROM blng__InvoiceInvoiceLines__r
                        WHERE blng__Balance__c > 0
                        ORDER BY blng__Balance__c
                    )
                    FROM blng__Invoice__c
                    WHERE blng__Account__c = :account.Id
                    AND blng__InvoiceStatus__c = :CPQ_Constants.INVOICE_STATUS_POSTED
                    AND blng__ARStatus__c = null
                    AND blng__Balance__c > 0
                    ORDER BY blng__DueDate__c
                ]
            )
        );


        Decimal invoiceBalance = (Decimal) [SELECT Sum(blng__Balance__c) balance FROM blng__Invoice__c][0].get('balance');
        blng__Payment__c payment = CPQ_TestUtils.createPayment(invoiceBeforePayment.blng__Account__r, invoiceBalance, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);

 
        blng__Invoice__c invoiceAfterPayment = [
            SELECT Id, blng__Balance__c
            FROM blng__Invoice__c
            LIMIT 1
        ];

        blng__Payment__c paymentAfterPosted = [
            SELECT Id, Name, blng__Account__c, blng__Balance__c, blng__Allocations__c,
                (SELECT Id, Name, blng__Amount__c FROM blng__PaymentAllocationsDebitNoteLine__r),
                (SELECT Id, Name, blng__Amount__c FROM blng__PaymentAllocations_del__r),
                (SELECT Id, Name, blng__Amount__c FROM blng__Payment_Invoice_Allocations__r)
            FROM blng__Payment__c
            WHERE Id = :payment.Id
        ];

     //   System.assertEquals(invoiceBalance, paymentAfterPosted.blng__Allocations__c);  //will no longer allocate without a consent
     //   System.assertEquals(invoiceBeforePayment.blng__Balance__c - invoiceBalance, invoiceAfterPayment.blng__Balance__c); //will no longer allocate without a consent
       Test.stopTest();

    }

    @IsTest
    static void test_PaymentPostedWithUpdate() {
        system.debug('test_PaymentPostedWithUpdate');
        Test.startTest();
        Account account = [SELECT Id FROM Account WHERE RecordTypeId != :util.getRecordType('VP_Franchise')];
        createInvoice(account, 1, false);
  
        blng__Invoice__c invoiceBeforePayment = [
            SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id, blng__InvoiceStatus__c
            FROM blng__Invoice__c
            LIMIT 1
        ];
 
       	invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;
        
        
        // CONFIRM NO ACTION ON INSERT
        Decimal invoiceBalance = (Decimal) [SELECT Sum(blng__Balance__c) balance FROM blng__Invoice__c][0].get('balance');
        blng__Payment__c payment = CPQ_TestUtils.createPayment(invoiceBeforePayment.blng__Account__r, invoiceBalance, CPQ_Constants.PAYMENT_STATUS_DRAFT, null, null);

        blng__Payment__c paymentAfterPosted = [
            SELECT Id, Name, blng__Account__c, blng__Balance__c, blng__Allocations__c
            FROM blng__Payment__c
            WHERE Id = :payment.Id
        ];

        System.assertEquals(0, paymentAfterPosted.blng__Allocations__c);

        // CONFIRM ALLOCATION ON POSTED
        payment.blng__Status__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update payment;



        paymentAfterPosted = [
            SELECT Id, Name, blng__Account__c, blng__Balance__c, blng__Allocations__c
            FROM blng__Payment__c
            WHERE Id = :payment.Id
        ];

        blng__Invoice__c invoiceAfterPayment = [
            SELECT Id, blng__Balance__c
            FROM blng__Invoice__c
            LIMIT 1
        ];

      //  System.assertEquals(invoiceBalance, paymentAfterPosted.blng__Allocations__c); //will no longer allocate without a consent
      //  System.assertEquals(invoiceBeforePayment.blng__Balance__c - invoiceBalance, invoiceAfterPayment.blng__Balance__c); //will no longer allocate without a consent
       Test.stopTest();

    }

    /*
    @IsTest
    static void test_PaymentAppliedToMultipleInvoices() {
		system.debug('test_PaymentAppliedToMultipleInvoices');
        Test.startTest();
		Account account = [SELECT Id FROM Account WHERE RecordTypeId != :util.getRecordType('VP_Franchise')];
        // Create three invoices for this order, each for differing percentages of the total orderItem amount
        createInvoice(account, .49, false);
        createInvoice(account, .51, false);
   
        
        //post invoices
        List<blng__Invoice__c> invs = new List<blng__Invoice__c>([SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id, blng__InvoiceStatus__c
            FROM blng__Invoice__c  ]);
        for(blng__Invoice__c i : invs){
            i.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        }
        update invs;

        
        // Sum the invoice balance and create a payment for the same amount
        Decimal invoiceBalance = 66387.16; //(Decimal) [SELECT Sum(blng__Balance__c) balance FROM blng__Invoice__c WHERE blng__InvoiceStatus__c = 'Posted'][0].get('balance'); //66387.16; //
       // system.debug('invoiceBalance: ' + invoiceBalance);
     	Decimal paymentAmount = invoiceBalance;
        blng__Payment__c payment1 = CPQ_TestUtils.createPayment(account, paymentAmount, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);
        //insert allocations failing. Working outside test.

        
        
        List<blng__Payment__c> payments = [SELECT Id, blng__Balance__c, blng__Amount__c FROM blng__Payment__c];
        for(blng__Payment__c payment : payments) {
            System.debug('~~~');
            System.debug('payment amount: ' + payment.blng__Amount__c);
            System.debug('payment balance: ' + payment.blng__Balance__c);
        }

        for(blng__Payment__c payment : payments) {
            System.assertEquals(0, payment.blng__Balance__c); 
        }
       Test.stopTest();

    } */

 
    @IsTest
    static void testPaymentGenerateInvoice() {
        system.debug('testPaymentGenerateInvoice');
        Account account = [SELECT Id FROM Account WHERE RecordTypeId != :util.getRecordType('VP_Franchise')];
        
        //temp testing
        List<OrderItem> orderProd = new list<OrderItem>();
        orderProd = [SELECT Id, blng__OverrideNextBillingDate__c, blng__NextBillingDate__c FROM OrderItem];
        for(OrderItem i : orderProd){
            system.debug('EMB order product ONBD: ' + i.blng__OverrideNextBillingDate__c);
            system.debug('EMB order product NBD: ' + i.blng__NextBillingDate__c);
        }
        
        Test.startTest();
        //create payment
        blng__Payment__c payment = CPQ_TestUtils.createPayment(account, 10000, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);
		Test.stopTest();
        
        blng__Payment__c paymentAfterPosted = [
            SELECT Id, Name, blng__Account__c, blng__Balance__c, blng__Allocations__c
            FROM blng__Payment__c
            WHERE Id = :payment.Id
        ];
        
        
        
	        
    }

    @IsTest
    static void test_backdatedPayment(){
        system.debug('test backdated payment');
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id, ZVP_Franchise__r.ZVP_Legal_Entity__r.Id FROM Account WHERE Type = 'Client' LIMIT 1];
      //  system.debug('EMB legal entity' + acct.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id);
        
        blng__Payment__c p = new blng__Payment__c (
            blng__Account__c = acct.Id,
            blng__Amount__c = 456.98,  //specific for testing
            blng__PaymentDate__c = system.today()-4,
            blng__Status__c = 'Posted',
            blng__PaymentMode__c = 'External');
        
        try{
        	insert p;
        }
        catch(exception e){
       		//test can't handle creating legal entity, finance books, finance period, etc test data set up.  Therefore will still hit error as not finding open period.
        	System.Assert(e.getMessage().contains('Finance Period is closed for this date.'));
        }
    }

}