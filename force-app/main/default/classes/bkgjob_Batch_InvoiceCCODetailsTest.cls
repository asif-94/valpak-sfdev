@IsTest 
public with sharing class bkgjob_Batch_InvoiceCCODetailsTest {
    @TestSetup
    static void setup() {
        Test.startTest();
 
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData('Clipper');
 
        testData.createClipperQuoteData('On-Page');      
   
        Test.stopTest();
        
        list<SBQQ__QuoteLine__c> qtLines = new list<SBQQ__QuoteLine__c>([SELECT Id, SBQQ__Quote__r.Name, SBQQ__ProductCode__c, SBQQ__StartDate__c, ZVP_Discount_Promotion__c
            from SBQQ__QuoteLine__c]);
        
        for(SBQQ__QuoteLine__c ql : qtLines){
			system.debug('ql: ' + ql);
            ql.ZVP_Discount_Promotion__c = 'CCO';
        }
        update qtLines;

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
        insert ccoAccount;
        System.debug(LoggingLevel.WARN, 'ccoAccount: ' + ccoAccount);

        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

        //invoice
        testData.manuallyCreateInvoice();
    }

    @IsTest
    static void test_newInvoice() {
        
        //update offer id on contract
        Contract c = [SELECT Id, ZVP_Clipp_Offer_Id__c FROM Contract LIMIT 1];
        c.ZVP_Clipp_Offer_Id__c = '123';
        update c;       
        
        //create OPS for CCODEAL
        OrderItem op = [SELECT Id, Order.AccountId, Order.Account.OwnerId, Order.ZVP_Contract__c, ServiceDate,EndDate 
                        from OrderItem 
                        where ZVP_Product_Code__c = 'CL-CCODEAL' LIMIT 1];
        
        ZVP_Order_Product_Summary__c opsum = new ZVP_Order_Product_Summary__c();
        opsum.ZVP_Account__c = op.Order.AccountId;
        opsum.OwnerId = op.Order.Account.OwnerId;
        opsum.ZVP_Contract__c  = op.Order.ZVP_Contract__c;
        opsum.ZVP_Origin_Order_Product__c  = op.id;
        opsum.ZVP_Start_Date__c = op.ServiceDate;
        opsum.ZVP_End_Date__c = op.EndDate;
        opsum.ZVP_Latest_Order_Product__c = op.id;
        opsum.ZVP_Clipp_Batch_Id__c = '456789';
        insert opsum;
        
        list<blng__Invoice__c> invList = new list<blng__Invoice__c>([SELECT Id, blng__Account__r.Name FROM blng__Invoice__c]);
        for(blng__Invoice__c inv : invList){
            system.debug('inv: ' + inv.blng__Account__r.Name);
        }
        
        Test.startTest();
        //call Invoice CCO Details Job
        bkgjob_Batch_InvoiceCCODetails target = new bkgjob_Batch_InvoiceCCODetails();
        Database.executeBatch(target);
        Test.stopTest();

        //query invoice and confirm fields set
    }
}