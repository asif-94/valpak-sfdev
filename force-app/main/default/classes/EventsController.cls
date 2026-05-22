public with sharing class EventsController  {
    @AuraEnabled
     public static List<Event> MyEvent() {
         if (!Schema.sObjectType.Event.fields.subject.isAccessible()){

          return NULL;

         }
        return [SELECT Id,Subject,StartDateTime,EndDateTime,Location , Type 
                FROM Event WHERE OwnerId = :UserInfo.getUserId() 
                and StartDateTime >= TODAY 
                and IsPrivate=false 
                order by StartDateTime, Subject  limit 500 ];    
    }
    
    @AuraEnabled
     public static List<Event> EventByFilter(string fltr) {
        
         if (!Schema.sObjectType.Event.fields.subject.isAccessible()){

          return NULL;

         }
         List <Event> EventList = new List <Event> (); 
       
         string query='',whereClause='';
         if(fltr =='AllFuture'){
            whereClause='and StartDateTime >= TODAY';
         
         }else if( fltr ==  'ThisMonth'){
             whereClause='and StartDateTime = THIS_MONTH';   
         }
         else if(fltr == 'Today'){
             whereClause='and StartDateTime = TODAY';   
         
         }
         else if(fltr == 'Tomorrow'){
             whereClause='and StartDateTime = TOMORROW';   
         
         }
         else if(fltr == 'LastSevenDays'){
             whereClause='and (StartDateTime = LAST_N_DAYS:7 OR StartDateTime = TODAY)';   

         }
         else if(fltr == 'NextSevenDays'){
             whereClause='and (StartDateTime = NEXT_N_DAYS:7 OR StartDateTime = TODAY)';   
         
         }else {
             
             whereClause='and StartDateTime = YESTERDAY';  
         }
         
         
         query = 'SELECT Id,Subject,StartDateTime,EndDateTime,Location, type  ' +
             ' FROM Event  WHERE (ownerId = \'' + UserInfo.getUserID() + '\' and IsPrivate=false ) '
             + whereClause +' order by StartDateTime, Subject limit 500'; 
         EventList = Database.query(query);      
         return EventList;
    }
}