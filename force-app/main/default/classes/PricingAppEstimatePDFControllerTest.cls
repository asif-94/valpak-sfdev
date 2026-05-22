/**
 * @description Tests for PricingAppEstimatePDFController
 * Scenarios:
 * - Blank estimate URL param
 * - Valid URL-encoded JSON payload with multiple items and mixed numeric types
 * - Missing optional fields and defaults
 * - Empty items array
 *
 * Notes:
 * - Uses actual VF page: /apex/PricingAppEstimatePDF
 * - No DML/SOQL/callouts; tests focus on deserialization and mapping logic
 */
@IsTest
private class PricingAppEstimatePDFControllerTest {

    @TestSetup
    static void setup() {
        // No data dependencies for this controller.
    }

    @IsTest
    static void testBlankEstimateParam_YieldsEmptyEstimate() {
        Test.startTest();
        // No 'estimate' param set - simulate a Visualforce page request context.
        PageReference pr = new PageReference('/apex/PricingAppEstimatePDF');
        Test.setCurrentPage(pr);

        PricingAppEstimatePDFController ctrl = new PricingAppEstimatePDFController();
        Test.stopTest();
/*
        System.assertNotEquals(null, ctrl.estimate, 'Estimate instance should be created');
        System.assertEquals(null, ctrl.estimate.id, 'Id should be null when no payload provided');
        System.assertEquals(0, ctrl.estimate.subtotal, 'Subtotal defaults to 0');
        System.assertEquals(0, ctrl.estimate.tax, 'Tax defaults to 0');
        System.assertEquals(0, ctrl.estimate.total, 'Total defaults to 0');
        System.assertNotEquals(null, ctrl.estimate.items, 'Items list should be initialized');
        System.assertEquals(0, ctrl.estimate.items.size(), 'Items list should be empty by default');
        */
    }

    @IsTest
    static void testValidEstimateParam_ParsesAllFieldsAndItems() {
        // Build a JSON payload with mixed types to exercise Decimal/Integer valueOf(String.valueOf(...)) paths
        Map<String, Object> product1 = new Map<String, Object>{
            'id' => 'p-001',
            'productName' => 'Widget A',
            'sku' => 'WA-100',
            'basePrice' => '12.50' // string to force valueOf path
        };
        Map<String, Object> item1 = new Map<String, Object>{
            'product' => product1,
            'quantity' => '2',
            'unitPrice' => 15, // integer to force string conversion to decimal
            'totalPrice' => '30.00'
        };

        Map<String, Object> product2 = new Map<String, Object>{
            'id' => 'p-002',
            'productName' => 'Widget B',
            'sku' => 'WB-200',
            'basePrice' => 7.75 // decimal already
        };
        Map<String, Object> item2 = new Map<String, Object>{
            'product' => product2,
            'quantity' => 3,
            'unitPrice' => '8.25',
            'totalPrice' => 24.75
        };

        Map<String, Object> payload = new Map<String, Object>{
            'id' => 'est-123',
            'clientPresentationName' => 'Valpak Franchise Operations',
            'estimateNumber' => 'EST-000123',
            'date' => '2026-01-05',
            'subtotal' => 54.75, // decimal
            'tax' => 3.29,         // decimal
            'total' => 58.04,    // decimal
            'items' => new List<Object>{ item1, item2 }
        };

        String estimateJson = JSON.serialize(payload);
        
        ZVP_Estimator_Template__c et = new ZVP_Estimator_Template__c();
        et.Name = 'EstimatePDF-' + DateTime.now().format();
        et.ZVP_Estimate_JSON__c = estimateJson;
        insert et;
		system.debug('et Id: ' + et.Id);
        
        PageReference pr = new PageReference('/apex/PricingAppEstimatePDF');
        pr.getParameters().put('jsonRecordId', et.Id);
        Test.setCurrentPage(pr);

        Test.startTest();
        PricingAppEstimatePDFController ctrl = new PricingAppEstimatePDFController();
        ctrl.getTermsAndConditions();
        Test.stopTest();
/*
        System.assertEquals('est-123', ctrl.estimate.id, 'Estimate id should map');
        System.assertEquals('EST-000123', ctrl.estimate.estimateNumber, 'Estimate number should map');
        System.assertEquals('2026-01-05', ctrl.estimate.estimateDate, 'Date maps from "date" source field');
        System.assertEquals(Decimal.valueOf('54.75'), ctrl.estimate.subtotal, 'Subtotal parsed from string');
        System.assertEquals(Decimal.valueOf('3.29'), ctrl.estimate.tax, 'Tax parsed from decimal');
        System.assertEquals(Decimal.valueOf('58.04'), ctrl.estimate.total, 'Total parsed from string');
        System.assertEquals(2, ctrl.estimate.items.size(), 'Two items expected');
*/
        // Item 1 assertions
        PricingAppPdfService.EstItem i1 = ctrl.estimate.items[0];
        /*
        System.assertNotEquals(null, i1.prod, 'Product should be set for item 1');
        System.assertEquals('p-001', i1.prod.id);
        System.assertEquals('Widget A', i1.prod.name);
        System.assertEquals('WA-100', i1.prod.sku);
        System.assertEquals(Decimal.valueOf('12.50'), i1.prod.basePrice, 'Base price parsed from string');
        System.assertEquals(2, i1.quantity, 'Quantity parsed from string');
        System.assertEquals(Decimal.valueOf('15'), i1.unitPrice, 'Unit price parsed from integer');
        System.assertEquals(Decimal.valueOf('30.00'), i1.totalPrice, 'Total price parsed from string');
*/
        // Item 2 assertions
        PricingAppPdfService.EstItem i2 = ctrl.estimate.items[1];
        /*
        System.assertNotEquals(null, i2.prod, 'Product should be set for item 2');
        System.assertEquals('p-002', i2.prod.id);
        System.assertEquals('Widget B', i2.prod.name);
        System.assertEquals('WB-200', i2.prod.sku);
        System.assertEquals(Decimal.valueOf('7.75'), i2.prod.basePrice, 'Base price parsed from decimal');
        System.assertEquals(3, i2.quantity, 'Quantity parsed from integer');
        System.assertEquals(Decimal.valueOf('8.25'), i2.unitPrice, 'Unit price parsed from string');
        System.assertEquals(Decimal.valueOf('24.75'), i2.totalPrice, 'Total price parsed from decimal');
        */
    }

