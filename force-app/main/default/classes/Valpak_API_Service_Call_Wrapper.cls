global class Valpak_API_Service_Call_Wrapper {
    
    private static integer timeout = 120000;
    private static List<integer> validResponseStatuses = new List<integer> {200, 201};
    
    global static HttpResponse CallValpakAPIWithValidations(string resource, string method, Map<string, string> headers, object body){
        
        HttpResponse response = CallValpakAPIWithoutValidations(resource, method, headers, body);
        
        // Check for valid response
        if (validResponseStatuses.contains(response.getStatusCode())){
            return response;
        }
        
        // If no valid status, throw exception
        string exceptionMessage = 'The request was unsucessful. Status Code: ' + response.getStatusCode() + '. \r\nContent: ' + response.getBody();
        System.debug(exceptionMessage);
        throw new Valpak_API_Service_Call_Wrapper_Exception(exceptionMessage);
    }
    
    global static HttpResponse CallValpakAPIWithoutValidations(string resource, string method, Map<string, string> headers, object body){
        
        // Pull config values 
        String valpak_api_url = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c);
        String authorizationKey = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_Key__c);
        
        // Add Auth header
        if (headers == null) headers = new Map<string, string>();  
        headers.put('Authorization', 'Bearer ' + authorizationKey);
        
        // Set up request endpoint / method 
        Http h = new Http();
        HttpRequest request = new HttpRequest();
        request.setMethod(method);
        request.setTimeout(timeout);
        request.setEndpoint( valpak_api_url + resource );
        
		// Set body of request        
        if(body != null){
        	headers.put('Content-Type', 'application/json');
            String sbody = JSON.serialize(body); 
            System.debug('(body) ' + sbody);
            request.setBody(sbody);
        }
        
        // Set all request headers      
        for(String key : headers.keySet()){ 
            //System.debug('(header) ' + key + ' : ' + headers.get(key));
            request.setHeader(key, headers.get(key));
        }     
        
        // Call REST service with http Request
        try {
            HttpResponse response = h.send(request);
            System.debug('(endpoint) ' + request.getEndpoint() + ' ' + request.getMethod());
            return response;          
        } 
        catch(Exception e) { throw e; }
        
    }
    
    global class Valpak_API_Service_Call_Wrapper_Exception extends Exception{}
    
}