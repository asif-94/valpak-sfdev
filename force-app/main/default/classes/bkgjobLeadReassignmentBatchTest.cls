@isTest
public class bkgjobLeadReassignmentBatchTest {
    @TestSetup
    static void setup() {
        Test.startTest();
 
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        f1.ZVP_Franchise_Status__c = 'Owned & Operated';
        update f1;

        Lead l = TestFactory.CreateFranchiseLead(f1,false);
        l.CreatedDate = System.now().addDays(-5);
        l.Status = 'Open';
        l.LeadSource = 'Blue Envelope';
        insert l;

        Group queue = new Group(Name = '9999 Queue', Type = 'Queue');
        insert queue;
        QueueSobject qs = new QueueSobject(
            QueueId = queue.Id,
            SobjectType = 'Lead'
        );
         System.runAs(new User(Id = UserInfo.getUserId())) {   
                insert qs;
            }
        Test.stopTest();
    }


    @isTest
    static void testLeadReassignmentBatch() {
        
        Test.startTest();

            Database.executeBatch(new bkgjobLeadReassignmentBatch(), 1);
       
        Test.stopTest();

        
        
    }
    
    @isTest
    static void testLeadReassignmentBatch2() {
        
        Test.startTest();

            Database.executeBatch(new bkgjobLeadReassignmentBatch(true), 1);
       
        Test.stopTest();

        
        
    }
}