@isTest
public with sharing class tgr_BatchApexErrorEventTest {

    @isTest
    static void testBatchApexErrorEvent() {
 
        Account f = TestFactory.CreateFranchiseAccount('9999');

        try{
            Test.startTest();
            BatchApexErrorEventTestbkgjob tb = new BatchApexErrorEventTestbkgjob();
            Database.executeBatch(tb); 
            Test.getEventBus().deliver();
            Test.stopTest();
        } catch(System.MathException e){}
        Test.getEventBus().deliver(); 
    
       // System.assertEquals(1, [SELECT Id FROM Log__c].size());


    }
}