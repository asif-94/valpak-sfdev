/**
 * Created by akantipu on 10/17/2019.
 */

@IsTest
private class LeadTriggerHandler_Test {
    @TestSetup
    static void setup() {
        Test.startTest();

        List<Valpak_Pardot_Lead_Source__c> lsmap = new List<Valpak_Pardot_Lead_Source__c>();
        lsmap.add( new Valpak_Pardot_Lead_Source__c(Name = 'TeleMap1',
                                Lead_Source__c = 'Telemarketing',
                                Data_Load_Id__c = 'TEL',
                                Record_Type_Name__c = 'ZVP_Franchise_Lead') );
                                lsmap.add( new Valpak_Pardot_Lead_Source__c(Name = 'FHPMap1',
                                Lead_Source__c = 'FHP',
                                Data_Load_Id__c = 'FHP',
                                Record_Type_Name__c = 'ZVP_Franchise_Lead') );
        INSERT lsmap;

        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        ZVP_UserStaff__c UserStaff = TestFactory.CreateFranchiseUserStaff(f1,'0022',true);

        TestFactory.CreateFranchiseLead(f1,true);

        Group testGroup = new Group(Name = '9999 Queue', Type = 'Queue');
        insert testGroup;
    
        Test.stopTest();
    }

    @IsTest
    static void testChangeOwner() {

        Lead l1 = [select id, name from Lead Limit 1];

        Test.startTest();
        Database.Leadconvert leadConvert1 = new Database.Leadconvert();
        leadConvert1.setLeadId(l1.Id);
        leadConvert1.setConvertedStatus('Qualified');
        leadConvert1.setDoNotCreateOpportunity(false);
        leadConvert1.setSendNotificationEmail(false);
        leadConvert1.setOwnerId(Userinfo.getUserid());
        Database.Leadconvertresult lcr1 = Database.convertLead(leadConvert1);

        System.debug('leadConvert' + lcr1.isSuccess());

        Test.stopTest();

    }
    
    @IsTest
    static void testTeleMktLead() {
        //Account f1 = [Select Id, Name from Account where type = 'Franchise' limit 1];
        
        Test.startTest();
            Lead l1 = new Lead();
            l1.Company = 'Test Tele Lead 1';
            l1.LeadSource = 'Telemarketing';
            //l1.ZVP_Data_Load_ID__c = 'TEL';
            l1.LastName = 'Test Tele 1';
            l1.Email = 'test222@yaya.com';
            l1.ZVP_Franchise_ID__c = 9999;
            //l1.Country = 'United States';
            //l1.ZVP_Franchise__c = f.Id; 
            insert l1; 

            // Assign Lead to Queue
            Group testGroup = [Select id, Name from Group where type = 'Queue' limit 1];
            QueueSobject testQueue = new QueueSObject(QueueId = testGroup.Id, SobjectType = 'Lead');
            
            System.runAs(new User(Id = UserInfo.getUserId())) {   
                insert testQueue;
            }
            l1.OwnerId = testGroup.id;
            update l1;

        Test.stopTest();
    }

    @IsTest
    static void testLeadtoQueue() {
        //Account f1 = [Select Id, Name from Account where type = 'Franchise' limit 1];
        Group testGroup = [Select id, Name from Group where type = 'Queue' limit 1];
        QueueSobject testQueue = new QueueSObject(QueueId = testGroup.Id, SobjectType = 'Lead');
        
        System.runAs(new User(Id = UserInfo.getUserId())) {   
            insert testQueue;
        }

        Test.startTest();
            Lead l7 = new Lead();
            l7.Company = 'Lead from Pardot 7';
            l7.LeadSource = 'FHP Web';
            l7.LastName = 'Test7';
            l7.ZVP_Franchise_ID__c = 9999;
            l7.OwnerId = testGroup.Id;
            insert l7; 
        Test.stopTest();
    }

    
    static testMethod void testFranLeadConvert() {
        
        Account f1 = [Select Id, Name from Account where type = 'Franchise' limit 1];
    Test.startTest();
    

// Test Case 1: Insert W/o Franchsie Lead and Convert Lead
        Lead l1 = new Lead();
        l1.Company = 'Lead Convert Test 1';
        l1.LeadSource = 'Email';
        l1.LastName = 'Test123';
        l1.ZVP_Appointment_Method__c = 'Email'  ;
        l1.RecordTypeId = Util.getRecordType('ZVP_Franchise_Lead');   
        l1.ZVP_Franchise__c = f1.id;
        l1.Country ='US';
        insert l1;  


        Database.Leadconvert leadConvert1 = new Database.Leadconvert();       
        leadConvert1.setLeadId(l1.Id);       
        leadConvert1.setConvertedStatus('Qualified');       
        leadConvert1.setDoNotCreateOpportunity(false);       
        leadConvert1.setSendNotificationEmail(false);               
        leadConvert1.setOwnerId(Userinfo.getUserid());
        Database.Leadconvertresult lcr1 = Database.convertLead(leadConvert1);       
        
        System.debug('leadConvert' + lcr1.isSuccess());
    
    Test.stopTest();

                    
    }           //Unit Test end
    
