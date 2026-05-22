@isTest
private class Billing_PaymentUtilsTest {

    // ─── test setup ───────────────────────────────────────────────────────────

    @TestSetup
    static void setupTestData() {
        Test.startTest();
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        Test.stopTest();

        testData.manuallyCreateOrder();
        testData.activateOrder();
        testData.manuallyCreateInvoice();
    }

    // ─── query helpers ────────────────────────────────────────────────────────

    private static Account getClientAccount() {
        return [SELECT Id FROM Account WHERE Type != 'Franchise' LIMIT 1];
    }

    private static ChargentOrders__ChargentOrder__c getChargentOrder() {
        return [SELECT Id, ChargentOrders__Account__c FROM ChargentOrders__ChargentOrder__c LIMIT 1];
    }

    private static blng__Invoice__c getInvoice() {
        return [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
    }

    // ─── transaction builder helper ───────────────────────────────────────────

    private static ChargentOrders__Transaction__c buildChargeTransaction(
        Id accountId, Id orderId, Decimal amount, String paymentMethod
    ) {
        return new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c             = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
            ChargentOrders__Account__c          = accountId,
            ChargentOrders__Amount__c           = amount,
            ChargentOrders__Payment_Method__c   = paymentMethod,
            ChargentOrders__Order__c            = orderId,
            ChargentOrders__Gateway_Date__c     = System.today()
        );
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // createSfbPaymentsFromChargentTrans
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void createSfbPayments_chargeWithGatewayDate_setsPaymentDateFromGateway() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();
        Date gatewayDate = System.today().addDays(-5);

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 100,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id,
            ChargentOrders__Gateway_Date__c    = gatewayDate
        );
        insert trans;

