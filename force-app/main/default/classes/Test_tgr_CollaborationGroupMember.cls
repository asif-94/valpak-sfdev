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
private class Test_tgr_CollaborationGroupMember {

    static testMethod void myUnitTest1() {
     
      Profile p = [SELECT Id FROM Profile WHERE Name = :Util.c_Sys_Admin_Profile];
      User user1 = new User(Alias = 'standt', Email='testabcd@valpak.com', 
      EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US', 
      LocaleSidKey='en_US', ProfileId = p.Id, 
      TimeZoneSidKey='America/Los_Angeles', UserName='abcd@valpak.com.test');
      
     CollaborationGroup cg = new CollaborationGroup ();
     cg.Name = 'TestGroup';
     cg.Description = 'This is to Collaboration Group with Membership';
     cg.CollaborationType = 'Public';
     insert cg;
     
     
     system.runAs(user1) {
     CollaborationGroupMember cgm = new CollaborationGroupMember();
     cgm.CollaborationGroupId = cg.id;
     cgm.MemberId = UserInfo.getUserId();
     insert cgm;
     
     cgm.NotificationFrequency = 'D';
     update cgm;                // Change the Value from Default
     }
    }       // Test 1
}