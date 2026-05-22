public with sharing class bkjob_Batch_Advisor_Integration implements Database.batchable<SOBject>, Database.AllowsCallouts,  Database.Stateful{
    public Static Integer httpTimeout = 30000;
    
    public static String Advisor_Base_url = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Advisor_Base_URL__c);
    public static String Advisor_ClientId = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Advisor_ClientId__c);
    public static String Advisor_ClientSecret = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Advisor_ClientSecret__c);
    public static String Advisor_token = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Advisor_Token__c);
    public static Datetime Advisor_token_expdt = (Datetime) Valpak__c.getOrgDefaults().get(Valpak__c.Advisor_token_expdt__c);

     
//-------------------------------------------------------------------------------------------------------------//    
public Database.QueryLocator Start(Database.BatchableContext bc){
    string accessToken = getAccessToken(); 
    String query =
            'SELECT Id, Name, ZVP_Action_Type__c, ZVP_Related_Id_Type__c ' +
            ' ,ZVP_Related_Record_Id__c, ZVP_Data_Param_1__c ' +
            ' ,Status__c, ZVP_Process_Attempts__c, ZVP_Error_Message__c ' +
            ' FROM ZVP_QO_INTERFACE__c WHERE ZVP_Queue_Type__c = \'Advisor\' ' +
            ' and Status__c in (\'NEW\', \'REPROCESS\') ' +
            ' order by Name';
    system.debug('Query: ' + query);
    return Database.getQueryLocator(query); 
}
//-------------------------------------------------------------------------------------------------------------//
public void Execute(Database.BatchableContext bc, List<ZVP_QO_INTERFACE__c> outQueues ){
    for ( ZVP_QO_INTERFACE__c oq: outQueues){
        ProcessQueueRecords(oq);
    }
    update outQueues;
    
}

//-------------------------------------------------------------------------------------------------------------//
@TestVisible
private void ProcessQueueRecords(ZVP_QO_INTERFACE__c outQueue) {
    // Read Account Data and Process Advisor Client Group Id first and then Create/Update Client 
    Account act = [SELECT Id, Name, ZVP_Record_Type_Name__c,  Type,  AccountNumber,  ZVP_External_ID__c,  
                        ZVP_VIC_Category1__c, ZVP_VIC_Category2__c, ZVP_VIC_Category3__c, 
                        ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber, ZVP_Franchise__r.Name ,  
                        ZVP_Advisor_Client_Id__c,  ZVP_Franchise__r.ZVP_Advisor_Client_Group_Id__c, 
                        ZVP_Franchise__r.ZVP_Advisor_Business_Unit_Id__c,
                        blng__BillToContact__c, blng__BillToContact__r.FirstName, blng__BillToContact__r.LastName, blng__BillToContact__r.Email
                        FROM Account 
                        WHERE Id = :outQueue.ZVP_Related_Record_Id__c 
                        and ZVP_External_ID__c <> null];
  
   

    createOrUpdateClient(outQueue, act);

}   // Process Record


public void Finish(Database.BatchableContext bc) {


    }

