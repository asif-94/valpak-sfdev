/***************************************************************************
 * Name: 
 * Purpose: Create SF payments from Chargent transactions
 * Change Log:
 * 10/08/18		Austin Turner	Created
 * 09/17/19		Elle Baird		Added create SFB refund on insert
 * 10/18/19		Elle Baird		Added voidAchAuthorizationsFuture
 * 02/11/2020	Elle Baird		Exclude 0.01 charges/ voids for new ACH via wizard
 * 07/21/2020	Elle Baird		Auto void 1.00 authorization transactions
 * 02/21/2022	Elle Baird		New Bank Account payment method logic and removed sharing for site guest user
 ***************************************************************************/

public without sharing class Billing_ChargentTransactionTrgHandler extends TriggerHandler {

    /**
     * Used to store the accounts for thr transactions
     * This is static and is used across invocations from the same transaction
     */
//    private static Map<Id, Account> transAccountMap;

    public Billing_ChargentTransactionTrgHandler() {

        fill_missing_fields(Trigger.New);
    }
    
    
    // overrides
    protected override void beforeInsert() {
		/*
        //Billing Enabled
        List<ChargentOrders__Transaction__c> transactionWithBillingEnabled = CPQ_Utils.findRecsWithMatchingValue(Trigger.new, 'ZVP_Franchise_Using_Billing__c', true);
        //Not 0.01 - used for consent wizard
        List<ChargentOrders__Transaction__c> nonConsentApprovedTransactions = CPQ_Utils.findRecsWithNonMatchingValue(transactionWithBillingEnabled, 'ChargentOrders__Amount__c', 0.01);
        //Approved
        List<ChargentOrders__Transaction__c> approvedTransactions = CPQ_Utils.findRecsWithMatchingValue(nonConsentApprovedTransactions, 'ChargentOrders__Response_Status__c', CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED);                   
        //Charge
        List<ChargentOrders__Transaction__c> chargeTransactions = CPQ_Utils.findRecsWithMatchingValue(approvedTransactions, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE);
	*/
        //SFB, not 0.01, approved charge, ACH and CC
        List<ChargentOrders__Transaction__c> chargeTransactions = new list<ChargentOrders__Transaction__c>();
        for(ChargentOrders__Transaction__c trans : (List<ChargentOrders__Transaction__c>)Trigger.new){
            if(trans.ZVP_Franchise_Using_Billing__c == true && trans.ChargentOrders__Amount__c <> 0.01 
            && trans.ChargentOrders__Response_Status__c == CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED 
            && trans.ChargentOrders__Type__c == CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE
            && (trans.ChargentOrders__Payment_Method__c == 'Check' || trans.ChargentOrders__Payment_Method__c == 'Bank Account' || trans.ChargentOrders__Payment_Method__c == 'Credit Card')){
                chargeTransactions.add(trans);
            }
        }
                
        if(!chargeTransactions.isEmpty()) {
            setSourceConsent(chargeTransactions);
        }
    }
    
    protected override void beforeUpdate() {

    }
    
    protected override void afterInsert() {
        //System.debug('Billing_ChargentTransactionTrgHandler.afterInsert(): ');
		
        //Billing Enabled
        List<ChargentOrders__Transaction__c> transactionWithBillingEnabled = CPQ_Utils.findRecsWithMatchingValue(Trigger.new, 'ZVP_Franchise_Using_Billing__c', true);
        //Not 0.01 - used for consent wizard
        List<ChargentOrders__Transaction__c> nonConsentApprovedTransactions = CPQ_Utils.findRecsWithNonMatchingValue(transactionWithBillingEnabled, 'ChargentOrders__Amount__c', 0.01);
        //Approved
        List<ChargentOrders__Transaction__c> approvedTransactions = CPQ_Utils.findRecsWithMatchingValue(nonConsentApprovedTransactions, 'ChargentOrders__Response_Status__c', CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED);                   
        //Charge
        List<ChargentOrders__Transaction__c> chargeTransactions = CPQ_Utils.findRecsWithMatchingValue(approvedTransactions, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE);
		//Log Reversal Refund - Other refunds handled by after update
        List<ChargentOrders__Transaction__c> refundTransactions = CPQ_Utils.findRecsWithMatchingValue(approvedTransactions, 'ChargentOrders__Gateway_ID__c', 'Reversal');	
		
        if(!chargeTransactions.isEmpty()) {
            createSalesforceBillingPayments(chargeTransactions);
        }
        
        if(!refundTransactions.isEmpty()) { refundSalesforceBillingPayments(refundTransactions);
        }
        
    //VOID authorizations used to tokenize a card
    //ACH fake authorization - charge 0.01 then automatically void
    //CC $1 authorization
    
        //Approved
        List<ChargentOrders__Transaction__c> approvedTransactions2 = CPQ_Utils.findRecsWithMatchingValue(Trigger.new, 'ChargentOrders__Response_Status__c', CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED);                   
        //Charge
        List<ChargentOrders__Transaction__c> chargeTransactionsACH = CPQ_Utils.findRecsWithMatchingValue(approvedTransactions2, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE);
        //Check payment method
        List<ChargentOrders__Transaction__c> checkTransactionsACH = CPQ_Utils.findRecsWithMatchingValue(chargeTransactionsACH, 'ChargentOrders__Payment_Method__c', 'Check');
        //Bank Account payment method
        List<ChargentOrders__Transaction__c> bankAccountTransactionsACH = CPQ_Utils.findRecsWithMatchingValue(chargeTransactionsACH, 'ChargentOrders__Payment_Method__c', 'Bank Account');
		//Append  
		checkTransactionsACH.addAll(bankAccountTransactionsACH);
        //ChargeAmount 
        List<ChargentOrders__Transaction__c> minAmountTransactionsACH = CPQ_Utils.findRecsWithMatchingValue(checkTransactionsACH, 'ChargentOrders__Amount__c', 0.01); 
        
        //Authorization
        List<ChargentOrders__Transaction__c> authTransactions = CPQ_Utils.findRecsWithMatchingValue(approvedTransactions2, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_TYPE_AUTH);
		//Charge Amount
        List<ChargentOrders__Transaction__c> minAmountTransactions = CPQ_Utils.findRecsWithMatchingValue(authTransactions, 'ChargentOrders__Amount__c', 1.00); 
        
        List<Id> recordIds = new List<Id>(); //must be ids to pass to future method
        Set<Id> coSet = new Set<Id>();
        
        //ACH
        for(ChargentOrders__Transaction__c tran : minAmountTransactionsACH){ recordIds.add(tran.Id); coSet.add(tran.ChargentOrders__Order__c);
        }
		
        //CC
        for(ChargentOrders__Transaction__c tran2 : minAmountTransactions){ recordIds.add(tran2.Id); coSet.add(tran2.ChargentOrders__Order__c);
        }
        
        //don't run as future if invoked by batch/future method (aka Chargent recurring batch job)
        if(Util.isAsyncProcess()==false){
        	//void transactions
        	voidAchAuthorizationsFuture(recordIds, coSet);
        } else {
            voidAchAuthorizations(recordIds, coSet);
        }

        // Update Last Transaction Id to Account
       // update_lasttransaction_to_account(Trigger.new);
    }


    protected override void afterUpdate() {

        List<ChargentOrders__Transaction__c> transactionWithBillingEnabled = CPQ_Utils.findRecsWithMatchingValue(Trigger.new, 'ZVP_Franchise_Using_Billing__c', true);

        /** Get approved transactions as the baseline records to work with */
        //Not 0.01 - used for consent wizard
        List<ChargentOrders__Transaction__c> nonConsentApprovedTransactions = CPQ_Utils.findRecsWithNonMatchingValue(transactionWithBillingEnabled, 'ChargentOrders__Amount__c', 0.01);

        List<ChargentOrders__Transaction__c> approvedTransactions = CPQ_Utils.findRecsWithMatchingValue(nonConsentApprovedTransactions, 'ChargentOrders__Response_Status__c', CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED);	
              
        /** GET RECORDS THAT NEED SFB PAYMENT FROM A CHARGE **/
        List<ChargentOrders__Transaction__c> transactionsThatNeedPayments = getRecordsThatNeedSfbPayment(approvedTransactions, trigger.oldMap);

        if(!transactionsThatNeedPayments.isEmpty()) {
            createSalesforceBillingPayments(transactionsThatNeedPayments);
        }

        /** GET RECORDS THAT NEED SFB REFUND FROM A VOIDED PAYMENT **/
        List<ChargentOrders__Transaction__c> newlyVoidedCharges = CPQ_Utils.findRecsWithChangedValues(approvedTransactions, Trigger.oldMap, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE, CPQ_Constants.CHARGENT_TRANS_STATUS_VOID);

        if(!newlyVoidedCharges.isEmpty()) {
            refundSalesforceBillingPayments(newlyVoidedCharges);
        }

        /** GET RECORDS THAT NEED SFB REFUND FROM A REFUND **/
        List<ChargentOrders__Transaction__c> refundTransactions = getRecordsThatNeedSfbRefund(approvedTransactions, trigger.oldMap);

        if(!refundTransactions.isEmpty()) {
            refundSalesforceBillingPayments(refundTransactions);
        }
        
        /** GET RECORDS THAT NEED SFB PAYMENT FROM A VOIDED REFUND **/
        List<ChargentOrders__Transaction__c> newlyVoidedRefunds = CPQ_Utils.findRecsWithChangedValues(approvedTransactions, Trigger.oldMap, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND, CPQ_Constants.CHARGENT_TRANS_STATUS_VOID);

        if(!newlyVoidedRefunds.isEmpty()) {  createSalesforceBillingPayments(newlyVoidedRefunds);
        }		

    }

    /**
     * Filter all records and return all records that need a Salesforce Billing payment record created
     *
     * @param approvedTransactions
     *
     * @return
     */
    public List<ChargentOrders__Transaction__c> getRecordsThatNeedSfbPayment(List<ChargentOrders__Transaction__c> approvedTransactions, Map<Id, SObject> oldMap) {

        List<ChargentOrders__Transaction__c> transactionsWithoutPriorPayment = CPQ_Utils.findRecsWithMatchingValue(approvedTransactions, 'ZVP_Salesforce_Billing_Payment__c', null);
        List<ChargentOrders__Transaction__c> authorizedTransactionsNewlyCharged = CPQ_Utils.findRecsWithChangedValues(transactionsWithoutPriorPayment, oldMap, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_TYPE_AUTH, CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE);
        List<ChargentOrders__Transaction__c> newlyApprovedChargeTransactions = CPQ_Utils.findRecsWithChangedValues(
            CPQ_Utils.findRecsWithMatchingValue(transactionsWithoutPriorPayment, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_TYPE_CHARGE),
            oldMap,
            'ChargentOrders__Response_Status__c',
            CPQ_Constants.CHARGENT_TRANS_STATUS_APPROVED
        );

        // Transactions that need a payment to be created - stored in set to avoid the possibility of any duplicates
        Set<ChargentOrders__Transaction__c> transactionsThatNeedPayments = new Set<ChargentOrders__Transaction__c>();
        transactionsThatNeedPayments.addAll(authorizedTransactionsNewlyCharged);
        transactionsThatNeedPayments.addAll(newlyApprovedChargeTransactions);

        return new List<ChargentOrders__Transaction__c>(transactionsThatNeedPayments);
    }

    /**
     * Filter all records and return records that need to be refunded in Salesforce Billing
     *
     * @param approvedTransactions
     *
     * @return
     */
    public List<ChargentOrders__Transaction__c> getRecordsThatNeedSfbRefund(List<ChargentOrders__Transaction__c> approvedTransactions, Map<Id, SObject> oldMap) {

        List<ChargentOrders__Transaction__c> refundTransactions = CPQ_Utils.findRecsWithMatchingValue(approvedTransactions, 'ChargentOrders__Type__c', CPQ_Constants.CHARGENT_TRANS_STATUS_REFUND);
        System.debug('refundTransactions1 - ' + refundTransactions);
        refundTransactions = CPQ_Utils.findRecsWithChangedValues(refundTransactions, oldMap, 'ZVP_Original_Transaction__c');
        System.debug('refundTransactions2 - ' + refundTransactions);
        // ensure that ZVP_Original_Transaction__c is not null (in the case where that value is removed for some reason)
        refundTransactions = CPQ_Utils.findRecsWithNonMatchingValue(refundTransactions, 'ZVP_Original_Transaction__c', null);
        System.debug('refundTransactions3 - ' + refundTransactions);

        return refundTransactions;
    }

    @TestVisible
    public void createSalesforceBillingPayments(List<ChargentOrders__Transaction__c> approvedChargeTransaction) {
        System.debug('createSalesforceBillingPayments(): ' + approvedChargeTransaction);

        // ChargentOrders__Account__c is not populate initially when record is inserted - query records to get value from chargent order
        approvedChargeTransaction = [
            SELECT Id, ChargentOrders__Account__c, ChargentOrders__Amount__c, ChargentOrders__Payment_Method__c, ZVP_Check_Number__c, ChargentOrders__Gateway_Date__c ,ChargentOrders__Type__c ,
                ChargentOrders__Order__c, ChargentOrders__Order__r.ChargentOrders__Account__c, ChargentOrders__Order__r.ChargentOrders__Card_Type__c, ChargentOrders__Credit_Card_Type__c, 
                ZVP_Source_Payment_Consent__c, ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Contract__c, ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Invoice_Ext_Id__c
            FROM ChargentOrders__Transaction__c
            WHERE Id IN :CPQ_Utils.getIdSetFromList(approvedChargeTransaction, 'Id')
        ];

        Billing_PaymentUtils.createSfbPaymentsFromChargentTrans(approvedChargeTransaction);
    }


    @TestVisible
    public void refundSalesforceBillingPayments(List<ChargentOrders__Transaction__c> transactions) {
        System.debug('refundSalesforceBillingPayments(): ' + transactions);

        // Re-query records to get related transaction and order fields and to allow updating
        transactions = [
            SELECT Id, Name, ChargentOrders__Account__c, ChargentOrders__Amount__c, ChargentOrders__Payment_Method__c, ChargentOrders__Gateway_Date__c,
            ChargentOrders__Order__c, ZVP_Salesforce_Billing_Payment__c, ChargentOrders__Order__r.ChargentOrders__Account__c, ChargentOrders__Type__c ,
            ZVP_Original_Transaction__c, ZVP_Original_Transaction__r.ChargentOrders__Account__c, ZVP_Original_Transaction__r.ChargentOrders__Amount__c, 
            ZVP_Original_Transaction__r.ChargentOrders__Order__c, ZVP_Original_Transaction__r.ZVP_Salesforce_Billing_Payment__c, 
            ZVP_Original_Transaction__r.ChargentOrders__Order__r.ChargentOrders__Account__c
            FROM ChargentOrders__Transaction__c
            WHERE Id IN :CPQ_Utils.getIdSetFromList(transactions, 'Id')
            AND ZVP_Salesforce_Billing_Refund__c = null
        ];

        Billing_PaymentUtils.createSfbRefundsFromChargentTrans(transactions);
    }
    
    @future(callout=true)
    public static void voidAchAuthorizationsFuture(List<Id> recordIds, Set<Id> coSet){
        system.debug('coSET: ' + coSet);
        
        //void charge
        for(Id i : recordIds){ ChargentOrders.TChargentOperations.VoidTransaction_Click(i);
            system.debug('void api called');   
        }        
        
        //update Chargent Order charge amount back to correct amount
        List<ChargentOrders__ChargentOrder__c> coList = new List<ChargentOrders__ChargentOrder__c>();  //affected Chargent Orders
        coList = [SELECT Id, ZVP_ACH_PR_Original_Charge_Amount__c FROM ChargentOrders__ChargentOrder__c WHERE Id IN: coSet];
     	system.debug('coList size: ' + coList.size());        
        
        for(ChargentOrders__ChargentOrder__c c : coList){ c.ChargentOrders__Charge_Amount__c = c.ZVP_ACH_PR_Original_Charge_Amount__c; c.ZVP_ACH_PR_Original_Charge_Amount__c = 0; 
        } 
        update coList;
        system.debug('update ach amount called');         
        

    }

    public static void voidAchAuthorizations(List<Id> recordIds, Set<Id> coSet){
        //void charge
        for(Id i : recordIds){
            system.debug('recordid for void: ' + i);
        	if(!Test.isRunningTest()) ChargentOrders.TChargentOperations.VoidTransaction_Click(i);  
        }
        
        //update Chargent Order charge amount back to correct amount
        List<ChargentOrders__ChargentOrder__c> coList = new List<ChargentOrders__ChargentOrder__c>();  //affected Chargent Orders
        coList = [SELECT Id, ZVP_ACH_PR_Original_Charge_Amount__c, ChargentOrders__Payment_Method__c FROM ChargentOrders__ChargentOrder__c WHERE Id IN: coSet];
        for(ChargentOrders__ChargentOrder__c c : coList){
            //system.debug('co update ' + c.ZVP_ACH_PR_Original_Charge_Amount__c);
            if(c.ChargentOrders__Payment_Method__c == 'Check' || c.ChargentOrders__Payment_Method__c == 'Bank Account'){
                c.ChargentOrders__Charge_Amount__c = c.ZVP_ACH_PR_Original_Charge_Amount__c;
                c.ZVP_ACH_PR_Original_Charge_Amount__c = 0; 
            }
        } 
        update coList;
        //system.debug('elle 2');
        

    }

    public  void fill_missing_fields(List<ChargentOrders__Transaction__c> lstchgTran){
        // Fill If Account is missing from Chargent Order Account
     for (  ChargentOrders__Transaction__c t: lstchgTran){
         if ( t.ChargentOrders__Account__c == null){ t.ChargentOrders__Account__c = t.ZVP_Chargent_Order_Account__c;
         }


     }
    }   // Update Missing


    public void setSourceConsent(List<ChargentOrders__Transaction__c> transList){
        set<Id> coIds = CPQ_Utils.getIdSetFromList(transList, 'ChargentOrders__Order__c');

        //get live consents
        list<ZVP_Payment_Consent__c> consents = new list<ZVP_Payment_Consent__c>([  SELECT Id, ZVP_Chargent_Order__c, ZVP_Consent_Status__c, ZVP_One_Time_Charge_Amount__c, ZVP_Recurring_Charge_Amount__c, ZVP_Contract__c, ZVP_Payment_Request__r.ZVP_Invoice_Ext_Id__c
                                                                                    FROM ZVP_Payment_Consent__c 
                                                                                    WHERE ZVP_Consent_Status__c IN ('Created', 'Auto Charge Pending', 'Active')
                                                                                    and ZVP_Chargent_Order__c IN :coIds
                                                                                ]);
        //map of chargent order to consents
        if(consents.size()>0){
            map<Id, list<ZVP_Payment_Consent__c>> coConsents = new map<Id, list<ZVP_Payment_Consent__c>>();
            for(ZVP_Payment_Consent__c con : consents){
                list<ZVP_Payment_Consent__c> tempList = new list<ZVP_Payment_Consent__c>();
                if(coConsents.containsKey(con.ZVP_Chargent_Order__c)) tempList = coConsents.get(con.ZVP_Chargent_Order__c);
                tempList.add(con); coConsents.put(con.ZVP_Chargent_Order__c, tempList);
            }

            //update consent on transaction if only 1 live
            for(ChargentOrders__Transaction__c trans : transList){
                if(coConsents.containsKey(trans.ChargentOrders__Order__c)){
                    if(coConsents.get(trans.ChargentOrders__Order__c).size()==1){   trans.ZVP_Source_Payment_Consent__c = coConsents.get(trans.ChargentOrders__Order__c)[0].Id;
                    }
                }
            }
        }


    }
/*
    private  void update_lasttransaction_to_account(List<ChargentOrders__Transaction__c> lstchgTran){
       Set<id> acctsIds = CPQ_Utils.getIdSetFromList(lstchgTran, 'ChargentOrders__Account__c');
        List<Account> lstAccount = [Select Id, Name, ZVP_Last_Transaction__c
                            from Account
                            where id in :acctsIds];
        for( ChargentOrders__Transaction__c t: lstchgTran){
          for ( Account a: lstAccount)  {
              if ( a.id == t.ChargentOrders__Account__c)
                  a.ZVP_Last_Transaction__c = t.id;     // Last Transaction Id
          }
        }   // Tran
        update lstAccount;      // Update Accounts

    }   // update Last Tran
*/

}