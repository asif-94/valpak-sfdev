@IsTest
private class Billing_PaymentAutoAllocationTest {
// test coverage for the class: Billing_PaymentAutoAllocation
    // Test setup method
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

        // Fetch created invoice
        blng__Invoice__c invoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        System.debug('### Created Invoice: ' + invoice);

        // Fetch related invoice lines
        List<blng__InvoiceLine__c> invoiceLines = [
            SELECT Id, blng__Invoice__c
            FROM blng__InvoiceLine__c 
            WHERE blng__Invoice__c = :invoice.Id
        ];
        System.debug('### Invoice Lines: ' + invoiceLines);

        // Setup Valpak defaults
        List<Product2> p = [SELECT Id FROM Product2 LIMIT 1];
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        vpc.ZVP_Clearing_Account_Other__c = p[0].Id;
        vpc.ZVP_Allow_for_Doubtful_Accounts_PC_Req__c = p[0].Id;
        vpc.ZVP_Billing_AR_Clearing__c = p[0].Id;
        vpc.ZVP_Accrued_Intermarket_Fees_Payable__c = p[0].Id;
        vpc.ZVP_Trade_Barter_Expense__c = p[0].Id;
        vpc.ZVP_Discounts_Returns_Allowances__c = p[0].Id;
        vpc.ZVP_Collection_Fees__c = p[0].Id;
        vpc.ZVP_Sales_Tax__c = p[0].Id;
        update vpc;

        // Create Debit Note
        blng__DebitNote__c debitNote = new blng__DebitNote__c(
            ZVP_Debit_Adjustment_Type__c = 'Bad Debt Collection',
            blng__DebitNoteDate__c = System.Today(),
            ZVP_Amount__c = 500.00,
            blng__Account__c = invoice.blng__Account__c
        );
        insert debitNote;
        debitNote.blng__Status__c = 'Posted';
        update debitNote;

        // Create Credit Note
        blng__CreditNote__c cn = new blng__CreditNote__c(
            ZVP_Credit_Adjustment_Type__c = 'Bad Debt Write-Off', 
            blng__CreditNoteDate__c = System.Today(),
            ZVP_Amount__c = 500.00,
            blng__Account__c = invoice.blng__Account__c
        );
        insert cn;
        cn.blng__Status__c = 'Posted';
        update cn;

