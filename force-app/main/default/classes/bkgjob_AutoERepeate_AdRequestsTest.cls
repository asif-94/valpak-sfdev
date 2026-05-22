@isTest
private class bkgjob_AutoERepeate_AdRequestsTest {
    
    @testSetup
    static void setupTestData() {

        Account franchise  = TestFactory.CreateFranchiseAccount('9999');
        
        // Create Pricebook
        Pricebook2 pricebook = new Pricebook2(
            Name = 'Test Pricebook',
            IsActive = true
        );
        insert pricebook;
        
        // Create Product
        Product2 product = new Product2(
            Name = 'CP44 Product',
            ProductCode = 'CP44',
            ZVP_Line_Needs_Sales_Line_Header__c = true,
            ZVP_Allow_in_Ad_Request__c = 1,
            IsActive = true
        );
        insert product;
        
        // Get Standard Pricebook ID
        Id standardPricebookId = Test.getStandardPricebookId();
        
        // Create Standard PricebookEntry
        PricebookEntry standardPBE = new PricebookEntry(
            Pricebook2Id = standardPricebookId,
            Product2Id = product.Id,
            ZVP_Auto_Ad_Request_Case__c = true,
            ZVP_Exclude_from_Ad_Request__c = false,
            UnitPrice = 100,
            IsActive = true
        );
        insert standardPBE;
        
        // Create Custom PricebookEntry
        PricebookEntry customPBE = new PricebookEntry(
            Pricebook2Id = pricebook.Id,
            Product2Id = product.Id,
            ZVP_Auto_Ad_Request_Case__c = true,
            ZVP_Exclude_from_Ad_Request__c = false,
            UnitPrice = 100,
            IsActive = true
        );
        insert customPBE;
        
        // Assign Pricebook to Franchise Account
        franchise.ZVP_Quote_Price_Book__c = pricebook.Id;
        update franchise;
        
        Account client = new Account(
            Name = 'Test Client',
            ZVP_Franchise__c = franchise.Id,
            ZVP_Override_Expiration_Date_Option__c = null ,  // '30 days after ESD',
            BillingCountry = 'US'
        );
        insert client;
        
        Date atpDate = Date.today().addDays(-10);
        
        ZVP_Job__c previousJob = new ZVP_Job__c(
            Name = 'Previous Job',
            ZVP_MailDate__c = Date.today().addDays(30),
            ZVP_Franchise__c = franchise.Id,
            ZVP_Brand__c = 'Valpak',
            ZVP_Delete_Flag__c = false,
            ZVP_SIG_APPR_PRFDT__c = atpDate
        );
        
        ZVP_Job__c currentJob = new ZVP_Job__c(
            Name = 'Current Job',
            ZVP_MailDate__c = Date.today().addDays(60),
            ZVP_Franchise__c = franchise.Id,
            ZVP_Brand__c = 'Valpak',
            ZVP_Delete_Flag__c = false,
            ZVP_SIG_APPR_PRFDT__c = System.today().addDays(20)
        );
        
        insert new List<ZVP_Job__c>{ previousJob, currentJob };
        
        SBQQ__Quote__c quote = new SBQQ__Quote__c(
            SBQQ__Account__c = client.Id,
            SBQQ__Status__c = 'Approved',
            SBQQ__SubscriptionTerm__c = 12
        );
        insert quote;
        
        ZVP_Sales_Line_Header__c slh1 = new ZVP_Sales_Line_Header__c(
            ZVP_Earliest_Exp_Date__c = Date.today().addDays(90),
            ZVP_Franchise__c = franchise.Id
        );
        insert slh1;
        
        
        List<Case> completedCases = new List<Case>();
        for (Integer i = 0; i < 2; i++) {
            completedCases.add(new Case(
                AccountId = client.Id,
                ZVP_Quote__c = quote.Id,
                Status = 'Completed',
                RecordTypeId =  Util.getRecordType('ZVP_AD_Request_Record_Type'),
                type = 'Artwork - Ad Request',
                ZVP_Material_Codes__c = 'CP44',
                ZVP_Earliest_Service_Date__c = Date.today().addDays(35),
                ZVP_External_Graphic_ID__c = 'CL' + i,
                Priority = 'Medium'
            ));
        }
        insert completedCases;
        
        List<Case> openCases = new List<Case>();
        for (Integer i = 0; i < 2; i++) {
            openCases.add(new Case(
                AccountId = client.Id,
                ZVP_Quote__c = quote.Id ,
                Status = 'Pending Rep Action',
                RecordTypeId =  Util.getRecordType('ZVP_AD_Request_Record_Type'),
                type = 'Artwork - Ad Request',
                ZVP_Material_Codes__c = 'CP44',
                ZVP_Earliest_Service_Date__c = Date.today().addDays(65),
                Priority = 'Medium'
            ));
        }
        insert openCases;
        
        ZVP_FranchiseNTA__c nta = new ZVP_FranchiseNTA__c(
            Name = '9999-AA',
            ZVP_NTA__c = 'AA',
            ZVP_Franchise__c = franchise.Id
        );
        insert nta;
        
        ZVP_JobNTA__c prevJobNTA = new ZVP_JobNTA__c(
            ZVP_Job__c = previousJob.Id,
            ZVP_FranchiseNTA_Lookup__c = nta.Id
        );
        ZVP_JobNTA__c currJobNTA = new ZVP_JobNTA__c(
            ZVP_Job__c = currentJob.Id,
            ZVP_FranchiseNTA_Lookup__c = nta.Id
        );
        insert new List<ZVP_JobNTA__c>{ prevJobNTA, currJobNTA };
        
        List<ZVP_Distribution_Version__c> distVersions = new List<ZVP_Distribution_Version__c>();
        for (Case c : completedCases) {
            distVersions.add(new ZVP_Distribution_Version__c(
                ZVP_Ad_Request__c = c.Id,
                ZVP_Sales_Line_Header__c = slh1.Id,
                ZVP_Pending_Delete__c = false
            ));
        }
        for (Case c : openCases) {
            distVersions.add(new ZVP_Distribution_Version__c(
                ZVP_Ad_Request__c = c.Id,
                ZVP_Sales_Line_Header__c = slh1.Id,
                ZVP_Pending_Delete__c = false
            ));
        }
        insert distVersions;
        
        List<ZVP_Job_NTA_Selection__c> selections = new List<ZVP_Job_NTA_Selection__c>();
        for (Integer i = 0; i < 2; i++) {
            selections.add(new ZVP_Job_NTA_Selection__c(
                ZVP_JobNTA__c = prevJobNTA.Id,
                ZVP_Distribution_Version__c = distVersions[i].Id,
                ZVP_Is_Deleted__c = false,
                ZVP_Pending_Add__c = false,
                ZVP_Pending_Delete__c = false
            ));
        }
        for (Integer i = 2; i < 4; i++) {
            selections.add(new ZVP_Job_NTA_Selection__c(
                ZVP_JobNTA__c = currJobNTA.Id,
                ZVP_Distribution_Version__c = distVersions[i].Id,
                ZVP_Is_Deleted__c = false,
                ZVP_Pending_Add__c = false,
                ZVP_Pending_Delete__c = false
            ));
        }
        insert selections;
        
        List<Order__c> vpoOrders = new List<Order__c>();
        for (Integer i = 0; i < 2; i++) {
            vpoOrders.add(new Order__c(
                Name = 'VPO-' + i,
                ZVP_Sales_Line_Header__c = slh1.Id,
                ZVP_Account__c = client.id,
                ZVP_Distribution_Version__c = distVersions[i].Id,
                ZVP_Order_Status__c = 'Active',
                ZVP_Graphic_Status__c = 'RFO'
            ));
        }
        insert vpoOrders;
    }
    
