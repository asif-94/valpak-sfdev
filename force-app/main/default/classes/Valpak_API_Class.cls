public without sharing class Valpak_API_Class {
//------------------------------------------------------------------------------
/*                          Class Document
1. Valpak API Class is to Call Store Prospect and Match/Create Clients using
    REST Services
*/

/*                          Class History
SP89 - Create New Web Service Class for Valpak REST Service API 
                Call Store Salesforce Account upon Prospect Create
SP163 - Add Log Messages when Error Occured        
*/

//------------------------------------------------------------------------------

@future (callout=true)
 public static void Store_Salesforce_Account(List<Id> sIds) {
    Valpak_API_Class.Store_Salesforce_Account_API(sIds);
 }      // Call Out Class
 

  
     // Define Http Response Result Structure with all Attributes for SF org
public class Valpak_api_SfOrg{
        public String address = '';
        public String businessName = '';
        public String city = '';
        public Long clientId ;
        public Long clientId2 ;
        public String emailAddress = '';
        public String firstName = '';
        public Long franchiseId = 0;
        public String lastName = '';
        public String naicCode = '';
        public Long organizationId ;
        public String organizationType;
        public String phone = '';
        public String postalCode = '';
        public Long relatedOrganizationId ;
        public String salesForceAccountId = '';
        public String salesForceUserName = '';
        public Long salesRepId = 1;
        public Integer score = 0;
        public String state = '';
        public String countryCode = '';
}

//------------------------------------------------------------------------------

public static Valpak_api_SfOrg getVOForAccount(Account theAccount , Contact theContact, Lead theLead ){
    
        Valpak_api_SfOrg apiin = new Valpak_api_SfOrg();
    apiin.businessName = theAccount.Name;
    apiin.salesForceAccountId = theAccount.id;
    apiin.address = Util.cleanupString(theAccount.BillingStreet);
    apiin.city = Util.cleanupString(theAccount.BillingCity);
    apiin.state = theAccount.BillingState;
    apiin.countryCode = theAccount.BillingCountry;
    apiin.postalCode = theAccount.BillingPostalCode; 
    apiin.phone = theAccount.phone;
    apiin.emailAddress = theAccount.ZVP_Email__c;
    apiin.salesForceUserName = System.Userinfo.getFirstName() + ' ' + System.Userinfo.getLastName();  
    if (theContact != null ){
        apiin.firstName = theContact.firstname;  
        apiin.lastName = theContact.lastname; 
        if ( apiin.phone == null)
            apiin.phone = theContact.phone ;
        if (apiin.emailAddress == null) 
            apiin.emailAddress = theContact.email ;
    }
    
    if ( util.isBlank(apiin.lastName) ) apiin.lastName = 'Unknown';
    if (theLead != null ){
        if (apiin.firstName == null ) apiin.firstName = theLead.firstname; 
        if (apiin.lastName == null ) apiin.lastName = theLead.lastname; 
        if ( apiin.phone == null)  apiin.phone = theLead.phone;
        if (apiin.emailAddress == null) apiin.emailAddress = theLead.Email;
    }

    
        if (theAccount.ZVP_VPO_STAFF_ID__c == null) {
            List<ZVP_UserStaff__c> UserStaff = [Select z.ZVP_User__c, z.ZVP_Account__c, z.Name 
                                                            From ZVP_UserStaff__c z
                                                        where z.ZVP_User__c = :userInfo.getUserId()
                                                            and z.ZVP_Account__c = :theAccount.ZVP_Franchise__c
                                                            and z.ZVP_Active__c = true
                                                            and z.ZVP_Primary_ID__c = 'Y'
                                                            and z.Name <> ''
                                                            Limit 1 ];
            
            if (UserStaff.size() == 0    )    // No user Staff use Default
               apiin.salesRepId = 1;
            else   // Use user->VPO staff
                apiin.salesRepId = integer.valueOf(UserStaff[0].Name.substring(4,8));
        }
        else
        apiin.salesRepId = Integer.valueOf(theAccount.ZVP_VPO_STAFF_ID__c.substring(4,8));
    
     apiin.franchiseId = (theAccount.ZVP_Franchise__r.AccountNumber != null) ? Long.valueOf (theAccount.ZVP_Franchise__r.AccountNumber) : null;
     apiin.naicCode = (theAccount.ZVP_NAIC__c != null) ? theAccount.ZVP_NAIC__r.NAIC__c : null;
     
     return apiin; 
        
}           // Get VO Object 
//------------------------------------------------------------------------------
 
public static void Store_Salesforce_Account_API(List<Id> sIds) {
    
    List<Lead> lstLeads = [Select l.Id, l.Phone, l.LastName, l.FirstName,
                l.Email, l.ConvertedAccountId
            From  Lead l
            Where l.ConvertedAccountId in :sIds];
 
    List <AccountContactRole> lstAcr = [Select a.id, a.Contact.Email,
                                                     a.Contact.FirstName, a.Contact.LastName,
                                                     a.Contact.Phone , a.AccountId, a.role 
                                                        From AccountContactRole a
                                                            where  a.AccountId in :sIds];
                                                        
  List<Contact> lstCon = [Select c.id, c.Email, c.FirstName, c.LastName, c.phone ,
                                                            c.AccountId 
                                                         From Contact c
                                                            where  c.AccountId in :sIds];
    
    List<Account> saccts = [select id, name, BillingStreet, BillingCity,
                                                    BillingState, BillingCountry, BillingPostalCode,
                                                    phone,
                                                    ZVP_VPO_STAFF_ID__c, ZVP_Email__c,
                                                    ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber, 
                                                    ZVP_NAIC__c, ZVP_NAIC__r.NAIC__c
                                                    from Account where id in :sIds ];
                
  for(Account a: saccts)  {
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
    
    for (Lead l: lstLeads)
            if ( l.ConvertedAccountId == a.id )
                theLead = l;
                
    HttpResponse res = new HttpResponse();
        Http h = new Http();
    HttpRequest req = new HttpRequest();
    req.setTimeout (120000);
    req.setHeader('Content-Type', 'application/json');
    
    Valpak_api_SfOrg apiin = getVOForAccount(a, theContact, theLead );
    
        
    String sbody = JSON.serialize(apiin); 
    system.debug('Input:'+ sbody) ; 
    req.setBody(sbody);
    string url ;
    url = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_URL__c) +
                    '/pub/org/salesforceOrgs';
    
    req.setEndpoint(url);
    req.setMethod('POST');
    String authorizationKey = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_Key__c);
    req.setHeader('Authorization', 'Bearer ' + authorizationKey);     
      try{
     
            if (Test.isRunningTest() != true )
            res = h.send(req);  
        else {
// Create a fake response 
        res.setHeader('Content-Type', 'application/json'); 
                res.setBody('{"organizationId" : 333333}'); 
                res.setStatusCode(201); 
                res.setStatus('Created');
        }
            
            system.debug('RetResults:'+res.getBody()) ;   
            system.debug('Status Code' + res.getStatus());
                    if ( res.getStatus() != 'Created') {
            //  throw new MyException(res.getBody());
                        return;         
            }  
        Valpak_api_SfOrg apiout = (Valpak_api_SfOrg) Json.deserialize(res.getBody(), Valpak_api_SfOrg.class);
        a.ZVP_Valpak_Org_ID__c = apiout.organizationId;
        update a;
        } 
        catch(Exception e){ 
            throw new MyException ('Error - Valpak org Create Error:' + '\n' + '\r' + a.id + '\n' + '\r' + 
                          e.getLineNumber() + e.getMessage() +  res.getStatus() + res.getBody() );
            //return;            
             }           
            
  }     // All Accounts
    
                
 }      // Store SF Account in Valpak
//------------------------------------------------------------------------------

/*
     public static HttpResponse call_http_send(HttpRequest r){
        Http h = new Http();
        return h.send(r);
     }
*/   
     public class MyException extends Exception{}
          
}