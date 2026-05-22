@isTest
private class Test_Batch_PlatformEvent_After_Appt {
    
    @isTest static void test_method_one() {
 Test.startTest();

// Set Custom Settings for Testing
    Valpak__c   vpConfig;
    vpConfig = Valpak__c.getOrgDefaults() ;  
    vpConfig.Valpak_Server_URL__c = 'Test';
    vpConfig.Web_Service_Username__c = 'test';
    vpConfig.Web_Service_Password__c = 'test';

    vpConfig.PlatformEvent_After_Appointment_Sucess__c = system.Now() - 5 ;  
    upsert vpConfig;
           
 
                    
// Create Contacts for Client    
    List<Event> EventsToInsert = new List<Event>{}; 
     for(Integer x=0; x<25;x++){ 
        Event e = new Event();
        e.StartDateTime = system.Now() - 2;
        e.EndDateTime = system.Now() - 1;
        e.subject = 'Platform Event Test' + x;
        EventsToInsert.add(e);  
    }   // For Bulk Records     
    Insert EventsToInsert;

    
  //  BatchSchedule_Contacts_SyncToPardot schJob = new  BatchSchedule_Contacts_SyncToPardot();
//  String sch = '0 0 1 * * ?';
//  String jobID = system.schedule('Contacts Sync', sch, schJob);
 Id batchJobId = Database.executeBatch(new Batch_PlatformEvent_After_Appointment(), 200);
            
 Test.stopTest();
        
    }
 
    
}