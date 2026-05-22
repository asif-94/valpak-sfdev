/**
 * Created by akantipu on 6/1/2020.
 */
public without sharing class  JobNtaTriggerHandler extends TriggerHandler{

//------------------ Constructor---------------------------------------------//
        public JobNtaTriggerHandler() {

        }

//------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('JobNtaTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);


        }


//------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('JobNtaTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('JobNtaTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }


//------------------ before delete---------------------------------------------//
        protected override void beforedelete() {
            //  System.debug('JobNtaTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
            //   System.debug('JobNtaTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }


//------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('JobNtaTriggerHandler afterinsert() Trigger.old: ' + Trigger.old);
        }

//------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('JobNtaTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('JobNtaTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
            List<ZVP_JobNTA__c> lstjnsdel = new List<ZVP_JobNTA__c>();
            // Find any Quotes that has Distribution with Job/NTA Deleted
            List<ZVP_JobNTA__c> jndels = CPQ_Utils.findRecsWithChangedValues(Trigger.new,Trigger.oldMap,'ZVP_Delete_Flag__c');
            if ( jndels.size() > 0)  {
                lstjnsdel.addall(jndels);
                
            }
            // Find any Job NTA Proj Qty Change to Update the Draft Quotes
            //List<ZVP_JobNTA__c> jnqtychgs = CPQ_Utils.findRecsWithChangedValues(Trigger.new,Trigger.oldMap,'ZVP_Projected_Quantity__c');
            List<ZVP_JobNTA__c> jnqtychgs = New List<ZVP_JobNTA__c>();
            
           for (Integer i = 0; i < Trigger.new.size(); i++) {
            ZVP_JobNTA__c newJobNTA = (ZVP_JobNTA__c) Trigger.new[i];
            ZVP_JobNTA__c oldJobNTA = (ZVP_JobNTA__c) Trigger.old[i];

            Decimal oldQty = oldJobNTA.ZVP_Projected_Quantity__c;
            Decimal newQty = newJobNTA.ZVP_Projected_Quantity__c;
           System.debug('Old Qty..: ' + oldQty + ', New Qty...: ' + newQty);
            if (oldQty != null && newQty != null && oldQty != 0 && newQty != oldQty) {
                Decimal percentChange = ((newQty - oldQty).abs() / oldQty) * 100;

                if (percentChange >= 10) {
                    jnqtychgs.add(newJobNTA);
                    if (percentChange > 10)
                    System.debug('⚠️ Quantity change >= 10% for record Id: ' + newJobNTA.Id + 
                                 ' | Old Quantity: ' + oldQty + 
                                 ' | New Quantity: ' + newQty + 
                                 ' | Change: ' + percentChange + '%');
                }
            }   // Not Null
            }   // For all New JNs
 
       
            if ( jnqtychgs.size() > 0)  {
            
                 update_Quotes_Distribution(jnqtychgs, 'Qty Changes');
                 Send_Email_JobNTA_Quantity_Change(jnqtychgs, Trigger.oldMap); // CP: 335.23. JobNTA changes for Clipp Products on Accepted Quotes Send Email to Ops
               
            }
            if ( lstjnsdel.size() > 0){
                update_Quotes_Distribution(lstjnsdel, 'Delete JobNTA(s)');
            }
                
            }


//------------------ after delete---------------------------------------------//
        protected override void afterdelete() {
            //    System.debug('JobNtaTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
            //    System.debug('JobNtaTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
        }


