public without sharing class bkjob_CreateVPOClients implements Database.batchable<SObject>, Database.AllowsCallouts  {
    Set<Id> ContIds = new Set<ID>();
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public String query = 'select Id, Name from Account  ' +
                        ' where Type = \'Client\' ' +
                        ' and ZVP_Record_Type_Name__c = \'ZVP_Franchise_Business_Account\' ' +
                        ' and ZVP_External_ID__c = null' +
                        ' and blng__BillToContact__c != null' +
                        ' and ZVP_Franchise__c != null ' +
                        ' and blng__BillToContact__r.Phone != null ' +
                        ' and ZVP_NAIC__c != null ' +
                        ' and BillingStreet != null ' +
                        ' and BillingCity != null' ;

    public bkjob_CreateVPOClients() {
        current_datetime = datetime.now(); // Keep Current Time

        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Query_to_Archive__c   
            from ZVP_Background_Job__c
        where Background_Job_Key__c  = 'RunCreateVPOClients'];

        if ( bkgjobs.size() > 0) {
            if (bkgjobs[0].ZVP_Query_to_Archive__c <> null){
                query += ' ' + bkgjobs[0].ZVP_Query_to_Archive__c;
            }
        }


    }

    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<Account> lstAcct) {
        for ( Account a: lstAcct){
            Create_VPO_Client(a.id);
        }

    }

    public static void Create_VPO_Client(Id acctId){

        Account acct = SelectClientController.getAccount(acctId);

        Account acctdata = [Select Id, Name, BillingStreet, BillingCity, BillingState, BillingPostalCode,
                                ZVP_Number_of_Clipper_Quotes__c 
                                from Account where id = :acctId Limit 1];

        List<Valpak_API_Clients_Matched.client>   voList = Valpak_API_Clients_Matched.findMatchingClients(acct);
        System.debug ('voList: ' + voList);
        if (Util.isEmpty (voList) == false && acctdata.ZVP_Number_of_Clipper_Quotes__c == null) {
            for (Valpak_API_Clients_Matched.client vo : voList) {
                System.debug('Matched Client vo: ' + vo);
                
            }
            //Util.sendMail(UserInfo.getUserEmail(), 'Create VPO Client Multiple Matched:  ' + acct.Name,
            //        JSON.serialize(voList));
        } else {
            Now_Create_Client(acct);

        }

    }
    public static void Now_Create_Client(Account acct){
        Valpak_API_Clients_Matched.client newVO = new Valpak_API_Clients_Matched.client ();
        newVO = Valpak_API_Clients_Matched.getClientInfo( acct);
        newVO.businessName = acct.Name;
        SelectClientController.ClientWrapper   newClient = new SelectClientController.ClientWrapper (newVO);
        //PageReference pageReference = Page.SelectClient;
        //PageReference.getParameters().put('Id', acct.Id);
        SelectClientController  selClnt = new SelectClientController (acct.id);
        selClnt.acct = acct;
        
        try {
            selClnt.createOrUpdateClient (newClient);
        } catch (Exception ex) {
        Util.sendMail(UserInfo.getUserEmail(), 'Create VPO Client Failed:  ' + acct.Name, ex.getMessage());
        }
    }

    public void finish(Database.BatchableContext BC) {

        System.debug('Finished processing');

    }

 //   Database.executeBatch(new bkjob_CreateVPOClients(), 1);




}