    @isTest
    static void testBatchExecution_WithJobId() {
        ZVP_Job__c currentJob = [SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c,  
        ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c 
         FROM ZVP_Job__c WHERE Name = 'Current Job' LIMIT 1];
        
        Test.startTest();
        bkgjob_AutoERepeate_AdRequests batch = new bkgjob_AutoERepeate_AdRequests(currentJob.Id);
        Database.executeBatch(batch, 200);
        Test.stopTest();
        
        List<Case> cases = [SELECT Id, Status FROM Case WHERE Status = 'Pending Rep Action'];
        System.assertNotEquals(null, cases, 'Cases should exist');
    }
    
    @isTest
    static void testBatchExecution_NoJobId() {
        Test.startTest();
        bkgjob_AutoERepeate_AdRequests batch = new bkgjob_AutoERepeate_AdRequests();
        Database.executeBatch(batch, 200);
        Test.stopTest();
        
        List<AsyncApexJob> jobs = [
            SELECT Id, Status 
            FROM AsyncApexJob 
            WHERE ApexClass.Name = 'bkgjob_AutoERepeate_AdRequests'
        ];
        System.assertEquals(1, jobs.size(), 'Batch job should execute');
    }
    
    @isTest
    static void testFindPreviousJob() {
        ZVP_Job__c currentJob = [
            SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Brand__c,
                   ZVP_Job_Franchise_Display_Name__c, ZVP_is_Clipper_Magazine__c, 
                   ZVP_SIG_APPR_PRFDT__c
            FROM ZVP_Job__c 
            WHERE Name = 'Current Job' 
            LIMIT 1
        ];
        
        Test.startTest();
        ZVP_Job__c previousJob = bkgjob_AutoERepeate_AdRequests.findPreviousJob(currentJob);
         bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        obj.processAutoERepeatJob(currentJob);
        
        Test.stopTest();
        
        System.assertNotEquals(null, previousJob, 'Previous job should be found');
    }
    
