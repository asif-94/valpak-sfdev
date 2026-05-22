/**
 * Created by austinturner on 9/11/18.
 * 
 * 02/25/2020	Elle Baird		Added logic to use order product service date instead of invoice date to determine due date. moved from before insert to after insert for ID
 * 02/28/2020	Elle Baird		Moved logic for due date to invoice line trigger handler
 * 04/06/2023   Elle Baird      Remove finance logging
 * 05/30/2023   Elle Baird      Remove ONBD and BTDO logic as handled by background job
 * 12/27/2024   Elle Baird      Create PR at invoice create and update as catch
 */

public with sharing class InvoiceTriggerHandler extends TriggerHandler {

    public static Set<Id> runActualPostCommissions = new Set<Id>();
    public static Set<Id> runActualPaidCommissions = new Set<Id>();

    public static Set<Id> processedNewlyPostedInvoices = new Set<Id>();

    public InvoiceTriggerHandler() {

    }
    //overrides
    protected override void beforeInsert() {
        system.debug('InvoiceTriggerHandler beforeInsert');
        //Set paid in full date (ex $0 invoices)
        List<blng__Invoice__c> paidOnCreate = CPQ_Utils.findRecsWithMatchingValue(Trigger.new, 'blng__PaymentStatus__c', 'Paid');
        setPaidInFull(paidOnCreate);
        
    }

    protected override void afterInsert() {

    }

    protected override void beforeUpdate(){
        system.debug('InvoiceTriggerHandler beforeUpdate');

        //needs PR created and linked
        List<blng__Invoice__c> needsPR = new List<blng__Invoice__c>();
        for(blng__Invoice__c inv : (List<blng__Invoice__c>)Trigger.new){
            
            blng__Invoice__c oldInv = (blng__Invoice__c)Trigger.oldMap.get(inv.Id);
            //may need for first time or replace expired
            if(inv.ZVP_Processing_Status__c == 'In Process' && inv.ZVP_Processing_Status__c <> oldInv.ZVP_Processing_Status__c
                && (inv.ZVP_Payment_Request_Expiration_Date__c < system.now() || inv.ZVP_Payment_Request__c == null)){
                system.debug('needs new PR on process change');
                needsPR.add(inv);
            }
            //already exists no change
            else if(inv.ZVP_Payment_Request__c <> null){ 
                continue;
            }
            //doesn't exist and subtotal set for first time (aka invoice generation)
            else if(inv.blng__Subtotal__c <> oldInv.blng__Subtotal__c){
                needsPR.add(inv);
            } 

        }
        if(needsPR.size()>0) associateToPaymentRequest(needsPR);
        
        //Set paid in full date 
        List<blng__Invoice__c> paymentChanged = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'blng__PaymentStatus__c'); 
        setPaidInFull(paymentChanged);
        
         
      
    }

    protected override void afterUpdate() {


        // Call Commission Actual Calculation When Invoice status changed 
        List<blng__Invoice__c> changedStatusInvoices = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'blng__InvoiceStatus__c');
        if(!changedStatusInvoices.isEmpty()) {
            callCommissionCalculation(changedStatusInvoices, Trigger.oldMap, 'Post');  
        }


        // Call Commission Actual Calculation for payment. will check balance change in method
        // Can't use payment status change as misses negative invoices
        // Can't use balance change as not updated in time when runnign commission synchronously
        callCommissionCalculation(Trigger.new, Trigger.oldMap, 'Payment');

        handleNewlyPostedInvoices();  

        //reset order invoice batch to blank
        List<blng__Invoice__c> newlyPostedInvoices = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'blng__InvoiceStatus__c', CPQ_Constants.INVOICE_STATUS_POSTED);
        resetInvoiceBatch(newlyPostedInvoices);

    }

    private void callCommissionCalculation(List<blng__Invoice__c> changedStatusInvoices, Map<Id, SObject> triggerOldMap, String action) {
        system.debug('invoicetrigger callCommissionCalculation action: ' + action);

        Set<Id> changedStatusInvoiceIds = new Set<Id>();
        Set<Id> sshIds = new Set<Id>();
        Set<Id> PostedInvoiceIds = new Set<Id>();
        Set<Id> UnPostedInvoiceIds = new Set<Id>();
        Set<Id> PaidInvoiceIds = new Set<Id>();
        Set<Id> UnPaidInvoiceIds = new Set<Id>();

        Account[] billActList = [SELECT ID FROM Account WHERE Name = 'CCO Accounts Receivable' and ZVP_Franchise__r.AccountNumber = '3073' LIMIT 1];
        Id billActId;
        if(billActList.size()>0) billActId = billActList[0].Id;

        changedStatusInvoiceIds = cpq_utils.getIdSetFromList(changedStatusInvoices, 'Id');

        for(blng__Invoice__c changedInvoice : changedStatusInvoices) {
            blng__Invoice__c oldInvoice = (blng__Invoice__c) Trigger.oldMap.get(changedInvoice.Id);
            // Ensure the invoice lines have been inserted
            if(oldInvoice.blng__NumberOfInvoiceLines__c == 0) continue;

                if ( action == 'Post'){
                    if (changedInvoice.blng__InvoiceStatus__c == 'Posted' && oldInvoice.blng__InvoiceStatus__c != 'Posted') {
                        if(!runActualPostCommissions.contains(changedInvoice.id)) PostedInvoiceIds.add(changedInvoice.id);
                    }
                    if (changedInvoice.blng__InvoiceStatus__c != 'Posted' && changedInvoice.blng__InvoiceStatus__c <> 'Rebilled' && oldInvoice.blng__InvoiceStatus__c == 'Posted') {
                        //skip rebilled as balance to $0 from credit note handled already and would cause duplicate negatives
                        if(!runActualPostCommissions.contains(changedInvoice.id)) UnPostedInvoiceIds.add(changedInvoice.id);
                    }


                }
                if (action == 'Payment'  ) {
                    //skip if CCO
                    if(changedInvoice.blng__Account__c == billActId) continue;

                    /*
                    //temp testing
                    system.debug('Credits - New: ' + changedInvoice.blng__Credits__c + ' Old: ' + oldInvoice.blng__Credits__c) ;
                    system.debug('Debits - New: ' + changedInvoice.blng__Debits__c + ' Old: ' + oldInvoice.blng__Debits__c) ;
                    system.debug('NLC - New: ' + changedInvoice.blng__NegativeLineConversion__c + ' Old: ' + oldInvoice.blng__NegativeLineConversion__c) ;
                    system.debug('Refunds - New: ' + changedInvoice.blng__RefundsAgainstInvoiceLines__c + ' Old: ' + oldInvoice.blng__RefundsAgainstInvoiceLines__c) ;
                    system.debug('Payments - New: ' + changedInvoice.blng__PaymentsAgainstInvoiceLines__c + ' Old: ' + oldInvoice.blng__PaymentsAgainstInvoiceLines__c) ;
                    system.debug('Debit Payments - New: ' + changedInvoice.blng__DebitPayments__c + ' Old: ' + oldInvoice.blng__DebitPayments__c) ;
                    system.debug('Balance: ' + changedInvoice.blng__Balance__c) ;
                    //end temp
                    */

                    // Check for allocations inserted - will over call but better than not calling when needed
                    // check Credits, Debits, Negative Line Conversion, PaymentAgainstInvoiceLines, RefundsAgainstInvoiceLines, and DebitPayments
                    if(changedInvoice.blng__Credits__c != oldInvoice.blng__Credits__c || 
                        changedInvoice.blng__Debits__c != oldInvoice.blng__Debits__c ||
                        changedInvoice.blng__NegativeLineConversion__c != oldInvoice.blng__NegativeLineConversion__c ||
                        changedInvoice.blng__PaymentsAgainstInvoiceLines__c != oldInvoice.blng__PaymentsAgainstInvoiceLines__c ||
                        changedInvoice.blng__RefundsAgainstInvoiceLines__c != oldInvoice.blng__RefundsAgainstInvoiceLines__c ||
                        changedInvoice.blng__DebitPayments__c != oldInvoice.blng__DebitPayments__c ) {
                        if (changedInvoice.blng__Balance__c == 0  ) {
                            if(!runActualPaidCommissions.contains(changedInvoice.id)) PaidInvoiceIds.add(changedInvoice.id);
                        } else if(changedInvoice.blng__Balance__c != 0  ) {
                        // Invoice Un-paid
                            if(!runActualPaidCommissions.contains(changedInvoice.id)) UnPaidInvoiceIds.add(changedInvoice.id);
                        }
                    }
                }


        }       // All Changed Invoices

        // Get related Invoice Lines/SSH Ids
        for ( blng__InvoiceLine__c invl: [ SELECT Id, blng__Invoice__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c 
                    FROM blng__InvoiceLine__c
                    WHERE  blng__Invoice__c in :changedStatusInvoiceIds
                        and blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c <> null] )
            sshIds.add(invl.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c);

// Call UnPost Calculations
        if (UnPostedInvoiceIds.size() > 0   ){ //& runActualPostCommissions  <> true
            if ( Util.isAsyncProcess() ) {
                CommissionCalculator.CalculateCommissions( sshIds, 'ActualUnPost','Invoice',UnPostedInvoiceIds);
            }
            else {
                ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'ActualUnPost','Invoice',UnPostedInvoiceIds));
                System.debug('jobID'+jobID);
            }
           // runActualPostCommissions = true;
        }   // UnPost

