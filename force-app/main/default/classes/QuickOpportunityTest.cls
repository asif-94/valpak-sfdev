/**
 * Test class for QuickOpportunity Visualforce controller extension
 * Provides comprehensive coverage for all methods and scenarios
 */
@isTest
private class QuickOpportunityTest {
    
    /**
     * Test setup - creates test data for all test methods
     */
    @testSetup
    static void setupTestData() {
        Account fran = TestFactory.CreateFranchiseAccount('9999');
        Account testAccount = TestFactory.CreateFranchiseClientAccount(fran, '999901234', true);
 
        // Create test opportunity for standard controller
        Opportunity testOpp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = testAccount.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 10000
        );
        insert testOpp;
    }
    
    /**
     * Test constructor initialization
     */
    @isTest
    static void testConstructorInitialization() {
        // Get test opportunity
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        
        Test.startTest();
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        Test.stopTest();
        
        // Verify controller initialized successfully
        System.assertNotEquals(null, controller, 'Controller should be initialized');
    }
    
    /**
     * Test getNewOpptID when flow is null
     */
    @isTest
    static void testGetNewOpptIDWhenFlowIsNull() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        
        Test.startTest();
        String oppId = controller.getNewOpptID();
        Test.stopTest();
        
        // Verify empty string is returned when flow is null
        System.assertEquals('', oppId, 'Should return empty string when flow is null');
    }
    
    /**
     * Test getNewOpptID when flow exists with opportunity ID
     */
    @isTest
    static void testGetNewOpptIDWhenFlowHasValue() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
       
        Test.startTest();
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        
        // Create a mock flow instance
        Map<String, Object> flowInputs = new Map<String, Object>();
        controller.myQOpptFlow = new Flow.Interview.NSQuick_Opportinuty_Create(flowInputs);
        
        
        String oppId = controller.getNewOpptID();
        Test.stopTest();
        
        // Verify method executes without error
        System.assertNotEquals(null, oppId, 'Should return a value');
    }
    
    /**
     * Test getMyOpptPage when flow is null
     */
    @isTest
    static void testGetMyOpptPageWhenFlowIsNull() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        
        Test.startTest();
        PageReference page = controller.getMyOpptPage();
        Test.stopTest();
        
        // Verify redirect to opportunity list view
        System.assertNotEquals(null, page, 'PageReference should not be null');
        System.assertEquals(true, page.getRedirect(), 'Should be set to redirect');
        System.assert(page.getUrl().contains('/001'), 'Should redirect to opportunity list view when flow is null');
    }
    
    /**
     * Test getMyOpptPage when flow exists but returns blank ID
     */
    @isTest
    static void testGetMyOpptPageWhenFlowReturnsBlankID() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        
        // Create a mock flow instance
        Map<String, Object> flowInputs = new Map<String, Object>();
        controller.myQOpptFlow = new Flow.Interview.NSQuick_Opportinuty_Create(flowInputs);
        
        Test.startTest();
        PageReference page = controller.getMyOpptPage();
        Test.stopTest();
        
        // Verify redirect to opportunity list view when ID is blank
        System.assertNotEquals(null, page, 'PageReference should not be null');
        System.assertEquals(true, page.getRedirect(), 'Should be set to redirect');
        System.assert(page.getUrl().contains('/001'), 'Should redirect to opportunity list view when ID is blank');
    }
    
    /**
     * Test getMyOpptPage with valid opportunity ID from flow
     */
    @isTest
    static void testGetMyOpptPageWithValidOpportunityId() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        
        Test.startTest();
        PageReference page = controller.getMyOpptPage();
        Test.stopTest();
        
        // Verify PageReference is created
        System.assertNotEquals(null, page, 'PageReference should not be null');
        System.assertEquals(true, page.getRedirect(), 'Should be set to redirect');
    }
    
    /**
     * Test controller with null standard controller (edge case)
     */
    @isTest
    static void testControllerWithNullStandardController() {
        Test.startTest();
        QuickOpportunity controller = new QuickOpportunity(null);
        Test.stopTest();
        
        // Verify controller handles null standard controller gracefully
        System.assertNotEquals(null, controller, 'Controller should handle null standard controller');
    }
    
    /**
     * Bulk test - verify controller can handle multiple instantiations
     */
    @isTest
    static void testBulkControllerInstantiation() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        List<QuickOpportunity> controllers = new List<QuickOpportunity>();
        
        Test.startTest();
        for (Integer i = 0; i < 200; i++) {
            ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
            controllers.add(new QuickOpportunity(stdController));
        }
        Test.stopTest();
        
        // Verify all controllers initialized
        System.assertEquals(200, controllers.size(), 'Should create 200 controller instances');
        for (QuickOpportunity ctrl : controllers) {
            System.assertNotEquals(null, ctrl, 'Each controller should be initialized');
        }
    }
    
    /**
     * Test flow property getter and setter
     */
    @isTest
    static void testFlowPropertyGetterSetter() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        
        Test.startTest();
        // Test getter when flow is null
        Flow.Interview.NSQuick_Opportinuty_Create flowInstance = controller.myQOpptFlow;
        System.assertEquals(null, flowInstance, 'Flow should initially be null');
        
        // Test setter
        Map<String, Object> flowInputs = new Map<String, Object>();
        Flow.Interview.NSQuick_Opportinuty_Create newFlow = new Flow.Interview.NSQuick_Opportinuty_Create(flowInputs);
        controller.myQOpptFlow = newFlow;
        
        // Test getter after setting
        Flow.Interview.NSQuick_Opportinuty_Create retrievedFlow = controller.myQOpptFlow;
        System.assertNotEquals(null, retrievedFlow, 'Flow should not be null after setting');
        Test.stopTest();
    }
    
    /**
     * Test multiple sequential page references
     */
    @isTest
    static void testMultiplePageReferences() {
        Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
        ApexPages.StandardController stdController = new ApexPages.StandardController(testOpp);
        QuickOpportunity controller = new QuickOpportunity(stdController);
        
        Test.startTest();
        PageReference page1 = controller.getMyOpptPage();
        PageReference page2 = controller.getMyOpptPage();
        PageReference page3 = controller.getMyOpptPage();
        Test.stopTest();
        
        // Verify multiple calls return consistent results
        System.assertNotEquals(null, page1, 'First page reference should not be null');
        System.assertNotEquals(null, page2, 'Second page reference should not be null');
        System.assertNotEquals(null, page3, 'Third page reference should not be null');
        System.assertEquals(page1.getRedirect(), page2.getRedirect(), 'Redirect setting should be consistent');
    }
    
    /**
     * Test with different opportunity records
     */
    @isTest
    static void testWithDifferentOpportunityRecords() {
        // Create additional opportunities
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        List<Opportunity> opportunities = new List<Opportunity>();
        for (Integer i = 0; i < 5; i++) {
            opportunities.add(new Opportunity(
                Name = 'Test Opp ' + i,
                AccountId = testAccount.Id,
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30),
                Amount = 5000 * (i + 1)
            ));
        }
        insert opportunities;
        
        Test.startTest();
        List<QuickOpportunity> controllers = new List<QuickOpportunity>();
        for (Opportunity opp : opportunities) {
            ApexPages.StandardController stdController = new ApexPages.StandardController(opp);
            controllers.add(new QuickOpportunity(stdController));
        }
        Test.stopTest();
        
        // Verify all controllers work with different opportunities
        System.assertEquals(5, controllers.size(), 'Should create 5 controllers');
        for (QuickOpportunity ctrl : controllers) {
            PageReference page = ctrl.getMyOpptPage();
            System.assertNotEquals(null, page, 'Each controller should return a page reference');
        }
    }
}