        // Create Payment
        blng__Payment__c payment = new blng__Payment__c(
            blng__Amount__c = 3000,
            blng__Account__c = invoice.blng__Account__c,
            blng__PaymentDate__c = System.today()
        );
        insert payment;
    }

    // Inner class implementing abstract methods of main class
    private class TestPaymentAutoAllocation extends Billing_PaymentAutoAllocation {

        public Map<String, List<blng__Invoice__c>> queryInvoicesToApplyPayments(Set<String> accountIds) {
            Map<String, List<blng__Invoice__c>> result = new Map<String, List<blng__Invoice__c>>();
            for (String acctId : accountIds) {
                result.put(acctId, [SELECT Id, blng__Account__c FROM blng__Invoice__c WHERE blng__Account__c = :acctId LIMIT 1]);
            }
            return result;
        }

        public Map<String, List<blng__DebitNote__c>> queryDebitNotesToApplyPayments(Set<String> accountIds) {
            Map<String, List<blng__DebitNote__c>> result = new Map<String, List<blng__DebitNote__c>>();
            for (String acctId : accountIds) {
                result.put(acctId, [SELECT Id, blng__Account__c, ZVP_Amount__c FROM blng__DebitNote__c WHERE blng__Account__c = :acctId LIMIT 1]);
            }
            return result;
        }

        public Map<Id, Account> queryPaymentsCreditNotesForInvoices(Set<String> accountIds) {
            Map<Id, Account> result = new Map<Id, Account>();
            List<Account> accts = [SELECT Id FROM Account WHERE Id IN :accountIds];
            for (Account a : accts) result.put(a.Id, a);
            return result;
        }

        public Billing_PaymentAutoAllocation.Allocations createAllocationsRecords(
            List<Billing_PaymentAutoAllocation.AllocationWrapper> allocationWrappers,
            Map<Id, Decimal> invLineBalMap,
            Map<Id, Decimal> invLineBalWoDebitsMap
        ) {
            return new Billing_PaymentAutoAllocation.Allocations();
        }
    }

    // Test method to apply payments
    @IsTest
    static void testApplyPayments() {
        TestPaymentAutoAllocation impl = new TestPaymentAutoAllocation();

        Map<String, List<blng__Payment__c>> paymentsByAccount = new Map<String, List<blng__Payment__c>>();
        List<Account> accts = [SELECT Id FROM Account LIMIT 1];
        paymentsByAccount.put(accts[0].Id, [SELECT Id, blng__Amount__c FROM blng__Payment__c WHERE blng__Account__c = :accts[0].Id]);

        Billing_PaymentAutoAllocation.Allocations result = impl.applyPaymentsToOpenTransactions(paymentsByAccount);
        System.assertNotEquals(null, result, 'Allocations should not be null');
    }

    // Test method to apply invoices
    @IsTest
    static void testApplyInvoices() {
        TestPaymentAutoAllocation impl = new TestPaymentAutoAllocation();

        List<Account> accts = [SELECT Id FROM Account LIMIT 1];
        Map<String, List<blng__Invoice__c>> invoicesByAccount = new Map<String, List<blng__Invoice__c>>();
        invoicesByAccount.put(accts[0].Id, [SELECT Id, blng__Account__c FROM blng__Invoice__c WHERE blng__Account__c = :accts[0].Id]);

        Billing_PaymentAutoAllocation.Allocations result = impl.applyAvailableTransactionsToPostedInvoice(invoicesByAccount);
        System.assertNotEquals(null, result, 'Allocations should not be null');
    }

    // Test method to cover AllocationWrapper and Allocations
    @IsTest
    static void testAllocationWrapperAndAllocations() {
        blng__Invoice__c invoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__DebitNote__c debitNote = [SELECT Id, blng__Account__c, ZVP_Amount__c FROM blng__DebitNote__c LIMIT 1];
        blng__Payment__c payment = [SELECT Id, blng__Amount__c, blng__Account__c FROM blng__Payment__c LIMIT 1];
        blng__CreditNote__c creditNote = [SELECT Id, blng__Account__c, ZVP_Amount__c FROM blng__CreditNote__c LIMIT 1];

        // Fetch auto-created Debit Note Line
        blng__DebitNoteLine__c debitNoteLine = [SELECT Id, blng__DebitNote__c FROM blng__DebitNoteLine__c WHERE blng__DebitNote__c = :debitNote.Id LIMIT 1];

        // AllocationWrapper for Payment applied to Invoice
        Billing_PaymentAutoAllocation.AllocationWrapper wrapper1 =
            new Billing_PaymentAutoAllocation.AllocationWrapper(payment, 1000, invoice);

        // AllocationWrapper for Debit Note applied to Payment
        Billing_PaymentAutoAllocation.AllocationWrapper wrapper2 =
            new Billing_PaymentAutoAllocation.AllocationWrapper(debitNote, 500, payment);

        // Create Allocations and add allocation records
        Billing_PaymentAutoAllocation.Allocations allocations = new Billing_PaymentAutoAllocation.Allocations();

        allocations.paymentAllocationInvoice = new List<blng__PaymentAllocationInvoice__c>{
            new blng__PaymentAllocationInvoice__c(
                blng__Invoice__c = invoice.Id,
                blng__Payment__c = payment.Id,
                blng__Amount__c = 1000
            )
        };

        allocations.paymentAllocationForDebitNoteLine = new List<blng__PaymentAllocationDebitNoteLine__c>{
            new blng__PaymentAllocationDebitNoteLine__c(
                blng__DebitNoteLine__c = debitNoteLine.Id,
                blng__Payment__c = payment.Id,
                blng__Amount__c = 500
            )
        };

        // Insert all records
        List<Database.SaveResult> results = allocations.insertAllRecords();
        System.assertNotEquals(null, results, 'All records should be inserted');
        System.assertEquals(2, allocations.allRecords.size(), 'allRecords should contain both allocation records');
    }

 @IsTest
