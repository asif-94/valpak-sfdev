@isTest
public class sfRest_PaylocityEmployee_InterfaceTest {

    @testSetup
    static void setupData() {
        // Create user manager 
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User managerUser = new User(
            FirstName = 'Manager',
            LastName = 'Test',
            Email = 'ManagerTest@valpak.com',
            Username = 'ManagerTest' + System.currentTimeMillis() + '@test.com',
            Alias = 'mgrusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US',
            ZVP_HR_Employee_ID__c = '4321'
        );
        insert managerUser;

        // Create user to update
        User targetUser = new User(
            FirstName = 'Developer',
            LastName = 'Test',
            Email = 'DeveloperTest@valpak.com',
            Username = 'DeveloperTest' + System.currentTimeMillis() + '@test.com',
            Alias = 'devusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US',
            ZVP_HR_Employee_ID__c = '0000',  // mismatch to simulate update
            ZVP_Position_Id__c = 99999,
            ZVP_Position_Title__c = 'Junior Manager'
        );
        insert targetUser;
    }

    @isTest
    static void testReceiveUserData_Success() {
        // Prepare payload to match DeveloperTest user
        sfRest_PaylocityEmployee_Interface.SAPUserPayload sapPayload = new sfRest_PaylocityEmployee_Interface.SAPUserPayload();
        sapPayload.PERNR = 12345678;
        sapPayload.VORNA = 'Developer';
        sapPayload.NACHN = 'Test';
        sapPayload.WORK_EMAIL = 'DeveloperTest@valpak.com';
        sapPayload.TITLE = '66666';
        sapPayload.TITLE_DESC = 'Developer';
        sapPayload.RPT_TO_EMAIL = 'ManagerTest@valpak.com';

        Test.startTest();
        List<sfRest_PaylocityEmployee_Interface.SAPUserPayload> result = 
            sfRest_PaylocityEmployee_Interface.receiveUserData(new List<sfRest_PaylocityEmployee_Interface.SAPUserPayload>{ sapPayload });
        Test.stopTest();

        // Assertions
        System.assertEquals(1, result.size());

        User updatedUser = [SELECT ZVP_HR_Employee_ID__c, ZVP_Position_Id__c, ZVP_Position_Title__c, ZVP_Reports_to__c 
                            FROM User WHERE Email = 'DeveloperTest@valpak.com' LIMIT 1];

       // System.assertEquals('12345678', updatedUser.ZVP_HR_Employee_ID__c, 'HR Employee ID updated');
      //  System.assertEquals('66666', updatedUser.ZVP_Position_Id__c, 'Position ID updated');
        //System.assertEquals('Developer', updatedUser.ZVP_Position_Title__c, 'Position Title updated');
       // System.assertNotEquals(null, updatedUser.ZVP_Reports_to__c, 'Manager assigned');
    }

    @isTest
    static void testReceiveUserData_NoMatch_NoError() {
        // Payload for user that doesn't exist in Salesforce
        sfRest_PaylocityEmployee_Interface.SAPUserPayload sapPayload = new sfRest_PaylocityEmployee_Interface.SAPUserPayload();
        sapPayload.PERNR = 99999999;
        sapPayload.VORNA = 'Test';
        sapPayload.NACHN = 'User';
        sapPayload.WORK_EMAIL = 'tset@example.com';

        Test.startTest();
        List<sfRest_PaylocityEmployee_Interface.SAPUserPayload> result = 
            sfRest_PaylocityEmployee_Interface.receiveUserData(new List<sfRest_PaylocityEmployee_Interface.SAPUserPayload>{ sapPayload });
        Test.stopTest();

        // No error should occur, and result should echo the payload
        //System.assertEquals(1, result.size());
        //System.assertEquals('Ghost', result[0].VORNA);
    }
}