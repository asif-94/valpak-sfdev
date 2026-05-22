public with sharing class OrderDistributionController {
//------------------------------------------------------------------------------
/*              Class Document
1. This class Used in Aura Component of Order Distribution to get the Print Order
   Distribution from VPO Using Rest Service
   
*/

/*              Class History
SP136 - Create Controller Class for Order Distribution Component
*/

//------------------------------------------------------------------------------
    
public class vpException extends Exception {} 

    public class OrderDist {
        @AuraEnabled  integer index {get;set;}
        @AuraEnabled  Date Maildate {get;set;}
        @AuraEnabled  String Franchise {get;set;}
        @AuraEnabled  Integer FranchiseId {get;set;}
        @AuraEnabled  String Job {get;set;}
        @AuraEnabled  Integer Num_NTAs {get;set;}
        @AuraEnabled  String NTAs {get;set;}
    }
        
    // Test variable used holding the value of the Continuation.state.
    // Because the property is static, there can be only request in the method.
    @TestVisible
    private static String continuationState;
     
    // The function that fires the continuation
    @AuraEnabled(continuation=true cacheable=true)
    public static Object getOrderDistribution(id objectId) {

        string orderid;
        System.debug('objectId:' + objectId);

        String sObjName = objectId.getSObjectType().getDescribe().getName();

        if ( sObjName != 'Order__c' ) return Null;

// Find the Account Record, of Order is Print Order Then Call Rest Service to VPO
// to get Order Distribution Data  
        List<Order__c> ords = [ Select Name, ZVP_Account__c, RecordTypeId,
                                ZVP_External_Order_ID__c
                            From Order__c where id = :objectId
                            and RecordType.DeveloperName = 'ZVP_Franchise_Order'];
        system.debug('ords:' + ords);
        if (ords == null || ords.size () == 0)  return Null;
        orderid = ords[0].ZVP_External_Order_ID__c;

        if (orderid == '') return Null;


        // Create the callout Request
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setTimeout(10000);
        String valpak_api_url = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c);
        req.setEndpoint( valpak_api_url + 
                                '/ent/sales/v1/printorders/distribution/details?franchiseId=' + orderid.substring(0,4) +
                                                        '&orderId=' + orderid.substring(4,10));
        req.setHeader('Content-Type',  'application/json');
        
        String authorizationKey = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_Key__c);
        req.setHeader('Authorization', 'Bearer ' + authorizationKey);

        // Create the continuation with a 40s timeout
        Continuation con = new Continuation(60);
        con.ContinuationMethod = 'continuationCallback';
        
        // Store the HttRequest and make it accessible for a testing-context
        continuationState = con.addHttpRequest(req);
        con.state = continuationState;

        return con;
    }

    // The function that processes the continuation callback
    @AuraEnabled(cacheable=true)
    public static Object continuationCallback(Object state) {
        String jsonDataRet;
        List<OrderDist> lstOrderDist = new List<OrderDist> ();
        // Get the response
        HttpResponse response = Continuation.getResponse((String) state);

        Integer statusCode = response.getStatusCode();
        if (statusCode == 200) {
        try {
        jsonDataRet = response.getBody();
        System.debug('Return Json Data' + jsonDataRet);
        if (jsonDataRet == '[]') return null;
            
// Read the Return Results to Details List            
            List<ordDistDetails> ordDistData = (List<ordDistDetails>)JSON.deserialize(response.getBody(), List<ordDistDetails>.class);
            Map<string, OrderDist> distSum = new Map<String, OrderDist>();
// Summarize the Results by Mail Date, Franchsie, Job            
        for ( ordDistDetails oddet: ordDistData){
            system.debug('Order Dist Data Line:' + oddet);
            string key ;
            
            OrderDist od = new OrderDist();
            od.Num_NTAs = 0;
            od.NTAs = '';
            key = oddet.projected_mail_date.date() + 
            oddet.mailing_franchise_id.format() +
            oddet.mailing_job_id;
            if ( distSum.get(key) != null)  // Read Same Key Record , if any
                od = distSum.get(key);
            
            system.debug('Mail Date Time:' + oddet.projected_mail_date);
            od.Maildate = oddet.projected_mail_date.date();     // Get Date of the Mail Date Time
            system.debug('Mail Date Val:' + od.Maildate);
            
            od.Franchise = oddet.mailing_franchise_name;
            od.FranchiseId = oddet.mailing_franchise_id;
            od.job = oddet.mailing_job_id;
            od.Num_NTAs++;
            od.NTAs = od.NTAs + ', ' + oddet.nta.trim();
               distSum.put(key, od);       // Add to Map
           }       // for all Job/NTA
            system.debug('Map Summary:' + distSum);
// Sort the Results            
        List<String> keys = new List<String>(distSum.keySet()); 
        keys.sort(); 
        system.debug('Keys:' + keys);
// Fill the Summary to Return Results List            
        for(Integer i = 0 ; i < keys.size() ; i++) { 
            OrderDist od = new OrderDist();
            od = distSum.get(keys.get(i));
            od.index = i + 1;
            od.ntas = od.ntas.substring(2);     // Remove first comma
            od.Franchise = od.Franchise + ' [' +
            od.FranchiseId.format().replace(',','') +  ']';
            lstOrderDist.add(od); 
        } 

        }
        catch(Exception e) { 
            throw new vpException('Order Distribution Service Call Failed.' + e.getmessage()  , e);
              // return null ; 
        }
    
        
        system.debug('Order Dist List:' + lstOrderDist);
       //return  lstOrderDist;
        return JSON.serialize(lstOrderDist);

        } else if(statusCode >= 2000) {
            // Handle continutation-specific error codes
            // See <a href="https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_class_System_Continuation.htm">https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_class_System_Continuation.htm</a>
            throw new AuraHandledException('Continuation Error: ' + statusCode + ' - ' + response.getBody());
        } else {
            // Handle standard HTTP request errors
            throw new AuraHandledException('HTTP Request Error: ' + statusCode + ' - ' + response.getBody());
        }
    }
