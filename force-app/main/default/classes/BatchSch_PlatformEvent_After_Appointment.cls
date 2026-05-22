global with sharing class BatchSch_PlatformEvent_After_Appointment implements schedulable{   
 
   global void execute(SchedulableContext sc) {
 
    Batch_PlatformEvent_After_Appointment b = new Batch_PlatformEvent_After_Appointment() ;
    database.executebatch(b , 100);
 
    }       // method Execute

}