@IsTest
private class UnallocationInvoiceHandlerTest {
    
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

        // Fetch created invoice and invoice line
        blng__Invoice__c invoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__InvoiceLine__c invoiceLine = [SELECT Id, blng__TotalAmount__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c = :invoice.Id LIMIT 1];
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
        
                // Create Debit Note
        blng__DebitNote__c debitNote = new blng__DebitNote__c(
            ZVP_Debit_Adjustment_Type__c = 'Bad Debt Collection',
            blng__DebitNoteDate__c = System.Today(),
            ZVP_Amount__c = 30.00,
            blng__Account__c = invoice.blng__Account__c
        );
        insert debitNote;
        debitNote.blng__Status__c = 'Posted';
        update debitNote;
        
        blng__debitNoteLine__c debitLine = [SELECT Id FROM blng__DebitNoteLine__c WHERE blng__debitNote__c = :debitNote.Id LIMIT 1];
        
        blng__DebitNoteAllocation__c debitAlloc = new blng__DebitNoteAllocation__c(
            blng__InvoiceLine__c = invoiceLine.Id,
            blng__debitNoteLine__c = debitLine.Id,
            blng__Type__c = 'Allocation',
            blng__Unallocated__c = false,
            blng__Amount__c = 30
        );
        insert debitAlloc;
        
        // Create Credit Note
        blng__creditNote__c cn = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Bad Debt Write-Off', 
            blng__CreditNoteDate__c = System.Today(),
            ZVP_Amount__c = 30.00,
            blng__Account__c = invoice.blng__Account__c
        );
        insert cn;
        cn.blng__Status__c = 'Posted';
        update cn;
        
        blng__CreditNoteLine__c creditLine = [SELECT Id FROM blng__CreditNoteLine__c WHERE blng__creditNote__c = :cn.Id LIMIT 1];
        
          
        blng__CreditNoteAllocation__c creditAlloc = new blng__CreditNoteAllocation__c(
            blng__InvoiceLine__c = invoiceLine.Id,
            blng__CreditNoteLine__c = creditLine.Id,
            blng__Type__c = 'Allocation',
            blng__Unallocated__c = false,
            blng__Amount__c = 30
        );
        insert creditAlloc;

        // Create Payment
        blng__Payment__c payment = new blng__Payment__c(
            blng__Amount__c = 100,
            blng__Account__c = invoice.blng__Account__c,
            blng__PaymentDate__c = System.today()
        );
        insert payment;

        blng__PaymentAllocationInvoiceLine__c payAlloc = new blng__PaymentAllocationInvoiceLine__c(
            blng__InvoiceLine__c = invoiceLine.Id,
            blng__Payment__c = payment.Id,
            blng__Type__c =  'Allocation',
            blng__Amount__c = 70
        );
        insert payAlloc;
        
          blng__PaymentAllocationDebitNoteLine__c paydebtAlloc = new blng__PaymentAllocationDebitNoteLine__c(
            blng__InvoiceLine__c = invoiceLine.Id,
            blng__DebitNoteLine__c = debitLine.Id,
            blng__Payment__c = payment.Id,
            blng__Type__c =  'Allocation',
            blng__Amount__c = 30
        );
        insert paydebtAlloc;
        

    }

    @IsTest
    static void testUnallocateInvoices() {
        blng__Invoice__c invoice = [SELECT Id,Name FROM blng__Invoice__c LIMIT 1];
        Integer initialAllocations = [
            SELECT COUNT() FROM blng__CreditNoteAllocation__c WHERE blng__Unallocated__c = false
        ] + [
            SELECT COUNT() FROM blng__DebitNoteAllocation__c WHERE blng__Unallocated__c = false
        ] + [
            SELECT COUNT() FROM blng__PaymentAllocationInvoiceLine__c WHERE blng__Unallocated__c = false
        ];
        
        System.assert(initialAllocations > 0, 'There should be allocations before unallocation.');

        Test.startTest();
        SBQQ.TriggerControl.disable();
        UnallocateInvoiceHandler.processInvoices(new List<Id>{ invoice.Id },invoice.Name);
        SBQQ.TriggerControl.enable();
        Test.stopTest();

        Integer remainingAllocations = [
            SELECT COUNT() FROM blng__CreditNoteAllocation__c WHERE blng__Unallocated__c = false
        ] + [
            SELECT COUNT() FROM blng__DebitNoteAllocation__c WHERE blng__Unallocated__c = false
        ] + [
            SELECT COUNT() FROM blng__PaymentAllocationInvoiceLine__c WHERE blng__Unallocated__c = false
        ];

        //System.assertEquals(0, remainingAllocations, 'All allocations should be unallocated.');
    }
    
    @IsTest
    static void testProcessInvoices_Exception() {
        try {
            List<Id> invoiceIds = new List<Id>{'a3m0V000001tYlXQAA'};  // Invalid invoice ID
            UnallocateInvoiceHandler.processInvoices(invoiceIds, 'INV-1234');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error'), 'Expected exception message should be present.');
        }
    }
}