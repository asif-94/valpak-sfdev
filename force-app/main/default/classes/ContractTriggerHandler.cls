/*
 * 05/10/2018 Austin Turner 	Created
 * 01/10/2020 Elle Baird 		Added after update create payment request
 * 04/24/2020	Elle Baird		Updated for recurrence set by rep
 * 03/07/2023   Elle Baird      Payment request skip trade and barter
 */

public without sharing class ContractTriggerHandler extends TriggerHandler {

    public ContractTriggerHandler() {

    }

    //overrides
    protected override void beforeInsert() {

    }

    //overrides
    protected override void beforeUpdate() {

//--------------------------------------------------------------------------------------------------------//
        // Find Re-calc Comm Contracts and Call Est/Earned/Post and Paid Invoices then Clear Recal Comm Flag
        //Find Commission lock date changes and call Est/Earned/Post and Paid Invoices
        List<Contract> calcCommContracts = new list<Contract>();
        List<Contract> commLockContracts = new list<Contract>();
        calcCommContracts = (List<Contract>) CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'ZVP_Recalculate_Commissions__c', true);
        commLockContracts = (List<Contract>) CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'ZVP_Commission_Lock_Date__c');
        calcCommContracts.addAll(commLockContracts);

        recalc_commissions(calcCommContracts);

        list<contract> removeMarkUpDown = new list<contract>();
        removeMarkUpDown = (List<Contract>) CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'ZVP_Remove_Mark_Up_Down_Commissions__c', true);

        // Call method to remove Mark up on the commissions
        if (removeMarkUpDown.size() > 0){
            clearQLincludeMarkUpDown(removeMarkUpDown);
        }
        

//--------------------------------------------------------------------------------------------------------//
         // Call Rerun Ord Prod Summary and Uncheck Flag
        List<Contract> ReRunOPSContracts = (List<Contract>) CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'ZVP_Rerun_OrdProdSummary__c', true);
        Set<Id> CIds = new Set<Id>();
        for(Contract c:ReRunOPSContracts){
            CIds.add(c.id);
            c.ZVP_Rerun_OrdProdSummary__c = false;
        }
        if ( CIds.size() > 0){
            Database.executeBatch(new bkgjob_OrderProduct_Summary(Cids), 1);
        }
}

    //overrides
    protected override void afterInsert() {

    }

    protected override void afterUpdate() {
        System.debug('ContractTriggerHandler afterUpdate() Trigger.new: ' + Trigger.new);
        System.debug('ContractTriggerHandler afterUpdate() Trigger.old: ' + Trigger.old);
//--------------------------------------------------------------------------------------------------------//
        /** When SBQQ adds the order id to the contract, update the order with the contractId, update all assets with contract id, and update all NTA selections **/
        /** This code is only for net-new.  For amendments, this logic is split between orderTrigger and assetTrigger */
        List<Contract> contractsWithOrderAdded = (List<Contract>) CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'SBQQ__Order__c');
        if(contractsWithOrderAdded.size() > 0) {
            addContractIdToOrder(contractsWithOrderAdded);
        }
//--------------------------------------------------------------------------------------------------------//
        /** Add any newly activated contracts to the queue **/
        List<Contract> newlyActivatedContracts = (List<Contract>) CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'Status', 'Activated');
      //  system.debug('newlyActivatedContracts size ' + newlyActivatedContracts.size());
        if(newlyActivatedContracts.size() > 0) {
            
            CPQ_OrderIntegrationHelper.addContractsToIntegrationQueue(newlyActivatedContracts);
            
            //Create payment requests (future)
            Set<Id> contractIds = new Set<Id>();
            contractIds = CPQ_Utils.getIdSetFromList(newlyActivatedContracts, 'Id');
            
            if(Util.isAsyncProcess()==false){
            	createPaymentRequestsFuture(contractIds);
            } else{
                createPaymentRequests(contractIds);
            }
        }
