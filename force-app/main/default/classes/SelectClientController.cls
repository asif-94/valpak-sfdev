/**
 * @description This is the controller class for selecting a matching client
 * from a list of clients.  The list of clients is returned by the Valpak
 * Webservice with a "Score" that represents how similar an existing client is
 * to an account in Salesforce.  The matching algorithm is transparent and the
 * information is returned by the Webservice call.
 *
 
 */
virtual public with sharing class SelectClientController {
    //
    // Maximum number of clients to display to the user for selection.
    //
  public  static  final   Integer MAX_CLIENTS = 10;

  public  static  final   String  ACCOUNT_NOT_FOUND_MESSAGE = 'There account was not found.';
  public  static  final   String  NO_FRANCHISE_ACCOUNT_MESSAGE = 'There is no Franchise account associated to this account.';
  public    static  final       String  WEBSERVICE_EXCEPTION = 'Failed to communicate to Valpak system.  Please try again later or contact your system administrator.';
    public  static  final       String  INVALID_FRANCHISE_ACCOUNT_MESSAGE = 'Invalid Franchise Account or insufficient privileges.';
    
  public  static  final   String  SELECT_CLIENT_MESSAGE = 'Please select a client before continuing.';
  public  static  final   String  CLIENT_NOT_FOUND_MESSAGE = 'Unable to find the selected client in the controller list.';

  public class SelectClientControllerException extends Exception {}

    // @description This is a simple wrapper class that provides a way for the
   // Visualforce page to access the data that comes back from the Webservice in
   // a "Visualforce Pagey" way :).
    public class ClientWrapper {
        private Valpak_API_Clients_Matched.client vo;

        private Integer uniqueId;

    public ClientWrapper (Valpak_API_Clients_Matched.client vo, Integer uniqueId) {
        this.vo = vo;
        this.uniqueId = uniqueId;
    }

    public ClientWrapper (Valpak_API_Clients_Matched.client vo) {
        this (vo, -1);
    }

    public Boolean isNew () {
        return this.uniqueId == -1;
    }

    public Valpak_API_Clients_Matched.client getVO () {
        return this.vo;
    }

    public Integer getUniqueId () {
        return this.uniqueId;
    }

    public Long getClientId () {
        return this.vo.clientId;
    }

    public String getBusinessName () {
        return this.vo.businessName;
    }

    public String getAddress () {
        return this.vo.address;
    }

    public String getCity () {
        return this.vo.city;
    }

    public String getState () {
        return this.vo.state;
    }
    public String getcountryCode () {
        return this.vo.countryCode;
    }
    public String getPostalCode () {
        return this.vo.postalCode;
    }

    public Integer getScore () {
        return this.vo.score;
    }

    public String getPhone () {
        return this.vo.phone;
    }
    
    public Long getorganizationId () {
        return this.vo.organizationId;
    }    
    }

    //
    // This will contain the list of clients that gets returned from the Valpak
    // Webservice call: findMatchingClients ().
    //
    public  List<ClientWrapper> clients {get; set;}

    //
    // This is the account ID that is being linked.
    //
    public  Id  accountId {get; set;}
        public  Account acct;
    //
    // Valpak webservice wrapper.
    //
    //private ValpakWebserviceUtil    webserviceUtil;

    public  Boolean showMessageDialog {get; set;}
    public  String  message {get; set;}
    public  Boolean isContinueDisabled {get;set;}
    /**
     * @description Creates a new controller using the URL parameter "id" to
     * access the account.
     */
    public SelectClientController () {
    this (ApexPages.currentPage().getParameters().get ('id'));
    }

    /**
     * @description Creates a new controller using a standard controller.  Need
     * this for controller extension.
     *
     * @param   controller  The standard controller that gets extended.
     */
    public SelectClientController (ApexPages.StandardController controller) {
    this (controller.getRecord().Id);
    }

    /**
     * @description Creates a new controller using an Account ID.
     *
     * @param   id  The account ID to create the controller for.
     */
    public SelectClientController (Id id) {
    this.showMessageDialog = false;
    this.accountId = id;
    this.clients = new List<ClientWrapper> ();
    }

    /**
     * @description Initializes the controller to a point where the list of
     * potentially matching clients can be displayed on the Visualforce page.
     *
     * @return  The page to redirect to.  This is usually null (which means
     *                  stay on the same page), or it returns a reference to the
     *                  account page if an error occurs that causes this controller to
     *                  be unable to proceed.
     */
    public PageReference initialize () {
    //
    // Create the webservice wrapper and then get the account associated to it.
    // This will verify that the client hasn't already been associated to the
    // account.
    //
   // this.webserviceUtil = new ValpakWebserviceUtil (this.accountId);
  //  Account acct = this.webserviceUtil.getAccount ();
   this.acct = SelectClientController.getAccount(this.accountId);
    if (acct == null) {
        this.message = ACCOUNT_NOT_FOUND_MESSAGE;
        this.showMessageDialog = true;
        return null;
    }

        //
        // Can only work on accounts of type 'Client.'
        //
    if (acct.type != 'Client') {
        this.message = 'This account (' + acct.Name + ') must be Client type to be created in the VPO System.';
        this.showMessageDialog = true;
        return null;
    }

        //
        // Can only link up to clients for accounts that have a Franchise account.
        //
    if (Util.isBlank (acct.ZVP_Franchise__c)) {
        this.message = NO_FRANCHISE_ACCOUNT_MESSAGE;
        this.showMessageDialog = true;
        return null;
    }

        //
        // Even though there's a Franchise account, it's possible that the user
        // doesn't have permission to read the Franchies's account number.  We need to
        // catch this condition because if we don't provide the Franchise ID (which
        // is created out of the Franchise's account number), then the webservice will
        // fail.
        //
    if (Util.isBlank (acct.ZVP_Franchise__r.AccountNumber)) {
        this.message = INVALID_FRANCHISE_ACCOUNT_MESSAGE;
        this.showMessageDialog = true;
        return null;
    }

 
        // Can only Create clients for accounts that have a Address, NAIC and Phone.
        
    if (Util.isBlank (acct.blng__BillToContact__c)) {
            this.message ='This account (' + acct.Name + ') must have Bill to Contact to be created in the VPO System.';
            this.showMessageDialog = true;
            return null;
        }

    if (Util.isBlank (acct.blng__BillToContact__r.Phone)) {
        this.message ='This account (' + acct.Name + ') must have Bill to Contact -> Phone to be created in the VPO System.';
        this.showMessageDialog = true;
        return null;
    }

    if (Util.isBlank (acct.ZVP_NAIC__c)) {
        this.message ='This account (' + acct.Name + ') must have NAIC to be created in the VPO System.';
        this.showMessageDialog = true;
        return null;
    }

    if (Util.isBlank (acct.BillingStreet) || Util.isBlank (acct.BillingCity ) ||
        Util.isBlank (acct.BillingState ) || Util.isBlank (acct.BillingPostalCode ) ||
        Util.isBlank (acct.BillingCountry )         ) {
        this.message ='This account (' + acct.Name + ') must have Billing Address(Street, City, State, Zip, Country)  to be created in the VPO System.';
        this.showMessageDialog = true;
        return null;
    }

        if ( acct.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c) {
            if (Util.isBlank (acct.blng__BillToContact__c)) {
                this.message ='This account (' + acct.Name + ') must have Bill To Contact Before Create in the VPO System.';
                this.showMessageDialog = true;
                return null;
            }
            if ( acct.ZVP_Invoice_Delivery_Method__c == 'Email' && Util.isBlank (acct.blng__BillToContact__r.Email)) {
                this.message ='This account (' + acct.Name + ') Bill to Contact Email is missing. Enter email for Bill to Contact or ' +
                        'update the Invoice Delivery Method on the account.';
                this.showMessageDialog = true;
                return null;
            }
        }

    //
    // Check to make sure that the externa ID isn't already set.
    //
    if (Util.isNotBlank (acct.ZVP_External_ID__c)) {
        this.message = 'This account, ' + acct.Name + ', is already associated to a VPO Client ' + acct.ZVP_External_ID__c;
        this.showMessageDialog = true;
        return null;
    }

    //
    // Populate the client list.  If the list that gets populated has only a
    // single clinet, then there are no matching clients.  In this case, the
    // populateClients method will automagically associate the Account object
    // with a NEW client and we can just foward back to the account page
    // instead of staying on this screen.
    //
    this.populateClients ();
    if (this.clients.size () == 1) {
        return new PageReference ('/' + this.accountId);
    }

    return null;
  }


// This Will Read the Account Detail and Return Account Object

    public static Account getAccount (id accountId){
        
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
                a.ZVP_VPO_STAFF_ID__c,
                a.ZVP_Invoice_Delivery_Method__c,
                    a.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c,
                    a.blng__BillToContact__c,
                    a.blng__BillToContact__r.Email,
                    a.blng__BillToContact__r.Phone,
                    a.blng__BillToContact__r.FirstName,
                    a.blng__BillToContact__r.LastName 
            From
                Account a
            Where
                Id = :accountId];
        if (accountList == null || accountList.size () == 0) {
            return null;
        }
        return accountList.get (0);
                
    }       // get Account
    /**
     * @desciption  This method calls out to the Valpak webservice to fetch the
     * list of matching clients and then populates the controller's list of
     * clients with the returned data.  If there are no matching clients found,
     * then this method will automagically associate the current Account & Lead
     * objects with a new client and call the Valpak Webservice to create it.
     */
    public void populateClients () {
        this.clients = new List<ClientWrapper> ();

        //
        // Create a fake object that inidicates that the user wants to create a
        // new client in the Valpak database.  This will either be put into the
        // list of available clients to allow the user to choose which client they
        // want to link to, or create a new client if there are no matches.
        //
        Valpak_API_Clients_Matched.client newVO = new Valpak_API_Clients_Matched.client ();
       // valpakComWebserviceAccount.salesForceVO newVO = new valpakComWebserviceAccount.salesForceVO ();
       // Account acct = this.webserviceUtil.getAccount ();
        newVO = Valpak_API_Clients_Matched.getClientInfo( acct);
        /*
        newVO.address = acct.BillingStreet;
        newVO.city = acct.BillingCity;
        newVO.state = acct.BillingState;
        newVO.countryCode = acct.BillingCountry;
        newVO.postalCode = acct.BillingPostalCode;
        newVO.phone = acct.Phone;
*/

        //
        // We can't guarantee that the clientId values are unique, so this will
        // just create an autoincrementing ID value that is unique.
        //
        Integer uniqueId = 1;

        // Attempt to load the matching clients.  If we find any, put them in a
        // list and continue to display the list and allow the user to pick one of
        // them or create a new one.  If there are no matching clients, then just
        // call the Valpak webservice to create the new client and return.
             
        List<Valpak_API_Clients_Matched.client>   voList = Valpak_API_Clients_Matched.findMatchingClients(acct);
        System.debug ('voList: ' + voList);
        if (Util.isEmpty (voList) == false) {
            for (Valpak_API_Clients_Matched.client vo : voList) {
                this.clients.add (new ClientWrapper (vo, uniqueId++));
                if (this.clients.size () == SelectClientController.MAX_CLIENTS) {
                    break;
                }
            }
        } else {
            newVO.businessName = acct.Name;
            ClientWrapper   newClient = new ClientWrapper (newVO);
            this.createOrUpdateClient (newClient);
            this.clients.add (newClient);
            return;
        }

        //
        // There are matching clients so we need to update the "New VO" with the
        // appropriate information and continue.  This will let the user know that
        // the list item is for creating a "New" client as well as showing them the
        // name that will be used.
        //
        newVO.businessName = 'New Client (' + acct.Name + ')';
        newVO.clientId = 0;
        newVO.organizationId = 0;
        newVO.score = 0;
        this.clients.add (new ClientWrapper (newVO));
    }

    /**
     * @description Calls the Valpak Webservice to return the list of matching
     * clients.  This is mostly a convenience method so that a test case can
     * override this method to mock data.
     *
     * @return  List of Valpak-Salesforce VO objects.
    
    virtual public List<Valpak_API_Class.Valpak_api_Match> findMatchingClients() {
        return Valpak_API_Class.findMatchingClients();
    }

 */
    /**
     * @description This method is called when the users presses the "Continue"
     * button.  This method will pull the selected client ID from the ApexPage's
     * parameter list using the name "uniqueId."
     *
     * @return  The page to redirect to.
     */
    public PageReference selectClient () {
        //
        // Get the ID of the client record that was selected from the page
        // parameters.
        //
        String  uniqueId = ApexPages.currentPage().getParameters().get ('uniqueId');
        if (Util.isBlank (uniqueId)) {
            ApexPages.addMessage(new ApexPages.Message (ApexPages.Severity.Info, SELECT_CLIENT_MESSAGE));
            return null;
        }

        //
        // Locate the client object that was selected.
        //
        ClientWrapper   selectedClient = this.findClient(Integer.valueOf (uniqueId));
        if (selectedClient == null) {
            ApexPages.addMessage(new ApexPages.Message (ApexPages.Severity.Error, CLIENT_NOT_FOUND_MESSAGE));
            return null;
        }

                //
                // Catch any exceptions that occur in the webservice callout and
                // display an appropriate error message.
                //
                try {
                        this.createOrUpdateClient (selectedClient);
                } catch (Exception ex) {
                    this.isContinueDisabled = true;         // Disable Continue on Error
                //  System.debug ('Exception occurred in createOrUpdateClient: ' + ex.getMessage ());
                    if (ex.getMessage().contains('client already exists') )
                    ApexPages.addMessage (new ApexPages.Message (ApexPages.Severity.Error,
                                                                            ex.getMessage ()));
                    else
                    ApexPages.addMessage (new ApexPages.Message (ApexPages.Severity.Error,
                                                                             ex.getMessage () + '\n' +
                                                                            'and/or'    + '\n'  +
                                                                            WEBSERVICE_EXCEPTION));
                    return null;
                }
                 
            return new PageReference ('/' + this.accountId);
    }


