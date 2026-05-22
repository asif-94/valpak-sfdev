public with sharing class ConvirzaAPICalls {
    public Static Integer httpTimeout = 30000;
    //public Static String Convirza_Base_url = 'https://apicfa.convirza.com';
    public static String Convirza_Base_url = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Convirza_Base_URL__c);
    public static String Convirza_User = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Convirza_User__c);
    public static String Convirza_Pwd = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Convirza_PWD__c);
    public static String Convirza_secret = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Convirza_Secret__c);
    public static String Convirza_token = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Convirza_Token__c);
    public static Datetime Convirza_token_expdt = (Datetime) Valpak__c.getOrgDefaults().get(Valpak__c.Convirza_Token_Expire_DT__c);


    public static string getAccessToken() {
            string ret_AccessToken;

            if (Convirza_token_expdt != null && Convirza_token_expdt > System.now() ){
                system.debug('Convirza_token_expdt: ' + Convirza_token_expdt);
                system.debug('Convirza_token: ' + Convirza_token);
                return Convirza_token;      // Use Last Token Till Expire Date in Future
            }
                
            // Instantiate the HTTP object
            Http http = new Http();
            
            // Create HTTP request object
            HttpRequest request = new HttpRequest();
            
            // Set the HTTP method to GET
            request.setMethod('GET');
            request.setTimeout(httpTimeout);
            // Set the endpoint (URL)
            request.setEndpoint(Convirza_Base_url + '/oauth/token');
            
            // Set the request headers (including the Cookie)
            //request.setHeader('Cookie', 'sess=s%3ADM1qfxfVwMa49SeNGCYvS9YR4jbfDDpO.4Fl6chxIk4KeEBBrVU7W5DMh8whHMkPMwfcRd7xY32I');
            request.setHeader('Content-Type', 'application/json');
            
            // Set the request body (the JSON payload)
            /*
                String body = '{' +
                '    "grant_type": "password",' +
                '    "client_id": "system",' +
                '    "client_secret": "f558ba166258089b2ef322c340554c",' +
                '    "username": "apiuser@valpak.com",' +
                '    "password": "letmeinplease"' +
                '}';
                */
            String body = '{' +
                '    "grant_type": "password",' +
                '    "client_id": "system",' +
                '    "client_secret": "' + Convirza_secret + '",' +
                '    "username": "' + Convirza_User + '",' +
                '    "password": "' + Convirza_Pwd + '"' +
                '}';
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
                    vpConfig.Convirza_Token__c = ret_AccessToken;
                    vpConfig.Convirza_Token_Expire_DT__c = current_datetime.addMinutes(58);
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

    public static String getNumbersSearch(String areaCode, String CTLine, Integer CTLineId) {
                    // Instantiate the HTTP object
                    Http http = new Http();
                    
                    // Create HTTP request object
                    HttpRequest request = new HttpRequest();
                    String  searchRes;
                    // Set the HTTP method to GET (since we are sending a body)
                    request.setMethod('GET');
                    request.setTimeout(httpTimeout);
                    // Set the endpoint (URL) based on Seacrh New vs Match Lookup
                    if ( CTLine != null && CTLineId == null )   // CT Line Exists and No CT Id
                        request.setEndpoint(Convirza_Base_url + '/v2/number/search?match=' + CTLine.replaceAll('-', '').right(10));
                    else
                    // Set the endpoint (URL) to Search by Are Code
                        request.setEndpoint(Convirza_Base_url + '/v2/number/search' + '?npa=' + areaCode);
                    
                    // Set the Authorization and Cookie headers
                    string accessToken = ConvirzaAPICalls.getAccessToken();
                    request.setHeader('Authorization', 'bearer ' + accessToken);
                    request.setHeader('Content-Type', 'application/json');
                    

                    // Send the request and handle the response
                    try {
                        HttpResponse response = http.send(request);
                        System.debug(response.getBody());
                        // Check if the request was successful (status code 200)
                        if (response.getStatusCode() == 200) {
                            // Get the response body as a string
                            searchRes = response.getBody();
                            
                            } else {
                            // Handle HTTP error responses
                            System.debug('Error: ' + response.getStatus() + ' - ' + response.getBody());
                        }
                        } catch (Exception e) {
                        // Handle exceptions
                        System.debug('Exception: ' + e.getMessage());
                    }
                    return searchRes;
                }
 

    public static string UpsertCampaign(Integer campaignId, String name , String extId,
                            String status, Datetime StartTime, Datetime endTime , Integer grpId, 
                            String ctForward) {
                        // Instantiate the HTTP object
                        Http http = new Http();
                        String campaginRet;
                        List<Campaign> lstCampaign = new List<Campaign>();
                        // Create HTTP request object
                        HttpRequest request = new HttpRequest();
                        
                        // Set the HTTP method to POST
                        request.setMethod('POST');
                        request.setTimeout(httpTimeout);
                        // Set the endpoint (URL)
                        request.setEndpoint(Convirza_Base_url + '/v2/campaign');
                        
                        // Set the Authorization and Cookie headers
                        request.setHeader('Authorization', 'bearer ' + ConvirzaAPICalls.getAccessToken());
                       // request.setHeader('Cookie', 'sess=s%3A4pSCm_MST4T1e4NKg80w3xgqr0xIzAPM.mEbnVC1Xc28NhnPr8wjhqra7MkvJaldWRn5stMT3dgw');
                        request.setHeader('Content-Type', 'application/json');
                        
                        String body = '[ {' ;
                        if ( campaignId != null && campaignId > 0)
                            body += '"campaign_id":' +  campaignId + ', ';

                        body += '"campaign_name": "' + name + '", ' +
                                ' "campaign_ext_id": "' + extId + '", ' +
                                ' "campaign_status": "active", ' + 
                                ' "campaign_start_date": "' + StartTime.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '",';
                        
                        if ( endTime != null){
                            body += ' "campaign_end_date": "' + endTime.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '",' ;
                        }
                        else {
                            body += ' "campaign_end_date": "never" ,' ;
                        }   // End Date

                        body +=        ' "group_id":' + grpId + '  , ' +
                                        ' "campaign_owner_user_id": ' + System.Label.Convirza_CT_Automation_API_User_Id  + ' }]';
                        


                        system.debug('body:' + body);
                        request.setBody(body);
                        
                        // Send the request and handle the response
                        try {
                            HttpResponse response = http.send(request);
                            
                            // Check if the request was successful (status code 200)
                            if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                                // Output the response body (which should confirm the campaign creation)
                                System.debug(response.getBody());
                            } else {
                                // Handle HTTP error responses
                                System.debug('Error: ' + response.getStatus() + ' - ' + response.getBody());
                            }
                            campaginRet = response.getBody();  // Return Results data = Campaign Id if Result is success 
                        } catch (Exception e) {
                            // Handle exceptions
                            System.debug('Exception: ' + e.getMessage());
                        }
                        return campaginRet;
        }

