@isTest
public class bkgjobProspectReassignmentBatchTest {
  @isTest
    static void testLeadReassignmentBatch() {
        // Get system test user (admin context)
        Id currentUserId = UserInfo.getUserId();
        Account franAcc1 = TestFactory.CreateFranchiseAccount('9000');
        Account franAcc2 = TestFactory.CreateFranchiseAccount('9001');
        franAcc2.ZVP_Franchise_Status__c='Owned & Operated';
        update franAcc2;

        // Create transfer coordinator (will be assigned as new owner)
        User coordinator = new User(
            FirstName = 'Transfer',
            LastName = 'Coordinator',
            Email = 'transferuser@valpak.com',
            Username = 'transferuser' + System.currentTimeMillis() + '@test.com',
            Alias = 'transusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ZVP_Commission_Plan_Assignment__c = 'Inside Sales Consultant',
            ZVP_Commission_Plan_Effective_Date__c = Date.today(),
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id
        );
        insert coordinator;
        
          // Create a different user to own the Lead
        User ProspectOwner = new User(
            FirstName = 'Lead',
            LastName = 'Owner',
            Email = 'leadowner@valpak.com',
            Username = 'leadowner' + System.currentTimeMillis() + '@test.com',
            Alias = 'leadown',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ZVP_Commission_Plan_Assignment__c = 'Inside Sales Consultant',
            ZVP_Commission_Plan_Effective_Date__c = Date.today(),
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id
        );
        insert ProspectOwner;
       
        franAcc2.ZVP_Transfer_Coordinator__c = coordinator.Id;
        update franAcc2;
        // Create the Lead with OwnerId as current user (who will be picked up in the batch)
        ID Valid_Record_Typeid = Util.getRecordType('ZVP_Franchise_Business_Account');
           Account testProspect = new Account(
            Name = 'Test Prospect',
            Type = 'Prospect',
               Description = 'This is test prospect',
               RecordTypeId = Valid_Record_Typeid,
               BillingStreet = '1835 Finchdrive',
               BillingCity = 'Ben',
               BillingState = 'CA',
               BillingPostalCode = '18798',
               BillingCountry = 'US',
               OwnerId = ProspectOwner.Id,
               ZVP_Franchise__c = franAcc2.Id,
               CreatedDate = System.today().addDays(-11) // Within last 10 days before
        );
        
       insert testProspect;
        SBQQ__Quote__c qt = new SBQQ__Quote__c();
        qt.SBQQ__Account__c = testProspect.Id;
        qt.ZVP_External_ID__c = '112233-12345';
        qt.SBQQ__SubscriptionTerm__c = 1;
        qt.SBQQ__StartDate__c = system.today();
        insert qt;
     

        Test.startTest();
        Database.executeBatch(new bkgjobProspectReassignmentBatch(true), 1);
       // Database.executeBatch(new bkgjobLeadReassignmentBatch(false), 1);
        Test.stopTest();

        // Verify reassignment
        Account updatedProspect = [SELECT Id, OwnerId FROM Account WHERE Id = :testProspect.Id];
        
    }
}