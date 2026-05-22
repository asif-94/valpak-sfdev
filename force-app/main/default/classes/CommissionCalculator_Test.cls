/**
 * Created by akantipu on 1/22/2020.
 */
@IsTest 
private class CommissionCalculator_Test {
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        Test.startTest();
     //   CPQ_TestUtils.createZVPVPBillingSchedule(testData.franchiseAccount);
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);

        Account Fran = [ select id, Name, ZVP_Account_Control__c, ZVP_Franchise_Using_Billing__c
                from Account
                where type = 'Franchise' limit 1];
        Fran.ZVP_Franchise_Using_Billing__c = true;
        update Fran; 
        list<Account> accts = new list<Account>();
        accts.add(fran);
        accountTriggerHandler.assign_fran_comm_template(accts);
        
        testData.createQuoteData();
        Test.stopTest();
        
        testData.manuallyCreateOrder();
        testData.activateOrder();

        testData.manuallyCreateInvoice();


        
    }

    @IsTest
    public static void testcommPlanMap() {
		system.debug('testcommPlanMap');
        Test.startTest();
        
        List<zvp_userStaff__c> lstusf = [select id, ZVP_User__c, name,ZVP_Account_Control__c, ZVP_Account__c from zvp_userStaff__c]  ;


        Set<Id> usfids = CPQ_Utils.getIdSetFromList(lstusf,'Id');
        set<Id> userIds = CPQ_Utils.getIdSetFromList(lstusf, 'ZVP_User__c');

        Map<String, List<ZVP_Commission_Component__c>> cplans = CommissionCalculator.getCommissionPlans(userIds, usfids);
        system.debug('cplans:' + cplans);
        Test.stopTest();
    }
    @IsTest
    public static void testcommEstimate() {
        Set<Id> sshIds = new Set<Id>();
        Test.startTest();

        List<SBQQ__QuoteLine__c> lstQl = [select  ZVP_Staff_Sales_Header__c
        from SBQQ__QuoteLine__c
        where ZVP_Commission_Group__c    <> null limit 1000];
        for (SBQQ__QuoteLine__c ql: lstQl){
            ql.ZVP_Include_Markup_Down_Commissions__c = true;
        }
        update lstQl;

        sshids =  CPQ_Utils.getIdSetFromList( lstQl, 'ZVP_Staff_Sales_Header__c');
        CommissionCalculator.CalculateCommissions(sshIds,'Estimate','QuoteLine',null);
        Test.stopTest();

    }

    @IsTest
    public static void testcommStaffAssignments() {
        Set<Id> sshIds = new Set<Id>();
        Test.startTest();
        List<ZVP_Staff_Sales_Detail__c> staffSalesDetails = [ Select Id, Name, ZVP_Override_Commission__c
                            from ZVP_Staff_Sales_Detail__c];
        system.debug('staffSalesDetails:' + staffSalesDetails);
        for (ZVP_Staff_Sales_Detail__c ssd:staffSalesDetails  ){
            ssd.ZVP_Override_Commission__c = 10;
        }
        update staffSalesDetails;
        Test.stopTest();
    }

    @IsTest
    static void testInvoicePost() {

        Test.startTest();

        blng__Invoice__c inv = [SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id
                FROM blng__Invoice__c
                ];
        system.debug('Inv:' + inv);
        inv.blng__InvoiceStatus__c = 'Posted';

        Set<Id> sshIds = new Set<Id>();
        for (ZVP_Staff_Sales_Detail__c ssd: [SELECT Id, ZVP_UserStaff__c, ZVP_Override_Commission__c,
                ZVP_Staff_Sales_Header__c, ZVP_Percentage_Responsible__c
                     FROM ZVP_Staff_Sales_Detail__c])
            sshIds.add(ssd.ZVP_Staff_Sales_Header__c);

        Set<Id> invIds = new Set<Id>();
        invIds.add(inv.id);

        CommissionCalculator.CalculateCommissions(sshIds, 'ActualPost', 'InvoiceLine', invIds);
        CommissionCalculator.CalculateCommissions(sshIds, 'ActualPaid', 'InvoiceLine', invIds);
        CommissionCalculator.CalculateCommissions(sshIds, 'ActualUnPaid', 'InvoiceLine', invIds);
        CommissionCalculator.CalculateCommissions(sshIds, 'ActualUnPost', 'InvoiceLine', invIds);


        SBQQ__Quote__c qt = [select id from SBQQ__Quote__c limit 1];
        Test.setCurrentPage(Page.ZVP_QuoteCommissionModal);
        ApexPages.currentPage().getParameters().put('Id', qt.Id);


        ZVP_QuoteCommissionController objCtrl = new ZVP_QuoteCommissionController();
        SBQQ__Quote__c q = objCtrl.getQt();
        List<SBQQ__QuoteLine__c> lstql = objCtrl.getQtLines();
        List<ZVP_Compensation_Calculations__c> lstcc = objCtrl.getCommCalcs();


        Test.stopTest();
    }

    @IsTest
    static void testInvoicePayment() {

        // Update Rate card and List Price so it may calc Mark-up/Down
        List<SBQQ__QuoteLine__c> lstql = [select id, Name, ZVP_Rate_Card_Price__c, SBQQ__ListPrice__c from SBQQ__QuoteLine__c];
        for(SBQQ__QuoteLine__c ql: lstql ){
            ql.ZVP_Rate_Card_Price__c = 111;
            ql.SBQQ__ListPrice__c = 100;
            ql.ZVP_Include_Markup_Down_Commissions__c = true;
        }
        update lstql;

        Test.startTest();

        blng__Invoice__c invoiceBeforePayment = [
                SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id
                FROM blng__Invoice__c
                LIMIT 1
        ];

        blng__Payment__c payment = CPQ_TestUtils.createPayment(invoiceBeforePayment.blng__Account__r, invoiceBeforePayment.blng__Balance__c, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);

        invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;

        Set<Id> sshIds = new Set<Id>();
        for (ZVP_Staff_Sales_Detail__c ssd: [SELECT Id, ZVP_UserStaff__c, ZVP_Override_Commission__c,
                ZVP_Staff_Sales_Header__c, ZVP_Percentage_Responsible__c
        FROM ZVP_Staff_Sales_Detail__c])
            sshIds.add(ssd.ZVP_Staff_Sales_Header__c);

        CommissionCalculator.CalculateCommissions(sshIds, 'Actual', 'InvoiceLine', null);


        CommissionCalculator.CalculateCommissions(sshIds, 'ActualUnPaid', 'InvoiceLine', null);
        Test.stopTest();

    }



}