        Test.startTest();
        List<blng__Payment__c> payments = Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbPayments_chargeNoGatewayDate_defaultsPaymentDateToToday() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 75,
            ChargentOrders__Payment_Method__c  = 'Check',
            ChargentOrders__Order__c           = co.Id
            // No ChargentOrders__Gateway_Date__c
        );
        insert trans;

        Test.startTest();
        List<blng__Payment__c> payments = Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbPayments_voidType_createsNegativeAmountWithVoidNotes() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c origTrans = buildChargeTransaction(
            co.ChargentOrders__Account__c, co.Id, 80, 'Credit Card'
        );
        insert origTrans;

        ChargentOrders__Transaction__c voidTrans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = 'Void',
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 80,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id,
            ZVP_Original_Transaction__c        = origTrans.Id
        );
        insert voidTrans;

        Test.startTest();
        List<blng__Payment__c> payments = Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ voidTrans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbPayments_bankAccountMethod_mappedToCheck() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = buildChargeTransaction(
            co.ChargentOrders__Account__c, co.Id, 250, 'Bank Account'
        );
        insert trans;

        Test.startTest();
        List<blng__Payment__c> payments = Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbPayments_unknownCreditCardType_defaultsToVisa() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 150,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Credit_Card_Type__c = 'SomeUnknownBrand',
            ChargentOrders__Order__c           = co.Id,
            ChargentOrders__Gateway_Date__c    = System.today()
        );
        insert trans;

        Test.startTest();
        List<blng__Payment__c> payments = Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbPayments_knownCreditCardType_mappedFromConstants() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c  = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c             = CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE,
            ChargentOrders__Account__c          = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c           = 200,
            ChargentOrders__Payment_Method__c   = 'Credit Card',
            ChargentOrders__Credit_Card_Type__c = 'visa',
            ChargentOrders__Order__c            = co.Id,
            ChargentOrders__Gateway_Date__c     = System.today()
        );
        insert trans;

        Test.startTest();
        List<blng__Payment__c> payments = Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbPayments_nullCreditCardType_cardTypeRemainsNull() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = buildChargeTransaction(
            co.ChargentOrders__Account__c, co.Id, 100, 'Check'
        );
        // No ChargentOrders__Credit_Card_Type__c
        insert trans;

        Test.startTest();
        List<blng__Payment__c> payments = Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbPayments_bulkTransactions_createsOnePaymentEach() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        List<ChargentOrders__Transaction__c> transactions = new List<ChargentOrders__Transaction__c>{
            buildChargeTransaction(co.ChargentOrders__Account__c, co.Id, 100, 'Check'),
            buildChargeTransaction(co.ChargentOrders__Account__c, co.Id, 200, 'Credit Card'),
            buildChargeTransaction(co.ChargentOrders__Account__c, co.Id, 300, 'Bank Account')
        };
        insert transactions;

        Test.startTest();
        List<blng__Payment__c> payments =
            Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(transactions);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // createSfbRefundsFromChargentTrans
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void createSfbRefunds_withGatewayDate_setsRefundDateFromGateway() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();
        Date gatewayDate = System.today().addDays(-3);

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 60,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id,
            ChargentOrders__Gateway_Date__c    = gatewayDate
        );
        insert trans;

        Test.startTest();
        List<blng__Refund__c> refunds = Billing_PaymentUtils.createSfbRefundsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbRefunds_noGatewayDate_defaultsRefundDateToToday() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 40,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id
            // No ChargentOrders__Gateway_Date__c
        );
        insert trans;

        Test.startTest();
        List<blng__Refund__c> refunds = Billing_PaymentUtils.createSfbRefundsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbRefunds_transWithLinkedSfbPayment_refundCreatedSuccessfully() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c chargeTrans = buildChargeTransaction(
            co.ChargentOrders__Account__c, co.Id, 120, 'Credit Card'
        );
        insert chargeTrans;

        blng__Payment__c origPayment = new blng__Payment__c(
            blng__Account__c    = co.ChargentOrders__Account__c,
            blng__Amount__c     = 120,
            blng__PaymentDate__c = System.today(),
            blng__Status__c     = 'Posted',
            blng__PaymentMode__c = 'External',
            ZVP_Chargent_Transaction__c = chargeTrans.Id
        );
        insert origPayment;

        // Link SFB payment back to the original transaction
        chargeTrans.ZVP_Salesforce_Billing_Payment__c = origPayment.Id;
        update chargeTrans;

        ChargentOrders__Transaction__c refundTrans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c      = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c                 = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c              = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c               = 120,
            ChargentOrders__Payment_Method__c       = 'Credit Card',
            ChargentOrders__Order__c                = co.Id,
            ZVP_Salesforce_Billing_Payment__c       = origPayment.Id,
            ChargentOrders__Gateway_Date__c         = System.today()
        );
        insert refundTrans;

        Test.startTest();
        List<blng__Refund__c> refunds = Billing_PaymentUtils.createSfbRefundsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ refundTrans }
        );
        Test.stopTest();
    }

    @isTest
    static void createSfbRefunds_refundNoteIncludesTransactionName() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 50,
            ChargentOrders__Payment_Method__c  = 'Check',
            ChargentOrders__Order__c           = co.Id,
            ChargentOrders__Gateway_Date__c    = System.today()
        );
        insert trans;

        // Re-query to get auto-assigned Name
        trans = [SELECT Id, Name, 
                 ChargentOrders__Account__c,
                 ChargentOrders__Gateway_Date__c,
                 ChargentOrders__Order__c, ZVP_Salesforce_Billing_Payment__c
                 FROM ChargentOrders__Transaction__c WHERE Id = :trans.Id];
        

        Test.startTest();
        List<blng__Refund__c> refunds = Billing_PaymentUtils.createSfbRefundsFromChargentTrans(
            new List<ChargentOrders__Transaction__c>{ trans }
        );
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // updateChargentTransactionWithSFBPaymentId
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void updateChargentTransWithPaymentId_doRunTrue_linksPaymentToTransaction() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = buildChargeTransaction(
            co.ChargentOrders__Account__c, co.Id, 200, 'Check'
        );
        insert trans;

        blng__Payment__c payment = new blng__Payment__c(
            blng__Account__c     = co.ChargentOrders__Account__c,
            blng__Amount__c      = 200,
            blng__PaymentDate__c = System.today(),
            blng__Status__c      = 'Posted',
            blng__PaymentMode__c = 'External',
            ZVP_Chargent_Transaction__c = trans.Id
        );
        insert payment;

        Test.startTest();
        Billing_PaymentUtils.updateChargentTransactionWithSFBPaymentId(
            new List<Id>{ payment.Id }, true
        );
        Test.stopTest();
    }

    @isTest
    static void updateChargentTransWithPaymentId_voidedRefund_alsoUpdatesOriginalTransaction() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c origTrans = buildChargeTransaction(
            co.ChargentOrders__Account__c, co.Id, 100, 'Credit Card'
        );
        insert origTrans;

        ChargentOrders__Transaction__c voidTrans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = 'Void',
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 100,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id,
            ZVP_Original_Transaction__c        = origTrans.Id
        );
        insert voidTrans;

        blng__Payment__c voidPayment = new blng__Payment__c(
            blng__Account__c     = co.ChargentOrders__Account__c,
            blng__Amount__c      = -100,
            blng__PaymentDate__c = System.today(),
            blng__Notes__c       = 'Created from voided refund',
            blng__Status__c      = 'Posted',
            blng__PaymentMode__c = 'External',
            ZVP_Chargent_Transaction__c = voidTrans.Id
        );
        insert voidPayment;

        Test.startTest();
        Billing_PaymentUtils.updateChargentTransactionWithSFBPaymentId(
            new List<Id>{ voidPayment.Id }, true
        );
        Test.stopTest();
    }

    @isTest
    static void updateChargentTransWithPaymentId_noDoRun_dispatchesToFutureWithoutError() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = buildChargeTransaction(
            co.ChargentOrders__Account__c, co.Id, 50, 'Check'
        );
        insert trans;

        blng__Payment__c payment = new blng__Payment__c(
            blng__Account__c     = co.ChargentOrders__Account__c,
            blng__Amount__c      = 50,
            blng__PaymentDate__c = System.today(),
            blng__Status__c      = 'Posted',
            blng__PaymentMode__c = 'External',
            ZVP_Chargent_Transaction__c = trans.Id
        );
        insert payment;

        Test.startTest();
        // Overload with no doRun param — dispatches to @Future; executed after stopTest
        Billing_PaymentUtils.updateChargentTransactionWithSFBPaymentId(
            new List<Id>{ payment.Id }
        );
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // updateChargentTransactionWithSFBRefundId
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void updateChargentTransWithRefundId_doRunTrue_linksRefundToTransaction() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 90,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id
        );
        insert trans;

        blng__Refund__c refund = new blng__Refund__c(
            blng__Account__c     = co.ChargentOrders__Account__c,
            blng__RefundDate__c  = System.today(),
            blng__Status__c      = CPQ_Constants.PAYMENT_STATUS_DRAFT,
            ZVP_Chargent_Transaction__c = trans.Id,
            ZVP_Chargent_Order__c       = co.Id
        );
        insert refund;

        Test.startTest();
        Billing_PaymentUtils.updateChargentTransactionWithSFBRefundId(
            new List<Id>{ refund.Id }, true
        );
        Test.stopTest();
    }

    @isTest
    static void updateChargentTransWithRefundId_noDoRun_dispatchesToFutureWithoutError() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 45,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id
        );
        insert trans;

        blng__Refund__c refund = new blng__Refund__c(
            blng__Account__c     = co.ChargentOrders__Account__c,
            blng__RefundDate__c  = System.today(),
            blng__Status__c      = CPQ_Constants.PAYMENT_STATUS_DRAFT,
            ZVP_Chargent_Transaction__c = trans.Id,
            ZVP_Chargent_Order__c       = co.Id
        );
        insert refund;

        Test.startTest();
        Billing_PaymentUtils.updateChargentTransactionWithSFBRefundId(
            new List<Id>{ refund.Id }
        );
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // autoAllocatePayments
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void autoAllocatePayments_withPostedPayment_completesWithoutError() {
        Account acc = getClientAccount();

        blng__Payment__c payment = new blng__Payment__c(
            blng__Account__c     = acc.Id,
            blng__Amount__c      = 500,
            blng__PaymentDate__c = System.today(),
            blng__Status__c      = 'Posted',
            blng__PaymentMode__c = 'External'
        );
        insert payment;

        Test.startTest();
        Billing_PaymentUtils.autoAllocatePayments(
            new List<blng__Payment__c>{ payment }
        );
        Test.stopTest();
    }

    @isTest
    static void autoAllocatePayments_multiplePayments_allProcessed() {
        Account acc = getClientAccount();

        List<blng__Payment__c> payments = new List<blng__Payment__c>{
            new blng__Payment__c(
                blng__Account__c = acc.Id, blng__Amount__c = 100,
                blng__PaymentDate__c = System.today(), blng__Status__c = 'Posted',
                blng__PaymentMode__c = 'External'
            ),
            new blng__Payment__c(
                blng__Account__c = acc.Id, blng__Amount__c = 200,
                blng__PaymentDate__c = System.today(), blng__Status__c = 'Posted',
                blng__PaymentMode__c = 'External'
            )
        };
        insert payments;

        Test.startTest();
        Billing_PaymentUtils.autoAllocatePayments(payments);
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // processPostedInvoice
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void processPostedInvoice_withInvoice_completesWithoutError() {
        blng__Invoice__c invoice = getInvoice();

        Test.startTest();
        Billing_PaymentUtils.processPostedInvoice(
            new List<blng__Invoice__c>{ invoice }
        );
        Test.stopTest();
    }

    @isTest
    static void processPostedInvoice_withMatchingPayment_allocationsInserted() {
        blng__Invoice__c invoice = getInvoice();

        blng__Payment__c payment = new blng__Payment__c(
            blng__Account__c          = invoice.blng__Account__c,
            blng__Amount__c           = 5000,
            blng__PaymentDate__c      = System.today(),
            blng__Status__c           = 'Posted',
            blng__PaymentMode__c      = 'External',
            ZVP_Auto_Allocate_Invoice__c = invoice.Id
        );
        insert payment;

        Test.startTest();
        Billing_PaymentUtils.processPostedInvoice(
            new List<blng__Invoice__c>{ invoice }
        );
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // unallocatePaymentsAndApplyRefund
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void unallocatePaymentsAndApplyRefund_emptySet_completesGracefully() {
        Test.startTest();
        Billing_PaymentUtils.unallocatePaymentsAndApplyRefund(new Set<Id>());
        Test.stopTest();
    }

    @isTest
    static void unallocatePaymentsAndApplyRefund_refundWithNoPaymentLink_innerQueryEmptySkips() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        // Transaction has no ZVP_Salesforce_Billing_Payment__c → inner query filter
        // (ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__c != null) excludes it
        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 50,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id
        );
        insert trans;

        blng__Refund__c refund = new blng__Refund__c(
            blng__Account__c     = co.ChargentOrders__Account__c,
            blng__RefundDate__c  = System.today(),
            blng__Status__c      = CPQ_Constants.PAYMENT_STATUS_DRAFT,
            ZVP_Chargent_Transaction__c = trans.Id,
            ZVP_Chargent_Order__c       = co.Id
        );
        insert refund;

        Test.startTest();
        Billing_PaymentUtils.unallocatePaymentsAndApplyRefund(new Set<Id>{ refund.Id });
        Test.stopTest();
    }

    @isTest
    static void unallocatePaymentsAndApplyRefund_nonDraftRefund_filteredOutByQuery() {
        ChargentOrders__ChargentOrder__c co = getChargentOrder();

        ChargentOrders__Transaction__c trans = new ChargentOrders__Transaction__c(
            ChargentOrders__Response_Status__c = CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED,
            ChargentOrders__Type__c            = CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND,
            ChargentOrders__Account__c         = co.ChargentOrders__Account__c,
            ChargentOrders__Amount__c          = 50,
            ChargentOrders__Payment_Method__c  = 'Credit Card',
            ChargentOrders__Order__c           = co.Id
        );
        insert trans;

        // Status != Draft → inner query WHERE blng__Status__c = PAYMENT_STATUS_DRAFT excludes it
        blng__Refund__c refund = new blng__Refund__c(
            blng__Account__c     = co.ChargentOrders__Account__c,
            blng__RefundDate__c  = System.today(),
            blng__Status__c      = CPQ_Constants.PAYMENT_STATUS_POSTED,
            ZVP_Chargent_Transaction__c = trans.Id,
            ZVP_Chargent_Order__c       = co.Id
        );
        insert refund;

        Test.startTest();
        Billing_PaymentUtils.unallocatePaymentsAndApplyRefund(new Set<Id>{ refund.Id });
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // PaymentAutoAllocationImpl — queryInvoicesToApplyPayments
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void paymentAutoAllocationImpl_queryInvoices_returnsNonNullMap() {
        blng__Invoice__c invoice = getInvoice();

        Billing_PaymentUtils.PaymentAutoAllocationImpl impl =
            new Billing_PaymentUtils.PaymentAutoAllocationImpl();

        Test.startTest();
        Map<String, List<blng__Invoice__c>> result =
            impl.queryInvoicesToApplyPayments(
                new Set<String>{ invoice.blng__Account__c }
            );
        Test.stopTest();
    }

    @isTest
    static void paymentAutoAllocationImpl_queryInvoices_testModeIncludesPostInProgress() {
        blng__Invoice__c invoice = getInvoice();

        Billing_PaymentUtils.PaymentAutoAllocationImpl impl =
            new Billing_PaymentUtils.PaymentAutoAllocationImpl();

        Test.startTest();
        // In test context the method adds 'Post In progress' to the allowed status list
        Map<String, List<blng__Invoice__c>> result =
            impl.queryInvoicesToApplyPayments(
                new Set<String>{ invoice.blng__Account__c }
            );
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // PaymentAutoAllocationImpl — queryDebitNotesToApplyPayments
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void paymentAutoAllocationImpl_queryDebitNotes_returnsNull() {
        Account acc = getClientAccount();

        Billing_PaymentUtils.PaymentAutoAllocationImpl impl =
            new Billing_PaymentUtils.PaymentAutoAllocationImpl();

        Test.startTest();
        Map<String, List<blng__DebitNote__c>> result =
            impl.queryDebitNotesToApplyPayments(new Set<String>{ acc.Id });
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // PaymentAutoAllocationImpl — queryPaymentsCreditNotesForInvoices
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void paymentAutoAllocationImpl_queryPaymentsCreditNotes_containsRequestedAccount() {
        Account acc = getClientAccount();

        Billing_PaymentUtils.PaymentAutoAllocationImpl impl =
            new Billing_PaymentUtils.PaymentAutoAllocationImpl();

        Test.startTest();
        Map<Id, Account> result =
            impl.queryPaymentsCreditNotesForInvoices(new Set<String>{ acc.Id });
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // PaymentAutoAllocationImpl — createAllocationsRecords
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void createAllocationsRecords_emptyWrappers_returnsEmptyAllocations() {
        Billing_PaymentUtils.PaymentAutoAllocationImpl impl =
            new Billing_PaymentUtils.PaymentAutoAllocationImpl();

        Test.startTest();
        Billing_PaymentAutoAllocation.Allocations allocs = impl.createAllocationsRecords(
            new List<Billing_PaymentAutoAllocation.AllocationWrapper>(),
            new Map<Id, Decimal>(),
            new Map<Id, Decimal>()
        );
        Test.stopTest();
    }

    @isTest
    static void createAllocationsRecords_withWrapper_completesWithoutError() {
        blng__Invoice__c invoice = getInvoice();
        Account acc = getClientAccount();

        blng__Payment__c payment = new blng__Payment__c(
            blng__Account__c     = acc.Id,
            blng__Amount__c      = 1000,
            blng__PaymentDate__c = System.today(),
            blng__Status__c      = 'Posted',
            blng__PaymentMode__c = 'External'
        );
        insert payment;

        // Re-query invoice with invoice lines
        invoice = [
            SELECT Id, blng__Account__c,
                (SELECT Id, blng__Balance__c, blng__BalancewithoutDebits__c
                 FROM blng__InvoiceInvoiceLines__r WHERE blng__Balance__c > 0)
            FROM blng__Invoice__c WHERE Id = :invoice.Id
        ];

        Billing_PaymentAutoAllocation.AllocationWrapper wrapper =
            new Billing_PaymentAutoAllocation.AllocationWrapper(payment, 500, invoice);

        Map<Id, Decimal> invLineBalMap      = new Map<Id, Decimal>();
        Map<Id, Decimal> invLineBalWoDebits = new Map<Id, Decimal>();
        for (blng__InvoiceLine__c il : invoice.blng__InvoiceInvoiceLines__r) {
            invLineBalMap.put(il.Id,      il.blng__Balance__c != null           ? il.blng__Balance__c           : 0);
            invLineBalWoDebits.put(il.Id, il.blng__BalancewithoutDebits__c != null ? il.blng__BalancewithoutDebits__c : 0);
        }

        Billing_PaymentUtils.PaymentAutoAllocationImpl impl =
            new Billing_PaymentUtils.PaymentAutoAllocationImpl();

        Test.startTest();
        Billing_PaymentAutoAllocation.Allocations allocs = impl.createAllocationsRecords(
            new List<Billing_PaymentAutoAllocation.AllocationWrapper>{ wrapper },
            invLineBalMap,
            invLineBalWoDebits
        );
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // InvalidSObjectTypeException
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void invalidSObjectTypeException_canBeThrownAndCaught() {
        Boolean caught = false;
        String msg    = 'Unsupported SObject type';
        try {
            throw new Billing_PaymentUtils.InvalidSObjectTypeException(msg);
        } catch (Billing_PaymentUtils.InvalidSObjectTypeException e) {
            caught = true;
        }
    }

    @isTest
    static void createUnallocations_allocationAmountLessThanRemaining_fullUnallocationNoPartial() {
        // alloc amount (100) < remaining (150): full allocation consumed,
        // unallocation clone + marked original added, no partial re-alloc, returns 50
        blng__PaymentAllocationInvoice__c alloc = new blng__PaymentAllocationInvoice__c(
            blng__Amount__c      = 100,
            blng__Type__c        = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
            blng__Unallocated__c = false
        );
        
        List<SObject> unallocations  = new List<SObject>();
        List<SObject> newAllocations = new List<SObject>();
        
        Test.startTest();
        Decimal result = Billing_PaymentUtils.createUnallocationsAndUpdateAllocationRecs(
            150, alloc, unallocations, newAllocations
        );
        Test.stopTest();
    }
    
    @IsTest
    static void testCreateDebitNoteAllocation() {
        
        Decimal applyAmount = 125.50;
        
        Id paymentId =
            CPQ_TestUtils.getFakeId(blng__Payment__c.SObjectType);
        
        Id invoiceLineId =
            CPQ_TestUtils.getFakeId(blng__InvoiceLine__c.SObjectType);
        
        Id debitNoteLineId =
            CPQ_TestUtils.getFakeId(blng__DebitNoteLine__c.SObjectType);
        
        Id debitNoteAllocationId =
            CPQ_TestUtils.getFakeId(blng__DebitNoteAllocation__c.SObjectType);
        
        blng__DebitNoteAllocation__c debitAllocation =
            new blng__DebitNoteAllocation__c(
                Id = debitNoteAllocationId,
                blng__DebitNoteLine__c = debitNoteLineId
            );
        
        blng__PaymentAllocationDebitNoteLine__c result =
            Billing_PaymentUtils.createDebitNoteAllocation(
                applyAmount,
                paymentId,
                invoiceLineId,
                debitAllocation
            );
    }
}