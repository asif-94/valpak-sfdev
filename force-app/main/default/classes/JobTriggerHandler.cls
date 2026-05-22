/**
 * Created by akantipu on 6/1/2020.
 */
public without sharing class  JobTriggerHandler extends TriggerHandler{

//------------------ Constructor---------------------------------------------//
        public JobTriggerHandler() {

        }


//------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('JobTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);


        }


//------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('JobTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('JobTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }


//------------------ before delete---------------------------------------------//
        protected override void beforedelete() {
            //  System.debug('JobTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
            //   System.debug('JobTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }


//------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
                System.debug('JobTriggerHandler afterinsert() Trigger.old: ' + Trigger.old);
        }

//------------------ after update---------------------------------------------//
        protected override void afterupdate() {
                System.debug('JobTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
                System.debug('JobTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);

            // Find any Quotes that has Distribution with Mail Date Changes
        List<ZVP_Job__c> jobsmdChg = CPQ_Utils.findRecsWithChangedValues(Trigger.new,Trigger.oldMap,'ZVP_MailDate__c');
                if ( jobsmdChg.size() > 0)  {
                        update_Quotes_Distribution(jobsmdChg);
                    if (Test.isRunningTest()) return;
                        Send_Email_affected_Contacts(Trigger.new,Trigger.oldMap, jobsmdChg);
                        update_OPS_Invoice_Job(jobsmdChg);
                }



        }


//------------------ after delete---------------------------------------------//
        protected override void afterdelete() {
            //    System.debug('JobTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
            //    System.debug('JobTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
        }


//------------------ after undelete------------------------------------------//
        protected override void afterundelete() {
            //   System.debug('JobTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
            //   System.debug('JobTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }
//---------------------------------------------------------------------------//

        private  void update_Quotes_Distribution(List<ZVP_Job__c> jobs){
            // Find Job Ids
        if ( jobs.size() == 0) return;
        Set<Id> jobIds = CPQ_Utils.getIdSetFromList(jobs,'Id');

            // Find SLH from Job NTA Selections
        List<ZVP_Job_NTA_Selection__c> jobNTASels = [select Id,
                        ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
                from ZVP_Job_NTA_Selection__c
                where ZVP_JobNTA__r.ZVP_Job__c in :jobIds
                and ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c <> null];
        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(jobNTASels,'ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c');
        if ( slhIds.size() == 0) return;
            // Find Quotes
        List<SBQQ__QuoteLine__c> qls = [select Id, SBQQ__Quote__r.Id
                from SBQQ__QuoteLine__c
                where ZVP_Sales_Line_Header__c in :slhIds];
                Set<Id> qtIds = CPQ_Utils.getIdSetFromList(qls,'SBQQ__Quote__r.Id');
                if ( qtIds.size() == 0) return;
        system.debug('MD Change Qts:' + qtIds);

        BatchUpdate_Quotes_Distribution bProcess = new BatchUpdate_Quotes_Distribution('Change Mail Date(s)',
                        qtIds, slhIds);
        Database.executeBatch(bProcess,1);

        

        }       // Update Quotes Dist
//---------------------------------------------------------------------------//
private void Send_Email_affected_Contacts(List<ZVP_Job__c> newList, Map<Id, SObject> oldMap,  
                                          List<ZVP_Job__c> jobs) {
    if (jobs.isEmpty()) return;
    Set<Id> jobIds = CPQ_Utils.getIdSetFromList(jobs,'Id');
    List<Messaging.SingleEmailMessage> lstmail = new List<Messaging.SingleEmailMessage>();

    // Find SLH from Job NTA Selections
    List<ZVP_Job_NTA_Selection__c> jobNTASels = [
        SELECT Id, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
        FROM ZVP_Job_NTA_Selection__c
        WHERE ZVP_JobNTA__r.ZVP_Job__c IN :jobIds
        AND ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c <> null
    ];
    Set<Id> slhIds = CPQ_Utils.getIdSetFromList(jobNTASels,'ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c');
    if (slhIds.isEmpty()) return;

    // --- Prepare Email to Franchise Ops w/ Contracts affected ---
    Map<String, List<Contract>> mapContbyOps = new Map<String, List<Contract>>();
    List<Contract> contracts = [
        SELECT Id, ContractNumber, Account.Name, Account.ZVP_Franchise__c, Account.ZVP_Franchise__r.Name, Account.Owner.Name,
               StartDate, EndDate, Account.ZVP_Franchise__r.ZVP_Ops_Rep_Assigned__r.Email
        FROM Contract 
        WHERE Id IN (SELECT SBQQ__Contract__c FROM SBQQ__Subscription__c WHERE ZVP_Sales_Line_Header__c IN :slhIds)
        AND Account.ZVP_Franchise__r.ZVP_Ops_Rep_Assigned__c != null
    ];
   system.debug('Contracts ....'+contracts);                                           
    for (Contract cont : contracts) {
        List<Contract> lstCont = mapContbyOps.get(cont.Account.ZVP_Franchise__r.ZVP_Ops_Rep_Assigned__r.Email);
        if (lstCont == null) lstCont = new List<Contract>();
        lstCont.add(cont);
        mapContbyOps.put(cont.Account.ZVP_Franchise__r.ZVP_Ops_Rep_Assigned__r.Email, lstCont);
    }

    // --- Determine brand per contract ---
    Map<Id, Boolean> contractHasClipper = new Map<Id, Boolean>();
    Map<Id, Boolean> contractHasValpak = new Map<Id, Boolean>();
    Set<Id> contractIds = new Set<Id>();
    for (Contract c : contracts) contractIds.add(c.Id);

    // Get Sales Distributions for contracts
    List<ZVP_Sales_Distribution__c> distributions = [
        SELECT Id, ZVP_Contract__c, ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c
        FROM ZVP_Sales_Distribution__c
        WHERE ZVP_Contract__c IN :contractIds
    ];

    for (ZVP_Sales_Distribution__c dist : distributions) {
        Boolean isClipper = dist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c;
        if (isClipper) contractHasClipper.put(dist.ZVP_Contract__c, true);
        else contractHasValpak.put(dist.ZVP_Contract__c, true);
    }

    // --- Prepare Email per Ops Rep ---
    for (String SendEmailTo : mapContbyOps.keySet()) {
        String emailbody = '<p><b>Contracts affected:</b></p>';
        emailbody += '<table border="1" cellpadding="5" cellspacing="0" style="border-collapse:collapse;">' +
                     '<tr style="background-color:#f2f2f2;">' +
                     '<th>Contract</th><th>Account Name</th><th>Franchise Name</th><th>Sales Rep Name</th><th>Start Date</th><th>End Date</th></tr>';

        Boolean hasClipper = false;
        Boolean hasValpak = false;

        for (Contract cont : mapContbyOps.get(SendEmailTo)) {
            String Recordlink = URL.getOrgDomainUrl().toExternalForm() + '/' + cont.Id;
            emailbody += '<tr>' +
                         '<td><a href=' + Recordlink + '>' + cont.ContractNumber + '</a></td>' +
                         '<td>' + cont.Account.Name + '</td>' +
                         '<td>' + cont.Account.ZVP_Franchise__r.Name + '</td>' +
                         '<td>' + cont.Account.Owner.Name + '</td>' +
                         '<td>' + cont.StartDate + '</td>' +
                         '<td>' + cont.EndDate + '</td>' +
                         '</tr>';

            // Determine CC based on brand logic
            if (contractHasClipper.containsKey(cont.Id) && !contractHasValpak.containsKey(cont.Id))
                hasClipper = true;
            else
                hasValpak = true; // either mixed or all valpak
        }
        emailbody += '</table><br/>';

        // --- Job Mail Date Changes ---
        emailbody += '<p><b>Job Mail Date Changes:</b></p>';
        emailbody += '<table border="1" cellpadding="5" cellspacing="0" style="border-collapse:collapse;">' +
                     '<tr style="background-color:#f2f2f2;">' +
                     '<th>Job</th><th>Old Mail Date</th><th>New Mail Date</th></tr>';
        for (ZVP_Job__c j : jobs) {
            ZVP_Job__c oldLine = (ZVP_Job__c) oldMap.get(j.id);
            emailbody += '<tr>' +
                         '<td>' + j.Name + '</td>' +
                         '<td>' + oldLine.ZVP_MailDate__c + '</td>' +
                         '<td>' + j.ZVP_MailDate__c + '</td>' +
                         '</tr>';
        }
        emailbody += '</table>';
        emailbody = emailbody.replaceAll('00:00:00', '');

        // --- Set CC Email based on contract brands ---
        String ccEmail;
        if (hasClipper && !hasValpak)
            ccEmail = System.Label.Franchise_Operations_Clipp_Email;
        else
            ccEmail = System.Label.Franchise_Operations_C_And_D_Email;

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setSenderDisplayName('Salesforce CRM');
        mail.setReplyTo('salesforcecrm@valpak.com');
        mail.setToAddresses(new List<String>{SendEmailTo});
        mail.setCcAddresses(new List<String>{ccEmail});
        mail.setSubject('[' + Util.GetEnvironment() + '] - Contracts affected due to Job Mail date Change');
        mail.setHtmlBody(emailbody);
        lstmail.add(mail);
    }

    if (!lstmail.isEmpty()) {
        Messaging.sendEmail(lstmail);
    }
}

//---------------------------------------------------------------------------//

        public void update_OPS_Invoice_Job(List<ZVP_Job__c> jobs){

                set<Id> jobIds = new set<Id>();
                jobIds = CPQ_Utils.getIdSetFromList(jobs, 'Id');

                //get impacted order product summaries
                list<ZVP_Order_Product_Summary__c> ops = new list<ZVP_Order_Product_Summary__c>([SELECT Id, ZVP_Origin_Order_Product__r.OrderId
                                                                                                FROM ZVP_Order_Product_Summary__c
                                                                                                WHERE ZVP_Invoice_Job__c IN :jobIds]);
                                
                
                if(ops.size()>0){
                        //trigger order to be picked up for OPS logic 
                        set<Id> orderIds = CPQ_Utils.getIdSetFromList(ops, 'ZVP_Origin_Order_Product__r.OrderId');
                        list<Order> ordList = new list<Order>([SELECT ID FROM Order WHERE Id IN :orderIds]);
                        update ordList;
                }

        }



    }   // Oppt Trigger Handler