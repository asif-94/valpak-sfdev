public without sharing class invoiceCCODetails_QueueableCall implements Queueable{
    list<blng__Invoice__c> invList = new list<blng__Invoice__c>();
    
    public invoiceCCODetails_QueueableCall(list<blng__Invoice__c> invList) {
        this.invList = invList;
    }
    public void execute(QueueableContext context) {
         
        //get order product Ids to query OPS
        set<Id> opIds = new set<Id>();
        for(blng__Invoice__c inv : invList) {
            system.debug('inv Id: ' + inv.Id);

            for(blng__InvoiceLine__c invLine : inv.blng__InvoiceInvoiceLines__r) {
                opIds.add(invLine.blng__OrderProduct__c);
                if(invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c <> null) {
                    opIds.add(invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c);
                }
            }
        }

        list<ZVP_Order_Product_Summary__c> opsList = new list<ZVP_Order_Product_Summary__c>([
            SELECT Id, ZVP_Origin_Order_Product__c, ZVP_Clipp_Batch_Id__c
            FROM ZVP_Order_Product_Summary__c 
            WHERE ZVP_Origin_Order_Product__c IN :opIds
        ]);

        system.debug('opslistsize:' + opsList.size());    
        map<Id, ZVP_Order_Product_Summary__c> opSummaryMap = new map<Id, ZVP_Order_Product_Summary__c>();
        for(ZVP_Order_Product_Summary__c ops : opsList) {
            opSummaryMap.put(ops.ZVP_Origin_Order_Product__c, ops);
        }

        //get order product summary record for this invoice line order product
        for(blng__Invoice__c inv : invList) {
            for(blng__InvoiceLine__c invLine : inv.blng__InvoiceInvoiceLines__r) {
                //set offer id
                inv.ZVP_Clipp_Offer_Id__c = invLine.blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Clipp_Offer_Id__c;
                //set batch Ids
                ZVP_Order_Product_Summary__c opSummary;
                if(opSummaryMap.containsKey(invLine.blng__OrderProduct__c)) {
                    opSummary = opSummaryMap.get(invLine.blng__OrderProduct__c);
                }else if(opSummaryMap.containsKey(invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c)) {
                        opSummary = opSummaryMap.get(invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c);
                }
                if(opSummary != null) {
                    if(opSummary.ZVP_Clipp_Batch_Id__c != null) {
                        if(inv.ZVP_Clipp_Batch_Id__c == null) {
                            inv.ZVP_Clipp_Batch_Id__c = opSummary.ZVP_Clipp_Batch_Id__c;
                        } else{
                            inv.ZVP_Clipp_Batch_Id__c += ',' + opSummary.ZVP_Clipp_Batch_Id__c;
                        }
                    }
                }
            }
            system.debug('update invoice: ' + inv.Id + ' invoice clipp batch id: ' + inv.ZVP_Clipp_Batch_Id__c + ' invoice clipp offer id: ' + inv.ZVP_Clipp_Offer_Id__c);
        }

        update invList;
    }
}