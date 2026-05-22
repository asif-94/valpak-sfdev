public class bkgjobContractAutoRenewStartBatch implements Database.Batchable<SObject> {
    
 //333.07. Auto Renewal for Select Markets 9/16/2025
 
    private Integer cutoffDays { get; set; }
    private Integer reminderDays;
    // Default  always 5 days
    public bkgjobContractAutoRenewStartBatch() {
        this.cutoffDays = 7; // changed from 5 to 7 9/19 per Adi
        
        // Read reminder days from custom label (default 45 if not set)
        this.reminderDays = (Integer) Math.abs(
            (Label.Contract_AutoRenew_Reminder_Days != null && 
             String.isNotBlank(Label.Contract_AutoRenew_Reminder_Days)) 
            ? Integer.valueOf(Label.Contract_AutoRenew_Reminder_Days) 
            : 45
        );
    }
    
     // for testing, you can pass any cutoff
    public bkgjobContractAutoRenewStartBatch(Integer cutoffOverride) {
        this.cutoffDays = cutoffOverride;
        this.reminderDays = 60;
    }
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query all contracts that meet the base criteria
        return Database.getQueryLocator([
            SELECT Id, EndDate, ZVP_Auto_Renew__c, ZVP_Number_of_Bundles__c,
                   SBQQ__RenewalQuoted__c, ZVP_Renewal_Option__c
            FROM Contract
            WHERE  ZVP_Auto_Renew__c = TRUE
              AND EndDate > TODAY
              AND ZVP_Number_of_Bundles__c > 0
              AND SBQQ__RenewalQuoted__c = FALSE
              AND ZVP_Renewal_Option__c != 'No Renewal Required' 
        ]);
    }
    
    public void execute(Database.BatchableContext bc, List<Contract> scope) {
        Set<Id> contractIds = new Set<Id>();
        for (Contract c : scope) {
            contractIds.add(c.Id);
        }

        // Query aggregate for all Order Product Summaries for this batch
        Map<Id, Date> deadlineMap = new Map<Id, Date>();
        for (AggregateResult ar : [
            SELECT ZVP_Contract__c contractId,
                   MAX(ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Earliest_Order_Deadline__c) maxDeadline
            FROM ZVP_Order_Product_Summary__c
            WHERE ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Earliest_Order_Deadline__c != null AND ZVP_Contract__c IN :contractIds
            //WHERE ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Earliest_Order_Deadline__c != null AND ZVP_Contract__c ='800O300000ZtLipIAF'
              AND ZVP_Quantity__c > 0
            GROUP BY ZVP_Contract__c
        ]) {
            Datetime dt = (Datetime) ar.get('maxDeadline');
            if (dt != null) {
                deadlineMap.put((Id) ar.get('contractId'), dt.date());
            }
            
        }

        List<Contract> updates = new List<Contract>();
        Date today = Date.today();
        Date cutoff = today.addDays(cutoffDays);

        for (Contract contractRec : scope) {
            Date maxDeadline = deadlineMap.get(contractRec.Id);
            system.debug('Capture Dates: Cutoff'+cutoff +'Maxdeadline:'+maxDeadline);
           /* if (maxDeadline != null && maxDeadline <= cutoff) {
                contractRec.SBQQ__RenewalQuoted__c = true;
                contractRec.ZVP_Renewal_Option__c = 'Renew With Distribution';
                updates.add(contractRec);
            }*/
            
            if (maxDeadline != null) {
                // Set Auto Renewal Date
                contractRec.ZVP_Auto_Renewal_Date__c = maxDeadline.addDays(-cutoffDays);
                
                //  Prepare for renewal if deadline <= cutoff (7 days from today)
                if (maxDeadline <= cutoff) {
                    contractRec.SBQQ__RenewalQuoted__c = true;
                    contractRec.ZVP_Renewal_Option__c = 'Renew With Distribution';
                }
                
                updates.add(contractRec);
            }
            
            
        }

        if (!updates.isEmpty()) {
            update updates;
        }
    }

    public void finish(Database.BatchableContext bc) {
        // send reminder emials
        Date reminderDate = Date.today().addDays(reminderDays);
        
        // Query contracts whose Auto Renewal Date is exactly 45 (label) days ahead
        List<Contract> contractsToRemind = [
            SELECT Id, ContractNumber, ZVP_Auto_Renewal_Date__c, Account.Name,
                   Account.ZVP_External_ID__c, Account.ZVP_Franchise__r.Name,
                   Account.ZVP_Franchise__r.ZVP_Regional_Sales_Associate__r.Email,
                   StartDate, EndDate, ZVP_Auto_Renew_Reminder_Sent__c
            FROM Contract
            WHERE ZVP_Auto_Renewal_Date__c = :reminderDate AND
              ZVP_Auto_Renew_Reminder_Sent__c = FALSE
              AND ZVP_Auto_Renew__c = TRUE 
        ];
        if (contractsToRemind.isEmpty()) {
            return;
        }
        
        if (!contractsToRemind.isEmpty()) {
         
            Map<String, List<Contract>> emailToContracts = new Map<String, List<Contract>>();

            // Group contracts per regional sales associate
            for (Contract c : contractsToRemind) {
                String email = c.Account.ZVP_Franchise__r.ZVP_Regional_Sales_Associate__r.Email;
                if (String.isNotBlank(email)) {
                    if (!emailToContracts.containsKey(email)) {
                        emailToContracts.put(email, new List<Contract>());
                    }
                    emailToContracts.get(email).add(c);
                }
            }

            // Send grouped emails
            for (String emailAddr : emailToContracts.keySet()) {
                String subject = 'Contract Auto Renewal Reminder';
                String body = '';
                
                body += '*** Contract Auto Renewal Reminder ***\n\n';
                body += 'The following contract(s) are scheduled for auto renewal within ' 
                    + reminderDays + ' days.\n\n';
                body += '--------------------------------------------------------------------------------------------\n';
                body += 'Contract # | Renewal Date | Account | Ext Id | Market | Start Date | End Date\n';
                body += '--------------------------------------------------------------------------------------------\n';
                
                for (Contract c : emailToContracts.get(emailAddr)) {
                    body += c.ContractNumber + ' | ' +
                        (c.ZVP_Auto_Renewal_Date__c != null ? String.valueOf(c.ZVP_Auto_Renewal_Date__c) : 'N/A') + ' | ' +
                        c.Account.Name + ' | ' +
                        c.Account.ZVP_External_ID__c + ' | ' +
                        c.Account.ZVP_Franchise__r.Name + ' | ' +
                        c.StartDate + ' | ' +
                        c.EndDate + '\n';
                    c.ZVP_Auto_Renew_Reminder_Sent__c = TRUE;
                }
                
                body += '----------------------------------------------------------------------------------------------\n';
             
               body = body.replaceAll('00:00:00', '');
                
                Util.sendMail(emailAddr, subject, body);
            }

            // Mark contracts as reminder sent
            update contractsToRemind;
        }
        
        
        
    }
}