global class  Platform_Event_ForTask {
    //------------------------------------------------------------------------------
/*                          Class Document
1. invocable Class 
*/ 
//------------------------------------------------------------------------------   
  @InvocableMethod(label='PlatForm Event on Task')
  global static void RaiseTaskPlatFormEvent(List<TaskPEReq> requests) {
      string str_input;

      str_input = json.serialize(requests );        // Covert List to String
    
    if ( System.isBatch() || System.isFuture()  )  
        CreateTaskPlatFormEventNow(str_input);
      else
        CreateTaskPlatFormEventFuture(str_input);

  }  // Invokable Method

// Call Future Call,   
@future   
 public static void CreateTaskPlatFormEventFuture(String input) {
     CreateTaskPlatFormEventNow(input);
 }

// Call Now to Raise PE 
  public static void CreateTaskPlatFormEventNow(String input) {
    List<Platform_Event_ForTask.TaskPEReq> requests = New List<Platform_Event_ForTask.TaskPEReq>();
    List<ZVP_Activity_on_Task__e> TaskPEEvents = new List<ZVP_Activity_on_Task__e>();
    Set<id> ids = new Set<id>();
    system.debug('input:' + input  );
    requests = (List<Platform_Event_ForTask.TaskPEReq> ) json.deserialize(input, List<Platform_Event_ForTask.TaskPEReq>.class );
    system.debug('Requests:' +requests  );  // Convert String to List back
    for (Platform_Event_ForTask.TaskPEReq t: requests )
        ids.add(t.ActivityId);

    system.debug('Ids:' + ids);

      if ( !Test.isRunningTest() )
    Util.wait(1000);       // 1 Seconds Wait before Read Task
    Map<Id, Task > mapTask = new Map<Id, Task > ( [select Id, Subject , Status
                                                from Task where id in :Ids  ] ) ;
    system.debug('Map Task:' + mapTask);

    
    for (Platform_Event_ForTask.TaskPEReq t: requests ) {
     if ( mapTask.get(t.ActivityId) == null ) continue; // skip if Task Not Found, so No Platform Event

     TaskPEEvents.add( New ZVP_Activity_on_Task__e(ActivityId__c = t.ActivityId,
                                                Activity_Sub_Text__c = t.Activity_Sub_Text,
                                                Activity_Date_Time__c = t.Activity_Date_Time,
                                                Activity_UserId__c = t.Activity_UserId,
                                                isCreate__c = t.isCreate ));    
    }   // For all Tasks
    if ( TaskPEEvents.size() > 0) {
        List<Database.SaveResult> results = EventBus.publish(TaskPEEvents);
         System.debug('Task PE Raised:' + TaskPEEvents.size() );
    }

 }      // Future Update
 
// Input Structure with Object to Process the Business Date Calc
  global class TaskPEReq {
    @InvocableVariable(required=true)
        public id ActivityId;

    @InvocableVariable(required=false)
        public String Activity_Sub_Text;

    @InvocableVariable(required=false)
        public Datetime Activity_Date_Time;

    @InvocableVariable(required=true)
        public id Activity_UserId;

    @InvocableVariable(required=true)
        public Boolean isCreate;


   }


  class LeadDueDateCalculateException extends Exception {}
 
    
}