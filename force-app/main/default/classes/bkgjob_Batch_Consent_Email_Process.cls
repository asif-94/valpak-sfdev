/**
 * Created by akantipu on 4/22/2020.
 * 
 * 05/22/2020	Elle Baird	Added update to Chargent Order billing email
 * 01/10/2024   Elle Baird  Compensate for Chargent Order and Account not set on consent create
 * 
 */
    public without sharing class bkgjob_Batch_Consent_Email_Process implements Database.batchable<SObject> {

        public string query;
        public datetime last_run_Datetime;
        public Datetime  current_datetime;
        public string query1 = 'select Id, Name, ZVP_Billing_Documentation_Email__c, ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__c, ' +
                ' ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__r.blng__BillToContact__c, ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__r.ZVP_BillToContact__c, ' +
                ' ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__r.blng__BillToContact__r.Email, ' +
            	' ZVP_Transaction_Receipt_Email__c, ZVP_Chargent_Order__c, ZVP_Original_Chargent_Order_Id__c, ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Billing_Email__c ' +
                ' from ZVP_Payment_Consent__c ' +
                ' where ZVP_Billing_Documentation_Email__c <> null ' +
                ' and  CreatedDate >= :last_run_Datetime ' +
                ' order by CreatedDate  Limit 10000' ;

        public bkgjob_Batch_Consent_Email_Process() {

            last_run_Datetime = (DateTime) (Valpak__c.getOrgDefaults().get(Valpak__c.ZVP_Consent_Email_Proc_lastrun__c));            system.debug(last_run_Datetime);

            current_datetime = datetime.now(); // Keep Cuurent Time

            query = query1;
        }

        public Database.QueryLocator start(Database.BatchableContext BC) {
            system.debug('Query' + query);
            return Database.getQueryLocator(query);
        }

        public void execute(Database.BatchableContext BC, List<ZVP_Payment_Consent__c> lstpc ) {
            List<Account> lstAcctUpd = new List<Account>();
            List<Contact> lstContUpd = new List<Contact>();
            List<Contact> lstContIns = new List<Contact>();
            List<ZVP_PE_Payment_Consent__e> PaymentConsent_PE = new List<ZVP_PE_Payment_Consent__e>();
			List<ChargentOrders__ChargentOrder__c> lstChargUpd = new List<ChargentOrders__ChargentOrder__c>();
			Map<Id, String> chargNewEmail = new Map<Id,String>();
            Set<Id> chargIds = new Set<Id>();

            // Read All Accounts Data
            Set<Id> actIds = CPQ_Utils.getIdSetFromList(lstpc, 'ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__c');

            List<Account> lstClients = [select Id, Name,OwnerId, blng__BillToContact__c, ZVP_BillToContact__c,
            (    select Id, Name, FirstName, LastName, Email, ZVP_Billing_Contact__c from Contacts )
            from Account where id in :actIds ];
            // Set<id> ActIds = cpq_utils.getIdSetFromList(lstClients, 'Id');
            Map<String, SObject> clientsByExtId =  CPQ_Utils.getMapByProp(lstClients, 'Id');           
            
            
            
            for(ZVP_Payment_Consent__c pc : lstpc){

                // 1. Add PlatForm Events
                PaymentConsent_PE.add( New ZVP_PE_Payment_Consent__e(ZVP_Consent_Id__c = pc.id,
                        ZVP_is_Creatd__c = true ));
				
                // 2. Use Consent Billing Email to update Account and/or Contacts
               	/*
                // email provided matches Bill To Contact email, ignore
                if ( pc.ZVP_Account__r.blng__BillToContact__c <> null &&
                    pc.ZVP_Billing_Documentation_Email__c == pc.ZVP_Account__r.blng__BillToContact__r.Email ){
                    Continue;       // Consent Email is Same as Bill to Contact Emal
                }

                */
                boolean matched = false;
                Account a = (Account) clientsByExtId.get(pc.ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__c) ;

                //there is a bill to contact on the account and no email address/Same Email Address
                // assign the email address to that contact and Update Billing Contact Flag
                if ( pc.ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__r.blng__BillToContact__c <> null &&
                        ( pc.ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__r.blng__BillToContact__r.Email == null ||
                          pc.ZVP_Billing_Documentation_Email__c == pc.ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Account__r.blng__BillToContact__r.Email )){
                    for (Contact c: a.contacts) {
                     if ( c.id == a.blng__BillToContact__c) {
                         c.Email = pc.ZVP_Billing_Documentation_Email__c;
                         c.ZVP_Billing_Contact__c = true;
                         lstContUpd.add(c);
                         matched = true;
                     }
                    }   // For all Acct Contacts
                }       // No Bill to COnt Email

                // email provided matches an email on an existing contacts make sure that contacts are all billing contacts
               // if ( matched == false) {
                    for (Contact c : a.contacts) {
                        if (c.id <> a.blng__BillToContact__c &&
                            c.Email == pc.ZVP_Billing_Documentation_Email__c) {
                            c.ZVP_Billing_Contact__c = true;
                            lstContUpd.add(c);
                            matched = true;
                            // Assign Bill to Contact , If Not Assigned Already
                            if ( a.blng__BillToContact__c == null) {
                                a.blng__BillToContact__c = c.id;
                                a.ZVP_BillToContact__c = c.id;
                                lstAcctUpd.add(a);    // Update Bill to Contact
                            }
                        }
                    }   // For all Acct Contacts
               // }
                // none of the criteria are met create new contact and flag as Billing Contact
                // if no Bill to Contact on account yet, make Bill to Contact
                if ( matched == false){
                 Contact cnew = New Contact();
                    cnew.firstname = 'Accounts';
                    cnew.Lastname = 'Payable';
                    cnew.Email = pc.ZVP_Billing_Documentation_Email__c;
                    cnew.ZVP_Billing_Contact__c = true;
                    cnew.accountId = a.id;
                    cnew.ownerid = a.ownerid;
                    lstContIns.add(cnew);
                }   // No Contacts match
				
                // 3. Update chargent order billing email with consent transaction email - will end up with latest email as sorted by created date
                if(pc.ZVP_Transaction_Receipt_Email__c <> pc.ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Billing_Email__c || pc.ZVP_Payment_Request__r.ChargentOrders__ChargentOrder__r.ChargentOrders__Billing_Email__c == NULL){
                    chargNewEmail.put(pc.ZVP_Original_Chargent_Order_Id__c, pc.ZVP_Transaction_Receipt_Email__c);
                }
                

            }   // List of Pay Consents

              if ( lstContIns.size() > 0)  {
                  insert lstContIns;
                  for ( Contact c: lstContIns){
                      Account a = (Account) clientsByExtId.get(c.accountid) ;
                      if ( a.blng__BillToContact__c == null) {
                          a.blng__BillToContact__c = c.id;
                          a.ZVP_BillToContact__c = c.id;
                          lstAcctUpd.add(a);    // Update Bill to Contact
                      }

                  }
              }
            if ( lstContUpd.size() > 0)
                update lstContUpd;
            if ( lstAcctUpd.size() > 0)
                update lstAcctUpd;

            // Call method to publish events  Payment Consent PE
            List<Database.SaveResult> results = EventBus.publish(PaymentConsent_PE);

           //Read All Chargent Order Data
           	chargIds = chargNewEmail.keySet();
           	lstChargUpd = [SELECT Id, ChargentOrders__Billing_Email__c FROM ChargentOrders__ChargentOrder__c WHERE Id IN :chargIds ];
            for(ChargentOrders__ChargentOrder__c co : lstChargUpd){
                co.ChargentOrders__Billing_Email__c = chargNewEmail.get(co.Id);
            } 
            
           //Update Chargent Orders
			if(lstChargUpd.size() > 0)
                update lstChargUpd;
            
            
        }   // End of Execution

        public void finish(Database.BatchableContext BC) {
            Valpak__c vpConfig;
            vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
            vpConfig.ZVP_Consent_Email_Proc_lastrun__c = current_datetime;
            upsert vpConfig;
            System.debug('Finish process Started');
        }

    }