/**
 * Created by austinturner on 5/10/18.
 * 
 * 01/29/2020	Elle Baird	Added commission logic
 * 03/06/2020	Elle Baird	Added contract amount logic
 */

public with sharing class OrderTriggerHandler extends TriggerHandler {

    public OrderTriggerHandler() {

    }

    //overrides
    protected override void beforeInsert() {
        System.debug('OrderTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);
        addContractIdToOrder(Trigger.new);
    }
    protected override void beforeupdate() {
        System.debug('OrderTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
        System.debug('OrderTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
   

    }


    protected override void afterInsert() {

        System.debug('OrderTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);

     // Call Order Product Summary
     //   OrderProductSummary(Trigger.New, null); 
    }

    protected override void afterUpdate() {

        System.debug('OrderTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
        System.debug('OrderTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);

        /** Newly activated amendment orders - add to integration queue **/
        List<Order> newlyActivatedOrders = (List<Order>) CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'Status', 'Activated');

        if(newlyActivatedOrders.size() > 0) {               
            
            //amendment work
            List<Order> newlyActivatedAmendmentOrders = (List<Order>) CPQ_Utils.findRecsWithMatchingValue(newlyActivatedOrders, 'Type', CPQ_Constants.ORDER_TYPE_AMENDMENT);
            if(newlyActivatedAmendmentOrders.size() > 0) {
                CPQ_OrderIntegrationHelper.addAmendmentOrderToIntegrationQueue(newlyActivatedAmendmentOrders);

                // @DEPRECATED 2.11.19
                // CPQ_NTASelectionHandler.copyNonAmendedDistFromQuoteToContract(CPQ_Utils.getIdSetFromList(newlyActivatedAmendmentOrders, 'Id'));
            }

        }
        

        // Collect Order and COntract Ids for New Processes    
        List<Order> ordersContractAdded = new List<Order>();
        Set<Id> contractIds = new Set<Id>();
        
        for(order o : (List<Order>)Trigger.New){
            if(o.Status == 'Activated' && o.ZVP_Contract__c <> NULL ){
                ordersContractAdded.add(o);
                system.debug('o.ZVP_Contract__c: ' + o.ZVP_Contract__c);
                contractIds.add(o.ZVP_Contract__c);
            }
        }

	//** Update contract amount **// 
    /*
		List<Contract> contracts = new List<Contract>();
        List<Order> allOrdersForContract = new List<Order>();
        contracts = [SELECT Id, ZVP_Contract_Amount__c, ZVP_Contract_Balance__c, StartDate, Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c FROM Contract WHERE Id IN: contractIds];
        allOrdersForContract = [SELECT Id, ZVP_Contract__c, TotalAmount FROM Order WHERE ZVP_Contract__c IN: contractIds];
        
        for(Contract c : contracts){
            c.ZVP_Contract_Amount__c = 0; //reset amount
            for(Order o : allOrdersForContract){
             	if(c.Id == o.ZVP_Contract__c) c.ZVP_Contract_Amount__c = c.ZVP_Contract_Amount__c + o.TotalAmount;    
            }
            //if balance null (first order) amd SFB
            if(c.Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c <> null && c.ZVP_Contract_Balance__c == null){
                //check if contract started after conversion with padding as partial invoice in VPO inaccurate
                if(c.Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c.addMonths(1) < c.StartDate) c.ZVP_Contract_Balance__c = c.ZVP_Contract_Amount__c;
            }
            system.debug('Contract Amount: ' + c.ZVP_Contract_Amount__c);
        }
        update contracts;  
        */

        // Read contracts and Related Orders (via Custom Contract Link Orders__r Relation) to get total contract amount and then apply business logic to set balance  
        List<Contract> contracts = [
            SELECT Id, ZVP_Contract_Amount__c, ZVP_Contract_Balance__c, StartDate,
                Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c,
                (SELECT Id, TotalAmount FROM Orders__r)
            FROM Contract
            WHERE Id IN :contractIds
        ];

        for (Contract c : contracts) {
            Decimal totalAmount = 0;

            for (Order o : c.Orders__r) {
                totalAmount += o.TotalAmount;
            }

            c.ZVP_Contract_Amount__c = totalAmount;

            // Business logic
            if (c.Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c != null && Util.cleanupDecimal(c.ZVP_Contract_Balance__c) == 0) {

                if (c.Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c.addMonths(1) < c.StartDate) {
                    c.ZVP_Contract_Balance__c = totalAmount;
                }
            }

            System.debug('Contract Amount: ' + c.ZVP_Contract_Amount__c);
        }

        update contracts;

   //** Call Commission Calculation **//
        
        //get activated orders with contract just added ZVP_Contract__c
        
        //get order products from orders
        List<OrderItem> orderProds = new List<OrderItem>();
        if(ordersContractAdded.size() > 0) {
            orderProds = [SELECT Id, OrderId, SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c
                    FROM OrderItem WHERE OrderId IN: ordersContractAdded
                    and SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c <> null];
        }
        
        //get SSH from order products
        Set<Id> sshids = CPQ_Utils.getIdSetFromList(orderProds, 'SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c');
        
        //temp testing
        system.debug('order product SSH: ' + sshids);
        
        if ( sshids.size() > 0) {
            if ( Util.isAsyncProcess() ) {
                CommissionCalculator.CalculateCommissions( sshids, 'Earned','OrderProduct',null);
            }
            else {
                ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'Earned','OrderProduct',null));
                System.debug('jobID'+jobID);
            }
            
        }

        // Call Order Product Summary
       // OrderProductSummary(Trigger.New, Trigger.oldMap);

    } //end after update

    /// Handler Methods

    
    /*
    Order Product Summary for each Contract as a Bkg job
    */
    /*
    public Void OrderProductSummary(List<Order> orders,Map<Id, SObject> oldMap){

        // Upon Order Create or when Update Contract on Order Object Call Summary
        Set<Id> CIds = New Set<Id>();
        Set<Id> OrdIds = New Set<Id>();
        for(Order o: orders ) {
            if ( o.ZVP_Contract__c == null ) continue;
            if ( oldMap <> null ) {     // Update
                Order oldLine = (Order)oldMap.get(o.id);
                if (o.ZVP_Contract__c <> oldLine.ZVP_Contract__c ){
                        CIds.add(o.ZVP_Contract__c);
                        OrdIds.add(o.id);
                }
            }
            else {
                CIds.add(o.ZVP_Contract__c);   
                OrdIds.add(o.id);
            }
            
        }

        if ( CIds.size() > 0){
            if (!Util.isAsyncProcess())
                Database.executeBatch(new bkgjob_OrderProduct_Summary(CIds), 1);
            else
                bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds, OrdIds);
        }
    }
*/
    /**
     * 
     * Add contract id to order. This does not perform DML and should be used in before context
     * or will need to have DML performed on returned list
     *
     * @param orders
     */
    @TestVisible
    public List<Order> addContractIdToOrder(List<Order> orders) {
        // find orders that are amended
        // if type == 'Amendment', find contract id and add it to the order
        List<Order> amendmentOrders = CPQ_Utils.findRecsWithMatchingValue(orders, 'Type', 'Amendment');
        System.debug('amendmentOrders: ' + amendmentOrders);
        if(amendmentOrders.size() > 0) {
            // Query quotes to get original contract Id
            Map<Id, SBQQ__Quote__c> quotes = new Map<Id, SBQQ__Quote__c>([
                SELECT Id, SBQQ__Opportunity2__r.SBQQ__AmendedContract__c
                FROM SBQQ__Quote__c
                WHERE Id IN :CPQ_Utils.getIdSetFromList(amendmentOrders, 'SBQQ__Quote__c')
            ]);
            System.debug('quotes: ' + quotes);
            // Update contract id on orders
            for(Order order : amendmentOrders) {
                if(quotes.containsKey(order.SBQQ__Quote__c)) {
                    SBQQ__Quote__c quote = quotes.get(order.SBQQ__Quote__c);
                    order.ZVP_Contract__c = quote.SBQQ__Opportunity2__r.SBQQ__AmendedContract__c;
                }
            }
        }
        return amendmentOrders;
    }

 
    

}