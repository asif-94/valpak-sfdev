/**
 * Created by akantipu on 4/26/2019.
 */
@isTest
public with sharing class bkgjob_Batch_StatementDunning_SingleTest {

@TestSetup
static void setup() {


        Account f = TestFactory.CreateFranchiseAccount('9999');
        Account a2 = TestFactory.CreateFranchiseProspectAccount(f,true);
        Contact c2 = TestFactory.CreateContact(a2, false);
        c2.ZVP_Billing_Contact__c = true;
        insert c2;
    	a2.ZVP_BillToContact__c = c2.Id;
        update a2;
    }

@IsTest
        public static void TestStatementsRun0() {
        test.startTest();
        Account a2 = [ select id, name from Account where type = 'Prospect'];
        system.debug(a2);
        List<ZVP_QO_INTERFACE__c> lstoq = new List<ZVP_QO_INTERFACE__c>();
        lstoq.add( new  ZVP_QO_INTERFACE__c(ZVP_Queue_Type__c = 'Statement' ,
                Status__c = 'NEW',
                ZVP_Action_Type__c = 'Statement 30 Day Print',
                ZVP_Data_Param_1__c = '9999',
                ZVP_Related_Record_Id__c = a2.id                 ) );

        insert lstoq;
        system.debug(lstoq);
        Database.executeBatch( new bkgjob_Batch_StatementDunning_Single(), 1);
        List<ZVP_QO_INTERFACE__c> lq = [Select Id, Status__c, ZVP_Action_Type__c, ZVP_Data_Param_1__c,
                ZVP_Related_Record_Id__c from  ZVP_QO_INTERFACE__c ];
        system.debug('Out Queue Results:' + lq);
        test.stopTest();
    }

    @IsTest
    public static void TestStatementsRun1() {
        test.startTest();
        
        Account a2 = [ select id, name, ZVP_BillToContact__c from Account where type = 'Prospect'];
      /*  Contact c2 = TestFactory.CreateContact(a2,false);
        insert c2;
        a2.ZVP_BillToContact__c = c2.Id;
        update a2;*/
        
        List<ZVP_QO_INTERFACE__c> lstoq = new List<ZVP_QO_INTERFACE__c>();
        lstoq.add( new  ZVP_QO_INTERFACE__c(ZVP_Queue_Type__c = 'Dunning' ,
                Status__c = 'NEW',
                ZVP_Action_Type__c = 'Dunning 60+ Days Email',
                ZVP_Data_Param_1__c = '9999',
                ZVP_Related_Record_Id__c = a2.id                 ) );

        insert lstoq;
        Database.executeBatch( new bkgjob_Batch_StatementDunning_Single(), 1);
        test.stopTest();
    }
    @IsTest
    public static void TestStatementsRun2() {
        test.startTest();
        List<ZVP_QO_INTERFACE__c> lstoq = new List<ZVP_QO_INTERFACE__c>();
        Account f = [ select id, name from Account where type = 'Franchise'];

        Account a2 = [ select id, name, ZVP_BillToContact__c from Account where type = 'Prospect'];
       
        lstoq.add( new  ZVP_QO_INTERFACE__c(ZVP_Queue_Type__c = 'Dunning' ,
                Status__c = 'NEW',
                ZVP_Action_Type__c = 'Dunning 60+ Days Print',
                ZVP_Data_Param_1__c = '9999',
                ZVP_Related_Record_Id__c = a2.id                 ) );

        insert lstoq;

        Database.executeBatch( new bkgjob_Batch_StatementDunning_Single(), 100);
        test.stopTest();
    }
    
    
 @IsTest
    public static void TestDunningRun0() {
        test.startTest();
        List<ZVP_QO_INTERFACE__c> lstoq = new List<ZVP_QO_INTERFACE__c>();
        Account f = [ select id, name from Account where type = 'Franchise'];

        Account a2 = [ select id, name, ZVP_BillToContact__c from Account where type = 'Prospect'];
       
        lstoq.add( new  ZVP_QO_INTERFACE__c(ZVP_Queue_Type__c = 'Dunning' ,
                Status__c = 'NEW',
                ZVP_Action_Type__c = 'Dunning 30+ Days Email',
                ZVP_Data_Param_1__c = '9999',
                ZVP_Related_Record_Id__c = a2.id                 ) );

        insert lstoq;

        Database.executeBatch( new bkgjob_Batch_StatementDunning_Single(), 100);
        test.stopTest();
    }
       
    

    @IsTest
    public static void TestStatementsRun3() {
        test.startTest();
        Account a2 = [ select id, name from Account where type = 'Prospect'];
        system.debug(a2);
        List<ZVP_QO_INTERFACE__c> lstoq = new List<ZVP_QO_INTERFACE__c>();
        lstoq.add( new  ZVP_QO_INTERFACE__c(ZVP_Queue_Type__c = 'Statement' ,
                Status__c = 'PARTIAL',
                ZVP_Action_Type__c = 'Statement 30 Day Print',
                ZVP_Data_Param_1__c = '9999',
                ZVP_Related_Record_Id__c = a2.id                 ) );

        insert lstoq;
        system.debug(lstoq);
        Database.executeBatch( new bkgjob_Batch_StatementDunning_Single(), 1);
        test.stopTest();
    }


}