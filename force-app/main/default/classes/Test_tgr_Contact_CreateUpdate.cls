@isTest
private class Test_tgr_Contact_CreateUpdate {
    public static Account f = TestFactory.CreateFranchiseAccount('9999');

    static testMethod void myUnitTest1() {
    test.startTest();
        
        Contact c1 = new Contact();
        c1.LastName = 'Test CONTRACT 1';
        c1.FirstName = 'tester1';
        c1.AccountId = f.id;
        c1.MailingCountry = 'US';
        insert c1;
        
        Contact c2 = new Contact();
        c2.LastName = 'DR Tester 2';
        c2.AccountId = f.id;
        c2.MailingCountry = 'US';
        insert c2;
                
    test.stopTest();
    
    }       // test

    static testMethod void myUnitTest2() {
    User tu = [Select u.Id, u.AccountId From User u
                where u.alias = 'SFINT'
                 and isActive = true Limit 1];
                
        Test.startTest();
        // Insert Non-Telemarket Lead
         system.runAs(tu) {

                    
            Contact c1 = new Contact();
            c1.LastName = 'Test CONTRACT 1';
            c1.FirstName = 'tester1';
            c1.AccountId = f.id;
            c1.MailingCountry = 'US';
            insert c1;
            
            Contact c2 = new Contact();
            c2.LastName = 'DR Tester 2';
            c2.AccountId = f.id;
            c2.MailingCountry = 'US';
            insert c2;
         }
       Test.StopTest();
    } // test 2 
    
    
static testMethod void myUnitTest3() {
// Create Prospect Account and Contact with Pardot URL and Change Email  
  
    
    
    test.startTest();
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
        c1.MailingCountry = 'United States of America';
        c1.Email = 'cont_old_12345@yaya.com';
        c1.pi__url__c = 'pi.pardot.com';
        c1.HasOptedOutOfEmail = true;
        insert c1;
        
            // Update Contact to change Email
        c1.Email = 'cont_new_12345@yaya.com';
        update c1;      
        
    test.stopTest();
    
       
        
    }  
    
// Test Create Lead and Create Prospect with Same Eamil
static testMethod void myUnitTest4() {
  
    test.startTest();
        Lead l = TestFactory.CreateFranchiseLead(f, false);
        l.pi__created_date__c = Datetime.now();
        insert l;

        Account a = TestFactory.CreateFranchiseProspectAccount(f,true);
        Contact c1 = TestFactory.CreateFranchiseContact(a,false);
        c1.Email = l.Email;     // Same as Lead Email
        insert c1;
    
        
    test.stopTest();

    }  // Test 4

    
// Test Create Lead and Create Prospect with Same Eamil (No Email in Conatct)
static testMethod void myUnitTest5() {
  
    test.startTest();
        Lead l = TestFactory.CreateFranchiseLead(f, false);
        l.pi__created_date__c = Datetime.now();
        insert l;

        ZVP_NAIC__c n1 = TestFactory.CreateNAIC('1112', True);

        Account a = TestFactory.CreateFranchiseProspectAccount(f,true);
        a.type = 'Client';
        a.ZVP_External_ID__c = '49990001';
        a.zvp_naic__c = n1.id;
        update a;

        Contact c1 = TestFactory.CreateFranchiseContact(a,false);
        c1.Email = null; // Pass no value so Trigger will fill from Account
        c1.ZVP_External_ID__c = '149990001';
        insert c1;
    
        
    test.stopTest();

    } // Test 5

// Test Create Lead and Create Prospect with Same Eamil - Multiple Contacts
static testMethod void myUnitTest6() {
  
    test.startTest();
        Lead l = TestFactory.CreateFranchiseLead(f, false);
        l.pi__created_date__c = Datetime.now();
        insert l;
        List<Account> lstAcct = new List<Account>();
        List<Contact> lstCont = new List<Contact>();

        ZVP_NAIC__c n1 = TestFactory.CreateNAIC('1112', True);

        Account a1 = TestFactory.CreateFranchiseProspectAccount(f,false);
        a1.type = 'Client';
        a1.ZVP_External_ID__c = '49990001';
        a1.BillingCountry='US';
        a1.zvp_naic__c = n1.id;
        insert a1;
        lstAcct.add(a1);

        Contact c1 = TestFactory.CreateFranchiseContact(a1,false);
        c1.Email = null; // Pass no value so Trigger will fill from Account
        c1.ZVP_External_ID__c = '149990001';
        lstCont.add(c1);
    
        

        Account a2 = TestFactory.CreateFranchiseProspectAccount(f,false);
        a2.type = 'Client';
        a2.Name = 'Test Client 49990002';
        a2.phone = '32323232';
        a2.ZVP_External_ID__c = '49990002';
        a2.BillingCountry='US';
        a2.zvp_naic__c = n1.id;             // Same Email as Lead
        insert a2;
        lstAcct.add(a2);

        Contact c2 = TestFactory.CreateFranchiseContact(a2,false);
        c2.Email = null; // Pass no value so Trigger will fill from Account
        c2.ZVP_External_ID__c = '149990002';
        lstCont.add(c2);

        Upsert lstAcct;
        Upsert lstCont;

    test.stopTest();

    } // Test 5


}