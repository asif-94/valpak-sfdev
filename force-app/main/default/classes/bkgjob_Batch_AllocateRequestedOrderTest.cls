@IsTest 
public with sharing class bkgjob_Batch_AllocateRequestedOrderTest {
  //Updated test methods to increase the code coverage 
    @TestSetup
    static void setup() {
        Test.startTest();

        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');

        testClpData.account.ZVP_Billing_Document_Lines_Display__c = 'Summary';
        update testClpData.account;

        testClpData.createClipperQuoteData('On-Page');

        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();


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
        ccoAccount.ZVP_Skip_Auto_Allocation__c = true;
        ccoAccount.ZVP_Billing_Document_Lines_Display__c = 'Summary';
        ccoAccount.ZVP_NTA_Presentation_Type__c  = 'Show NTA Abbreviation';
        insert ccoAccount;
        System.debug('ccoAccount: ' + ccoAccount);

 
        testClpData.manuallyCreateOrder();
        List<OrderItem> orderItems = [select id,UnitPrice, Quantity, blng__TaxRule__c,
                blng__BillingAccount__c , Product2Id, blng__LegalEntity__c,
                blng__LegalEntityReference__c , blng__BillingRule__c
                    from Orderitem];
        for ( OrderItem oi: orderItems){
            oi.blng__BillingAccount__c = ccoAccount.id;
        }
        update orderItems;

        testClpData.activateOrder();

        // force contract creation
        testClpData.order.SBQQ__Contracted__c = false;
        update testClpData.order;
        testClpData.order.SBQQ__Contracted__c = true;
        update testClpData.order;

        /*
        //update billing account
        list<orderItem> opList = new list<orderItem>([
            SELECT Id, blng__BillingAccount__c
            FROM orderItem
        ]);
        for(orderitem oi : opList){
            oi.blng__BillingAccount__c = ccoAccount.Id;
        }
        update opList;
        */
        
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



        //create invoice
        //testClpData.manuallyCreateInvoice();
        blng__Invoice__c invoice = CPQ_TestUtils.createInvoice(ccoAccount);
        List<blng__InvoiceLine__c> invoiceLines = CPQ_TestUtils.createInvoiceLines(invoice, orderItems);

    }

    @IsTest
    static void test_newCredit() {
        
        ZVP_Inbound_Queue__c iq3 = new ZVP_Inbound_Queue__c();
        iq3.ZVP_Queue_Type__c = 'ClippSales';
        iq3.ZVP_Deal_Id__c = 123;
        iq3.ZVP_OPS_Id__c = null; 
        iq3.ZVP_Batch_Id__c = '456';
        iq3.ZVP_Transaction_ID__c = '789';
        iq3.ZVP_Purchase_DateTime__c = datetime.now();
        iq3.ZVP_Certificate_Quantity__c  = 2; 
        iq3.ZVP_Total_Price__c = 20.00;
        iq3.ZVP_Payment_Method_Type__c = 'Card';
        iq3.ZVP_Amount_Paid__c = 15.00; 
        iq3.ZVP_Transaction_Type__c = 'Payment';
        iq3.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq3.ZVP_Billing_Records_Status__c = 'SUCCESS';
        iq3.ZVP_Allocation_Status__c = 'NEW';
		insert iq3;


       // Database.executeBatch(new bkgjob_Batch_InboundClippSales());

        //post invoice
        blng__Invoice__c inv = [SELECT Id, blng__InvoiceStatus__c, blng__Account__c 
            FROM blng__Invoice__c LIMIT 1];

        account actInv = [select id, Name from Account where id = : inv.blng__Account__c][0];
        actInv.ZVP_Billing_Document_Lines_Display__c = 'Summary';
        actInv.ZVP_NTA_Presentation_Type__c  = 'Show NTA Abbreviation';
        update actInv;

        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;
        
        //get OP
        list<blng__InvoiceLine__c> invLines = [SELECT Id, blng__Invoice__r.blng__Account__c, blng__OrderProduct__c, blng__Balance__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c = :inv.Id AND blng__Balance__c > 0 ];
        //testing
        for(blng__InvoiceLine__c il : invLines){
            system.debug('cco test invLine: ' + il);
        }
        
        
        //create credit note - job is async so not always inserted in time so fake a record
        //create credit note as draft
        blng__CreditNote__c cn = new blng__CreditNote__c();
        cn.blng__Account__c = invLines[0].blng__Invoice__r.blng__Account__c;
        cn.ZVP_Amount__c = 10.00;
        cn.blng__CreditNoteDate__c = System.Today();          
        cn.ZVP_Credit_Adjustment_Type__c = 'LF Site Discount'; 
        cn.blng__Status__c = 'Draft';
        cn.ZVP_Requested_Allocate_Origin_Order_Prod__c = invLines[0].blng__OrderProduct__c;
        cn.blng__Notes__c = 'CCO certificate purchase';
        cn.ZVP_Source_Inbound_Queue__c = iq3.Id;
        insert cn;

        //post credit note
        blng__CreditNote__c cNote = [SELECT Id, blng__Status__c, blng__Balance__c, blng__TotalAmount__c FROM blng__CreditNote__c WHERE ZVP_Source_Inbound_Queue__c = :iq3.Id LIMIT 1];
        cNote.blng__Status__c = 'Posted';
        update cNote;

        //testing
        blng__CreditNoteLine__c cNoteUpdated = [SELECT Id, blng__CreditNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c, blng__CreditNote__r.blng__Account__c, blng__CreditNote__r.ZVP_Source_Inbound_Queue__c,
                blng__Balance__c, blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c, blng__Status__c, blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c,
                blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Payment_Method_Type__c
            FROM blng__CreditNoteLine__c 
            WHERE blng__CreditNote__c = :cNote.Id];
        
        system.debug('cnl blng__Balance__c: ' + cNoteUpdated.blng__Balance__c);
        system.debug('cnl inbound queue: ' + cNoteUpdated.blng__CreditNote__r.ZVP_Source_Inbound_Queue__c);
        system.debug('cnl account: ' + cNoteUpdated.blng__CreditNote__r.blng__Account__c);
        system.debug('cnl status: ' + cNoteUpdated.blng__Status__c);
        
        
        //call bkgjob
        Test.startTest();
        bkgjob_Batch_AllocateRequestedOrderProd target = new bkgjob_Batch_AllocateRequestedOrderProd();
        Database.executeBatch(target);
        Test.stopTest();

        
        //confirm balance changes
        blng__CreditNote__c cNoteUpdated2 = [SELECT Id, blng__Status__c, blng__Balance__c, blng__TotalAmount__c, blng__NetAllocations__c FROM blng__CreditNote__c WHERE Id = :cNote.Id];
        system.debug('update cn: ' + cNoteUpdated2);

    }


    @IsTest
    static void test_newDebit() {
        
        ZVP_Inbound_Queue__c iq3 = new ZVP_Inbound_Queue__c();
        iq3.ZVP_Queue_Type__c = 'ClippSales';
        iq3.ZVP_Deal_Id__c = 123;
        iq3.ZVP_OPS_Id__c = null; 
        iq3.ZVP_Batch_Id__c = '456';
        iq3.ZVP_Transaction_ID__c = '789';
        iq3.ZVP_Purchase_DateTime__c = datetime.now();
        iq3.ZVP_Certificate_Quantity__c  = 2; 
        iq3.ZVP_Total_Price__c = 20.00;
        iq3.ZVP_Payment_Method_Type__c = 'Card';
        iq3.ZVP_Amount_Paid__c = 15.00; 
        iq3.ZVP_Transaction_Type__c = 'Refund';
        iq3.ZVP_Certificate_Transaction_Status__c = 'NEW'; 
        iq3.ZVP_Billing_Records_Status__c = 'SUCCESS';
        iq3.ZVP_Allocation_Status__c = 'NEW';
		insert iq3;


       // Database.executeBatch(new bkgjob_Batch_InboundClippSales());

        //post invoice
        blng__Invoice__c inv = [SELECT Id, blng__InvoiceStatus__c, blng__Account__c 
            FROM blng__Invoice__c LIMIT 1];

        account actInv = [select id, Name from Account where id = : inv.blng__Account__c][0];
        actInv.ZVP_Billing_Document_Lines_Display__c = 'Summary';
        actInv.ZVP_NTA_Presentation_Type__c  = 'Show NTA Abbreviation';
        update actInv;

        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;
        
        //get OP
        list<blng__InvoiceLine__c> invLines = [SELECT Id, blng__Invoice__r.blng__Account__c, blng__OrderProduct__c, blng__Balance__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c = :inv.Id AND blng__Balance__c > 0 ];
        //testing
        for(blng__InvoiceLine__c il : invLines){
            system.debug('cco test invLine: ' + il);
        }
        
        
        //create credit note - job is async so not always inserted in time so fake a record
        //create credit note as draft
        blng__DebitNote__c dn = new blng__DebitNote__c();
        dn.blng__Account__c = invLines[0].blng__Invoice__r.blng__Account__c;
        dn.ZVP_Amount__c = 10.00;
        dn.blng__DebitNoteDate__c = System.Today();             
        dn.ZVP_Debit_Adjustment_Type__c = 'Reverse LF Site Discount'; 
        dn.blng__Status__c = 'Draft';
        dn.ZVP_Requested_Allocate_Origin_Order_Prod__c = invLines[0].blng__OrderProduct__c;
        dn.blng__Notes__c = 'CCO certificate refund';
        dn.ZVP_Source_Inbound_Queue__c = iq3.Id;
        insert dn;


        //testing
        blng__DebitNoteLine__c dNoteUpdated = [SELECT Id, blng__DebitNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c, blng__DebitNote__r.blng__Account__c, blng__DebitNote__r.ZVP_Source_Inbound_Queue__c,
        blng__DebitNote__r.blng__Balance__c, blng__AvailableBalance__c, blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c, blng__Status__c, blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c,
                blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Payment_Method_Type__c
            FROM blng__DebitNoteLine__c 
            WHERE blng__DebitNote__c = :dn.Id];
        
        system.debug('dnl blng__Balance__c: ' + dNoteUpdated.blng__AvailableBalance__c);
        system.debug('dnl inbound queue: ' + dNoteUpdated.blng__DebitNote__r.ZVP_Source_Inbound_Queue__c);
        system.debug('dnl account: ' + dNoteUpdated.blng__DebitNote__r.blng__Account__c);
        system.debug('dnl status: ' + dNoteUpdated.blng__Status__c);
        
        //post debit note
        blng__DebitNote__c dNote = [SELECT Id, blng__Status__c, blng__Balance__c, blng__TotalAmount__c FROM blng__DebitNote__c WHERE ZVP_Source_Inbound_Queue__c = :iq3.Id LIMIT 1];
        dNote.blng__Status__c = 'Posted';
        update dNote;
        
        //call bkgjob
        Test.startTest();
        bkgjob_Batch_AllocateRequestedOrderProd target = new bkgjob_Batch_AllocateRequestedOrderProd(); 
        Database.executeBatch(target);
        Test.stopTest();

        
        //confirm balance changes
        blng__DebitNote__c dNoteUpdated2 = [SELECT Id, blng__Status__c, blng__Balance__c, blng__TotalAmount__c FROM blng__DebitNote__c WHERE Id = :dNote.Id];
        system.debug('update dn: ' + dNoteUpdated2);

    }
    
@IsTest
static void test_payment_credit_debit_flow() {
    // Find an invoice & invoice lines created by TestSetup
    blng__Invoice__c inv = [
        SELECT Id, blng__InvoiceStatus__c, blng__Account__c, 
               blng__Account__r.ZVP_Billing_Document_Lines_Display__c
        FROM blng__Invoice__c 
        LIMIT 1
    ];

    // Ensure Account has required field for posting validation
    Account acc = [
        SELECT Id, ZVP_Billing_Document_Lines_Display__c, ZVP_NTA_Presentation_Type__c 
        FROM Account 
        WHERE Id = :inv.blng__Account__c
    ];
    acc.ZVP_Billing_Document_Lines_Display__c = 'Summary';
    acc.ZVP_NTA_Presentation_Type__c  = 'Show NTA Abbreviation';
    update acc;

    // Make sure invoice is posted
    inv.blng__InvoiceStatus__c = 'Posted';
    update inv;

    List<blng__InvoiceLine__c> invLines = [
        SELECT Id, blng__Invoice__r.blng__Account__c, blng__OrderProduct__c, blng__Balance__c
        FROM blng__InvoiceLine__c
        WHERE blng__Invoice__c = :inv.Id AND blng__Balance__c > 0
    ];
    System.assert(invLines.size() > 0, 'Expected invoice lines from setup');

    // Create one inbound queue normal (allocations allowed) and one FAD inbound queue (should be skipped but marked SUCCESS)
    ZVP_Inbound_Queue__c iqNormal = new ZVP_Inbound_Queue__c(
        ZVP_Queue_Type__c = 'ClippSales',
        ZVP_Deal_Id__c = 999,
        ZVP_Batch_Id__c = 'B1',
        ZVP_Transaction_ID__c = 'T-NORMAL',
        ZVP_Purchase_DateTime__c = Datetime.now(),
        ZVP_Certificate_Quantity__c = 1,
        ZVP_Total_Price__c = 10,
        ZVP_Payment_Method_Type__c = 'Card',
        ZVP_Amount_Paid__c = 10,
        ZVP_Transaction_Type__c = 'Payment',
        ZVP_Certificate_Transaction_Status__c = 'NEW',
        ZVP_Billing_Records_Status__c = 'SUCCESS',
        ZVP_Allocation_Status__c = 'NEW',
        ZVP_Revenue_Model__c = 'Standard'
    );
    insert iqNormal;

    ZVP_Inbound_Queue__c iqFad = new ZVP_Inbound_Queue__c(
        ZVP_Queue_Type__c = 'ClippSales',
        ZVP_Deal_Id__c = 1000,
        ZVP_Batch_Id__c = 'B2',
        ZVP_Transaction_ID__c = 'T-FAD',
        ZVP_Purchase_DateTime__c = Datetime.now(),
        ZVP_Certificate_Quantity__c = 1,
        ZVP_Total_Price__c = 5,
        ZVP_Payment_Method_Type__c = 'Card',
        ZVP_Amount_Paid__c = 5,
        ZVP_Transaction_Type__c = 'Payment',
        ZVP_Certificate_Transaction_Status__c = 'NEW',
        ZVP_Billing_Records_Status__c = 'SUCCESS',
        ZVP_Allocation_Status__c = 'NEW',
        ZVP_Revenue_Model__c = 'FAD'
    );
    insert iqFad;

    // Create Payments
    blng__Payment__c pay = new blng__Payment__c(
        blng__Account__c = inv.blng__Account__c,
        blng__Amount__c = 5.00,
        blng__Status__c = 'Posted',
        ZVP_Source_Inbound_Queue__c = iqNormal.Id,
        ZVP_Requested_Allocate_Origin_Order_Prod__c = invLines[0].blng__OrderProduct__c,
        blng__PaymentDate__c = Date.today()  // required for Flow
    );
    insert pay;

    blng__Payment__c payFad = new blng__Payment__c(
        blng__Account__c = inv.blng__Account__c,
        blng__Amount__c = 3.00,
        blng__Status__c = 'Posted',
        ZVP_Source_Inbound_Queue__c = iqFad.Id,
        ZVP_Requested_Allocate_Origin_Order_Prod__c = invLines[0].blng__OrderProduct__c,
        blng__PaymentDate__c = Date.today()  // required
    );
    insert payFad;

    // Create Credit Notes
    blng__CreditNote__c cnDraft = new blng__CreditNote__c(
        blng__Account__c = inv.blng__Account__c,
        ZVP_Amount__c = 4.00,
        blng__CreditNoteDate__c = Date.today(),
        ZVP_Credit_Adjustment_Type__c = 'LF Site Discount',
        blng__Status__c = 'Draft',
        ZVP_Requested_Allocate_Origin_Order_Prod__c = invLines[0].blng__OrderProduct__c,
        ZVP_Source_Inbound_Queue__c = iqNormal.Id
    );
    insert cnDraft;

    blng__CreditNote__c cnPosted = new blng__CreditNote__c(
        blng__Account__c = inv.blng__Account__c,
        ZVP_Amount__c = 2.00,
        blng__CreditNoteDate__c = Date.today(),
        ZVP_Credit_Adjustment_Type__c = 'LF Site Discount',
        blng__Status__c = 'Posted',
        ZVP_Requested_Allocate_Origin_Order_Prod__c = invLines[0].blng__OrderProduct__c,
        ZVP_Source_Inbound_Queue__c = iqNormal.Id
    );
    insert cnPosted;

    // --- Create Credit Note Lines ---

    // Draft CN Line (to test skipping)
    blng__CreditNoteLine__c cnLineDraft = new blng__CreditNoteLine__c(
        blng__CreditNote__c = cnDraft.Id,
        blng__TotalAmount__c = 4.00,
        blng__Subtotal__c = 4.00,             // REQUIRED
        //ZVP_Effective_Date__c = Date.today(), // REQUIRED
        //blng__Balance__c = 4.00,              // must be >0
        blng__Status__c = 'Draft'
    );
    insert cnLineDraft;

    // Posted CN Line (should be allocated)
    blng__CreditNoteLine__c cnLinePosted = new blng__CreditNoteLine__c(
        blng__CreditNote__c = cnPosted.Id,
        blng__TotalAmount__c = 2.00,
        blng__Subtotal__c = 2.00,             // REQUIRED
       // ZVP_Effective_Date__c = Date.today(), // REQUIRED
        blng__Status__c = 'Posted'
    );
    insert cnLinePosted;

    // Create Debit Note
    blng__DebitNote__c dn = new blng__DebitNote__c(
        blng__Account__c = inv.blng__Account__c,
        ZVP_Amount__c = 3.00,
        blng__DebitNoteDate__c = Date.today(),
        ZVP_Debit_Adjustment_Type__c = 'Reverse LF Site Discount',
        blng__Status__c = 'Draft',
        ZVP_Requested_Allocate_Origin_Order_Prod__c = invLines[0].blng__OrderProduct__c,
        ZVP_Source_Inbound_Queue__c = iqNormal.Id
    );
    insert dn;

    // Post the Debit Note
    dn.blng__Status__c = 'Posted';
    update dn;

    // Ensure at least one Debit Note Line exists
    blng__DebitNoteLine__c dnLine = new blng__DebitNoteLine__c(
        blng__DebitNote__c = dn.Id,
        blng__TotalAmount__c  = 3.00,
        blng__Subtotal__c = 3.00,             // REQUIRED
        ZVP_Effective_Date__c = Date.today(), // REQUIRED
        blng__Status__c = 'Posted'
    );
    insert dnLine;

    // Run the batch
    Test.startTest();
    Database.executeBatch(new bkgjob_Batch_AllocateRequestedOrderProd());
    Test.stopTest();

    // Assertions
    Integer payAllocCount = [SELECT COUNT() FROM blng__PaymentAllocationInvoiceLine__c WHERE blng__Payment__c = :pay.Id];
    Integer cnAllocCount = [SELECT COUNT() FROM blng__CreditNoteAllocation__c WHERE blng__CreditNoteLine__c IN (SELECT Id FROM blng__CreditNoteLine__c WHERE blng__CreditNote__c = :cnPosted.Id)];
    Integer dnAllocCount = [SELECT COUNT() FROM blng__DebitNoteAllocation__c WHERE blng__DebitNoteLine__c = :dnLine.Id];

    System.assert(payAllocCount > 0, 'Expected payment allocation(s) created');
    System.assert(cnAllocCount > 0, 'Expected posted credit allocations created');
    System.assert(dnAllocCount > 0, 'Expected debit allocation(s) created');

    // FAD inbound queue should be set to SUCCESS
    ZVP_Inbound_Queue__c iqFadUpdated = [SELECT ZVP_Allocation_Status__c FROM ZVP_Inbound_Queue__c WHERE Id = :iqFad.Id];
    System.assertEquals('SUCCESS', iqFadUpdated.ZVP_Allocation_Status__c, 'FAD inbound queue should be marked SUCCESS');

    // iqNormal should NOT be marked SUCCESS because of draft CN
    ZVP_Inbound_Queue__c iqNormalUpdated = [SELECT ZVP_Allocation_Status__c FROM ZVP_Inbound_Queue__c WHERE Id = :iqNormal.Id];
    System.assertNotEquals('SUCCESS', iqNormalUpdated.ZVP_Allocation_Status__c, 'Normal inbound queue with Draft CN should not be marked SUCCESS');
}

@IsTest
static void test_no_invoice_lines_exits_gracefully() {
    // Create an inbound queue but remove/ensure no posted invoice lines exist to hit the early return path
    // Temporarily create a queue for the query; since the TestSetup created invoice lines with balances,
    // Set their balances to zero to simulate no invoice lines available.
    List<blng__InvoiceLine__c> lines = [SELECT Id, blng__TotalAmount__c FROM blng__InvoiceLine__c LIMIT 50];
    for (blng__InvoiceLine__c il : lines) il.blng__TotalAmount__c = 0;
    update lines;

    ZVP_Inbound_Queue__c iq = new ZVP_Inbound_Queue__c(
        ZVP_Queue_Type__c = 'ClippSales',
        ZVP_Billing_Records_Status__c = 'SUCCESS',
        ZVP_Allocation_Status__c = 'NEW',
        ZVP_Purchase_DateTime__c = Datetime.now()
    );
    insert iq;

    // Run batch. It should exit early when no invoice lines with balance exist.
    Test.startTest();
    Database.executeBatch(new bkgjob_Batch_AllocateRequestedOrderProd());
    Test.stopTest();

    // restore balances for other tests 
    for (blng__InvoiceLine__c il : lines) il.blng__TotalAmount__c = 1;
    update lines;
}


}