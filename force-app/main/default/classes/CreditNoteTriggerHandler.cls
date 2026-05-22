public class CreditNoteTriggerHandler extends TriggerHandler{  

    /* -----------------------------------------------------------------------------------------  
    
    * Author: Jessi Waldon
    * Created: 2019
    * Purpose: To automatically create credit note lines when a credit note line is created
    
    * Change Log:  
    
    * Moved Adjustment Type 'Add Correct Payment' to Product AR Clearing and allowed for updates to the 
    Start and End Date on Credit Lines based on Credit Note Date- Sprint 188 STT - Update Adjustment Types Related to Misapplied Payments   
    
    * 9/3/19 updates only take place if source action is 'Manual' to avoid conflict with managed package and converting negative lines  
    
    *  
    -----------------------------------------------------------------------------------------  
    
    
    */  
    
        //overrides  
        protected override void beforeInsert(){
            //validate backdating
            //check if date is in past
            List<blng__CreditNote__c> creditNotes = new List<blng__CreditNote__c>();
            for(sObject sobj : Trigger.new){
                blng__CreditNote__c cn = (blng__CreditNote__c)sobj;
                if(cn.blng__CreditNoteDate__c < system.today()) creditNotes.add(cn);
            }
            if(creditNotes.size()>0) validateCnBackdate(creditNotes);
        }
        
        protected override void beforeUpdate(){
            System.debug('CreditNoteTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('CreditNoteTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
            //validate backdating
            //check if date is in past on date change and post
            List<blng__CreditNote__c> creditNotes = new List<blng__CreditNote__c>();
            for(sObject sobj : Trigger.new){
                
                blng__CreditNote__c cn = (blng__CreditNote__c)sobj;
                blng__CreditNote__c oldLine = (blng__CreditNote__c) Trigger.oldMap.get(cn.id);
                if( cn.blng__CreditNoteDate__c != oldLine.blng__CreditNoteDate__c && cn.blng__CreditNoteDate__c < system.today()) {
                        creditNotes.add(cn);
                } else if(cn.blng__Status__c != oldLine.blng__Status__c && cn.blng__Status__c == 'Posted' && cn.blng__CreditNoteDate__c < system.today()){
                    creditNotes.add(cn);
                }

                    
            }
            if(creditNotes.size()>0) validateCnBackdate(creditNotes);
        }
        
        protected override void afterInsert() {
            System.debug('CreditNoteTriggerHandler afterInsert()');
            insertCreditNoteLine();
        }  
    
        protected override void afterUpdate() {
            System.debug('CreditNoteTriggerHandler afterUpdate()');
            updateCreditNoteLine();
        }
    
        @TestVisible  
        private void insertCreditNoteLine(){
            List<blng__creditNote__c> creditNotes = new List<blng__creditNote__c>([Select Id, blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id, blng__CreditNoteDate__c, 
                                                                                   ZVP_Amount__c, blng__CreditNoteSourceAction__c, ZVP_Credit_Adjustment_Type__c
                                                                                   FROM blng__creditNote__c WHERE Id in: Trigger.newMap.keyset()]);
    
            List<blng__CreditNoteLine__c> creditNoteLinesToInsert = new List<blng__CreditNoteLine__c>(); 
            
            //Looping through credit notes 
            for(blng__CreditNote__c creditNote : creditNotes){
                //Determining what the Credit Note Line Product should be based on the Credit Note adjustment type
                if(creditNote.blng__CreditNoteSourceAction__c == 'Manual'){
                    Valpak__c vpc = Valpak__c.getOrgDefaults();
    
                    blng__CreditNoteLine__c creditNoteLine = new blng__CreditNoteLine__c();
                    creditNoteLine.blng__CreditNote__c = creditNote.Id;
                    creditNoteLine.blng__StartDate__c = creditNote.blng__CreditNoteDate__c;
                    creditNoteLine.blng__EndDate__c = creditNote.blng__CreditNoteDate__c;
                    creditNoteLine.blng__LegalEntity__c = creditNote.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id;
                    creditNoteLine.blng__Subtotal__c = creditNote.ZVP_Amount__c;
                    //creditNoteLine.blng__TaxRule__c = null; // No Tax Rule Req
                    creditNoteLine.blng__TaxStatus__c = 'Completed';    // No Tax Calls and Validations
                    SetCreditNoteLineProduct(creditNote, creditNoteLine, vpc);
                    
                    //Lines that should be added
                    creditNoteLinesToInsert.add(creditNoteLine);                  
                } 
             }//end for loop  
    
              //If there is more than one credit note line then insert credit note lines
            if(creditNoteLinesToInsert.size() > 0) {  
                System.debug('creditNoteLinesToInsert: ' + creditNoteLinesToInsert);  
                insert creditNoteLinesToInsert;  
            } 
        }
    
        @TestVisible
        private void updateCreditNoteLine(){  
            //Creating an empty list of Credit Note Lines
            List<blng__CreditNoteLine__c> creditNoteLines = new List<blng__CreditNoteLine__c>();
            Valpak__c vpc = Valpak__c.getOrgDefaults();
            
            creditNoteLines = [ SELECT blng__CreditNoteLineDate__c, blng__Subtotal__c, blng__CreditNote__c, blng__Product__c
                                    FROM blng__CreditNoteLine__c 
                                    WHERE blng__CreditNote__c IN : trigger.newMap.keySet()];  
      
            //If the Credit Note Lines are greater than Zero update the Credit Note Line Date, Amount, and Product based on the Credit Note
            if (creditNoteLines.size() > 0) {  
                for ( blng__CreditNoteLine__c creditNoteLine : creditNoteLines) {              
                    blng__CreditNote__c creditNote = ((Map<Id, blng__CreditNote__c>)trigger.newMap).get(creditNoteLine.blng__CreditNote__c);
                    //Only make updates is the Source Action is 'Manual' 
                    if (creditNote.blng__CreditNoteSourceAction__c == 'Manual'){
                    creditNoteLine.blng__CreditNoteLineDate__c = creditNote.blng__CreditNoteDate__c;
                    creditNoteLine.blng__Subtotal__c = creditNote.ZVP_Amount__c;            
                    creditNoteLine.blng__StartDate__c = creditNote.blng__CreditNoteDate__c;  
                    creditNoteLine.blng__EndDate__c = creditNote.blng__CreditNoteDate__c;
                    //creditNoteLine.blng__TaxRule__c = null; // No Tax Rule Req
                    //creditNoteLine.blng__TaxStatus__c = 'Completed';    // No Tax Calls and Validations
                    SetCreditNoteLineProduct(creditNote, creditNoteLine, vpc);
                    }//End of if CreditNote Manual
                } 
            } 
            System.debug('creditNoteLines: ' + creditNoteLines); 
            update creditNoteLines;  
        }
        
        private void SetCreditNoteLineProduct(blng__CreditNote__c creditNote, blng__CreditNoteLine__c line, Valpak__c vpc) {
            switch on creditNote.ZVP_Credit_Adjustment_Type__c {
                when 'NSF Add Payment', 'Add Correct Payment', 'Add Payment' /*, 'Reverse Chargeback'*/  {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Billing_AR_Clearing__c);
                }
                when 'Bad Debt Write-Off' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Allow_for_Doubtful_Accounts_PC_Req__c);
                }
                when 'Exchange Rate - Reduce Amount Received', 'Intercompany Credit' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Accrued_Intermarket_Fees_Payable__c);
                }
                when 'Misc Credit', 'Finance Charge (CR)', 'VBC Credit' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Clearing_Account_Other__c);
                }
                when 'Go-Live Balance Reduction' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_No_Revenue_Adjustment__c);
                }
                when 'Barter/Direct Trade' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Trade_Barter_Expense__c);
                }
                //CP - Update on 8/8/2025-23. Adjustment GL Updates for Credits and Debits
                when 'Coupon/Discount', 'Sales Price Decrease', 'Refunds - Invoice','Small Balance Adjustment','Quote Entry Error','Production/ Art Issue','Courtesy Adjustment' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Discounts_Returns_Allowances__c);
                }
                when 'Collection Agency Fee Removed' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Collection_Fees__c);
                }
                when 'Sales Tax Decrease' {
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Sales_Tax__c);
                }
                when 'LF Site Discount'{
                    line.blng__Product__c = id.valueOf(vpc.ZVP_LF_Site_Discount__c);
                }
                //CP - Update on 8/8/2025-23. Adjustment GL Updates for Credits and Debits
                 when 'FAD Proceeds','Unsold Certs Adjustment'{
                    line.blng__Product__c = id.valueOf(vpc.ZVP_Clearing_Account_FAD_CCC__c);
                }
            }
            system.debug('cnl: ' + creditNote.ZVP_Credit_Adjustment_Type__c + ' ' + line.blng__Product__c);
        }
        
        public void validateCnBackdate(List<blng__CreditNote__c> creditNotes){
            //Note should be 1 CN at a time as user manually enters
            
            //get account info
            set<Id> acctIds = CPQ_utils.getIdSetFromList(creditNotes, 'blng__Account__c');       
            Map<Id,Account> accountMap = new Map<Id, Account>([
                SELECT Id, ZVP_Franchise__c, ZVP_Franchise__r.ZVP_Legal_Entity__r.Id
                FROM Account 
                WHERE Id IN: acctIds]);
            set<Id> legalEntIds = new set<Id>();
            for(Id acctId : accountMap.keyset()){
                Account a = accountMap.get(acctId);
                legalEntIds.add(a.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id);
            }
                
                    
            //get open revenue finance periods with start date less than today for affected franchises
            List<blng__FinancePeriod__c> openPeriods = new List<blng__FinancePeriod__c>([
                SELECT Id, blng__PeriodStatus__c, blng__LegalEntity__c, blng__PeriodStartDate__c, blng__PeriodEndDate__c, blng__PeriodType__c
                FROM blng__FinancePeriod__c 
                WHERE blng__PeriodStatus__c = 'Open' AND blng__PeriodStartDate__c < TODAY AND blng__PeriodType__c = 'Revenue' AND blng__LegalEntity__c IN: legalEntIds
                ORDER BY blng__LegalEntity__c, blng__PeriodStartDate__c
            ]);
            
            system.debug('open period count: ' + openPeriods.size());
            
            //check for finance period in list, if yes, then ok, else bubble up error
                for(blng__CreditNote__c cn : creditNotes){
                    Id cnLegalEnt = accountMap.get(cn.blng__Account__c).ZVP_Franchise__r.ZVP_Legal_Entity__r.Id;
                    Boolean openPeriod = false;
                 //   system.debug('credit note Id: ' + cn.Id);
                 //   system.debug('credit note date: ' + cn.blng__CreditNoteDate__c);
                 //   system.debug('credit note legal ent: ' + cnLegalEnt);
                    for(blng__FinancePeriod__c fp : openPeriods){
                   //     system.debug('finance period start date ' + fp.blng__PeriodStartDate__c);
                   //     system.debug('finance period end date ' + fp.blng__PeriodEndDate__c);
                   //     system.debug('finance period legal ent ' + fp.blng__LegalEntity__c); 
                        if(openPeriods.size()>0 && cnLegalEnt == fp.blng__LegalEntity__c 
                            && fp.blng__PeriodStartDate__c <= cn.blng__CreditNoteDate__c 
                            && cn.blng__CreditNoteDate__c <= fp.blng__PeriodEndDate__c){
                            //period is open 
                            system.debug('open period found: ' + fp.Id);  
                            openPeriod = true;
                            cn.blng__BillingFinancePeriod__c = fp.Id;
    
                            break;
                        }
                    }
                    if(openPeriod == false) cn.addError('Finance Period is closed for this date.');
                }
    
    
        }
    }