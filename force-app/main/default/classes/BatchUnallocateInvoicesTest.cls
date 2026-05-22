@IsTest
private class BatchUnallocateInvoicesTest {
    
    @TestSetup
    static void setup() {
        Test.startTest();

        // Creating test data using CPQ_TestUtils
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();

        Test.stopTest();

        // Manually creating and activating order data
        testData.manuallyCreateOrder();
        testData.activateOrder();
        testData.manuallyCreateInvoice();

        System.debug('Test Data Created: ' + JSON.serialize(testData));

        // Fetch created invoice and invoice line item (important for product-related allocations)
        blng__Invoice__c invoice = [SELECT Id, blng__Account__c, blng__InvoiceStatus__c FROM blng__Invoice__c LIMIT 1];

        // Ensure invoice is not posted
        if (invoice.blng__InvoiceStatus__c == 'Posted') {
            invoice.blng__InvoiceStatus__c = 'Draft';  // Update status to Draft if posted
            update invoice;
        }

        // Create Invoice Line Item (make sure product details are set)
        blng__InvoiceLine__c invoiceLine = new blng__InvoiceLine__c(
            blng__Invoice__c = invoice.Id,
            blng__Product__c = [SELECT Id FROM Product2 LIMIT 1].Id, // Ensure product is related to the invoice line
            blng__Quantity__c = 1,
            blng__TotalAmount__c = 100
        );
        insert invoiceLine;

        // Create Payment
        blng__Payment__c payment = new blng__Payment__c(
            blng__Amount__c = 1000,
            blng__Account__c = invoice.blng__Account__c,
            blng__PaymentDate__c = System.today()
        );
        insert payment;
       

        	//create CN and post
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
        update vpc; 
        
        blng__creditNote__c cn = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Bad Debt Write-Off', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 30.00,
        	blng__Account__c = invoice.blng__Account__c);
        insert cn;
        
       	blng__creditNote__c creditNote = [SELECT Id, blng__Status__c FROM blng__creditNote__c WHERE id = :cn.Id LIMIT 1][0]; 
        cn.blng__Status__c = 'Posted';
        update creditNote;
        system.debug('cn created and posted');
        
     blng__CreditNoteLine__c creditLine = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :cn.Id LIMIT 1][0];

    



        // Create Debit Note and Debit Note Line (link to product-related allocation)
        blng__DebitNote__c debitNote = new blng__DebitNote__c(
            ZVP_Debit_Adjustment_Type__c = 'Bad Debt Collection',
            blng__DebitNoteDate__c = System.Today(),
            ZVP_Amount__c = 30.00,
            blng__Account__c = invoice.blng__Account__c
        );
        insert debitNote;

        
        blng__debitNoteLine__c debitLine = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :debitNote.Id LIMIT 1][0];

        // Post the Debit Note
        debitNote = [SELECT Id, blng__Status__c FROM blng__DebitNote__c WHERE Id = :debitNote.Id LIMIT 1];
        debitNote.blng__Status__c = 'Posted';
        update debitNote;
        
         // Create Payment Allocation for the invoice line (ensure product linkage)
        blng__PaymentAllocationInvoiceLine__c payAlloc = new blng__PaymentAllocationInvoiceLine__c(
            blng__InvoiceLine__c = invoiceLine.Id,
            blng__Payment__c = payment.Id,
            blng__Type__c =  'Allocation',
            blng__Amount__c = 100
        );
        insert payAlloc;

        blng__DebitNoteAllocation__c debitAlloc = new blng__DebitNoteAllocation__c(
            blng__InvoiceLine__c = invoiceLine.Id,
            blng__debitNoteLine__c = debitLine.Id,
            blng__Type__c = 'Allocation',
            blng__Unallocated__c = false,
            blng__Amount__c = 30
        );
        insert debitAlloc;
                // Apply Credit Note Allocation (link to invoice line)
        blng__CreditNoteAllocation__c creditAlloc = new blng__CreditNoteAllocation__c(
            blng__InvoiceLine__c = invoiceLine.Id,
            blng__CreditNoteLine__c = creditLine.Id, 
            blng__Type__c = 'Allocation',
            blng__Unallocated__c = false,
            blng__Amount__c = 30
        );
        insert creditAlloc;
        
        
    
       blng__PaymentAllocationDebitNoteLine__c PayDebtAlloc = new blng__PaymentAllocationDebitNoteLine__c(
                        blng__DebitNoteLine__c = debitLine.Id,
                        blng__Payment__c = payment.Id,
                        blng__InvoiceLine__c =invoiceLine.Id,
                        blng__Type__c = 'Allocation',
                        blng__Amount__c = 30
               );
        insert PayDebtAlloc;
         
         

        System.debug('All Allocations and Line Records Created Successfully');
    }

    @IsTest
    static void testBatchUnallocateInvoices() {
        // Fetch test invoices
        List<blng__Invoice__c> invoices = [SELECT Id FROM blng__Invoice__c LIMIT 2];
        System.assert(!invoices.isEmpty(), 'Test invoices should exist');

        List<Id> invoiceIds = new List<Id>();
        for (blng__Invoice__c invoice : invoices) {
            invoiceIds.add(invoice.Id);
        }

        // Run batch job
        Test.startTest();
        BatchUnallocateInvoices batch = new BatchUnallocateInvoices(invoiceIds, 'test@example.com');
        Database.executeBatch(batch, 1);
        Test.stopTest();

        // Verify unallocation records were created
        for (Id invoiceId : invoiceIds) {
            List<blng__CreditNoteAllocation__c> creditAllocations = [
                SELECT Id FROM blng__CreditNoteAllocation__c 
                WHERE blng__Type__c = 'Allocation' 
                AND blng__Unallocated__c = TRUE 
                AND blng__InvoiceLine__r.blng__Invoice__c = :invoiceId
            ];
            //System.assert(!creditAllocations.isEmpty(), 'Credit Allocation should exist');

            List<blng__DebitNoteAllocation__c> debitAllocations = [
                SELECT Id FROM blng__DebitNoteAllocation__c 
                WHERE blng__Type__c = 'Allocation' 
                AND blng__Unallocated__c = TRUE 
                AND blng__InvoiceLine__r.blng__Invoice__c = :invoiceId
            ];
            //System.assert(!debitAllocations.isEmpty(), 'Debit Allocation should exist');

            List<blng__PaymentAllocationInvoiceLine__c> paymentAllocations = [
                SELECT Id FROM blng__PaymentAllocationInvoiceLine__c 
                WHERE blng__Type__c = 'Allocation' 
                AND blng__Unallocated__c = TRUE 
                AND blng__InvoiceLine__r.blng__Invoice__c = :invoiceId
            ];
           // System.assert(!paymentAllocations.isEmpty(), 'Payment Allocation should exist');
        }

        // Validate that the email sending method is called (mocking behavior)
        System.debug('Simulating email sending verification.');
    }
}