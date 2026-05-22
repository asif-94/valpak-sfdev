/**
 * Created by austinturner on 11/1/18.
 *  
 * 
 */

@IsTest
private class InvoiceTriggerHandlerTest {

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

        System.debug('testData: ' + JSON.serialize(testData));

    }

    @IsTest
    static void test_PostInvoice() {
        Test.startTest();
        blng__Invoice__c inv = [
            SELECT Id, blng__Balance__c,blng__InvoiceStatus__c, blng__ARStatus__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        system.debug('Invoice Status Before: ' + inv.blng__InvoiceStatus__c);
        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;
        
        blng__Invoice__c inv2 = [
            SELECT Id, blng__Balance__c,blng__InvoiceStatus__c, blng__ARStatus__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        system.debug('Invoice Status AFter: ' + inv2.blng__InvoiceStatus__c);
        Test.stopTest();
    }

    @IsTest
    static void test_CancelInvoice() {
        Test.startTest();
        blng__Invoice__c inv = [
            SELECT Id, blng__Balance__c,blng__InvoiceStatus__c, blng__Action__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        inv.blng__InvoiceStatus__c = 'Posted';
        update inv;

        inv.blng__Action__c = 'Cancel and Rebill';
        update inv;
        Test.stopTest();
    }

    @IsTest
    static void test_PaymentReq() {
        Test.startTest();
        blng__Invoice__c inv = [
            SELECT Id, blng__Balance__c,blng__InvoiceStatus__c, blng__Action__c,ZVP_Invoice_Delivery_Method__c,
                        ZVP_Processing_Status__c,
                    blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        inv.ZVP_Invoice_Delivery_Method__c = 'Email';
        inv.ZVP_Processing_Status__c = 'In Process';
        update inv;

        Test.stopTest();
    }


    @IsTest
    static void test_existingFullPaymentAllocation() {

        Test.startTest();

        blng__Invoice__c invoiceBeforePayment = [
            SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];

        blng__Payment__c payment = CPQ_TestUtils.createPayment(invoiceBeforePayment.blng__Account__r, invoiceBeforePayment.blng__Balance__c, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);

        invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;

        Test.stopTest();

        blng__Invoice__c invoiceAfterPayment = [
            SELECT Id, blng__Balance__c, ZVP_Chargent_Order__c, ZVP_Payment_Request__c, ZVP_ChargentOrders_Pay_Link__c
            FROM blng__Invoice__c
            LIMIT 1
        ];
        ChargentOrders__ChargentOrder__c chargentOrder = [
            SELECT Id, ZVP_Payment_Collection_Type__c, ChargentOrders__Charge_Amount__c
            FROM ChargentOrders__ChargentOrder__c
            LIMIT 1
        ];

        System.debug('chargentOrder: ' + chargentOrder);

       // System.assertEquals(0, invoiceAfterPayment.blng__Balance__c); //will no longer allocate without a consent
        System.assertEquals(null, invoiceAfterPayment.ZVP_Payment_Request__c);
        System.assertEquals(null, invoiceAfterPayment.ZVP_ChargentOrders_Pay_Link__c);
  

    }

    @IsTest
    static void test_existingPartialPaymentAllocation() {
        Test.startTest();

        blng__Invoice__c invoiceBeforePayment = [
            SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];
        Decimal paymentAmount = Math.floor(invoiceBeforePayment.blng__Balance__c / 2);

        blng__Payment__c payment = CPQ_TestUtils.createPayment(invoiceBeforePayment.blng__Account__r, paymentAmount, CPQ_Constants.PAYMENT_STATUS_POSTED, null, null);

        invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;

        Test.stopTest();

        blng__Invoice__c invoiceAfterPayment = [
            SELECT Id, blng__Balance__c, ZVP_Chargent_Order__c, ZVP_Payment_Request__c, ZVP_ChargentOrders_Pay_Link__c, blng__InvoiceStatus__c
            FROM blng__Invoice__c
            LIMIT 1
        ];

        System.debug('paymentAmount: ' + paymentAmount);
        System.debug('invoiceBeforePayment: ' + invoiceBeforePayment);
        System.debug('invoiceAfterPayment: ' + invoiceAfterPayment);
  
      //  System.assertEquals(invoiceBeforePayment.blng__Balance__c - paymentAmount, invoiceAfterPayment.blng__Balance__c); //will no longer allocate without a consent

    }

    @IsTest
    static void test_noExistingPaymentsRegularPmtType() {
        Test.startTest();

        blng__Invoice__c invoiceBeforePayment = [
            SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];

        invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;

        Test.stopTest();

        blng__Invoice__c invoiceAfterPayment = [
            SELECT Id, blng__Balance__c, ZVP_Chargent_Order__c, ZVP_Payment_Request__c, ZVP_ChargentOrders_Pay_Link__c
            FROM blng__Invoice__c
            LIMIT 1
        ];

        System.assertEquals(invoiceBeforePayment.blng__Balance__c, invoiceAfterPayment.blng__Balance__c);

    }

    @IsTest
    static void test_noExistingPaymentsAutoPay() {
        Test.startTest();

        blng__Invoice__c invoiceBeforePayment = [
            SELECT Id, blng__Balance__c, blng__Account__c, blng__Account__r.Id
            FROM blng__Invoice__c
            LIMIT 1
        ];

        invoiceBeforePayment.blng__InvoiceStatus__c = CPQ_Constants.PAYMENT_STATUS_POSTED;
        update invoiceBeforePayment;

        Test.stopTest();

        blng__Invoice__c invoiceAfterPayment = [
            SELECT Id, blng__Balance__c, ZVP_Chargent_Order__c, ZVP_Payment_Request__c, ZVP_ChargentOrders_Pay_Link__c
            FROM blng__Invoice__c
            LIMIT 1
        ];

        System.assertEquals(invoiceBeforePayment.blng__Balance__c, invoiceAfterPayment.blng__Balance__c);
        System.assertEquals(null, invoiceAfterPayment.ZVP_Payment_Request__c);
        System.assertEquals(null, invoiceAfterPayment.ZVP_ChargentOrders_Pay_Link__c);

    }


}