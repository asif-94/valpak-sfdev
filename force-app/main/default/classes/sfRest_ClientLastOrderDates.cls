@RestResource(urlMapping='/ClientLatestOrderDates/*')
global with sharing class sfRest_ClientLastOrderDates {

// Define the Web Service Inout and Output Structure with List
  global class ClientDates_intf{
    webservice  Integer     Line_index  ;
        webservice  String ClientId ;
        webservice  date PrintDate  ;
        webservice  date DigDate;
        webservice  Integer     Return_code ;
        webservice  String      Return_Message  ;       
  public ClientDates_intf() {
            
        }
   }        // Interface Structure

@HttpPost   
  global static List<ClientDates_intf> updateClientDate(List<ClientDates_intf> intfdata) {

    system.debug('intfdata:' + intfdata);

    Date dtdef = Date.newInstance(1900, 01, 01);  
  
  List<Account> accts_upd = new List<Account>();
  Boolean Update_required = false;
  
// Read all the Extranal ID Accounts into a Map    
    Set<String> extIds = new Set<String>();
  for (ClientDates_intf clin : intfdata)
            extIds.add( clin.ClientId );
            
    Map<String, Account> acctsMap = new Map<String, Account>();             
    for (Account a1: [Select ID, Name, ZVP_Latest_Print_Order_Date__c,
                                        ZVP_Latest_Digital_Order_Date__c, ZVP_External_ID__c 
                        from Account where ZVP_External_ID__c in :extIds
                                                  //  and type = 'Client'
                                                ] ) {
            acctsMap.put(a1.ZVP_External_ID__c, a1); }
                                                    
// For Each Input Record Find the Matching Account and Update the Dates,
// If Not Found then Return Error Code and Error Message                                                    
    for (ClientDates_intf clin : intfdata){
            Update_required = false;
            
            Account clntAcct = acctsMap.get(clin.ClientId);
            if ( clntAcct == null){
            clin.Return_code = 10;
            clin.Return_Message =  'No Client Found for External ID: ' + clin.ClientId ;
            continue;               
            }
 // null = no change to the date, so no update in Salesforce           
 // 1/1/1900 = There is no history of orders for the customer, so Salesforce should show blanks  
 // NOT 1/1/1900 – Update the field to this value (if it has changed)  

            Account clntTemp = clntAcct;
            // Print Date
            if ( clin.PrintDate != null ){
              if (clin.PrintDate == dtdef ) {
                    clntTemp.ZVP_Latest_Print_Order_Date__c = null;
                    Update_required = true;
                  }
              else if (clntTemp.ZVP_Latest_Print_Order_Date__c <> clin.PrintDate) { // Dt Change
                    clntTemp.ZVP_Latest_Print_Order_Date__c = clin.PrintDate;
                    Update_required = true;
                  }
            }
            // Digital Date
            if ( clin.DigDate != null) {
              if (clin.DigDate == dtdef  ){
                clntTemp.ZVP_Latest_Digital_Order_Date__c = null;
                Update_required = true;
                }
                else if (clntTemp.ZVP_Latest_Digital_Order_Date__c <> clin.DigDate) { // Dt Change
                clntTemp.ZVP_Latest_Digital_Order_Date__c = clin.DigDate;
                Update_required = true;
                }
            }
            /*
                if (clntTemp.ZVP_Latest_Print_Order_Date__c != clin.PrintDate ) {
                  Update_required = true;
                  if (clin.PrintDate != dtdef ) {
                    clntTemp.ZVP_Latest_Print_Order_Date__c = clin.PrintDate;
                  }
                  else {
                    clntTemp.ZVP_Latest_Print_Order_Date__c = null;
                  }
                  
                }
                    
 
            
                if (clntTemp.ZVP_Latest_Digital_Order_Date__c != clin.DigDate){
                  Update_required = true;
                  if (clin.DigDate != dtdef  ){
                  clntTemp.ZVP_Latest_Digital_Order_Date__c = clin.DigDate;
                  }
                  else {
                    clntTemp.ZVP_Latest_Digital_Order_Date__c = null;
                  }
                }
            */
            if ( Update_required == true ) {
            accts_upd.add(clntTemp);                // Add to Update List
            clin.Return_code = 0;   
          clin.Return_Message = 'Client: '+ clntAcct.Name + 
                                                    ' External ID: ' + clntAcct.ZVP_External_ID__c + 
                                                        ' Update Success';
            }
            else {
            clin.Return_code = 0;   
          clin.Return_Message = 'Client: '+ clntAcct.Name + 
                                                    ' External ID: ' + clntAcct.ZVP_External_ID__c + 
                                                        ' Update Not Required';             
            }

     }      // Loop at Intf Data
    // system.debug(accts_upd);
    Map<Id,String> mapUpdResults = New Map<Id,String>();

     if(!accts_upd.isEmpty()){
         Database.SaveResult[] srList = Database.update(accts_upd, false);
         system.debug(srList);
// Iterate through each returned result
         Integer index = -1;
         for (Database.SaveResult sr : srList) {
             index++;
             if (sr.isSuccess()) {
                 // Operation was successful, so get the ID of the record that was processed
                 System.debug('Successfully inserted account. Account ID: ' + accts_upd[index].id);
                 mapUpdResults.put(sr.getId(),'Success');
             }
             else {
                 // Operation failed, so get all errors
                 for(Database.Error err : sr.getErrors()) {
                     System.debug('The following error has occurred.' + accts_upd[index].id);
                     System.debug(err.getStatusCode() + ': ' + err.getMessage());
                     System.debug('Account fields that affected this error: ' + err.getFields());
                     mapUpdResults.put(accts_upd[index].id, 'Error:' + err.getStatusCode() + ': ' + err.getMessage() );
                 }
             }
         } // Save Results
     }     // Ready to Save
    system.debug(mapUpdResults);
    for (ClientDates_intf clin : intfdata) {
        Account clntAcct = acctsMap.get(clin.ClientId);
        if (clntAcct == null) Continue;
        String s = mapUpdResults.get(clntAcct.id);
        if ( s == null) Continue;
        if ( s == 'Success'){
            clin.Return_code = 0;
        }
        else {
            clin.Return_code = 9;
            clin.Return_Message = 'Client: '+ clntAcct.Name +
                            ' External ID: ' + clntAcct.ZVP_External_ID__c + ':'  + s;
            system.debug(clin.ClientId + clin.Return_Message );
        }
    }
    return intfdata;
}
    
  
  @HttpGet
  global static List<Account> getClient() {
    String ClientId = RestContext.request.params.get('ClientId');
    List<Account> clntAccts = [Select ID,ZVP_External_ID__c,
                                         Name, ZVP_Latest_Print_Order_Date__c,
                                        ZVP_Latest_Digital_Order_Date__c, ZVP_Latest_Order_Date__c 
                        from Account where ZVP_External_ID__c = :ClientId
                                                   // and type = 'Client'
                        ];
        return clntAccts;                                                   
    
  }
  

}