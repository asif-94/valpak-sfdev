global class LeadDueDateCalculate {
//------------------------------------------------------------------------------
/*                          Class Document
1. invocable Class to Calculate Due Date
*/
/*                          Class History
SP - invocable Class to Calculate Due Date
SP144 - Change Class to Future class, so No Apex CPU Error
*/ 
//------------------------------------------------------------------------------   
  @InvocableMethod(label='Lead Due Date Calculation')
  global static void CalculateDueDate(List<LeadDueDateReq> requests) {
    List<ID> lstids = new List<ID> ();
    Integer tempBusinessDays = 0;
    Boolean Set_with_Null = false;
    for (LeadDueDateReq request : requests) {
        lstids.add(request.lead.id);
        tempBusinessDays = request.BusinessDays;
        if ( request.Set_with_Null != null ){
            Set_with_Null = request.Set_with_Null;
        }
    }   
    
    call_CalculateDueDate_Update(lstids, tempBusinessDays, Set_with_Null);
    
  }  // Invokable Method
  
// Call Future Call, so Lead will be Update in Bkg Apex Job and No CPU Timeout  
@future   
 public static void call_CalculateDueDate_Update(List<ID> ids, Integer BusinessDays, boolean Set_with_Null) {
    
     List<Lead> lstLeads = [select id, Name, ZVP_Due_Date__c from Lead l where id in :ids ];
     for (Lead l :  lstLeads) {
        if (Set_with_Null)
            l.ZVP_Due_Date__c = null;
        else
         l.ZVP_Due_Date__c = Util.AddBusinessDays(Date.today(), BusinessDays);
     }
     
     if ( lstLeads.size() > 0) {
// Allow Updates with Dupes, so it will not fail in PB
        Database.DMLOptions dml = new Database.DMLOptions();  
        dml.DuplicateRuleHeader.allowSave = true; 
     
        Database.update(lstLeads, dml);
     }
 }      // Future Update
 
// Input Structure with Object to Process the Business Date Calc
  global class LeadDueDateReq {
    @InvocableVariable(required=true)
    public Lead lead;

    @InvocableVariable(required=true)
    public Integer BusinessDays;

   @InvocableVariable(required=false)
    public Boolean Set_with_Null;


   }


  class LeadDueDateCalculateException extends Exception {}
 
    
}