public class applicationException extends Exception {}

 

    /**
     * @description This method will call the Valpak Webservice to update the
     * client with the account data, and then update the Salesforce account
     * object with the new external id.
     *
     * @param   client  The client wrapper object.
     */
    public void createOrUpdateClient (ClientWrapper client) {
        //
        // Sanity check...
        //
        if (client == null) {
            return;
        }

        //
        // Either create a new client or update an existing one.
        //
        //valpakComWebserviceAccount.salesForceVO newVO;
        Valpak_API_Clients_Matched.client newVO ;
        if (client.isNew()) {
           // newVO = this.webserviceUtil.createNewClient();
           newVO = Valpak_API_Clients_Matched.createUpdateClient(acct, client.getVO ());
        } else {
//????            newVO = this.webserviceUtil.updateExistingClient(client.getVO ());
                    newVO = Valpak_API_Clients_Matched.createUpdateClient(acct, client.getVO ());
        }
                system.debug('Cre Update Return:' + newVO);
                //
                // Did we get a valid response?  If so, then we need to update the
                // Salesforce Account object with certain details passed back from the
                // webservice:  External ID and Valpak Organization ID.
                //
        if ( newVO.errMessage != null) {
        if(!system.isFuture() && !system.isBatch())   
            ApexPages.addMessage (new ApexPages.Message (ApexPages.Severity.Error,
                                                                            newVO.errMessage));
        this.message = newVO.errMessage;
        this.showMessageDialog = true;
        throw new applicationException ('Error - ' + newVO.errMessage);
        }

            
        if (newVO != null) {
            //Account acct = this.webserviceUtil.getAccount ();
            if (acct != null) {
                //
                // Create a 9 digit external ID using the franchise ID and the client
                // id and update the account with that information.
                //
                String externalId = Util.zeroPad(newVO.franchiseId, 4) + Util.zeroPad (newVO.clientId, 5);
                acct.ZVP_External_ID__c = externalId;
                acct.ZVP_Valpak_Org_ID__c = newVO.organizationId;
                
                //update acct;
                
        // Find Any Account with Same external ID , If Found Merge the Current Account
        // to An existing Account 
        System.debug('externalId:' + externalId);

        if (externalId != ''){   
            
  

                Account[] mAccts = [SELECT Id, Name, Description,
                                             a.Website, a.Rating, a.Phone, a.Fax, 
                                             a.OwnerId, a.AccountSource,
                                             a.ZVP_VPO_STAFF_ID__c, a.ZVP_VIC_Category2__c,
                                             a.ZVP_VIC_Category1__c
                                         FROM Account a
                                        WHERE ZVP_External_ID__c = :externalId LIMIT 1];
                 Account[] cAcct = [SELECT Id, Name, Description,
                                             a.Website, a.Rating, a.Phone, a.Fax, 
                                             a.OwnerId, a.AccountSource,
                                             a.ZVP_VPO_STAFF_ID__c, a.ZVP_VIC_Category2__c,
                                             a.ZVP_VIC_Category1__c
                                         FROM Account  a
                                        WHERE id = :acct.id LIMIT 1];                                       
                if ( mAccts.size() > 0) {                            
                            Account mAcct   = mAccts[0];
// If user Profile is Franchise Owner then Raise Error Client Already Eixsts                            
                            String usrProfileName = [select u.Profile.Name from User u where u.id = :Userinfo.getUserId()].Profile.Name;
                            if (usrProfileName.contains('Owner' ) || system.isFuture() || system.isBatch())
                                throw New applicationException('A new Client cannot be created because a client already exists'
                                                                                         + ' with the same Client ID. Please contact your system administrator to resolve the issue.') ;
                                                                                                                                    
                      mAcct.Description =   mAcct.Description + 
                                                                            '\n' + cAcct[0].Description ;
                                        if (mAcct.Website == null)  mAcct.Website = cAcct[0].Website;
                                        if (mAcct.Rating == null)  mAcct.Rating = cAcct[0].Rating;
                                        if (mAcct.Phone == null)  mAcct.Phone = cAcct[0].Phone; 
                                        if (mAcct.Fax == null)  mAcct.Fax = cAcct[0].Fax; 
                                        if (mAcct.AccountSource == null)  mAcct.AccountSource = cAcct[0].AccountSource; 
                                        if (mAcct.ZVP_VPO_STAFF_ID__c == null)  mAcct.ZVP_VPO_STAFF_ID__c = cAcct[0].ZVP_VPO_STAFF_ID__c; 
                                        if (mAcct.ZVP_VIC_Category2__c == null)  mAcct.ZVP_VIC_Category2__c = cAcct[0].ZVP_VIC_Category2__c; 
                                        if (mAcct.ZVP_VIC_Category1__c == null)  mAcct.ZVP_VIC_Category1__c = cAcct[0].ZVP_VIC_Category1__c;                                                                                     
                        
                        merge mAcct acct;
                        this.accountId =    mAcct.id;   }
           else         // No Other Account with External ID  
              update acct;      
                    }           
          else          // External ID Has No Value  
              update acct;
             
                  
            }       // Account is Not Null
        }               // New VO Object Eixsts
    }           // End of Class

    /**
     * @description This method attempts to find a ClientWrapper class from our
     * list of clients using the client id.
     *
     * @param   clientId    The ID of the client to find.
     *
     * @return  The client wrapper object matching the specified ID or null if no
     *                  client was found with the specified ID.
     */
    public ClientWrapper findClient (Integer uniqueId) {
        for (ClientWrapper wrapper : this.clients) {
            if (wrapper.getUniqueId () == uniqueId) {
                return wrapper;
            }
        }

        return null;
    }

    /**
     * @description This method is called when the user presses the "Cancel"
     * button on the SelectClient Visualforce page.
     *
     * @return  The page to redirect to.
     */
    public PageReference cancel () {
        return new PageReference ('/' + this.accountId);
    }

        /**
         * @description This methods simply sets the flag that causes the message
         * dialog to be displayed.
         *
         * @return  The page to redirect to (always null).
         */
    public PageReference showMessageDialog () {
        this.showMessageDialog = true;

        return null;
    }

        /**
         * @description This methods simply sets the flag that causes the message
         * dialog to be hidden.
         *
         * @return  The page to redirect to.  This will force a redirect back to
         *                  the account page with the account that was selected when this
         *                  controller extension was instantiated.
         */
         public PageReference dismissMessageDialog () {
        this.showMessageDialog = false;
        return new PageReference ('/' + this.accountId);
    }
   
    
}