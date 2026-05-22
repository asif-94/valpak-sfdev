@IsTest
public class StatementsDunningDocumentControllerTest {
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
            ,ZVP_Earliest_Order_Product_Service_Date__c
            FROM blng__Invoice__c LIMIT 1][0];
		system.debug('set up invoice: ' + inv.blng__TotalAmount__c);        
		inv.blng__InvoiceStatus__c = 'Posted';
      //  inv.blng__InvoiceDate__c = date.today();
        inv.ZVP_Earliest_Order_Product_Service_Date__c = date.today();
        update inv;
        
        //create payment 
        blng__Payment__c payment = CPQ_TestUtils.createPayment(testData.account, inv.blng__TotalAmount__c/2, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);       
        
        //get invoice lines
        list<blng__InvoiceLine__c> invLines = new list<blng__InvoiceLine__c>([SELECT Id , blng__Subtotal__c, blng__Balance__c
            FROM blng__InvoiceLine__c 
            where blng__Invoice__c  = :inv.Id
            and blng__Balance__c <> 0]);
                
        //allocate payment
        blng__PaymentAllocationInvoiceLine__c payAlloc = new blng__PaymentAllocationInvoiceLine__c();
            payAlloc.blng__InvoiceLine__c = invLines[0].Id;
            payAlloc.blng__Payment__c = payment.Id;
            payAlloc.blng__Type__c =  'Allocation';
            if(invLines[0].blng__Balance__c <= payment.blng__Amount__c ){ 
                payAlloc.blng__Amount__c = invLines[0].blng__Balance__c;
            } else{
                payAlloc.blng__Amount__c = payment.blng__Amount__c;
            }
        
        insert payAlloc;
        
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
        
        //allocate credit note
        blng__CreditNoteLine__c cnl = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c.Id LIMIT 1][0];
        blng__InvoiceLine__c il = [SELECT Id, blng__TotalAmount__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c = :inv.Id LIMIT 1][0];
        
        system.debug('inv line amount: ' + il.blng__TotalAmount__c);
        
    	blng__CreditNoteAllocation__c cna1 = new blng__CreditNoteAllocation__c();
        if(il.blng__TotalAmount__c < 10){
            cna1.blng__Amount__c = il.blng__TotalAmount__c/3;
        } else{
        	cna1.blng__Amount__c = 10.00;
        }
        cna1.blng__CreditNoteLine__c = cnl.Id;
        cna1.blng__InvoiceLine__c = il.Id;
        insert cna1;
       
        blng__CreditNoteAllocation__c cna2 = new blng__CreditNoteAllocation__c();
        if(il.blng__TotalAmount__c - cna1.blng__Amount__c < 10){
            cna2.blng__Amount__c = il.blng__TotalAmount__c - cna1.blng__Amount__c;
        } else{
        	cna2.blng__Amount__c = 9.99;
        }
        cna2.blng__CreditNoteLine__c = cnl.Id;
        cna2.blng__InvoiceLine__c = il.Id;
        insert cna2;
        
        //create debit note
        blng__debitNote__c d = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'NSF Remove Payment', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d;
        d.blng__Status__c = 'Posted';
        update d;
        
    }
    
    
    @IsTest
    static void testInternal(){
        account a = [SELECT Id FROM Account WHERE type = 'Client'][0];
        Id accountId = a.Id;
        //system.debug('test accountId :' + accountId);
        //
        //temp testing
        list<blng__Invoice__c> invList = new list<blng__Invoice__c>([SELECT Id
            ,blng__InvoiceDate__c
            ,blng__InvoiceStatus__c
            ,blng__TotalAmount__c
            ,ZVP_Earliest_Order_Product_Service_Date__c
            FROM blng__Invoice__c]);
        for(blng__Invoice__c i : invList){
            system.debug('invoice: ' + i);
        }
                       
        PageReference pageRef = new PageReference('/apex/StatementsInternalDocument?renderType=pdf&statementType=Internal&fromDate=2000-01-01&toDate=2999-12-31&dateSource=InvoiceDate&Id=' + accountId);
        Test.setCurrentPage(pageRef);
        StatementsDunningDocumentController controller = new StatementsDunningDocumentController();
        
    }

    @IsTest
    static void testClientSummary(){
        account a = [SELECT Id FROM Account WHERE type = 'Client'][0];
        Id accountId = a.Id;
        //system.debug('test accountId :' + accountId);
                       
        PageReference pageRef = new PageReference('/apex/StatementsDunningDocument?renderType=pdf&statementType=ClientSummary&fromDate=2000-01-01&toDate=2999-12-31&dateSource=InvoiceDate&Id=' + accountId);
        Test.setCurrentPage(pageRef);
        StatementsDunningDocumentController controller = new StatementsDunningDocumentController();
        
    }    

    @IsTest
    static void testClientDetailedESD(){
        account a = [SELECT Id FROM Account WHERE type = 'Client'][0];
        Id accountId = a.Id;
        //system.debug('test accountId :' + accountId);
                       
        PageReference pageRef = new PageReference('/apex/StatementsDetailedDocument?renderType=pdf&statementType=ClientDetailed&fromDate=2000-01-01&toDate=2040-12-31&dateSource=EarliestServiceDate&Id=' + accountId);
        Test.setCurrentPage(pageRef);
        StatementsDunningDocumentController controller = new StatementsDunningDocumentController();
        String statementActivityRangeDisplayVar = controller.statementActivityRangeDisplay;
    }
    
    @IsTest
    static void testClientDetailedInvDate(){
        account a = [SELECT Id FROM Account WHERE type = 'Client'][0];
        Id accountId = a.Id;
        //system.debug('test accountId :' + accountId);
                       
        PageReference pageRef = new PageReference('/apex/StatementsDetailedDocument?renderType=pdf&statementType=ClientDetailed&fromDate=2025-01-01&toDate=2999-12-31&dateSource=InvoiceDate&Id=' + accountId);
        Test.setCurrentPage(pageRef);
        StatementsDunningDocumentController controller = new StatementsDunningDocumentController();
        String statementActivityRangeDisplayVar = controller.statementActivityRangeDisplay;
        
    }
    
    @IsTest
    static void testDunning(){
        account a = [SELECT Id FROM Account WHERE type = 'Client'][0];
        Id accountId = a.Id;
        //system.debug('test accountId :' + accountId);
                       
        PageReference pageRef = new PageReference('/apex/StatementsDunningDocument?renderType=pdf&queueType=Dunning&actionType=Dunning+30+Days+Email&Id=' + accountId);
        Test.setCurrentPage(pageRef);
        StatementsDunningDocumentController controller = new StatementsDunningDocumentController();
        Integer DunningActivityRangeVar = controller.DunningActivityRange;
    }
    
    @isTest
    static void testVariables(){
        StatementsDunningDocumentController controller = new StatementsDunningDocumentController();
        Boolean ShowStatementVar = controller.ShowStatement;
        Boolean ShowDunningVar = controller.ShowDunning;
        Integer DunningActivityRangeVar = controller.DunningActivityRange;
        String CurrentDateVar = controller.CurrentDate;
        String statementActivityRangeDisplayVar = controller.statementActivityRangeDisplay;
        
    }
}