@IsTest
private class sfRest_PaymentDeferralInterface_Test {
    @TestSetup
    static void setup() {
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        // Get the Jobs and Update Mail date
        List<ZVP_Job__c> lstJob  = [select id , zvp_maildate__c from ZVP_Job__c ];
        for ( ZVP_Job__c j: lstJob){
            j.zvp_maildate__c = system.today().addDays(30);
        }
        update lstJob;

        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();

        testData.manuallyCreateInvoice();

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

        System.debug('testData: ' + JSON.serialize(testData));

    }
    public static testMethod void test1(){

        Test.startTest();


        blng__Invoice__c inv = [select id , blng__Account__c, blng__InvoiceStatus__c
                    from blng__Invoice__c where blng__Subtotal__c <> 0 limit 1];
        system.debug('Inv :' + inv);
        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;

        blng__InvoiceLine__c il = [select id, blng__Product__c, blng__InvoiceLineStatus__c,
                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c
                from blng__InvoiceLine__c where
                blng__Invoice__c = :inv.id and   blng__Subtotal__c <> 0
            and blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null
            limit 1];
        system.debug('Inv Line:' + il);

        blng__Payment__c pay = new blng__Payment__c();
        pay.blng__Amount__c = 1000;
        pay.blng__Account__c = inv.blng__Account__c;
        pay.blng__PaymentDate__c = system.today();
        insert pay;

        blng__PaymentAllocationInvoiceLine__c payinalloc = new blng__PaymentAllocationInvoiceLine__c();
        payinalloc.blng__InvoiceLine__c = il.id;
        payinalloc.blng__Payment__c = pay.id;
        payinalloc.blng__Amount__c = 100;
        insert payinalloc;





                Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c cn = new blng__creditNote__c (
                ZVP_Credit_Adjustment_Type__c = 'Add Payment',
                blng__CreditNoteDate__c = System.Today(),
                ZVP_Amount__c = 5.00,
                blng__Account__c = acct.Id);
        insert cn;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c
        WHERE blng__creditNote__c = :cn.Id ];



       // blng__CreditNoteLine__c cnl = [Select Id from blng__CreditNoteLine__c limit 1];

