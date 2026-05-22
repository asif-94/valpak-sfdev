@RestResource(urlMapping='/RetailOrderInterface/*')
global with sharing class sfRest_RetailOrderInterface {
//------------------------------------------------------------------------------
/*                          Class Document
1. Retail Order Interface is a Rest Service Class calls the Post from Mule flow
*/

/*                          Class History
SP129 - Create New Class to Save Retail Orders Charges Called from Mule flow with Rest Service Post

*/
//------------------------------------------------------------------------------
    
 @HttpPost
 global static List<ROOrderChgs> IntfPost(List<ROOrderChgs> intfd) {
  List<Account> accts = new List<Account>();
  List<Order__c> ords_upd = new List<Order__c>();
  List<ROOrderChgs> ordchgs_tmp = new List<ROOrderChgs>();
  List<ROOrderChgs> ordchgs_delete = RemoveDeletedChargesFromList(intfd);
  Boolean Update_required = false;
  Integer list_index = 0;
    Set<String> CustIds = new Set<String>();
    Set<String> ordKeys = new Set<String>();
    Set<Integer> dupeInd = new Set<Integer>();
    string ordchgs_key;
     
     
     
//-------------------Find Duplicates from the List with Same Order Key ------------------// 
      
  Id FranOrder_recordTypeId = Util.getRecordType('ZVP_Franchise_Digital_Order');
    

  for (ROOrderChgs oc : intfd){  
    if (oc.RetailOrderID == null) oc.RetailOrderID = 0;
    if (oc.WholesaleProductID == null) oc.WholesaleProductID = 0;
    if (oc.ChargeID == null) oc.ChargeID = 0;
    CustIds.add( oc.FranchiseClientID ); 
    ordchgs_key = util.decimalToString(oc.RetailOrderID) + '-' + util.intToString(oc.WholesaleProductID) + '-' +
                     util.intToString(oc.ChargeID); // Order Line Key
    Boolean ordkeysetsts =  ordKeys.add( ordchgs_key); 
    if ( ordkeysetsts == false) 
        dupeInd.add(list_index);
    list_index++;           // Next Index   
    }
 //-------------------Remove Duplicates from the List with Same Order Key ---------------// 
    for (Integer i: dupeInd )
        intfd.remove(i);
        
 //-------------------Read all Accounts based on External ID ----------------------------// 
                 
    Map<String, Account> CleintsMap = new Map<String, Account>();           
    for (Account a1: [Select ID, Name, ZVP_External_ID__c, OwnerId 
                        from Account where ZVP_External_ID__c in :CustIds
                        //and type in ( 'Client')
                ] ) {
            CleintsMap.put(a1.ZVP_External_ID__c, a1);
     }
 //-------------------Read all Orders based on External ID -----------------------------// 
     
    Map<String, Order__c> OrderssMap = new Map<String, Order__c>();             
    for (Order__c o1: [Select ID, Name,ZVP_Account__c, ZVP_External_Order_ID__c 
                        from Order__c where ZVP_External_Order_ID__c in :ordKeys] ) {
            OrderssMap.put(o1.ZVP_External_Order_ID__c, o1);
     }  
//-------------------Process Interface Data with Orders Upsert ---------------// 
for (ROOrderChgs oc : intfd){
        
     Account fc = CleintsMap.get(oc.FranchiseClientID);
     
     Order__c ord = New Order__c();
    ordchgs_key = util.decimalToString(oc.RetailOrderID) + '-' + util.intToString(oc.WholesaleProductID) + '-' +
                     util.intToString(oc.ChargeID); // Order Line Key
     
     Order__c ord_old = OrderssMap.get(ordchgs_key);        // Read Old Order Charge If Found
     
     if ( ord_old != null)
        ord = ord_old;      // Start with Current Order If Found
    
         ord.RecordTypeId = FranOrder_recordTypeId;     // Valpak Order 
     if ( fc != null) {
           ord.ZVP_Account__c = fc.id;
           ord.ZVP_Digital_Account__c = fc.id;      // Fill Dig Acct Id
           ord.ownerid = fc.ownerid;            // owner of Client Account
           system.debug('Account:' + fc);
     
         if ( oc.WholesaleProductID <> null && oc.WholesaleProductID > 0) {
            ord.Name = fc.name + '-' + oc.ChargeDescription +
                '(' +  util.intToString(oc.WholesaleProductID) + ')';
            if (ord.Name.length() > 80)
                ord.Name = fc.name.left(32) + '-' + oc.ChargeDescription.left(32) +
                '(' +  util.intToString(oc.WholesaleProductID) + ')';
         }
          else {
            ord.Name = fc.name + '-' + oc.ChargeDescription +
                '(' +  util.decimalToString(oc.RetailOrderID) + ')';
                
            if (ord.Name.length() > 80)
                ord.Name = fc.name.left(32) + '-' + oc.ChargeDescription.left(32) +
                '(' +  util.decimalToString(oc.RetailOrderID) + ')';
          }
        if (ord.Name.length() > 80)
            ord.Name = ord.Name.left(80);         
        }       // Franchsie Client Found
            
          
            
         ord.ZVP_External_Order_ID__c = ordchgs_key;
         ord.ZVP_Retail_Order_ID__c = util.decimalToString(oc.RetailOrderID);
         ord.ZVP_Wholesale_Product_ID__c = util.intToString(oc.WholesaleProductID);
         ord.ZVP_Product__c = oc.Product;
         ord.ZVP_Order_Start_Date__c = oc.OrderStartDate;
         ord.ZVP_Order_End_Date__c = oc.OrderEndDate;
         ord.ZVP_Charge_ID__c = util.intToString(oc.ChargeID);
         ord.ZVP_Charge_Description__c = oc.ChargeDescription;
         ord.ZVP_Charge_Category__c = oc.ChargeCategory;
         ord.ZVP_Charge_Amount__c = oc.ChargeAmount;
         ord.ZVP_Rate_Type__c = oc.RateType;
         ord.ZVP_Charge_Start_Date__c = oc.ChargeStartDate;
         ord.ZVP_Charge_End_Date__c = oc.ChargeEndDate;
         ord.ZVP_Campaign_Name__c = oc.CampaignName;
         ord.ZVP_Order_Qty__c = 1;
         
         if ( oc.CurrencyCode == 'CD') oc.CurrencyCode = 'CAD';
         ord.CurrencyIsoCode = oc.CurrencyCode;
 
   
 
// Prefill Data errors
        if (  ord.ZVP_Account__c == null){
        oc.Returncode = 9;
        oc.ReturnMessage = 'Client Not Found:' + oc.FranchiseClientID;
        }
//    if (oc.Returncode == 0)   // No Error so far
     ords_upd.add(ord); 
    }       // All Intf Lines
             
//-------------------Update Orders Data---------------------------------------------------------// 
         
         list_index = 0;    
    Schema.SObjectField extkey = Order__c.Fields.ZVP_External_Order_ID__c;
    
    if ( ords_upd.size() > 0){
    Try {

        List<Database.UpsertResult> saveResults = Database.upsert(ords_upd,extkey, false);
            for (Database.UpsertResult saveResult : saveResults) {
                system.debug('Save Result:' + saveResult);
                if (!saveResult.isSuccess()) {
                    for (Database.Error error : saveResult.getErrors()) {
                     system.debug(error.getMessage());
                     intfd[list_index].Returncode = 9;
                     intfd[list_index].ReturnMessage = intfd[list_index].ReturnMessage + ' ' +
                                            error.getMessage(); 
                    }   // Error Test
                }   // Error
                intfd[list_index].Order_Id = saveResult.getID();
                list_index++;       // Next List Index
                system.debug('Result Index: ' + list_index);
                }   // For Save Results         
    }
    catch (DmlException e) {
        System.debug(e.getMessage());
     }      // DML Error
    }       // Some Data to Update  
    
     //Update Deleted charges
     UpdateDeletedChargesInDB(ordchgs_delete);
         
 return intfd;              // Return Final Results Back
 
        
}       // Interface Post Method

    public static List<ROOrderChgs> RemoveDeletedChargesFromList(List<ROOrderChgs> allCharges){
        List<ROOrderChgs> ordchgs_delete = new List<ROOrderChgs>();    
        Integer j = 0;
        while (j < allCharges.size()){
            if(allCharges[j].Status == 'D'){
                ordchgs_delete.add(allCharges.remove(j));
            }else{
                j++;
            }
        }  
        return ordchgs_delete;
    }
    
    public static List<Order__c> UpdateDeletedChargesInDB(List<ROOrderChgs> deletedCharges){
        //Get charge Ids
        List<String> chargeIdsToDelete = new List<String>();
        for (ROOrderChgs c : deletedCharges){
            chargeIdsToDelete.add(util.intToString(c.ChargeId));
        }
        //Get records where charge Id matches the deleted charges        
        List<Order__c> records = [Select Id, ZVP_Charge_ID__c, ZVP_Order_Status__c From Order__c Where ZVP_Charge_ID__c in :chargeIdsToDelete];
                
        if(records.size() > 0){
            try{
            List<Database.DeleteResult> results = Database.delete(records, false);
            Integer list_index = 0;
            for (Database.DeleteResult deleteResult : results) {
                system.debug('Delete Result:' + deleteResult);
                if (!deleteResult.isSuccess()) {
                    for (Database.Error error : deleteResult.getErrors()) {
                     system.debug(error.getMessage());
                     deletedCharges[list_index].Returncode = 9;
                     deletedCharges[list_index].ReturnMessage = deletedCharges[list_index].ReturnMessage + ' ' +
                                            error.getMessage(); 
                    }   // Error Test
                }   // Error
                deletedCharges[list_index].Order_Id = deleteResult.getID();
                list_index++;       // Next List Index
                system.debug('Result Index: ' + list_index);
                }   // For Save Results  
                      
            }
            catch (DmlException e) {
                System.debug(e.getMessage());
            }       // DML Error            
        }        
        
        return records;
    }
    
//--------------------------------------------------------------------------------------------//

// Global Structure
  global class ROOrderChgs {


        global Integer FranchiseID;
        global String FranchiseClientID;
        global Decimal RetailOrderID;
        global Integer WholesaleProductID  ;
        global String Product;
        global Date OrderStartDate;
        global Date OrderEndDate;
        global Integer ChargeID;
        global String ChargeDescription;
        global String ChargeCategory;
        global Decimal ChargeAmount;
        global String RateType;
        global Date ChargeStartDate;
        global Date ChargeEndDate;
        global String CampaignName;
        global String CurrencyCode  ; // USD/CAD   
        global String Status; // A for new/updated, D for deleted
      
        global Integer Returncode   ;
        global String ReturnMessage ;    
        global ID Order_Id  ;       // Return Order SFDC Id  

    }
    
    
}       // End of Rest Class