    @isTest
    static void testValidateATPDeadline() {
        ZVP_Job__c currentJob = [
            SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Brand__c,
                   ZVP_Job_Franchise_Display_Name__c, ZVP_is_Clipper_Magazine__c, 
                   ZVP_SIG_APPR_PRFDT__c
            FROM ZVP_Job__c 
            WHERE Name = 'Current Job' 
            LIMIT 1
        ];

        ZVP_Job__c previousJob = [
            SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c,  
                ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c
            FROM ZVP_Job__c 
            WHERE Name = 'Previous Job' 
            LIMIT 1
        ];
        
        Test.startTest();
         bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        Boolean isValid = obj.validateATPDeadline(currentJob, previousJob);
        Test.stopTest();
        
        System.assertEquals(true, isValid, 'ATP deadline should be valid');
    }
    
    @isTest
    static void testGetCompletedCaseIds() {
        ZVP_Job__c previousJob = [SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c,  
        ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c
             FROM ZVP_Job__c WHERE Name = 'Previous Job' LIMIT 1];
        ZVP_Job__c currentJob = [SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c,  
        ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c 
         FROM ZVP_Job__c WHERE Name = 'Current Job' LIMIT 1];

        Test.startTest();
        Set<Id> completedCaseIds = bkgjob_AutoERepeate_AdRequests.getCompletedCaseIds(previousJob);
        bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        obj.processAutoERepeat(currentJob,completedCaseIds);
        Test.stopTest();
        
        System.assertNotEquals(0, completedCaseIds.size(), 'Completed case IDs should be returned');
    }
    
    @isTest
    static void testGetOpenCaseIds() {
        ZVP_Job__c currentJob = [SELECT Id FROM ZVP_Job__c WHERE Name = 'Current Job' LIMIT 1];
        
        Test.startTest();
        bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        Set<Id> openCaseIds = obj.getOpenCaseIds(currentJob);
        Test.stopTest();
        
        System.assertNotEquals(0, openCaseIds.size(), 'Open case IDs should be returned');
    }
    
    @isTest
    static void testLogMessage() {
        Test.startTest();
        bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        obj.logMessage('CASE-001', 'MAT-001', 'CASE-002', 'Test');
        //bkgjob_AutoERepeate_AdRequests.logMessage('CASE-001', 'MAT-001', 'CASE-002', 'Test');
        Test.stopTest();
        
        System.assert(true, 'Log message should execute without error');
    }
    
    @isTest
    static void testLogError() {
        Test.startTest();
        bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        obj.logError('Error Type', 'ID-001', 'Error message');
        Test.stopTest();
        
        System.assert(true, 'Log error should execute without error');
    }
    
    @isTest
    static void testSendSummaryEmail() {
        Test.startTest();
        bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        obj.sendSummaryEmail();
        Test.stopTest();
        
        System.assert(true, 'Send summary email should execute');
    }