//-------------------------------------------------------------------------------------------------------------//
    public static String createOrUpdateClient( ZVP_QO_INTERFACE__c outQueue, Account act){
        String retResult;
        Account cgact;
        Decimal Advisor_Client_Id ;
        String companyName;
        String crmId;

                       
        // Find the Client Group based on Record Type and Account Type
        Decimal client_grp_id ;
        Decimal business_unit_id ;
         
        

        if ( act.ZVP_Record_Type_Name__c ==  'ZVP_Franchise_Business_Account' ){
            
            cgact = [Select id, Name,AccountNumber, ZVP_Advisor_Client_Group_Id__c, ZVP_Advisor_Business_Unit_Id__c
             from Account where type = 'Franchise' and id = :act.ZVP_Franchise__c ];

            client_grp_id = cgact.ZVP_Advisor_Client_Group_Id__c ;
            business_unit_id = cgact.ZVP_Advisor_Business_Unit_Id__c ;
             
        }
        else if ( act.ZVP_Record_Type_Name__c == 'ZVP_National_Sales_Business_Account'){
            cgact = [Select id, Name,AccountNumber, ZVP_Advisor_Client_Group_Id__c, ZVP_Advisor_Business_Unit_Id__c
             from Account where type = 'Franchise' and ZVP_External_ID__c = '0000003061' ]; 
           
            client_grp_id = cgact.ZVP_Advisor_Client_Group_Id__c ;
            business_unit_id = cgact.ZVP_Advisor_Business_Unit_Id__c ;
           
        }

        if ( client_grp_id == null ) {
            outQueue.ZVP_Error_Message__c = 'Advisor Client Group Id is Missing: ' + cgact.Name ;
            return null;
        }
        if ( business_unit_id  == null ) {
            outQueue.ZVP_Error_Message__c = 'Advisor Business Unit Id is Missing: ' + cgact.Name ;
            return null;
        }

        Advisor_Client_Id = act.ZVP_Advisor_Client_Id__c;
        companyName = act.Name + ' (' + act.ZVP_External_ID__c + ')';
        crmId = act.ZVP_External_ID__c;

        Map<String, Object> ClientData = New Map<String, Object>();
        Map<String, Object> requestBody = new Map<String, Object>();
        // Define the endpoint URL
        String endpoint = Advisor_Base_url + '/v2/clients';
        if ( Advisor_Client_Id > 0 ){
            endpoint =  endpoint + '/' + Advisor_Client_Id;
            ClientData = getClientDetails(Advisor_Client_Id);    // First Get the Advisor Details to Update
            if ( ClientData == null) {
                outQueue.ZVP_Error_Message__c = 'Failed to Get Advisor Client Details: ' + Advisor_Client_Id ;
                outQueue.Status__c = 'ERROR';
            }
            requestBody = ClientData;
        }


        system.debug('endpoint:' + endpoint);
        // Create the HTTP request
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        
        // Set headers
        req.setHeader('Authorization', 'Bearer ' + getAccessToken() );
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        
        
       
        // Construct the request body
        /*
        if ( Advisor_Client_Id > 0 ){
            ClientData.put('company_name', companyName);
            ClientData.put('crm_id', crmId);
            ClientData.put('additional_details_1', act.ZVP_VIC_Category1__c);
            ClientData.put('additional_details_2', act.ZVP_VIC_Category2__c);
            ClientData.put('additional_details_3', act.ZVP_VIC_Category3__c); 
            requestBody = ClientData;
        }
        else {
        */

        // New Client Create
        if ( Util.cleanupDecimal(Advisor_Client_Id) == 0){
            requestBody.put('default_reporting_profile_id', '1');
            requestBody.put('reporting_status', 'active');
            requestBody.put('client_group_ids', new List<String>{ client_grp_id.format() }  );
            requestBody.put('cluster_id', business_unit_id);
        }
        
        requestBody.put('company_name', companyName);
        requestBody.put('crm_id', crmId);
        
        requestBody.put('additional_details_1', act.ZVP_VIC_Category1__c);
        requestBody.put('additional_details_2', act.ZVP_VIC_Category2__c);
        requestBody.put('additional_details_3', act.ZVP_VIC_Category3__c);     
        
        if ( act.blng__BillToContact__c !=  null ){
            requestBody.put('first_name', act.blng__BillToContact__r.FirstName);
            requestBody.put('last_name', act.blng__BillToContact__r.LastName);
            requestBody.put('email', act.blng__BillToContact__r.Email);    
        }
        
        // Convert the request body to JSON and URL encode it
        String jsonBody = JSON.serialize(requestBody);
        system.debug('Client Create/Update jsonBody:' + jsonBody);
        String encodedBody = 'model=' + EncodingUtil.urlEncode(jsonBody, 'UTF-8');
        
        req.setBody(encodedBody);
        
        // Send the request
        Http http = new Http();
        HTTPResponse res;
        try {
            res = http.send(req);
            retResult = res.getBody();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(retResult);
            System.debug('Response Status: ' + res.getStatus());
            System.debug('Response Body: ' + res.getBody());
            System.debug('Response error: ' + responseMap.get('error'));
            System.debug('Response data: ' + responseMap.get('data'));
            //return res.getBody();
            if ( responseMap.get('error') == false ){
                Map<String, Object> dataMap = (Map<String, Object>) responseMap.get('data');
                String idValue = (String) dataMap.get('id');
                Decimal idDecimal = Decimal.valueOf(idValue);
                System.debug('Advisor Client ID : ' + idValue);

                outQueue.Status__c = 'SUCCESS';
                outQueue.ZVP_Error_Message__c = retResult;
                // Assign Adviusort Client ID to Account, if Not Already Same
                if ( act.ZVP_Advisor_Client_Id__c != idDecimal ){
                    act.ZVP_Advisor_Client_Id__c = idDecimal;
                    update act;
                    outQueue.ZVP_Error_Message__c = 'Advisor Client Id ' + idDecimal + ' Created.';
                    outQueue.ZVP_Process_Attempts__c++;
                }
                else {
                    outQueue.ZVP_Error_Message__c = 'Advisor Client Id ' + idDecimal + ' Updated.';
                    outQueue.ZVP_Process_Attempts__c++;
                }
            }
            else {
                outQueue.Status__c = 'ERROR';
                outQueue.ZVP_Error_Message__c = retResult;
                outQueue.ZVP_Process_Attempts__c++;
            }
            

        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
            //return 'Error: ' + e.getMessage();
            outQueue.Status__c = 'ERROR';
            outQueue.ZVP_Error_Message__c = e.getMessage();
        }
        return retResult;
    }


