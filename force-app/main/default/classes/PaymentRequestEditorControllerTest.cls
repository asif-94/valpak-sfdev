@isTest
private class PaymentRequestEditorControllerTest {
    
    @testSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(
            Name = 'Test Account',
            BillingCity = 'Test City',
            BillingState = 'TX'
        );
        insert testAccount;
        
        // Create test Contact
        Contact testContact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@example.com',
            Phone = '555-1234',
            Title = 'Manager',
            AccountId = testAccount.Id
        );
        insert testContact;
        
        // Create test Contract
        Contract testContract = new Contract(
            AccountId = testAccount.Id,
            Status = 'Activated',
            StartDate = System.today(),
            EndDate = System.today().addMonths(12),
            ZVP_Contract_Amount__c = 10000.00
        );
        insert testContract;
        
        // Create test Order Product Summary
        ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c(
            ZVP_Contract__c = testContract.Id,
            ZVP_Start_Date__c = System.today(),
            ZVP_End_Date__c = System.today().addMonths(3),
            ZVP_Total_Price__c = 5000.00,
            ZVP_Quantity__c = 100
        );
        insert ops;
    }
    
    @isTest
    static void testGetPaymentRequest_Success() {
        // Get test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Create test Payment Request
        ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c(
            ZVP_Contract__c = testContract.Id,
            Account__c = testAccount.Id,
            ZVP_One_Time_Charge_Amount__c = 1000.00,
            ZVP_Recurring_Charge_Amount__c = 500.00,
            ChargentOrders__Notes__c = 'Internal notes',
            ZVP_Franchise_Payment_Request_Notes__c = 'External notes'
        );
        insert pr;
        
        // Call the method
        Test.startTest();
        PaymentRequestEditorController.PaymentRequestData result = 
            PaymentRequestEditorController.getPaymentRequest(pr.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals(null, result.paymentRequest, 'Payment Request should not be null');
        System.assertEquals(pr.Id, result.paymentRequest.Id, 'Payment Request ID should match');
        System.assertNotEquals(null, result.contacts, 'Contacts list should not be null');
        System.assert(result.contacts.size() > 0, 'Should have at least one contact');
    }
    
    @isTest
    static void testGetPaymentRequest_InvalidId() {
        // Call with invalid ID
        Test.startTest();
        try {
            PaymentRequestEditorController.getPaymentRequest('invalid-id');
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('not found') || e.getMessage().contains('Error'), 
                'Error message should contain expected text');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetOrderProductSummaries_Success() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.OrderProductSummaryWrapper> result = 
            PaymentRequestEditorController.getOrderProductSummaries(testContract.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should have one Order Product Summary');
        
        PaymentRequestEditorController.OrderProductSummaryWrapper ops = result[0];
        System.assertNotEquals(null, ops.startDate, 'Start date should not be null');
        System.assertEquals(5000.00, ops.totalPrice, 'Total price should match');

    }
    
    @isTest
    static void testGetOrderProductSummaries_NoResults() {
        // Create a contract with no OPS records
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contract emptyContract = new Contract(
            AccountId = testAccount.Id,
            Status = 'Activated',
            StartDate = System.today(),
            EndDate = System.today().addMonths(12)
        );
        insert emptyContract;
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.OrderProductSummaryWrapper> result = 
            PaymentRequestEditorController.getOrderProductSummaries(emptyContract.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should have no Order Product Summaries');
    }
    
    @isTest
    static void testCalculateChargeSchedule_OneTime() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.ChargeScheduleItem> result = 
            PaymentRequestEditorController.calculateChargeSchedule(
                testContract.Id,
                'One Time',
                '',
                1000.00,
                System.today()
            );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, result.size(), 'Should have one charge item');
        System.assertEquals(1000.00, result[0].amount, 'Amount should match');
        System.assert(result[0].description.contains('One Time'), 'Description should mention One Time');
    }
    
    @isTest
    static void testCalculateChargeSchedule_OneTimeRecurring() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.ChargeScheduleItem> result = 
            PaymentRequestEditorController.calculateChargeSchedule(
                testContract.Id,
                'One Time + Recurring',
                'Monthly',
                1000.00,
                System.today()
            );
        Test.stopTest();
        
        // Verify results
        System.assert(result.size() >= 2, 'Should have at least 2 charge items');
        // First should be one-time
        System.assert(result[0].description.contains('One Time'), 'First should be One Time');
        // Second should be recurring
        System.assert(result[1].description.contains('Recurring'), 'Second should be Recurring');
    }
    
    @isTest
    static void testCalculateChargeSchedule_RecurringWeekly() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.ChargeScheduleItem> result = 
            PaymentRequestEditorController.calculateChargeSchedule(
                testContract.Id,
                'Recurring',
                'Weekly',
                400.00,
                System.today()
            );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(4, result.size(), 'Should have 4 weekly charges');
        
        // Verify amounts
        for (PaymentRequestEditorController.ChargeScheduleItem item : result) {
            System.assertEquals(100.00, item.amount, 'Each weekly amount should be 100');
        }
        
        // Verify dates are 7 days apart
        Date firstDate = result[0].chargeDate;
        for (Integer i = 1; i < result.size(); i++) {
            Date expectedDate = firstDate.addDays(7 * i);
            System.assertEquals(expectedDate, result[i].chargeDate, 
                'Dates should be 7 days apart');
        }
    }
    
    @isTest
    static void testCalculateChargeSchedule_RecurringBiWeekly() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.ChargeScheduleItem> result = 
            PaymentRequestEditorController.calculateChargeSchedule(
                testContract.Id,
                'Recurring',
                'BiWeekly',
                400.00,
                System.today()
            );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(2, result.size(), 'Should have 2 bi-weekly charges');
        System.assertEquals(200.00, result[0].amount, 'First amount should be 200');
        System.assertEquals(200.00, result[1].amount, 'Second amount should be 200');
    }
    
    @isTest
    static void testCalculateChargeSchedule_RecurringMonthly() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.ChargeScheduleItem> result = 
            PaymentRequestEditorController.calculateChargeSchedule(
                testContract.Id,
                'Recurring',
                'Monthly',
                900.00,
                System.today()
            );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(3, result.size(), 'Should have 3 monthly charges');
        System.assertEquals(300.00, result[0].amount, 'Each monthly amount should be 300');
    }
    
    @isTest
    static void testCalculateChargeSchedule_RecurringOrderBased() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.ChargeScheduleItem> result = 
            PaymentRequestEditorController.calculateChargeSchedule(
                testContract.Id,
                'Recurring',
                'Order Based',
                500.00,
                System.today()
            );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, result.size(), 'Should have 1 order-based charge');
        System.assertEquals(500.00, result[0].amount, 'Amount should match');
        System.assert(result[0].description.contains('Order-Based'), 'Description should mention Order-Based');
    }
    
    @isTest
    static void testCalculateChargeSchedule_RecurringFlatRecurring() {
        // Get test data
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Call the method
        Test.startTest();
        List<PaymentRequestEditorController.ChargeScheduleItem> result = 
            PaymentRequestEditorController.calculateChargeSchedule(
                testContract.Id,
                'Recurring',
                'Flat Recurring',
                750.00,
                System.today()
            );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, result.size(), 'Should have 1 flat recurring charge');
        System.assertEquals(750.00, result[0].amount, 'Amount should match');
        System.assert(result[0].description.contains('Flat Recurring'), 'Description should mention Flat Recurring');
    }
    
    @isTest
    static void testUpdatePaymentRequest_Success() {
        // Get test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Create test Payment Request
        ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c(
            ZVP_Contract__c = testContract.Id,
            Account__c = testAccount.Id,
            ZVP_One_Time_Charge_Amount__c = 0,
            ZVP_Recurring_Charge_Amount__c = 0
        );
        insert pr;
        
        // Call the method
        Test.startTest();
        PaymentRequestEditorController.updatePaymentRequest(
            pr.Id,
            'One Time',
            '',
            1500.00,
            0,
            'Internal test notes',
            'External test notes',
            false,
            ''
        );
        Test.stopTest();
        
        // Verify the update
        ChargentOrders__Payment_Request__c updatedPr = [
            SELECT ZVP_One_Time_Charge_Amount__c, ZVP_Recurring_Charge_Amount__c,
                   ChargentOrders__Notes__c, ZVP_Franchise_Payment_Request_Notes__c
            FROM ChargentOrders__Payment_Request__c
            WHERE Id = :pr.Id
        ];
        
        System.assertEquals(1500.00, updatedPr.ZVP_One_Time_Charge_Amount__c, 'One-time amount should be updated');
        System.assertEquals(0, updatedPr.ZVP_Recurring_Charge_Amount__c, 'Recurring amount should be 0');
        System.assertEquals('Internal test notes', updatedPr.ChargentOrders__Notes__c, 'Internal notes should be updated');
        System.assertEquals('External test notes', updatedPr.ZVP_Franchise_Payment_Request_Notes__c, 'External notes should be updated');
    }
    
    @isTest
    static void testUpdatePaymentRequest_WithRecurring() {
        // Get test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Create test Payment Request
        ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c(
            ZVP_Contract__c = testContract.Id,
            Account__c = testAccount.Id
        );
        insert pr;
        
        // Call the method
        Test.startTest();
        PaymentRequestEditorController.updatePaymentRequest(
            pr.Id,
            'Recurring',
            'Monthly',
            0,
            2000.00,
            'Internal notes',
            'External notes',
            false,
            ''
        );
        Test.stopTest();
        
        // Verify the update
        ChargentOrders__Payment_Request__c updatedPr = [
            SELECT ZVP_One_Time_Charge_Amount__c, ZVP_Recurring_Charge_Amount__c
            FROM ChargentOrders__Payment_Request__c
            WHERE Id = :pr.Id
        ];
        
        System.assertEquals(0, updatedPr.ZVP_One_Time_Charge_Amount__c, 'One-time amount should be 0');
        System.assertEquals(2000.00, updatedPr.ZVP_Recurring_Charge_Amount__c, 'Recurring amount should be updated');
    }
    
    @isTest
    static void testSendPaymentRequestEmail_Success() {
        // Get test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        Contact testContact = [SELECT Id, Email FROM Contact LIMIT 1];
        
        // Create test Payment Request
        ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c(
            ZVP_Contract__c = testContract.Id,
            Account__c = testAccount.Id,
            ZVP_Franchise_Payment_Request_Notes__c = 'Test notes for email'
        );
        insert pr;
        
        // Create schedule items
        List<PaymentRequestEditorController.ChargeScheduleItem> scheduleItems = 
            new List<PaymentRequestEditorController.ChargeScheduleItem>();
        
        PaymentRequestEditorController.ChargeScheduleItem item1 = 
            new PaymentRequestEditorController.ChargeScheduleItem();
        item1.chargeDate = System.today();
        item1.amount = 1000.00;
        item1.description = 'First Charge';
        scheduleItems.add(item1);
        
        PaymentRequestEditorController.ChargeScheduleItem item2 = 
            new PaymentRequestEditorController.ChargeScheduleItem();
        item2.chargeDate = System.today().addDays(30);
        item2.amount = 500.00;
        item2.description = 'Second Charge';
        scheduleItems.add(item2);
        
        // Call the method
        Test.startTest();
        PaymentRequestEditorController.sendPaymentRequestEmail(
            pr.Id,
            testContact.Id,
            scheduleItems
        );
        Test.stopTest();
        
        // Verify email was sent
        System.assertEquals(1, Limits.getEmailInvocations(), 'One email should have been sent');
    }
    
    @isTest
    static void testSendPaymentRequestEmail_InvalidContact() {
        // Get test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        
        // Create test Payment Request
        ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c(
            ZVP_Contract__c = testContract.Id,
            Account__c = testAccount.Id
        );
        insert pr;
        
        // Call with invalid contact ID
        Test.startTest();
        try {
            List<PaymentRequestEditorController.ChargeScheduleItem> scheduleItems = 
                new List<PaymentRequestEditorController.ChargeScheduleItem>();
            
            PaymentRequestEditorController.sendPaymentRequestEmail(
                pr.Id,
                'invalid-contact-id',
                scheduleItems
            );
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Error'), 'Should have error message');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testChargeScheduleItemWrapper() {
        // Create a charge schedule item
        PaymentRequestEditorController.ChargeScheduleItem item = 
            new PaymentRequestEditorController.ChargeScheduleItem();
        
        item.chargeDate = System.today();
        item.amount = 1000.00;
        item.description = 'Test Charge';
        
        // Verify the wrapper
        System.assertEquals(System.today(), item.chargeDate, 'Charge date should match');
        System.assertEquals(1000.00, item.amount, 'Amount should match');
        System.assertEquals('Test Charge', item.description, 'Description should match');
    }
    
    @isTest
    static void testOrderProductSummaryWrapper() {
        // Create an order product summary wrapper
        PaymentRequestEditorController.OrderProductSummaryWrapper wrapper = 
            new PaymentRequestEditorController.OrderProductSummaryWrapper();
        
        wrapper.id = 'test-id';
        wrapper.name = 'Test OPS';
        wrapper.startDate = System.today();
        wrapper.endDate = System.today().addMonths(1);
        wrapper.totalPrice = 5000.00;
        wrapper.productCode = 'TESTPROD';

        
        // Verify the wrapper
        System.assertEquals('test-id', wrapper.id, 'ID should match');
        System.assertEquals('Test OPS', wrapper.name, 'Name should match');
        System.assertEquals(5000.00, wrapper.totalPrice, 'Total price should match');

    }
    
    @isTest
    static void testPaymentRequestDataWrapper() {
        // Get test data
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contract testContract = [SELECT Id FROM Contract LIMIT 1];
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        
        // Create test Payment Request
        ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c(
            ZVP_Contract__c = testContract.Id,
            Account__c = testAccount.Id
        );
        insert pr;
        
        // Create wrapper
        PaymentRequestEditorController.PaymentRequestData data = 
            new PaymentRequestEditorController.PaymentRequestData();
        
        data.paymentRequest = pr;
        data.contractId = testContract.Id;
        data.accountId = testAccount.Id;
        data.contacts = new List<Contact> { testContact };
        
        // Verify the wrapper
        System.assertNotEquals(null, data.paymentRequest, 'Payment request should not be null');
        System.assertEquals(testContract.Id, data.contractId, 'Contract ID should match');
        System.assertEquals(testAccount.Id, data.accountId, 'Account ID should match');
        System.assertEquals(1, data.contacts.size(), 'Should have one contact');
    }
}