        blng__CreditNoteAllocation__c cralloc = new blng__CreditNoteAllocation__c();
        cralloc.blng__InvoiceLine__c = il.id;
        cralloc.blng__CreditNoteLine__c = creditNoteLines[0].id;
        cralloc.blng__Amount__c = 100;
        insert cralloc;


// Debit Note Allocations
        blng__DebitNote__c dn = new blng__DebitNote__c (
                ZVP_Debit_Adjustment_Type__c = 'NSF Remove Payment',
                blng__DebitNoteDate__c = System.Today(),
                ZVP_Amount__c = 5.00,
                blng__Account__c = acct.Id);
        insert dn;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__DebitNoteLine__c
        WHERE blng__debitNote__c = :dn.Id ];




        blng__DebitNoteAllocation__c dballoc = new blng__DebitNoteAllocation__c();
        dballoc.blng__InvoiceLine__c = il.id;
        dballoc.blng__debitNoteLine__c = debitNoteLines[0].id;
        dballoc.blng__Amount__c = 100;
        insert dballoc;



        blng__PaymentAllocationDebitNoteLine__c paydballoc = new blng__PaymentAllocationDebitNoteLine__c();
        paydballoc.blng__Payment__c = pay.id;
        paydballoc.blng__InvoiceLine__c = il.id;
        paydballoc.blng__debitNoteLine__c = debitNoteLines[0].id;
        paydballoc.blng__Amount__c = 100;
        paydballoc.blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION;
        //paydballoc.blng__DebitNoteAllocationId__c = dn.Id;
        paydballoc.blng__Notes__c = 'Test Case 1';

        insert paydballoc;

        blng__FinanceBook__c finBook = new blng__FinanceBook__c(
            	Name = 'Accounting Test Finance Book',
                blng__PeriodType__c = 'Accounting',
                blng__FinancePeriodDuration__c = 'Custom',
                blng__Active__c = True
            );
            insert finBook;
        

        Account clnt = [select Id, Name, ZVP_Franchise__r.ZVP_Legal_Entity__c 
            from Account where id = :inv.blng__Account__c];
        blng__FinancePeriod__c  fp = new blng__FinancePeriod__c ();
        fp.name = 'Tets Fp Accounting yyy-mm';
        fp.blng__PeriodStatus__c = 'Open';
        fp.blng__PeriodStartDate__c = system.today();
        fp.blng__PeriodEndDate__c = system.today().addMonths(1);
        fp.blng__LegalEntity__c = clnt.ZVP_Franchise__r.ZVP_Legal_Entity__c;
        fp.blng__FinanceBook__c =  finBook.id;
        insert fp;

        List<sfRest_PaymentDeferralInterfaceService.PaymentDeferral> result2 =
        sfRest_PaymentDeferralInterfaceService.GetPaymentDeferral(fp.id);

        for ( blng__PaymentAllocationInvoiceLine__c r: [select Id ,Name,ZVP_Allocation_Date__c,    blng__Amount__c, CreatedDate ,blng__Type__c,
        blng__InvoiceLine__r.CreatedDate,blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__c, blng__InvoiceLine__r.name, blng__InvoiceLine__r.blng__Subtotal__c,
        blng__InvoiceLine__r.blng__Invoice__r.blng__DueDate__c, blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c,
        blng__InvoiceLine__r.blng__Invoice__r.Name,blng__InvoiceLine__r.ZVP_Product_Code__c, 
        blng__Payment__c,blng__Payment__r.CreatedDate,
        blng__Payment__r.blng__PaymentDate__c,  blng__Payment__r.Name, blng__Payment__r.blng__Amount__c,
        blng__Payment__r.blng__RefundsAllocations__c, blng__Payment__r.blng__RefundsUnallocations__c,
        blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
        blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber,
        blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.Name,
        blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.name
    from blng__PaymentAllocationInvoiceLine__c]){
        sfRest_PaymentDeferralInterfaceService.PaymentDeferral pd = 
            sfRest_PaymentDeferralInterfaceService.prepare_payinvline(r, fp);
    }

    for( blng__CreditNoteAllocation__c cdna: [select Id ,Name,    blng__Amount__c, CreatedDate , blng__Type__c,ZVP_Allocation_Date__c,
    blng__InvoiceLine__r.CreatedDate,blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__c, blng__InvoiceLine__r.name, blng__InvoiceLine__r.blng__Subtotal__c,
    blng__InvoiceLine__r.blng__Invoice__r.blng__DueDate__c, blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c,
    blng__InvoiceLine__r.blng__Invoice__r.Name,
    blng__CreditNoteLine__r.Name, 
    blng__CreditNoteLine__r.CreatedDate,  
    blng__CreditNoteLine__r.blng__CreditNote__r.Name, 
    blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c,
    blng__CreditNoteLine__r.blng__TotalAmount__c,
    blng__CreditNoteLine__r.blng__CreditNoteLineDate__c,
    blng__InvoiceLine__r.ZVP_Product_Code__c,
    blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
    blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber,
    blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.Name,
    blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.name,
    blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
    blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c
    from blng__CreditNoteAllocation__c]){
        sfRest_PaymentDeferralInterfaceService.PaymentDeferral pd2 = 
        sfRest_PaymentDeferralInterfaceService.prepare_cnainvline(cdna, fp);
    }

    for ( blng__PaymentAllocationDebitNoteLine__c pdna: [select Id ,Name,    blng__Amount__c, CreatedDate , blng__Type__c,
                blng__InvoiceLine__r.CreatedDate,blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__c, blng__InvoiceLine__r.name, blng__InvoiceLine__r.blng__Subtotal__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__DueDate__c, blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c,
                blng__InvoiceLine__r.blng__Invoice__r.Name,
                ZVP_Allocation_Date__c, blng__Payment__r.CreatedDate,
                blng__DebitNoteLine__r.Name,blng__DebitNoteLine__r.blng__DebitNoteLineDate__c, 
                blng__DebitNoteLine__r.CreatedDate,   
                blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c,
                blng__DebitNoteLine__r.blng__TotalAmount__c,
                blng__DebitNoteLine__r.blng__DebitNote__r.Name,
                blng__InvoiceLine__r.ZVP_Product_Code__c,
                blng__Payment__r.blng__PaymentDate__c,  blng__Payment__r.Name, blng__Payment__r.blng__Amount__c,
                blng__Payment__r.blng__RefundsAllocations__c, blng__Payment__r.blng__RefundsUnallocations__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.Name,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.name
                from blng__PaymentAllocationDebitNoteLine__c ] ){
                    sfRest_PaymentDeferralInterfaceService.PaymentDeferral pd3 = 
                    sfRest_PaymentDeferralInterfaceService.prepare_ppdnainvline(pdna, fp);
                }
        Test.stopTest();

    }

}