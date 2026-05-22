public without sharing class bkgjob_Batch_AllocateRequestedOrderProd implements Database.batchable<SObject>{
    
    public string query;
    public bkgjob_Batch_AllocateRequestedOrderProd() {
        /*
        query = 'SELECT Id FROM Account ';
        if(!test.isRunningTest()){
            //apex CPU timeout if require specific account. test still checks allocation creation
            query = query + ' WHERE Name = \'CCO Accounts Receivable\' AND ZVP_Franchise__r.AccountNumber = \'3073\' ';
        }
        */
        // Read Inbound Queue That are New / Reprocess Have Batch Id Exists.
        // Batch Id Missisng Logic Will Be Included In Future Release
        query = 'SELECT Id, ZVP_Queue_Type__c, ZVP_Deal_Id__c,ZVP_OPS_Id__c, ZVP_Batch_Id__c, ZVP_Transaction_ID__c, ZVP_Total_Discount_Amount__c, ZVP_Inbound_Key__c, ' +
        'ZVP_Purchase_DateTime__c, ZVP_Certificate_Quantity__c, ZVP_Clipp_Business_Id__c, ZVP_Total_Price__c, ZVP_Error_Message__c, ' +
        'ZVP_Payment_Method_Type__c, ZVP_Amount_Paid__c, ZVP_Promotion_Code_Discount__c, ZVP_Surcharge__c, ZVP_Site_Credit__c, ' +
        'ZVP_Payment_Processor_Id__c, ZVP_Transaction_Type__c, ZVP_Refund_Reason__c, ZVP_Certificate_Transaction_Status__c, ZVP_Billing_Records_Status__c,  ' +
        'ZVP_Selling_Client__c, ZVP_Contract__c, ZVP_Is_FAD__c ' +
        'FROM ZVP_Inbound_Queue__c ' +
        'WHERE ZVP_Queue_Type__c = \'ClippSales\' ' + 
        ' and ZVP_Billing_Records_Status__c = \'SUCCESS\' ' +              
        ' AND ZVP_Allocation_Status__c IN ( \'NEW\', \'REPROCESS\') ' ;

        //future can add more accounts if want to go that route
    }
    

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<ZVP_Inbound_Queue__c> queueList) { 
        set<Id> acctIds = new set<Id>();
        map<Id, list<blng__InvoiceLine__c>> originOpinvLinesMap = new map<Id, list<blng__InvoiceLine__c>>();
        map<string, list<blng__InvoiceLine__c>> busIdGoLiveInvLinesMap = new map<string, list<blng__InvoiceLine__c>>();
        map<string, list<blng__InvoiceLine__c>> busIdOfferInvLinesMap = new map<string, list<blng__InvoiceLine__c>>();
        map<Id, Decimal> invLineRunningBalance = new map<Id, Decimal>();
        map<Id, Decimal> billRecordRunningBalance = new map<Id, Decimal>();
        list<blng__PaymentAllocationInvoiceLine__c> payAllocs = new list<blng__PaymentAllocationInvoiceLine__c>();
        list<blng__CreditNoteAllocation__c> cnAllocs = new list<blng__CreditNoteAllocation__c>();
        list<blng__DebitNoteAllocation__c> dnAllocs = new list<blng__DebitNoteAllocation__c>();
        set<Id> draftInbQue = new set<Id>();

        system.debug('queueList size: ' + queueList.size() );

        Set<Id> inbQueIds = CPQ_Utils.getIdSetFromList(queueList, 'Id');
        for(Account a : [SELECT ID FROM Account WHERE Name = 'CCO Accounts Receivable' 
                            and ZVP_Franchise__r.AccountNumber = '3073' LIMIT 1]){
            acctIds.add(a.Id);
        }

        //get invoice lines that Not Paid
        list<blng__InvoiceLine__c> invLines = new list<blng__InvoiceLine__c>([
            SELECT Id, blng__OrderProduct__c, blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c, blng__Balance__c, blng__Invoice__r.blng__Account__c,
            blng__OrderProduct__r.ZVP_Discount_Promotion__c, ZVP_Product_Code__c,  blng__OrderProduct__r.Order.Account.ZVP_Clipp_Business_Id__c,
            blng__OrderProduct__r.ZVP_Bundle_Grouping_Id__c , blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Clipp_Offer_Id__c, 
            blng__OrderProduct__r.Order.ZVP_Contract__c, blng__OrderProduct__r.Order.AccountId
            FROM blng__InvoiceLine__c 
            WHERE blng__Balance__c > 0
            AND blng__Invoice__r.blng__Account__c IN :acctIds
            AND blng__Invoice__r.blng__InvoiceStatus__c = 'Posted' 
            ORDER BY CreatedDate
            Limit 50000 
        ]);
        if(invLines.size() == 0){
            system.debug('no invoice lines with balance available');
            return; //exit as no invoice lines available for allocation
        } 
            //set initial balance
            for(blng__InvoiceLine__c invLine : invLines){
                invLineRunningBalance.put(invLine.Id, invLine.blng__Balance__c);
            

                //map of origin OP to invoice lines
                Id originOp;
              /*  if(invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c <> null){
                    originOp = invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c;
                } else{
                    originOp = invLine.blng__OrderProduct__c;
                }
                    */
                originOp = invLine.blng__OrderProduct__r.ZVP_Bundle_Grouping_Id__c;
                system.debug('inv line originOP: ' + originOP);
                
                list<blng__InvoiceLine__c> tempList = new list<blng__InvoiceLine__c>();
                if(originOpinvLinesMap.containsKey(originOp)) tempList = originOpinvLinesMap.get(originOp);
                tempList.add(invLine);
                originOpinvLinesMap.put(originOp, tempList);
    
    
                //map of business id to invoice lines. will prioritize go live balance forward
                if(invLine.ZVP_Product_Code__c == 'Go_Live_Balance_Forward'){
                    string busId = string.valueOf(invLine.blng__OrderProduct__r.Order.Account.ZVP_Clipp_Business_Id__c);
                    list<blng__InvoiceLine__c> tempList2 = new list<blng__InvoiceLine__c>();
                    if(busIdGoLiveInvLinesMap.containsKey(busId)) tempList2 = busIdGoLiveInvLinesMap.get(busId);
                    tempList2.add(invLine);
                    busIdGoLiveInvLinesMap.put(busId, tempList2);
                } else{
                    string offerId = invLine.blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Clipp_Offer_Id__c;
                    list<blng__InvoiceLine__c> tempList2 = new list<blng__InvoiceLine__c>();
                    if(busIdOfferInvLinesMap.containsKey(offerId)) tempList2 = busIdOfferInvLinesMap.get(offerId);
                    tempList2.add(invLine);
                    busIdOfferInvLinesMap.put(offerId, tempList2);
                }
            }

        //get payments
        list<blng__Payment__c> payList = new list<blng__Payment__c>([
            SELECT Id, ZVP_Requested_Allocate_Origin_Order_Prod__c, blng__Balance__c, blng__Account__c, ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c, 
            ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, ZVP_Source_Inbound_Queue__r.ZVP_Payment_Method_Type__c, ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c
            FROM blng__Payment__c 
            WHERE blng__Balance__c > 0
            AND ZVP_Source_Inbound_Queue__c in :inbQueIds
            AND blng__Status__c = 'Posted'
            AND blng__Account__c IN :acctIds
        ]);
        for(blng__Payment__c p : payList){
            system.debug('payment starting balance: ' + p.id + ' ' + p.blng__Balance__c);
            system.debug('payment requested OP: ' + p.ZVP_Requested_Allocate_Origin_Order_Prod__c);
            billRecordRunningBalance.put(p.Id, p.blng__Balance__c);
        }


        //get credit note lines
        //includes draft so know to not mark Allocation Status Complete
        list<blng__CreditNoteLine__c> cnLines = new list<blng__CreditNoteLine__c>([
            SELECT Id, blng__CreditNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c, blng__CreditNote__r.blng__Account__c, blng__CreditNote__r.ZVP_Source_Inbound_Queue__c,
                blng__Balance__c, blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c, blng__Status__c, blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c,
                blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Payment_Method_Type__c, blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c
            FROM blng__CreditNoteLine__c 
            WHERE blng__Balance__c > 0 
            AND blng__CreditNote__r.ZVP_Source_Inbound_Queue__c in :inbQueIds
          //  AND blng__Status__c = 'Posted'
            AND blng__CreditNote__r.blng__Account__c IN :acctIds
        ]);
        for(blng__CreditNoteLine__c cnl : cnLines){
            system.debug('credit starting balance: ' + cnl.id + ' ' + cnl.blng__Balance__c);
            system.debug('credit requested OP: ' + cnl.blng__CreditNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c);
            billRecordRunningBalance.put(cnl.Id, cnl.blng__Balance__c);
        }

        //get debit note lines
        list<blng__DebitNoteLine__c> dnLines = new list<blng__DebitNoteLine__c>([
            SELECT Id, blng__DebitNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c, blng__DebitNote__r.blng__Account__c, blng__AvailableBalance__c, 
            blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c, blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Payment_Method_Type__c,
            blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c
            FROM blng__DebitNoteLine__c 
            WHERE blng__AvailableBalance__c > 0 
            AND blng__DebitNote__r.ZVP_Source_Inbound_Queue__c in :inbQueIds
            AND blng__Status__c = 'Posted'
            AND blng__DebitNote__r.blng__Account__c IN :acctIds
        ]);
        for(blng__DebitNoteLine__c dnl : dnLines){
            system.debug('debit starting balance: ' + dnl.id + ' ' + dnl.blng__AvailableBalance__c);
            system.debug('debit requested OP: ' + dnl.blng__DebitNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c);
            billRecordRunningBalance.put(dnl.Id, dnl.blng__AvailableBalance__c);
        }

        //debit notes go first to increase invoice line balance
        //allocate debits to invoice lines (make sure don't overallocate)
        if(dnLines.size()>0){
            for(blng__DebitNoteLine__c dnl : dnLines){
                //skip FAD
                if(dnl.blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c) continue;

                system.debug('dn: ' + dnl.blng__DebitNote__c);
                string busId;
                if(dnl.blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c <> null) busId = string.ValueOf(dnl.blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c);

                string dealId;
                if(dnl.blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c <> null) dealId = string.ValueOf(dnl.blng__DebitNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c);
                list<blng__InvoiceLine__c> ilList = new list<blng__InvoiceLine__c>();
                string reqId = dnl.blng__DebitNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c;
                if(reqId <> null) reqId = reqId.left(15);
                if(reqId <> null && originOpinvLinesMap.containsKey(reqId)) {
                    ilList = originOpinvLinesMap.get(reqId);
                }else if(busIdGoLiveInvLinesMap.containsKey(busId)){
                    ilList = busIdGoLiveInvLinesMap.get(busId);
                }else if(busIdOfferInvLinesMap.containsKey(dealId)){
                    ilList = busIdOfferInvLinesMap.get(dealId);
                }

                if(ilList.size()>0){
                    for(blng__InvoiceLine__c il : ilList){
                        system.debug('dn inv line potential: ' + il.Id);
                        decimal sourceBalance = billRecordRunningBalance.get(dnl.Id);
                        decimal invBalance = invLineRunningBalance.get(il.Id);
                        decimal allocAmt = sourceBalance;
                        system.debug('source balance: ' + sourceBalance);
                        system.debug('inv line balance: ' + invBalance);
                        system.debug('alloc amount: ' + allocAmt);

                        if(allocAmt > 0){
                            invLineRunningBalance.put(il.Id, invBalance + allocAmt);
                            billRecordRunningBalance.put(dnl.Id, sourceBalance - allocAmt);

                            //create cn allocation invoice line record
                            system.debug('create dn alloc for ' + allocAmt);
                            dnAllocs.add(new blng__DebitNoteAllocation__c(
                                blng__DebitNoteLine__c = dnl.Id,
                                blng__DebitNote__c = dnl.blng__DebitNote__c,
                                blng__InvoiceLine__c = il.Id,
                                blng__Amount__c = allocAmt,
                                blng__Type__c = 'Allocation'
                            ));
                        } 
                    } 
                } 
            } 
        } 

 
        //allocate payments to invoice lines (make sure don't overallocate)
        if(payList.size()>0){
            for(blng__Payment__c p : payList){
                system.debug('payment: ' + p.Id);
                //skip FAD
                if(p.ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c) continue;

                string busId;
                if(p.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c <> null) busId = string.ValueOf(p.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c);
                string dealId;
                if(p.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c <> null) dealId = string.ValueOf(p.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c);
                list<blng__InvoiceLine__c> ilList = new list<blng__InvoiceLine__c>();

                string reqId = p.ZVP_Requested_Allocate_Origin_Order_Prod__c;
                if(reqId <> null) reqId = reqId.left(15);
                if(reqId <> null && originOpinvLinesMap.containsKey(reqId)) {
                    ilList = originOpinvLinesMap.get(reqId);
                }else if(busIdGoLiveInvLinesMap.containsKey(busId)){
                    ilList = busIdGoLiveInvLinesMap.get(busId);
                }else if(busIdOfferInvLinesMap.containsKey(dealId)){
                    ilList = busIdOfferInvLinesMap.get(dealId);
                }

                if(ilList.size()>0){
                    for(blng__InvoiceLine__c il : ilList){
                        system.debug('payment inv line potential: ' + il.Id);
                        decimal sourceBalance = billRecordRunningBalance.get(p.Id);
                        decimal invBalance = invLineRunningBalance.get(il.Id);
                        decimal allocAmt = (invBalance < sourceBalance) ? invBalance : sourceBalance;
                        system.debug('source balance: ' + sourceBalance);
                        system.debug('inv line balance: ' + invBalance);
                        system.debug('alloc amount: ' + allocAmt);


                        if(allocAmt > 0){
                            invLineRunningBalance.put(il.Id, invBalance - allocAmt);
                            billRecordRunningBalance.put(p.Id, sourceBalance - allocAmt);

                            //create payment allocation invoice line record
                            system.debug('create payment alloc for ' + allocAmt);
                            payAllocs.add(new blng__PaymentAllocationInvoiceLine__c(
                                blng__Payment__c = p.Id,
                                blng__InvoiceLine__c = il.Id,
                                blng__Amount__c = allocAmt,
                                blng__Type__c = 'Allocation'
                            ));
                        } //close allocAmt
                    } //end ilList
                } //close ilList
            } //end paylist
        } //close paylist

        //allocate credits to invoice lines (make sure don't overallocate)
        if(cnLines.size()>0){
            for(blng__CreditNoteLine__c cnl : cnLines){
                system.debug('cn: ' + cnl.blng__CreditNote__c);

                //skip FAD
                if(cnl.blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c) continue;

                //records draft CN and skip
                if(cnl.blng__Status__c == 'Draft'){
                    draftInbQue.add(cnl.blng__CreditNote__r.ZVP_Source_Inbound_Queue__c);
                    continue;
                }

                string busId;
                if(cnl.blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c <> null) busId = string.ValueOf(cnl.blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c);
                string dealId;
                if(cnl.blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c <> null) dealId = string.ValueOf(cnl.blng__CreditNote__r.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c);
                list<blng__InvoiceLine__c> ilList = new list<blng__InvoiceLine__c>();
                string reqId = cnl.blng__CreditNote__r.ZVP_Requested_Allocate_Origin_Order_Prod__c;
                if(reqId <> null) reqId = reqId.left(15);
                if(reqId <> null && originOpinvLinesMap.containsKey(reqId)) {
                    ilList = originOpinvLinesMap.get(reqId);
                }else if(busIdGoLiveInvLinesMap.containsKey(busId)){
                    ilList = busIdGoLiveInvLinesMap.get(busId);
                }else if(busIdOfferInvLinesMap.containsKey(dealId)){
                    ilList = busIdOfferInvLinesMap.get(dealId);
                }

                if(ilList.size()>0){
                    for(blng__InvoiceLine__c il : ilList){
                        system.debug('credit inv line potential: ' + il.Id);
                        decimal sourceBalance = billRecordRunningBalance.get(cnl.Id);
                        decimal invBalance = invLineRunningBalance.get(il.Id);
                        decimal allocAmt = (invBalance < sourceBalance) ? invBalance : sourceBalance;
                        system.debug('source balance: ' + sourceBalance);
                        system.debug('inv line balance: ' + invBalance);
                        system.debug('alloc amount: ' + allocAmt);


                        if(allocAmt > 0){
                            invLineRunningBalance.put(il.Id, invBalance - allocAmt);
                            billRecordRunningBalance.put(cnl.Id, sourceBalance - allocAmt);

                            //create cn allocation invoice line record
                            system.debug('create cn alloc for ' + allocAmt);
                            cnAllocs.add(new blng__CreditNoteAllocation__c(
                                blng__CreditNoteLine__c = cnl.Id,
                                blng__InvoiceLine__c = il.Id,
                                blng__Amount__c = allocAmt,
                                blng__Type__c = 'Allocation'
                            ));
                        } 
                    } 
                } 
            } 
        } 

        //insert debit allocations
        Boolean saveError = false;
        if(dnAllocs.size()>0){
            try{
                insert dnAllocs;
            } catch(exception e){
                system.debug('debit allocation failed: ' + e);
                saveError = true;
            }
        }

        //insert payment allocations
        if(payAllocs.size()>0){
            try{
                insert payAllocs;
            } catch(exception e){
                system.debug('payment allocation failed: ' + e);
                saveError = true;
            }
        }

        //insert credit allocations
        if(cnAllocs.size()>0){
            try{
                insert cnAllocs;
            } catch(exception e){
                system.debug('credit allocation failed: ' + e);
                saveError = true;
            }
        }
        if ( saveError == false){   // No Save Errors
            for ( ZVP_Inbound_Queue__c inb: queueList){
                system.debug('inb Id: ' + inb.Id);
                //set to success if FAD as not auto allocated
                if(inb.ZVP_Is_FAD__c){
                    inb.ZVP_Allocation_Status__c  = 'SUCCESS';
                }
                //set to success unless pending CN post
                else if(!draftInbQue.contains(inb.Id)) inb.ZVP_Allocation_Status__c  = 'SUCCESS';
            }
            update queueList;
        }

    }

    public void finish(Database.BatchableContext BC) {

    }



}