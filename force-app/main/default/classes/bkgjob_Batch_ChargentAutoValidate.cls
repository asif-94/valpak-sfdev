/*
 * Created by Elle Baird 7/25/2023
 * 
 * Code will batch process SFB Chargent Orders set on recurring to auto validate charges 
 * 
 */

 public without sharing class bkgjob_Batch_ChargentAutoValidate implements Database.batchable<SObject> {
    public string query;
    
        /**************************************************************************************************************
         * Get SFB Chargent Orders set to recurring in next 7 days with active consent
         **************************************************************************************************************/
        public bkgjob_Batch_ChargentAutoValidate() {
            query = 'select id, ChargentOrders__Charge_Amount__c, ChargentOrders__Next_Scheduled_Payment__c, ZVP_Recurring_Verified__c, ZVP_Recurring_Verified_By__r.Name ' +
                    'from ChargentOrders__ChargentOrder__c  ' +
                    'where (ZVP_Recurring_Verified__c = false or ZVP_Recurring_Verified_By__r.Name = \'SFINT\') ' +
                    'and ChargentOrders__Payment_Status__c =\'Recurring\'  ' +
                    'and ZVP_Next_Transaction_Date_within_7_Days__c = true ' +
                    'and ChargentOrders__Account__r.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true ' +
                    'and Id in (select ZVP_Chargent_Order__c from ZVP_Payment_Consent__c where ZVP_Consent_Status__c =\'Active\'  ) ';
                    
        }
    
        public Database.QueryLocator start(Database.BatchableContext BC) {
            //system.debug('Query' + query);
            return Database.getQueryLocator(query);
        }
    
        public void execute(Database.BatchableContext BC, List<ChargentOrders__ChargentOrder__c> lstco ) {
            
            /**************************************************************************************************************
             * Get associated consents and map to Chargent Order
             **************************************************************************************************************/
            set<id> chargId = CPQ_Utils.getIdSetFromList(lstco, 'Id');
            list<ZVP_Payment_Consent__c> consents = new list<ZVP_Payment_Consent__c>([
                select ZVP_Chargent_Order__c, ZVP_Contract__c, ZVP_Recurring_Charge_Amount__c, ZVP_One_Time_Charge_Amount__c, 
                    ZVP_One_Time_Requested_Date__c, ZVP_Preferred_Billing_Date_Day__c, ZVP_Frequency__c, ZVP_Pay_Schedule__c, ZVP_Payment_Recurrence__c,
                    ZVP_Contract__r.ZVP_Contract_Balance__c, ZVP_Account__r.ZVP_Total_Balance_Due__c
                from ZVP_Payment_Consent__c 
                where ZVP_Consent_Status__c ='Active' 
                and ((ZVP_Contract__c <> null AND ZVP_Frequency__c <> 'Weekly') OR ZVP_Payment_Recurrence__c = 'Flat Amount Recurring')
                and ZVP_Chargent_Order__c IN :chargId
            ]);
            
            map<Id, list<ZVP_Payment_Consent__c>> mapCoConsents = new map<Id, list<ZVP_Payment_Consent__c>>();
            for(ZVP_Payment_Consent__c c : consents){
                system.debug('consent id: ' + c.Id + ' on chargent order: ' + c.ZVP_Chargent_Order__c);
                list<ZVP_Payment_Consent__c> temp = new list<ZVP_Payment_Consent__c>();
                if(mapCoConsents.containsKey(c.ZVP_Chargent_Order__c)) temp = mapCoConsents.get(c.ZVP_Chargent_Order__c);
                temp.add(c);
                mapCoConsents.put(c.ZVP_Chargent_Order__c, temp);
            }
            
            /**************************************************************************************************************
             * Get order products for consented contracts
             * Map to contract
             * Group by top parent order product
             **************************************************************************************************************/
            set<Id> contractIds = new set<Id>();
            contractIds = CPQ_Utils.getIdSetFromList(consents, 'ZVP_Contract__c');
            list<OrderItem> orderprods = new list<OrderItem>([
                SELECT Id, blng__NextBillingDate__c, blng__OverrideNextBillingDate__c, blng__BillThroughDateOverride__c, OrderId , Order.AccountId, ServiceDate, Order.ZVP_Contract__c, 
                          SBQQ__RequiredBy__c, TotalPrice, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, ZVP_Invoice_Description__c, blng__PendingBillings__c, SBQQ__RevisedOrderProduct__c,
                          SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RevisedOrderProduct__c, ZVP_Product_Code__c, SBQQ__QuoteLine__r.SBQQ__NetTotal__c,
                          ZVP_Bundle_Grouping_Id__c
                FROM OrderItem 
                where Order.ZVP_Contract__c IN :contractIds
                ORDER BY Order.AccountId, ServiceDate, Createddate
                
            ]);
            
            set<Id> opIds = new set<Id>();
            map<Id, list<OrderItem>> contractOpMap = new map<Id, list<OrderItem>>();
    
            for(OrderItem oi : orderprods){
                opIds.add(oi.Id);
                list<orderItem> temp = new list<orderItem>();
                if(contractOpMap.containsKey(oi.Order.ZVP_Contract__c)) temp = contractOpMap.get(oi.Order.ZVP_Contract__c);
                temp.add(oi);
                contractOpMap.put(oi.Order.ZVP_Contract__c, temp);
            }
            
            Map<Id, List<OrderItem>> topAllOrderProd = new Map<Id, List<OrderItem>>();
            Map<Id, List<OrderItem>> contractTopOrderProd = new Map<Id, List<OrderItem>>();

            for(OrderItem op : orderprods){
                //add to map of grouping id to order prods
                List<OrderItem> opList = new List<OrderItem>();
                if(topAllOrderProd.containsKey(op.ZVP_Bundle_Grouping_Id__c)){
                    opList = topAllOrderProd.get(op.ZVP_Bundle_Grouping_Id__c);
                }
                opList.add(op);
                topAllOrderProd.put(op.ZVP_Bundle_Grouping_Id__c, opList);
                
                //add to contract map of top order OPs if current order item is the original top OP
                if(op.Id == op.ZVP_Bundle_Grouping_Id__c){
                    List<OrderItem> topOps = new List<OrderItem>();
                    if(contractTopOrderProd.containsKey(op.Order.ZVP_Contract__c)) {
                        topOps = contractTopOrderProd.get(op.Order.ZVP_Contract__c);
                    }
                    topOps.add(op);
                    contractTopOrderProd.put(op.Order.ZVP_Contract__c, topOps);
                }
            } 
            
            /**************************************************************************************************************
             * Get associated invoice lines and sub invoice lines
             * Store partially paid invoices
             **************************************************************************************************************/
            set<Id> opInPartialPaidInv = new set<Id>();
            
            //get invoice lines
            list<blng__InvoiceLine__c> invLines = new list<blng__InvoiceLine__c>([
                select id, blng__OrderProduct__c, blng__Invoice__r.blng__InvoiceStatus__c, blng__Invoice__r.blng__TotalAmount__c, blng__Invoice__r.blng__Balance__c
                from blng__InvoiceLine__c 
                where blng__Invoice__r.blng__InvoiceStatus__c ='Posted'
                and blng__OrderProduct__c IN :opIds]);
            
            for(blng__InvoiceLine__c il : invLines){
                if(il.blng__Invoice__r.blng__TotalAmount__c <> il.blng__Invoice__r.blng__Balance__c) opInPartialPaidInv.add(il.blng__OrderProduct__c);
            }
            
            //get sub invoice lines
            list<blng__SubInvoiceLine__c> subInvLines = new list<blng__SubInvoiceLine__c>([
                select id, blng__OrderProduct__c, blng__InvoiceLine__r.blng__Invoice__r.blng__InvoiceStatus__c, blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c, blng__InvoiceLine__r.blng__Invoice__r.blng__Balance__c
                from blng__SubInvoiceLine__c 
                where blng__InvoiceLine__r.blng__Invoice__r.blng__InvoiceStatus__c ='Posted' 
                and blng__OrderProduct__c IN :opIds
                ]);
            
            for(blng__SubInvoiceLine__c sil : subInvLines){
                if(sil.blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c <> sil.blng__InvoiceLine__r.blng__Invoice__r.blng__Balance__c) opInPartialPaidInv.add(sil.blng__OrderProduct__c); 
            }
            
            /**************************************************************************************************************
             * Loop Chargent Orders and Check if Able to Auto Verify or if Need Manual Review
             * Manual Review if
             * * Multiple active consents
             * * Multiple mailings in time fram
             * * Charge amount <> consent amount
             * * No outstanding balance (flat amount recurring)
             * * Bundle total does not match consent amount (fixed recurring)
             * * Next Transaction Date day does not match consented date
             **************************************************************************************************************/
            set<ChargentOrders__ChargentOrder__c> manualReviewChargent = new set<ChargentOrders__ChargentOrder__c>();
            list<ChargentOrders__ChargentOrder__c> updateCO = new list<ChargentOrders__ChargentOrder__c>();
    
            for(ChargentOrders__ChargentOrder__c co : lstco){

                system.debug(co.Id + ' current ZVP_Recurring_Verified__c: ' + co.ZVP_Recurring_Verified__c );

                //check if CO has consents that meet criteria
                if(!mapCoConsents.containsKey(co.Id)){
                    system.debug('no eligible consents. skip');
                    continue;
                }
                
                ZVP_Payment_Consent__c consent = mapCoConsents.get(co.Id)[0];
    
                //multiple active consents
                if(mapCoConsents.get(co.Id).size()<>1){
                    system.debug('manual review - no/ multiple active consents');
                    manualReviewChargent.add(co);
                    continue;
                }
    
                decimal consentAmount = 0;
                //if next transaction date is not consent billing date then manual
                if(consent.ZVP_Payment_Recurrence__c.contains('Recurring')){ 
                    consentAmount = consent.ZVP_Recurring_Charge_Amount__c;
                    if(co.ChargentOrders__Next_Scheduled_Payment__c.day() <> preferredDateAsInt(consent.ZVP_Preferred_Billing_Date_Day__c)){
                        system.debug('manual review - next transaction date is not consent recurring billing date');
                        manualReviewChargent.add(co);
                        continue; 
                    }
                } else {
                    //one time
                    consentAmount = consent.ZVP_One_Time_Charge_Amount__c;
                    if(consent.ZVP_One_Time_Requested_Date__c == null || co.ChargentOrders__Next_Scheduled_Payment__c <> consent.ZVP_One_Time_Requested_Date__c){
                        system.debug('manual review - next transaction date is not consent one time date');
                        manualReviewChargent.add(co);
                        continue;
                    }
                }
    
                if(co.ChargentOrders__Charge_Amount__c <> consentAmount){
                    system.debug('manual review - charge amount is not consent amount');
                    manualReviewChargent.add(co);
                    continue; 
                }
    
                
                //chargeBundleTopOp logic
                    //if consent is before then next bundle that falls between current month’s charge day of month and next month’s charge day of month
                    //if consent is after then pull closest bundle in the past that falls between current month’s charge day of month and previous month’s charge day of month
                if(consent.ZVP_Payment_Recurrence__c <> 'Flat Amount Recurring'){
                    //already sorted by date
                    list<OrderItem> checkBundleTopOps = new List<OrderItem>();
                    list<OrderItem> checkBundleNonZeroTopOps = new List<OrderItem>();
                    map<Id, Decimal> topBundleTotal = new map<Id, Decimal>();
                    Date fromDate;
                    Date toDate;
                    //op service date needs to be between these 2 dates where Next Scheduled Payment can be equal
                    if(consent.ZVP_Pay_Schedule__c == 'After'){
                        fromDate = co.ChargentOrders__Next_Scheduled_Payment__c.addMonths(-1);
                        toDate = co.ChargentOrders__Next_Scheduled_Payment__c.addDays(1);
                    }else { //recurring before AND one time blanks
                        fromDate = co.ChargentOrders__Next_Scheduled_Payment__c.addDays(-1);
                        toDate = co.ChargentOrders__Next_Scheduled_Payment__c.addMonths(1);
                    }
        
                    system.debug('fromDate: ' + fromDate);
                    system.debug('toDate: ' + toDate);
                    system.debug('consent.ZVP_Contract__c: ' + consent.ZVP_Contract__c);
                    system.debug('contractTopOrderProd contains contract: ' + contractTopOrderProd.containsKey(consent.ZVP_Contract__c));
    
                    for(OrderItem topOps : contractTopOrderProd.get(consent.ZVP_Contract__c)){
                        if(fromDate < topOps.ServiceDate && topOps.ServiceDate < toDate){
                            checkBundleTopOps.add(topOps); 
                        }
                    }
    
                    //if no/ multiple bundles meet criteria, manual review
                    if(checkBundleTopOps.size() == 0){
                        system.debug('manual review - no/ multiple bundles are within month');
                        manualReviewChargent.add(co);
                        continue; 
                    } else {
                        //get balances. exclude $0 (decommissions)
                        decimal bundleTotal = 0;
                        for(OrderItem o : checkBundleTopOps){
        
                            for(OrderItem oi : topAllOrderProd.get(o.Id)){
                                    //check bundle balance
                                    bundleTotal += oi.SBQQ__QuoteLine__r.SBQQ__NetTotal__c;
                                    system.debug('bundle total for parent ' +o.Id + ' child '+ oi.Id +' child amount '+ oi.SBQQ__QuoteLine__r.SBQQ__NetTotal__c +' total: '+ bundleTotal);
                            } 
                            system.debug('final bundle total: ' +o.Id + ' ' + bundleTotal);
                            topBundleTotal.put(o.Id, bundleTotal);
                            if(bundleTotal<>0){ 
                                system.debug('added to non zero: ' + o.Id);
                                checkBundleNonZeroTopOps.add(o);
                            }
                        }

                        if(checkBundleNonZeroTopOps.size() <> 1){
                            system.debug('manual review - no/ multiple bundles are within month');
                            manualReviewChargent.add(co);
                            continue; 
                        }
                    }
    
                    //check contract order items - manual review if inv partially paid 
                    for(OrderItem oi : topAllOrderProd.get(checkBundleNonZeroTopOps[0].Id)){
                        if(opInPartialPaidInv.contains(oi.Id)){
                            system.debug('manual review - invoice payment');
                            manualReviewChargent.add(co);
                            break; 
                        } 
                    } //end op loop
                    if( manualReviewChargent.contains(co)) continue;
                
                    //check contract order items - manual review if bundle total <> consent amount
                    Decimal nonZeroBundleTotal = 0;
                    nonZeroBundleTotal = topBundleTotal.get(checkBundleNonZeroTopOps[0].Id);
                    if(nonZeroBundleTotal == consentAmount && co.ZVP_Recurring_Verified__c == false){
                        system.debug('update to verified');
                        co.ZVP_Recurring_Verified__c = true;
                        updateCo.add(co);
                    }
                } else { //flat amount recurring
                    //run if contract or account has balance
                    if(consent.ZVP_Contract__r.ZVP_Contract_Balance__c > 0 || consent.ZVP_Account__r.ZVP_Total_Balance_Due__c > 0){
                        co.ZVP_Recurring_Verified__c = true;
                        updateCo.add(co); 
                    } else{
                        system.debug('manual review - flat amount with no outstanding balances');
                        manualReviewChargent.add(co);
                    }
                }
    
            } //end chargent order loop
            
            //set up changed after auto verified so need to uncheck automatic verify for manual review            
            for(ChargentOrders__ChargentOrder__c coMan : manualReviewChargent){
                if(coMan.ZVP_Recurring_Verified__c){
                    system.debug('update to unverified as no longer meet criteria');
                    coMan.ZVP_Recurring_Verified__c = false;
                    updateCo.add(coMan);
                }
            }
            
            if(updateCO.size()>0){
                update updateCO;
            }
        }    
                            
        public void finish(Database.BatchableContext BC) {
        }
    
        public integer preferredDateAsInt(string preferredDateString){
            integer dayInt;
            string invalidNumbers = '[^0-9]'; //not 0-9
            dayInt = Integer.valueOf(preferredDateString.replaceAll(invalidNumbers, ''));
            return dayInt;
        }
        
    }