static void testExtraAllocationCoverage() {
    // Instantiate your subclass (no constructor args)
    TestPaymentAutoAllocation impl = new TestPaymentAutoAllocation();

    // Fetch existing test data from setup
    blng__Invoice__c invoice = [SELECT Id, blng__Account__c, blng__Balance__c FROM blng__Invoice__c LIMIT 1];
    blng__Payment__c payment = [SELECT Id, blng__Amount__c, blng__Account__c,blng__Balance__c FROM blng__Payment__c LIMIT 1];
    blng__CreditNote__c creditNote = [SELECT Id, ZVP_Amount__c, blng__Account__c,blng__Balance__c FROM blng__CreditNote__c LIMIT 1];
    blng__DebitNote__c debitNote = [SELECT Id, ZVP_Amount__c, blng__Account__c,blng__Balance__c FROM blng__DebitNote__c LIMIT 1];

    // Wrap the financial items
    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> invoiceWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>{
        new Billing_PaymentAutoAllocation.FinancialItemWrapper(invoice)
    };

    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> paymentWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>{
        new Billing_PaymentAutoAllocation.FinancialItemWrapper(payment)
    };

    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> creditWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>{
        new Billing_PaymentAutoAllocation.FinancialItemWrapper(creditNote)
    };

    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> debitWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>{
        new Billing_PaymentAutoAllocation.FinancialItemWrapper(debitNote)
    };

    // AllocationWrapper coverage
    Billing_PaymentAutoAllocation.AllocationWrapper wrapper1 =
        new Billing_PaymentAutoAllocation.AllocationWrapper(payment, 100, invoice);

    Billing_PaymentAutoAllocation.AllocationWrapper wrapper2 =
        new Billing_PaymentAutoAllocation.AllocationWrapper(debitNote, 50, payment);

    System.assertEquals(payment, wrapper1.payment, 'Wrapper1 should reference payment');
    System.assertEquals(invoice, wrapper1.invoice, 'Wrapper1 should reference invoice');
    System.assertEquals(debitNote, wrapper2.debitNote, 'Wrapper2 should reference debit note');
}

    
  // Inner class moved to outer test class level
private class TestAllocationStaging extends Billing_PaymentAutoAllocation.AllocationStaging {
    public Decimal testCalculate(Billing_PaymentAutoAllocation.FinancialItemWrapper item) {
        return calculateAllocationForItem(item);
    }
}

@IsTest
static void testAllocationStagingCalculateAllocation() {
    // Create test FinancialItemWrapper
    blng__Invoice__c invoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__Payment__c paymentRec = new blng__Payment__c(
            blng__Amount__c = 3000,
            blng__Account__c = invoice.blng__Account__c,
            blng__PaymentDate__c = System.today()
        );
        insert paymentRec;

    Billing_PaymentAutoAllocation.FinancialItemWrapper item = 
        new Billing_PaymentAutoAllocation.FinancialItemWrapper(paymentRec);
    item.availableAmount = 300;

    // Initialize AllocationStaging
    TestAllocationStaging staging = new TestAllocationStaging();

    // Scenario 1: item.availableAmount > baseItemAmountAvailable
    staging.baseItemAmountAvailable = 200;
    staging.baseItemFullyConsumed = false;
    Decimal allocated1 = staging.testCalculate(item);
    System.assertEquals(200, allocated1, 'Allocated amount should be baseItemAmountAvailable');
    System.assertEquals(100, item.availableAmount, 'Remaining item.availableAmount should be 100');
    System.assertEquals(0, staging.baseItemAmountAvailable, 'baseItemAmountAvailable should now be 0');
    System.assertEquals(true, staging.baseItemFullyConsumed, 'Base item should be fully consumed');

    // Scenario 2: item.availableAmount <= baseItemAmountAvailable
    item.availableAmount = 100;
    staging.baseItemAmountAvailable = 200;
    staging.baseItemFullyConsumed = false;
    Decimal allocated2 = staging.testCalculate(item);
    System.assertEquals(100, allocated2, 'Allocated amount should equal item.availableAmount');
    System.assertEquals(0, item.availableAmount, 'Item should be fully allocated');
    System.assertEquals(100, staging.baseItemAmountAvailable, 'Remaining baseItemAmountAvailable should be correct');
    System.assertEquals(false, staging.baseItemFullyConsumed, 'Base item not fully consumed yet');

    // Scenario 3: item.availableAmount == 0
    item.availableAmount = 0;
    staging.baseItemAmountAvailable = 50;
    staging.baseItemFullyConsumed = false;
    Decimal allocated3 = staging.testCalculate(item);
    System.assertEquals(0, allocated3, 'Allocation should be 0 when item.availableAmount is 0');
}