//------------------ after undelete------------------------------------------//
        protected override void afterundelete() {
            //   System.debug('JobNtaTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
            //   System.debug('JobNtaTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }
//---------------------------------------------------------------------------//

    private  void update_Quotes_Distribution(List<ZVP_JobNTA__c> jobntas, String source){
        
        // Find Job NTA Ids
        if ( jobntas.size() == 0) return;
        Set<Id> jobntaIds = CPQ_Utils.getIdSetFromList(jobntas,'Id');
        system.debug('Job NTAs Qty Change/Del:' + jobntaIds);
        // Find SLH from Job NTA Selections
        List<ZVP_Job_NTA_Selection__c> jobNTASels = [select Id,
                ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
        from ZVP_Job_NTA_Selection__c
        where ZVP_JobNTA__c in :jobntaIds
        and ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c <> null];

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(jobNTASels,'ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c');
        if ( slhIds.size() == 0) return;

        // Find Quotes
        List<SBQQ__QuoteLine__c> qls = [select Id, SBQQ__Quote__c
                from SBQQ__QuoteLine__c
            where ZVP_Sales_Line_Header__c in :slhIds];
        Set<Id> qtIds = CPQ_Utils.getIdSetFromList(qls,'SBQQ__Quote__c');
        if ( qtIds.size() == 0) return;
        system.debug('JOb NTA Changes -> Update Qts:' + qtIds);

        BatchUpdate_Quotes_Distribution bProcess = new BatchUpdate_Quotes_Distribution(source,
                                                    qtIds, slhIds);
        Database.executeBatch(bProcess,1);
    }
private void Send_Email_JobNTA_Quantity_Change(List<ZVP_JobNTA__c> jnQtyChanges, Map<Id, SObject> oldMap) {
    System.debug('Number of NTAs changed: ' + jnQtyChanges.size());
    if (jnQtyChanges.isEmpty()) return;
    // Collect Job IDs from changed NTAs
    Set<Id> jobIds = new Set<Id>();
    for (ZVP_JobNTA__c jn : jnQtyChanges) {
        if (jn.ZVP_Job__c != null) jobIds.add(jn.ZVP_Job__c);
    }
    if (jobIds.isEmpty()) return;

    // Query parent Jobs for brand info
    Map<Id, ZVP_Job__c> jobMap = new Map<Id, ZVP_Job__c>(
        [SELECT Id, Name, ZVP_is_Clipper_Magazine__c, ZVP_MailDate__c,
                ZVP_Franchise__r.ZVP_Franchise_Display_Name__c
         FROM ZVP_Job__c
         WHERE Id IN :jobIds]
    );

    // Query Job NTA Selections to get SLH IDs
    List<ZVP_Job_NTA_Selection__c> jobNTASels = [
        SELECT Id, ZVP_JobNTA__c, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
        FROM ZVP_Job_NTA_Selection__c
        WHERE ZVP_JobNTA__c IN :jnQtyChanges
          AND ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c != null
    ];

    Set<Id> slhIds = new Set<Id>();
    for (ZVP_Job_NTA_Selection__c sel : jobNTASels) {
        slhIds.add(sel.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c);
    }
    if (slhIds.isEmpty()) return;

    // Map Contracts by Ops Rep email
    Map<String, List<Contract>> mapContByOps = new Map<String, List<Contract>>();
    List<Contract> contracts = [
        SELECT Id, ContractNumber, Account.Name, Account.ZVP_Franchise__c, 
               Account.ZVP_Franchise__r.Name, Account.Owner.Name,
               StartDate, EndDate, Account.ZVP_Franchise__r.ZVP_Ops_Rep_Assigned__r.Email
        FROM Contract
        WHERE Id IN (
            SELECT SBQQ__Contract__c 
            FROM SBQQ__Subscription__c 
            WHERE ZVP_Sales_Line_Header__c IN :slhIds
        )
        AND Account.ZVP_Franchise__r.ZVP_Ops_Rep_Assigned__c != null
    ];

    for (Contract cont : contracts) {
        String email = cont.Account.ZVP_Franchise__r.ZVP_Ops_Rep_Assigned__r.Email;
        if (!mapContByOps.containsKey(email)) mapContByOps.put(email, new List<Contract>());
        mapContByOps.get(email).add(cont);
    }

    if (mapContByOps.isEmpty()) return;

    // Determine contract brand logic
    Map<Id, Boolean> contractHasClipper = new Map<Id, Boolean>();
    Map<Id, Boolean> contractHasValpak = new Map<Id, Boolean>();
    Set<Id> contractIds = new Set<Id>();
    for (Contract c : contracts) contractIds.add(c.Id);

    // Query Sales Distributions with child Job NTA Selections to get Job flags
  List<ZVP_Sales_Distribution__c> distributions = [
        SELECT Id, ZVP_Contract__c, ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c
        FROM ZVP_Sales_Distribution__c
        WHERE ZVP_Contract__c IN :contractIds
    ];
system.debug('distributions...'+distributions);
    for (ZVP_Sales_Distribution__c dist : distributions) {
        Boolean isClipper = dist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c;
        if (isClipper) contractHasClipper.put(dist.ZVP_Contract__c, true);
        else contractHasValpak.put(dist.ZVP_Contract__c, true);
    }

    // Prepare emails per Ops Rep
    List<Messaging.SingleEmailMessage> lstMail = new List<Messaging.SingleEmailMessage>();
    for (String sendEmailTo : mapContByOps.keySet()) {
        String emailBody = '<p><b>Contracts affected:</b></p>';
        emailBody += '<table border="1" cellpadding="5" cellspacing="0" style="border-collapse:collapse;">' +
                     '<tr style="background-color:#f2f2f2;">' +
                     '<th>Contract</th><th>Account Name</th><th>Franchise Name</th><th>Sales Rep</th>' +
                     '<th>Start Date</th><th>End Date</th></tr>';

        Boolean hasClipper = false;
        Boolean hasValpak = false;

        for (Contract cont : mapContByOps.get(sendEmailTo)) {
            String recordLink = URL.getOrgDomainUrl().toExternalForm() + '/' + cont.Id;
            emailBody += '<tr>' +
                         '<td><a href="' + recordLink + '">' + cont.ContractNumber + '</a></td>' +
                         '<td>' + cont.Account.Name + '</td>' +
                         '<td>' + cont.Account.ZVP_Franchise__r.Name + '</td>' +
                         '<td>' + cont.Account.Owner.Name + '</td>' +
                         '<td>' + cont.StartDate + '</td>' +
                         '<td>' + cont.EndDate + '</td>' +
                         '</tr>';

            // Brand logic
            if (contractHasClipper.containsKey(cont.Id) && !contractHasValpak.containsKey(cont.Id))
                hasClipper = true;
            else
                hasValpak = true; // mixed or all valpak
        }
        emailBody += '</table><br/>';

        // Job NTA Quantity Changes table
        emailBody += '<p><b>Job NTA Quantity Changes:</b></p>';
        emailBody += '<table border="1" cellpadding="5" cellspacing="0" style="border-collapse:collapse;">' +
                     '<tr style="background-color:#f2f2f2;">' +
                     '<th>Job NTA</th><th>Job Name</th><th>Mail Date</th><th>Market</th>' +
                     '<th>Old Quantity</th><th>New Quantity</th></tr>';

        for (ZVP_JobNTA__c jn : jnQtyChanges) {
            ZVP_Job__c job = jobMap.get(jn.ZVP_Job__c);
            ZVP_JobNTA__c oldJN = (ZVP_JobNTA__c) oldMap.get(jn.Id);
            if (oldJN == null) continue;

            String mailDate = (job != null) ? String.valueOf(job.ZVP_MailDate__c).replace('00:00:00','') : 'N/A';
            String market = (job != null && job.ZVP_Franchise__r != null) ? job.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c : 'N/A';

            emailBody += '<tr>' +
                         '<td>' + jn.Name + '</td>' +
                         '<td>' + ((job != null) ? job.Name : 'N/A') + '</td>' +
                         '<td>' + mailDate + '</td>' +
                         '<td>' + market + '</td>' +
                         '<td>' + oldJN.ZVP_Projected_Quantity__c + '</td>' +
                         '<td>' + jn.ZVP_Projected_Quantity__c + '</td>' +
                         '</tr>';
        }
        emailBody += '</table>';

        // CC Email based on brand logic
        String ccEmail = (hasClipper && !hasValpak) ? System.Label.Franchise_Operations_Clipp_Email
                                                    : System.Label.Franchise_Operations_C_And_D_Email;

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setSenderDisplayName('Salesforce CRM');
        mail.setReplyTo('salesforcecrm@valpak.com');
        mail.setToAddresses(new List<String>{sendEmailTo});
        mail.setCcAddresses(new List<String>{ccEmail});
        mail.setSubject('[' + Util.GetEnvironment() + '] - Contracts affected due to Job NTA Quantity Change');
        mail.setHtmlBody(emailBody);

        lstMail.add(mail);
    }

    if (!lstMail.isEmpty()) {
        Messaging.sendEmail(lstMail);
        System.debug('Emails sent for Job NTA Quantity Changes. Total: ' + lstMail.size());
    }
}

    

    }   // Oppt Trigger Handler