//-------------------------------------------------------------------------------------------------------------//
    public static Map<String, Object> getClientDetails( Decimal ClientId) {
            // Define the endpoint URL
            String endpoint = Advisor_Base_url +  '/v2/clients/' + ClientId;
            
            // Create the HTTP request
            HttpRequest req = new HttpRequest();
            req.setEndpoint(endpoint);
            req.setMethod('GET'); // Since cURL doesn't have -X POST, it's assumed to be GET
            
            // Set headers
            req.setHeader('Authorization', 'Bearer ' + getAccessToken() );
            req.setHeader('Content-Type', 'application/json');
            
            // Send the request
            Http http = new Http();
            HTTPResponse res;
            try {
                res = http.send(req);
                System.debug('Response Status: ' + res.getStatus());
                System.debug('Response Body: ' + res.getBody());
                // Deserialize JSON response into a Map
                 Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            
                 // Extract the "data" field
                Map<String, Object> dataMap = (Map<String, Object>) responseMap.get('data');
            
                System.debug('Extracted Data: ' + dataMap);
                return dataMap;
            } catch (Exception e) {
                System.debug('Error: ' + e.getMessage());
                return null;
            }
        }
 
    
/*    
 //-------------------------------------------------------------------------------------------------------------//
    public static String createClientGroup(ZVP_QO_INTERFACE__c outQueue, Account cgact) {
            String retResult;
            String cgName = cgact.Name + '(' + cgact.AccountNumber + ')';

            // Define the endpoint URL
            String endpoint = Advisor_Base_url + '/v2/clientgroups';
            
            // Create the HTTP request
            HttpRequest req = new HttpRequest();
            req.setEndpoint(endpoint);
            req.setMethod('POST');
            
            // Set headers
            req.setHeader('Authorization', 'Bearer ' + getAccessToken());
            req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            
            // Construct the request body
            Map<String, Object> requestBody = new Map<String, Object>{
                'name' => cgName,
                'group_type' => 'group_of_clients',
                'cluster_id' => '1'
            };
            
            // Convert the request body to JSON and URL encode it
            String jsonBody = JSON.serialize(requestBody);
            String encodedBody = 'model=' + EncodingUtil.urlEncode(jsonBody, 'UTF-8');
            
            req.setBody(encodedBody);
            
            // Send the request
            Http http = new Http();
            HTTPResponse res;
            try {
                res = http.send(req);
                retResult = res.getBody();
                System.debug('Response Status: ' + res.getStatus());
                System.debug('Response Body: ' + res.getBody());
                
                // Parse the JSON response
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                Map<String, Object> dataMap = (Map<String, Object>) responseMap.get('data');
                
                // Extract the ID and convert it to Decimal
                String idValue = (String) dataMap.get('id');
                Decimal idDecimal = Decimal.valueOf(idValue);
                System.debug('Extracted ID (Decimal): ' + idDecimal);

                cgact.ZVP_Advisor_Client_Group_Id__c = idDecimal;
                update cgact;

                outQueue.ZVP_Error_Message__c = 'Advisor Client Group ' + idDecimal + ' Created.';
                
                
            } catch (Exception e) {
                System.debug('Error: ' + e.getMessage());
                outQueue.ZVP_Error_Message__c = 'Advisor Client Group Create Failed:' + e.getMessage();
            }
            return retResult;
        }
  
*/    
//-------------------------------------------------------------------------------------------------------------//
public static string getAccessToken() {
    string ret_AccessToken;

    if (Advisor_token_expdt != null && Advisor_token_expdt > System.now() ){
        system.debug('Advisor_token_expdt: ' + Advisor_token_expdt);
        system.debug('Advisor_token: ' + Advisor_token);
        return Advisor_token;      // Use Last Token Till Expire Date in Future
    }
        
    // Instantiate the HTTP object
    Http http = new Http();
    
    // Create HTTP request object
    HttpRequest request = new HttpRequest();
    
    // Set the HTTP method to POST
    request.setMethod('POST');
    request.setTimeout(httpTimeout);
    // Set the endpoint (URL)
    system.debug('Advisor_Base_url:' + Advisor_Base_url);
    request.setEndpoint( Advisor_Base_url + '/oauth/accesstoken' );
    //request.setEndpoint( 'https://api.tapdemo.com' + '/oauth/accesstoken' );
    
    // Set the request headers (including the Cookie)
           
    request.setHeader('Authorization', 'Basic ' +
      EncodingUtil.base64Encode(Blob.valueOf(Advisor_ClientId + ':' + Advisor_ClientSecret)));
   // request.setHeader('Host', Advisor_Base_url + '/oauth');
   
 
    request.setBody('grant_type=client_credentials');

    request.setHeader('Content-Type', 'application/x-www-form-urlencoded');
    
    String body = 'client_id=' + EncodingUtil.urlEncode( Advisor_ClientId , 'UTF-8') +
        '&client_secret=' + EncodingUtil.urlEncode( Advisor_ClientSecret, 'UTF-8') +
        '&grant_type=' + EncodingUtil.urlEncode('client_credentials', 'UTF-8');  
           
    request.setBody(body);
    
    // Send the request and handle the response
    try {
        HttpResponse response = http.send(request);
        
        // Check if the request was successful
        if (response.getStatusCode() == 200) {
            // Output the response body
            String responseBody = response.getBody();
            System.debug(responseBody);
            // Parse the response JSON and extract the "access_token" attribute
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        ret_AccessToken = (String) responseMap.get('access_token');
        
            if ( !Test.isRunningTest() ){       // Non Test Classes
            // Save the access token
            System.debug('Access Token: ' + ret_AccessToken);
            // Keep Curent Token for Next 1 Hour 
            Valpak__c vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
            Datetime current_datetime = System.now();
            vpConfig.Advisor_Token__c = ret_AccessToken;
            vpConfig.Advisor_token_expdt__c = current_datetime.addMinutes(58);
            upsert vpConfig;
            }

        } else {
            // Handle HTTP error responses
            System.debug('Error: ' + response.getStatus());
        }
    } catch (Exception e) {
        // Handle exceptions
        System.debug('Exception: ' + e.getMessage());
    }
    return ret_AccessToken;
}

//database.executeBatch(new bkjob_Batch_Advisor_Integration(), 1);

}