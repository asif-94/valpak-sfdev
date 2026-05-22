@isTest
public class AllocationControllerTest {
    
    @testSetup
    static void setupTestData() {
        Test.startTest();
      // Creating test data using CPQ_TestUtils
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        testData.createQuoteData();
        Test.stopTest();
        Account fran = [SELECT Id, ZVP_Account_Control__c FROM Account WHERE Type = 'Franchise'][0];
        //create approvers and create userdefault
        Profile tstprofile = [SELECT Id FROM Profile WHERE Name='Standard User']; 
        User tempuser = new User(Alias = 'standt21', Email='newstandarduser@valpak.com.invalid', 
            EmailEncodingKey='UTF-8', LastName='newTesting12', LanguageLocaleKey='en_US', 
            LocaleSidKey='en_US', ProfileId = tstprofile.Id, 
            TimeZoneSidKey='America/Los_Angeles', UserName='newstandarduser132@testorg.com', IsActive = true);
		insert tempuser;

        // Manually creating and activating order data
        testData.manuallyCreateOrder();
        testData.activateOrder();
        testData.manuallyCreateInvoice();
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
   
    @isTest
    static void testGetFilterFieldOptions() {
        Test.startTest();
        Map<String, List<Map<String, String>>> result = AllocationController.getFilterFieldOptions();
        Test.stopTest();

        System.assert(result != null, 'Result should not be null');
        System.assert(result.containsKey('franchise'), 'Franchise filter options should be present');
        System.assert(result.containsKey('clientName'), 'Client name filter options should be present');
        System.assert(result.containsKey('assignedRep'), 'Assigned rep filter options should be present');
    }

    

    @isTest
    static void testUnallocateInvoices() {
        List<blng__Invoice__c> invoices = [SELECT Id,Name FROM blng__Invoice__c LIMIT 1];
        System.assert(!invoices.isEmpty(), 'Test invoices should exist');

        Test.startTest();
        AllocationController.unallocateInvoices(new List<Id>{invoices[0].Id}, invoices[0].Name, false);
        Test.stopTest();
    }

    @isTest
    static void testUnallocateInvoiceswithBillingRecord() {
        List<blng__Invoice__c> invoices = [SELECT Id,Name FROM blng__Invoice__c LIMIT 1];
        blng__Payment__c paymentRec =  [SELECT Id,Name FROM blng__Payment__c LIMIT 1];
        System.assert(!invoices.isEmpty(), 'Test invoices should exist');

        Test.startTest();
        AllocationController.unallocateInvoices(new List<Id>{invoices[0].Id}, paymentRec.Name, false);
        Test.stopTest();
    }
        

    @isTest
    static void testAllocateAllTransactions() {
        String jsonInput = '[{"accounts":[{"accountId":"0010V00002M9a71QAB","payments":[{"Id":"a3yPm000002Lx0kIAC","clientId":"0010V00002M9a71QAB","name":"P-604655","recordDate":"2025-02-27","impactAmount":-141.75,"balance":141.75,"total":141.75}],"credits":[],"debits":[],"invoices":[{"Id":"a3mPm000000P45FIAS","Name":"INV-174855","invoiceDate":"2025-01-16","allocatePayments":"141.75","allocateCredits":0,"allocateDebits":0,"clientId":"0010V00002M9a71QAB","totalAmount":283.5,"balance":283.5}]},{"accountId":"0010V00002NCzYAQA1","payments":[],"credits":[{"Id":"a3YPm000001Ef5xMAC","clientId":"0010V00002NCzYAQA1","name":"CN-238213","recordDate":"2025-01-28","impactAmount":-418.5,"balance":418.5,"total":418.5}],"debits":[],"invoices":[{"Id":"a3mPm000000Th2tIAC","Name":"INV-186406","invoiceDate":"2025-02-12","allocatePayments":0,"allocateCredits":"418.5","allocateDebits":0,"clientId":"0010V00002NCzYAQA1","totalAmount":4600,"balance":4600}]}]}]';
        Test.startTest();
        AllocationController.allocateAllTransactions(jsonInput, false);
        Test.stopTest();
    }
    
    @isTest
    static void testGetUnallocateFilteredInvoices() {
        List<String> franchiseIds = new List<String>();
        franchiseIds.add([SELECT Id FROM Account LIMIT 1].Id);
        user temp = [select Id from User limit 1];
        blng__Invoice__c invoice = [SELECT Id,Name ,blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__Payment__c paymentrec = [select Id,Name from blng__Payment__c limit 1];
        blng__creditNote__c creditRec = [select Id,Name from blng__creditNote__c limit 1];
        blng__DebitNote__c debitNoteRec = [select Id,Name from blng__DebitNote__c limit 1];
        Test.startTest();
        List<blng__Invoice__c> invoices1 = AllocationController.getUnallocateFilteredInvoices(
            franchiseIds, 'Rep1', temp.Id,invoice.Name , Date.today(), Date.today(), 'Standard');
        List<blng__Invoice__c> invoices2 = AllocationController.getUnallocateFilteredInvoices(
            franchiseIds, 'Rep1', temp.Id,paymentrec.Name , Date.today(), Date.today(), 'Standard');
        List<blng__Invoice__c> invoices3 = AllocationController.getUnallocateFilteredInvoices(
            franchiseIds, 'Rep1', temp.Id,creditRec.Name , Date.today(), Date.today(), 'Standard');
        List<blng__Invoice__c> invoices4 = AllocationController.getUnallocateFilteredInvoices(
            franchiseIds, 'Rep1', temp.Id,debitNoteRec.Name , Date.today(), Date.today(), 'Standard');
        Test.stopTest();
    }


 @isTest
    static void testgetPaymentDebitCreditAllTransactionss() {
        List<String> franchiseIds = new List<String>();
        franchiseIds.add([SELECT Id FROM Account LIMIT 1].Id);
        user temp = [select Id from User limit 1];
        blng__Payment__c paymentrec = [select Id,Name from blng__Payment__c limit 1];
 
        Test.startTest();
        AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',paymentrec.Name , Date.today(), Date.today(), 'Standard',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',paymentrec.Name , Date.today(), Date.today(), 'O&O CCO',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',paymentrec.Name , Date.today(), Date.today(), 'Nonowned CCO',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',paymentrec.Name , Date.today(), Date.today(), 'FAD',temp.Id,temp.Id,temp.Id);
        Test.stopTest();

       
    }
    
      @isTest
    static void testgetPaymentDebitCreditAllTransactions2() {
        List<String> franchiseIds = new List<String>();
        franchiseIds.add([SELECT Id FROM Account LIMIT 1].Id);
        user temp = [select Id from User limit 1];
         blng__creditNote__c creditRec = [select Id,Name from blng__creditNote__c limit 1];
        Test.startTest();
        AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',creditRec.Name , Date.today(), Date.today(), 'Standard',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',creditRec.Name , Date.today(), Date.today(), 'O&O CCO',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',creditRec.Name , Date.today(), Date.today(), 'Nonowned CCO',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',creditRec.Name , Date.today(), Date.today(), 'FAD',temp.Id,temp.Id,temp.Id);
        Test.stopTest();
       
    }
      @isTest
    static void testgetPaymentDebitCreditAllTransactions3() {
        List<String> franchiseIds = new List<String>();
        franchiseIds.add([SELECT Id FROM Account LIMIT 1].Id);
        user temp = [select Id from User limit 1];
         blng__DebitNote__c debitNoteRec = [select Id,Name from blng__DebitNote__c limit 1];
        Test.startTest();
        AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',debitNoteRec.Name , Date.today(), Date.today(), 'Standard',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',debitNoteRec.Name , Date.today(), Date.today(), 'O&O CCO',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',debitNoteRec.Name , Date.today(), Date.today(), 'Nonowned CCO',temp.Id,temp.Id,temp.Id);
         AllocationController.getPaymentDebitCreditAllTransactions(
        franchiseIds, 'Rep1', temp.Id,'1234',debitNoteRec.Name , Date.today(), Date.today(), 'FAD',temp.Id,temp.Id,temp.Id);
        Test.stopTest();
       
    }
    
     @isTest
    static void testgetRelatedInvoices() {
        List<String> franchiseIds = new List<String>();
        franchiseIds.add([SELECT Id FROM Account LIMIT 1].Id);
        user temp = [select Id from User limit 1];
        blng__Invoice__c invoice = [SELECT Id,Name ,blng__Account__c FROM blng__Invoice__c LIMIT 1];
        Test.startTest();
       AllocationController.getRelatedInvoices(
            franchiseIds,invoice.Name , Date.today(), Date.today(), 'Standard');
        Test.stopTest();

       
    }
    
   
}