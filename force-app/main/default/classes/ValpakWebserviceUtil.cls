/**
 * @description This class is a wrapper class around the Valpak Webservice and
 * provides a simpler interface to the Salesforce objects that need access to
 * the webservice.
 *
 * This class depends on the following Custom Settings:
 *      Valpak__c.Valpak_Server_URL__c
 *      Vakpak__c.Web_Service_Password__c
 *      Valpak__c.Web_Service_Username__c
 *
 * @author  drbixler@gmail.com
 */
virtual public with sharing class ValpakWebserviceUtil {
    
 
//    public  static  final   Long    DEFAULT_SALES_REP_ID    = 1;

    /**
     * @description Custom exception to handle severe conditions that affect the
     * ability of this class to do its job.
     *
     * @author  drbixler@gmail.com
     */
/*     
    public class ValPakWebserviceUtilException extends Exception {
    }
 */
 
 /*
    //
    // This is the webservice's configuration that should be entered into the
    // Custom Settings portion of Salesforce.
    //
    private Valpak__c   configuration;

    //
    // These are the mandatory Webservice configuration paratmers.
    //
    private Long    clientId = 0;
    private Long    clientId2 = 0;
    private Long    organizationId = 0;
    private Integer franchiseId = 3261;
    private Long relatedOrganizationId = 0;
    private String organizationType = 'NONE';
    protected   Account acct;

    protected   User    currentUser;
*/
/*
    /**
     * @description Creates a new Valpak Webservice Wrapper using client
     * specified values for the mandatory request fields.
     *
     * @param   clientId
     * @param   organizationId
     */
/*
 /*
     public ValpakWebserviceUtil (Long clientId, Integer organizationId) {
        this ();
        this.clientId = clientId;
        this.organizationId = organizationId;
    }
*/

    /**
     * @description Creates a new Valpak Webservice Utility class using a
     * specific Salesforce Account object.
     */
/*     
    public ValpakWebserviceUtil (Id accountid) {
        this ();
        this.acct = this.getAccount(accountId);
    }
*/
    /**
     * @description Creates a new Valpak Webservice Wrapper using just the
     * specified franchise id.  The rest of the mandatory fields use default
     * values.
     */
/*
    public ValpakWebserviceUtil () {
        this.configuration = Valpak__c.getInstance ();
        if (this.configuration == null) {
            throw new ValPakWebserviceUtilException ('Missing Vakpak configuration (Your Name -> Setup -> Develop -> Custom Settings).');
        }

        //
        // Load the current user.
        //
    this.currentUser = [
        Select
            Id,
        Name,
        ContactId,
        Email,
        FirstName,
        LastName,
        ProfileId,
        Profile.Name,
        TimeZoneSidKey,
        UserRoleId,
        UserRole.Name,
        UserType,
        Contact.Name 
       // ZVP_VPO_STAFF_ID__c
       // Contact.ZVP_Franchise_Staff_ID__c
            From
                User
      Where
        Id = :userInfo.getUserId()];
    }
*/
    /**
     * @description This is a helper method that can be used to generate the
     * request object with the mandatory fields pre-filled.
     *
     * @return  The new request object with the mandatory fields filled in.
     */
/*
     virtual public valpakComWebserviceAccount.salesForceVO getRequest () {
        valpakComWebserviceAccount.salesForceVO request = new valpakComWebserviceAccount.salesForceVO ();
        request.clientId = this.clientId;
        request.clientId2 = this.clientId2;
        request.organizationId = this.organizationId;
        request.franchiseId = this.franchiseId;
        request.relatedOrganizationId = this.relatedOrganizationId;
        request.organizationType = this.organizationType;
        return request;
    }
*/
    /**
     * @description This method returns the account object that the webservice
     * utility class is using.  This value can be null.
     *
     * @return  The account object that the webservice is using.
     */
/*
     virtual public Account getAccount () {
        return this.acct;
    }

*/
    /**
     * @description This method will use the custom settings to retrive the
     * username and password for accessing the web service and then create a base
     * 64 encoded hash that is compatible with standard HTTP authorization.
     *
     * @return  The Base64 encoded HTTP authorization to use for accessing the
     *                  webservice.
     */
/*
     virtual public String getBase64EncodedAuthorization () {
        String  username = (String)this.configuration.get (Valpak__c.Web_Service_Username__c);
        String  password = (String)this.configuration.get (Valpak__c.Web_Service_Password__c);

        return EncodingUtil.base64Encode(Blob.valueOf (username + ':' + password));
    }
*/
    /**
     * @description Helper method for creating the webservice port.  This will
     * use the custom settings to load the webservice's endpoint.
     *
     * @return  The initialized webservice port object.
     */
/*
     virtual public valpakComWebserviceAccount.SalesForceWSPort getPort () {
        valpakComWebserviceAccount.SalesForceWSPort port = new valpakComWebserviceAccount.SalesForceWSPort ();
        //port.timeout_x = ( (Double)this.configuration.get (Valpak__c.Web_Service_TimeOut__c) ).intValue() * 1000;
        port.timeout_x = 60 * 1000;
        port.endpoint_x = (String)this.configuration.get (Valpak__c.Valpak_Server_URL__c);
        port.inputHttpHeaders_x = new Map<String,String> ();
        port.inputHttpHeaders_x.put ('Authorization', 'BASIC ' + this.getBase64EncodedAuthorization ());

        return port;
    }
*/
    /**
     * @description This method will call out to the Valpak Webservice and update
     * necessary fields from the Account Object and Lead Object into the
     * database that the webservice accesses.  This method performs its task in
     * an asynchronous fashion.
     *
     * @param   acctId  The account ID of the account to retrieve the fields from.
     */
/*
     @future (callout=true)
    public static void storeSalesforceAccountAsync (Id acctId) {
        ValpakWebserviceUtil util = new ValpakWebserviceUtil ();
        util.storeSalesforceAccount (acctId);
    }
*/
    /**
     * @description This is a future method that can synchronize a list of
     * accounts with the Valpak Webservice.
     *
     * @param   accountIds  The list of account IDs to synchronize with the
     *                                      webservice.
     */
 /*
    @future (callout=true)
    public static void storeSalesforceAccountsAsync (List<Id> accountIds) {
        //
        // BIX:  TODO:  Don't do this in a loop, but for now, since we're only
        // updating a single record at a time, it should be ok.
        //
        ValpakWebserviceUtil    util = new ValpakWebserviceUtil ();
        for (Id accountId : accountIds) {
            util.storeSalesforceAccount(accountId);
        }
    }
*/
    /**
     * @description Load the account referenced by the specified account id.
     * This loads the Account object's fields that are necessary for executing
     * the Valpak Webservice methods.
     *
     * @param   accountId   The account ID of the Account object to load.
     *
     * @return  The Account object associated to the account ID or null if the
     *                  account is not found, doesn't have a Franchise account, or has a
     *                  Franchise account that's not a Franchise.
     */
     
 /*
    virtual public Account getAccount (Id accountId) {
        //
        // Load up the necessary fields from the Account & Lead objects that are
        // going to be needed to pass into the webservice.  We are going to first
        // load the account but we only want to call the webservice if the
        // account's Franchise is a franchise type (and there MUST be a Franchise Value).
        //
        List<Account> accountList = [
            Select
                a.Id,
                a.Name,
                a.CreatedDate,
                a.BillingStreet,
                a.BillingCity,
                a.BillingState,
                a.BillingCountry,
                a.BillingPostalCode,
                a.Phone,
                a.Type,
                a.ZVP_Franchise__c,
                a.ZVP_Franchise__r.id,
                a.ZVP_Franchise__r.Type,
                a.ZVP_Franchise__r.AccountNumber,
                a.ZVP_NAIC__r.NAIC__c,
                a.ZVP_Valpak_Org_ID__c,
                a.ZVP_External_ID__c,
                a.ZVP_Email__c,
                a.ZVP_VPO_STAFF_ID__c
            From
                Account a
            Where
                Id = :accountId];
        if (accountList == null || accountList.size () == 0) {
            return null;
        }
        return accountList.get (0);
    }
*/
    /**
     * @description Updates an existing client using the account & lead
     * information.
     *
     * @return  request The response object that contains the udpated client.
     */
 /*
    virtual public valpakComWebserviceAccount.salesForceVO updateExistingClient (valpakComWebserviceAccount.salesForceVO existingClient) {
        this.clientId = Util.cleanupLong(existingClient.clientId);
        this.clientId2 = Util.cleanupLong(existingClient.clientId2);
        this.organizationId = Util.cleanupLong(existingClient.organizationId);
        this.relatedOrganizationId = Util.cleanupLong(existingClient.relatedOrganizationId);
        this.organizationType = existingClient.organizationType;
        
        return this.createOrUpdateClient();
    }
*/    
    /**
     * @description Creates a new client using the account & lead information.
     *
     * @return  request The response object that contains the udpated client.
     */
 /*
    virtual public valpakComWebserviceAccount.salesForceVO createNewClient () {
        this.clientId = 0;
        this.clientId2 = 0;
        this.organizationId = 0;
        this.relatedOrganizationId = 0;
        this.organizationType = 'NONE';
        return this.createOrUpdateClient();
    }
*/
 /*
    virtual public valpakComWebserviceAccount.salesForceVO createOrUpdateClient () {
        //
        // Load up the lead that is associated to the account.  Because the lead
        // might not exist, this is being loaded as a List (to avoid the "List has
        // no rows for assignment exception).  If any rows are sent back, then the
        // lead that is associated to the account will be the only row that is
        // returned.
        //
        System.debug ('  Loading the lead for account id: ' + this.acct.id);
        List<Lead> leads = [
            Select
                l.Id,
                l.Phone,
                l.LastName,
                l.FirstName,
                l.Email
            From
                Lead l
            Where
                l.ConvertedAccountId  = :this.acct.id];
        Lead theLead = (leads != null && leads.size () == 1) ? leads.get (0) : null;

        //
        // If we found an account then call the webservice.
        //
        if (this.acct != null) {
            return this.createOrUpdateClient (this.acct, theLead);
        }
        return null;

    }

*/
 /*
    virtual public valpakComWebserviceAccount.salesForceVO createOrUpdateClient (Id acctId) {
        //
        // Load the account and the necessary related fields.
        //
        this.acct = this.getAccount(acctId);

        return this.createOrUpdateClient ();
    }
*/
 /*
    virtual public valpakComWebserviceAccount.salesForceVO[] findMatchingClients () {
        //
        // Load up the lead that is associated to the account.  Because the lead
        // might not exist, this is being loaded as a List (to avoid the "List has
        // no rows for assignment exception).  If any rows are sent back, then the
        // lead that is associated to the account will be the only row that is
        // returned.
        //
        System.debug ('  Loading the lead for account id: ' + this.acct.id);
        List<Lead> leads = [
            Select
                l.Id,
                l.Phone,
                l.LastName,
                l.FirstName,
                l.Email
            From
                Lead l
            Where
                l.ConvertedAccountId  = :this.acct.id];
        Lead theLead = (leads != null && leads.size () == 1) ? leads.get (0) : null;

        //
        // If we found an account then call the webservice even if the lead is
        // null.
        //
        if (this.acct != null) {
            return this.findMatchingClients(this.acct, theLead);
        }
        return null;
    }

    virtual public valpakComWebserviceAccount.salesForceVO[] findMatchingClients (Id acctId) {
        //
        // Load the account and the necessary related fields.
        //
        this.acct = this.getAccount(acctId);

        return this.findMatchingClients ();
    }
*/
    /**
     * @description This method will call out to the Valpak Webservice and update
     * necessary fields from the Account Object and Lead Object into the
     * database that the webservice accesses.
     *
     * @param   acctId  The account ID of the account to retrieve the fields from.
     *
     * @return  The response object.
     */
 /*
    virtual public valpakComWebserviceAccount.salesForceVO storeSalesforceAccount (Id acctId) {
        //
        // Load the account and the necessary related fields.
        //
        Account acct = this.getAccount(acctId);

        //
        // Load up the lead that is associated to the account.  Because the lead
        // might not exist, this is being loaded as a List (to avoid the "List has
        // no rows for assignment exception).  If any rows are sent back, then the
        // lead that is associated to the account will be the only row that is
        // returned.
        //
        System.debug ('  Loading the lead for account id: ' + acctId);
        List<Lead> leads = [
            Select
                l.Id,
                l.Phone,
                l.LastName,
                l.FirstName,
                l.Email
            From
                Lead l
            Where
                l.ConvertedAccountId  = :acctId];
        Lead theLead = (leads != null && leads.size () == 1) ? leads.get (0) : null;

        //
        // If we found an account then call the webservice even if the lead is
        // null.
        //
        if (acct != null) {
        //  try {
            return this.storeSalesforceAccount(acct, theLead);
        //  } catch (Exception ex) {
        //          System.debug ('Exception occurred in storeSalesforceAccount: ' + ex.getMessage ());
                    
                    //ApexPages.addMessage (new ApexPages.Message (ApexPages.Severity.Error, 
                        //  'Web Service Call storeSalesforceAccount failed'));
            //      return null;
            //  }
        }
        return null;
    }


*/


    /**
     * @description This method builds the "storeSalesforceAccount" request
     * object in preparation for the call to the Valpak Webservice.
     *
     * @param   acct    The account object that has the fields loaded to send to the
     *                          webservice.
     * @param   theLead The lead object that has the fields loaded to send to the
     *                              webservice.
     *
     * @return  The populated request object.
     */
 /*
    virtual public valpakComWebserviceAccount.salesForceVO buildStoreSalesforceAccountRequest (Account acct, Lead theLead) {
        //
        // Setup the request.
        //
        valpakComWebserviceAccount.salesForceVO request = this.getRequest ();
        request.franchiseId = (acct.ZVP_Franchise__r.AccountNumber != null) ? Long.valueOf (acct.ZVP_Franchise__r.AccountNumber) : null;
        request.score = 0;
        request.salesForceAccountId = acct.id;
        request.businessName = acct.Name;
        request.address = acct.BillingStreet;
        request.city = acct.BillingCity;
        request.state = acct.BillingState;
        request.countryCode = acct.BillingCountry;
        request.postalCode = acct.BillingPostalCode;
        request.naicCode = (acct.ZVP_NAIC__c != null) ? acct.ZVP_NAIC__r.NAIC__c : null;
        request.phone = acct.Phone;
       request.emailAddress = acct.ZVP_Email__c; 
            
        //
        // Build the salesforce username.
        //
        String  fn = System.Userinfo.getFirstName();
        String  ln = System.Userinfo.getLastName();
        request.salesForceUserName = ((fn != null) ? fn : '') + ' ' + ((ln != null) ? ln : '');
  
       

            
// Fill Contact Name Form Owner Contact , If Not any Contact of the Account         

                List <AccountContactRole> lstAcr = [Select  a.Contact.Email,
                                                     a.Contact.FirstName, a.Contact.LastName,
                                                     a.Contact.Phone 
                                                        From AccountContactRole a
                                                            where  a.AccountId = :acct.id
                                                            and a.role = 'Owner'];
                    if(lstAcr.size() == 0){
                         List<Contact> lstCon = [Select c.Email, c.FirstName, c.LastName, c.phone 
                                                         From Contact c
                                                            where  c.AccountId = :acct.id];
                        if (lstCon.size() > 0){
                        request.lastName = lstCon[0].LastName;
                        request.firstName = lstCon[0].firstName;
                        request.phone = request.phone != null ? request.phone : lstCon[0].phone;
                      request.emailAddress = request.emailAddress != null ? request.emailAddress : lstCon[0].Email;
                        }           // Contacts Found
                    }
                    else {
                        request.lastName = lstAcr[0].Contact.LastName;
                        request.firstName = lstAcr[0].Contact.firstName;
                        request.phone = request.phone != null ? request.phone : lstAcr[0].Contact.phone;
                      request.emailAddress = request.emailAddress != null ? request.emailAddress : lstAcr[0].Contact.Email;
                             }  // Contact Rel Found
                    
// Fill the Values from Lead, If No Values found in Account/Contact                 
        if (theLead != null) {
         request.firstName = request.firstName != null ? request.firstName : theLead.FirstName;
         request.lastName = request.lastName != null ? request.lastName : theLead.lastName;
         //system.debug('Req Phone1'+request.phone);
         //system.debug('Lead Phone1'+theLead.phone);
         request.phone = request.phone != null ? request.phone : theLead.phone;
         //system.debug('Req Phone2'+request.phone);
         request.emailAddress = request.emailAddress != null ? request.emailAddress : theLead.Email;
        }  
       
                        

// Fill the Sales Staff ID based on VPO Staff ID fron Account, If not Find the User Staff Data

           // system.debug('Acc Stff Full:' + acct.ZVP_VPO_STAFF_ID__c);

        if (acct.ZVP_VPO_STAFF_ID__c == null) {
          //  system.debug('Curr user:' + this.currentUser.ZVP_VPO_STAFF_ID__c);
          
            List<ZVP_UserStaff__c> UserStaff = [Select z.ZVP_User__c, z.ZVP_Account__c, z.Name 
                                                            From ZVP_UserStaff__c z
                                                        where z.ZVP_User__c = :currentUser.id
                                                            and z.ZVP_Account__c = :acct.ZVP_Franchise__c
                                                            and z.ZVP_Primary_ID__c = 'Y'
                                                            and z.Name <> ''
                                                            Limit 1 ];
            
            if (UserStaff.size() == 0    ) {  // No user Staff use Default
               request.salesRepId = ValpakWebserviceUtil.DEFAULT_SALES_REP_ID;
            }
            else   // Use user->VPO staff
            {
                request.salesRepId = integer.valueOf(UserStaff[0].Name.substring(4,8));
            }
        }
       else {  // use Account->VPO Staff
                //System.debug ('Acc Staff ID ' + acct.ZVP_VPO_STAFF_ID__c.substring(4,8));
                request.salesRepId = Integer.valueOf(acct.ZVP_VPO_STAFF_ID__c.substring(4,8));
            }
            
            System.debug ('Set the sales rep to: ' + request.salesRepId);

            request.postalCode = Util.cleanupPostalCode(request.postalCode);
            request.phone = Util.cleanupPhone (request.Phone);
        return request;
    }
*/
    /**
     * @description This method will build the request for the "Find Matching
     * clients" Webservice call.
     *
     * @param   acct    The Account object that should be used for searching on.
     *
     * @return  The request object to use when calling the Webservice Method
     *                  FindMatchingClients.
     */
 /*
    virtual public valpakComWebserviceAccount.salesForceVO buildFindMatchingClientsRequest (Account acct, Lead theLead) {
        valpakComWebserviceAccount.salesForceVO request = this.buildStoreSalesforceAccountRequest(acct, theLead);

        if (request.phone == null || request.phone.length () == 0) {
            request.phone = acct.Phone != null ? Util.cleanupPhone (acct.Phone) : '8005551212';
        }

        if (request.lastName == null || request.lastName.length () == 0) {
            request.lastName = acct.Name;
        }

                    
        request.organizationId = 0;
        request.relatedOrganizationId = 0;
        request.organizationType = 'NONE';
        
        return request;
    }
*/
    /**
     * @description This method will build the request for the "Create or Update
     * Client" Webservice call.
     *
     * @param   acct    The Account object that should be used creating or updating
     *                          the client with.
     *
     * @return  The request object to use when calling the Webservice Method
     *                  CreateOrUpdateClient.
     */
 /*
    virtual public valpakComWebserviceAccount.salesForceVO buildCreateOrUpdateClientRequest (Account acct, Lead theLead) {
        valpakComWebserviceAccount.salesForceVO request = this.buildStoreSalesforceAccountRequest(acct, theLead);

        if (Util.isBlank (request.phone)) {
            request.phone = acct.Phone != null ? Util.cleanupPhone (acct.Phone) : '8005551212';
        }

        if (Util.isBlank (request.lastName)) {
            request.lastName = acct.Name;
        }
        
        request.postalCode = Util.cleanupPostalCode(request.postalCode);

//      request.organizationId = this.organizationId;
//      request.relatedOrganizationId = this.relatedOrganizationId;
//      request.organizationType = this.organizationType;
                
        //
        // Do we need to set the Franchise sales rep?
        //
        
//      if (request.salesRepId == null) {
//          if (Util.isBlank (this.currentUser.ContactId) ||
//                  this.currentUser.Contact.ZVP_Franchise_Staff_ID__c == null  ||
//                  this.currentUser.Contact.ZVP_Franchise_Staff_ID__c == 0) {
//              request.salesRepId = ValpakWebserviceUtil.DEFAULT_SALES_REP_ID;
//          } else {
//              request.salesRepId = this.currentUser.Contact.ZVP_Franchise_Staff_ID__c.longValue ();
//          }
//          System.debug ('Set the sales rep to: ' + request.salesRepId);
//      }
/*
system.debug('Acc Stff Full:' + acct.ZVP_VPO_STAFF_ID__c);

        if (acct.ZVP_VPO_STAFF_ID__c == null) {
            if (Util.isBlank (this.currentUser.ZVP_VPO_STAFF_ID__c) ||
                    this.currentUser.ZVP_VPO_STAFF_ID__c == null    ) {
                        request.salesRepId = ValpakWebserviceUtil.DEFAULT_SALES_REP_ID;
            }
            else   // Use user->VPO staff
            {
                request.salesRepId = integer.valueOf(this.currentUser.ZVP_VPO_STAFF_ID__c.substring(4,4));
            }
        }
            else {  // use Account->VPO Staff
                System.debug ('Acc Staff ID ' + acct.ZVP_VPO_STAFF_ID__c.substring(4,4));
                request.salesRepId = Integer.valueOf(acct.ZVP_VPO_STAFF_ID__c.substring(4,4));

            }
            
            System.debug ('Set the sales rep to: ' + request.salesRepId);

*/
        
/*
        return request;
    }


*/


    /**
     * @description This method will load up the account and lead objects and
     * then call out to the Valpak Webservice to save the Salesforce information.
     *
     * @param   acct    The account object that has the fields loaded to send to the
     *                          webservice.
     * @param   theLead The lead object that has the fields loaded to send to the
     *                              webservice.
     */
/*
     virtual public valpakComWebserviceAccount.salesForceVO storeSalesforceAccount (Account acct, Lead theLead) {
        System.debug ('ValpakWebserviceUtil.storeSalesforceAccount (' + acct + ',' + theLead + ')');

        //
        // Build the request for this call.
        //
        valpakComWebserviceAccount.salesForceVO request = this.buildStoreSalesforceAccountRequest(acct, theLead);

        //
        // Call the webservice and verify the response.
        //
        valpakComWebserviceAccount.salesForceVO response = this.invokeStoreSalesforceAccount (request);

        //
        // If we received a valid organization ID, then update the account object.
        //
        if (response != null &&
                response.organizationId != null && response.organizationId != 0) {
            System.debug ('  Updating the account object with the new organization id:' + response.organizationId);
            acct.ZVP_Valpak_Org_ID__c = response.organizationId;
            update acct;
        } else {
            System.debug ('Received invalid response: ' + response);
        }

        return response;
    }
*/
    /**
     * @description This method will call the Valpak Webservice method
     *                          "findMatchingClients."
     *
     * @param   acct    The account object that has the fields loaded which are used
     *                          to search for clients.
     * @param   theLead The lead object that has the fields loaded which are used
     *                              to search for clients.
     *
     * @return  The response object from the method call
     */
/*     
    virtual public valpakComWebserviceAccount.salesForceVO[] findMatchingClients (Account acct, Lead theLead) {
        System.debug ('ValpakWebserviceUtil.findMatchingClients (' + acct + ',' + theLead + ')');

        //
        // Build the request for this call.
        //
        valpakComWebserviceAccount.salesForceVO request = this.buildFindMatchingClientsRequest(acct, theLead);
        System.debug ('  Request: ' + request);

        //
        // Call the webservice and verify the response.
        //
        return this.invokeFindMatchingClients (request);
    }
*/
    /**
     * @description This method will call the Valpak Webservice method
     *                          "CreateOrUpdateClient."
     *
     * @param   acct    The account object that has the fields to be updated.
     * @param   theLead The lead object that has the fields to be updated.
     *
     * @return  The response object from the method call
     */
/*     
    virtual public valpakComWebserviceAccount.salesForceVO createOrUpdateClient (Account acct, Lead theLead) {
        System.debug ('ValpakWebserviceUtil.createOrUpdateClient (' + acct + ',' + theLead + ')');

        this.acct = acct;

        //
        // Build the request for this call.
        //
        valpakComWebserviceAccount.salesForceVO request = this.buildCreateOrUpdateClientRequest (acct, theLead);

        //
        // Call the webservice and verify the response.
        //
        return this.invokeCreateOrUpdateClient(request);
    }
*/



    /**
     * @description Issues the call to the "FindMatchingClients" webservice
     * method.
     *
     * @param   request The Valpak Webservice request object.
     *
     * @return  The response to the webservice call.
     */
 
     
/*     
    virtual public valpakComWebserviceAccount.salesForceVO[] invokeFindMatchingClients (valpakComWebserviceAccount.salesForceVO request) {
        System.debug ('ValpakWebserviceUtil.invokeFindMatchingClients ()');

        if (Test.isRunningTest()) {
            return null;
        }

        try {
//  Send the Matching Client Reuest with "False" so it will NOT Search in
// Sales Force Org Data. False means Seach on VPO and MDC only
        Boolean findSalesForceOrg = false;          // Search the VPO Data
            return this.getPort ().findMatchingClients (request, findSalesForceOrg);
        } catch (Exception ex) {
            throw new ValPakWebserviceUtilException (ex.getMessage ());
        }
    }

*/
     
 
    /**
     * @description While it seems silly to abstract this method out, it's done
     * because unit tests cannot perform callouts.  Therefore, this method can be
     * overridden by a test class and send back a response object that can be
     * validated.
     *
     * @param   request The Valpak Webservice request object.
     *
     * @return  The response to the webservice call.
     */
     
/*     
    virtual public valpakComWebserviceAccount.salesForceVO invokeStoreSalesforceAccount (valpakComWebserviceAccount.salesForceVO request) {
        System.debug ('ValpakWebserviceUtil.invokeStoreSalesforceAccount ()');

        if (Test.isRunningTest()) {
            return null;
        }

        try {
            return this.getPort ().storeSalesForceAccount(request);
        } catch (Exception ex) {
            throw new ValPakWebserviceUtilException (ex.getMessage ());
        }
    }
*/

    /**
     * @description Issues the call to the "CreateOrUpdateClient" webservice
     * method.
     *
     * @param   request The Valpak Webservice request object.
     *
     * @return  The response to the webservice call.
     */
     
     /*
    virtual public valpakComWebserviceAccount.salesForceVO invokeCreateOrUpdateClient (valpakComWebserviceAccount.salesForceVO request) {
        System.debug ('ValpakWebserviceUtil.invokeCreateOrUpdateClient ()');

        if (Test.isRunningTest()) {
            return null;
        }

        try {
            return this.getPort ().createOrUpdateClient (request);
        } catch (Exception ex) {
            throw new ValPakWebserviceUtilException (ex.getMessage ());
        }
    }
    */
    
 
}