//--------------------------------------------------------------------------------------------------------//
    }

    public void recalc_commissions(List<Contract> contracts){


        Set<Id> sshids = new  Set<Id>();
        Set<Id> invPosted = new  Set<Id>();
        Set<Id> invPaid = new  Set<Id>();
        if ( contracts.size() == 0) return;

        Set<Id> contractIds = new Set<Id>();
        contractIds = CPQ_Utils.getIdSetFromList(contracts, 'Id');

        // Call Estimates/Earned and Post/Paid Actuals
        sshids.clear();

        for ( OrderItem op: [ select Id,   SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c
        from OrderItem  where Order.ZVP_Contract__c in :contracts
        and SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c   <> null
        and Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true] ){
            sshids.add(op.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c );
        }
        for ( SBQQ__QuoteLine__c ql: [ select Id, ZVP_Staff_Sales_Header__c   from SBQQ__QuoteLine__c
        where SBQQ__Quote__r.SBQQ__MasterContract__c in :contracts
        and ZVP_Staff_Sales_Header__c <> null
        and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true ] ){
            sshids.add(ql.ZVP_Staff_Sales_Header__c );
        }


        if ( sshids.size() > 0) {
            if ( Util.isAsyncProcess() ) {
                CommissionCalculator.CalculateCommissions( sshIds, 'Estimate','Contract',null);
                CommissionCalculator.CalculateCommissions( sshIds, 'Earned','Contract',null);
                CommissionCalculator.CalculateCommissions( sshIds, 'Actual','Contract',invPaid);
            }
            else {
                ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'Estimate,Earned,Actual','Contract',null));
                System.debug('jobID'+jobID);
            }
        }


        // Reset flag back to off **************************** This  Flag is to Just Activate this Code*************
        for ( Contract c: contracts ) {
            c.ZVP_Recalculate_Commissions__c = false;
        }


    }
    /// Handler Methods
    /**
     * Should only be called from newly inserted contracts
     * This adds the the contract id to the order for interaction with the VP Office queue interface
     *
     * @param contracts
     */
    @TestVisible
    public void addContractIdToOrder(List<Contract> contracts) {
        System.debug('addContractIdToOrder() - ' + contracts);

        List<Order> orders = new List<Order>();

        for(Contract contract : contracts) {
            if(contract.SBQQ__Order__c != null) {
                orders.add(new Order(Id = contract.SBQQ__Order__c, ZVP_Contract__c = contract.Id ));
            }
        }

        if(orders.size() > 0) {
            System.debug('Orders being updated: ' + orders);
            update orders;
            addContractIdToAssets(orders);
        }
    }

    @TestVisible
    public void addContractIdToAssets(List<Order> orders) {
        System.debug('addContractIdToAssets() - ' + orders);

        List<Asset> queriedAssets = [
                SELECT Id, SBQQ__OrderProduct__c, SBQQ__OrderProduct__r.Order.ZVP_Contract__c, ZVP_Contract__c,
                        ZVP_Contract_Id_Text__c, SBQQ__RevisedAsset__c, SBQQ__QuoteLine__c
                FROM Asset
                WHERE SBQQ__OrderProduct__r.OrderId IN :CPQ_Utils.getIdSetFromList(orders, 'Id')
        ];
        if(queriedAssets.size() > 0) {
            for(Asset asset : queriedAssets) {
                asset.ZVP_Contract__c = asset.SBQQ__OrderProduct__r.Order.ZVP_Contract__c;
            }
            update queriedAssets;
//            CPQ_NTASelectionHandler.addAssetToNtaSelections(queriedAssets); // @DEPRECATED 2.11.19
        }
    }


    @future
    public static void createPaymentRequestsFuture(Set<Id> recordIds){
        system.debug('createPaymentRequestsFuture called');
        createPaymentRequests(recordIds);
    }

    public static void createPaymentRequests(Set<Id> recordIds){
        system.debug('createPaymentRequests called');
        //variables
        List<Contract> contracts = new List<Contract>();
        Set<Id> accountSet = new Set<Id>();
        Set<Id> quoteSet = new Set<Id>();
        List<ChargentOrders__Payment_Request__c> prList = new List<ChargentOrders__Payment_Request__c>();
        List<ChargentOrders__ChargentOrder__c> coList = new List<ChargentOrders__ChargentOrder__c>();
        Map<Id, ChargentOrders__ChargentOrder__c> acctCoMap = new Map<Id, ChargentOrders__ChargentOrder__c>(); // account Id to chargent Order

        //get contract info and limit to consent turned on
        contracts = [SELECT
                Id
                ,AccountId
                ,SBQQ__Quote__c
                ,ZVP_Contract_Amount__c
                ,Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c
        FROM
                Contract
        WHERE
        Id IN: recordIds
        AND Account.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c = TRUE
       // AND ZVP_Contract_Amount__c > 0 //not set yet
       	AND SBQQ__Quote__r.SBQQ__RegularAmount__c > 0
        ];

        accountSet = CPQ_Utils.getIdSetFromList(contracts, 'AccountId');
        quoteSet = CPQ_Utils.getIdSetFromList(contracts, 'SBQQ__Quote__c');

        //get quote lines (adapted from QuoteTriggerHandler)
        Map<Id, List<SBQQ__QuoteLine__c>> quoteLinesByQuote = new Map<Id, List<SBQQ__QuoteLine__c>>();
        
        List<SBQQ__QuoteLine__c> quoteLineList = [SELECT Id, Name, SBQQ__Bundle__c, SBQQ__ComponentCost__c, SBQQ__ComponentListTotal__c,
                SBQQ__ComponentTotal__c, SBQQ__EffectiveStartDate__c, SBQQ__Number__c, SBQQ__PackageCost__c,
                SBQQ__PackageListTotal__c, SBQQ__PackageProductCode__c, SBQQ__PackageProductDescription__c,
                SBQQ__PackageTotal__c, SBQQ__ProductName__c, SBQQ__Quote__c, SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, 
                SBQQ__StartDate__c, SBQQ__Quote__r.Name, ZVP_Estimated_Tax__c, SBQQ__Quote__r.SBQQ__NetAmount__c, SBQQ__NetTotal__c
        FROM SBQQ__QuoteLine__c
        WHERE SBQQ__Quote__c IN: quoteSet
        AND SBQQ__ProductCode__c <> 'TradeBarter'
        AND ZVP_Discount_Promotion__c <> 'CCO' 
        ORDER BY  SBQQ__EffectiveStartDate__c ASC, SBQQ__Number__c ASC];
        System.debug('quoteLineList: ' + quoteLineList);
        for(SBQQ__QuoteLine__c quoteLine: quoteLineList) {
            List<SBQQ__QuoteLine__c> quoteLineListForQuote = new List<SBQQ__QuoteLine__c>();
            if(quoteLinesByQuote.get(quoteLine.SBQQ__Quote__c) != null) {
                quoteLineListForQuote = quoteLinesByQuote.get(quoteLine.SBQQ__Quote__c);
            }
            quoteLineListForQuote.add(quoteLine);
            quoteLinesByQuote.put(quoteLine.SBQQ__Quote__c, quoteLineListForQuote);
        }
        System.debug('quoteLinesByQuote: ' + quoteLinesByQuote);

        //get chargent orders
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
        //loop through newly activated contracts
        for(Contract c : contracts)	{
          //  system.debug('EMB contract total: ' + c.ZVP_Contract_Amount__c);
            //create new payment request if CO exists
            system.debug('acctCoMap.containsKey(c.AccountId): ' + acctCoMap.containsKey(c.AccountId));
            if(acctCoMap.containsKey(c.AccountId)){
                system.debug('create PR');
                ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c();

                pr.Account__c = c.AccountId;
                pr.ChargentOrders__ChargentOrder__c = acctCoMap.get(c.AccountId).Id;
                pr.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount' ;
                pr.ZVP_Send_Consent_Summary_Email__c = true;
                pr.ZVP_Contract__c = c.Id;
                pr.ZVP_Request_Source__c = 'Auto Contract Initial';

                //get the latest bundle to set the charge amount
                if(c.SBQQ__Quote__c != null){
                    List<SBQQ__QuoteLine__c> newestBundle = new List<SBQQ__QuoteLine__c>();
                    if(quoteLinesByQuote.get(c.SBQQ__Quote__c) != null) {
                        for(SBQQ__QuoteLine__c quoteLine: quoteLinesByQuote.get(c.SBQQ__Quote__c)) {

                            if(newestBundle.size() == 0){
                                if(quoteLine.SBQQ__PackageTotal__c != 0 && quoteLine.SBQQ__RequiredBy__c == null) {
                                    System.debug('getNewestBundle - found quoteline: ' + quoteLine);
                                    //return quoteLine;
                                    newestBundle.add(quoteLine);
                                }
                            }else{
                                if(quoteLine.SBQQ__RequiredBy__c == newestBundle[0].Id || quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c == newestBundle[0].Id){
                                    newestBundle.add(quoteLine);
                                }
                            }
                        }
                    }
                    System.debug('newestBundle: ' + newestBundle);

                    if(newestBundle.size() > 0) {
                        Decimal subTotal = 0.0;
                        Decimal newestBundleTax = 0.0;
                        
                        for(SBQQ__QuoteLine__c quoteLine : newestBundle){
                            subTotal += quoteLine.SBQQ__NetTotal__c;
                            newestBundleTax += quoteLine.ZVP_Estimated_Tax__c;
                        }
                        pr.ZVP_Recurring_Charge_Amount__c = subTotal + newestBundleTax;
                        pr.ZVP_One_Time_Charge_Amount__c = subTotal + newestBundleTax;

                        //add to list for insert if records found
                        prList.add(pr);
                    }
                }
                
            }
        }

system.debug('prlist size: ' + prList.size());
        if(prList.size() > 0) {
           // System.debug('Payment Requests being inserted: ' + prList);
            insert prList;
        }
    }


    public void clearQLincludeMarkUpDown(List<Contract> contracts){

        set<Id> conIds = CPQ_Utils.getIdSetFromList(contracts, 'Id');
        set<Id> origQTIds = CPQ_Utils.getIdSetFromList(contracts, 'SBQQ__Quote__c');
        list<SBQQ__QuoteLine__c> qlines = new list<SBQQ__QuoteLine__c>([
            SELECT Id, ZVP_Include_Markup_Down_Commissions__c
            FROM SBQQ__QuoteLine__c
            WHERE (SBQQ__Quote__r.SBQQ__MasterContract__c IN :conIds
            OR SBQQ__Quote__c IN :origQTIds)
            AND ZVP_Include_Markup_Down_Commissions__c = TRUE
            AND SBQQ__Quote__r.SBQQ__Status__c <> 'Cancelled' 
        ]);

        if(qlines.size()>0){
            for(SBQQ__QuoteLine__c qline : qlines){
                qline.ZVP_Include_Markup_Down_Commissions__c = false;
            }

            update qlines;
            //recalculate commission
            recalc_commissions(contracts);
        }    

        // Reset flag back to off **************************** This  Flag is to Just Activate this Code*************
        for ( Contract c: contracts ) {
            c.ZVP_Remove_Mark_Up_Down_Commissions__c = false;
        }


    }



}