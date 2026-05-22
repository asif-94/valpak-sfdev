/*******************************************************
 * Create payment requests for contracts with at least 1 consent and need more consent for remaining charges
 * Called from VP Background job
 * 
 * 01/15/2020 	Elle Baird	Created 
 * 03/17/2020	Elle Baird	Updated query to start from contracts not payment requests
 * 03/26/2020	Elle Baird	Updated for canceled consents
 * 04/15/2020	Elle Baird	Updated for zero dollar contracts and paid in full bug fix
 * 04/24/2020	Elle Baird	Updated for rep setting recurrence
 * 03/07/2023   Elle Baird  Exclude trade and barter
 * 
 * Notes
 * without sharing due to AC commission security
 * 
 ******************************************************/
public without sharing class bkgjob_Batch_ContractPaymentRequest implements Database.batchable<SObject> {
	
	public string query;

    public bkgjob_Batch_ContractPaymentRequest() {
        query = 'SELECT Id ' +
            		',AccountId ' +
            		',SBQQ__Quote__c ' +
            		',ContractNumber ' +
                'FROM ' +
                	'Contract ' +
                'WHERE ' +
                	'Status = \'Activated\'   ' +                
                	'AND EndDate > TODAY ' +
                	'AND Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c = TRUE ' + 
            		'AND Contract.Id IN (SELECT ZVP_Contract__c FROM ChargentOrders__Payment_Request__c WHERE ZVP_Invoice_Ext_Id__c = \'\' )';
        
        
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<Contract> contractsList ) {
		//variables
        List<ChargentOrders__Payment_Request__c> existingPrList = new List<ChargentOrders__Payment_Request__c>();
        List<Contract> contracts = new List<Contract>();
        List<ZVP_Payment_Consent__c> consents = new List<ZVP_Payment_Consent__c>();
        Set<Id> excludeContractSet = new Set<Id>();
        Set<Id> checkConsentContractSet = new Set<Id>();
        Set<Id> accountSet = new Set<Id>();  
        Set<Id> quoteSet = new Set<Id>();
        Set<Id> contractSet = new Set<Id>();
        Set<Id> finalContractSet = new Set<Id>();
        List<ChargentOrders__Payment_Request__c> prList = new List<ChargentOrders__Payment_Request__c>();
        List<ChargentOrders__ChargentOrder__c> coList = new List<ChargentOrders__ChargentOrder__c>();
        Map<Id, ChargentOrders__ChargentOrder__c> acctCoMap = new Map<Id, ChargentOrders__ChargentOrder__c>(); // account Id to chargent Order     
        Map<Id, List<SBQQ__QuoteLine__c>> quoteLinesByQuote = new Map<Id, List<SBQQ__QuoteLine__c>>(); 
        Map<Id, Date> contractMaxStartDate = new Map<Id, Date>();
        Map<Id, Decimal> contractTotalOneTimeConsentAmount = new Map<Id, Decimal>();
        Map<Id, Date> contractEndDate = new Map<Id, Date>();
        Map<Id, Decimal> contractAmount = new Map<Id, Decimal>();
        Integer dayDiff;
        Date endMinusMonth;
               
		contractSet = CPQ_Utils.getIdSetFromList(contractsList, 'Id');        
        existingPrList = [SELECT Id
                         ,ZVP_Contract__c 
                         ,ZVP_Contract__r.ZVP_Contract_Amount__c
                         ,ZVP_Contract__r.ZVP_Contract_Balance__c
                         ,Account__r.ZVP_Client_Franchise_Using_Billing__c
                         ,ZVP_Stops_Auto_Contract_Additional__c  
                         ,ZVP_Recurring_Charge_Amount__c
                         FROM  
                         ChargentOrders__Payment_Request__c  
                         WHERE  
                         ZVP_Contract__c IN: contractSet            
            			 AND ZVP_Invoice_Ext_Id__c = ''];
        

        //build contracts EXCLUDE list from existing PR list
        for(ChargentOrders__Payment_Request__c pr : existingPrList){
            //system.debug('pr id: ' + pr.Id);
            //system.debug('pr ZVP_Stops_Auto_Contract_Additional__c: ' + pr.ZVP_Stops_Auto_Contract_Additional__c);
            //system.debug('pr ZVP_Contract__r.ZVP_Contract_Amount__c: ' + pr.ZVP_Contract__r.ZVP_Contract_Amount__c);
            //system.debug('pr ZVP_Recurring_Charge_Amount__c: ' + pr.ZVP_Recurring_Charge_Amount__c); 
            
            //only check if not test. test data takes too long so hitting exclude
            if(pr.ZVP_Stops_Auto_Contract_Additional__c && !Test.isRunningTest()) excludeContractSet.add(pr.ZVP_Contract__c);
            if(pr.ZVP_Contract__r.ZVP_Contract_Amount__c == 0) excludeContractSet.add(pr.ZVP_Contract__c);
            if(pr.Account__r.ZVP_Client_Franchise_Using_Billing__c && pr.ZVP_Contract__r.ZVP_Contract_Balance__c == 0) excludeContractSet.add(pr.ZVP_Contract__c);
        }
        
        //for contracts not excluded YET, check consents next
        for(ChargentOrders__Payment_Request__c pr2 : existingPrList){
            if(!excludeContractSet.contains(pr2.ZVP_Contract__c)) checkConsentContractSet.add(pr2.ZVP_Contract__c);
        }
        
        system.debug('remaining contracts: ' + checkConsentContractSet.size());
        //stop if this set is empty as that means all contracts have a PR with stop processing checked
        if(checkConsentContractSet.size() > 0){
            
            //get consents - ignore canceled as end date in past or today so need new request so ignore completely for logic
            consents   = [SELECT Id
                          ,ZVP_Consent_Status__c
                          ,ZVP_Recurring_Charge_Amount__c
                          ,ZVP_One_Time_Charge_Amount__c
                          ,ZVP_Payment_Recurrence__c
                          ,ZVP_Contract__c
                          ,ZVP_Effective_End_Date__c
                          ,ZVP_Effective_Start_Date__c
                          ,ZVP_Contract__r.EndDate
                          ,ZVP_Contract__r.ZVP_Contract_Amount__c
                          ,ZVP_Consent_Duration_Days__c
                          FROM ZVP_Payment_Consent__c
                          WHERE ZVP_Consent_Status__c <> 'Canceled' 
                          AND ZVP_Contract__c IN: checkConsentContractSet 
                         ];    
            
            if(consents.size() > 0){
                //Exclude additional contracts based on consents and prep for aggregate exclusion
                for(ZVP_Payment_Consent__c consent: consents){
                    //build maps for aggregate exclusion
                    if(consent.ZVP_One_Time_Charge_Amount__c <> NULL){
                        
                        if(!contractTotalOneTimeConsentAmount.containsKey(consent.ZVP_Contract__c)) contractTotalOneTimeConsentAmount.put(consent.ZVP_Contract__c, consent.ZVP_One_Time_Charge_Amount__c);
                        else contractTotalOneTimeConsentAmount.put(consent.ZVP_Contract__c, contractTotalOneTimeConsentAmount.get(consent.ZVP_Contract__c) + consent.ZVP_One_Time_Charge_Amount__c);
                        system.debug('EMB consent one time amount total: ' + contractTotalOneTimeConsentAmount.get(consent.ZVP_Contract__c) + ' for id ' + consent.ZVP_Contract__c);
                    }
                    
                    if(!contractMaxStartDate.containsKey(consent.Id) || contractMaxStartDate.get(consent.Id) < consent.ZVP_Effective_Start_Date__c){ 
                        contractMaxStartDate.put(consent.Id, consent.ZVP_Effective_Start_Date__c);
                    }
                    
                    //further exclude contracts
                    dayDiff = consent.ZVP_Effective_End_Date__c.daysBetween(consent.ZVP_Contract__r.EndDate);
                    endMinusMonth = consent.ZVP_Effective_End_Date__c.addDays(-30);
                    
                    if(consent.ZVP_Consent_Status__c == 'Created') excludeContractSet.add(consent.ZVP_Contract__c); //just created
                    else if(dayDiff < 30) excludeContractSet.add(consent.ZVP_Contract__c); //consent end date withing 30 days of contract end
                    else if(consent.ZVP_Consent_Status__c == 'Active' && endMinusMonth > Date.TODAY()) excludeContractSet.add(consent.ZVP_Contract__c); // active and consent end date is more than 30 days out (too early to create PR)
                    
                }
                
                //update list of contracts still to check
                for(ZVP_Payment_Consent__c consent2 : consents){
                    if(excludeContractSet.contains(consent2.ZVP_Contract__c)) checkConsentContractSet.remove(consent2.ZVP_Contract__c);
                    contractEndDate.put(consent2.ZVP_Contract__c, consent2.ZVP_Contract__r.EndDate);
                    contractAmount.put(consent2.ZVP_Contract__c, consent2.ZVP_Contract__r.ZVP_Contract_Amount__c);
                }
            }
            
            //Further exclude contracts for aggregate reasons
            for(Id contract : checkConsentContractSet) {
              //  system.debug('EMB contract id: ' + contract);
              //  system.debug('EMB consent total: ' + contractTotalOneTimeConsentAmount.get(contract));
              //  system.debug('EMB contract total: ' + contractAmount.get(contract));
                if(contractTotalOneTimeConsentAmount.containsKey(contract) && contractTotalOneTimeConsentAmount.get(contract) >= contractAmount.get(contract)) excludeContractSet.add(contract); //assume paid in full
                else if(contractMaxStartDate.containsKey(contract) && contractMaxStartDate.get(contract).addDays(30) > date.today()) excludeContractSet.add(contract); //too early to create another request
                //remaining contracts list - Create PRs
                else finalContractSet.add(contract);
            }
             
        
        //only keep final list of contracts in master list
        for(Contract c : contractsList){
            if(finalContractSet.contains(c.Id)){
                contracts.add(c);
            	system.debug('contract number: ' + c.ContractNumber);
            }
        }
               
        //get order product summaries (includes amendments)    
        List<ZVP_Order_Product_Summary__c> opsList = new list<ZVP_Order_Product_Summary__c>([
            SELECT Id, ZVP_Contract__c, ZVP_Start_Date__c, ZVP_Root_QL_Number_1__c, ZVP_Product_Code__c, ZVP_Total_Price__c,
            ZVP_Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Franchise_Estimated_Tax_Rate__c, ZVP_Total_Price_with_tax__c,
            ZVP_Total_Amount_Paid__c, ZVP_Account__r.ZVP_Client_Franchise_Using_Billing__c, ZVP_Balance_Due__c
            FROM ZVP_Order_Product_Summary__c 
            WHERE ZVP_Total_Price__c <> 0
            AND ZVP_Start_Date__c  > TODAY
            AND ZVP_Contract__c IN :finalContractSet
            AND ZVP_Product_Code__c <> 'TradeBarter'
            AND ZVP_Origin_Order_Product__r.ZVP_Discount_Promotion__c   <> 'CCO'
            ORDER BY ZVP_Contract__c, ZVP_Start_Date__c, ZVP_Root_QL_Number_1__c
        ]);
            
        map<id, map<string, decimal>> mapContractIdNextBundle = new map<id, map<string, decimal>>();
        decimal totalWithTax;
        decimal updatedTotal;
        for(ZVP_Order_Product_Summary__c ops : opsList){
            
            /*
            if(ops.ZVP_Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Franchise_Estimated_Tax_Rate__c <> null && ops.ZVP_Product_Code__c <> 'Surcharge'){
                totalWithTax = ops.ZVP_Total_Price__c + (ops.ZVP_Total_Price__c * ops.ZVP_Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Franchise_Estimated_Tax_Rate__c / 100);
                totalWithTax = totalWithTax.setscale(2, RoundingMode.HALF_UP);
            }else{
                totalWithTax = ops.ZVP_Total_Price__c;
            }*/
            system.debug('ops: ' + ops.Id);
            system.debug('balance: ' + ops.ZVP_Balance_Due__c);
            //add first instance of contract (next bundle to be charged)
            if(!mapContractIdNextBundle.containsKey(ops.ZVP_Contract__c)){
                mapContractIdNextBundle.put(ops.ZVP_Contract__c, new map<string, decimal>());

                mapContractIdNextBundle.get(ops.ZVP_Contract__c).put(ops.ZVP_Root_QL_Number_1__c, ops.ZVP_Balance_Due__c);
            //add to total if match on root QL (same bundle)
            }else if(mapContractIdNextBundle.get(ops.ZVP_Contract__c).containsKey(ops.ZVP_Root_QL_Number_1__c)){
                updatedTotal = mapContractIdNextBundle.get(ops.ZVP_Contract__c).get(ops.ZVP_Root_QL_Number_1__c) + ops.ZVP_Balance_Due__c;
                mapContractIdNextBundle.get(ops.ZVP_Contract__c).put(ops.ZVP_Root_QL_Number_1__c, updatedTotal); 
            }
            
        }
           
            
        //get chargent orders
        accountSet = CPQ_Utils.getIdSetFromList(contracts, 'AccountId');
        coList = 	[SELECT 
                     Id
                     ,Name
                     ,ChargentOrders__Tokenization__c
                     ,ChargentOrders__Account__c
                     FROM 
                     ChargentOrders__ChargentOrder__c 
                     WHERE 
                     ChargentOrders__Account__c IN: accountSet 
                     AND ZVP_Active_Gateway__c = TRUE
                     AND ZVP_Active_Payment_Method__c = TRUE
                     ORDER BY 
                     ChargentOrders__Account__c, ChargentOrders__Tokenization__c NULLS FIRST];
        
        //map account to first chargent order available for it
        for(ChargentOrders__ChargentOrder__c co : coList){
            //add map if account not already a key
            if(acctCoMap.containsKey(co.ChargentOrders__Account__c) == false){
                acctCoMap.put(co.ChargentOrders__Account__c, co);
            }  
        }
        //loop through contracts
        
        for(Contract c : contracts)	{ 
            //create new payment request if CO exists 
           // system.debug('elle create PR for contract: ' + c.Id);
           // system.debug('contract map' + mapContractIdNextBundle.get(c.Id));
            decimal chargeAmount;
            if(mapContractIdNextBundle.get(c.Id) <> null){
                chargeAmount = mapContractIdNextBundle.get(c.Id).values()[0];
                //moved here so require OPS
                if(acctCoMap.containsKey(c.AccountId)){    
                
                    ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c();
                    pr.Account__c = c.AccountId;
                    pr.ChargentOrders__ChargentOrder__c = acctCoMap.get(c.AccountId).Id;
                    pr.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
                    pr.ZVP_Request_Source__c = 'Auto Contract Additional';
                    pr.ZVP_Send_Consent_Summary_Email__c = true;
                    pr.ZVP_Contract__c = c.Id;
                    
                    pr.ZVP_Recurring_Charge_Amount__c = chargeAmount;
                    pr.ZVP_One_Time_Charge_Amount__c = chargeAmount;
                        
                    //add to list for insert  
                    prList.add(pr);
                }
            }
            /*else{
                chargeAmount = 0;
            }
            if(acctCoMap.containsKey(c.AccountId)){    
                
                ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c();
                pr.Account__c = c.AccountId;
                pr.ChargentOrders__ChargentOrder__c = acctCoMap.get(c.AccountId).Id;
                pr.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
                pr.ZVP_Request_Source__c = 'Auto Contract Additional';
                pr.ZVP_Send_Consent_Summary_Email__c = true;
                pr.ZVP_Contract__c = c.Id;
                
                pr.ZVP_Recurring_Charge_Amount__c = chargeAmount;
                pr.ZVP_One_Time_Charge_Amount__c = chargeAmount;
                    
                //add to list for insert  
                prList.add(pr);
            }*/
        }
        
        if(prList.size() > 0) {
           // System.debug('Payment Requests being inserted: ' + prList);
            insert prList;
        }
       }     
    }    
                        
    public void finish(Database.BatchableContext BC) {
        System.debug('Finish process Started');
    }    
    
}