public static String upsertGroup(Integer grpId, String grpExtId, String grpName) {
                    // Instantiate the HTTP object
                    Http http = new Http();
                    String retResult;
                    // Create HTTP request object
                    HttpRequest request = new HttpRequest();
                    
                    // Set the HTTP method to POST
                    request.setMethod('POST');
                    request.setTimeout(httpTimeout);
                    // Set the endpoint (URL) for creating a group
                    request.setEndpoint(Convirza_Base_url + '/v2/group');
                    
                    // Set the Authorization header
                    request.setHeader('Authorization', 'bearer ' + ConvirzaAPICalls.getAccessToken());
                    request.setHeader('Content-Type', 'application/json');
                    
                    // Set the request body (JSON payload for creating the group)
                    String body = '[' +
                        '  {' ;
                    if ( grpId != null && grpId > 0)
                        body += '    "group_id": ' + grpId + ',';


                    body +=    '    "group_ext_id" : "' + grpExtId + '",' +
                        '    "group_name" : " ' + grpName + '",' +
                        '    "group_parent_id" :' + System.Label.Convirza_CT_Automation_Group_Id   + ',' +
                        '    "industry_id": 27 ' +    // Other Industry
                        '  }]' ;

                    request.setBody(body);
                    system.debug(body);
                    // Send the request and handle the response
                    try {
                        HttpResponse response = http.send(request);
                        
                        // Check if the request was successful (status code 200 or 201)
                        if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                            // Output the response body (which should contain the group creation details)
                            System.debug('Group created successfully: ' + response.getBody());
                        } else {
                            // Handle HTTP error responses
                            System.debug('Error: ' + response.getStatus() + ' - ' + response.getBody());
                        }
                        retResult = response.getBody();
                    } catch (Exception e) {
                        // Handle exceptions
                        System.debug('Exception: ' + e.getMessage());
                    }
                    return retResult;
                }


