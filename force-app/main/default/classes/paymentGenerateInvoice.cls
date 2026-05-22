/*
 * Purpose: Update Override Next Billing Date on order products so they are picked up to be invoiced
 * 
 * 06/15/2020	Elle Baird	Created 
 * 07/01/2020	Elle Baird	Added logic for sub invoice lines
 * 09/16/2021	Elle Baird	Only update if invoice will be paid in full
 * 10/11/2021	Elle Baird	Include revised order products under orig top OP
 * 05/18/2022	Elle Baird	Switch to use blng__TotalBilling__c
 * 06/09/2022	Elle Baird	Add logic for amend order prod that have completed parents
 */
  
 public  without sharing class paymentGenerateInvoice {
    
    public static void createInvoices(List<blng__Payment__c> postedPayments){
      	//variables
        List<AggregateResult> aggResults = new List<AggregateResult>();
      //  Map<Id, Decimal> unallocByAcct = new Map<Id, Decimal>();
        Set<Id> paymentIds = new Set<Id>(); 
        Set<Id> acctIds = new Set<Id>();
        Set<Id> orderProdIds = new Set<Id>();
        Set<Id> invoicedOrderProdIds = new Set<Id>();
        List<OrderItem> orderprods = new List<OrderItem>();
        Map<Id, List<OrderItem>> topAllOrderProd = new Map<Id, List<OrderItem>>();
        Map<Id,Id> topOrderProdIdAcctId = new Map<Id,Id>();
        List<OrderItem> orderprodsUpdate = new List<OrderItem>();
        Decimal availAmount = 0;
        Decimal opAmount = 0;
        Id accountId;
        Id contractId;
        Map<Id, Id> payConsentedContract = new map<Id, Id>();
        Map<Id, list<blng__Payment__c>> acctPayMap = new map<Id, list<blng__Payment__c>>(); 
        map<Id, Decimal> payRunBal = new map<Id, Decimal>();
        map<Id, Id> opContractMap = new map<Id, Id>();
        list<Id> payAvail = new list<Id>();
        set<Id> contractIds = new set<Id>();
               
        //get unallocated payment balances by account
        //Must requery balance as allocations may have been inserted in same apex transaction or running as queueable
        paymentIds = CPQ_Utils.getIdSetFromList(postedPayments, 'Id');
        acctIds = CPQ_Utils.getIdSetFromList(postedPayments, 'blng__Account__c');

        list<blng__Payment__c> payList = new list<blng__Payment__c>([
            SELECT blng__Account__c , blng__Balance__c, ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Contract__c
            FROM blng__Payment__c 
            WHERE blng__Account__c IN: acctIds
            AND blng__Account__r.ZVP_Unpaid_Invoice_Balance__c = 0
            AND ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Contract__c <> null //must be tied to a contract consent
            AND blng__Balance__c > 0

        ]);

        for(blng__Payment__c p : payList){
            //payment running balance
            payRunBal.put(p.Id, p.blng__Balance__c);

            //consented payments
            payConsentedContract.put(p.Id, p.ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Contract__c);
            contractIds.add(p.ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Contract__c);
            
            //account to payments map
            list<blng__Payment__c> tempList = new list<blng__Payment__c>();
            if(acctPayMap.containsKey(p.blng__Account__c)) tempList = acctPayMap.get(p.blng__Account__c);
            tempList.add(p);
            acctPayMap.put(p.blng__Account__c, tempList);

        }

        //get order products for accounts with a balance. limit to future billing dates otherwise picks up orders pre SF Billing
        date todayDate = system.today(); 
        orderprods = [SELECT Id, blng__NextBillingDate__c, blng__OverrideNextBillingDate__c, blng__BillThroughDateOverride__c, OrderId , Order.AccountId, ServiceDate, 
                      SBQQ__RequiredBy__c, TotalPrice, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, ZVP_Invoice_Description__c, blng__PendingBillings__c, SBQQ__RevisedOrderProduct__c,
                      SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, ZVP_Product_Code__c,  Order.ZVP_Contract__c
                      FROM OrderItem 
                      WHERE Order.ZVP_Contract__c IN :contractIds
                      AND blng__InvoiceRunProcessingStatus__c = 'Pending Billing'
                      AND (blng__OverrideNextBillingDate__c > :todayDate OR blng__NextBillingDate__c > :todayDate OR blng__BillThroughDateOverride__c > :todayDate)
                      ORDER BY Order.AccountId, ServiceDate, Createddate
                      ];
        orderProdIds = CPQ_Utils.getIdSetFromList(orderprods, 'Id');
        
        //build order product maps - key is top level OP
        //map class so don't need to check && !topOrderProdIdAcctId.containsKey(op.Id)
        for(OrderItem op : orderprods){
            //get contract
            opContractMap.put(op.Id, op.Order.ZVP_Contract__c);
            
            //orig bundle top level
            if(op.SBQQ__RequiredBy__c == null && op.SBQQ__RevisedOrderProduct__c == null ) {
                system.debug('orig top: ' + op.Id);
                topOrderProdIdAcctId.put(op.Id, op.Order.AccountId);
                if(topAllOrderProd.containsKey(op.Id)){
                    List<OrderItem> opList = topAllOrderProd.get(op.Id);
                    opList.add(op);
                    topAllOrderProd.put(op.Id, opList);
                }
                else {
                    topAllOrderProd.put(op.Id, new List<OrderItem>{op});
                }
            //orig bundle down 1 level
            } else if(op.SBQQ__RequiredBy__c <> null && op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c == null && op.SBQQ__RevisedOrderProduct__c == null){
                system.debug('orig child: ' + op.Id);
                topOrderProdIdAcctId.put(op.SBQQ__RequiredBy__c, op.Order.AccountId); 
                if(topAllOrderProd.containsKey(op.SBQQ__RequiredBy__c)){
                    List<OrderItem> opList = topAllOrderProd.get(op.SBQQ__RequiredBy__c);
                    opList.add(op);
                    topAllOrderProd.put(op.SBQQ__RequiredBy__c, opList);
                }
                else {
                    topAllOrderProd.put(op.SBQQ__RequiredBy__c, new List<OrderItem>{op});
                }  
            //orig bundle down 2 levels
            } else if(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null && op.SBQQ__RevisedOrderProduct__c == null){
                system.debug('orig grandchild: ' + op.Id);
                topOrderProdIdAcctId.put(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, op.Order.AccountId); 
                if(topAllOrderProd.containsKey(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c)){
                    List<OrderItem> opList = topAllOrderProd.get(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c);
                    opList.add(op);
                    topAllOrderProd.put(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, opList);
                }
                else {
                    topAllOrderProd.put(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, new List<OrderItem>{op});
                } 
            //amend top level
            } else if(op.SBQQ__RequiredBy__c == null && op.SBQQ__RevisedOrderProduct__c <> null ) {
                system.debug('amend top: ' + op.Id);
                topOrderProdIdAcctId.put(op.SBQQ__RevisedOrderProduct__c, op.Order.AccountId);
                if(topAllOrderProd.containsKey(op.SBQQ__RevisedOrderProduct__c)){
                    List<OrderItem> opList = topAllOrderProd.get(op.SBQQ__RevisedOrderProduct__c);
                    opList.add(op);
                    topAllOrderProd.put(op.SBQQ__RevisedOrderProduct__c, opList);
                }
                else {
                    topAllOrderProd.put(op.SBQQ__RevisedOrderProduct__c, new List<OrderItem>{op});
                } 
            //amend bundle down 1 level    
            } else if(op.SBQQ__RequiredBy__c <> null && op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c == null && op.SBQQ__RevisedOrderProduct__c <> null){
                system.debug('amend child: ' + op.Id);
                topOrderProdIdAcctId.put(op.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, op.Order.AccountId); 
                if(topAllOrderProd.containsKey(op.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c)){
                    List<OrderItem> opList = topAllOrderProd.get(op.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c);
                    opList.add(op);
                    topAllOrderProd.put(op.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, opList);
                }
                else {
                    topAllOrderProd.put(op.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, new List<OrderItem>{op});
                }
            //amend bundle down 2 levels
            } else if(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null && op.SBQQ__RevisedOrderProduct__c <> null){
                system.debug('amend grandchild: ' + op.Id);
                topOrderProdIdAcctId.put(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, op.Order.AccountId); 
                if(topAllOrderProd.containsKey(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c)){
                    List<OrderItem> opList = topAllOrderProd.get(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c);
                    opList.add(op);
                    topAllOrderProd.put(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, opList);
                }
                else {
                    topAllOrderProd.put(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, new List<OrderItem>{op});
                }  
            } 
        }
        
 
        //loop through top order products (should be in order of start date)          
        for(Id opId : topOrderProdIdAcctId.keySet()){
            opAmount = 0; //reset
            availAmount = 0; //reset
            accountId = topOrderProdIdAcctId.get(opId);
            system.debug('new bundle group start: ' + opid);           

            if(acctPayMap.containsKey(accountId)){
            	//get unallocated payment balance using consent info if exists
                if(opContractMap.containsKey(opId)) contractId = opContractMap.get(opId);
                system.debug('Op contract: ' + contractId);
                for(blng__Payment__c pay : acctPayMap.get(accountId)){
                    system.debug('start payment loop: '+ pay.Id);
                    //payment from consented contract
                    if(payConsentedContract.containsKey(pay.Id)){
                        if(payConsentedContract.get(pay.Id) == contractId){
                            //add to top of list so they are used up first
                            if(payAvail.size()==0){
                                payAvail.add(pay.Id); 
                            } else{
                                payAvail.add(0, pay.Id);
                            }
                            availAmount += payRunBal.get(pay.Id);
                        }

                    } else{
                        //payment not tied to a specific contract
                        payAvail.add(pay.Id);
                        availAmount += payRunBal.get(pay.Id);
                    }
                 
                }

                if(availAmount > 0){
                    system.debug('Account available to allocate amount: $' + availAmount);
                    List<OrderItem> bundleOPs = topAllOrderProd.get(opId);
                    for(OrderItem op2 : bundleOPs){
                        system.debug('EMB bundle line: ' + op2.id + ' - ' + op2.ZVP_Product_Code__c + ' ' + op2.ServiceDate + ' $'+ op2.blng__PendingBillings__c);
                        system.debug('EMB op bundle amount before adding op2 line: ' + opAmount);
                       /*
                        //ROUND 3 DECIMALS TO 2 DECIMALS!!
                        Decimal toRound = op2.TotalPrice;
                        Decimal rounded = toRound.setScale(2, System.RoundingMode.HALF_UP);
						opAmount += rounded;
                        */
						opAmount += op2.blng__PendingBillings__c;
                        system.debug('EMB op bundle amount after adding op2 line: ' + opAmount);
                        op2.blng__OverrideNextBillingDate__c = todayDate;
                    }
                    
                    //add bundle if it will be paid in full
                    if(opAmount <= availAmount){
                        system.debug('EMB bundle added for ONBD update');
                        orderprodsUpdate.addall(topAllOrderProd.get(opId));  
                    }
                    availAmount = availAmount - opAmount;
                    system.debug('availAmount 2: ' + availAmount);
                    //unallocByAcct.put(accountId, availAmount);
                    Decimal reduceAmount = opAmount;
                    for(Id pId : payAvail){
                        if(reduceAmount == 0) break;
                        Decimal payBal = payRunBal.get(pId);
                        system.debug('update payBal of ' + pId +' current payBal: ' + payBal);
                        system.debug('reduce amount: ' + reduceAmount);
                        if(payBal > 0){
                            if(payBal >= reduceAmount){
                                payRunBal.put(pId, payBal - reduceAmount);
                                reduceAmount = 0;
                            } else{
                                payRunBal.put(pId, 0);
                                reduceAmount -= payBal;
                            }
                        }
                        system.debug('updated payBal: ' + payRunBal.get(pId));
                        
                    }

                }    
            }
        }    
        
        update orderprodsUpdate;
             
	} //end method
} //end class