// Call Post Calculations
        if (PostedInvoiceIds.size() > 0   ){ //& runActualPostCommissions  <> true
            if ( Util.isAsyncProcess() ) {
                CommissionCalculator.CalculateCommissions( sshIds, 'ActualPost','Invoice',PostedInvoiceIds);
            }
            else {
                ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'ActualPost','Invoice',PostedInvoiceIds));
                System.debug('jobID'+jobID);
            }
          //  runActualPostCommissions = true;
        }   // Post


// Call Paid Calculations
        if (PaidInvoiceIds.size() > 0  ){ //& runActualPaidCommissions != true
                if ( Util.isAsyncProcess() ) {
                    CommissionCalculator.CalculateCommissions( sshIds, 'ActualPaid','Invoice',PaidInvoiceIds);
                }
                else {
                    ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'ActualPaid','Invoice',PaidInvoiceIds));
                    System.debug('jobID'+jobID);
                }
          //  runActualPaidCommissions = true;
        }   // Paid

// Call UN-Paid Calculations
        if (UnPaidInvoiceIds.size() > 0 ){ //&& runActualPaidCommissions <> true 
            if ( Util.isAsyncProcess() ) {
                CommissionCalculator.CalculateCommissions( sshIds, 'ActualUnPaid','Invoice',UnPaidInvoiceIds);
            }
            else {
                ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'ActualUnPaid','Invoice',UnPaidInvoiceIds));
                System.debug('jobID'+jobID);
            }
            //runActualPaidCommissions = true;
        }   // Paid

    }   // Commission Calc


     
    /**
     * Handler method for all processing that needs to happen just for newly posted invoices
     */
    @TestVisible
    private void handleNewlyPostedInvoices() {
        System.debug('handleNewlyPostedInvoices()');
        List<blng__Invoice__c> newlyPostedInvoices = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'blng__InvoiceStatus__c', CPQ_Constants.INVOICE_STATUS_POSTED);
   //     Set<Id> IdsAll = Trigger.newMap.keySet(); //this line Trigger.newMap.keySet(); why are we back to all invoices???
   		List<blng__Invoice__c> noDupesPostedInvoices = new List<blng__Invoice__c>();
        Set<Id> IdsAll = CPQ_Utils.getIdSetFromList(newlyPostedInvoices, 'Id');
		Set<Id> Ids = new Set<Id>();
        
        for(Id i : IdsAll){
            //system.debug('EMB process invoice: ' + i);
            if(processedNewlyPostedInvoices.contains(i)){
                system.debug('EMB already processed invoice ' + i);
            }else{
                system.debug('EMB first time to process invoice ' + i);
                Ids.add(i);
                blng__Invoice__c inv = (blng__Invoice__c)Trigger.newMap.get(i);
                noDupesPostedInvoices.add(inv);
            }
        }

        if(!Ids.isEmpty()) {         
            if ( Util.isAsyncProcess() ) {
                processPostedInvoice_now(Ids);
            }
            else {
                processPostedInvoice(Ids);
            }
			processedNewlyPostedInvoices.addAll(Ids);
        }
    }
    private Static void processPostedInvoice_now(Set<Id> Ids){
        List<blng__Invoice__c> newlyPostedInvoicesWithLines = [
                SELECT Id, Name, ZVP_Chargent_Order__c, ZVP_Payment_Request__c, blng__ARStatus__c, blng__Account__c,
                        blng__Action__c, blng__Balance__c, blng__Credits__c, blng__Debits__c, blng__DueDate__c, blng__InvoiceDate__c,
                        blng__InvoiceStatus__c, blng__NumberOfInvoiceLines__c, blng__Order__c, blng__Subtotal__c,
                (
                        SELECT Id, Name, blng__ARStatus__c, blng__Balance__c, blng__BalancewithoutDebits__c, blng__ChargeDate__c,
                                blng__Credits__c, blng__Debits__c, blng__Invoice__c, blng__PaymentsAgainstDebitNoteLines__c,
                                blng__PaymentsAgainstInvoiceLines__c, blng__Payments__c, blng__RefundsAgainstDebitNoteLines__c,
                                blng__RefundsAgainstInvoiceLines__c, blng__OrderProduct__r.Order.ZVP_Contract__c
                        FROM blng__InvoiceInvoiceLines__r
                        WHERE blng__Balance__c > 0 and Name <> 'Trade and Barter'
                        ORDER BY blng__StartDate__c , blng__Balance__c
                )
                FROM blng__Invoice__c
                WHERE Id IN :Ids
                AND blng__Balance__c > 0 
                AND blng__Account__r.ZVP_Skip_Auto_Allocation__c = FALSE // next step is only to handle allocations
                ORDER BY blng__DueDate__c
        ];

        if(!newlyPostedInvoicesWithLines.isEmpty()) {
            System.debug('newlyPostedInvoicesWithLines re-query: ' + newlyPostedInvoicesWithLines);
            // Process newly posted invoices to create new chargent orders as needed
            Billing_PaymentUtils.processPostedInvoice(newlyPostedInvoicesWithLines);
        }
    }

    @future
    public static void  processPostedInvoice(Set<Id> Ids){
		system.debug('EMB: future processesPostedInvoice');
        processPostedInvoice_now(Ids);

    }

    /**
     * Fires when invoices are cancelled and rebilled (only posted invoices would meet this criteria)
     * Set override NBD to vale to Past Bill Thru Override Date or Today
     */
    /*
    
    @TestVisible
    public  void setBillingOverrideDatesOnCancelAndRebill(List<blng__Invoice__c> newlyCancelledInvoices) {
        System.debug('setBillingOverrideDatesOnCancelAndRebill() - ' + newlyCancelledInvoices);
        
        Set<Id> InvIds = CPQ_Utils.getIdSetFromList(newlyCancelledInvoices, 'Id');

        // need to update all order product billing dates
        List<OrderItem> orderItems = [
            SELECT Id,  blng__OverrideNextBillingDate__c, blng__BillThroughDateOverride__c,
                        SBQQ__RequiredBy__r.blng__BillThroughDateOverride__c
            FROM OrderItem
            WHERE Id IN (
                SELECT blng__OrderProduct__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c IN :invIds
            )

        ];
        assign_OverrideDatesOnCancelAndRebill(orderItems);  // OPs for INV Lines


        // need to update all order product based on Sub Invoice Lines
        List<OrderItem> orderItems2 = [
            SELECT Id,  blng__OverrideNextBillingDate__c, blng__BillThroughDateOverride__c,
                        SBQQ__RequiredBy__r.blng__BillThroughDateOverride__c
            FROM OrderItem
            WHERE Id IN (
                SELECT blng__OrderProduct__c FROM blng__SubInvoiceLine__c WHERE blng__InvoiceLine__r.blng__Invoice__c IN :invIds
            )

        ];
        assign_OverrideDatesOnCancelAndRebill(orderItems2); // OPs for Sub Inv Lines

    }
    // This is to Assign ONBD Date for OP
    public void assign_OverrideDatesOnCancelAndRebill(List<OrderItem> orderItems){
        if(!orderItems.isEmpty()) {
            System.debug('Updating order product override date to most recent override date: ' + orderItems);
            for(OrderItem item : orderItems) {
                // If Bill Thur Date is in PAST OP Line or Parent Line use that as Override Next Bill Date else Use Today date
                if ( item.blng__BillThroughDateOverride__c <> null && item.blng__BillThroughDateOverride__c < system.today() ){
                    item.blng__OverrideNextBillingDate__c = item.blng__BillThroughDateOverride__c;
                }
                else if ( item.SBQQ__RequiredBy__r.blng__BillThroughDateOverride__c <> null && 
                    item.SBQQ__RequiredBy__r.blng__BillThroughDateOverride__c < system.today()){
                        item.blng__OverrideNextBillingDate__c =  item.SBQQ__RequiredBy__r.blng__BillThroughDateOverride__c;
                    }
                else{
                    item.blng__OverrideNextBillingDate__c = system.today();
                }
                    
            }
            update orderItems;
        }
    }
	*/
   
    public static void associateToPaymentRequest(List<blng__Invoice__c> invoices){
        system.debug('associateToPaymentRequest');
        //check for chargent orders
        ////
        set<Id> accountIds = CPQ_Utils.getIdSetFromList(invoices, 'blng__Account__c');  
        set<Id> invoiceIds = CPQ_Utils.getIdSetFromList(invoices, 'Id'); 
        List<ChargentOrders__ChargentOrder__c> coList = [SELECT Id, ChargentOrders__Account__c, ChargentOrders__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c 
                                                         FROM ChargentOrders__ChargentOrder__c 
                                                         WHERE ZVP_Primary__c = TRUE 
                                                         AND ChargentOrders__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c = TRUE 
                                                         AND ChargentOrders__Account__c IN : accountIds];
        Map<String, String> acctCoList = CPQ_Utils.getMapFromSObjectListProp(coList, 'ChargentOrders__Account__c', 'Id');
        
        //create payment requests
        List<ChargentOrders__Payment_Request__c> newPrs = new List<ChargentOrders__Payment_Request__c>();
        for(blng__Invoice__c inv : invoices){
            system.debug('inv: ' + inv.Id + ' Account: ' + inv.blng__Account__c + ' Delivery: ' + inv.ZVP_Invoice_Delivery_Method__c + ' Balance: ' + inv.blng__Balance__c + ' Subtotal: ' + inv.blng__Subtotal__c);
            if(acctCoList.containsKey(inv.blng__Account__c) && inv.ZVP_Invoice_Delivery_Method__c == 'Email' && inv.blng__Balance__c > 0 ){
                system.debug('create PR');
                ChargentOrders__Payment_Request__c pr = new ChargentOrders__Payment_Request__c();
                pr.Account__c = inv.blng__Account__c;
                pr.ChargentOrders__ChargentOrder__c = acctCoList.get(inv.blng__Account__c);
                pr.ZVP_Invoice_Ext_Id__c = inv.id;
                pr.ZVP_Invoice__c = inv.id;
                if(inv.blng__Balance__c == null){
                    pr.ZVP_One_Time_Charge_Amount__c = inv.blng__Subtotal__c;
                } else{
                    pr.ZVP_One_Time_Charge_Amount__c = inv.blng__Balance__c;
                }
                pr.ZVP_Payment_Recurrence__c = 'One Time';
                pr.ZVP_Request_Source__c = 'Invoice';
                pr.ZVP_Internal_Notes__c = inv.Name;
                newPrs.add(pr);
                }
        }
        if(newPrs.size()>0){
            try{
        	    system.debug('insert PR');
                insert newPrs;
            } catch(Exception e){
                system.debug('insert payment request failed: ' + e);
            }
        }
        
        //update PR field on invoice
        Datetime currTime = system.now();
        List<ChargentOrders__Payment_Request__c> insertedPrs = [SELECT Id, ZVP_Invoice_Ext_Id__c FROM ChargentOrders__Payment_Request__c WHERE ZVP_Invoice_Ext_Id__c IN: invoiceIds AND ZVP_Request_Status__c <> 'Link Expired'];
		Map<String, String> invPrList = CPQ_Utils.getMapFromSObjectListProp(insertedPrs, 'ZVP_Invoice_Ext_Id__c', 'Id');
        for(blng__Invoice__c inv : invoices){
            if(invPrList.containsKey(inv.Id)){
                system.debug('update inv with PR link: ' + invPrList.get(inv.Id));
                inv.ZVP_Payment_Request__c = invPrList.get(inv.Id);
    
            }
        }
        
    }
    
    public void setPaidInFull(List<blng__Invoice__c> invList){
        for(blng__Invoice__c inv : invList){
            if(inv.blng__PaymentStatus__c == 'Paid' && inv.ZVP_Invoice_Paid_in_Full_Date__c == null) {
                inv.ZVP_Invoice_Paid_in_Full_Date__c = system.now(); //this needs logic. check for recently created payment and CN allocations
            } else if (inv.blng__PaymentStatus__c <> 'Paid' && inv.ZVP_Invoice_Paid_in_Full_Date__c <> null) {
                inv.ZVP_Invoice_Paid_in_Full_Date__c = null;
            }
        }
    }
    
 /*   private void callFinanceLogging(List<blng__Invoice__c> InvoiceList, Map<Id, SObject> triggerOldMap, String action) {
        set<blng__Invoice__c> invSet = new set<blng__Invoice__c>();
        List<blng__Invoice__c> invList = new List<blng__Invoice__c>();
        invSet.addAll(InvoiceList);
        invList.addAll(invSet);
        
        if (Util.isAsyncProcess() ) {
            FinanceLogging.createFinanceTransactions(InvList, triggerOldMap, action);
        }
        else {
            ID jobID = System.enqueueJob(new FinanceLogging_QueueableCall(InvList, triggerOldMap, action));
            System.debug('jobID'+jobID);
        }
        
    } */

    public void resetInvoiceBatch (List<blng__Invoice__c> invoices){
        set<Id> invIds = CPQ_Utils.getIdSetFromList(invoices, 'Id');
        //check for ZVP Batch orders
        list<blng__InvoiceLine__c> invlines = new list<blng__InvoiceLine__c>([  SELECT blng__OrderProduct__r.OrderId, blng__OrderProduct__r.Order.blng__InvoiceBatch__c, blng__Invoice__c 
                                                                                FROM blng__InvoiceLine__c
                                                                                WHERE blng__OrderProduct__r.Order.blng__InvoiceBatch__c = 'ZVP Batch' 
                                                                                AND blng__Invoice__c IN :invIds]);
        system.debug('invoice line size: ' + invlines.size());

        list<blng__SubInvoiceLine__c> subInvLines = new list<blng__SubInvoiceLine__c>([ SELECT blng__OrderProduct__r.OrderId
                                                                                FROM blng__SubInvoiceLine__c 
                                                                                WHERE blng__OrderProduct__r.Order.blng__InvoiceBatch__c = 'ZVP Batch'
                                                                                AND blng__InvoiceLine__r.blng__Invoice__c IN :invIds]);
        

        set<Id> orderIds = new set<Id>();
        set<Id> silOrderIds = new set<Id>();

        //set invoice batch back to blank
        if(invlines.size()> 0 && subInvLines.size()>0){ 
            orderIds = CPQ_Utils.getIdSetFromList(invlines, 'blng__OrderProduct__r.OrderId');
            silOrderIds = CPQ_Utils.getIdSetFromList(subInvLines, 'blng__OrderProduct__r.OrderId');
            orderIds.addAll(silOrderIds);
        } else if(invlines.size()> 0){
            orderIds = CPQ_Utils.getIdSetFromList(invlines, 'blng__OrderProduct__r.OrderId');
        } else if(subInvLines.size()>0){ 
            orderIds = CPQ_Utils.getIdSetFromList(subInvLines, 'blng__OrderProduct__r.OrderId');
        }


        if(orderIds.size()>0){

            list<Order> orders = new list<Order>([  SELECT Id, blng__InvoiceBatch__c
                                                    FROM Order 
                                                    WHERE Id IN : orderIds]);
            for(Order o : orders){
                o.blng__InvoiceBatch__c = null;
            }                                         
            update orders;
        }
    }
    
}