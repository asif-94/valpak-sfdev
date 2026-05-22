/**
 * Created by akantipu on 11/16/2019.
 */
global  without sharing class FranchiseBillingTransition {

    //----------------------------------------------------------------------------------------------//
        @AuraEnabled
        global static List<Account> getAccountList() {
            List<Account> lstAcct = [SELECT Id, AccountNumber, Name
                                    FROM Account
                                    where type = 'Franchise'
                                        and ( NOT Name Like '%Inactive%' )
                                    order by Name];
                for ( Account a: lstAcct ) 
                    a.Name = a.Name.replace('Valpak of', '');
                return lstAcct;
                
        }
    //----------------------------------------------------------------------------------------------//
        @AuraEnabled
        global static FranchiseBillingTransitionData getFranchiseData(Id franchiseid,
                                                        String selectedTab,
                                                        String selectedItem) {
            FranchiseBillingTransitionData data = new FranchiseBillingTransitionData();
            data.franchiseId = franchiseid;
            data.franAccount =  [SELECT Id, AccountNumber, Name
                        FROM Account
                        where id = :franchiseid];
            return data;
        }
    //----------------------------------------------------------------------------------------------//
        @AuraEnabled
        global static ID updateContactsData(Id franchiseid, String selectedTab,
                                                              String selectedItem,
                                                                 List<List<String>> contactsData) {
            system.debug('franchiseid:' + franchiseid);
            system.debug('selectedTab:' + selectedTab);
            system.debug('selectedItem:' + selectedItem);
            system.debug('contactsData :' + contactsData);
    
            ID jobID;
    
            List<contactInfo> lstcline = new List<contactInfo>();
    
    
            Account franAccount = [
                    SELECT Id, AccountNumber, Name
                    FROM Account
                    where id = :franchiseid
            ];
    
            Integer line_index = -1;
            for (List<String> line : contactsData) {
                line_index++;
                system.debug('Line:' + line_index + '->' + line);
    
                // Check Header Line and Raise If any Invalid Column 
                if (line_index == 0) {
    //                system.debug(line[0]);
    //                system.debug(line[1]);
    //                system.debug(line[2]);
                    if (!line[0].toUpperCase().contains('FRANCHISE_ID') ||
                            !line[1].toUpperCase().contains('CLIENT_ID') ||
                            !line[2].toUpperCase().contains('ACCT_EXT_ID'))
                        throw new AuraHandledException('Invalid Header Line, Check Input File Header. ' + line);
    
    
                    continue;       // No Process For Header Line After This
                }   // Header Line
    
                // Compare Franchise and Validate
                if (line[0] != franAccount.AccountNumber)
                    throw new AuraHandledException('The Franchise Chosen does not match the Franchise in File. Line#: ' + line_index + 'Data:' + line);
    
                contactInfo cline = new contactInfo();
                cline.FRANCHISE_ID = line[0];
                cline.CLIENT_ID = line[1];
                cline.ACCT_EXT_ID = line[2].trim();
                //cline.ACCT_EXT_ID = ('00000' + line[2].trim()).right(10);		// make 10 Digit format
                cline.BUSINESS_NAME = Util.cleanupString(line[3]);
                cline.SALUTATION = Util.cleanupString(line[4]);
                cline.CON_FIRST_NAME = Util.cleanupString(line[5]);
                cline.CON_LAST_NAME = Util.cleanupString(line[6]);
                cline.BILLING_STREET = Util.cleanupString(line[7]);
                cline.CITY = Util.cleanupString(line[8]);
                cline.STATE_PROVINCE = Util.cleanupString(line[9]);
                cline.POSTAL_CODE = Util.cleanupString(line[10]);
                cline.COUNTRY = Util.cleanupString(line[11]);
                cline.EMAIL_ADDRESS = Util.cleanupString(line[12]);
                cline.PHONE = Util.cleanupString(line[13]);
                cline.INVOICE_DELIVERY_METHOD = Util.cleanupString(line[14]);
                lstcline.add(cline);
    
                if ( lstcline.size() >= 100){  FranchiseBillingTransition_loadCont_q LoadContactInfo  = new FranchiseBillingTransition_loadCont_q( franchiseid,  selectedTab, selectedItem, lstcline); jobID = System.enqueueJob(LoadContactInfo); lstcline.clear();
    
                }
    
            }   // All CLines
            if ( lstcline.size() >= 0) {
                FranchiseBillingTransition_loadCont_q LoadContactInfo = new FranchiseBillingTransition_loadCont_q(franchiseid, selectedTab,
                        selectedItem, lstcline);
                jobID = System.enqueueJob(LoadContactInfo);
            }
            return jobID;
    
        }
    // Now Process Contact Info
       public static void loadConts_Now(Id franchiseid, String selectedTab,
                                        String selectedItem,
                                                 List<FranchiseBillingTransition.contactInfo> lstcline){
    
            system.debug('lstcline:' + lstcline);
    
             // Find All Existing Accounts for the External IDs
            List<Account> lstUpdateAccounts = new List<Account>();
            List<Contact> lstNewContacts   = New List<Contact> ();
            List<Contact> lstUpdateContacts   = New List<Contact> ();
           Set<String> extIds = new Set<String>();
           String emailbody = '';
    
           for ( FranchiseBillingTransition.contactInfo cl: lstcline){
               extIds.add(cl.ACCT_EXT_ID);
           }
    
            List<Account> lstClients = [select Id, Name,OwnerId, ZVP_External_ID__c , BillingStreet, BillingCity, BillingState,
                                        BillingPostalCode, BillingCountry,
                                        ShippingStreet, ShippingCity, ShippingState, ShippingPostalCode, ShippingCountry,
                                        ZVP_Invoice_Delivery_Method__c, Description,
                                        (    select Id, Name, FirstName, LastName, Email, Salutation, Phone, Fax, ZVP_Billing_Contact__c,
                                        MailingStreet,  MailingCity, MailingState, MailingCountry, MailingPostalCode, AccountId,ZVP_Marketing_Automation_Opt_Out__c
                                            from Contacts )
                                from Account where ZVP_External_Id__c in :extIds ];
           // Set<id> ActIds = cpq_utils.getIdSetFromList(lstClients, 'Id');
            Map<String, SObject> clientsByExtId =  CPQ_Utils.getMapByProp(lstClients, 'ZVP_External_Id__c');
            
    /*
            List<Contact> lstContacts = [ select Id, Name, FirstName, LastName, Email, Salutation, Phone, Fax, ZVP_Billing_Contact__c,
                                        MailingStreet,  MailingCity, MailingState, MailingCountry, MailingPostalCode, AccountId,ZVP_Marketing_Automation_Opt_Out__c
            from Contact where Account.ZVP_External_ID__c in :extIds ];
            Map<String, List<Contact>> contactByAcctId = (Map<String, List<Contact>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstContacts, 'AccountId');
    
     */
            // Process Each Contact from File and Update Account and Update Contact or Insert Contact
            for ( contactInfo cline : lstcline )  {
    
                Account a = (Account) clientsByExtId.get(cline.ACCT_EXT_ID) ;
                
                 if ( a == null ) { emailbody = emailbody + 'Account Not Found For External Id:' + cline.ACCT_EXT_ID + '\n' ; continue;
                 } 		// If Not One Account Send Error
    
               // Account level VPO Address->SF Billing, SF Billing->SF Shipping, SF Shipping -> Desc
                if ( a.ShippingStreet != null && Util.upperCase(a.ShippingStreet) != Util.upperCase(a.BillingStreet) && Util.upperCase(a.BillingStreet) != Util.upperCase(cline.BILLING_STREET)) {
                 a.Description += '\n'+ 'Prev Ship Address:' + a.ShippingStreet + ',' + a.ShippingCity + ',' + a.ShippingState + ',' + a.ShippingPostalCode + ',' + a.ShippingCountry;
                }
    
                if ( Util.upperCase(a.BillingStreet) != Util.upperCase(cline.BILLING_STREET)) {
                    a.ShippingStreet = a.BillingStreet;
                    a.ShippingCity = a.BillingCity;
                    a.ShippingState = a.BillingState;
                    a.ShippingPostalCode = a.BillingPostalCode;
                    a.ShippingCountry = a.BillingCountry;
    
                    a.BillingStreet = cline.BILLING_STREET;
                    a.BillingCity = cline.CITY;
                    a.BillingState = cline.STATE_PROVINCE;
                    a.BillingPostalCode = cline.POSTAL_CODE;
                    a.BillingCountry = cline.COUNTRY;
    
                }
               // a.ZVP_Invoice_Delivery_Method__c = cline.INVOICE_DELIVERY_METHOD; // Account Control Has Correct Value
    
                Boolean contact_Found = false;
    
                if (  util.isBlank(cline.CON_LAST_NAME )  ) cline.CON_LAST_NAME = cline.CON_FIRST_NAME;
                if ( util.isBlank(cline.CON_LAST_NAME ))
                    cline.CON_LAST_NAME = 'Unknown';
    
                 //List<Contact> conts = New  List<Contact>();
                 //conts = contactByAcctId.get(a.id);
                // If No Contacts for this Account then Create a new Conact as Billing COntact
                if ( a.contacts.size() == 0 ){
                    lstNewContacts.add( new Contact(FirstName = cline.CON_FIRST_NAME,
                            LastName = cline.CON_LAST_NAME,
                            Email = cline.email_address,
                            MailingStreet = cline.BILLING_STREET,
                            MailingCity = cline.CITY,
                            MailingState = cline.STATE_PROVINCE,
                            MailingPostalCode = cline.POSTAL_CODE,
                            MailingCountry = cline.COUNTRY,
                            Phone = cline.Phone,
                            ZVP_Billing_Contact__c = true,
                            AccountId = a.id,
                            OwnerId  = a.OwnerId,
                            ZVP_External_ID__c = '1' + cline.acct_ext_id)) ;
                    contact_Found = true;
                }
                if ( a.contacts.size() > 0) {
                for (Contact c: a.contacts) {
                    // Contact Email Blank and Name Match -> Populate Email and Billing Contact Flag
                    if (   Util.upperCase(c.firstname) == Util.upperCase(cline.CON_FIRST_NAME) &&
                            Util.upperCase(c.lastname) == Util.upperCase(cline.CON_LAST_NAME)   &&
                            c.email == null  ){ c.email = cline.email_address; c.ZVP_Billing_Contact__c = true; contact_Found = true;
                        lstUpdateContacts.add(c);
                    }
                        // Email Match -> Make as Billing
                    else if ( c.email <> null && Util.upperCase(c.email) == Util.upperCase(cline.email_address)  ){
                        c.ZVP_Billing_Contact__c = true;
                        contact_Found = true;
                        lstUpdateContacts.add(c);
                    } else if ( Util.upperCase(c.email) == Util.upperCase(cline.email_address) && Util.upperCase(c.firstname) == Util.upperCase(cline.CON_FIRST_NAME) && Util.upperCase(c.lastname) == Util.upperCase(cline.CON_LAST_NAME) ){
                        c.ZVP_Billing_Contact__c = true; contact_Found = true; lstUpdateContacts.add(c);
                    }
                        /*
                        //  Email and Name Both Not Matched -> Create New Contact as Billing
                    else if ( Util.upperCase(c.email) != Util.upperCase(cline.email_address) &&
                            Util.upperCase(c.firstname) != Util.upperCase(cline.CON_FIRST_NAME) &&
                                    Util.upperCase(c.lastname) != Util.upperCase(cline.CON_LAST_NAME) ){
    
                         // Create a New Contact and Make as Billing Contact
                        lstNewContacts.add( new Contact(FirstName = cline.CON_FIRST_NAME,
                                LastName = cline.CON_LAST_NAME,
                                Email = cline.email_address,
                                MailingStreet = cline.BILLING_STREET,
                                MailingCity = cline.CITY,
                                MailingState = cline.STATE_PROVINCE,
                                MailingPostalCode = cline.POSTAL_CODE,
                                MailingCountry = cline.COUNTRY,
                                Phone = cline.Phone,
                                ZVP_Billing_Contact__c = true,
                                AccountId = a.id)) ;
                        contact_Found = true;
    
                    }
    
                         */
                    
                    }  // All Contacts
    
                }		// Contacts 
    
                // No Contact Found to Match the Info or No Contacts at All Then Insert New Contact w/o Pardot Optout
                if ( contact_Found == false ) {
                lstNewContacts.add( new Contact(FirstName = cline.CON_FIRST_NAME,
                                        LastName = cline.CON_LAST_NAME,
                                        Email = cline.email_address,
                                        MailingStreet = cline.BILLING_STREET,
                                        MailingCity = cline.CITY,
                                        MailingState = cline.STATE_PROVINCE,
                                        MailingPostalCode = cline.POSTAL_CODE,
                                        MailingCountry = cline.COUNTRY,
                                        Phone = cline.Phone,
                                        ZVP_Billing_Contact__c = true,
                                        ZVP_Marketing_Automation_Opt_Out__c   = true,
                                        AccountId = a.id,
                                        OwnerId = a.OwnerId)) ;
    
                }       // New Contact
    
                lstUpdateAccounts.add(a);
             }  // For All File Lines
            system.debug('lstUpdateAccounts:' + lstUpdateAccounts);
            system.debug('lstUpdateContacts:' + lstUpdateContacts);
            system.debug('lstNewContacts:' + lstNewContacts);
            try{
                if ( lstUpdateAccounts.size() > 0)
                    Database.SaveResult[] resultsUpdAct = database.update(lstUpdateAccounts, false);
                    //update lstUpdateAccounts;
                if ( lstUpdateContacts.size() > 0)
                    Database.SaveResult[] resultsUpdCont = database.update(lstUpdateContacts,false);
                if ( lstNewContacts.size() > 0)
                    Database.SaveResult[] resultsInsCon = database.Insert( lstNewContacts,false);
            }
            catch (Exception e){ throw new AuraHandledException( Util.getFranbyId(franchiseid).Name + ' -The Contacts Update/Insert Failed: ' + e.getMessage() );
            }
    
            if ( emailbody == '' )
                emailbody = Util.getFranbyId(franchiseid).Name +  ' - Contacts Update/Insert Process Completed.';
    
            if ( emailbody <> '' ){
                Util.sendMail(UserInfo.getUserEmail(), Util.getFranbyId(franchiseid).Name + ' - Contacts Update/Insert Status', emailbody );
            }
            return ;
        }
    //----------------------------------------------------------------------------------------------//
        @AuraEnabled
        global static void loadfuturePayCredits(Id franchiseid, String selectedTab,
                                                String selectedItem,
                                                List<List<String>> datafuturepay) {
        system.debug('franchiseid:' + franchiseid);
        system.debug('selectedTab:' + selectedTab);
        system.debug('selectedItem:' + selectedItem);
        system.debug('datafuturepay :' + datafuturepay);
    
        Set<String> AcctExtIds = new Set<String>();
    
        Account franAccount = [
                    SELECT Id, AccountNumber, Name, ZVP_Account_Control__c
                    FROM Account
                    where id = :franchiseid
            ];
    
        List<blng__CreditNote__c > lstCreditNotes = new List<blng__CreditNote__c >();
        Integer line_index = -1;
            for (List<String> line : datafuturepay) {
                line_index++;
                system.debug('Line:' + line_index + '->' + line);
    
                // Check Header Line and Raise If any Invalid Column
                if (line_index == 0) {
                    system.debug(line[0]);
                    system.debug(line[1]);
                    system.debug(line[2]);
                    if (!line[0].toUpperCase().contains('FRANCHISE_ID') ||
                            !line[1].toUpperCase().contains('CLIENT_ID') ||
                            !line[2].toUpperCase().contains('ACCT_EXT_ID') ||
                            !line[3].toUpperCase().contains('ACCOUNT_NAME')||
                            !line[4].toUpperCase().contains('INVOICE_NO')||
                            !line[5].toUpperCase().contains('INVOICE_DATE')||
                            !line[7].toUpperCase().contains('BALANCE') ||
                            !line[8].toUpperCase().contains('PAY_ADJ')
                            )
                        throw new AuraHandledException('Invalid Header Line, Check Input File Header. ' + line);
    
    
                    continue;       // No Process For Header Line After This
                }   // Header Line
    
                // Compare Franchise and Validate
                if (line[0] != franAccount.AccountNumber) throw new AuraHandledException('The Franchise Chosen does not match the Franchise in File. Line#: ' + line_index + 'Data:' + line);
    
                    AcctExtIds.add(Util.cleanupString(line[2]));
    
                    
            }
            List<Account> lstClients = [select Id, Name, OwnerId, ZVP_External_Id__c, ZVP_Franchise__r.ZVP_Quote_Price_Book__c, ZVP_Legacy_Acct_ID__c
                                    from Account
                                        where ZVP_External_Id__c in :AcctExtIds or
                                        ZVP_Legacy_Acct_ID__c in :AcctExtIds ];
            //Map<String, List<Account>> clientsByExtId = (Map<String, List<Account>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstClients, 'ZVP_External_Id__c');
            //if ( clientsByExtId == null)
            //clientsByExtId = (Map<String, List<Account>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstClients, 'ZVP_Legacy_Acct_ID__c');
            Map<String, Account> clientsByExtId = new Map<String, Account>();
            for ( Account a: lstClients ){
                if ( a.ZVP_External_Id__c <> null)
                    clientsByExtId.put(a.ZVP_External_Id__c, a);
                if ( a.ZVP_Legacy_Acct_ID__c <> null) clientsByExtId.put(a.ZVP_Legacy_Acct_ID__c, a);
            }

            line_index = -1;
            for (List<String> line : datafuturepay) {
                line_index++;
    
                if (line_index == 0) Continue;      //Skip Header 
                
                // Create Credit Note 
                blng__CreditNote__c  cn = new blng__CreditNote__c ();
                Account acct = clientsByExtId.get(Util.cleanupString(line[2]));
                if ( acct <> null ){ 
                    cn.blng__Account__c = acct.id;
                }
                
                else {
                    throw new AuraHandledException('Client Account Not Found: ' + Util.cleanupString(line[2]) );
                }
                cn.ZVP_Credit_Adjustment_Type__c = 'Go-Live Balance Reduction';
                //cn.blng__CreditNoteDate__c = Util.string_to_Date(line[5]); //date.today();
                cn.blng__CreditNoteDate__c = date.today();
                cn.ZVP_Amount__c = Decimal.valueOf( Util.cleanupString(line[8]).replace('$','').replace(',','') );  // Pay adjustment
                cn.blng__Notes__c = Util.cleanupString(line[9]); //'VPO Payment:' + Util.cleanupString(line[3] );
                lstCreditNotes.add(cn);
    
            }
            system.debug('lstCreditNotes:' + lstCreditNotes);
            try{
                if ( lstCreditNotes.size() > 0 )
                    insert lstCreditNotes;
            }
            catch (Exception e){
                system.debug(e.getMessage());
                throw new AuraHandledException('The New Credit Notes Creation Failed: ' + e.getMessage() );
            }
    
        }
    
    //----------------------------------------------------------------------------------------------//
    @AuraEnabled
        global static Void load_userstaff_def_comm(Id franchiseid, String selectedTab,
                String selectedItem,
                List<List<String>> defCommLines) {
            system.debug('franchiseid:' + franchiseid );
            system.debug('selectedTab:' + selectedTab );
            system.debug('selectedItem:' + selectedItem );
            system.debug('defCommLines:' + defCommLines );
    
            Account franAccount =  [SELECT Id, AccountNumber, Name, ZVP_Account_Control__c
            FROM Account
            where id = :franchiseid];

            list<ZVP_UserStaff__c> franUsers = new list<ZVP_UserStaff__c>([SELECT Id, Name, ZVP_User__c
                                                                from ZVP_UserStaff__c 
                                                                where ZVP_Account__c = :franchiseId
                                                                and ZVP_Active__c = true]);
            map<String, ZVP_UserStaff__c> userstaffNameMap = new map<String, ZVP_UserStaff__c>();  
            for(ZVP_UserStaff__c us : franUsers){
                userstaffNameMap.put(us.Name, us);
            }                                                  
    
            Integer line_index = -1;
            for ( List<String> line: defCommLines  ) {
                line_index++;
                system.debug('Line:' + line_index + '->' + line);
    
     
                // Check Header Line and Raise If any Invalid Column
                if (line_index == 0) {
                    if (!line[0].toUpperCase().contains('STAFF_ID') ||
                            !line[1].toUpperCase().contains('PLAN_GROUP') ||
                            !line[2].toUpperCase().contains('COMMISSION_PERCENTAGE') )  throw new AuraHandledException('Invalid Header Line, Check Input File Header. ' + line);
    
                    continue;       // No Process For Header Line After This
                }   // Header Line
    
                // Compare Franchise and Validate
                if (line[0].left(4) != franAccount.AccountNumber)  throw new AuraHandledException('The Franchise Chosen does not match the Franchise in File. Line#: ' + line_index + 'Data:' + line);
    
            }
    /* //old code for updating userstaff level plans. now insert only overrides
            List<ZVP_Commission_Component__c> ccs_Upd = new List<ZVP_Commission_Component__c>();
            Map<String, ZVP_Commission_Component__c> mapcc = new Map<String, ZVP_Commission_Component__c>();
            for ( ZVP_Commission_Component__c cc: [select Id, Name, ZVP_User_Staff__r.Name, ZVP_Commission_Group__c, 
                    ZVP_Commission_Percentage__c, ZVP_Start_Date__c, ZVP_End_Date__c 
                from ZVP_Commission_Component__c
                    where ZVP_User_Staff__c <> null 
                    and ZVP_User_Staff__r.ZVP_Account__c = :franchiseid
                    and ZVP_Plan_Type__c = 'Flat Sale'
                    and ZVP_Effective_End_Date__c >= 2199-12-31 
                    order by ZVP_Plan_Type__c , ZVP_Commission_Group__c, ZVP_Plan_Version__c ]){
                        String key = cc.ZVP_User_Staff__r.Name + cc.ZVP_Commission_Group__c;
                        mapcc.put(key, cc);
                    }   // For all CC
    */
                List<ZVP_Commission_Component__c> ccs_Ins = new List<ZVP_Commission_Component__c>();
                line_index = -1;
                for ( List<String> line: defCommLines  ) {
                    line_index++;
                    system.debug('Line:' + line_index + '->' + line);
                    if (line_index == 0) continue;
                  /*   //old update code
                  String key = Util.cleanupString(line[0] ) + Util.cleanupString(line[1] );
                    ZVP_Commission_Component__c ccupd = mapcc.get(key);
                    if (ccupd == null) {
                        throw new AuraHandledException('The Staff/Comm Group record Not Found for Flat Sale: ' + line_index + 'Data:' + line);
                    }
                    ccupd.ZVP_Commission_Percentage__c = Decimal.valueOf( Util.cleanupString(line[2]).replace('$','').replace(',','') );
                    ccs_Upd.add(ccupd);
                    */
                    if(userstaffNameMap.containsKey(Util.cleanupString(line[0] ))){

                        ZVP_Commission_Component__c newOverride = new ZVP_Commission_Component__c();
                        newOverride.ZVP_Commission_Percentage__c = Decimal.valueOf( Util.cleanupString(line[2]).replace('$','').replace(',','') );
                        newOverride.ZVP_Start_Date__c = date.today(); newOverride.ZVP_Plan_Type__c = 'Flat Sale';
                        newOverride.ZVP_Account_Control__c = franAccount.ZVP_Account_Control__c; newOverride.ZVP_Active__c = true;
                        newOverride.ZVP_Commission_Group__c = Util.cleanupString(line[1]);
                        newOverride.ZVP_User_Staff__c = userstaffNameMap.get(Util.cleanupString(line[0] )).Id;
                        newOverride.ZVP_User__c = userstaffNameMap.get(Util.cleanupString(line[0] )).ZVP_User__c;
                        ccs_Ins.add(newOverride);
                    } else{
                        throw new AuraHandledException('Userstaff Not Found: ' + line_index + 'Data:' + line);
                    }

                }
                try {
                  /* //old update code
                    if ( ccs_Upd.size() > 0)
                        Update ccs_Upd;
                        */
                    if(ccs_Ins.size()>0){ insert ccs_Ins;
                    }
                } catch (Exception e){ throw new AuraHandledException(e.getMessage());
                }
                
                }       // Load Staff Def Comm
    
    //----------------------------------------------------------------------------------------------//
        @AuraEnabled
        global static ID loadpast_arbalance(Id franchiseid, String selectedTab,
                String selectedItem,
                List<List<String>> arbalanceLines) {
            system.debug('franchiseid:' + franchiseid );
            system.debug('selectedTab:' + selectedTab );
            system.debug('selectedItem:' + selectedItem );
            system.debug('arbalance :' + arbalanceLines );
    
            ID jobID;
            Set<String> extIds = new Set<String>();
            Set<String> extStfIds = new Set<String>();
            Set<String> extInvIds = new Set<String>();
    
            Account franAccount =  [SELECT Id, AccountNumber, Name
            FROM Account
            where id = :franchiseid];
    
            List<arbalanceInfo> lstbline = new List<arbalanceInfo>();
            List<arbalanceInfo> lstbline_process = new List<arbalanceInfo>();
            Set<String> invs = new Set<String>();
    
            Integer line_index = -1;
            for ( List<String> line: arbalanceLines  ) {
                line_index++;
                system.debug('Line:' + line_index + '->' + line);
    
                // Check Header Line and Raise If any Invalid Column
                if (line_index == 0) {
                    if (!line[0].toUpperCase().contains('FRANCHISE_ID') ||
                            !line[1].toUpperCase().contains('CLIENT_ID') ||
                            !line[2].toUpperCase().contains('ACCT_EXT_ID')  ||
                            !line[3].toUpperCase().contains('DUE_DATE') ||
                            !line[13].toUpperCase().contains('COMMISSION_DUE'))
                        throw new AuraHandledException('Invalid Header Line, Check Input File Header. ' + line);
    
                    continue;       // No Process For Header Line After This
                }   // Header Line
    
                // Compare Franchise and Validate
                if (line[0] != franAccount.AccountNumber)
                    throw new AuraHandledException('The Franchise Chosen does not match the Franchise in File. Line#: ' + line_index + 'Data:' + line);
    
                Try {
                    arbalanceInfo bline = new arbalanceInfo();
                    bline.FRANCHISE_ID = line[0].trim();
                    bline.CLIENT_ID = line[1];
                    bline.AcctExtID = line[2].trim();		// make 10 Digit format
                    bline.DUE_DATE = Util.string_to_Date(line[3]);      // String to Date Convert
                    bline.BALANCE = Decimal.valueOf( Util.cleanupString(line[4]).replace('$','').replace(',','') );
                    bline.INVOICE_NO =  bline.FRANCHISE_ID + '-' + Util.cleanupString(line[5] );
                    bline.INVOICE_COMMENT = Util.cleanupString(line[6] );
                    bline.STAFF_ID = Util.cleanupString(line[7] );
                    bline.RESP_PCT = Decimal.valueOf( Util.cleanupString(line[8]).replace('$','').replace(',','') );
                    bline.OVERRIDE_RATE = Decimal.valueOf( Util.cleanupString(line[9]).replace('$','').replace(',','') );
                    bline.INVOICE_DATE = Util.string_to_Date(line[10]);
                    bline.BUSINESS_NAME = Util.cleanupString(line[11] );
                    bline.STAFF_NAME = Util.cleanupString(line[12] );
                    bline.COMMISSION_DUE = Decimal.valueOf( Util.cleanupString(line[13]).replace('$','').replace(',','') );
    
                    lstbline.add(bline); 
    
                    extIds.add(bline.AcctExtID);
                    extInvIds.add( bline.INVOICE_NO);
                    extStfIds.add(bline.STAFF_ID);
    
                }
                catch (Exception e) { throw new AuraHandledException('File Data Parsing Failed: ' + line_index + 'Data:' + line + e.getmessage());
                }
    
                }       // EOF
                // Validate Account and Staff and Raise Error and Stop
      // Collect Accounts/Staff Info
            List<Account> lstClients = [select Id, Name, OwnerId, ZVP_External_Id__c, ZVP_Legacy_Acct_ID__c,
                        ZVP_Franchise__r.ZVP_Quote_Price_Book__c
                            from Account
                                where ZVP_External_Id__c in :extIds or
                                ZVP_Legacy_Acct_ID__c in :extIds ];
    
            Set<id> ActIds = cpq_utils.getIdSetFromList(lstClients, 'Id');
    
    
            List<ZVP_UserStaff__c> lstStf = [select Id, Name 
                from ZVP_UserStaff__c 
                where Name in :extStfIds
                and IsDeleted = false 
                and ZVP_User_is_Active__c = true ];
                for ( arbalanceInfo bline : lstbline ){
                }
    
                //Map<String, List<Account>> clientsByExtId = (Map<String, List<Account>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstClients, 'ZVP_External_Id__c');
                //if ( clientsByExtId.size() == 0)
                 //   clientsByExtId = (Map<String, List<Account>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstClients, 'ZVP_Legacy_Acct_ID__c');
                Map<String, Account> clientsByExtId = new Map<String, Account>();
                for ( Account a: lstClients ){
                    if ( a.ZVP_External_Id__c <> null)
                        clientsByExtId.put(a.ZVP_External_Id__c, a);
                    if ( a.ZVP_Legacy_Acct_ID__c <> null) clientsByExtId.put(a.ZVP_Legacy_Acct_ID__c, a);
                }
                Map<String, List<ZVP_UserStaff__c>> stfByExtId = (Map<String, List<ZVP_UserStaff__c>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstStf, 'Name');
    
                Map<String, SObject> extingQts = (Map<String, SObject>) CPQ_Utils.getMapByProp( [Select Id, Name , ZVP_External_Id__c
                    from SBQQ__Quote__c where ZVP_External_Id__c IN :extInvIds], 'ZVP_External_Id__c');
                system.debug('extingQts:' + extingQts);

            for ( arbalanceInfo bline : lstbline ){
    
                if ( extingQts.size() > 0 && extingQts.get(bline.invoice_no) != null) continue;       // already QT Exists

                Account acct =  clientsByExtId.get(bline.AcctExtID) ;
    
                if ( acct == null ){  throw new AuraHandledException('Client Account Not Found : ' +   bline.AcctExtID + ' Inv:' + bline.INVOICE_NO );
                }
    
                List<ZVP_UserStaff__c> stfs =  stfByExtId.get(bline.STAFF_ID) ;
    
                //if ( stfs == null || stfs.size() != 1 ){
                //    throw new AuraHandledException('User Staff Not Found: ' +   bline.STAFF_ID + ' Inv:' + bline.INVOICE_NO );
                // }
                lstbline_process.add(bline);
            }
    
            if ( lstbline_process == null ) return null;
            
            List<arbalanceInfo> lstblineBatch = new List<arbalanceInfo>();

            for ( arbalanceInfo bline : lstbline_process ){
                    // Process 50 Inv Lines in a Single Queue and Rest Process at the End
                    if ( invs.contains(bline.INVOICE_NO)){ lstblineBatch.add(bline);    Continue;      
                    }
                    else {
                        if ( invs.size()>= 50){     // 50 Invoices
                            FranchiseBillingTransition_loadarbal_q LoadARBalance  = new FranchiseBillingTransition_loadarbal_q( franchiseid,  selectedTab, selectedItem, lstblineBatch);
                            jobID = System.enqueueJob(LoadARBalance); lstblineBatch.clear(); invs.clear();
                        }
                        invs.add(bline.invoice_No);
                        lstblineBatch.add(bline);        // Add New Line to List
                    }
                }
            if (lstbline.size() > 0){       // Rest of the Records
                FranchiseBillingTransition_loadarbal_q LoadARBalance  = new FranchiseBillingTransition_loadarbal_q( franchiseid,  selectedTab,
                        selectedItem, lstblineBatch);
                jobID = System.enqueueJob(LoadARBalance);
            }
    
            return jobID;
    
            }       // Load Balance
    //----------------------------------------------------------------------------------------------//
        @AuraEnabled
        global static String process_apex_step(Id franchiseid, String selectedTab,
                                                String selectedItem, Date dateParam1,
                                                Date dateParam2,
                                                Boolean booleanParam) {
            system.debug('franchiseid:' + franchiseid);
            system.debug('selectedTab:' + selectedTab);
            system.debug('selectedItem:' + selectedItem);
            system.debug('dateParam1:' + dateParam1);
            system.debug('dateParam2:' + dateParam2);
            system.debug('booleanParam:' + booleanParam);
            String return_message = '';                                        
            String emailbody = '';
            Account franAccount =  [SELECT Id, AccountNumber, Name
            FROM Account
            where id = :franchiseid];
            system.debug('franAccount:' + franAccount);
            switch on selectedItem {
                when 'AccountControlBillingFlag' {
                    perform_AccountControlBillingFlag( franchiseid);
    
                }
                when 'AssignBillingContact' {
    
                    //perform_AssignBillingContact(franchiseid);
                    Database.executeBatch(new FranchiseBillingTransition_BillToCont_b(franchiseid, selectedTab, selectedItem), 50);
                
                }  
                when 'AccountCopyInvoiceFlags' {
    
    
                    Database.executeBatch(new FranchiseBillingTransition_InvFlags_b(franchiseid, selectedTab, selectedItem), 40);
    
                }    
    
                when 'SetUserStaffCommissionPlan' {
    
                    Database.executeBatch(new FranchiseBillingTransition_UserStfComm_b(franchiseid, selectedTab, selectedItem), 1);
    
                }       // SetUserStaffCommissionPlan
    
    
    
                when 'ApproveQuotes' {
                    // Change the Frequency so to Calculate Qt
                    List<SBQQ__Quote__c> lstQt = [ SELECT  Id, Name from SBQQ__Quote__c where
                                                                SBQQ__Account__r.ZVP_Franchise__c = :franchiseid
                                                                and SBQQ__Status__c <> 'Accepted'
                                                                and SBQQ__Status__c <> 'Approved'
                                                                and ZVP_External_Id__c <> null
                                                                and id in ( Select  SBQQ__Quote__c from SBQQ__QuoteLine__c where SBQQ__ProductCode__c = 'Go_Live_Balance_Forward' ) 
                                                    Limit 50];
                    if (lstQt.size() == 0 ) throw new AuraHandledException('No Quotes Found to Approve.');
    
                    for ( SBQQ__Quote__c q: lstQt){
                        q.SBQQ__Status__c = 'Approved';
                        q.ZVP_Frequency__c = 1;
                    }
    
                    return_message = 'Records Updated:' + lstqt.size();
    
                    try{
                        update lstqt ;
                    }
                    catch (Exception e) { throw new AuraHandledException('Approve Quotes Failed: ' + e.getmessage());
                    }
    
                }
                when 'AcceptQuotes' {
    
                    Database.executeBatch(new FranchiseBillingTransition_QTAccept_b(franchiseid, selectedTab, selectedItem), 1);
    
                }       // Accept Qts
    
                when 'ActivateOrders' {
    
                    List<Order > lstord = [ select Id, OrderNumber, Status, Account.ZVP_Franchise__c
                                        from Order where Account.ZVP_Franchise__c = :franchiseid
                                            and Status = 'Draft'
                                            and SBQQ__Quote__r.ZVP_External_Id__c <> null
                                            Limit 50];
                    if (lstord.size() == 0 ) throw new AuraHandledException('No Orders Found to Activate.');
    
                    for ( Order o: lstord){  o.Status = 'Activated';
    
                    }
    
                    return_message = 'Records Updated:' + lstord.size();
                    try{ update lstord ;
                    }
                    catch (Exception e) {  throw new AuraHandledException('Activating Orders Failed: ' + e.getmessage());
                    }
    
                }
    
                when 'CreateInvoices' {
                    Database.executeBatch(new FranchiseBillingTransition_CreateInv_b(franchiseid, selectedTab, selectedItem), 1);
                }
                    
    
                when 'UpdateInvoice' {
                    // Update the Invoice Due Date and Info
    
                    List<blng__InvoiceLine__c> lstInvLines = [ Select Id, Name, blng__Invoice__c,  blng__Invoice__r.Name,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c , blng__OrderProduct__r.ServiceDate  ,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Internal_Notes__c
                            from blng__InvoiceLine__c
                    where blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c <> null
                                and blng__OrderProduct__r.Order.Account.ZVP_Franchise__c = :franchiseid];
    
                    Set<Id> invIds = CPQ_Utils.getIdSetFromList(lstInvLines,'blng__Invoice__c');
                    List<blng__Invoice__c> lstInv = [Select Id, blng__DueDate__c, ZVP_Invoice_Comment__c, ZVP_Invoice_Delivery_Method__c,
                                blng__InvoiceStatus__c, blng__Account__r.ZVP_Franchise__c,
                                    ( select Id, Name, blng__Invoice__c,  blng__Invoice__r.Name,
                                            blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c ,
                                            blng__OrderProduct__r.ServiceDate  ,
                                            blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Internal_Notes__c
                                            from blng__InvoiceInvoiceLines__r )
                                from blng__Invoice__c where Id IN :invIds
                                        and blng__InvoiceStatus__c = 'Draft'];
    
                    for ( blng__Invoice__c i:lstInv) {
    
                        for ( blng__InvoiceLine__c il: i.blng__InvoiceInvoiceLines__r ){
                            i.blng__DueDate__c = il.blng__OrderProduct__r.ServiceDate;
                            i.ZVP_Invoice_Comment__c = il.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Internal_Notes__c;
                            i.ZVP_Invoice_Delivery_Method__c = 'Do Not Send';
                        }
    
                    }
                    return_message = 'Records Updated:' + lstInv.size();
                    try{
                        system.debug('Update Invs:' + lstInv);
                        update  lstInv;
                    }
                    catch (Exception e) { throw new AuraHandledException('Update Invoices Failed: ' + e.getmessage());
                    }
    
                }   //UpdateInvoice
    
                when 'PostInvoice' {
                    Database.executeBatch(new FranchiseBillingTransition_PostInv_b(franchiseid, selectedTab, selectedItem), 1);
    
                }
                when 'AssignStafftoQts' {
    
                    Database.executeBatch(new FranchiseBillingTransition_assignSSH(franchiseid, selectedTab, selectedItem), 1);
    
                    }
    
                when 'FutureOrderBillable' {
                    if ( dateParam1 == null){ throw new AuraHandledException('Date of Last Mailing in VPO is Required' );   
                    }
                    if ( dateParam2 == null){  throw new AuraHandledException('Cycle End Date of Cycle containing Last VPO Mail Date is Required' );   
                    }
                    
                    Database.executeBatch(new FranchiseBillingTransition_FutureOrd_b(franchiseid, selectedTab, selectedItem, dateParam1, dateParam2), 1);
    
    
                }   // FutureOrderBillable
    
            when 'PostCredit' {
                // Update all Carry forward Future Payment Credits From Drfat -> Post
                List<blng__CreditNote__c> lstCr = [ select Id, Name, blng__Account__c,  blng__CreditNoteDate__c,
                    blng__TotalAmount__c,  ZVP_Amount__c,
                    ZVP_Credit_Adjustment_Type__c,blng__Status__c,  blng__Notes__c 
                    from blng__CreditNote__c 
                    where blng__Account__r.ZVP_Franchise__c = :franchiseid
                    and ZVP_Credit_Adjustment_Type__c = 'Go-Live Balance Reduction'
                        and blng__Status__c = 'Draft'];
                for( blng__CreditNote__c cr: lstCr) { cr.blng__Status__c = 'Posted';
                } 
                return_message = 'Records Updated:' + lstCr.size();
                try{
                    if ( lstCr.size() > 0){  update lstCr;
                    }
                }
                catch (Exception e) { throw new AuraHandledException('Post Failed: ' + e.getmessage());
                }
    
    
            }

            when 'loadTaxTreatments' {
                system.debug('loadTaxTreatments');
                insertTaxTreatments(franchiseId);

            }

            when 'loadGLTreatments' {
                system.debug('loadGLTreatments');
                insertGlTreatments(franchiseid);

                    
            } 

            when 'loadBillingTreatments' {
                system.debug('loadBillingTreatments');
                insertBillTreatments(franchiseId);

            }

            when 'loadRevRecTreatments' {
                system.debug('loadRevRecTreatments');
                insertRevRecTreatments(franchiseId);

            }






            when else {
                   // Default Code
                }
            }
            return return_message;
        }
    //----------------------------------------------------------------------------------------------//
    
        global  static void perform_AccountControlBillingFlag(Id franchiseid){
            Account fran = [select id, Name, ZVP_Franchise_Using_Billing__c, ZVP_Billing_Start_Date__c from Account where id = :franchiseid];
    
            if ( fran.ZVP_Franchise_Using_Billing__c) throw new AuraHandledException('Franchise: ' + fran.Name + ' Already Set Billing Flag.');
    
            fran.ZVP_Franchise_Using_Billing__c = true;
            fran.ZVP_Billing_Start_Date__c = system.today();
            update fran;
    
        }
    //----------------------------------------------------------------------------------------------//
        global static  void loadarbal_Now(Id franchiseid, String selectedTab,
                                                    String selectedItem,
                                                    List<FranchiseBillingTransition.arbalanceInfo> arbalance) {
    
            system.debug('Now franchiseid:' + franchiseid );
            system.debug('Now selectedTab:' + selectedTab );
            system.debug('Now selectedItem:' + selectedItem );
            system.debug('Now arbalance :' + arbalance );
    
            string emailbody = '';
            List<Opportunity> opptToCreate = new List<Opportunity>();
            List<SBQQ__Quote__c> qtToCreate = new List<SBQQ__Quote__c>();
            List<SBQQ__QuoteLine__c> qtLinesToCreate = new List<SBQQ__QuoteLine__c>();
    
            Set<ID> qtIds = new Set<ID>();
            Set<String> extIds = new Set<String>();
            Set<String> extStfIds = new Set<String>();
            Set<String> extInvIds = new Set<String>();
            Set<String> errInvIds = new Set<String>();
            Set<String> InvProcessed = new Set<String>();
            // Find the Product Id
            Account franAccount =  [SELECT Id, AccountNumber, Name, ZVP_Quote_Price_Book__c, CurrencyIsoCode
                                        FROM Account where id = :franchiseid];
            Product2 headerProduct = [select Id, name, SBQQ__ChargeType__c,  SBQQ__BillingType__c, SBQQ__BillingFrequency__c
                                from Product2 where name = 'Go Live Balance Forward' limit 1];
            Id prbEntryId = [select Id  from PricebookEntry
                            where Product2Id = :headerProduct.Id
                            and Pricebook2Id = :franAccount.ZVP_Quote_Price_Book__c
                            and CurrencyIsoCode = :franAccount.CurrencyIsoCode Limit 1  ].id;
            // Collect Accounts Info
            for ( FranchiseBillingTransition.arbalanceInfo ar: arbalance){
                extIds.add(ar.AcctExtID);
                extInvIds.add( ar.INVOICE_NO);
                extStfIds.add(ar.STAFF_ID);
            }
    
    
            List<Account> lstClients = [select Id, Name, OwnerId, ZVP_External_Id__c,ZVP_Legacy_Acct_ID__c,
                ZVP_Franchise__r.ZVP_Quote_Price_Book__c
                                    from Account
                                        where ZVP_External_Id__c in :extIds
                                        or ZVP_Legacy_Acct_ID__c in :extIds ];
    
            Set<id> ActIds = cpq_utils.getIdSetFromList(lstClients, 'Id');
            Set<id> OwnerIds = cpq_utils.getIdSetFromList(lstClients, 'OwnerId');
            //Map<String, List<Account>> clientsByExtId = (Map<String, List<Account>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstClients, 'ZVP_External_Id__c');
            //if ( clientsByExtId.size() == 0)
            //clientsByExtId = (Map<String, List<Account>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstClients, 'ZVP_Legacy_Acct_ID__c');
            Map<String, Account> clientsByExtId = new Map<String, Account>();
            for ( Account a: lstClients ){
                if ( a.ZVP_External_Id__c <> null)
                    clientsByExtId.put(a.ZVP_External_Id__c, a);
                if ( a.ZVP_Legacy_Acct_ID__c <> null) clientsByExtId.put(a.ZVP_Legacy_Acct_ID__c, a);
            }
            List<ZVP_UserStaff__c> lstStf = [select Id, Name , ZVP_User__c 
                        from ZVP_UserStaff__c 
                        where ZVP_Account__c = :franchiseid
                        and ( Name in :extStfIds or ZVP_User__c in :OwnerIds )
                        and IsDeleted = false 
                        and ZVP_User_is_Active__c = true ];

                        system.debug('lstStf:' + lstStf);
    
            Map<String, List<ZVP_UserStaff__c>> stfByExtId = (Map<String, List<ZVP_UserStaff__c>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstStf, 'Name');
    
    
    
            List<Contact> lstContacts = [ select Id, Name, FirstName, LastName, Email, Phone, ZVP_Billing_Contact__c,
                                        MailingStreet,  MailingCity, MailingState, MailingCountry, MailingPostalCode, AccountId
                                            from Contact where AccountId in :ActIds ];
            Map<String, List<Contact>> contactByAcctId = (Map<String, List<Contact>>)  CPQ_Utils.getMapWithListFromSObjectListPropAny(lstContacts, 'AccountId');
    
    
            Map<String, SObject> extingQts = (Map<String, SObject>) CPQ_Utils.getMapByProp( [Select Id, Name , ZVP_External_Id__c
                    from SBQQ__Quote__c where ZVP_External_Id__c IN :extInvIds], 'ZVP_External_Id__c');
            system.debug('extingQts:' + extingQts);
    
            for ( FranchiseBillingTransition.arbalanceInfo ar: arbalance) {
                system.debug('ar:' + ar);
                
                Account acct =  clientsByExtId.get(ar.AcctExtID) ;
    
                if ( acct == null  ){  emailbody = emailbody + 'No Client Account Found ' +  ar.AcctExtID + '\n'; errInvIds.add(ar.invoice_no); continue;		// If Not One Account Send Error
                }
    
                Account clntAcct = acct;
                
    
                if ( extingQts.size() > 0 && extingQts.get(ar.invoice_no) != null) continue;       // already QT Exists
    
                if ( InvProcessed.contains(ar.INVOICE_NO)) continue;  // Processed this Inv so Skip
    
    
                
                system.debug('clntAcct' + clntAcct);
    
                List<Contact> conts = New  List<Contact>();
                conts = contactByAcctId.get(clntAcct.Id);
                Contact clntCont = new Contact();
                if ( conts != null ) clntCont = conts[0];
    
                // Create the parent reference QT  Used only for foreign key reference
                // and doesn't contain any other fields. then assign ref to Line
                SBQQ__Quote__c qtReference = new SBQQ__Quote__c(
                        ZVP_External_Id__c = ar.invoice_no);
                Opportunity optReference = new Opportunity(
                        ZVP_Opportunity_External_ID__c = ar.invoice_no);
    
    
               // CPQ_ApiDataModels.QuoteModel quoteModel = CPQ_ApiWrapper.getQuoteModel(qtReference.id);
    
               // CPQ_ApiDataModels.ProductModel productData = CPQ_ApiWrapper.loadProduct(headerProductId, clntAcct.ZVP_Franchise__r.ZVP_Quote_Price_Book__c, 'USD');
    
                // Create QL with Line Info
                SBQQ__QuoteLine__c newql = new SBQQ__QuoteLine__c(
                        SBQQ__StartDate__c =  ar.DUE_DATE,
                        SBQQ__Product__c = headerProduct.Id,
                        SBQQ__PricebookEntryId__c = prbEntryId,
                        SBQQ__Quantity__c = 1,
                        SBQQ__ListPrice__c = ar.BALANCE,
                        SBQQ__ChargeType__c = headerProduct.SBQQ__ChargeType__c,
                        SBQQ__BillingType__c = headerProduct.SBQQ__BillingType__c,
                        SBQQ__BillingFrequency__c = headerProduct.SBQQ__BillingFrequency__c
                );
    
    
                newql.SBQQ__Quote__r =  qtReference;
    
    
                // Create Oppt with equired Values
                /*
                newOpt = new Opportunity();
                newOpt.Name = account.Name + ' - Quick Quote';
                newOpt.AccountId = account.Id;
                newOpt.CloseDate = Date.today().addMonths(1);
                newOpt.Description = 'Created via Quick Quote';
                newOpt.Pricebook2Id = pricebookId;
                newOpt.StageName = 'Planning';
                newOpt.Type = DetermineNewOpportunityType(account.Id);
    
                newOpt.RecordTypeId = CPQ_Constants.cpqWorkingOppRecordTypeId;
    
                System.debug('foundOrCreatedOpp being inserted: ' + foundOrCreatedOpp);
    
                insert foundOrCreatedOpp;
    */
                Opportunity parentOppt = new Opportunity( AccountId = clntAcct.Id,
                                                        OwnerId = clntAcct.OwnerId,
                                                        Name = 'Past A/R Balance - INV: ' + ar.invoice_no,
                                                        ZVP_Opportunity_External_ID__c = ar.invoice_no,
                                                        StageName = 'Planning' ,
                                                        Pricebook2Id = clntAcct.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                                                        SBQQ__QuotePricebookId__c = clntAcct.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                                                        CloseDate = System.today() );
    
                // Create Parent QT Object with all Fields andinsert.
                SBQQ__Quote__c parentQt = new SBQQ__Quote__c(
                        SBQQ__Account__c = clntAcct.Id,
                        OwnerId = clntAcct.OwnerId,
                        SBQQ__Type__c = 'Quote',
                        SBQQ__Status__c = 'Draft',
                        SBQQ__StartDate__c = ar.DUE_DATE,
                        SBQQ__SubscriptionTerm__c = Valpak__c.getInstance().ZVP_CPQ_Default_Sub_Term__c,
                        //SBQQ__Opportunity2__c = opp.Id;
                        SBQQ__PriceBook__c = clntAcct.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                        SBQQ__PricebookId__c = clntAcct.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                        SBQQ__Primary__c = true,
                        ZVP_Frequency__c = 1,
                        SBQQ__PrimaryContact__c = clntCont.id,
                        ZVP_External_Id__c = ar.invoice_No,
                        ZVP_Internal_Notes__c = ar.INVOICE_COMMENT);
                parentQt.SBQQ__Opportunity2__r = optReference;      // Assign Oppt Ref
    
                qtToCreate.add(parentQt);
                qtLinesToCreate.add(newql);
                opptToCreate.add(parentOppt);

                InvProcessed.add(ar.INVOICE_NO);    // Inv Process
            }
    
                // Create the account and the opportunity.
            List<sObject> objectsToInsert = new List<sObject>();
            objectsToInsert.addAll((List<sObject>)(opptToCreate));      // All Oppt
            objectsToInsert.addAll((List<sObject>)(qtToCreate));        // All QT
            objectsToInsert.addAll((List<sObject>)(qtLinesToCreate));   // All QT Lines
    
            SBQQ.TriggerControl.disable();
                Database.SaveResult[] results = Database.insert(objectsToInsert, false);
            SBQQ.TriggerControl.enable();
            Util.wait(2000);            // Wait to before Read just Saved Data
            delete [Select id from SBQQ__Quote__c where ZVP_External_ID__c = :errInvIds];   // Delete Error Qts
            delete [select Id, Name from Opportunity where ZVP_Opportunity_External_ID__c = :errInvIds ];
    
            // Find the Quote Lines SSH and Delete Default Details and Add New Lines for Each Staff
            Set<Id> sshids = new Set<ID>();
            List<ZVP_Staff_Sales_Detail__c> lstnewssd = new List<ZVP_Staff_Sales_Detail__c>();
    
            for ( SBQQ__QuoteLine__c ql: [select Id, Name,  SBQQ__Quote__r.ZVP_External_ID__c,   
                SBQQ__StartDate__c, SBQQ__EndDate__c, SBQQ__ListPrice__c, 
                SBQQ__Quantity__c, ZVP_Staff_Sales_Header__c, SBQQ__Quote__c
                from SBQQ__QuoteLine__c 
                where SBQQ__Quote__r.ZVP_External_ID__c in :extInvIds]){
                    system.debug('Processing QT Line for Staff Sales:' + ql + ' ssh: ' + ql.ZVP_Staff_Sales_Header__c);
                    sshids.add(ql.ZVP_Staff_Sales_Header__c) ; 
                Decimal totRespPer = 100.00;
                for ( FranchiseBillingTransition.arbalanceInfo ar: arbalance) {
                    if ( ar.INVOICE_NO <> ql.SBQQ__Quote__r.ZVP_External_ID__c ) continue;
    
                    //Account acct =  clientsByExtId.get(ar.AcctExtID) ;
    
                    Account clntAcct = clientsByExtId.get(ar.AcctExtID) ;
                
    
                    ZVP_UserStaff__c stfrec = new ZVP_UserStaff__c();
    
                    List<ZVP_UserStaff__c> stfs =  stfByExtId.get(ar.STAFF_ID) ;
                    system.debug('stfs for Staff ID ' + ar.STAFF_ID + ':' + stfs);
    
                    if ( stfs == null || stfs.size() != 1 ){
                        
    
                        // Use Account Owner User Staff record
                        for ( ZVP_UserStaff__c us: lstStf){
                            if ( us.ZVP_User__c == clntAcct.OwnerId) stfrec = us;    // Account Owner
                        }
                        if ( stfrec == null ){
                            emailbody = emailbody + 'No Single User Staff Record Found ' +  ar.STAFF_ID + ' Inv:' + ar.INVOICE_NO + '\n';
                            errInvIds.add(ar.invoice_no); continue;		// If Not One User Staff Send Error
                        }
                    }
                    else {  // Active User Staff 
                        stfrec = stfs[0];
                    }
    
        
                    totRespPer = totRespPer - ar.RESP_PCT;
    
                    //ZVP_UserStaff__c stfrec = stfs[0];
    
                    ZVP_Staff_Sales_Detail__c ssd = new ZVP_Staff_Sales_Detail__c();
                    ssd.ZVP_UserStaff__c = stfrec.id;
                    ssd.ZVP_Start_Date__c = Date.newInstance(1700, 1, 1);
                    ssd.ZVP_Percentage_Responsible__c = ar.RESP_PCT;
                    // any Left over Cents Add it to Last Record to make it total Resp % is 100%
                    if ( totRespPer < 0.0010) ssd.ZVP_Percentage_Responsible__c += totRespPer;
                    ssd.ZVP_Override_Commission__c = ar.OVERRIDE_RATE;
                    ssd.ZVP_Staff_Sales_Header__c = ql.ZVP_Staff_Sales_Header__c;
                    lstnewssd.add(ssd);
       
                    
                }
                qtIds.add(ql.SBQQ__Quote__c);
    
            }
            delete [select id from  ZVP_Staff_Sales_Detail__c 
                    where ZVP_Staff_Sales_Header__c in :sshids ];
            if ( lstnewssd.size() > 0) insert lstnewssd;   // Insert new Comm Details
            
            perform_QTsReclculate(qtIds);       // Call to Recalc
    
            // Check results.
            for (Integer i = 0; i < results.size(); i++) {
                if (results[i].isSuccess()) {
                System.debug('Successfully created ID: ' + results[i].getId());
    
    
                } else {
            System.debug('Error: could not create QTs '
                            +  'for array element ' + i + '.');
            System.debug('   The error reported was: '
                            + results[i].getErrors()[0].getMessage() + '\n');
                    emailbody = emailbody + 'Error: could not create QTs ' +  + results[i].getErrors()[0].getMessage() + '\n';
                }
            }       // Results
    
            system.debug('emailbody:' + emailbody);
            if ( emailbody == '' )
                emailbody = 'AR Balance Create Quotes Process Completed.  Check Quotes/.';
    
            if ( emailbody <> '' ){
                Util.sendMail(UserInfo.getUserEmail(), Util.getFranbyId(franchiseid).Name + ' - AR Balance Load Status', emailbody );
                }
            }  // AR Bal Now
    
    
        //----------------------------------------------------------------------------------------------//
        @future
        global static  void perform_QTsReclculate( Set<Id> Ids){
            List<SBQQ__Quote__c> qts = [select id, Name,
            ZVP_Run_Calculator_Now__c from SBQQ__Quote__c where id in :Ids];
            for ( SBQQ__Quote__c qt: qts){
                qt.ZVP_Run_Calculator_Now__c = !qt.ZVP_Run_Calculator_Now__c;
            }
            update qts;
    
        }
        //----------------------------------------------------------------------------------------------//
       // @future
       // global static  void perform_AssignBillingContact( Id franchiseid){
    
    
    
      //  }
        //----------------------------------------------------------------------------------------------//

        global static void insertTaxTreatments(Id franId){
            system.debug('INSERT TAX TREATMENTS');
            //legal entities. Clipp has same legal entity
            list<blng__LegalEntity__c> legEntLst = new list<blng__LegalEntity__c>([SELECT Id, Name, ZVP_Franchise__r.ZVP_Franchise_Display_Name__c
                                                                                    FROM blng__LegalEntity__c
                                                                                    WHERE Id IN (SELECT ZVP_Legal_Entity__c FROM Account WHERE Id = :franId) ]);

            if(legEntLst.size()>0){
                id legId = legEntLst[0].Id;

                //existing tax treatments
                list<blng__TaxTreatment__c> existTreat = new list<blng__TaxTreatment__c>([SELECT Id, Name, blng__TaxIntegration__c, blng__TaxRule__c, blng__Active__c, blng__TaxGLRule__c, blng__TaxLegalEntity__c
                                                                                            FROM blng__TaxTreatment__c 
                                                                                            where blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                                                                                            and blng__Active__c = true
                                                                                            and blng__TaxLegalEntity__c = :legId]);
                if(existTreat.size()>0){
                    system.debug('Sovos tax treatment already exists.');
                } else{

                    //master treatment to copy
                    list<blng__TaxTreatment__c> srcTreat = new list<blng__TaxTreatment__c>([SELECT Id, Name, blng__TaxIntegration__c, blng__TaxRule__c, blng__Active__c, blng__TaxGLRule__c, blng__TaxLegalEntity__c
                                                                                                FROM blng__TaxTreatment__c
                                                                                                where blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                                                                                                and blng__TaxLegalEntity__r.Name = '3873'
                                                                                                and blng__Active__c = true]);
                    if(srcTreat.size()>0){
                        blng__TaxTreatment__c newTax = new blng__TaxTreatment__c();
                        newTax.Name = 'Sovos Tax Treatment - ' + legEntLst[0].ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
                        newTax.blng__TaxIntegration__c = srcTreat[0].blng__TaxIntegration__c; newTax.blng__TaxRule__c = srcTreat[0].blng__TaxRule__c;
                        newTax.blng__Active__c = true; newTax.blng__TaxGLRule__c = srcTreat[0].blng__TaxGLRule__c;
                        newTax.blng__TaxLegalEntity__c = legId; insert newTax;
                        system.debug('Inserted tax treatment id: ' + newTax.Id);

                    } else{
                        system.debug('No source tax treatment to copy.');
                    }

                }


            } else{
                system.debug('No legal entity for franchise.');
            }

        }


        global static void insertGlTreatments(Id franId){
            system.debug('INSERT GL TREATMENTS');

            /**********************************************************************************************************
            * INSERT GL TREATMENTS
            **********************************************************************************************************/
            //legal entities. Clipp has same legal entity
            list<blng__LegalEntity__c> legEntLst = new list<blng__LegalEntity__c>([SELECT Id, Name, ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Franchise__r.Name
                                                                                    FROM blng__LegalEntity__c
                                                                                    WHERE Id IN (SELECT ZVP_Legal_Entity__c FROM Account WHERE Id = :franId) ]);

            //rules expect treatments         
            //skip internal tax as only set up for subset of franchises                                                               
            list<blng__GLRule__c> RuleList = new list<blng__GLRule__c>([
                select Id, Name
                from blng__GLRule__c
                where blng__Active__c = true
                and (not name like 'Tax GL Rule%') 
            ]);

            //existing treatments
            list<blng__GLTreatment__c> existTreatList = new list<blng__GLTreatment__c>([
            select id, blng__GLLegalEntity__c, blng__GLRule__c
            from blng__GLTreatment__c 
            where blng__Active__c = true
            ]);

            //master treatments for O&O credit and debit account lookups
            list<blng__GLTreatment__c> sourceTreat = new list<blng__GLTreatment__c>([
                select id, blng__GLRule__c, blng__GLRule__r.Name, blng__CreditGLAccount__c, blng__DebitGLAccount__c
                from blng__GLTreatment__c 
                where blng__Active__c = true
                and blng__GLLegalEntity__r.Name = '3873'
            ]);
            //map of master treatments
            map<Id, blng__GLTreatment__c> mapSourceTreat = new map<Id, blng__GLTreatment__c>();
            for(blng__GLTreatment__c sgl : sourceTreat){ mapSourceTreat.put(sgl.blng__GLRule__c, sgl);
            }

            //create map of leg ent to rule list
            map<Id, list<Id>> mapLegRule = new map<Id, list<Id>>();
            for(blng__GLTreatment__c gl : existTreatList){
                list<Id> tempList = new list<Id>();
                Id tLegEntId = gl.blng__GLLegalEntity__c;
                if(mapLegRule.containsKey(tLegEntId)) tempList = mapLegRule.get(tLegEntId);
                tempList.add(gl.blng__GLRule__c);
                mapLegRule.put(tLegEntId, tempList);
            }

            list<blng__GLTreatment__c> insertTreat = new list<blng__GLTreatment__c>();

            //loop legal entities
            for(blng__LegalEntity__c le : legEntLst){
                list<Id> rulesWithTreatList = new list<Id>();
                Id legEntId = le.Id;
                if(mapLegRule.containsKey(legEntId)) rulesWithTreatList = mapLegRule.get(legEntId);

                //loop rules
                for(blng__GLRule__c rule : ruleList){
                    if(rulesWithTreatList.contains(rule.Id)){ continue;
                    } else if(!mapSourceTreat.containsKey(rule.Id)){ continue;
                    }

                    //if no treatment, create record
                    blng__GLTreatment__c sourceTreatment = mapSourceTreat.get(rule.Id);
                    blng__GLTreatment__c newTreat = new blng__GLTreatment__c();
                    newTreat.blng__GLRule__c = rule.Id; newTreat.blng__Active__c = true;
                    newTreat.blng__CreditGLAccount__c = sourceTreatment.blng__CreditGLAccount__c; 
                    newTreat.blng__DebitGLAccount__c = sourceTreatment.blng__DebitGLAccount__c; 
                    newTreat.blng__GLLegalEntity__c = legEntId; newTreat.Name = rule.Name.substringBefore(' Rule') + ' Treatment';
                    if(rule.Name.contains('-CN')){  newTreat.Name = NewTreat.Name.remove('-CN') + '-CN';
                    }
                    insertTreat.add(newTreat);
                }
            }

            //insert treatments        
            system.debug('GL treatments inserted count: ' + insertTreat.size());
            if(insertTreat.size()>0) insert insertTreat;
        }

/**********************************************************************************************************
 * INSERT BILLING TREATMENTS
 **********************************************************************************************************/
    global static void insertBillTreatments(Id franId){
        system.debug('INSERT BILLING TREATMENTS');

        //legal entities. Clipp has same legal entity
            list<blng__LegalEntity__c> legEntLst = new list<blng__LegalEntity__c>([SELECT Id, Name, ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Franchise__r.Name
                                                                                    FROM blng__LegalEntity__c
                                                                                    WHERE Id IN (SELECT ZVP_Legal_Entity__c FROM Account WHERE Id = :franId) ]);


        //rules expect treatments                                                                        
        list<blng__BillingRule__c> RuleList = new list<blng__BillingRule__c>([
            select Id, Name
            from blng__BillingRule__c 
            where blng__Active__c = true

        ]);

        //existing treatments
        list<blng__BillingTreatment__c> existTreatList = new list<blng__BillingTreatment__c>([
            select id, blng__BillingLegalEntity__c, blng__BillingRule__c
            from blng__BillingTreatment__c 
            where blng__Active__c = true
        ]);
        //create map of leg ent to rule list
        map<Id, list<Id>> mapLegRule = new map<Id, list<Id>>();
        for(blng__BillingTreatment__c gl : existTreatList){
            list<Id> tempList = new list<Id>();
            Id tLegEntId = gl.blng__BillingLegalEntity__c;
            if(mapLegRule.containsKey(tLegEntId)) tempList = mapLegRule.get(tLegEntId);
            tempList.add(gl.blng__BillingRule__c); mapLegRule.put(tLegEntId, tempList);
        }

        //accounting finance books
        list<blng__FinanceBook__c> finBooks = new list<blng__FinanceBook__c>([ 
            select Name, blng__PeriodType__c 
            from blng__FinanceBook__c  
            where blng__Active__c = true 
            and blng__PeriodType__c ='Accounting'  
            order by Name, blng__PeriodType__c 
        ]); 
        //create map of franchise account number to finance book
        map<string, Id> mapFranFinBook = new map<string, Id>();
        for(blng__FinanceBook__c fb : finBooks){
            string acctNum;  acctNum = fb.Name.substringBetween('(', ')');  mapFranFinBook.put(acctNum, fb.Id);
        }

        //GL rules used to create treatments
        list<blng__GLRule__c> glRuleList = new list<blng__GLRule__c>([
            select Id, Name
            from blng__GLRule__c
            where blng__Active__c = true
        ]);
        //map of name to id
        map<string, Id> mapGlNameID = new map<string, Id>();
        for(blng__GLRule__c glr : glRuleList){ mapGlNameID.put(glr.Name, glr.Id);
        }


        list<blng__BillingTreatment__c> insertTreat = new list<blng__BillingTreatment__c>();
        //loop legal entities
        for(blng__LegalEntity__c le : legEntLst){
            list<Id> rulesWithTreatList = new list<Id>();
            Id legEntId = le.Id;
            if(mapLegRule.containsKey(legEntId)) rulesWithTreatList = mapLegRule.get(legEntId);

            //skip if no finance book
            string franName = le.Name;

            if(!mapFranFinBook.containsKey(franName)){ continue;
            }

            //loop rules
            for(blng__BillingRule__c rule : ruleList){
                if(rulesWithTreatList.contains(rule.Id)){ continue;
                } else if(!mapGlNameID.containsKey(rule.Name)){ continue;
                }
                
                //if no treatment, create record
                blng__BillingTreatment__c newTreat = new blng__BillingTreatment__c();
                newTreat.blng__BillingRule__c  = rule.Id; newTreat.blng__Active__c = true;
                newTreat.blng__BillingLegalEntity__c  = legEntId; newTreat.Name = rule.Name.substringBefore(' Rule') + ' Treatment';
                newTreat.blng__BillingFinanceBook__c = mapFranFinBook.get(franName); newTreat.blng__BillingGLRule__c = mapGlNameID.get(rule.Name);
                newTreat.blng__CancellationRule__c = 'LIFO based on Termination Date';
                insertTreat.add(newTreat);
            }
        }

        //insert treatments        
        system.debug('Billing treatments inserted count: ' + insertTreat.size());
        if(insertTreat.size()>0) insert insertTreat;


        }

/**********************************************************************************************************
 * INSERT REV REC TREATMENTS
 //trade and barter ADJ is used for both invoice and credit note adjustment
 //not used for debit note so treat like inv + cn
 **********************************************************************************************************/
        global static void insertRevRecTreatments(Id franId){
            system.debug('INSERT REV REC TREATMENTS');

            //list of rev rec rules that are CN + DN instead of INV + CN
            //T&B credit is CN only so no source DN treatment
            set<string> adjRevRecRules = new set<string>();

            list<Product2> adjProd = new list<Product2>([SELECT Id, ProductCode, blng__RevenueRecognitionRule__r.Name 
                                                        FROM product2
                                                        WHERE ProductCode like 'ADJ%' and IsActive = true and blng__RevenueRecognitionRule__c <> null]);
            adjRevRecRules = CPQ_Utils.getStringSetFromList(adjProd, 'blng__RevenueRecognitionRule__r.Name');                                            


            //legal entities. Clipp has same legal entity
            list<blng__LegalEntity__c> legEntLst = new list<blng__LegalEntity__c>([SELECT Id, Name, ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Franchise__r.Name
                                                                                    FROM blng__LegalEntity__c
                                                                                    WHERE Id IN (SELECT ZVP_Legal_Entity__c FROM Account WHERE Id = :franId) ]);

            //rules expect treatments  
            //T&B expense is additional manual posting that creates schedule/ rev trans via flow   
            list<blng__RevenueRecognitionRule__c> RuleList = new list<blng__RevenueRecognitionRule__c>([
                select id, name
                from blng__RevenueRecognitionRule__c 
                where blng__Active__c = true
                and (blng__CreateRevenueSchedule__c = 'Yes'
                or name = 'Trade and Barter-Expense')
            ]);


            //GL rules used to create treatments
            list<blng__GLRule__c> glRuleList = new list<blng__GLRule__c>([
                select Id, Name
                from blng__GLRule__c
                where blng__Active__c = true
            ]);
            //map of name to id
            map<string, Id> mapGlNameID = new map<string, Id>();
            for(blng__GLRule__c glr : glRuleList){ mapGlNameID.put(glr.Name, glr.Id);
            }


            //rev finance books
            list<blng__FinanceBook__c> finBooks = new list<blng__FinanceBook__c>([ 
                select Name, blng__PeriodType__c 
                from blng__FinanceBook__c  
                where blng__Active__c = true 
                and blng__PeriodType__c ='Revenue'  
                order by Name, blng__PeriodType__c 
            ]); 
            //create map of franchise account number to finance book
            map<string, Id> mapFranFinBook = new map<string, Id>();
            for(blng__FinanceBook__c fb : finBooks){ string acctNum = fb.Name.substringBetween('(', ')'); mapFranFinBook.put(acctNum, fb.Id);
            }

            //rev dist methods
            list<blng__RevenueDistributionMethod__c> revDisList = new list<blng__RevenueDistributionMethod__c>([
                select id, name, blng__Active__c
                from blng__RevenueDistributionMethod__c 
                where name in ('From Invoice.Full Recognition', 'Credit Note Distribution Method', 'Debit Note Distribution Method')
                and blng__Active__c = true
            ]);
            //save Ids
            Id invRDM;
            Id cnRDM;
            Id dnRDM;
            for(blng__RevenueDistributionMethod__c rdm : revDisList){
                if(rdm.Name == 'From Invoice.Full Recognition'){  invRDM = rdm.Id;
                } else if(rdm.Name == 'Credit Note Distribution Method'){  cnRDM = rdm.Id;
                } else{ dnRDM = rdm.Id;
                }
            }

            if(invRDM <> null && cnRDM <> null && dnRDM <> null){

                //existing treatments
                list<blng__RevenueRecognitionTreatment__c> existTreatList = new list<blng__RevenueRecognitionTreatment__c>([
                    select id, blng__RevenueLegalEntity__c, blng__RevenueRecognitionRule__c, blng__RevenueGLRule__c
                    from blng__RevenueRecognitionTreatment__c 
                    where blng__Active__c = true
                ]);

                //list of legalentity+RRR+GLR
                list<string> existRRTKeys = new list<string>();
                for(blng__RevenueRecognitionTreatment__c rrt : existTreatList){
                    string keyVal = rrt.blng__RevenueLegalEntity__c + '-' + rrt.blng__RevenueRecognitionRule__c + '-' + rrt.blng__RevenueGLRule__c;
                    existRRTKeys.add(keyVal);
                }

                list<blng__RevenueRecognitionTreatment__c> insertTreat = new list<blng__RevenueRecognitionTreatment__c>();

                //loop legal entities
                for(blng__LegalEntity__c le : legEntLst){

                    Id legEntId = le.Id; string franName = le.Name;
                    if(!mapFranFinBook.containsKey(franName)){ continue;
                    }
                
                    //loop rules
                    for(blng__RevenueRecognitionRule__c rule : ruleList){
                        string cancelRuleName = rule.Name + '-CN'; string dnRuleName = rule.Name.replace(' Revenue', '') + ' Debit Note Rule';  string cnRuleName = rule.Name.replace(' Revenue', '') + ' Credit Note Rule';
                        //legacy data
                        if(rule.Name == 'Sales Tax') { dnRuleName = 'Sales Tax Increase'; cnRuleName = 'Sales Tax Decrease';
                        } else if(rule.Name == 'Trade and Barter Credit'){ cnRuleName = 'Trade and Barter Credit Note Rule';  dnRuleName = 'SKIP';
                        }


                        if(adjRevRecRules.contains(rule.Name)){
                        
                            if(!mapGlNameID.containsKey(cnRuleName)){ continue;
                            } else if(existRRTKeys.contains(legEntId+ '-' +rule.Id+ '-' + mapGlNameID.get(cnRuleName))){
                                system.debug('Skip: adj CN treatment already exists for ' + legEntId + ' ' + rule.Id);
                            } else{
                                //create record for CN post
                                blng__RevenueRecognitionTreatment__c cnNewTreat = new blng__RevenueRecognitionTreatment__c();
                                cnNewTreat.blng__RevenueRecognitionRule__c  = rule.Id; cnNewTreat.blng__Active__c = true;
                                cnNewTreat.blng__Percentage__c = 100; cnNewTreat.blng__ProcessingOrder__c = 1;
                                cnNewTreat.blng__RevenueFinanceBook__c = mapFranFinBook.get(franName); cnNewTreat.blng__RevenueLegalEntity__c  = legEntId;
                                cnNewTreat.blng__Type__c = 'Percentage'; cnNewTreat.blng__RevenueAgreementAssociation__c = 'Not Applicable';
                                cnNewTreat.blng__RevenueScheduleAmount__c = 'Transaction Amount'; cnNewTreat.Name = cnRuleName.substringBefore(' Rule') + ' Treatment';
                                cnNewTreat.blng__RevenueGLRule__c  = mapGlNameID.get(cnRuleName); cnNewTreat.blng__RevenueScheduleCreationAction__c = 'Credit Note Posting';
                                cnNewTreat.blng__RevenueDistributionMethod__c = cnRDM; //id for “Credit Note Distribution Method”
                                insertTreat.add(cnNewTreat);
                            }

                            if(dnRuleName == 'SKIP'){ continue;
                            }
                            else if(!mapGlNameID.containsKey(dnRuleName)){ continue;
                            } else if(existRRTKeys.contains(legEntId+ '-' +rule.Id+ '-' + mapGlNameID.get(dnRuleName))){
                                system.debug('Skip: adj DN treatment already exists for ' + legEntId + ' ' + rule.Id);
                            } else{
                                //create for debit note
                                blng__RevenueRecognitionTreatment__c dnNewTreat = new blng__RevenueRecognitionTreatment__c();
                                dnNewTreat.blng__RevenueRecognitionRule__c  = rule.Id;
                                dnNewTreat.blng__Active__c = true; dnNewTreat.blng__Percentage__c = 100;
                                dnNewTreat.blng__ProcessingOrder__c = 1; dnNewTreat.blng__RevenueFinanceBook__c = mapFranFinBook.get(franName);
                                dnNewTreat.blng__RevenueLegalEntity__c  = legEntId; dnNewTreat.blng__Type__c = 'Percentage';
                                dnNewTreat.blng__RevenueAgreementAssociation__c = 'Not Applicable'; dnNewTreat.blng__RevenueScheduleAmount__c = 'Transaction Amount';
                                dnNewTreat.Name = dnRuleName.substringBefore(' Rule') + ' Treatment'; dnNewTreat.blng__RevenueGLRule__c  = mapGlNameID.get(dnRuleName);
                                dnNewTreat.blng__RevenueScheduleCreationAction__c = 'Debit Note Posting'; dnNewTreat.blng__RevenueDistributionMethod__c = dnRDM; 
                                insertTreat.add(dnNewTreat);
                            }
                            

                        } else {
                            if(!mapGlNameID.containsKey(rule.Name)){ continue;
                            } else if(existRRTKeys.contains(legEntId+ '-' +rule.Id+ '-' + mapGlNameID.get(rule.Name))){
                                system.debug('Skip: Invoice treatment already exists for ' + legEntId + ' ' + rule.Id);
                            } else{
                                //if no treatment, create record for invoice post
                                blng__RevenueRecognitionTreatment__c newTreat = new blng__RevenueRecognitionTreatment__c();
                                newTreat.blng__RevenueRecognitionRule__c  = rule.Id; newTreat.blng__Active__c = true;
                                newTreat.blng__Percentage__c = 100; newTreat.blng__ProcessingOrder__c = 1;
                                newTreat.blng__RevenueFinanceBook__c = mapFranFinBook.get(franName); newTreat.blng__RevenueLegalEntity__c  = legEntId;
                                newTreat.blng__Type__c = 'Percentage'; newTreat.blng__RevenueAgreementAssociation__c = 'Not Applicable';
                                newTreat.blng__RevenueScheduleAmount__c = 'Transaction Amount'; newTreat.Name = rule.Name.substringBefore(' Rule') + ' Treatment';
                                newTreat.blng__RevenueGLRule__c  = mapGlNameID.get(rule.Name); newTreat.blng__RevenueScheduleCreationAction__c = 'Invoice Posting';
                                newTreat.blng__RevenueDistributionMethod__c = invRDM; //id for “From Invoice.Full Recognition”
                                insertTreat.add(newTreat);
                            }

                            if(!mapGlNameID.containsKey(cancelRuleName)){ continue;
                            } else if(existRRTKeys.contains(legEntId+ '-' +rule.Id+ '-' + mapGlNameID.get(cancelRuleName))){
                                system.debug('Skip: Cancel treatment already exists for ' + legEntId + ' ' + rule.Id);
                            } else{
                                //if no treatment, create record for CN post
                                blng__RevenueRecognitionTreatment__c cnNewTreat = new blng__RevenueRecognitionTreatment__c();
                                cnNewTreat.blng__RevenueRecognitionRule__c  = rule.Id; cnNewTreat.blng__Active__c = true;
                                cnNewTreat.blng__Percentage__c = 100; cnNewTreat.blng__ProcessingOrder__c = 1;
                                cnNewTreat.blng__RevenueFinanceBook__c = mapFranFinBook.get(franName); cnNewTreat.blng__RevenueLegalEntity__c  = legEntId;
                                cnNewTreat.blng__Type__c = 'Percentage'; cnNewTreat.blng__RevenueAgreementAssociation__c = 'Not Applicable';
                                cnNewTreat.blng__RevenueScheduleAmount__c = 'Transaction Amount'; cnNewTreat.Name = rule.Name.substringBefore(' Rule') + ' Treatment-CN';
                                cnNewTreat.blng__RevenueGLRule__c  = mapGlNameID.get(cancelRuleName); cnNewTreat.blng__RevenueScheduleCreationAction__c = 'Credit Note Posting';
                                cnNewTreat.blng__RevenueDistributionMethod__c = cnRDM; //id for “Credit Note Distribution Method”
                                insertTreat.add(cnNewTreat);
                            }
                        }

                    }
                }

                //insert treatments   
                system.debug('Rev Rec treatments inserted count: ' + insertTreat.size());     
                if(insertTreat.size()>0) insert insertTreat;
            } else{
                system.debug('Cannot run.  Need revenue distribution methods');
            }

            
        }
    
    //----------------------------------------------------------------------------------------------//
        global class contactInfo {
    
            @AuraEnabled global String FRANCHISE_ID { get; set; }
            @AuraEnabled global String CLIENT_ID { get; set; }
            @AuraEnabled global String ACCT_EXT_ID { get; set; }
            @AuraEnabled global string BUSINESS_NAME { get; set; }
            @AuraEnabled global string SALUTATION { get; set; }
            @AuraEnabled global string CON_FIRST_NAME { get; set; }
            @AuraEnabled global string CON_LAST_NAME { get; set; }
            @AuraEnabled global string BILLING_STREET { get; set; }
            @AuraEnabled global string CITY { get; set; }
            @AuraEnabled global string STATE_PROVINCE { get; set; }
            @AuraEnabled global string POSTAL_CODE { get; set; }
            @AuraEnabled global string COUNTRY { get; set; }
            @AuraEnabled global string EMAIL_ADDRESS { get; set; }
            @AuraEnabled global string PHONE { get; set; }
            @AuraEnabled global string INVOICE_DELIVERY_METHOD { get; set; }
    
        }
    
        global class arbalanceInfo {
    
            @AuraEnabled global String FRANCHISE_ID { get; set; }
            @AuraEnabled global String CLIENT_ID { get; set; }
            @AuraEnabled global String AcctExtID { get; set; }
            @AuraEnabled global Date DUE_DATE { get; set; }
            @AuraEnabled global Decimal BALANCE { get; set; }
            @AuraEnabled global String INVOICE_NO { get; set; }
            @AuraEnabled global String INVOICE_COMMENT { get; set; }
            @AuraEnabled global String STAFF_ID { get; set; }
            @AuraEnabled global Decimal RESP_PCT { get; set; }
            @AuraEnabled global Decimal OVERRIDE_RATE { get; set; }
            @AuraEnabled global Date INVOICE_DATE { get; set; }
            @AuraEnabled global String BUSINESS_NAME { get; set; }
            @AuraEnabled global String STAFF_NAME { get; set; }
            @AuraEnabled global Decimal COMMISSION_DUE { get; set; }        
    
        }
    //----------------------------------------------------------------------------------------------//
    }