    static testMethod void testNsLeadConvert() {
        // Test Case : Insert NS Lead and Convert Lead
        Account f1 = [Select Id, Name from Account where type = 'Franchise' limit 1];
    
    
        Valpak_Record_Type_Mapping__c rectyp = new Valpak_Record_Type_Mapping__c();
        rectyp.name = 'Test';
        rectyp.From_Record_Type_Name__c = 'ZVP_National_Sales_Lead';
        rectyp.Target_Object_Name__c = 'ACCOUNT';
        rectyp.To_Record_Type_Name__c = 'ZVP_National_Sales_Business_Account';
        insert rectyp;
        Valpak_Record_Type_Mapping__c rectyp2 = new Valpak_Record_Type_Mapping__c();
        rectyp2.name = 'Testop';
        rectyp2.From_Record_Type_Name__c = 'ZVP_National_Sales_Lead';
        rectyp2.Target_Object_Name__c = 'OPPORTUNITY';
        rectyp2.To_Record_Type_Name__c = 'ZVP_National_Sales_Opportunity';
        insert rectyp2;

                Lead l4 = new Lead();
                l4.Company = 'NS Lead Convert Test';
                l4.LeadSource = 'Other';
                l4.LastName = 'Test4';
                l4.ZVP_Referral_Franchise__c = f1.Id;   
                l4.ZVP_Territory_Franchise__c = f1.Id;  
                l4.ZVP_Approving_Franchise__c = f1.Id;  
                l4.ZVP_Appointment_Method__c = 'Email'  ;   
                l4.ZVP_Clearance_Status__c = 'Approved';
                l4.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Lead');
                l4.Country = 'US';
                insert l4;

                Test.startTest();
        
                Database.Leadconvert leadConvert4 = new Database.Leadconvert();       
                        leadConvert4.setLeadId(l4.Id);
                        leadConvert4.setConvertedStatus('Qualified');
                        leadConvert4.setDoNotCreateOpportunity(false);         
                        leadConvert4.setSendNotificationEmail(false);               
                        leadConvert4.setOwnerId(Userinfo.getUserid());
                        Database.Leadconvertresult lcr4 = Database.convertLead(leadConvert4); 
                        System.debug('leadConvert' + lcr4.isSuccess());
            
            Test.stopTest();
                        
            }           //Unit Test end
@IsTest
static void testPrimaryNTA() {
        
        Lead l1 = [select id, name, PostalCode, ZVP_Franchise__c from Lead Limit 1];
        ZVP_FranchiseNTA__c frnta = new ZVP_FranchiseNTA__c();
        frnta.ZVP_Franchise__c = l1.ZVP_Franchise__c;
        frnta.ZVP_NTA__c = 'AA';
        insert frnta;
        ZVP_Franchise_NTA_Route__c ntart = new ZVP_Franchise_NTA_Route__c();
        ntart.ZVP_FranchiseNTA__c = frnta.id;
        ntart.ZVP_ZIP_Code__c = '33333';
        ntart.ZVP_Carrier_Route__c = '1234';
        insert ntart;

        Test.startTest();
            l1.PostalCode = '33333';
            update l1;
        Test.stopTest();
    }


@IsTest
static void testDeleteLead() {
    Lead l1 = new Lead();
            l1.Company = 'Test Tele Lead 1';
            l1.LeadSource = 'Paid Facebook';
            l1.LastName = 'Test Tele 1';
            l1.Email = 'test222@yaya.com';
            l1.ZVP_Franchise_ID__c = 9999;
            insert l1;   
        test.startTest();
        try{
            delete l1;
        }
        catch (Exception e){

        }
        
        test.StopTest();

    }
@isTest 
static void Test_LeadDueDateCalculate1() {
    Test.startTest();
    Lead l = [select id, name, status, ZVP_Franchise__c from Lead Limit 1];
    l.status = 'Attempt 5';
    update l;

        List<LeadDueDateCalculate.LeadDueDateReq> requests =  new List<LeadDueDateCalculate.LeadDueDateReq> ();
        LeadDueDateCalculate.LeadDueDateReq r = new LeadDueDateCalculate.LeadDueDateReq();
        r.lead = l;
        r.BusinessDays = 5;
        requests.add(r);
        
        LeadDueDateCalculate.CalculateDueDate(requests);

    Test.StopTest();
}  // Test End
  
 @isTest 
static void Test_LeadISCUser() {
     // Create transfer coordinator (will be assigned as new owner)
      /*  User ISCUser = new User(
            FirstName = 'Transfer',
            LastName = 'ISCUser',
            Email = 'ISCUseruser@valpak.com',
            Username = 'ISCUser' + System.currentTimeMillis() + '@test.com',
            Alias = 'transusr',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ZVP_Commission_Plan_Assignment__c = 'Inside Sales Consultant',
            ZVP_Commission_Plan_Effective_Date__c = Date.today(),
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id
        );
        insert ISCUser;*/
    Test.startTest();
    Account acc = [Select Id,ZVP_ISC_1__c, Name,ZVP_Franchise_Status__c from Account where type = 'Franchise' limit 1];
   acc.ZVP_Franchise_Status__c = 'Owned & Operated';
    acc.ZVP_ISC_1__c = UserInfo.getUserId();
    update acc;
   // Create a lead
        Lead testLead = new Lead(
            LastName = 'Test ISCUserLead',
            Company = 'Test Co',
            ZVP_Franchise__c = acc.Id,
            IsConverted = false,
            CreatedDate = System.today().addDays(-1) // Within last 10 days
        );
        insert testLead;
 

    Test.StopTest();
}  // Test End


}