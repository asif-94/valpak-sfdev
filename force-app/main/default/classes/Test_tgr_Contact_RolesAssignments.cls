/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an organization are executed whenever Apex code is deployed
 * to a production organization to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production organization. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the organization size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@isTest
private class Test_tgr_Contact_RolesAssignments {

    static testMethod void myUnitTest() {
    Account f1 = TestFactory.CreateFranchiseAccount('9999');
  
        System.debug('Franchise ID:' + f1.id);
                
                
         ZVP_NAIC__c n1 = new ZVP_NAIC__c();
         n1.Name = 'Test NAIC';
         n1.NAIC__c = '999999';
         insert n1;
         
     Account a1 = New Account();
     a1.name = 'Test Prospect 1';
     a1.BillingCountry='US';
     a1.type = 'Prospect';
     a1.ZVP_Franchise__c = f1.id;
     insert a1;
     
     Test.startTest(); 
     
    
     Contact c1 = New Contact();
     c1.LastName  = 'Test Prospect 2-Contact 1';
     c1.accountid = a1.id;
     insert c1;
     
     Contact c2 = New Contact();
     c2.LastName  = 'Test Prospect 2-Contact 2';
     c2.accountid = a1.id;
     insert c2;
     
     Test.stopTest();
     
    }
}