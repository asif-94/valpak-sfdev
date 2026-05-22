global class Batch_PlatformEvent_After_Appointment implements Database.Batchable<sObject> {
//------------------------------------------------------------------------------
/*                          Class Document
1. Create New Class to Raise Platform Events after Activity Event (Appointment)
*/
/*                          Class History
SP143 - Create New Class to Raise Platform Events after Activity Event (Appointment)

*/
// The Following Code will be Executed to Run Hourly at 0 Min using Developer Console->Execute Anonymous Window
// system.schedule('PlatformEvent_After_Appointment0', '0 0 * * * ?', new BatchSch_PlatformEvent_After_Appointment());

// Run Now in Console->Execute
// Id batchJobId = Database.executeBatch(new Batch_PlatformEvent_After_Appointment(), 200);
//------------------------------------------------------------------------------

    String query;
    DateTime vStartDateTime = system.Now() - ( 2 / 24.0 ) ;
    DateTime vEndDateTime = system.Now() - ( 1 / 24.0 ) ;   // Events finish 1 Hour before Current Time

    global Batch_PlatformEvent_After_Appointment() {
      vStartDateTime = (DateTime) Valpak__c.getOrgDefaults().get(Valpak__c.PlatformEvent_After_Appointment_Sucess__c);
      system.debug('Start:' + vStartDateTime) ; 
      system.debug('End:' + vEndDateTime) ; 
    }
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        query = 'select Id, Subject from Event ' + 
                    ' where ZVP_Outcome__c = \'\' ' +
                    ' and RecurrenceActivityId = null ' + 
                    ' and EndDateTime > :vStartDateTime and EndDateTime <= :vEndDateTime';
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<Event> scope) {
    List<ZVP_Appointment_Finished__e> ApptFinishEvents = new List<ZVP_Appointment_Finished__e>();
    for(Event e : scope) {
        ApptFinishEvents.add( New ZVP_Appointment_Finished__e(Event_Id__c = e.id));
        }
 


    // Call method to publish events
    List<Database.SaveResult> results = EventBus.publish(ApptFinishEvents);

    // Inspect publishing result for each event
    for (Database.SaveResult sr : results) {
    if (sr.isSuccess()) {
         System.debug('Successfully published event.');
    } else {

        for(Database.Error err : sr.getErrors()) {
            System.debug('Error returned: ' +
                        err.getStatusCode() +
                        ' - ' +
                        err.getMessage());
            }
        }       
    }
    }       // Execute
    
    global void finish(Database.BatchableContext BC) {
         
        Valpak__c vpConfig;
        vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
        vpConfig.PlatformEvent_After_Appointment_Sucess__c = vEndDateTime;
        upsert vpConfig;
        system.debug('Last Success:' + vEndDateTime) ; 
    }
    

}