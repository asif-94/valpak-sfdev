public without sharing class bkgjob_Batch_InboundClippSales implements Database.batchable<SObject> {
    
    public string query;

    public bkgjob_Batch_InboundClippSales() {

        query = 'SELECT Id, ZVP_Queue_Type__c, ZVP_Deal_Id__c,ZVP_OPS_Id__c, ZVP_Batch_Id__c, ZVP_Transaction_ID__c, ZVP_Total_Discount_Amount__c, ZVP_Inbound_Key__c, ' +
                    'ZVP_Purchase_DateTime__c, ZVP_Certificate_Quantity__c, ZVP_Clipp_Business_Id__c, ZVP_Total_Price__c, ZVP_Error_Message__c, ' +
                    'ZVP_Payment_Method_Type__c, ZVP_Amount_Paid__c, ZVP_Promotion_Code_Discount__c, ZVP_Surcharge__c, ZVP_Site_Credit__c, CreatedDate, ' +
                    'ZVP_Payment_Processor_Id__c, ZVP_Transaction_Type__c, ZVP_Refund_Reason__c, ZVP_Certificate_Transaction_Status__c, ZVP_Billing_Records_Status__c,  ' +
                    'ZVP_Selling_Client__c, ZVP_Contract__c, ZVP_Card_Type__c ' +
                'FROM ZVP_Inbound_Queue__c ' +
                'WHERE ZVP_Queue_Type__c = \'ClippSales\' ' +
                'AND (ZVP_Certificate_Transaction_Status__c IN ( \'NEW\', \'REPROCESS\') OR ZVP_Billing_Records_Status__c IN (\'NEW\', \'REPROCESS\'))' ;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<ZVP_Inbound_Queue__c> queueList) {

        list<ZVP_Inbound_Queue__c> needCertTran = new list<ZVP_Inbound_Queue__c>();
        list<ZVP_Inbound_Queue__c> needBillingRecords = new list<ZVP_Inbound_Queue__c>();
        list<ZVP_Inbound_Queue__c> needPayment = new list<ZVP_Inbound_Queue__c>();
        list<ZVP_Inbound_Queue__c> needCredit = new list<ZVP_Inbound_Queue__c>();
        list<ZVP_Inbound_Queue__c> needRefund = new list<ZVP_Inbound_Queue__c>();
        list<ZVP_Inbound_Queue__c> needDebit = new list<ZVP_Inbound_Queue__c>();
       // set<Id> opsIds = new set<Id>();
       // set<string> offerIds = new set<string>();
        set<string> batchIds = new set<string>();
        set<Decimal> busIds = new set<Decimal>();
        set<string> billTransIds = new set<string>();
        set<Id> inboundIds = new set<Id>();
        map<Id, ZVP_Inbound_Queue__c> mapIdInboundQueue = new map<Id, ZVP_Inbound_Queue__c>();
        list<ZVP_Certificate_Transaction__c> insertCertTran = new list<ZVP_Certificate_Transaction__c>();
        list<blng__Payment__c> insertPayment = new list<blng__Payment__c>();
        list<blng__Refund__c> insertRefund = new list<blng__Refund__c>();
        list<blng__CreditNote__c> insertCredit = new list<blng__CreditNote__c>();
        list<blng__DebitNote__c> insertDebit = new list<blng__DebitNote__c>();       
        

        //prep lists
        for(ZVP_Inbound_Queue__c q : queueList){
            system.debug('inbound queue Id: ' + q.Id);

            //need certification transaction created
            if(q.ZVP_Certificate_Transaction_Status__c =='NEW' || q.ZVP_Certificate_Transaction_Status__c =='REPROCESS'){ 
                needCertTran.add(q);
            }

            //need billing records created
            if(q.ZVP_Billing_Records_Status__c =='NEW' || q.ZVP_Billing_Records_Status__c =='REPROCESS'){ 
                needBillingRecords.add(q);
                billTransIds.add(q.ZVP_Transaction_ID__c);
            }

            //attempt match on batch id else business id
            if(q.ZVP_Batch_Id__c <> null){
                batchIds.add(q.ZVP_Batch_Id__c); 
            } 
            if(q.ZVP_Clipp_Business_Id__c <> null){
                busIds.add(q.ZVP_Clipp_Business_Id__c);
            } 

            inboundIds.add(q.Id);
            mapIdInboundQueue.put(q.Id, q);
            
        }

        //get OPS - used for cert trans and billing records
        map<Id, ZVP_Order_Product_Summary__c> opsMap = new map<Id,ZVP_Order_Product_Summary__c>([   
            SELECT Id, ZVP_Origin_Order_Product__c, ZVP_Clipp_Batch_Id__c, ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c, ZVP_Contract__c, ZVP_Account__c
            FROM ZVP_Order_Product_Summary__c
            WHERE ZVP_Clipp_Batch_Id__c IN :batchIds  
            ORDER BY ZVP_Account__c, ZVP_Start_Date__c 
        ]);
        system.debug('ops size: ' + opsMap.size());
        map<string, ZVP_Order_Product_Summary__c> batchIdToOps = new map<string, ZVP_Order_Product_Summary__c>();
        for(ZVP_Order_Product_Summary__c ops : opsMap.values()){
            batchIdToOps.put(ops.ZVP_Clipp_Batch_Id__c, ops);
        }     

        //get accounts to set selling client
        list<Account> accts = new list<Account>([
            SELECT Id, ZVP_Clipp_Business_Id__c
            FROM Account 
            WHERE ZVP_Clipp_Business_Id__c IN :busIds
        ]);
        map<Decimal, Id> busIdAcctMap = new map<Decimal, Id>();
        for(Account a : accts){
            busIdAcctMap.put(a.ZVP_Clipp_Business_Id__c, a.Id);
        }


/**************************************************************************************
 * Process certificate transactions
 **************************************************************************************/
        if(needCertTran.size()>0){

            //dupe within background job batch - track processed
            list<string> processedQueues = new list<string>();

            //get existing cert trans - avoid creating duplicates
            list<ZVP_Certificate_Transaction__c> existCertTran = new list<ZVP_Certificate_Transaction__c>([
                SELECT Id, ZVP_Source_Inbound_Queue__c
                FROM ZVP_Certificate_Transaction__c
                WHERE ZVP_Source_Inbound_Queue__c IN :inboundIds
                ]);
            set<Id> inboundWithCert = new set<Id>();
            for(ZVP_Certificate_Transaction__c cert : existCertTran){
                inboundWithCert.add(cert.ZVP_Source_Inbound_Queue__c);
            }

            //make sure no certificate transaction with inbound ID 
            for(ZVP_Inbound_Queue__c inbq : needCertTran){


                if(inboundWithCert.contains(inbq.Id)){
                    inbq.ZVP_Certificate_Transaction_Status__c = 'SUCCESS';
                    mapIdInboundQueue.put(inbq.Id, inbq);
                    continue;
                } else if(processedQueues.contains(inbq.ZVP_Inbound_Key__c)){
                    inbq.ZVP_Certificate_Transaction_Status__c = 'SUCCESS';
                    inbq.ZVP_Error_Message__c = 'Cert Tran Error: Duplicate Inbound Queue Record; ';
                    mapIdInboundQueue.put(inbq.Id, inbq);
                    continue;
                } else{
                    //create a new certificate transaction
                    ZVP_Certificate_Transaction__c newCert = new ZVP_Certificate_Transaction__c();
                    if(inbq.ZVP_batch_Id__c <> null){
                        if(batchIdToOps.containsKey(inbq.ZVP_batch_Id__c)){
                            ZVP_Order_Product_Summary__c ops = batchIdToOps.get(inbq.ZVP_batch_Id__c);
                            newCert.ZVP_Order_Product_Summary__c = ops.Id;
                            //set selling client
                            inbq.ZVP_Contract__c = ops.ZVP_Contract__c;
                            inbq.ZVP_Selling_Client__c = ops.ZVP_Account__c;
                       
                        } else{
                            inbq.ZVP_Certificate_Transaction_Status__c = 'SUPPRESS';
                            inbq.ZVP_Error_Message__c = 'Cert Tran Error: No OPS found for BatchID; ';
                            //check for selling client
                            if(inbq.ZVP_Clipp_Business_Id__c <> null){
                                inbq.ZVP_Selling_Client__c = busIdAcctMap.get(inbq.ZVP_Clipp_Business_Id__c);
                            }
                            mapIdInboundQueue.put(inbq.Id, inbq);
                            continue;
                        }
                    } else{
                        inbq.ZVP_Certificate_Transaction_Status__c = 'SUPPRESS';
                        inbq.ZVP_Error_Message__c = 'Cert Tran Error: No BatchId; ';
                        //check for selling client
                        if(inbq.ZVP_Clipp_Business_Id__c <> null){
                            inbq.ZVP_Selling_Client__c = busIdAcctMap.get(inbq.ZVP_Clipp_Business_Id__c);
                        }
                        mapIdInboundQueue.put(inbq.Id, inbq);
                        continue;
                    }
                    newCert.ZVP_Source_Inbound_Queue__c = inbq.Id;
                    newCert.ZVP_Amount_Paid__c = inbq.ZVP_Amount_Paid__c;
                    if(inbq.ZVP_Payment_Method_Type__c == 'Groupon'){
                        newCert.ZVP_Payment_Method__c = 'Groupon';
                    } else{
                        newCert.ZVP_Payment_Method__c = 'Credit Card';
                    }
                    newCert.ZVP_Promo_Code_Discount__c = inbq.ZVP_Promotion_Code_Discount__c;
                    newCert.ZVP_Quantity__c = inbq.ZVP_Certificate_Quantity__c;
                    newCert.ZVP_Site_Credit__c = inbq.ZVP_Site_Credit__c;
                    newCert.ZVP_Total_Price__c = inbq.ZVP_Total_Price__c;
                    if(inbq.ZVP_Transaction_Type__c == 'Refund'){
                        newCert.ZVP_Transaction_Date__c = inbq.CreatedDate;
                    } else {
                        newCert.ZVP_Transaction_Date__c = inbq.ZVP_Purchase_DateTime__c;
                    }
                    newCert.ZVP_Transaction_Type__c = inbq.ZVP_Transaction_Type__c;
                    insertCertTran.add(newCert);
                }

                processedQueues.add(inbq.ZVP_Inbound_Key__c);
            }
        }

        //partial insert certificate transactions
        if(insertCertTran.size()>0){
            system.debug('try insert certificate transactions');
            try{
        
                Database.SaveResult[] results = Database.insert(insertCertTran, false);
                // iterate over the list of returned results
                for(Database.SaveResult result : results) {
                    Id inbqId = insertCertTran.get(results.indexOf(result)).ZVP_Source_Inbound_Queue__c;
                    ZVP_Inbound_Queue__c iq = mapIdInboundQueue.get(inbqId);
             
                    if(result.isSuccess()) {
                        Id ctId = result.getId();
                        System.debug('Successfully inserted certificate transaction: ' + ctId);
                        iq.ZVP_Certificate_Transaction_Status__c = 'SUCCESS';
                        mapIdInboundQueue.put(iq.Id, iq);
                    } else {
                    // iterate over the failed ones
                        string errorMessage = '';
                        for(Database.Error error : result.getErrors()) {
                            System.debug('Error Status : ' + error.getStatusCode() + ' : ' + 'Error Fields : ' + error.getFields());
                            errorMessage = errorMessage + 'Cert Tran Error: ' + error.getMessage() + ' - ' + error.getFields() + '; ';
                        }
 
                        iq.ZVP_Certificate_Transaction_Status__c = 'ERROR';
                        iq.ZVP_Error_Message__c = errorMessage;
                        mapIdInboundQueue.put(iq.Id, iq);
                        
                    }
                }
            }catch(DmlException e){
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        } else{
            system.debug('No certificate transactions to insert');
        }

/**************************************************************************************
 * Process billing records
 * 
 * Note: get inbound queue record first to append changes instead of just writing over
 * as this runs AFTER cert trans
 **************************************************************************************/

        if(needBillingRecords.size()>0){

            //dupe within background job batch - track processed
            list<string> processedQueues = new list<string>(); //use for all billing records
            list<string> prevPositiveQueues = new list<string>(); //use for previous payments and credits only
 
            //CCO Accounts Receivable client account
            Account billAct = [SELECT ID FROM Account WHERE Name = 'CCO Accounts Receivable' and ZVP_Franchise__r.AccountNumber = '3073' LIMIT 1];

            //Get existing payments - used for checking for existing payments and refunded payment
            list<blng__Payment__c> existPayment = new list<blng__Payment__c>([
                SELECT Id, ZVP_Source_Inbound_Queue__c, ZVP_Source_Inbound_Queue__r.ZVP_Transaction_ID__c, ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c,
                blng__Refunds__c, blng__Amount__c, ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c, ZVP_Source_Inbound_Queue__r.ZVP_Inbound_Key__c
                FROM blng__Payment__c
                WHERE ZVP_Source_Inbound_Queue__c IN :inboundIds OR ZVP_Source_Inbound_Queue__r.ZVP_Transaction_ID__c IN :billTransIds
                ]);
            set<Id> inboundWithPayment = new set<Id>();
            map<string, blng__Payment__c> transIdToPayment = new map<string, blng__Payment__c>(); 
            for(blng__Payment__c i : existPayment){
                inboundWithPayment.add(i.ZVP_Source_Inbound_Queue__c);
                prevPositiveQueues.add(i.ZVP_Source_Inbound_Queue__r.ZVP_Inbound_Key__c);
                //transkey = transactionId+clippBID+batchId
                string transKey = i.ZVP_Source_Inbound_Queue__r.ZVP_Transaction_ID__c;
                if(i.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c <> NULL){  
                    transKey = transKey + string.valueOf(i.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c);
                }      
                if(i.ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c <> NULL){
                    transKey = transKey + i.ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c;
                }
                transIdToPayment.put(transKey, i);
            }

            //Get existing credit notes
            list<blng__CreditNote__c> existCredit = new list<blng__CreditNote__c>([
                SELECT Id, ZVP_Source_Inbound_Queue__c, ZVP_Source_Inbound_Queue__r.ZVP_Inbound_Key__c
                FROM blng__CreditNote__c
                WHERE ZVP_Source_Inbound_Queue__c IN :inboundIds OR ZVP_Source_Inbound_Queue__r.ZVP_Transaction_ID__c IN :billTransIds
                ]);
            set<Id> inboundWithCredit = new set<Id>();
            for(blng__CreditNote__c i : existCredit){
                inboundWithCredit.add(i.ZVP_Source_Inbound_Queue__c);
                prevPositiveQueues.add(i.ZVP_Source_Inbound_Queue__r.ZVP_Inbound_Key__c);
            }

            //Get existing refunds
            list<blng__Refund__c> existRefund = new list<blng__Refund__c>([
                SELECT Id, ZVP_Source_Inbound_Queue__c, ZVP_Source_Inbound_Queue__r.ZVP_Inbound_Key__c
                FROM blng__Refund__c
                WHERE ZVP_Source_Inbound_Queue__c IN :inboundIds 
                ]);
            set<Id> inboundWithRefund = new set<Id>();
            for(blng__Refund__c i : existRefund){
                inboundWithRefund.add(i.ZVP_Source_Inbound_Queue__c);
            }

            //Get existing debit notes
            list<blng__DebitNote__c> existDebit = new list<blng__DebitNote__c>([
                SELECT Id, ZVP_Source_Inbound_Queue__c, ZVP_Source_Inbound_Queue__r.ZVP_Inbound_Key__c
                FROM blng__DebitNote__c
                WHERE ZVP_Source_Inbound_Queue__c IN :inboundIds 
                ]);
            set<Id> inboundWithDebit = new set<Id>();
            for(blng__DebitNote__c i : existDebit){
                inboundWithDebit.add(i.ZVP_Source_Inbound_Queue__c);
            }

            for(ZVP_Inbound_Queue__c inbq : needBillingRecords){

                //dupe check
                if(processedQueues.contains(inbq.ZVP_Inbound_Key__c)){
                    inbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                    inbq.ZVP_Error_Message__c = inbq.ZVP_Error_Message__c + 'Billing Error: Duplicate Inbound Queue Record; ';
                    mapIdInboundQueue.put(inbq.Id, inbq);
                    continue;
                } 

                //get origin order product for use in allocation to correct invoice
                Id opId;
                if(inbq.ZVP_Batch_Id__c <> null){
                    if(batchIdToOps.containsKey(inbq.ZVP_batch_Id__c)){
                        opId = batchIdToOps.get(inbq.ZVP_batch_Id__c).ZVP_Origin_Order_Product__r.ZVP_Bundle_Grouping_Id__c;
                    } else{
                        opId = null; //go live balance forward. Cannot map to specific order item
                    }
                } else{
                    opId = null; //go live balance forward. Cannot map to specific order item
                }

                if(inbq.ZVP_Transaction_Type__c == 'Payment'){
                    If(inbq.ZVP_Amount_Paid__c <> null && inbq.ZVP_Amount_Paid__c <> 0){
                        //check for existing payment 
                        if(inboundWithPayment.contains(inbq.Id) || prevPositiveQueues.contains(inbq.ZVP_Inbound_Key__c)){
                            ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbq.Id);
                            if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                            mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                            continue;
                        } else{
                            //create payment
                            blng__Payment__c pay = new blng__Payment__c();
                            pay.blng__Account__c = billAct.Id;
                            pay.blng__Amount__c = inbq.ZVP_Amount_Paid__c;
                            pay.blng__PaymentDate__c = date.newInstance(inbq.ZVP_Purchase_DateTime__c.year(), inbq.ZVP_Purchase_DateTime__c.month(), inbq.ZVP_Purchase_DateTime__c.day()); 
                            If(inbq.ZVP_Payment_Method_Type__c == 'Card'){
                                pay.blng__PaymentType__c = 'Credit Card';
                                pay.blng__CardType__c = inbq.ZVP_Card_Type__c;
                                pay.ZVP_Payment_Type_Detailed__c = 'Credit Card';
                            } else if(inbq.ZVP_Payment_Method_Type__c == 'Apple Pay'){
                                pay.blng__PaymentType__c = 'Credit Card';
                                pay.ZVP_Payment_Type_Detailed__c = 'Credit Card';
                            } else if(inbq.ZVP_Payment_Method_Type__c == 'None'){ 
                                //appears to happen when credits cover full price, but money weirdly split between multiple records
                                pay.blng__PaymentType__c = 'Credit Card';
                                pay.ZVP_Payment_Type_Detailed__c = 'Credit Card';
                            } else{
                                pay.blng__PaymentType__c = 'Distributor';
                                pay.ZVP_Payment_Type_Detailed__c = inbq.ZVP_Payment_Method_Type__c;
                            }
                            pay.blng__Status__c = 'Posted';
                            pay.blng__PaymentMode__c = 'External';
                            pay.ZVP_Requested_Allocate_Origin_Order_Prod__c = opId;
                            pay.blng__Notes__c = 'CCO certificate purchase for ' + inbq.ZVP_Clipp_Business_Id__c;
                            pay.ZVP_Source_Inbound_Queue__c = inbq.Id;
                            insertPayment.add(pay);
                        }

                    }
                    if(inbq.ZVP_Total_Discount_Amount__c <> 0){
                        //check for existing credit note
                        if(inboundWithCredit.contains(inbq.Id) || prevPositiveQueues.contains(inbq.ZVP_Inbound_Key__c)){
                            ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbq.Id);
                            if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                            mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                            continue;
                        } else{
                            //create credit note as draft
                            blng__CreditNote__c cn = new blng__CreditNote__c();
                            cn.blng__Account__c = billAct.Id;
                            cn.ZVP_Amount__c = inbq.ZVP_Total_Discount_Amount__c;
                            cn.blng__CreditNoteDate__c = date.newInstance(inbq.ZVP_Purchase_DateTime__c.year(), inbq.ZVP_Purchase_DateTime__c.month(), inbq.ZVP_Purchase_DateTime__c.day());    
                            cn.ZVP_Credit_Adjustment_Type__c = 'LF Site Discount'; 
                            cn.blng__Status__c = 'Draft';
                            cn.ZVP_Requested_Allocate_Origin_Order_Prod__c = opId;
                            cn.blng__Notes__c = 'CCO certificate purchase for ' + inbq.ZVP_Clipp_Business_Id__c;
                            cn.ZVP_Source_Inbound_Queue__c = inbq.Id;
                            insertCredit.add(cn);
                        }

                    }
                } else if(inbq.ZVP_Transaction_Type__c == 'Refund'){
                    If(inbq.ZVP_Amount_Paid__c <> null && inbq.ZVP_Amount_Paid__c <> 0){
                        //check for existing refund/ payment 
                        //transkey = transactionId+clippBID+batchId
                        string transKey = inbq.ZVP_Transaction_ID__c;
                        if(inbq.ZVP_Clipp_Business_Id__c <> NULL){  
                            transKey = transKey + string.valueOf(inbq.ZVP_Clipp_Business_Id__c);
                        }      
                        if(inbq.ZVP_Batch_Id__c <> NULL){
                            transKey = transKey + inbq.ZVP_Batch_Id__c;
                        }

                        if(inboundWithRefund.contains(inbq.Id)){ //cant limit on inbound key as payment may be refunded partially multiple times
                            ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbq.Id);
                            if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                            mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                        } else if(!transIdToPayment.containsKey(transKey)){
                            ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbq.Id);

                            //create debit note as draft 
                            blng__DebitNote__c dn = new blng__DebitNote__c();
                            dn.blng__Account__c = billAct.Id;
                            dn.ZVP_Amount__c = inbq.ZVP_Amount_Paid__c;
                            dn.blng__DebitNoteDate__c = date.newInstance(inbq.CreatedDate.year(), inbq.CreatedDate.month(), inbq.CreatedDate.day());          
                            dn.ZVP_Debit_Adjustment_Type__c = 'Reverse LF Site Discount'; 
                            dn.blng__Status__c = 'Draft';
                            dn.ZVP_Requested_Allocate_Origin_Order_Prod__c = opId;
                            dn.blng__Notes__c = 'CCO certificate refund for ' + inbq.ZVP_Clipp_Business_Id__c + '. No payment found so DN created.';
                            dn.ZVP_Source_Inbound_Queue__c = inbq.Id;
                            insertDebit.add(dn);

                            /*
                            updateInbq.ZVP_Billing_Records_Status__c = 'ERROR';
                            updateInbq.ZVP_Error_Message__c = updateInbq.ZVP_Error_Message__c + 'Billing Error: No Payment Found for Refund; ';
                            mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                            */

                        } else{
                            //create refund
                            blng__Refund__c ref = new blng__Refund__c();
                            ref.blng__Account__c = billAct.Id;
                            ref.ZVP_Amount__c = inbq.ZVP_Amount_Paid__c; //will this be negative?
                           // ref.blng__RefundType__c = 'Cash';
                            If(inbq.ZVP_Payment_Method_Type__c == 'Card'){
                                ref.blng__RefundType__c = 'Credit Card';
                            } else if(inbq.ZVP_Payment_Method_Type__c == 'Apple Pay'){
                                ref.blng__RefundType__c = 'Credit Card';
                            } else if(inbq.ZVP_Payment_Method_Type__c == 'None'){ 
                                //appears to happen when credits cover full price, but money weirdly split between multiple records
                                ref.blng__RefundType__c = 'Credit Card';
                            } else{
                                ref.blng__RefundType__c = 'Distributor';
                            }
                            ref.ZVP_Refund_Type_Detailed__c = inbq.ZVP_Payment_Method_Type__c;
                            ref.blng__RefundDate__c = date.newInstance(inbq.CreatedDate.year(), inbq.CreatedDate.month(), inbq.CreatedDate.day()); 
                            ref.blng__Status__c = 'Draft'; //updates to posted after refund lines are created
                            ref.ZVP_Requested_Allocate_Origin_Order_Prod__c = opId;
                            ref.blng__Notes__c = 'CCO certificate refund for ' + inbq.ZVP_Clipp_Business_Id__c;
                            ref.ZVP_Source_Inbound_Queue__c = inbq.Id;
                            ref.ZVP_Refunded_Payment__c = transIdToPayment.get(transKey).Id; 
                            insertRefund.add(ref);
                        }
                    }

                    //debit notes
                    if(inbq.ZVP_Total_Discount_Amount__c <> 0){
                        //check for existing debit note
                        if(inboundWithDebit.contains(inbq.Id)){ //cant limit on inbound key as payment may be refunded partially multiple times
                            ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbq.Id);
                            if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                            mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                            continue;
                        } else{
                            //create debit note as draft
                            blng__DebitNote__c dn = new blng__DebitNote__c();
                            dn.blng__Account__c = billAct.Id;
                            dn.ZVP_Amount__c = inbq.ZVP_Total_Discount_Amount__c;
                            dn.blng__DebitNoteDate__c = date.newInstance(inbq.CreatedDate.year(), inbq.CreatedDate.month(), inbq.CreatedDate.day());          
                            dn.ZVP_Debit_Adjustment_Type__c = 'Reverse LF Site Discount'; 
                            dn.blng__Status__c = 'Draft';
                            dn.ZVP_Requested_Allocate_Origin_Order_Prod__c = opId;
                            dn.blng__Notes__c = 'CCO certificate refund for ' + inbq.ZVP_Clipp_Business_Id__c;
                            dn.ZVP_Source_Inbound_Queue__c = inbq.Id;
                            insertDebit.add(dn);
                        }

                    }

                } else{
                    ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbq.Id);
                    updateInbq.ZVP_Billing_Records_Status__c = 'ERROR';
                    updateInbq.ZVP_Error_Message__c = updateInbq.ZVP_Error_Message__c + 'Billing Error: Invalid transaction type; ';
                    mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                }

                processedQueues.add(inbq.ZVP_Inbound_Key__c);
            }
        }

        //try partial inserts for 4 objects.  Don't overwrite error with success.

        //insert payments
        if(insertPayment.size()>0){
            system.debug('try insert payments');
            try{
        
                Database.SaveResult[] results = Database.insert(insertPayment, false);
                // iterate over the list of returned results
                for(Database.SaveResult result : results) {
                    Id inbqId = insertPayment.get(results.indexOf(result)).ZVP_Source_Inbound_Queue__c;
                    ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbqId);
                        
                    if(result.isSuccess()) {
                        Id ctId = result.getId();
                        System.debug('Successfully inserted payment: ' + ctId);
                        if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                    } else {
                    // iterate over the failed ones
                        string errorMessage = '';
                        for(Database.Error error : result.getErrors()) {
                            System.debug('Error Status : ' + error.getStatusCode() + ' : ' + 'Error Fields : ' + error.getFields());
                            errorMessage = errorMessage + 'Billing Error: ' + error.getMessage() + ' - ' + error.getFields() + '; ';
                        }
 
                        updateInbq.ZVP_Billing_Records_Status__c = 'ERROR';
                        updateInbq.ZVP_Error_Message__c = updateInbq.ZVP_Error_Message__c + errorMessage;
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                        
                    }
                }
            }catch(DmlException e){
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        } else{
            system.debug('No payments to insert');
        }

        //insert credits
        set<Id> newCreditIds = new set<Id>();
        if(insertCredit.size()>0){
            system.debug('try insert credits');
            try{
        
                Database.SaveResult[] results = Database.insert(insertCredit, false);
                // iterate over the list of returned results
                for(Database.SaveResult result : results) {
                    Id inbqId = insertCredit.get(results.indexOf(result)).ZVP_Source_Inbound_Queue__c;
                    ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbqId);
                        
                    if(result.isSuccess()) {
                        Id ctId = result.getId();
                        newCreditIds.add(ctId);
                        System.debug('Successfully inserted credit: ' + ctId);
                        if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                    } else {
                    // iterate over the failed ones
                        string errorMessage = '';
                        for(Database.Error error : result.getErrors()) {
                            System.debug('Error Status : ' + error.getStatusCode() + ' : ' + 'Error Fields : ' + error.getFields());
                            errorMessage = errorMessage + 'Billing Error: ' + error.getMessage() + ' - ' + error.getFields() + '; ';
                        }
 
                        updateInbq.ZVP_Billing_Records_Status__c = 'ERROR';
                        updateInbq.ZVP_Error_Message__c = updateInbq.ZVP_Error_Message__c + errorMessage;
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                        
                    }
                }
            }catch(DmlException e){
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        } else{
            system.debug('No credits to insert');
        }

        //insert refunds
        set<Id> newRefundIds = new set<Id>();
        if(insertRefund.size()>0){
            system.debug('try insert credits');
            try{
        
                Database.SaveResult[] results = Database.insert(insertRefund, false);
                // iterate over the list of returned results
                for(Database.SaveResult result : results) {
                    Id inbqId = insertRefund.get(results.indexOf(result)).ZVP_Source_Inbound_Queue__c;
                    ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbqId);
                        
                    if(result.isSuccess()) {
                        Id ctId = result.getId();
                        newRefundIds.add(ctId);
                        System.debug('Successfully inserted refund: ' + ctId);
                        if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                    } else {
                    // iterate over the failed ones
                        string errorMessage = '';
                        for(Database.Error error : result.getErrors()) {
                            System.debug('Error Status : ' + error.getStatusCode() + ' : ' + 'Error Fields : ' + error.getFields());
                            errorMessage = errorMessage + 'Billing Error: ' + error.getMessage() + ' - ' + error.getFields() + '; ';
                        }
 
                        updateInbq.ZVP_Billing_Records_Status__c = 'ERROR';
                        updateInbq.ZVP_Error_Message__c = updateInbq.ZVP_Error_Message__c + errorMessage;
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                        
                    }
                }
            }catch(DmlException e){
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        } else{
            system.debug('No refunds to insert');
        }

        //insert debits
        set<Id> newDebitIds = new set<Id>();
        if(insertDebit.size()>0){
            system.debug('try insert debits');
            try{
        
                Database.SaveResult[] results = Database.insert(insertDebit, false);
                // iterate over the list of returned results
                for(Database.SaveResult result : results) {
                    Id inbqId = insertDebit.get(results.indexOf(result)).ZVP_Source_Inbound_Queue__c;
                    ZVP_Inbound_Queue__c updateInbq = mapIdInboundQueue.get(inbqId);
                        
                    if(result.isSuccess()) {
                        Id ctId = result.getId();
                        newDebitIds.add(ctId);
                        System.debug('Successfully inserted debit: ' + ctId);
                        if(updateInbq.ZVP_Billing_Records_Status__c <> 'ERROR') updateInbq.ZVP_Billing_Records_Status__c = 'SUCCESS';
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                    } else {
                    // iterate over the failed ones
                        string errorMessage = '';
                        for(Database.Error error : result.getErrors()) {
                            System.debug('Error Status : ' + error.getStatusCode() + ' : ' + 'Error Fields : ' + error.getFields());
                            errorMessage = errorMessage + 'Billing Error: ' + error.getMessage() + ' - ' + error.getFields() + '; ';
                        }
 
                        updateInbq.ZVP_Billing_Records_Status__c = 'ERROR';
                        updateInbq.ZVP_Error_Message__c = updateInbq.ZVP_Error_Message__c + errorMessage;
                        mapIdInboundQueue.put(updateInbq.Id, updateInbq);
                        
                    }
                }
            }catch(DmlException e){
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        } else{
            system.debug('No debits to insert');
        }

        /*
        //post credits - NOT Post Because Revenue Schedule Causing Too many Queues, so Separate Batch Process
        if(newCreditIds.size()>0){
            List<blng__CreditNote__c> needToPost = new List<blng__CreditNote__c>([
                SELECT Id, blng__Status__c
                FROM blng__CreditNote__c
                WHERE Id IN :newCreditIds AND blng__Status__c = 'Draft'
            ]);

            for(blng__CreditNote__c cn : needToPost){
                cn.blng__Status__c = 'Posted';
            }

            update needToPost;
        }
        */
        //post debits - Very rare so We can Post Immediately
        if(newDebitIds.size()>0){
            List<blng__DebitNote__c> needToPostDn = new List<blng__DebitNote__c>([
                SELECT Id, blng__Status__c
                FROM blng__DebitNote__c
                WHERE Id IN :newDebitIds AND blng__Status__c = 'Draft'
            ]);

            for(blng__DebitNote__c dn : needToPostDn){
                dn.blng__Status__c = 'Posted';
            }

            update needToPostDn;
        }

        //unallocate payment
        if(newRefundIds.size()>0) {
            Billing_PaymentUtils.unallocatePaymentsAndApplyRefund(newRefundIds);
        }

/**************************************************************************************
 * Update Inbound Queues
 **************************************************************************************/

        try{
            update mapIdInboundQueue.values();
        }catch(DmlException e){
            System.debug('The following exception has occurred: ' + e.getMessage());
        }

    }


    

    public void finish(Database.BatchableContext BC) {
       // bkgjob_Batch_AllocateRequestedOrderProd allocate = new bkgjob_Batch_AllocateRequestedOrderProd();
      //  Database.executeBatch(allocate);
      // This moved to New VP Background Job
    }

}