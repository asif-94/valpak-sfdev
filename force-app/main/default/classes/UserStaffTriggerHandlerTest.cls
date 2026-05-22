/**
 * Created by akantipu on 1/16/2020.
 */

@IsTest
private class UserStaffTriggerHandlerTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        Account f = TestFactory.CreateFranchiseAccount('9000');


        Test.stopTest();


    }

    @IsTest
    static void testCreateUserStaff() {
        Test.startTest();
            Account fran = [ select id, name, AccountNumber from Account where type = 'Franchise' limit 1];
            TestFactory.CreateFranchiseUserStaff(fran, '1234', true);
        Test.stopTest();
    }

    @IsTest
    static void testCreateUserStaffComm() {
        Test.startTest();

       list<Account> fran = new list<Account>([ select id, name, AccountNumber, ZVP_Account_Control__c, ZVP_Franchise_Using_Billing__c from Account where type = 'Franchise' limit 1]);

        for(Account a : fran){
            a.ZVP_Franchise_Using_Billing__c =  true;
            a.Name = 'Clipper of Home Office';
        }
        update fran;

        accountTriggerHandler.assign_fran_comm_template(fran);


        //create will do User commission
        zvp_UserStaff__c us = TestFactory.CreateFranchiseUserStaff(fran[0], '1234', true);
        system.debug('userstaff created');
        
        

        //setting override fields will do userstaff level commission
        us.ZVP_Override_Commission_Plan_Assignment__c = 'Base';
        us.ZVP_Override_Commission_Plan_EffectDate__c = date.today().addDays(3);
        update us;

        Test.stopTest();
    }

    @IsTest
    static void testAssignUser() {
        Test.startTest();
        Account fran = [ select id, name, AccountNumber from Account where type = 'Franchise' limit 1];
        zvp_UserStaff__c us = (zvp_UserStaff__c)TestFactory.createSObject(new zvp_UserStaff__c());
        us.Name = fran.AccountNumber + '1234';
        us.ZVP_Account__c = fran.id;
        us.ZVP_Primary_ID__c = 'Y';
        us.ZVP_Active__c = true;
        insert us;

        us.ZVP_User__c = UserInfo.getUserId();
        update us;

        Test.stopTest();
    }
    @IsTest
    static void testAssignNextStaffNum() {
        Test.startTest();

        Account fran = [ select id, name, AccountNumber from Account where type = 'Franchise' limit 1];
        ZVP_Account_Control__c aactCntrl = [ Select Id, Name, ZVP_Last_Staff_Number__c from ZVP_Account_Control__c limit 1];
        aactCntrl.ZVP_Last_Staff_Number__c = 1;
        update aactCntrl;

        zvp_UserStaff__c us = (zvp_UserStaff__c)TestFactory.createSObject(new zvp_UserStaff__c());
        us.ZVP_Account__c = fran.id;
        us.ZVP_Primary_ID__c = 'Y';
        us.ZVP_Active__c = true;
        insert us;

        Test.stopTest();
    }
    
    @IsTest
    static void testInactivate() {
        
        Account fran = [ select id, name, AccountNumber from Account where type = 'Franchise' limit 1];
        zvp_UserStaff__c us = (zvp_UserStaff__c)TestFactory.createSObject(new zvp_UserStaff__c());
        us.Name = fran.AccountNumber + '1234';
        us.ZVP_Account__c = fran.id;
        us.ZVP_Primary_ID__c = 'Y';
        us.ZVP_Active__c = true;
        insert us;

        us.ZVP_User__c = UserInfo.getUserId();
        update us;

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        Account a = testData.account;
        Id recordtype = [SELECT Id FROM RecordType WHERE sobjecttype = 'Case' AND developername = 'ZVP_Franchise_Exception_Request'][0].Id;      
        Id caseteamrole = [select id, Name from CaseTeamRole where name = 'Owner'][0].Id;
        
        //create case      
        case c = new case();
        c.AccountId = a.Id;
        c.subject = 'Test Case';
        c.RecordTypeid = recordtype;
        c.status = 'Pending Approval';
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        insert c;
        
        caseteammember ctm = new caseteammember();
        ctm.MemberId = UserInfo.getUserId();
        ctm.ParentId = c.Id;
        ctm.TeamRoleId = caseteamrole;
		insert ctm;
        
        Test.startTest();
        us.ZVP_Active__c = false;
        update us;
        Test.stopTest();
    }



}