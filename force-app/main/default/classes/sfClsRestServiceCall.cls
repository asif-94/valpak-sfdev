global class sfClsRestServiceCall {
//------------------------------------------------------------------------------
/*                          Class Document
1. Send Outbound Reset Service Call to Given URL with JSON Body
*/

/*                          Class History
SP127 - Create New Class to Call Rest Service Clal to Given URL with Auth and Json Body
        This is Used to Send Call Blitz Contest Info from Campaign members PB

*/
    
 @InvocableMethod(label='Rest Service Call Out')
  global static void CallOutRestService(List<RestServiceCallReq> requests) {

    string method;
    string CallUrl;
    string AuthorizationKey;
    List<String> lstJsonBody = new List<String>();
    
    for (RestServiceCallReq request : requests) {
        method = request.Method;
        CallUrl = request.CallUrl;
        AuthorizationKey = request.AuthorizationKey;
        lstJsonBody.add(request.JsonBody);
            
    }   // All Req
    
    // Call Single Future call With all Json Body List
callfuture_RestService(method, CallUrl, AuthorizationKey, lstJsonBody );
 
 
    
  }  // Invokable Method
@future (callout=true)
 global static void callfuture_RestService(String method, string CallUrl, string AuthorizationKey, List<String> lstJsonBody) {
    String jsonDataRet;
 
    for (string s: lstJsonBody) {
        Http h = new Http();
       HttpRequest req = new HttpRequest();
       req.setMethod(method);
       req.setTimeout(60000);
       req.setEndpoint( CallUrl);
       req.setHeader('Content-Type',  'application/x-www-form-urlencoded');
       if (!Util.isblank(AuthorizationKey))
        req.setHeader('Authorization', 'Bearer ' + AuthorizationKey);
       req.setBody('body=' + s);

            HttpResponse res = h.send(req);
            System.debug('Ret Status:' + res.getStatus() );
            if (res.getStatus() != 'OK') {
              //return ;
             }
            jsonDataRet = res.getBody();
            System.debug('Return Json Data' + jsonDataRet);
    }       // All Calls
    
            return;
 }
 
   
// Input Structure with Rest Service Call Parameters
  global class RestServiceCallReq {
     @InvocableVariable(description='Record Id of Current Object' required=false)
     public Id RecordId;

     @InvocableVariable(description='Unique name for Interface' required=false)
     public String  InterfaceName;

    
    @InvocableVariable(description='Rest Call method (GET, SET, POST)' required=true)
    public String Method;

    @InvocableVariable(description='Reset Service URL' required=true)
    public String CallUrl;
    
    @InvocableVariable(description='Authorization Key for the Rest Call, if any' required=true)
    public String AuthorizationKey;
    
    @InvocableVariable(label='JsonBodyString'  description='Input Rest Body String in JSON format, if any' required=false)
    public String JsonBody;
    

   }        // Call Request Structure


  class RestServiceCallException extends Exception {}
 
}