/*
    @AuraEnabled(continuation=true cacheable=true)
    public static Object getOrderDistribution(Id objectId) {
        string orderid;
        
        System.debug('objectId:' + objectId);
       

   
        String sObjName = objectId.getSObjectType().getDescribe().getName();

        if ( sObjName != 'Order__c' ) return Null;

         // Create continuation. Argument is timeout in seconds.
        Continuation con = new Continuation(40);
        // Set callback method
        con.continuationMethod='processResponse';

// Find the Account Record, of Order is Print Order Then Call Rest Service to VPO
// to get Order Distribution Data  
        List<Order__c> ords = [ Select Name, ZVP_Account__c, RecordTypeId,
                                    ZVP_External_Order_ID__c
                             From Order__c where id = :objectId
                              and RecordType.DeveloperName = 'ZVP_Franchise_Order'];
        system.debug('ords:' + ords);
        if (ords == null || ords.size () == 0)  return Null;
        orderid = ords[0].ZVP_External_Order_ID__c;
 
        if (orderid == '') return Null;
        
//Now Call VPO Rest Service         
        Http h = new Http();
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setTimeout(10000);
        String valpak_api_url = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c);
        req.setEndpoint( valpak_api_url + 
                                '/ent/sales/v1/printorders/distribution/details?franchiseId=' + orderid.substring(0,4) +
                                                        '&orderId=' + orderid.substring(4,10));
        req.setHeader('Content-Type',  'application/json');
        
        String authorizationKey = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_Key__c);
        req.setHeader('Authorization', 'Bearer ' + authorizationKey);
        
        // Add callout request to continuation
        continuationState = con.addHttpRequest(req);
        con.state = continuationState;

      // Return the continuation
        return con;
    }

    // Callback method
    @AuraEnabled(cacheable=true)
    public static Object processResponse(List<String> labels, Object state) {
        String jsonDataRet;
        List<OrderDist> lstOrderDist = new List<OrderDist> ();
        // Get the response by using the unique label
      //HttpResponse response = Continuation.getResponse(labels[0]);
        try {
            HttpResponse res =  Continuation.getResponse(labels[0]);    //h.send(req);
            system.debug('Reponse Body:' + res.getBody());
            System.debug('Ret Status Code:' + res.getStatusCode() );
           // String result = res.getBody();
           // return result;
 
            if (res.getStatusCode() != 200) {
                throw new vpException('Invalid Service Call Return Status:' + res.getStatusCode() + res.getBody());                      
             // return null;
                }
 
 
            jsonDataRet = res.getBody();
            System.debug('Return Json Data' + jsonDataRet);
            if (jsonDataRet == '[]') return null;
             
// Read the Return Results to Details List            
             List<ordDistDetails> ordDistData = (List<ordDistDetails>)JSON.deserialize(res.getBody(), List<ordDistDetails>.class);
             Map<string, OrderDist> distSum = new Map<String, OrderDist>();
// Summarize the Results by Mail Date, Franchsie, Job            
            for ( ordDistDetails oddet: ordDistData){
                system.debug('Order Dist Data Line:' + oddet);
                string key ;
                
                OrderDist od = new OrderDist();
                od.Num_NTAs = 0;
                od.NTAs = '';
                key = oddet.projected_mail_date.date() + 
                      oddet.mailing_franchise_id.format() +
                      oddet.mailing_job_id;
                if ( distSum.get(key) != null)  // Read Same Key Record , if any
                    od = distSum.get(key);
                
                system.debug('Mail Date Time:' + oddet.projected_mail_date);
                od.Maildate = oddet.projected_mail_date.date();     // Get Date of the Mail Date Time
                system.debug('Mail Date Val:' + od.Maildate);
                
                od.Franchise = oddet.mailing_franchise_name;
                od.FranchiseId = oddet.mailing_franchise_id;
                od.job = oddet.mailing_job_id;
                od.Num_NTAs++;
                od.NTAs = od.NTAs + ', ' + oddet.nta.trim();
                distSum.put(key, od);       // Add to Map
            }       // for all Job/NTA
             system.debug('Map Summary:' + distSum);
// Sort the Results            
            List<String> keys = new List<String>(distSum.keySet()); 
            keys.sort(); 
            system.debug('Keys:' + keys);
// Fill the Summary to Return Results List            
            for(Integer i = 0 ; i < keys.size() ; i++) { 
                OrderDist od = new OrderDist();
                od = distSum.get(keys.get(i));
                od.index = i + 1;
                od.ntas = od.ntas.substring(2);     // Remove first comma
                od.Franchise = od.Franchise + ' [' +
                            od.FranchiseId.format().replace(',','') +
                            ']';
                lstOrderDist.add(od); 
            } 

         
           } 
            catch(Exception e) { 
                throw new vpException('Order Distribution Service Call Failed.' + e.getmessage()  , e);
               // return null ; 
            }
        
         
        system.debug('Order Dist List:' + lstOrderDist);
        //return  lstOrderDist;
        return JSON.serialize(lstOrderDist);
      
     }
    
    */

public class ordDistDetails{
        public Integer mailing_franchise_id{get;set;}
        public string mailing_franchise_name{get;set;}
        public string mailing_job_id{get;set;}
        public Datetime projected_mail_date{get;set;}
        public string nta{get;set;}
        public string nta_name{get;set;}
    }


    
}       // End of Class