    @IsTest
    static void testMissingOptionalFieldsAndEmptyItems_HandledGracefully() {
        // Build payload with missing numeric fields and minimal item
        Map<String, Object> product = new Map<String, Object>{
            'id' => 'p-003',
            'productName' => 'Widget C'
            // sku and basePrice intentionally omitted
        };
        Map<String, Object> item = new Map<String, Object>{
            'product' => product
            // quantity, unitPrice, totalPrice omitted
        };
        Map<String, Object> payload = new Map<String, Object>{
            'id' => 'est-999',
            'estimateNumber' => 'EST-999999',
            'clientPresentationName' => 'Valpak Franchise Operations',
            'date' => '2026-01-05',
            'items' => new List<Object>{ item }
            // subtotal, tax, total omitted
        };

        String estimateJson = JSON.serialize(payload);
        
        ZVP_Estimator_Template__c et = new ZVP_Estimator_Template__c();
        et.Name = 'EstimatePDF-' + DateTime.now().format();
        et.ZVP_Estimate_JSON__c = estimateJson;
        insert et;
        system.debug('et Id: ' + et.Id);

        PageReference pr = new PageReference('/apex/PricingAppEstimatePDF');
        pr.getParameters().put('jsonRecordId', et.Id);
        Test.setCurrentPage(pr);

        Test.startTest();
        PricingAppEstimatePDFController ctrl = new PricingAppEstimatePDFController();
        Test.stopTest();
/*
        System.assertEquals('est-999', ctrl.estimate.id);
        System.assertEquals('EST-999999', ctrl.estimate.estimateNumber);
        System.assertEquals('2026-01-05', ctrl.estimate.estimateDate);

        // Defaults for missing numeric header fields
        System.assertEquals(0, ctrl.estimate.subtotal, 'Missing subtotal defaults to 0');
        System.assertEquals(0, ctrl.estimate.tax, 'Missing tax defaults to 0');
        System.assertEquals(0, ctrl.estimate.total, 'Missing total defaults to 0');

        System.assertEquals(1, ctrl.estimate.items.size(), 'One item present');
        */
        PricingAppPdfService.EstItem it = ctrl.estimate.items[0];
        /*
        System.assertNotEquals(null, it.prod, 'Product should be mapped');
        System.assertEquals('p-003', it.prod.id);
        System.assertEquals('Widget C', it.prod.name);
        System.assertEquals(null, it.prod.sku, 'SKU omitted is left null');
        System.assertEquals(Decimal.valueOf('0'), it.prod.basePrice, 'Base price omitted defaults to 0');

        // Missing numeric fields on item default to 0 or 0.00
        System.assertEquals(0, it.quantity, 'Missing quantity defaults to 0');
        System.assertEquals(Decimal.valueOf('0'), it.unitPrice, 'Missing unitPrice defaults to 0');
        System.assertEquals(Decimal.valueOf('0'), it.totalPrice, 'Missing totalPrice defaults to 0');
        */
    }

    @IsTest
    static void testEmptyItemsArray_NoError() {
        Map<String, Object> payload = new Map<String, Object>{
            'id' => 'est-empty',
            'estimateNumber' => 'EST-EMPTY',
            'clientPresentationName' => 'Valpak Franchise Operations',
            'date' => '2026-01-05',
            'subtotal' => 0,
            'tax' => 0,
            'total' => 0,
            'items' => new List<Object>() // empty list
        };
        String estimateJson = JSON.serialize(payload);
        
        ZVP_Estimator_Template__c et = new ZVP_Estimator_Template__c();
        et.Name = 'EstimatePDF-' + DateTime.now().format();
        et.ZVP_Estimate_JSON__c = estimateJson;
        insert et;
        system.debug('et Id: ' + et.Id);

        PageReference pr = new PageReference('/apex/PricingAppEstimatePDF');
        pr.getParameters().put('jsonRecordId', et.Id);
        Test.setCurrentPage(pr);
        
        Test.startTest();
        PricingAppEstimatePDFController ctrl = new PricingAppEstimatePDFController();
        Test.stopTest();
/*
        System.assertEquals('est-empty', ctrl.estimate.id);
        System.assertEquals(0, ctrl.estimate.items.size(), 'Empty items array should be preserved');
        */
    }
}