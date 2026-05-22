/**
 * Created by pmelech on 6/19/2019.
 */

@IsTest
public with sharing class sfRest_RevenueTransactionService_test {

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
        
    blng__Invoice__c inv = [
            SELECT Id, blng__Balance__c,blng__InvoiceStatus__c, blng__ARStatus__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        system.debug('Invoice Status Before: ' + inv.blng__InvoiceStatus__c);
        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;

       // System.debug('testData: ' + JSON.serialize(testData));

    }
    public static testMethod void test1(){
        Account Fran = [select id, Name,  AccountNumber  from Account where type = 'Franchise' limit 1];
        System.debug('Fran:' + Fran);
        
        blng__LegalEntity__c le = new blng__LegalEntity__c();
        le.ZVP_Franchise__c = Fran.id;
        insert le;
/*
        list<blng__InvoiceLine__c> invLine = new list<blng__InvoiceLine__c>([
            SELECT Id FROM blng__InvoiceLine__c WHERE blng__TotalAmount__c <> 0 LIMIT 1
        ]);
        
        //insert rev schedule
        blng__RevenueSchedule__c revSched = new blng__RevenueSchedule__c();
        //insert rev trans
        //
 */
        List<blng__RevenueTransaction__c> revTrans =
        [SELECT Id, Name, CreatedDate,
                blng__RevenueAmount__c, ZVP_Tax_Amount__c, blng__RevenueRecognitionRule__c, blng__LegalEntity__r.Name,
                ZVP_Debit_GL_Account__c, ZVP_Credit_GL_Account__c, ZVP_Tax_Debit_GL_Account_Number__c, ZVP_Tax_Credit_GL_Account_Number__c,
                blng__InvoiceLine__c, blng__InvoiceLine__r.Name, blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__r.ZVP_Invoice_Number__c,
                blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c,
                blng__CreditNoteLine__r.blng__CreditNote__r.Name, blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c, blng__CreditNoteLine__r.blng__CreditNote__r.blng__Notes__c,
                blng__CreditNoteLine__r.blng__InvoiceLine__c,
                blng__DebitNoteLine__r.blng__DebitNote__r.Name,  blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c, blng__DebitNoteLine__r.blng__DebitNote__r.blng__Notes__c
        FROM blng__RevenueTransaction__c ];
        System.debug('revTrans1 size:' + revTrans.size());

        List<Integer> franAcctNum = new List<Integer>();
        franAcctNum.add(Integer.ValueOf(fran.AccountNumber));
        List<sfRest_RevenueTransactionService.RevenueTransactionContract> result = sfRest_RevenueTransactionService.GetRevenueTransactions( franAcctNum);
    
        blng__RevenueTransaction__c rt1 = new blng__RevenueTransaction__c();
        rt1.blng__LegalEntity__r = le;
        rt1.blng__RevenueAmount__c = 10;
    
        blng__InvoiceLine__c il = new blng__InvoiceLine__c();
        il.blng__TotalAmount__c = 10;
        rt1.blng__InvoiceLine__r = il;
        
        blng__CreditNote__c cn = new blng__CreditNote__c();
        blng__CreditNoteLine__c cnl = new blng__CreditNoteLine__c();
        cnl.blng__CreditNote__r = cn;
        rt1.blng__CreditNoteLine__r = cnl;
        
        blng__DebitNote__c dn = new blng__DebitNote__c();
        blng__DebitNoteLine__c dnl = new blng__DebitNoteLine__c();
        dnl.blng__DebitNote__r = dn;
        rt1.blng__DebitNoteLine__r = dnl;

        List<ZVP_Job_NTA_Selection__c> dist = new List<ZVP_Job_NTA_Selection__c>();
        ZVP_Job_NTA_Selection__c jns = new ZVP_Job_NTA_Selection__c();
        ZVP_Job__c j = new ZVP_Job__c();
        ZVP_JobNTA__c jn = new ZVP_JobNTA__c();
        jn.ZVP_Job__r = j;
        jns.ZVP_JobNTA__r = jn;
        dist.add(jns);

    
        sfRest_RevenueTransactionService.RevenueTransactionContract rtc = new sfRest_RevenueTransactionService.RevenueTransactionContract(rt1, dist);


        System.assert(result != null);
        System.assert(rtc != null);
    }

    public static testMethod void test2(){
        Account Fran = [select id, Name,  AccountNumber  from Account where type = 'Franchise' limit 1];
        System.debug('Fran:' + Fran);
        
        blng__LegalEntity__c le = new blng__LegalEntity__c();
        le.ZVP_Franchise__c = Fran.id;
        insert le;
/*
        list<blng__InvoiceLine__c> invLine = new list<blng__InvoiceLine__c>([
            SELECT Id FROM blng__InvoiceLine__c WHERE blng__TotalAmount__c <> 0 LIMIT 1
        ]);
        
        //insert rev schedule
        blng__RevenueSchedule__c revSched = new blng__RevenueSchedule__c();
        //insert rev trans
        //
 */

 

        List<blng__RevenueTransaction__c> revTrans =
        [SELECT Id, Name, CreatedDate,
                blng__RevenueAmount__c, ZVP_Tax_Amount__c, blng__RevenueRecognitionRule__c, blng__LegalEntity__r.Name,
                ZVP_Debit_GL_Account__c, ZVP_Credit_GL_Account__c, ZVP_Tax_Debit_GL_Account_Number__c, ZVP_Tax_Credit_GL_Account_Number__c,
                blng__InvoiceLine__c, blng__InvoiceLine__r.Name, blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__r.ZVP_Invoice_Number__c,
                blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c,
                blng__CreditNoteLine__r.blng__CreditNote__r.Name, blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c, blng__CreditNoteLine__r.blng__CreditNote__r.blng__Notes__c,
                blng__CreditNoteLine__r.blng__InvoiceLine__c,
                blng__DebitNoteLine__r.blng__DebitNote__r.Name,  blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c, blng__DebitNoteLine__r.blng__DebitNote__r.blng__Notes__c
        FROM blng__RevenueTransaction__c ];
        System.debug('revTrans2:' + revTrans.size());

        List<Integer> franAcctNum = new List<Integer>();
        franAcctNum.add(Integer.ValueOf(fran.AccountNumber));
        List<sfRest_RevenueTransactionService.RevenueTransactionContract> result = sfRest_RevenueTransactionService.GetRevenueTransactions( franAcctNum);
    

    }
}