public static String upsertCallFlow(Integer callflowId, String callflowName,
                                Integer ctNumId, String ctNum, String ctForward,
                                Integer grpId, Integer campId, Boolean RecordCall, 
                                Datetime StartTime, Datetime endTime) {
            String retResult;
            // Instantiate the HTTP object
            Http http = new Http();
            
            // Create HTTP request object
            HttpRequest request = new HttpRequest();
            
            // Set the HTTP method to POST
            request.setMethod('POST');
            request.setTimeout(httpTimeout);
            // Set the endpoint (URL) for creating a call flow
            request.setEndpoint(Convirza_Base_url + '/v2/callflow');
            
            // Set the Authorization and Cookie headers
            request.setHeader('Authorization', 'bearer ' + ConvirzaAPICalls.getAccessToken() );
            request.setHeader('Content-Type', 'application/json');
            
            // Set the request body (JSON payload for creating the call flow)
            String body = '[' +
                '    {' ;
                if ( callflowId != null || callflowId > 0 )
                    body += '        "call_flow_id": ' + callflowId + ',' ;

                body +=  '        "call_flow_name": "' + callflowName + '",' +
                '        "call_value": 0,' +
                '        "channel_id": 56,' +
                '        "number": {' +
                '            "phone_number_id": ' + ctNumId + ',' +
                '            "phone_number": ' + ctNum +  ' },' +
                '        "default_ringto": "' + Util.cleanupPhone(ctForward) + '",' +
               // '        "default_ringto": "' + ctForward.replaceAll('-', '').replaceAll(' ', '') + '",' +
                '        "group_id": ' + grpId + ',' +
                '        "campaign_id":' +  campId + ',' +
                '       "record_call_enabled": ' + RecordCall + ',' + 
                '        "routable_type": "SimpleRoute"' ;

                if ( RecordCall ){
                    body += '  , "play_disclaimer": "before" ';
                }

                body += '    } ]' ;


            request.setBody(body);
            system.debug('body:' + body);
            // Send the request and handle the response
            try {
                HttpResponse response = http.send(request);
                retResult = response.getBody();
                // Check if the request was successful (status code 200 or 201)
                if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                    // Output the response body (which should contain the call flow creation details)
                    System.debug('Call Flow created successfully: ' + response.getBody());
                } else {
                    // Handle HTTP error responses
                    System.debug('Error: ' + response.getStatus() + ' - ' + response.getBody());
                }
            } catch (Exception e) {
                // Handle exceptions
                System.debug('Exception: ' + e.getMessage());
            }
            return retResult;
        }


public static String deleteCallFlow(Integer callflowId) {
            // Instantiate the HTTP object
            Http http = new Http();
            
            // Create HTTP request object
            HttpRequest request = new HttpRequest();
            String  deleteRes;
            
            request.setMethod('DELETE');
            request.setTimeout(httpTimeout);

            request.setEndpoint(Convirza_Base_url + '/v2/callflow?id=' + callflowId);

            // Set the Authorization and Cookie headers
            string accessToken = ConvirzaAPICalls.getAccessToken();
            request.setHeader('Authorization', 'bearer ' + accessToken);
            request.setHeader('Content-Type', 'application/json');
            

            // Send the request and handle the response
            try {
                HttpResponse response = http.send(request);
                System.debug(response.getBody());
                // Check if the request was successful (status code 200)
                if (response.getStatusCode() == 200) {
                    // Get the response body as a string
                    deleteRes = response.getBody();
                    
                    } else {
                    // Handle HTTP error responses
                    System.debug('Error: ' + response.getStatus() + ' - ' + response.getBody());
                }
                } catch (Exception e) {
                // Handle exceptions
                System.debug('Exception: ' + e.getMessage());
            }
            return deleteRes;
        }
    
/*           
public class CampaignResponse {
    public String result { get; set; }
    public Object err { get; set; }
    public List<CampData> data { get; set; }

    
    }

    public class CampData {
        public Integer campaign_id { get; set; }
        public String campaign_name { get; set; }
        public String campaign_ext_id { get; set; }
        public String campaign_status { get; set; }
        public Datetime campaign_created { get; set; }
        public Datetime campaign_modified { get; set; }
        public Datetime campaign_start_date { get; set; }
        public String campaign_end_date { get; set; }
        public Integer campaign_owner_user_id { get; set; }
        public Integer group_id { get; set; }
        public List<CampaignRoute> campaign_routes { get; set; }
    }
    public class CampaignRoute {
    public Integer call_flow_id { get; set; }
    public String route_type { get; set; }
    public String call_flow_name { get; set; }
    //public Datetime call_flow_created { get; set; }
    //public Datetime call_flow_modified { get; set; }
    public String call_flow_status { get; set; }
    public Integer repeat_interval { get; set; }
    public Integer call_value { get; set; }
}

public class Campaign {
    public Integer campaign_id { get; set; }
    public String campaign_name { get; set; }
    public String campaign_ext_id { get; set; }
    public String campaign_status { get; set; }
    public String campaign_start_date { get; set; }
    public String campaign_end_date { get; set; }
    public Integer group_id { get; set; }
    public Integer campaign_owner_user_id { get; set; }
    public List<Integer> campaign_users { get; set; }
}
*/
}