@isTest
private class Test_Valpak_API_Class {

  public static Account f = TestFactory.CreateFranchiseAccount('9999');
  public static Lead l = TestFactory.CreateFranchiseLead(f, false);

 static testMethod void myUnitTest1() {
        
    ID Valid_FR_Record_Typeid = Util.getRecordType('ZVP_Franchise_Lead');
        
    
    
    ZVP_UserStaff__c UserStaff = new ZVP_UserStaff__c();
    UserStaff.ZVP_User__c = Userinfo.getUserid();
    UserStaff.ZVP_Account__c = f.id;
    UserStaff.Name = '99990001';
    insert UserStaff;
    
// Test Case 1: Insert Franchsie Lead and Convert Lead
   Lead l1 = new Lead();
   l1.Company = 'Lead Convert Test';
   l1.LeadSource = 'Email';
   l1.FirstName = 'FistName 1';
   l1.LastName = 'Test1 LastName';
     l1.Email = 'test123@yaya.com';
     l1.ZVP_VIC_Category1__c = 'Other [8]';
     l1.ZVP_VIC_Category2__c = 'Other [84]';
   l1.RecordTypeId = Valid_FR_Record_Typeid;    
   l1.ZVP_Franchise__c = f.id;
   l1.Country = 'US';
   insert l1;   

    Test.startTest();
    
    
    Database.Leadconvert leadConvert1 = new Database.Leadconvert();       
    leadConvert1.setLeadId(l1.Id);       
    leadConvert1.setConvertedStatus('Qualified');       
    leadConvert1.setDoNotCreateOpportunity(false);       
    leadConvert1.setSendNotificationEmail(false);               
    leadConvert1.setOwnerId(Userinfo.getUserid());
    Database.Leadconvertresult lcr1 = Database.convertLead(leadConvert1);       
    
    System.debug('leadConvert' + lcr1.isSuccess());
    /*
// Now Call the Mock Web Service with Outbound Call
    StaticResourceCalloutMock API_mock = new StaticResourceCalloutMock();
  API_mock.setStaticResource('API_Store_Salesforce_Account');
  API_mock.setStatusCode(201);
  API_mock.setStatus('Created');
  API_mock.setHeader('Content-Type', 'application/json'); 
  Test.setMock(HttpCalloutMock.class, API_mock);
  
  Lead lr = [ select id, name, ConvertedAccountId from lead where id = :l1.id];
  List<Id> acctIdsToSync = new List<Id> ();
  acctIdsToSync.add ( lr.ConvertedAccountId);
  Valpak_API_Class.Store_Salesforce_Account_API(acctIdsToSync);

  

    HttpRequest req = new HttpRequest();
    HttpResponse res = Valpak_API_Class.call_http_send(req);
   */   
    Test.stopTest();
    
    } // Test Case 1
    
static testMethod void myUnitTest2() {
        
    ID Valid_FR_Record_Typeid = Util.getRecordType('ZVP_Franchise_Lead');

    
    
// Test Case 1: Insert Franchsie Lead and Convert Lead
   Lead l1 = new Lead();
   l1.Company = 'Lead Convert Test2';
   l1.LeadSource = 'Email';
   l1.FirstName = 'FistName 2';
   l1.LastName = 'Test2 LastName';
     l1.Email = 'test123@yaya.com';
     l1.ZVP_VIC_Category1__c = 'Other [8]';
     l1.ZVP_VIC_Category2__c = 'Other [84]';
   l1.RecordTypeId = Valid_FR_Record_Typeid;    
   l1.ZVP_Franchise__c = f.id;
   l1.Country = 'US';
   insert l1;   

    test.startTest();
    
    Database.Leadconvert leadConvert1 = new Database.Leadconvert();       
    leadConvert1.setLeadId(l1.Id);       
    leadConvert1.setConvertedStatus('Qualified');       
    leadConvert1.setDoNotCreateOpportunity(false);       
    leadConvert1.setSendNotificationEmail(false);               
    leadConvert1.setOwnerId(Userinfo.getUserid());
    Database.Leadconvertresult lcr1 = Database.convertLead(leadConvert1);       
    
    System.debug('leadConvert' + lcr1.isSuccess());
    
    test.stopTest();
    
    } // Test Case 2
    

    
    static testMethod void myUnitTest3() {
        
    
    
    test.startTest();
        Account a = new Account(Name = 'Test Account 2');
        a.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
            a.type = 'Prospect';
            a.ZVP_Franchise__c = f.id;
            a.BillingCountry='US';
            a.Name = 'Test Acct 1';
        insert a;

        
        Contact c1 = new Contact();
        c1.LastName = 'Test Contact 1';
//      c1.FirstName = 'Tester1';
        c1.AccountId = a.id;
        c1.MailingCountry = 'United States of America';
        c1.Email = 'c12345@yaya.com';
        insert c1;
    
        a.ZVP_VIC_Category1__c = 'Other [8]';
        a.ZVP_VIC_Category2__c = 'Other [84]';
        update a;
        
    test.stopTest();
    
    }       // test
// Sync Email Strings
    /*
static testMethod void myUnitTest4() {



    test.startTest();
        
            List<String> lstr = new List<String>{};

        f.IsPartner = true;
        update f;
  
         List<Lead> LeadsToInsert = new List<Lead>{}; 
    
        for(Integer x=0; x<25;x++){ 
            Lead l1 = TestFactory.CreateFranchiseLead(f, false);
            l1.Company = 'Create Lead to Sync ' + x;
            LeadsToInsert.add(l1);  
            lstr.add(l1.email);
    
        }   // For 200 Records      
        Insert LeadsToInsert; 

        Pardot_API_Class.Sync_to_pardot(lstr);
        test.stopTest();
    

}       // test 4
  */
}