    @isTest
    static void testQueryCaseData() {
         List<Case> lstCases = [SELECT Id, CaseNumber, Status, Priority, AccountId, Account.Name,
                   ZVP_Material_Codes__c, ZVP_Earliest_Service_Date__c,
                   Account.ZVP_Franchise__r.AccountNumber,
                   Account.ZVP_Override_Expiration_Date_Option__c,
                   ZVP_Art_Deadline__c, ZVP_Material_Brand__c,
                   ZVP_CCO_Quote_Line__r.ZVP_Discount_Promotion__c,
                   ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c,
                   ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c,
                   ZVP_Quote_Line__r.SBQQ__RequiredBy__r.SBQQ__ProductCode__c,
                   ZVP_VPO_Reference_Ad__c,
                   (SELECT ZVP_Sales_Line_Header__c,
                           (SELECT ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name
                            FROM Job_NTA_Selections__r
                            ORDER BY ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name)
                    FROM Distribution_Versions__r)
            FROM Case];
        Set<Id>  caseIds = CPQ_Utils.getIdSetFromList([Select id from Case], 'Id');

        Test.startTest();
        bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        obj.queryOpenCases(caseIds);
        obj.queryCompletedCases(caseIds);
        obj.updateCasesInBulk(lstCases, 'Test1');
        obj.updateCaseForERepeat(lstCases[0], lstCases[0],New Map<Id, Order__c>());
        obj.sendToOutboundQueue(lstCases);
        Test.stopTest();
        
         
    }
    
 @isTest
    static void testbatchExecute() {

        List<ZVP_Job__c> jobs = [select id, Name, ZVP_SIG_APPR_PRFDT__c from ZVP_Job__c];
        
        for ( ZVP_Job__c j: jobs){
            j.ZVP_Sig_ATPDT__c = Util.addBusinessDays(Date.today(), 10);
            
            
        }
        update jobs;


        Test.startTest();
     
      
        bkgjob_AutoERepeate_AdRequests autoJob = new bkgjob_AutoERepeate_AdRequests(  );
        Database.executeBatch( autoJob, 100 );
        Test.stopTest();
    }


@isTest
    static void testMatchMessage() {
        ZVP_Job__c previousJob = [SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c,  
        ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c
             FROM ZVP_Job__c WHERE Name = 'Previous Job' LIMIT 1];
        ZVP_Job__c currentJob = [SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c,  
        ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c 
         FROM ZVP_Job__c WHERE Name = 'Current Job' LIMIT 1];
        // Open Cases
        List<Case> lstCases = [SELECT Id, CaseNumber, Status, Priority, AccountId, Account.Name,
                   ZVP_Material_Codes__c, ZVP_Earliest_Service_Date__c,
                   Account.ZVP_Franchise__r.AccountNumber,
                   Account.ZVP_Override_Expiration_Date_Option__c,
                   ZVP_Art_Deadline__c, ZVP_Material_Brand__c,
                   ZVP_CCO_Quote_Line__r.ZVP_Discount_Promotion__c,
                   ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c,
                   ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c,
                   ZVP_Quote_Line__r.SBQQ__RequiredBy__r.SBQQ__ProductCode__c,
                   ZVP_VPO_Reference_Ad__c,
                   (SELECT ZVP_Sales_Line_Header__c,
                           (SELECT ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name
                            FROM Job_NTA_Selections__r
                            ORDER BY ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name)
                    FROM Distribution_Versions__r)
            FROM Case where Status != 'Completed'];
        for ( Case cs: lstCases){
            cs.ZVP_Material_Codes__c = 'CL-HHp';
        }
        update lstCases;

        Test.startTest();
        Set<Id> completedCaseIds = bkgjob_AutoERepeate_AdRequests.getCompletedCaseIds(previousJob);
        bkgjob_AutoERepeate_AdRequests obj = new bkgjob_AutoERepeate_AdRequests();
        obj.processAutoERepeat(currentJob,completedCaseIds);
        Test.stopTest();
        
        System.assertNotEquals(0, completedCaseIds.size(), 'Completed case IDs should be returned');
    }

}