@isTest 
private class  Test_LeadTestCases {

@testSetup static void setup() {
   // TestFactory.SetupTestData();
}

/*
@isTest static void Test_TelmktAppointDateTime() {
    Test.startTest();
    Lead l = [select id, name from Lead where Leadsource = 'Other'];      
    l.ZVP_Data_Load_ID__c = 'TEL123';
    l.ZVP_Appt_Date__c = system.today();
    l.ZVP_Appt_Time__c = '7:30 AM';
    update l;

Test.StopTest();
}   // Test End

@isTest static void Test_TelmktLeadCreate() {
    Test.startTest();
    Account f = [Select id, Name from Account where AccountNumber = '9999'];
    Lead l = TestFactory.CreateFranchiseLead(f, false);
    l.Leadsource = 'Telemarketing';

    l.ZVP_Data_Load_ID__c = 'TEL123';
    insert l;

Test.StopTest();
}   // Test End

@isTest static void Test_fhpLeadsAssignFran() {
    Test.startTest();
    Account f = [Select id, Name from Account where AccountNumber = '9999'];
    Lead l = TestFactory.CreateFranchiseLead(f, false);
    l.Leadsource = 'FHP Web';
    l.ZVP_Franchise__c = null;
    l.ZVP_Franchise_ID__c = 9999;
    insert l;

    Test.StopTest();
// System.assertEquals( e.getMessage().contains('Franchise is Required Entry for Lead '),
//                 true);
    
}   // Test End

@isTest static void Test_othLeadsAssignFran() {
    Test.startTest();
    Account f = [Select id, Name from Account where AccountNumber = '9999'];
    Lead l = TestFactory.CreateFranchiseLead(f, false);
    l.Leadsource = 'Other';
    l.ZVP_Franchise__c = null;
    insert l;

    Test.StopTest();
// System.assertEquals( e.getMessage().contains('Franchise is Required Entry for Lead '),
//                 true);
    
}   // Test End

@isTest static void Test_EmailOptOut() {
    Test.startTest();
    Lead l = [select id, name from Lead where Leadsource = 'Other']; 
    l.company = 'This is to test Lead Email Optout';     
    l.pi__url__c = 'TestUrl';
    l.HasOptedOutOfEmail = true;
    l.Email = 'testEmailOptout@yaya.com';
    update l;

    Test.StopTest();
}  // Test End

@isTest static void Test_OwnerChange() {
    Test.startTest();
    Lead l = [select id, name from Lead where Leadsource = 'FHP Web']; 
    zvp_userStaff__c us1  = [select id, name, ZVP_User__c from zvp_userStaff__c where name = '99990011' ] ; 
    group g = [select id, name from group where Name = '9999 Queue']  ; 
    l.OwnerId = g.id;
    update l;

    l.OwnerId = us1.ZVP_User__c;
    update l;
    Test.StopTest();
}  // Test End


@isTest static void Test_LeadDueDateCalculate1() {
    Test.startTest();
    Lead l = [select id, name,Status  from Lead where Leadsource = 'FHP Web']; 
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
*/
/*
@isTest static void Test_LeadsContact_To_Pardot() {
    Test.startTest();

        Account f = [Select id, Name from Account where AccountNumber = '9999'];

        LeadsContact_To_Pardot lctop = new LeadsContact_To_Pardot();
        lctop.sel_franchise.ZVP_Franchise__c = f.id;
        lctop.findLeadsContacts();

        Lead l = lctop.getsel_franchise();
        List<LeadsContact_To_Pardot.Leadwrapper> ll = lctop.getLlist();
        List<LeadsContact_To_Pardot.contactwrapper> cl = lctop.getclist();
        lctop.getSelected();
        lctop.getSelected_c();

        List<LeadsContact_To_Pardot.leadwrapper> leadList =  new List<LeadsContact_To_Pardot.leadwrapper> ();
        List<LeadsContact_To_Pardot.contactwrapper> contactList = new List<LeadsContact_To_Pardot.contactwrapper> ();

    Test.StopTest();
}  // Test End

@isTest static void Test_LeadsContact_To_Pardot_sync() {
    Test.startTest();

        Account f = [Select id, Name from Account where AccountNumber = '9999'];
        List<Lead> ll = [select id, Name, pi__url__c from Lead limit 3];
        for ( Lead  lt :  ll )
            lt.pi__url__c = 'test';
        update ll;
         List<Contact> cc = [select id, Name, pi__url__c from Contact limit 3];
        for ( Contact  ct :  cc )
            ct.pi__url__c = 'test';
        update cc;
        

        LeadsContact_To_Pardot lctop = new LeadsContact_To_Pardot();
        lctop.sel_franchise.ZVP_Franchise__c = f.id;
        lctop.sel_franchise.donotcall = true; // Show Synced Leads
        lctop.findLeadsContacts();

        for (LeadsContact_To_Pardot.leadwrapper ldwrapper : lctop.leadList)
        ldwrapper.selected = true;
        for (LeadsContact_To_Pardot.contactwrapper ctwrap : lctop.ContactList)
        ctwrap.selected = true;



        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStatusCode(200);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        lctop.addSelectedLeadsContacts();

    Test.StopTest();
}  // Test End
*/
@isTest static void test_Lead_PERaise_3() {
   
    Test.startTest();
    List<Activity_on_Lead__e> lstleadEvent = new List<Activity_on_Lead__e>{}; 

        for ( Lead l: [Select Id, name from Lead]) {
 
        Activity_on_Lead__e leadEvent = new Activity_on_Lead__e(
                                             Lead_Id__c= l.id,
                                             is_Create__c = false,
                                             is_Status_Changed__c = true,  
                                             Lead_Owner_is_Queue__c = False); 
        lstleadEvent.add(leadEvent);
        }
        List<Database.SaveResult> lstsr = EventBus.publish(lstleadEvent);

    Test.StopTest();
} // Test End

}