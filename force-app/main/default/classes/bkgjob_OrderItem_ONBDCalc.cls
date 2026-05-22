public without sharing class bkgjob_OrderItem_ONBDCalc implements Database.batchable<SObject>   {
    // This job will Calculate Pending Billing Order Products Override Next Bill Date 
    // This will Recalculate all Future Orders  
        public String  query = 'SELECT Id ' +
                                'FROM Account ';
        public Set<Id> acctIds;

    
        public bkgjob_OrderItem_ONBDCalc() {

            if(!test.isRunningTest()){
                query = query + 'WHERE Id in (SELECT AccountId FROM Contract WHERE EndDate >= TODAY and Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true )';           
            }
        }

        public bkgjob_OrderItem_ONBDCalc(Set<Id> acctIds) {

                this.acctIds = acctIds;
                query = query + 'WHERE Id in :acctIds';
      
        }

         // Get the next mailing date on or after the target date minus offset days
    
        public Database.QueryLocator start(Database.BatchableContext BC) {
            system.debug('Query' + query);
            return Database.getQueryLocator(query);
        }
    
        
        public void execute(Database.BatchableContext BC, List<Account> accounts ) {
            
            List<OrderItem> op_upd = new List<OrderItem>();
            Date bundleDate;
            Date newONBD;
            Date newBTDO;
            Integer offsetNumDays;
            String offsetFromDate;
            String productType;
            Id rootOp; //top level original OP
            Decimal totals; //sum Qty and TotalPrice (zero if full decommission)
            Decimal prevLines;
            Decimal toBill;
            Set<String> franchiseAccountIds = new Set<string>();
            Set<Id> soloOrderProdIds = new Set<Id>();
            List<ZVP_Job__c> franJobs = new List<ZVP_Job__c>();
            List<OrderItem> orderProducts = new list<OrderItem>();
            List<OrderItem> amendOrderProducts = new list<OrderItem>();
          //  Map<Id, OrderItem> op_updMap = new Map<Id, OrderItem>();
            List<PricebookEntry> PbeList = new list<PricebookEntry>();
            Map<String, PricebookEntry> keyPbeMap = new Map<String, PricebookEntry>();
            Map<Id, Decimal> rootOpTotalMap = new Map<Id, Decimal>();
            Map<Id, Date> rootOpONBDMap = new Map<Id, Date>();
            Boolean fullDecommission;
    
            Set<Id> accountIds = CPQ_Utils.getIdSetFromList(accounts, 'Id');

            orderProducts = [SELECT Id,   
                                SBQQ__RevisedOrderProduct__c, 
                              //  SBQQ__RevisedOrderProduct__r.SBQQ__RequiredBy__c,
                              //  SBQQ__RevisedOrderProduct__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, 
                                SBQQ__RevisedOrderProduct__r.blng__InvoiceRunProcessingStatus__c,  
                                SBQQ__RevisedOrderProduct__r.blng__TotalBilling__c, 
                              //  SBQQ__RevisedOrderProduct__r.blng__PendingBillings__c, 
                                SBQQ__RevisedOrderProduct__r.Quantity ,
                                SBQQ__RequiredBy__c,  
                                SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,  
                                OrderItemNumber,   
                                OrderId,   
                                Order.Account.ZVP_Franchise__c,   
                                ServiceDate,   
                                SBQQ__RequiredBy__r.ServiceDate,  
                                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ServiceDate,  
                                EndDate,  
                                blng__NextBillingDate__c,  
                                blng__OverrideNextBillingDate__c,   
                                SBQQ__RevisedOrderProduct__r.blng__OverrideNextBillingDate__c,   
                                blng__NextChargeDate__c,  
                                blng__LastChargeToDate__c,  
                                blng__BillThroughDateOverride__c, 
                                Quantity, 
                                blng__PendingBillings__c, 
                                TotalPrice,
                                blng__TotalBilling__c,   
                                SBQQ__ChargeType__c,  
                                SBQQ__BillingFrequency__c,  
                                ZVP_Product_Code__c,  
                                Product2Id,
                             //   SBQQ__RequiredBy__r.Product2Id,
                             //   SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.Product2Id,
                                Product2.Family,  
                                Product2.ZVP_Product_Type__c,   
                             //   SBQQ__RequiredBy__r.Product2.ZVP_Product_Type__c,  
                             //   SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.Product2.ZVP_Product_Type__c,  
                                Product2.ZVP_Invoice_Offset_Number_Days__c,   
                             //   SBQQ__RequiredBy__r.Product2.ZVP_Invoice_Offset_Number_Days__c,  
                             //   SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.Product2.ZVP_Invoice_Offset_Number_Days__c,  
                                Product2.ZVP_Invoice_Offset_From_Date__c,  
                             //   SBQQ__RequiredBy__r.Product2.ZVP_Invoice_Offset_From_Date__c,  
                             //   SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.Product2.ZVP_Invoice_Offset_From_Date__c,  
                                blng__InvoiceRunProcessingStatus__c, 
                                blng__InvoiceRunStatusIndex__c,   
                             //   SBQQ__RequiredBy__r.blng__InvoiceRunProcessingStatus__c, 
                                ZVP_User_Lock_ONBD__c,
                                ZVP_Discount_Promotion__c,
                             //   ZVP_Ad_Request__r.CaseNumber,
                             //   ZVP_Ad_Request__r.ZVP_Support_Level__c,
                             //   ZVP_Ad_Request__r.ZVP_Support_Level_Reason__c,
                              //  SBQQ__RequiredBy__r.ZVP_Ad_Request__r.CaseNumber,
                              //  SBQQ__RequiredBy__r.ZVP_Ad_Request__r.ZVP_Support_Level__c,
                              //  SBQQ__RequiredBy__r.ZVP_Ad_Request__r.ZVP_Support_Level_Reason__c , 
                              //  PricebookEntry.ZVP_Auto_Ad_Request_Case__c,
                                ZVP_Bundle_Grouping_Id__c,
                                ZVP_Related_Bundle_Grouping_Id__c 
                            FROM OrderItem    
                            WHERE blng__InvoiceRunProcessingStatus__c = 'Pending Billing' 
                                AND Order.AccountId IN :accountIds 
                                AND Order.blng__InvoiceBatch__c <> 'ZVP Batch' 
                                AND (blng__OverrideNextBillingDate__c = null OR blng__OverrideNextBillingDate__c <> TODAY OR Order.Account.ZVP_Unallocated_Payments__c = 0) 
                            ORDER BY ZVP_Related_Bundle_Grouping_Id__c]; //nulls first - need bundle group to get ONBD before lookup related bundle id

            system.debug('Order Item count: ' + orderProducts.size());
            Date earliestDate = CPQ_Utils.getEarliestDate(orderProducts, 'blng__NextBillingDate__c', Date.today()).addMonths(-12);
            Date latestDate = CPQ_Utils.getLatestDate(orderProducts, 'blng__NextBillingDate__c', Date.today()).addMonths(18);
            
            // Build ID sets for queries
            for(OrderItem op : orderProducts){
                system.debug('op: ' + op.Id);
                franchiseAccountIds.add(op.Order.Account.ZVP_Franchise__c);
                if(op.Product2.Family == 'Solo') soloOrderProdIds.add(op.Id); //Ok to ignore revised as amendments use original bundle ONBD

                //determine root order product
                if(	op.ZVP_Related_Bundle_Grouping_Id__c <> null){
                    rootOp = op.ZVP_Related_Bundle_Grouping_Id__c;
                }else {
                    rootOp = op.ZVP_Bundle_Grouping_Id__c;
                }
               // system.debug('rootOP used for map check: ' + rootOp);
               // system.debug('quantity: ' + op.quantity);
               // system.debug('Pending Billing: ' + op.blng__PendingBillings__c);

                //add to map of root op and totals
                if(op.blng__PendingBillings__c == NULL){
                    toBill = op.TotalPrice;
                } else{
                    toBill = op.blng__PendingBillings__c;
                }

                //check for prior invoicing
                prevLines = 0;
                if(op.SBQQ__RevisedOrderProduct__c <> null){
                    if(op.SBQQ__RevisedOrderProduct__r.blng__InvoiceRunProcessingStatus__c=='Completed'){
                        prevLines = op.SBQQ__RevisedOrderProduct__r.Quantity + op.SBQQ__RevisedOrderProduct__r.blng__TotalBilling__c;
                        system.debug('prevLines: ' + prevLines);
                    }
                }

                if(rootOpTotalMap.containsKey(rootOp)){
                    totals = rootOpTotalMap.get(rootOp) + op.Quantity + toBill + prevLines;
                } else {
                    totals = op.Quantity + toBill + prevLines;     
                }
                rootOpTotalMap.put(rootOp, totals);
                system.debug('running total for ' + rootOp + ': ' + totals);
            }
    
            // Get Order Product Summaries for SOLO family OPs - OP, Invoice Status map
            Map<String, String> opsMap = CPQ_Utils.getMapFromSObjectListProp ([
                    SELECT Id, ZVP_Origin_Order_Product__c, ZVP_Invoice_Status__c 
                    FROM ZVP_Order_Product_Summary__c
                    WHERE ZVP_Origin_Order_Product__c IN :soloOrderProdIds ], 'ZVP_Origin_Order_Product__c', 'ZVP_Invoice_Status__c');
    
            // Get job records by franchise account IN ORDER      
            Map<String, List<ZVP_Job__c>> jobsByFranchiseAccount =
                (Map<String, List<ZVP_Job__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny([
                    SELECT Id, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c, ZVP_MailDate__c
                    FROM ZVP_Job__c  
                    WHERE ZVP_Franchise__c IN :franchiseAccountIds
                    AND ZVP_MailDate__c >= :earliestDate
                    AND ZVP_MailDate__c <= :latestDate
                    ORDER BY ZVP_Franchise__c, ZVP_MailDate__c
                    ], 'ZVP_Franchise__c');

            //Get Price Book Entries for franchise specific dates
            PbeList = [SELECT Id
                        ,Pricebook2.ZVP_Account__c
                        ,Product2Id
                        ,ZVP_Invoice_Offset_From_Date_Calculated__c
                        ,ZVP_Invoice_Offset_Number_Days_Calculate__c
                        FROM PricebookEntry
                        WHERE IsActive = TRUE 
                        AND Pricebook2.ZVP_Account__c IN :franchiseAccountIds];

            for(PricebookEntry pe : PbeList){
                //key is franchise + product
                string key = (string)pe.Pricebook2.ZVP_Account__c + (string)pe.Product2Id;
                keyPbeMap.put(key, pe);
            }
    
            // Loop order products and determine ONBD and BTDO
            // Map bundlegroupid to earliest calculated ONBD
            system.debug('op list size: ' + orderProducts.size());
            for (OrderItem op : orderProducts ){
                
                //Determine bundle date and invoice offset 
                BundleDate = op.ServiceDate;
                productType = op.Product2.ZVP_Product_Type__c;
                newONBD = op.blng__OverrideNextBillingDate__c;

                string keyLevel1 = (string)op.Order.Account.ZVP_Franchise__c + (string)op.Product2Id;
                if(keyPbeMap.containsKey(keyLevel1)){
                    offsetNumDays = (Integer)keyPbeMap.get(keyLevel1).ZVP_Invoice_Offset_Number_Days_Calculate__c;
                    offsetFromDate = keyPbeMap.get(keyLevel1).ZVP_Invoice_Offset_From_Date_Calculated__c;
                } else {
                    offsetNumDays = (Integer)op.Product2.ZVP_Invoice_Offset_Number_Days__c;
                    offsetFromDate = op.Product2.ZVP_Invoice_Offset_From_Date__c;
                }
                system.debug('offsetfromdate 1: ' + offsetFromDate);
                   
                // Recurring billing additional invoice
                if ( op.SBQQ__ChargeType__c == 'Recurring' && op.blng__LastChargeToDate__c <> null && op.blng__NextChargeDate__c <> null) BundleDate = op.blng__NextChargeDate__c; 


                //Determine ONBD
                if(offsetFromDate == 'Start Date'){
                    newONBD = BundleDate.addDays(offsetNumDays);
                } else if(offsetFromDate == 'Today'){
                    newONBD = date.today().addDays(offsetNumDays);
                } else{
                    // use mailing date ranges
                    franJobs = jobsByFranchiseAccount.get(op.Order.Account.ZVP_Franchise__c);
                    if(franJobs<>null){
                        newONBD = getMailDateOnbd(BundleDate, offsetNumDays, franJobs);
                    } else{
                        newONBD = BundleDate.addDays(offsetNumDays);
                    }
                }

                //EXCEPTION OVERRIDE
                if(op.Product2.Family == 'Solo') {
                    if(opsMap.containsKey(op.Id)){
                        if(opsMap.get(op.Id) == 'SF Billing Eligible'){
                            // override default ONBD to 10 days before bundle date if OPS Invoice Status logic says ready
                            newONBD = BundleDate.addDays(-10);
                        }
                    }
                }

                //Safety check that mail date outbound only bundles don't push ONBD past start date for one time products only
                if(op.ServiceDate < newONBD && op.SBQQ__ChargeType__c == 'One Time') newONBD = op.ServiceDate;

                //Group unrelated products as a "bundle". Ex Campaign Setup Fee
                if(	op.ZVP_Related_Bundle_Grouping_Id__c <> null){
                    rootOp = op.ZVP_Related_Bundle_Grouping_Id__c;
                }else {
                    rootOp = op.ZVP_Bundle_Grouping_Id__c;
                }

                //Record earliest ONBD for bundle group
                if(rootOpONBDMap.containsKey(rootOp)){
                    if(newONBD < rootOpONBDMap.get(rootOp)) rootOpONBDMap.put(rootOp, newONBD);
                } else {
                    rootOpONBDMap.put(rootOp, newONBD);     
                } 

            }   // end All Order Prods loop for determining earliest ONBD
                
               
          /********************************************** Loop OP again and set ONBD and BTDO with override logic ************************/     
           for (OrderItem op : orderProducts ){    
                //Group unrelated products as a "bundle". Ex Campaign Setup Fee
                if(	op.ZVP_Related_Bundle_Grouping_Id__c <> null){
                    rootOp = op.ZVP_Related_Bundle_Grouping_Id__c;
                }else {
                    rootOp = op.ZVP_Bundle_Grouping_Id__c;
                }

                //set ONBD from bundle group earliest ONBD
                if(rootOpONBDMap.containsKey(rootOp)){
                    newONBD = rootOpONBDMap.get(rootOp);
                } else {
                    newONBD = op.ServiceDate; //safety catch. shouldn't hit here
                }

                //initialize bill through date override
                newBTDO = null;
                
                //check if full cancelation
                totals = rootOpTotalMap.get(rootOp);
                fullDecommission = false;
                if(totals == 0) {
                    system.debug('totals hit zero logic');
                    newONBD = date.today();
                    fullDecommission = true;
                }
            
                //initalize BundleDate
                if(op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null) BundleDate = op.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ServiceDate;
                else if(op.SBQQ__RequiredBy__c <> null) BundleDate = op.SBQQ__RequiredBy__r.ServiceDate;
                else BundleDate = op.ServiceDate;
                // Recurring billing additional invoice
                if ( op.SBQQ__ChargeType__c == 'Recurring' && op.blng__LastChargeToDate__c <> null && op.blng__NextChargeDate__c <> null) BundleDate = op.blng__NextChargeDate__c; 

                // Update bill through date override for recurring when start day of month does not match order billing day of month
                if(BundleDate <> op.blng__NextBillingDate__c && op.SBQQ__ChargeType__c=='Recurring') newBTDO = BundleDate.addMonths(1).addDays(-1);
                
                //compensate for bad data if ONBD/ BTDO is after op end date then use end date for recurring
                if(newBTDO <> null && op.endDate < newBTDO && op.SBQQ__ChargeType__c=='Recurring') newBTDO = op.EndDate;
                if(op.endDate < newONBD && op.SBQQ__ChargeType__c=='Recurring') newONBD = op.endDate;

                //check new ONBD/ BTDO is change to limit updates run
                system.debug('op: ' + op.Id + ' calc ONBD: ' + newONBD + ' calc BTDO: ' + newBTDO);
                if((op.blng__OverrideNextBillingDate__c <> newONBD || op.blng__BillThroughDateOverride__c <> newBTDO) && 
                    (fullDecommission || op.ZVP_User_Lock_ONBD__c == false)){
                    op.blng__OverrideNextBillingDate__c = newONBD;
                    op.blng__BillThroughDateOverride__c = newBTDO;
                    op_upd.add(op);
                   // op_updMap.put(op.Id, op);
                }
            }
        
            system.debug('ops to update: ' + op_upd.size());
            if( op_upd.size() > 0) update op_upd;
    
        } // end main Process
    
        public void finish(Database.BatchableContext BC) {
            System.debug('Finished processing');
    
        }
    
        public date getMailDateOnbd(Date bundleDate, Integer offsetNumDays, list<ZVP_Job__c> franJobs){
            date onbd = bundleDate; //default
    
            //jobs are sorted by date so exit as soon find closest future mail date
            for(ZVP_Job__c j : franJobs){
                if(bundleDate <= j.ZVP_MailDate__c){
                     onbd = j.ZVP_MailDate__c;
                     break;
                } 
            }
            onbd = onbd.addDays(offsetNumDays);
            return onbd;
    
        }

      
        
    
    /* Run Following to Execute Once
        Database.executeBatch(new bkgjob_OrderItem_ONBDCalc(), 200);

        // if dates change then will lock ONBD if run as someone other than SFINT
        set<Id> accts = new set<Id>();
        accts.add('001O300000c1gfJIAQ');
        Database.executeBatch(new bkgjob_OrderItem_ONBDCalc(accts),1); 


    */
        
    }