@RestResource(urlMapping='/GraphicStatusInterface/*')
global with sharing class sfRest_GraphicStatusInterface {
//------------------------------------------------------------------------------
/*                          Class Document
1. Graphic Status Interface is a Rest Service Class calls the Post from Mule flow
*/

/*                          Class History
SP112 - Create New Class to Save Orders Data Called from Mule flow with Rest Service Post
SP140 - Version Desc for print Orders Added to Class Input and Populate Order object
SP248 - Add Sequence is Part of Order Key and Populate MDC Order or Ref Ad
CRM-24691 - Bug List Index Out of Bounds
*/
//------------------------------------------------------------------------------
    
// Reset Service Post method to Post the Data from Other Systems    
 @HttpPost
 global static List<OrderStatus> IntfPost(List<OrderStatus> intfd) {
  
     Map<String,OrderStatus> orderKeyOrderStatusMap = new Map<String,OrderStatus>();
     List<OrderStatus> dedupeIntfd = new List<OrderStatus>();
      List<Account> accts = new List<Account>();
      List<Order__c> ords_upd = new List<Order__c>();
      List<OrderStatus> ords_tmp = new List<OrderStatus>();
      List<Case> CaseUpd = new List<Case>();
      Boolean Update_required = false;
      Integer list_index = 0;
      Id FranOrder_recordTypeId = Util.getRecordType('ZVP_Franchise_Order');
// Read all the Advertiser External ID into a Map, Order Ids into Map    
    Set<String> CustIds = new Set<String>();
    Set<String> ordIds = new Set<String>();
    Set<Integer> dupeInd = new Set<Integer>();
    Set<String> grpRefAds = new Set<String>();
    Set<String> slhstIds = new Set<String>();
    Set<String> dvstIds = new Set<String>();
      
    
     
     
for (OrderStatus os : intfd){
    //system.debug('listindex: ' + list_index);
    if ( os.ClientSequence == 0 || os.ClientSequence == null)    
        os.ClientSequence = 1;      // Set Default 1 if Not Passed
    CustIds.add( os.AdvertiserExtId ); 
    string OrderKey = os.GraphicBatch + '-' + os.ClientSequence;
    system.debug('orderkey: ' + orderkey);
    
   // Boolean ordidsetsts =  ordIds.add(OrderKey); 
    if ( os.ParentOrderID != '')
        ordIds.add( os.ParentOrderID + '-' + os.ClientSequence);
  /*  if ( ordidsetsts == false) {
        dupeInd.add(list_index);
    system.debug('dupeInd add: ' + list_index);
    } */
    if ( Util.cleanupString(os.GraphicReference) <> null)
        grpRefAds.add(Util.cleanupString(os.GraphicReference));
	//if not already in map then add (skip dupes)
    if(!orderKeyOrderStatusMap.containsKey(OrderKey)){
        system.debug('order key NOT a dupe: ' + OrderKey);
        orderKeyOrderStatusMap.put(OrderKey, os);
    }
  //  list_index++;           // Next Index   
    if ( Util.isNotBlank(os.SalesLineHeaderId) )
        slhstIds.add(os.SalesLineHeaderId );
    if ( Util.isNotBlank(os.DistVersionId) )
        dvstIds.add(os.DistVersionId );

    }   // Intf Data

        
            
//-------------------Remove Duplicates from the List with Same Order ID ---------------// 
// Prepare Unqiue List for the External Order Ids (Graphic Batch + Sequence)
// list index not working bc as soon as remove one, list indexes are off and may be out of range
 /*    if(dupeInd.size()>0){
         system.debug('intfd size: ' + intfd.size());
         for (Integer i: dupeInd ) {
            system.debug('remove index: ' +i);
            intfd.remove(i);  
         }
     }
*/
	
     dedupeIntfd = orderKeyOrderStatusMap.values();
     
//--------------------Now process the Data with Upsert to Orders ------------------------// 
 // Read all Accounts based on External ID
    Map<String, Account> CleintsMap = new Map<String, Account>();           
    for (Account a1: [Select ID, Name, ZVP_External_ID__c, OwnerId 
                        from Account where ZVP_External_ID__c in :CustIds
                        and type in ( 'Client', 'Reactivation' , 'Sold-to Party', 'End Advertiser') ] ) {
            CleintsMap.put(a1.ZVP_External_ID__c, a1);
    }

 // Read all Orders based on External ID
    Map<String, Order__c> OrderssMap = new Map<String, Order__c>();             
    for (Order__c o1: [Select ID, Name,ZVP_Account__c, ZVP_External_Order_ID__c , ZVP_Graphic_Order__c
                        from Order__c where ZVP_External_Order_ID__c in :ordIds] ) {
            OrderssMap.put(o1.ZVP_External_Order_ID__c, o1);
    } 
    Map<String, Order__c> RefOrdsMap = new Map<String, Order__c>();             
    for (Order__c o1: [Select ID, Name,ZVP_Account__c, ZVP_External_Order_ID__c, ZVP_Graphic_Order__c 
                        from Order__c where ZVP_Graphic_Order__c in :grpRefAds] ) {
        RefOrdsMap.put(o1.ZVP_Graphic_Order__c, o1);
    }               
// Read Ad Request Cases for MDC Orders
    Map<String, Case> adrequestCaseMap = new Map<String, Case>();             
    for (Case c1: [select Id, CaseNumber , ZVP_External_Graphic_ID__c , ZVP_Order__c             
                from Case  where RecordType.DeveloperName  = 'ZVP_AD_Request_Record_Type' 
                    and ZVP_External_Graphic_ID__c in :grpRefAds] ) {
        adrequestCaseMap.put(c1.ZVP_External_Graphic_ID__c, c1);
    } 

// Read SLH and DV Data based on IDs
    Map<Id, ZVP_Sales_Line_Header__c > mapSLH = new Map<Id, ZVP_Sales_Line_Header__c > ( [select Id, Name from ZVP_Sales_Line_Header__c 
                            where id in :slhstIds] ) ;

    Map<Id, ZVP_Distribution_Version__c > mapDV = new Map<Id, ZVP_Distribution_Version__c > ( [select Id, Name, ZVP_Sales_Line_Header__c
                    from ZVP_Distribution_Version__c 
                            where id in :dvstIds] ) ;

    for (OrderStatus os : dedupeIntfd){
        string OrderKey = os.GraphicBatch + '-' + os.ClientSequence;
        Account fc = CleintsMap.get(os.AdvertiserExtId);

        Order__c ord = New Order__c();
        Order__c ord_old = OrderssMap.get(OrderKey);        // Read Old Order If Found

        if ( ord_old != null)
            ord = ord_old;      // Start with Current Order If Found
    
        if ( fc != null) {
            ord.ZVP_Account__c = fc.id;
            ord.ZVP_Print_Account__c = fc.id;    // assign to Print Account so new Related List
            ord.ownerid = fc.ownerid;            // owner of Client Account
            system.debug('Account:' + fc);
        }

            ord.RecordTypeId = FranOrder_recordTypeId;     // Valpak Order 
            ord.Name = OrderKey;
            ord.ZVP_Graphic_Order__c = os.GraphicBatch;        // Keep Together All Cleints Orders w/Same VPO Order 

            ord.ZVP_Product__c = os.Product;
            if ( os.Print_Hold == 'Y')
            ord.ZVP_Print_And_Hold_Flag__c = true;
            else
            ord.ZVP_Print_And_Hold_Flag__c =false;
            
            if (os.ParentOrderID != '' && os.GraphicBatch != os.ParentOrderID){         
                Order__c ordParent = OrderssMap.get(os.ParentOrderID + '-' + os.ClientSequence);
                if ( ordParent != null)
                    ord.ZVP_Parent_Order__c = ordParent.id;
            }
            if (Util.isNotBlank(os.GraphicUrl) )       // Change Value When Value Passed
                ord.ZVP_Proof_URL__c = os.GraphicUrl;
            if (Util.isNotBlank(os.GraphicStatus) )  // Change Status Only when Value Passed
                ord.ZVP_Graphic_Status__c = os.GraphicStatus;

            ord.ZVP_Order_Status__c = os.OrderStatus;
            ord.ZVP_Mailing_Program__c = os.MailingProgram;
            ord.ZVP_External_Order_ID__c = OrderKey;
            ord.ZVP_Earliest_Delivery_Date__c = os.EarliestDeliveryDate;
            ord.ZVP_Distribution_Qty__c = os.DistQuantity;
            ord.ZVP_Order_Qty__c = os.OrderQuantity;
            ord.ZVP_Bulk_Qty__c = os.BulkQuantity;
            ord.ZVP_Bill_Job__c = os.BillJob;
            ord.ZVP_Bill_Date__c = os.BillDate;
            ord.ZVP_Cash__c = os.cash;
            ord.ZVP_Discount__c = os.Discount;  
            ord.ZVP_Barter__c = os.Barter;
            ord.ZVP_Misc_Amount__c = os.Misccharges;
            ord.ZVP_Client_Percent__c = os.ClientPercentage;
            if ( os.CurrencyCode == 'CD') os.CurrencyCode = 'CAD';
            ord.CurrencyIsoCode = os.CurrencyCode;
            ord.zvp_order_class__c = os.OrderClass;
            ord.ZVP_Version_Description__c = os.VersionDescription;
            ord.ZVP_Client_Sequence__c = os.ClientSequence;
            ord.ZVP_Graphic_Reference_Number__c = Util.cleanupString(os.GraphicReference);
            if ( Util.cleanupString(os.GraphicReference) <> null){
                
                Case cas = adrequestCaseMap.get( Util.cleanupString(os.GraphicReference));
                if ( cas <> null){
                    ord.ZVP_Ad_Request_Case__c = cas.id;    // Link Case to VPO Order
                    if ( os.ClientSequence == 1){
                        cas.ZVP_Order__c = ord.id;  // Link Primary VPO Order to Ad Request Case
                        CaseUpd.add(cas);   
                    }
                        
                }

                Order__c ordref = RefOrdsMap.get(Util.cleanupString(os.GraphicReference));
                if ( ordref <> null){
                    ord.ZVP_Reference_Order__c = ordref.id; // Link to Ref Ad, If Found
                }
                    
            }

            if (Util.isNotBlank(os.SalesLineHeaderId) ) {
                ord.ZVP_Sales_Line_Header__c = (id) os.SalesLineHeaderId ;
                if ( mapSLH.get(ord.ZVP_Sales_Line_Header__c) == null ) ord.ZVP_Sales_Line_Header__c = null;
            }
            
            // Get DV and Parent SLH
            if (Util.isNotBlank(os.DistVersionId) ) {
                ord.ZVP_Distribution_Version__c = (id) os.DistVersionId ;
                if ( mapDV.get(ord.ZVP_Distribution_Version__c) == null ){
                    ord.ZVP_Distribution_Version__c = null;
                }
                else {
                    ord.ZVP_Distribution_Version__c = mapDV.get(ord.ZVP_Distribution_Version__c).id;
                    ord.ZVP_Sales_Line_Header__c = mapDV.get(ord.ZVP_Distribution_Version__c).ZVP_Sales_Line_Header__c;
                }
            }

            ord.ZVP_Marketing_Event__c = os.MarketingEventCode;
            ord.ZVP_NAIC__c = util.getNaicbyExtId(os.NAICCode)?.id;


// Prefill Data errors
            if (  ord.ZVP_Account__c == null){
                os.Returncode = 9;
                os.ReturnMessage = 'Client Not Found:' + os.AdvertiserExtId;
            }
//    if (os.Returncode == 0)   // No Error so far
        ords_upd.add(ord); 
    }       // All Intf Lines
    
//--------------------Save Orders and Find any Error ------------------------// 
    
        list_index = 0; 
    Schema.SObjectField extkey = Order__c.Fields.ZVP_External_Order_ID__c;
    
    if ( ords_upd.size() > 0){
    Try {
            //Upsert ords_upd;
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
        if ( CaseUpd.size() > 0)    update CaseUpd;     // Update VPO Order to Case 
        return intfd;
        
}   // Interface Post Method



// This is Interface Data Structure
    global class OrderStatus {

        global String GraphicBatch;
        global String GraphicStatus;
        global String GraphicUrl;
        global Integer Customer;
        global String AdvertiserExtId;
        global String ParentOrderID;
        global String OrderStatus  ;
        global String Product;
        global String MailingProgram;
        global String Print_Hold;
        global String BillJob;
        global Date BillDate;
        global Date EarliestDeliveryDate;
        global Integer OrderQuantity;
        global Integer DistQuantity;
        global Integer BulkQuantity;
        global Decimal ClientPercentage;
        global Decimal OrderAmount;
        global Decimal Cash;
        global Decimal Barter;
        global Decimal Discount;
        global String CurrencyCode  ; // USD/CAD   
        global Decimal Misccharges;
        global String OrderClass;
        global String VersionDescription;
        global Integer ClientSequence;
        global String GraphicReference;
        global String SalesLineHeaderId;
        global String DistVersionId;
        global String MarketingEventCode;
        global String NAICCode;
        global Integer Returncode   ;
        global String ReturnMessage ;    
        global ID Order_Id  ;       // Return Order SFDC Id  

    }
    
}   // End of Main Class