/**
 * Created by aturner on 4/23/18.
 */

public without sharing class OrderItemTriggerHandler extends TriggerHandler  {

    private static Boolean hasArtFeeAlreadyRun = false;

    public OrderItemTriggerHandler() {
        
    }

    //overrides
    protected override void beforeInsert() {
        System.debug('OrderItemTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);

    }

    protected override void afterInsert() {
        System.debug('OrderItemTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);
        
    }

    protected override void beforeUpdate() {
        System.debug('OrderItemTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
        System.debug('OrderItemTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);

        reviewTax((list<orderitem>)Trigger.new);

    }

    protected override void afterUpdate() {
        System.debug('OrderItemTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
        System.debug('OrderItemTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
        
        //art fee switched to after insert to access Ids, lookups, and formulas
        list<OrderItem> artFeeEvalList = new list<OrderItem>(); 
        for(orderItem oi : (list<orderItem>)Trigger.new) {
            if( oi.ZVP_Product_Code__c == 'Artwork_Initiation_Fee' && oi.ZVP_Related_Bundle_Grouping_Id__c == null){
                artFeeEvalList.add(oi);
            }
        }
        if(artFeeEvalList.size()> 0){
          //  system.debug(artFeeEvalList.size() + ' art fee order items to evaluate for invoicing grouping');
            system.debug('hasArtFeeAlreadyRun: ' + hasArtFeeAlreadyRun);
            if (hasArtFeeAlreadyRun) {
            return; // prevent recursion
            }
            hasArtFeeAlreadyRun = true;

            reviewArtFeeInvoicing(artFeeEvalList); 
        } 
    }


    public static void reviewTax(list<orderitem> oiList){
        

        //future add check for if amendment get internal tax rate
        set<Id> oiIds = CPQ_Utils.getIdSetFromList(oiList, 'Id');
        map<Id,orderItem> oiDetails = new map<Id, orderItem>([
            SELECT Id, blng__TaxRule__r.Name, SBQQ__QuoteLine__r.ZVP_Estimated_Tax__c, SBQQ__QuoteLine__r.ZVP_Estimated_Tax_Rate__c, 
            ZVP_Override_Tax__c, Order.Account.ZVP_Franchise__r.ZVP_Legal_Entity__r.ZVP_Internal_Tax_Engine_Treatment__c
            FROM OrderItem
            WHERE Id IN :oiIds
          //  AND blng__TaxRule__r.Name IN ('Taxable Rule'  , 'Sovos Taxable Rule')
            
        ]);

        if(oiDetails.size()>0){
            Account[] billActList = [SELECT ID FROM Account WHERE Name = 'CCO Accounts Receivable' and ZVP_Franchise__r.AccountNumber = '3073' LIMIT 1];
            Id billActId;
            if(billActList.size()>0) billActId = billActList[0].Id;

            blng__TaxRule__c[] taxExemptList = [SELECT Id FROM blng__TaxRule__c WHERE Name = 'Tax Exempt' LIMIT 1];
            Id taxExemptId;
            if(taxExemptList.size()>0) taxExemptId = taxExemptList[0].Id;

            
            for(orderitem oi : oiList){
                //get details
                orderitem orderItemDet = oiDetails.get(oi.Id);

                //if CCO
                if(oi.ZVP_Discount_Promotion__c == 'CCO'){
                    if(billActId <> null) oi.blng__BillingAccount__c = billActId;
                    if(taxExemptId <> null) oi.blng__TaxRule__c = taxExemptId;
                    oi.blng__TaxErrorMessage__c = null;
                    oi.blng__TaxStatus__c = 'Completed';
                    oi.SBQQ__TaxAmount__c = 0;

                //non internal taxing franchise    
                } else if(orderItemDet.blng__TaxRule__r.Name == 'Taxable Rule' && orderItemDet.Order.Account.ZVP_Franchise__r.ZVP_Legal_Entity__r.ZVP_Internal_Tax_Engine_Treatment__c == null ){
                    if(taxExemptId <> null) oi.blng__TaxRule__c = taxExemptId;
                    oi.blng__TaxErrorMessage__c = null; oi.blng__TaxStatus__c = 'Completed'; oi.SBQQ__TaxAmount__c = 0;

                //internal taxing franchise    
                } else if(orderItemDet.blng__TaxRule__r.Name == 'Taxable Rule' && orderItemDet.Order.Account.ZVP_Franchise__r.ZVP_Legal_Entity__r.ZVP_Internal_Tax_Engine_Treatment__c <> null){
                    Decimal opTax = 0;
                    if(oi.SBQQ__TaxAmount__c <> null) opTax = oi.SBQQ__TaxAmount__c;

                    if(oi.ZVP_Override_Tax__c == false && opTax <> orderItemDet.SBQQ__QuoteLine__r.ZVP_Estimated_Tax__c) {
                        oi.SBQQ__TaxAmount__c = orderItemDet.SBQQ__QuoteLine__r.ZVP_Estimated_Tax__c; oi.blng__TaxPercentageApplied__c = orderItemDet.SBQQ__QuoteLine__r.ZVP_Estimated_Tax_Rate__c;
                    }

                    oi.blng__TaxErrorMessage__c = null; oi.blng__TaxStatus__c = 'Completed';

                //Sovos copy from quote line
                } else if(orderItemDet.blng__TaxRule__r.Name == 'Sovos Taxable Rule' && oi.blng__TaxStatus__c <> 'Completed'){
                    
                    oi.SBQQ__TaxAmount__c = orderItemDet.SBQQ__QuoteLine__r.ZVP_Estimated_Tax__c; oi.blng__TaxPercentageApplied__c = orderItemDet.SBQQ__QuoteLine__r.ZVP_Estimated_Tax_Rate__c; oi.blng__TaxErrorMessage__c = null; oi.blng__TaxStatus__c = 'Completed';

                }
            }
        }

    }


    public static void reviewArtFeeInvoicing(list<orderitem> artFeeOpList){
        system.debug('OrderItemTriggerHandler reviewArtFeeInvoicing()' );
        //get all orderitems in contract (need for when art fee moved but associated bundle was not in amendment order) 
        //has SBQQ__Contract__c set bc subscription products
        set<Id> contractIds = new set<Id>();
        for(orderitem artFeeOp : artFeeOpList){
            if(artFeeOp.SBQQ__Contract__c <> null){
                contractIds.add(artFeeOp.SBQQ__Contract__c);
            }
        }

        list<OrderItem> opList = new list<OrderItem>([SELECT Id, ServiceDate, blng__InvoiceGrouping__c, blng__InvoiceGroupId__c, blng__InvoiceRunProcessingStatus__c, TotalPrice, ZVP_Related_Bundle_Grouping_Id__c,
        ZVP_Bundle_Grouping_Id__c, Quantity, ZVP_Discount_Promotion__c, SBQQ__QuoteLine__c, SBQQ__QuoteLine__r.SBQQ__Quote__c, ZVP_Product_Code__c , Product2.ZVP_is_Clipper__c,
        Order.ZVP_Contract__c, SBQQ__RevisedOrderProduct__c, SBQQ__RevisedOrderProduct__r.blng__InvoiceGrouping__c, SBQQ__RevisedOrderProduct__r.blng__InvoiceGroupId__c, 
        SBQQ__RevisedOrderProduct__r.ZVP_Related_Bundle_Grouping_Id__c, OrderId, SBQQ__QuoteLine__r.ZVP_Ad_Request__r.ZVP_Support_Level__c, SBQQ__QuoteLine__r.ZVP_Ad_Request__r.ZVP_Support_Level_Reason__c
        from orderitem
        where Order.ZVP_Contract__c IN :contractIds
        LIMIT 10000]);

        //map contract to list of order products
        map<Id, list<OrderItem>> contractToOpMap = new map<Id, list<OrderItem>>();
        list<orderitem> updateList = new list<OrderItem>();
        for(orderitem op : opList){
            if(!contractToOpMap.containsKey(op.Order.ZVP_Contract__c)){
                contractToOpMap.put(op.Order.ZVP_Contract__c, new list<OrderItem>());
            }
            contractToOpMap.get(op.Order.ZVP_Contract__c).add(op);

            //build list of art fee to use for update
            if(op.ZVP_Product_Code__c == 'Artwork_Initiation_Fee' ){
                updateList.add(op);
            }
        }

        //loop art fee order items and evaluate all order items in order
        for(orderitem artFeeOp : updateList){
            system.debug('artfee id: ' + artFeeOp.Id + ' - art fee service date: ' + artFeeOp.ServiceDate + ' - contract: ' + artFeeOp.Order.ZVP_Contract__c);
            //check if revisions
            if(artFeeOp.SBQQ__RevisedOrderProduct__c <> null){
                //copy from revised
                if(artFeeOp.SBQQ__RevisedOrderProduct__r <> null){
                   // system.debug('artfee id: ' + artFeeOp.Id + ' - copying from revised op: ' + artFeeOp.SBQQ__RevisedOrderProduct__c);
                    artFeeOp.ZVP_Related_Bundle_Grouping_Id__c = artFeeOp.SBQQ__RevisedOrderProduct__r.ZVP_Related_Bundle_Grouping_Id__c; artFeeOp.blng__InvoiceGrouping__c = artFeeOp.SBQQ__RevisedOrderProduct__r.blng__InvoiceGrouping__c; artFeeOp.blng__InvoiceGroupId__c = artFeeOp.SBQQ__RevisedOrderProduct__r.blng__InvoiceGroupId__c;
                   
                }

            }
            else if(contractToOpMap.containsKey(artFeeOp.Order.ZVP_Contract__c)){
                list<OrderItem> contractOps = contractToOpMap.get(artFeeOp.Order.ZVP_Contract__c);
                //find triggering bundle for art fee - date match on "premium" case
                for(OrderItem op : contractOps){
                  //  system.debug('...checking op id: ' + op.Id + ' - service date: ' + op.ServiceDate + ' - support level: ' + op.SBQQ__QuoteLine__r.ZVP_Ad_Request__r.ZVP_Support_Level__c + ' - support level reason: ' + op.SBQQ__QuoteLine__r.ZVP_Ad_Request__r.ZVP_Support_Level_Reason__c);
                    //triggering print bundle in this contract. premium/ should have been premium will always have support level reason
                    if( artFeeOp.ServiceDate == op.ServiceDate 
                        && op.Id <> artFeeOp.Id
                        && (op.SBQQ__QuoteLine__r.ZVP_Ad_Request__r.ZVP_Support_Level_Reason__c <> null || op.SBQQ__QuoteLine__r.ZVP_Ad_Request__r.ZVP_Support_Level__c == 'Premium')
                        ){
                            //set related bundle grouping id 
                            artFeeOp.ZVP_Related_Bundle_Grouping_Id__c = op.ZVP_Bundle_Grouping_Id__c;

                            //if clipper product set invoice group
                            if(op.Product2.ZVP_is_Clipper__c == true && artFeeOp.ZVP_Discount_Promotion__c <> 'CCO'){
                                artFeeOp.blng__InvoiceGrouping__c = 'Invoice Group ID'; artFeeOp.blng__InvoiceGroupId__c = 'Clipper';
                            }

                         
                    }
                }
            } else{
                //set to self so no additional calls
                artFeeOp.ZVP_Related_Bundle_Grouping_Id__c = artFeeOp.ZVP_Bundle_Grouping_Id__c;
            }

            system.debug('...final art fee id: ' + artFeeOp.Id + ' - related bundle grouping id: ' + artFeeOp.ZVP_Related_Bundle_Grouping_Id__c );
        } //end art fee op loop
        
        if(updateList.size()>0){
            try {
                update updateList;
            } catch (Exception e) {
                System.debug('OrderItemTriggerHandler reviewArtFeeInvoicing() - error updating art fee order items: ' + e.getMessage());
            }
            
        }
     
                 
    }
    
}