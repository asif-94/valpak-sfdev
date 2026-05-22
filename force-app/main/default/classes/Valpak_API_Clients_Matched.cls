public with sharing class Valpak_API_Clients_Matched {
//------------------------------------------------------------------------------
/*                          Class Document
1. Valpak API Class matched Clients to Get the List of Matching Cliets from VPO
*/

/*                          Class History
SP93 - Create New Web Service Class for Valpak REST Service API 
                Call to Find Matching Clients
SP163 - Add Log Messages when Error Occured             
*/

//------------------------------------------------------------------------------


// Define Http Response Result Structure with all Attributes - Match Clients
public class client{

        public Long clientId ;
        public String clientName = '';        
        public Long clientId2 ;
        public Long salesRepId = 1;
        public String salesForceAccountId = '';        
        public String lastName = '';        
                public Long franchiseId = 0;
        public String phone = '';
                public String businessName = '';
        public String address = '';
        public String city = '';
        public String state = '';
        public String postalCode = '';
                public String countryCode = '';
        public Long organizationId ;
        public Long organizationTypeId; 
        public Integer score;
        public String emailAddress; 
        public String firstName;    
        public String naicCode; 
        public Long relatedOrganizationId;
        public String salesForceUserName;
        public String errMessage;
               
}

public List<Valpak_API_Clients_Matched.client> clients = new List<Valpak_API_Clients_Matched.client>();

//------------------------------------------------------------------------------
  public static Valpak_API_Clients_Matched.client  getClientInfo (Account a) {
    Valpak_API_Clients_Matched.client NewClntInfo = new Valpak_API_Clients_Matched.client();
    /*
    List <AccountContactRole> lstAcr = [Select ar.id, ar.Contact.Email,
                                                     ar.Contact.FirstName, ar.Contact.LastName,
                                                     ar.Contact.Phone , ar.AccountId, ar.role 
                                                        From AccountContactRole ar
                                                            where  ar.AccountId = :a.id];
                                                        
  List<Contact> lstCon = [Select c.id, c.Email, c.FirstName, c.LastName, c.phone ,
                                                            c.AccountId 
                                                         From Contact c
                                                            where  c.AccountId = :a.id];
    

     Contact theContact; 
     Lead theLead;      
// Find the Owner Contact , if Not use any Other Contact
    for ( AccountContactRole ar : lstAcr){
        if ( ar.AccountId == a.id &&    ar.role == 'Owner' )
         theContact = ar.Contact;
    }
    if (theContact == null ){
        for (Contact c: lstCon)
            if ( c.AccountId == a.id )
                theContact = c;
    }
    
// If No Contact Found for this Client, create Dummy
        if ( theContact == null ) theContact = new Contact();
            
     String tmpEmail = a.ZVP_Email__c; 
    if ( tmpEmail == null ) tmpEmail = theContact.Email;
    
    String tmpPhone = a.Phone; 
    if ( tmpPhone == null ) tmpPhone = theContact.Phone;
    
    */
    
    NewClntInfo.businessName = a.Name;
    
    NewClntInfo.clientName = a.Name;
    NewClntInfo.emailAddress =  (a.blng__BillToContact__r.Email != null) ? a.blng__BillToContact__r.Email : a.ZVP_Email__c ;
    NewClntInfo.firstName = a.blng__BillToContact__r.FirstName;
    NewClntInfo.franchiseId = (util.isBlank(a.ZVP_Franchise__r.AccountNumber)) ? 0: Long.valueOf (a.ZVP_Franchise__r.AccountNumber) ;
    NewClntInfo.lastName = a.blng__BillToContact__r.LastName;
    if ( NewClntInfo.lastName == null ) NewClntInfo.lastName = 'Unknown';
    NewClntInfo.naicCode =  (a.ZVP_NAIC__c != null) ? a.ZVP_NAIC__r.NAIC__c : null;
    NewClntInfo.phone = (a.blng__BillToContact__r.Phone != null) ? a.blng__BillToContact__r.Phone : a.Phone ;
    
    NewClntInfo.salesForceAccountId = a.id;

        if (a.ZVP_VPO_STAFF_ID__c == null) {
          
            List<ZVP_UserStaff__c> UserStaff = [Select z.ZVP_User__c, z.ZVP_Account__c, z.Name 
                                                            From ZVP_UserStaff__c z
                                                        where z.ZVP_User__c = :userInfo.getUserId()
                                                            and z.ZVP_Account__c = :a.ZVP_Franchise__c
                                                            and z.ZVP_Primary_ID__c = 'Y'
                                                            and z.ZVP_Active__c = true
                                                            and z.Name <> ''
                                                            Limit 1 ];
            
            if (UserStaff.size() == 0    )   // No user Staff use Default
               NewClntInfo.salesRepId = 1;
            else   // Use user->VPO staff
                NewClntInfo.salesRepId = integer.valueOf(UserStaff[0].Name.substring(4,8));
        } // User Staff ID
       else         // Account->VPO Staff Id
                NewClntInfo.salesRepId = Integer.valueOf(a.ZVP_VPO_STAFF_ID__c.substring(4,8));
       
            
                
    NewClntInfo.address = Util.cleanupString(a.BillingStreet);
    NewClntInfo.postalCode = a.BillingPostalCode;
    NewClntInfo.city = a.BillingCity;
    NewClntInfo.state = a.BillingState;
    NewClntInfo.countryCode = a.BillingCountry;
    String  fn = System.Userinfo.getFirstName();
    String  ln = System.Userinfo.getLastName();
    NewClntInfo.salesForceUserName = ((fn != null) ? fn : '') + ' ' + ((ln != null) ? ln : '');
        
        NewClntInfo.postalCode = Util.cleanupPostalCode(NewClntInfo.postalCode);
        NewClntInfo.phone = Util.cleanupPhone (NewClntInfo.Phone);
                    
    return NewClntInfo;
  }         // Client Info
//------------------------------------------------------------------------------

// This Will Find the List of Clients Matches with the Same Client Info from SF 
  public static List<Valpak_API_Clients_Matched.client> findMatchingClients (Account a) {
    
 //     List<Valpak_API_Clients_Matched.client> clients = new List<Valpak_API_Clients_Matched.client>();
    
 Valpak_API_Clients_Matched.client newVO = new Valpak_API_Clients_Matched.client();
 newVO = Valpak_API_Clients_Matched.getClientInfo(a);
   
                
    HttpResponse res = new HttpResponse();
        Http h = new Http();
    HttpRequest req = new HttpRequest();
    req.setTimeout (120000);
    req.setHeader('Content-Type', 'application/json');
    
   
    string url ;
    url = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_URL__c) +
                    '/pub/org/clients/matched';
    
    url = url + '?franchiseId=' + a.ZVP_Franchise__r.AccountNumber.trim() +
                            '&businessName=' + a.Name +
                            '&address=' + '' +
                            Util.cleanupString(a.BillingStreet) +
                            '&city=' + a.BillingCity +
                            '&state=' + a.BillingState +
                            '&postalCode=' + a.BillingPostalCode +
                            '&countryCode=' + a.BillingCountry +
                            '&emailAddress=' + newVO.emailAddress + 
                            '&phoneNumber=' +  newVO.phone;
    url = url.replaceAll(' ', '+');
    req.setEndpoint(url);
    req.setMethod('GET');
    String authorizationKey = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_Key__c);
    req.setHeader('Authorization', 'Bearer ' + authorizationKey);     
      try{
     
            if ( !Test.isRunningTest())         // Not Test Mode
            res = h.send(req);  
       else {
            res.setStatus('OK');
            res.setBody( '{"clients": [ ' +
                                            '{' +
                                          '"clientId": 1234,' +
                                          '"clientName": null,' +
                                          '"clientId2": 0,' +
                                          '"salesRepId": null,' +
                                          '"salesForceAccountId": null,' +
                                          '"lastName": null,' +
                                          '"franchiseId": 0,' +
                                          '"phone": "(310) 390-3604",' +
                                          '"businessName": "Culver-Palms Family YMCA ",' +
                                          '"address": "4500 SEPULVEDA BOULEVARD",' +
                                          '"city": "CULVER CITY",' +
                                          '"state": "CA",' +
                                          '"postalCode": "90211",' +
                                          '"countryCode": "US",' +
                                          '"organizationId": 348441,' +
                                          '"organizationTypeId": 2,' +
                                          '"score": 100,' +
                                          '"organizationTypeName": "Salesforce Organization Type"' +
                                            '} ] }'     );
        }       // Test Mode
        
            
            system.debug('RetResults:'+res.getBody()) ;   
            system.debug('Status Code' + res.getStatus());
                    if ( res.getStatus() != 'OK') {
            //  throw new MyException(res.getBody());
            //throw new Valpak_API_Clients_MatchedException ('Matching Clients Service Return Error Code.Try again or Contact Support Team.');
                        return null;            
            }  
            
        Valpak_API_Clients_Matched obj =     ( Valpak_API_Clients_Matched) Json.deserialize( res.getBody(),Valpak_API_Clients_Matched.class );
        system.debug('Json Obj:' + obj);
        return obj.clients;
        } 
        catch(Exception e){ 
       
            throw new Valpak_API_Clients_MatchedException ('Matching Clients Raise Error.Try again or Contact Support Team.' + '\n' + '\r' +
                            e.getLineNumber() + e.getMessage() +  res.getStatus() + res.getBody());
            //return null;           
             }           
            
  
  }         // Find VPO Matching Clients
  
  //------------------------------------------------------------------------------
  
 public static Valpak_API_Clients_Matched.client createUpdateClient (Account a, Valpak_API_Clients_Matched.client newVO) {
        
        Valpak_API_Clients_Matched.client CurrClnt = new Valpak_API_Clients_Matched.client();
            CurrClnt = Valpak_API_Clients_Matched.getClientInfo(a);
 
        newVO.businessName = CurrClnt.businessName;
        newVO.salesRepId = CurrClnt.salesRepId;
        newVO.salesForceUserName = CurrClnt.salesForceUserName;
        newVO.salesForceAccountId = CurrClnt.salesForceAccountId;
        newVO.naicCode = CurrClnt.naicCode;
        newVO.lastName = CurrClnt.lastName;
        newVO.firstName = CurrClnt.firstName;
        newVO.emailAddress = CurrClnt.emailAddress;
        newVO.naicCode = CurrClnt.naicCode;
        
    HttpResponse res = new HttpResponse();
        Http h = new Http();
    HttpRequest req = new HttpRequest();
    req.setTimeout (120000);
    req.setHeader('Content-Type', 'application/json');
        string url ;
    

                    
            if ( util.cleanupLong(newVO.organizationId) <> 0 ){     // Update Existing Client
                url = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_URL__c) +
                                '/pub/org/clients/' + string.valueOf(newVO.organizationId );
                req.setMethod('PUT');
            }
            else {
                url = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_URL__c) +
                                    '/pub/org/clients';
                req.setMethod('POST');
            }
            url = url.replaceAll(' ', '+');                 
            req.setEndpoint(url);
        
        
        String authorizationKey = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_Key__c);
    req.setHeader('Authorization', 'Bearer ' + authorizationKey);  
    
    String JSONBody = JSON.serialize(newVO); 
    System.debug('JSON Body: ' + JSONbody);
    req.setBody(JSONbody);
    
      try{
     
            if ( !Test.isRunningTest())         // Not Test Mode
            res = h.send(req);
        else {
            res.setStatus('OK');
            res.setBody( '{' +
                                          '"clientId": 1234,' +
                                          '"clientName": null,' +
                                          '"clientId2": 0,' +
                                          '"salesRepId": null,' +
                                          '"salesForceAccountId": null,' +
                                          '"lastName": null,' +
                                          '"franchiseId": 9999,' +
                                          '"phone": "(310) 390-3604",' +
                                          '"businessName": "Culver-Palms Family YMCA ",' +
                                          '"address": "4500 SEPULVEDA BOULEVARD",' +
                                          '"city": "CULVER CITY",' +
                                          '"state": "CA",' +
                                          '"postalCode": "90211",' +
                                          '"countryCode": "US",' +
                                          '"organizationId": 348441,' +
                                          '"organizationTypeId": 2,' +
                                          '"score": 100,' +
                                          '"organizationTypeName": "Salesforce Organization Type"' +
                                            '}'     );
        }       // Test Mode
       
            
            system.debug('CreUpd Results:'+ res.getBody()) ;   
            system.debug('CreUpd Status Code:' + res.getStatus());
                    if ( res.getStatus() != 'OK') {
            //  throw new MyException(res.getBody());
            //throw new Valpak_API_Clients_MatchedException ('Matching Clients Service Return Error Code.Try again or Contact Support Team.');
            newVO.errMessage = 'Create/Update Rest Service Return Error Code' ;
            throw new Valpak_API_Clients_MatchedException ('Error - Create/Update Rest Service Return Error Code');
                      //  return newVO;           
            }  
            
        Valpak_API_Clients_Matched.client retClnt =      ( Valpak_API_Clients_Matched.client) Json.deserialize( res.getBody(),client.class );
        system.debug('CreUpd Json Return :' + retClnt);
        return retClnt;
        } 
        catch(Exception e){ 
          newVO.errMessage = 'Create/Update Rest Service Failed to Parse Results' + '\n' + '\r' +
                            e.getLineNumber() + e.getMessage() +  res.getStatus() + res.getBody()  ;
            return newVO;           
            }           
            
                    
      //  return newVO;
    }   // 
  //------------------------------------------------------------------------------
  
 public class Valpak_API_Clients_MatchedException extends Exception {
    }
      
}