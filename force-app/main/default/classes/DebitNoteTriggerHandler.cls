public class DebitNoteTriggerHandler extends TriggerHandler {
/* -----------------------------------------------------------------------------------------
 * Author: Jessi Waldon
 * Created: 2019
 * Purpose: To automatically create debit note lines when a debit note line is created
 * Change Log:
 *
 * 8/16/19  Moved Adjustment Type 'Remove Incorrect Payment' to AR Clearing 
 *          Start and End Date on Debit Lines based on Debit Note Date
 * 
 * 9/3/19 updates only take place if source action is 'Manual' to avoid conflict with managed package
 -----------------------------------------------------------------------------------------
 */
	//overrides
    protected override void beforeInsert(){
        //validate backdating
        //check if date is in past
        List<blng__debitNote__c> debitNotes = new List<blng__debitNote__c>();
        for(sObject sobj : Trigger.new){
            blng__debitNote__c dn = (blng__debitNote__c)sobj;
            if(dn.blng__DebitNoteDate__c < system.today()) debitNotes.add(dn);
        }
        if(debitNotes.size()>0) validateDnBackdate(debitNotes);
    }
    
    protected override void beforeUpdate(){
        //validate backdating
        //check if date is in past on date change and post
        List<blng__debitNote__c> debitNotes = new List<blng__debitNote__c>();
        for(sObject sobj : Trigger.new){
            blng__debitNote__c dn = (blng__debitNote__c)sobj;
            blng__debitNote__c oldLine = (blng__debitNote__c) Trigger.oldMap.get(dn.id);
            if(dn.blng__DebitNoteDate__c != oldLine.blng__DebitNoteDate__c && dn.blng__DebitNoteDate__c < system.today()){ 
                    debitNotes.add(dn);
            } else if(dn.blng__Status__c != oldLine.blng__Status__c && dn.blng__Status__c == 'Posted' && dn.blng__DebitNoteDate__c < system.today()){
                debitNotes.add(dn);
            }
        }
        if(debitNotes.size()>0) validateDnBackdate(debitNotes);
    }
    
    protected override void afterInsert() {
        System.debug('DebitNoteTriggerHandler afterInsert()');
        insertDebitNoteLine();
    }
    protected override void afterUpdate() {
        System.debug('DebitNoteTriggerHandler afterUpdate()');
        updateDebitNoteLine();
    }
       
    @TestVisible
    private void insertDebitNoteLine(){
        List<blng__debitNote__c> debitNotes = new List<blng__debitNote__c>([Select Id, blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id, blng__DebitNoteDate__c, 
                                                                               ZVP_Amount__c, blng__DebitNoteSourceAction__c, ZVP_Debit_Adjustment_Type__c  
                                                                               FROM blng__debitNote__c WHERE Id in: Trigger.newMap.keyset()]);
        
        //Creating empty lists for Debit Notes and Debit Note Lines to Insert
        //List<blng__debitNote__c> debitNotes = (List<blng__DebitNote__c>)Trigger.new;
        List<blng__DebitNoteLine__c> debitNoteLinesToInsert = new List<blng__debitNoteLine__c>();
        
        //Looping through Debit notes
        for(blng__DebitNote__c debitNote : debitNotes){
            
        //Determining what the Debit Note Line Product should be based on the Debit Note adjustment type    
        if(debitNote.blng__DebitNoteSourceAction__c == 'Manual'){
            	Valpak__c vpc = Valpak__c.getOrgDefaults();
            	blng__DebitNoteLine__c debitNoteline = new blng__DebitNoteLine__c();
            	debitNoteline.blng__DebitNote__c = debitNote.Id; 
            	debitNoteline.blng__StartDate__c = debitNote.blng__DebitNoteDate__c;
            	debitNoteline.ZVP_Effective_Date__c = debitNote.blng__DebitNoteDate__c;
                debitNoteline.blng__EndDate__c = debitNote.blng__DebitNoteDate__c; 
               	debitNoteline.blng__LegalEntity__c = debitNote.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id;
           		debitNoteline.blng__Subtotal__c = debitNote.ZVP_Amount__c;
            
            	SetDebitNoteLineProduct(debitNote, debitNoteline, vpc);
            
            	//Lines that should be added
                debitNoteLinesToInsert.add(debitNoteline);                  
            } 
         }//end for loop  
        
        	//If there is more than one debit note line then insert debit note lines
        if(debitNoteLinesToInsert.size() > 0) {  
            System.debug('debitNoteLinesToInsert: ' + debitNoteLinesToInsert);  
            insert debitNoteLinesToInsert;  
        } 
    }
               
	@TestVisible
    private void updateDebitNoteLine(){
    
        //Creating an empty list of Debit Note Lines
     	List<blng__DebitNoteLine__c> debitNoteLines = new List<blng__DebitNoteLine__c>();  
     
	    Valpak__c vpc = Valpak__c.getOrgDefaults();
        
        debitNoteLines = [ SELECT blng__DebitNoteLineDate__c, blng__Subtotal__c, blng__DebitNote__c, blng__Product__c 
                                FROM blng__DebitNoteLine__c 
                                WHERE blng__DebitNote__c IN : trigger.newMap.keySet() ];
        
        //If the Debit Note Lines are greater than Zero update the Debit Note Line Date, Amount, and Product based on the Debit Note
        if ( debitNoteLines.size() > 0 ) {  
            for ( blng__DebitNoteLine__c debitNoteLine : debitNoteLines) {              
                blng__DebitNote__c debitNote = ((Map<Id, blng__DebitNote__c>)trigger.newMap).get(debitNoteLine.blng__DebitNote__c);
                //Only make updates is the Source Action is 'Manual' 
                if(debitNote.blng__DebitNoteSourceAction__c == 'Manual'){
                debitNoteLine.blng__DebitNoteLineDate__c = debitNote.blng__DebitNoteDate__c;  
                debitNoteLine.blng__Subtotal__c = debitNote.ZVP_Amount__c;            
                debitNoteLine.blng__StartDate__c = debitNote.blng__DebitNoteDate__c; 
                debitNoteLine.ZVP_Effective_Date__c = debitNote.blng__DebitNoteDate__c;
                debitNoteLine.blng__EndDate__c = debitNote.blng__DebitNoteDate__c;

                SetDebitNoteLineProduct(debitNote, debitNoteLine, vpc);
                }//End of if Source Action is 'Manual'
            } 
        } 

        update debitNoteLines;  
    }
    
    private void SetDebitNoteLineProduct(blng__DebitNote__c debitNote, blng__DebitNoteLine__c debitNoteline, Valpak__c vpc) {
        switch on debitNote.ZVP_Debit_Adjustment_Type__c {
            when 'NSF Remove Payment', 'Refunds - Payment', 'Remove Incorrect Payment', 'Remove Payment' /*, 'Chargeback'*/ {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Billing_AR_Clearing__c);
            }
            when 'Misc Debit','Finance Charge (DB)','VBC Debit' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Clearing_Account_Other__c);
            } when 'Go-Live Balance Increase' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_No_Revenue_Adjustment__c);
            }
            //CP - Update on 8/8/2025-23. Adjustment GL Updates for Credits and Debits
            when 'Sales Price Increase','Small Balance Adjustment','Quote Entry Error' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Discounts_Returns_Allowances__c);
            }
            //CP - Update on 8/8/2025-23. Adjustment GL Updates for Credits and Debits
            when 'Collection Agency Fee Added','NSF Fee' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Collection_Fees__c);
            }
            //CP - Update on 8/8/2025-23. Adjustment GL Updates for Credits and Debits
            when 'Bad Debt Collection','Remove from Collections' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Allow_for_Doubtful_Accounts_PC_Req__c);
            }
            when 'Exchange Rate - Increase Amount Received', 'Intercompany Credit' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Accrued_Intermarket_Fees_Payable__c);
            }
            when 'Sales Tax Increase' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Sales_Tax__c);
            }
            when 'Reverse LF Site Discount'{
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_LF_Site_Discount__c);
            }
             when 'FAD Proceeds','Unsold Certs Adjustment' {
                debitNoteline.blng__Product__c = id.valueOf(vpc.ZVP_Clearing_Account_FAD_CCC__c);
            }
            
        }
    }
    
    
    public void validateDnBackdate(List<blng__DebitNote__c> debitNotes){
        //Note should be 1 DN at a time as user manually enters
        
        //get account info
        set<Id> acctIds = CPQ_utils.getIdSetFromList(debitNotes, 'blng__Account__c');       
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
            for(blng__DebitNote__c dn : debitNotes){
                Id dnLegalEnt = accountMap.get(dn.blng__Account__c).ZVP_Franchise__r.ZVP_Legal_Entity__r.Id;
                Boolean openPeriod = false;

                for(blng__FinancePeriod__c fp : openPeriods){
                    if(openPeriods.size()>0 && dnLegalEnt == fp.blng__LegalEntity__c 
                        && fp.blng__PeriodStartDate__c <= dn.blng__DebitNoteDate__c 
                        && dn.blng__DebitNoteDate__c <= fp.blng__PeriodEndDate__c){
                        //period is open 
                        system.debug('open period found');  
                    	openPeriod = true;
                        dn.blng__BillingFinancePeriod__c = fp.Id;
                        break;
                    }
                }
                if(openPeriod == false) dn.addError('Finance Period is closed for this date.');
            }

    }

}