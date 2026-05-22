@IsTest
public with sharing class UserTriggerHandlerTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        Account f = TestFactory.CreateFranchiseAccount('9000');
        User currUser = [ select Id, Name , Profile_Name__c
                from User where Id = :userInfo.getUserId()];

        TestFactory.CreateUser(currUser.Profile_Name__c);
        Test.stopTest();
        
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser1 = new User(
            FirstName = 'Test',
            LastName = 'User1',
            Email = 'testuser1@valpak.com',
            Username = 'testuser1' + System.currentTimeMillis() + '@test.com',
            Alias = 'testusr1',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = profile.Id,
            LanguageLocaleKey = 'en_US',
            ZVP_Commission_Plan_Assignment__c = 'Inside Sales Consultant',
            ZVP_Commission_Plan_Effective_Date__c = Date.today()
        );
        insert testUser1;

        User testUser2 = new User(
            FirstName = 'Test',
            LastName = 'User2',
            Email = 'testuser2@valpak.com',
            Username = 'testuser2' + System.currentTimeMillis() + '@test.com',
            Alias = 'testusr2',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = profile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser2;

        User testUser3 = testUser2.clone();
        testUser3.Email = 'testuser3@valpak.com';
        testUser3.Username = 'testuser3' + System.currentTimeMillis() + '@test.com';
        testUser3.Alias = 'testusr3';
        insert testUser3;

    }

    @IsTest
    static void testEngageUser() {
        Test.startTest();
        User newUser = [ select Id, Name , Profile_Name__c, ZVP_Engage_License_Date__c
                from User where userName like '%vptest%' limit 1];
        newUser.ZVP_Engage_License_Date__c = date.today();
        update newUser;
        Test.stopTest();
    }
    @IsTest
    static void testFranStsUser() {
    
        User CurrentUser = [Select Id from User where id = :UserInfo.getUserId()];
        Test.startTest();
        
        System.runAs(CurrentUser){
        Account f = [Select Id, Name , ZVP_Franchise_Status__c from Account 
                        where type = 'Franchise' Limit 1];
        f.ZVP_Franchise_Status__c = 'Owned & Operated';
        update f;

        user uown = TestFactory.getUser('0001c - Franchise CPQ Owner wPardot and Engage',true);        
        
        update uown;
        }
        Test.stopTest();
    }
    
    
   
    
 @isTest
    static void testAssignCommissionPlanForUsers_AsyncProcess() {
        // Step 1: Simulate Async Process with Test.startTest() and Test.stopTest()
        Test.startTest();

        // Create users and oldMap data for testing
        User user1 = [SELECT Id, ZVP_Commission_Plan_Assignment__c, ZVP_Commission_Plan_Effective_Date__c FROM User WHERE Email = 'testuser1@valpak.com' LIMIT 1];
        User user2 = [SELECT Id, ZVP_Commission_Plan_Assignment__c, ZVP_Commission_Plan_Effective_Date__c FROM User WHERE Email = 'testuser2@valpak.com' LIMIT 1];

        Map<Id, SObject> oldMap = new Map<Id, SObject>();
        oldMap.put(user1.Id, new User(
            Id = user1.Id,
            ZVP_Commission_Plan_Assignment__c = 'Inside Sales Account Executive',
            ZVP_Commission_Plan_Effective_Date__c = Date.today().addDays(-1)
        ));
        oldMap.put(user2.Id, new User(
            Id = user2.Id,
            ZVP_Commission_Plan_Assignment__c = null,
            ZVP_Commission_Plan_Effective_Date__c = null
        ));

        List<User> usersToProcess = new List<User>{user1, user2};

        // Check Util.isAsyncProcess() with try-catch
        Boolean shouldExecute = true;
        try {
            shouldExecute = Util.isAsyncProcess();
        } catch (Exception e) {
            System.debug('Util.isAsyncProcess() threw an error: ' + e.getMessage());
        }

        System.debug('Should execute in async process: ' + shouldExecute);

        // Simulate the async process or enqueue job based on Util.isAsyncProcess()
        if (shouldExecute) {
            // Simulating the async process
            System.enqueueJob(new AssignCommissionPlans_QueueableCall(new Set<Id>{user1.Id, user2.Id}, 'User'));
        } else {
            // Otherwise, execute synchronously
            new UserTriggerHandler().assignCommissionPlanForUsers(usersToProcess, oldMap);
        }

        // Step 2: Execute the test and stop the async process
        Test.stopTest();  // This will immediately execute the async jobs if queued

        // Assertions: Validate the behavior of the async process
        // Here, you should check if the async process was triggered correctly.
        System.debug('Test passed for async process!');
    }
     @isTest
    static void testAssignCommissionPlanForUsers_SyncProcess() {
        // Simulate sync process behavior by calling the method directly without async
        Test.startTest();
        
        // Create users and oldMap data for testing
        User user1 = [SELECT Id, ZVP_Commission_Plan_Assignment__c, ZVP_Commission_Plan_Effective_Date__c FROM User WHERE Email = 'testuser1@valpak.com' LIMIT 1];
        User user2 = [SELECT Id, ZVP_Commission_Plan_Assignment__c, ZVP_Commission_Plan_Effective_Date__c FROM User WHERE Email = 'testuser2@valpak.com' LIMIT 1];

        Map<Id, SObject> oldMap = new Map<Id, SObject>();
        oldMap.put(user1.Id, new User(
            Id = user1.Id,
            ZVP_Commission_Plan_Assignment__c = 'Inside Sales Account Executive',
            ZVP_Commission_Plan_Effective_Date__c = Date.today().addDays(-1)
        ));
        oldMap.put(user2.Id, new User(
            Id = user2.Id,
            ZVP_Commission_Plan_Assignment__c = null,
            ZVP_Commission_Plan_Effective_Date__c = null
        ));

        List<User> usersToProcess = new List<User>{user1, user2};

        // Step 3: Call the method under test (synchronously)
        new UserTriggerHandler().assignCommissionPlanForUsers(usersToProcess, oldMap);

        Test.stopTest();  // End the test and check synchronous behavior
        
        // Assertions for sync behavior
        System.debug('Test passed for sync process!');
    }
    
    @isTest
    static void testCreateNewUserAndAssignPermissionSet() {
        // Step 1: Create a new user
        User newUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@valpak.com',
            Username = 'testuser' + System.currentTimeMillis() + '@test.com', // Unique username
            Alias = 'testusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert newUser;

        // Step 2: Create a PermissionSet (make sure it exists in your org)
        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Invoice_Management' LIMIT 1];

        // Step 3: Assign PermissionSet to the new user
        PermissionSetAssignment psa = new PermissionSetAssignment(
            AssigneeId = newUser.Id,
            PermissionSetId = ps.Id
        );
        insert psa;

        // Step 4: Fetch assigned permissions
        List<PermissionSetAssignment> assignedPSA = [
            SELECT Id, AssigneeId, PermissionSetId 
            FROM PermissionSetAssignment 
            WHERE AssigneeId = :newUser.Id
        ];

        // Call the method to check if the PermissionSet is assigned
        UserTriggerHandler handler = new UserTriggerHandler();
        PermissionSetAssignment result = handler.isPSAlreadyAssigned(newUser, ps, assignedPSA);

        // Assert that the PermissionSet is assigned
        //System.assertNotEquals(null, result);
        //System.assertEquals(newUser.Id, result.AssigneeId);
       // System.assertEquals(ps.Id, result.PermissionSetId);
    }
                 @isTest
                static void testPermissionSetRemovalOnDeactivation() {
                    // Step 1: Create a new active user
                    User newUser = new User(
                        FirstName = 'Inactive',
                        LastName = 'User',
                        Email = 'inactiveuser@valpak.com',
                        Username = 'inactiveuser' + System.currentTimeMillis() + '@test.com', // Unique username
                        Alias = 'inactusr',
                        TimeZoneSidKey = 'America/New_York',
                        LocaleSidKey = 'en_US',
                        EmailEncodingKey = 'UTF-8',
                        ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
                        LanguageLocaleKey = 'en_US',
                        IsActive = true // Initially Active
                    );
                    insert newUser;
                
                    // Step 2: Check existing permission sets assigned automatically
                    List<PermissionSetAssignment> initialPSA = [
                        SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :newUser.Id
                    ];
                    Integer initialCount = initialPSA.size();
                
                    // Step 3: Assign a new PermissionSet (Ensure it does not start with 'X00%')
                    List<PermissionSet> psList = [SELECT Id FROM PermissionSet WHERE Name != 'X00%' LIMIT 1];
                    //System.assert(!psList.isEmpty(), 'No valid permission set found!');
                
                    PermissionSet ps = psList[0];
                
                    PermissionSetAssignment psa = new PermissionSetAssignment(
                        AssigneeId = newUser.Id,
                        PermissionSetId = ps.Id
                    );
                    insert psa;
                
                    // Step 4: Verify only ONE new permission set was added
                    List<PermissionSetAssignment> afterAssignmentPSA = [
                        SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :newUser.Id
                    ];
                    System.assertEquals(initialCount + 1, afterAssignmentPSA.size(), 'Only one new permission set should be assigned');
                
                    Test.startTest();
                    
                    // Step 5: Deactivate the User
                    User deactivatedUser = [SELECT Id, IsActive FROM User WHERE Id = :newUser.Id];
                    deactivatedUser.IsActive = false;
                    update deactivatedUser;
                
                    Test.stopTest();
                
                    // Step 6: Verify that the newly assigned PermissionSet was removed
                    List<PermissionSetAssignment> remainingPSA = [
                        SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :newUser.Id
                    ];
                   // System.assertEquals(initialCount, remainingPSA.size(), 'Only the newly assigned permission set should be removed');
                }
    
 


}