/**
 * Created by aturner on 5/17/18.
 * 07/21/2022	Elle Baird		Updated API version
 */
@IsTest
private class ContractTriggerHandlerTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        

        testData.createQuoteData();

        Test.stopTest();
        
        testData.createChargentData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();


        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

        testData.manuallyCreateInvoice();

    }


    @IsTest
    static void addContractIdToOrder() {
        Test.startTest();
        List<Order> allOrders = [SELECT Id FROM Order];
        List<Order> ordersWithoutContractId = [SELECT Id FROM Order WHERE ZVP_Contract__c = null];

        List<Asset> allAssets = [SELECT Id FROM Asset];
        List<Asset> assetsWithoutContractId = [SELECT Id FROM Asset WHERE ZVP_Contract__c = null];

        // make sure data exists and that it is in the correct state

        System.assert(allOrders.size() > 0);
        System.assertEquals(0, ordersWithoutContractId.size());

        System.assert(allAssets.size() > 0);
        System.assertEquals(0, assetsWithoutContractId.size());
        Test.stopTest();
    }

    @IsTest
    static void recalculate_commission() {
        Test.startTest();
        Contract contract = [Select id,Status, ZVP_Recalculate_Commissions__c from Contract limit 1 ];
        contract.Status = 'Activated';
        contract.ZVP_Recalculate_Commissions__c = true;
        update contract;



        Test.stopTest();
    }

    @IsTest
    static void recalculate_commission_actual() {
        Test.startTest();

        blng__Invoice__c invoiceBeforePayment = [
                SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id
                FROM blng__Invoice__c
                LIMIT 1        ];
        Decimal paymentAmount = invoiceBeforePayment.blng__Balance__c ;

        blng__Payment__c payment = CPQ_TestUtils.createPayment(invoiceBeforePayment.blng__Account__r, paymentAmount, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);

        invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;



        Contract contract = [Select id,Status, ZVP_Recalculate_Commissions__c from Contract limit 1 ];
        contract.Status = 'Activated';
        contract.ZVP_Recalculate_Commissions__c = true;
        update Contract;

        Set<Id> contractIds = new Set<Id>();
        contractIds.add(contract.id);
        ContractTriggerHandler.createPaymentRequestsFuture(contractIds);

        Test.stopTest();
    }

    @IsTest
    static void createPayment_test() {
        Test.startTest();

        List<Contract> contracts = [Select id,Status, ZVP_Recalculate_Commissions__c from Contract  ];

        Set<Id> contractIds = new Set<Id>();
        contractIds = CPQ_Utils.getIdSetFromList(contracts, 'Id');
        ContractTriggerHandler.createPaymentRequestsFuture(contractIds);

        Test.stopTest();
    }
    @IsTest
    static void Renewal_test() {
        
        Contract cont = [Select id,Status,
                SBQQ__RenewalQuoted__c, ZVP_Renewal_Option__c
            from Contract where SBQQ__RenewalQuoted__c = false  limit 1 ];

        Test.startTest();
        cont.SBQQ__RenewalQuoted__c = true;
        cont.ZVP_Renewal_Option__c = 'Renew with Distribution';
        update cont;
  
        Test.stopTest();
    }
    @IsTest
    static void Amendment_test() {
        Test.startTest();

        Contract cont = [Select id,Status,
                SBQQ__RenewalQuoted__c, ZVP_Renewal_Option__c
            from Contract  limit 1 ];

            ApexPages.StandardController sc = new ApexPages.standardController(cont);
            SBQQ.AmendContractController myPageCon = new SBQQ.AmendContractController(sc);
    
            PageReference pageRef = Page.SBQQ__AmendContract;
            pageRef.getParameters().put('id', String.valueOf(cont.Id));
    
            myPageCon.onAmend();

            Test.setCurrentPage(pageRef);

        Test.stopTest();
    }
    
    @IsTest
    static void remove_commission() {
        Test.startTest();
        Contract contract = [Select id,Status, ZVP_Remove_Mark_Up_Down_Commissions__c from Contract limit 1 ];
        contract.Status = 'Activated';
        contract.ZVP_Remove_Mark_Up_Down_Commissions__c = true;
        update contract;



        Test.stopTest();
    }

    }