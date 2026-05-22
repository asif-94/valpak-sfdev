@isTest
private class Test_Lead_PB_BulkTesting {
    /*
  public static Account f = TestFactory.CreateFranchiseAccount('9999');
 
    @isTest static void test_create_leads_1() {

        List<Lead> LeadsToInsertUpd = new List<Lead>{}; 

        Test.startTest();   

        for(Integer x=0; x<200;x++){ 
            Lead l = new Lead();
            l.Company = 'Bulk Lead  ' + x;
            l.LeadSource = 'FHP Web';
            l.ZVP_Franchise__c = f.id;
            l.LastName = 'Test' + x;
            LeadsToInsertUpd.add(l);    
        
        }   // For 200 Records      
        Insert LeadsToInsertUpd;  

        Test.StopTest();         
    }       // Test 1
    
    @isTest static void test_createUpdate_2() {
        List<Lead> LeadsToInsertUpd = new List<Lead>{}; 
    Test.startTest();
        for(Integer x=0; x<200;x++){ 
            Lead l = new Lead();
            l.Company = 'Bulk Lead  ' + x;
            l.LeadSource = 'FHP Web';
            l.ZVP_Franchise__c = f.id;
            l.LastName = 'Test' + x;
            LeadsToInsertUpd.add(l);    
        
        }   // For 200 Records      
        Insert LeadsToInsertUpd;  

       

        for ( Lead l: LeadsToInsertUpd) {
            l.status = 'Attempt 2';
        }
        Update LeadsToInsertUpd;  

        Test.StopTest(); 
    }       // Test 2
    
@isTest static void test_Lead_PERaise_3() {
        List<Lead> LeadsToInsertUpd = new List<Lead>{}; 
    Test.startTest();
        for(Integer x=0; x<100;x++){ 
            Lead l = new Lead();
            l.Company = 'Bulk Lead  ' + x;
            l.LeadSource = 'FHP Web';
            l.ZVP_Franchise__c = f.id;
            l.LastName = 'Test' + x;
            LeadsToInsertUpd.add(l);    
        
        }   // For 200 Records      
        Insert LeadsToInsertUpd;  

            
        for ( Lead l: LeadsToInsertUpd) {
            l.status = 'Attempt 2';
        }
        Update LeadsToInsertUpd;  

     
        List<Activity_on_Lead__e> lstleadEvent = new List<Activity_on_Lead__e>{}; 

        for ( Lead l: LeadsToInsertUpd) {
 
        Activity_on_Lead__e leadEvent = new Activity_on_Lead__e(
                                             Lead_Id__c= l.id,
                                             is_Create__c = false,
                                             is_Status_Changed__c = true,  
                                             Lead_Owner_is_Queue__c = False); 
        lstleadEvent.add(leadEvent);
        }
        List<Database.SaveResult> lstsr = EventBus.publish(lstleadEvent);
        Test.StopTest(); 
    }       // Test 3
*/
}