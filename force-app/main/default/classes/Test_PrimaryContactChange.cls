@isTest
private class Test_PrimaryContactChange {

public static Account f = TestFactory.CreateFranchiseAccount('9999');
    
    static testMethod void myUnitTest1() {
        
         Lead l = new Lead();
        l.Company = 'Test1';
        l.LeadSource = 'Other';
        l.LastName = 'Test1';
        l.ZVP_Franchise__c = f.Id;      
        insert l;   
        
        
        Account a = new Account(Name = 'Test Account 2');
        a.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
        a.type = 'Prospect';
        a.BillingCountry='US';
        a.ZVP_Franchise__c = f.id;
        insert a;

        
        Contact c1 = new Contact();
        c1.LastName = 'Test Contact 1';
        c1.FirstName = 'Tester1';
        c1.AccountId = a.id;
        insert c1;
                
        Test.startTest();   
            f.ZVP_Primary_Contact__c = null;
            update f;
        
            f.ZVP_Primary_Contact__c = UserInfo.getUserId();
            update f; 
        Test.StopTest();
        
    }
}