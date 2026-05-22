global class Platform_Event_ForLead {
        //------------------------------------------------------------------------------
/*                          Class Document
1. invocable Class For Lead Platform Event
*/ 
//------------------------------------------------------------------------------   
  @InvocableMethod(label='PlatForm Event on Lead')
  global static void RaiseLeadPlatFormEvent(List<LeadPEReq> requests) {
      string str_input;

      str_input = json.serialize(requests );        // Covert List to String
      if ( System.isBatch() || System.isFuture()  )  
        CreateLeadPlatFormEventNow(str_input);
      else
        CreateLeadPlatFormEventfuture(str_input);

  }  // Invokable Method

// Call Future Call,   
@future   
public static void CreateLeadPlatFormEventfuture(String input) {
    CreateLeadPlatFormEventNow(input);
}

// Call Now to Raise PEs  
 public static void CreateLeadPlatFormEventNow(String input) {
    List<Platform_Event_ForLead.LeadPEReq> requests = New List<Platform_Event_ForLead.LeadPEReq>();
    List<Activity_on_Lead__e> LeadPEEvents = new List<Activity_on_Lead__e>();
    Set<id> ids = new Set<id>();
    system.debug('input:' + input  );
    requests = (List<Platform_Event_ForLead.LeadPEReq> ) json.deserialize(input, List<Platform_Event_ForLead.LeadPEReq>.class );
    system.debug('Requests:' +requests  );  // Convert String to List back
    for (Platform_Event_ForLead.LeadPEReq l: requests )
        ids.add(l.Lead_Id);

    system.debug('Ids:' + ids);

    Util.wait(10000);       // 10 Seconds Wait before Read Lead
    Map<Id, Lead > mapLead = new Map<Id, Lead > ( [select Id, Name , Status
                                                from Lead where id in :Ids  ] ) ;
    system.debug('Map Lead:' + mapLead);

    
    for (Platform_Event_ForLead.LeadPEReq l: requests ) {
     if ( mapLead.get(l.Lead_Id) == null ) continue;    // skip if Lead Not Found, so No Platform Event

     LeadPEEvents.add( New Activity_on_Lead__e(Lead_Id__c = l.Lead_Id,
                                                Converted_Contact_Id__c = l.Converted_Contact_Id,
                                                is_Create__c = l.is_Create,
                                                is_Address_Changed__c = l.is_Address_Changed,
                                                is_Catg2_Changed__c = l.is_Catg2_Changed,
                                                is_Clearance_Status_Changed__c = l.is_Clearance_Status_Changed,
                                                is_Form_Success_Counter_Changed__c = l.is_Form_Success_Counter_Changed,
                                                is_Owner_Changed__c = l.is_Owner_Changed,
                                                is_Owner_Queue_Changed__c = l.is_Owner_Queue_Changed,
                                                is_Status_Changed__c = l.is_Status_Changed,
                                                Lead_Owner_is_Queue__c = l.Lead_Owner_is_Queue,
                                                Previous_Lead_Owner_is_Queue__c = l.Previous_Lead_Owner_is_Queue ));    
    }   // For all Tasks
    if ( LeadPEEvents.size() > 0) 
        List<Database.SaveResult> results = EventBus.publish(LeadPEEvents);

 }      // Future Update
 
// Input Structure with Object to Process the Business Date Calc
  global class LeadPEReq {
    @InvocableVariable(required=true)       public id   Lead_Id;

    @InvocableVariable(required=false)      public String  Converted_Contact_Id;

    @InvocableVariable(required=true)       public Boolean is_Create;

    @InvocableVariable(required=false)      public Boolean is_Address_Changed;

    @InvocableVariable(required=false)      public Boolean is_Catg2_Changed;

    @InvocableVariable(required=false)      public Boolean is_Clearance_Status_Changed;

    @InvocableVariable(required=false)      public Boolean is_Form_Success_Counter_Changed;

    @InvocableVariable(required=false)      public Boolean is_Owner_Changed;

    @InvocableVariable(required=false)      public Boolean is_Owner_Queue_Changed;

    @InvocableVariable(required=false)      public Boolean is_Status_Changed;

    @InvocableVariable(required=false)      public Boolean Lead_Owner_is_Queue;

    @InvocableVariable(required=false)      public Boolean Previous_Lead_Owner_is_Queue;

    }


  class LeadDueDateCalculateException extends Exception {}
 
    
}