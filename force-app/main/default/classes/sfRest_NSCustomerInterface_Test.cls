@IsTest
public with sharing class sfRest_NSCustomerInterface_Test {

    @TestSetup
    static void setup() {

        System.runAs(new User(Id = UserInfo.getUserId())) { 
            User u1 = TestFactory.getUser(Util.c_NS_AE_Profile, true);
            User u2 = TestFactory.getUser(Util.c_NS_Manager_Profile, true);
        }
        Test.startTest();
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        
        Valpak__c   vpConfig;
        vpConfig = Valpak__c.getOrgDefaults() ;  
        vpConfig.Valpak_Server_URL__c = 'url Test';
        vpConfig.Web_Service_Username__c = 'vpo';
        vpConfig.Web_Service_Password__c = 'pwd';
        vpConfig.Web_Service_TimeOut__c = 999999;
        vpConfig.NS_Oppt_Interface_Start_Date__c = datetime.now();
        upsert vpConfig;
    
        Test.stopTest();
        
    }

    static testMethod void NSOpptIntfTest() {



    Test.startTest();
        
    Account f1 = [select Id, Name from Account where type = 'Franchise' Limit 1];
    User u = [ Select Id, name, AccountId from User where IsActive = True
                                and Alias = 'SFINT'
                            Limit 1];
    User u1 = [ Select Id, name, AccountId from User where IsActive = True
                        and Profile_Name__c = :Util.c_NS_AE_Profile 
                        Limit 1];
    User u2 = [ Select Id, name, AccountId from User where IsActive = True
                        and Profile_Name__c = :Util.c_NS_Manager_Profile 
                        Limit 1];



    Account a1 = New Account();
        a1.Name = 'NS Sold to Cust1';
        a1.AccountNumber = '10001';
        a1.ZVP_External_ID__c = '00100001';
        a1.Type = 'Sold-to Party';
        a1.Description = 'This is Web Service Test Case 1';
        a1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
        a1.BillingStreet  = 'BS1';
        a1.BillingCity = 'BC1';
        a1.BillingState = 'Bsa';
        a1.BillingPostalCode = 'BPC1';
        a1.BillingCountry  = 'BCo';
        a1.ZVP_Acct_Sales_District__c = 'PROMO';
        a1.ZVP_Acct_Sales_Org_470__c = true;
        insert a1;
        System.debug('Account ID:' + a1.id);
    
    Account a2 = New Account();
        a2.Name = 'NS End Advt Cust1';
        a2.AccountNumber = '1002';
        a2.ZVP_External_ID__c = '00100002';
        a2.Type = 'End Advertiser';
        a2.Description = 'This is Web Service Test Case 2';
        a2.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
        a2.BillingStreet  = 'BS1';
        a2.BillingCity = 'BC1';
        a2.BillingState = 'Bsa';
        a2.BillingPostalCode = 'BPC1';
        a2.BillingCountry  = 'BCo';
        a2.ZVP_Acct_Sales_District__c = 'PROMO';
        a2.ZVP_Acct_Sales_Org_470__c = true;
        insert a2;
        System.debug('Account ID:' + a2.id);    
    
        AccountTeamMember at1 = new AccountTeamMember( 
                                    UserId = u1.id,
                                    AccountId = a1.id ,
                                    TeamMemberRole = 'Account Executive')   ;
        insert at1;     
            
                                            
        AccountTeamMember at2 = new AccountTeamMember( 
                                    UserId = u2.id,
                                    AccountId = a1.id,
                                    TeamMemberRole = 'Account Manager' )    ;
        insert at2;

// Add NS franchise Acc Account

    Account af = TestFactory.CreateFranchiseAccount('3061');


    ZVP_UserStaff__c aus = new ZVP_UserStaff__c();
    aus.ZVP_Account__c = af.id;
    aus.ZVP_User__c = u1.id;
    aus.Name = '777';
    insert aus;
    
    ZVP_UserStaff__c aus2 = new ZVP_UserStaff__c();
    aus2.ZVP_Account__c = af.id;
    aus2.ZVP_User__c = u2.id;
    aus2.Name = '444';
    insert aus2;        

// Add Partners Data    
        Partner ap1 = new Partner(
            AccountFromId = a1.Id,
            AccountToId = f1.Id,
            Role = 'Territory FEE Franchise');
        insert ap1;
    
            
        Partner ap2 = new Partner(
            AccountFromId = a1.Id,
            AccountToId = a2.Id,
            Role = 'NS End Advertiser');
        insert ap2;

        
        Partner ap3 = new Partner(
            AccountFromId = a1.Id,
            AccountToId = f1.Id,
            Role = 'Referral Franchise');
            insert ap3;

    system.debug('NS:' +  JSON.serialize(sfRest_NSCustomerInterface.getNSCustomerData() ));

    

    Test.StopTest();
    
} // NS Cust Intf Test    

}