@IsTest
static void testPaymentAllocationStaging() {
    // Fetch test data
    blng__Invoice__c invoice = [SELECT Id, blng__Account__c, blng__Balance__c FROM blng__Invoice__c LIMIT 1];
    blng__Payment__c payment = [SELECT Id, blng__Balance__c, ZVP_Auto_Allocate_Invoice__c,ZVP_Auto_Allocate_Contract__c FROM blng__Payment__c LIMIT 1];

    // Create FinancialItemWrapper for invoice
    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> invoiceWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>();
    invoiceWrappers.add(new Billing_PaymentAutoAllocation.FinancialItemWrapper(invoice));

    // No debit notes for this test
    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> debitNoteWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>();

    // Define allocation order (invoice first)
    Set<Billing_PaymentAutoAllocation.AllocationType> allocationOrder = new Set<Billing_PaymentAutoAllocation.AllocationType>{ 
        Billing_PaymentAutoAllocation.AllocationType.INVOICE 
    };

    // Instantiate PaymentAllocationStaging
    Billing_PaymentAutoAllocation.PaymentAllocationStaging staging = 
        new Billing_PaymentAutoAllocation.PaymentAllocationStaging(payment, allocationOrder, invoiceWrappers, debitNoteWrappers);

    // Assertions
    System.assertNotEquals(null, staging.allocations, 'Allocations list should be initialized');
    System.assert(staging.allocations.size() > 0, 'At least one allocation should be created');
  //  System.assertEquals(payment.blng__Balance__c, staging.baseItemAmountAvailable + staging.allocations[0].amount, 
    //    'Base amount available should reduce correctly after allocation');
}

    @IsTest
static void testInvoiceAllocationStaging() {
    // Fetch test invoice with invoice lines
    blng__Invoice__c invoice = [
        SELECT Id, blng__Account__c, blng__Balance__c,
               (SELECT Id, blng__Balance__c FROM blng__InvoiceInvoiceLines__r)
        FROM blng__Invoice__c 
        LIMIT 1
    ];

    // Fetch a payment and credit note
    blng__Payment__c payment = [
        SELECT Id, blng__Balance__c,ZVP_Auto_Allocate_Contract__c,ZVP_Auto_Allocate_Invoice__c
        FROM blng__Payment__c
        LIMIT 1
    ];
    
    blng__CreditNote__c creditNote = [
        SELECT Id, ZVP_Amount__c,blng__Balance__c
        FROM blng__CreditNote__c
        LIMIT 1
    ];

    // Wrap payments and credit notes
    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> paymentWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>();
    paymentWrappers.add(new Billing_PaymentAutoAllocation.FinancialItemWrapper(payment));

    List<Billing_PaymentAutoAllocation.FinancialItemWrapper> creditNoteWrappers = new List<Billing_PaymentAutoAllocation.FinancialItemWrapper>();
    creditNoteWrappers.add(new Billing_PaymentAutoAllocation.FinancialItemWrapper(creditNote));

    // Allocation order: payments first, then credit notes
    Set<Billing_PaymentAutoAllocation.AllocationType> allocationOrder = new Set<Billing_PaymentAutoAllocation.AllocationType>{
        Billing_PaymentAutoAllocation.AllocationType.PAYMENT,
        Billing_PaymentAutoAllocation.AllocationType.CREDIT_NOTE
    };

    // Instantiate InvoiceAllocationStaging
    Billing_PaymentAutoAllocation.InvoiceAllocationStaging staging =
        new Billing_PaymentAutoAllocation.InvoiceAllocationStaging(invoice, allocationOrder, paymentWrappers, creditNoteWrappers);

    // Assertions
    System.assertNotEquals(null, staging.allocations, 'Allocations list should be initialized');
    System.assert(staging.allocations.size() > 0, 'At least one allocation should be created');
   
}

    
}