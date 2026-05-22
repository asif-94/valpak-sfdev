/**
 * Created by pmelech on 5/17/2019.
 * 02/02/2021	Elle Baird	Updated for internal view
 */

 public without sharing class StatementsDunningDocumentController {

    public Set<Id> AccountIds;
    public List<Account> Accounts {get;set;}

    public String RenderType {get; set;}
    public String ActionType;
    public String QueueType;
    public String statementType;
    public Date fromDate;
    public Date toDate;
    public String dateSource='InvoiceDate';

    public Boolean ShowStatement {
        get{
            if(QueueType=='Dunning'){  return false;
            } else {
                return true;
            }
        }
    }

    public Boolean ShowDunning {
        get{
            return QueueType == 'Dunning';
        }
    }

    public Integer DunningActivityRange {
        get{
            if(ActionType != null ){
                String range = ActionType.split(' ')[1].remove('+');

                if(range == 'Final') { return 0;
                } else {
                    return Integer.valueOf(range); 
                }
            } else{
                return 0;
            }
        }
    }

    public String CurrentDate {
        get{
            return System.today().format();
        }
    }

    public Date lowerBoundaryDate{
        get{
            if(fromDate <> null){
                return fromDate;
            } else{
                return Date.newInstance(2000, 1, 1);
            }
        }
    } 

    public Date upperBoundaryDate{
        get{
            if(toDate <> null){
                return toDate;
            } else{
                return Date.newInstance(2999, 12, 31);
            }
        }
    } 

    public DateTime lowerBoundaryDateTime{
        get{
            return (Datetime)lowerBoundaryDate;
        }
    } 

    public DateTime upperBoundaryDateTime{
        get{
            Integer d = upperBoundaryDate.day();
            Integer mo = upperBoundaryDate.month();
            Integer yr = upperBoundaryDate.year();

            return DateTime.newInstance(yr, mo, d, 23, 59, 59);
        }
    }

    public string statementActivityRangeDisplay{
        get{
            if(lowerBoundaryDate == Date.newInstance(2000, 1, 1) && upperBoundaryDate == Date.newInstance(2999, 12, 31)){
                return 'All Activity';
            } else if(lowerBoundaryDate == Date.newInstance(2000, 1, 1)){
                return 'Before ' + upperBoundaryDate.addDays(1).format();
            } else if(upperBoundaryDate == Date.newInstance(2999, 12, 31)){
                return 'After ' + lowerBoundaryDate.addDays(-1).format();
            } else{
                return lowerBoundaryDate.format() + '-' + upperBoundaryDate.format();
            }
        }
    }

    public Map<Id, List<InvoiceWrapper>> InvoiceWrappersByAccountIdMap {get;set;}
    public Map<Id, Decimal> PreviousBalancesByAccountIdMap {get;set;}
    public Map<Id, Decimal> EndingBalancesByAccountIdMap {get;set;}
    public Map<Id, List<ActivityWrapper>> UnallocatedWrappersByAccountIdMap {get;set;}
    public Map<Id, List<ActivityWrapper>> ActivityWrappersByAccountIdMap {get;set;}
    public Map<Id, List<ActivityWrapper>> AllocationWrappersByAccountIdMap {get;set;}
    public Map<Id, Boolean> DisplayUnallocatedByAccountIdMap {get;set;}
    public Map<Id, Boolean> DisplayNonInvAllocationsByAccountIdMap {get;set;}


    public StatementsDunningDocumentController() {
        GetURLParams();
        QueryRelatedRecords();
        System.debug('Accounts: ' + JSON.serialize(Accounts));
    }

    private void GetURLParams(){

        AccountIds = new set<id>();
        Id accountId = ApexPages.currentPage().getParameters().get('Id');
        System.debug('Id: ' + accountId);
        if (accountId != null) {
            AccountIds.add(accountId);
        }
        String strIds = ApexPages.currentPage().getParameters().get('Ids');
        if(strIds != null){ AccountIds.addAll( (List<id>) JSON.deserialize(strIds, List<Id>.class) );
        }

        String mAction = ApexPages.currentPage().getParameters().get('actionType');
        if ( mAction != null ) {
            ActionType = mAction ;
        }

        String mActionType = ApexPages.currentPage().getParameters().get('queueType');
        if ( mActionType != null ) {
            QueueType = mActionType ;
        }

        String rType = ApexPages.currentPage().getParameters().get('renderType');
        if ( rType != null ){
            RenderType = rType ;
        }
        
        String sType = ApexPages.currentPage().getParameters().get('statementType');
        if( sType != null ){
            statementType = sType;
        }
        system.debug('statementType: ' + statementType);

        String sFromDate = ApexPages.currentPage().getParameters().get('fromDate');
        if(sFromDate != null){
            fromDate = Date.valueOf(sFromDate);
        }

        String sToDate = ApexPages.currentPage().getParameters().get('toDate');
        if(sToDate != null){
            toDate = Date.valueOf(sToDate);
        }

        String sDateSource = ApexPages.currentPage().getParameters().get('dateSource');
        if(sDateSource != null){
            dateSource = sDateSource;
        }
            

    }


    private void QueryRelatedRecords(){


        ///////////Common for all views/////////////////////////
        
        // Accounts
        Accounts = [SELECT Id, Name, ZVP_External_ID__c, BillingStreet, BillingCity, BillingState, BillingPostalCode, Owner.Name, Owner.Phone,
                    ZVP_Current_Balance__c, ZVP_1_30_Days_Balance__c,  ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Total_Balance_Due__c,
                    ZVP_Franchise__r.Name, ZVP_Franchise__r.BillingStreet, ZVP_Franchise__r.BillingCity, ZVP_Franchise__r.BillingState,
                    ZVP_Franchise__r.BillingPostalCode, ZVP_Franchise__r.Phone, ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Logo__c,
                    ZVP_AR_Contact_Email__c, ZVP_AR_Contact_Name__c, ZVP_AR_Contact_Phone_Number__c, ZVP_AR_Contact_Title__c,
                    blng__BillToContact__r.Name, ZVP_Payment_Term__c, ZVP_Billing_Brand__c,ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Client_Presentation_Name__c,
                    ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_Street__c, ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_City__c,
                    ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_State__c, ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_Zip_Postal_Code__c, ZVP_18_Account_ID__c
                    FROM Account
                    WHERE Id IN :AccountIds
                    ORDER BY Name];
		 
        
        // Ensure every account has at least an empty value/list of wrappers
        Map<Id, blng__Invoice__c> invoicesMap = new Map<Id, blng__Invoice__c>();
        ActivityWrappersByAccountIdMap = new Map<Id, List<StatementsDunningDocumentController.ActivityWrapper>>();
        AllocationWrappersByAccountIdMap = new Map<Id, List<StatementsDunningDocumentController.ActivityWrapper>>();
        InvoiceWrappersByAccountIdMap = new Map<Id, List<StatementsDunningDocumentController.InvoiceWrapper>>();
        PreviousBalancesByAccountIdMap = new Map<Id, Decimal>();
        EndingBalancesByAccountIdMap = new Map<Id, Decimal>();
        UnallocatedWrappersByAccountIdMap = new Map<Id, List<StatementsDunningDocumentController.ActivityWrapper>>();
        DisplayUnallocatedByAccountIdMap = new Map<Id, Boolean>();
        DisplayNonInvAllocationsByAccountIdMap = new Map<Id, Boolean>();
        
        for(Account a : Accounts){
            InvoiceWrappersByAccountIdMap.put(a.Id, new List<InvoiceWrapper>());
            PreviousBalancesByAccountIdMap.put(a.Id, 0);
            EndingBalancesByAccountIdMap.put(a.Id, 0);
            ActivityWrappersByAccountIdMap.put(a.Id, new List<ActivityWrapper>());
            UnallocatedWrappersByAccountIdMap.put(a.Id, new List<ActivityWrapper>());
            AllocationWrappersByAccountIdMap.put(a.Id, new List<ActivityWrapper>());
            DisplayUnallocatedByAccountIdMap.put(a.Id, false);
            DisplayNonInvAllocationsByAccountIdMap.put(a.Id, false);
        }

////////////// Internal //////////////////
        if(statementType=='Internal'){

            //Invoices
            List<blng__Invoice__c> INV =  [
                SELECT Id, Name, blng__Account__c , blng__Balance__c, blng__TotalAmount__c, CreatedDate,
                blng__InvoiceStatus__c, ZVP_Sent__c, ZVP_Invoice_Posting_Date__c, blng__InvoicePostedDate__c, ZVP_Invoice_Delivery_Method__c, 
                ZVP_Earliest_Order_Product_Service_Date__c, blng__InvoiceDate__c
                FROM blng__Invoice__c
                WHERE blng__Account__c IN :AccountIds
                AND blng__InvoiceDate__c >= :lowerBoundaryDate   
                AND blng__InvoiceDate__c <= :upperBoundaryDate
                ORDER BY blng__Account__c, blng__InvoicePostedDate__c
                ];         
            
            for(blng__Invoice__c i: INV){
                ActivityWrappersByAccountIdMap.get(i.blng__Account__c).add(new ActivityWrapper(null, null, i, statementType));
            }

            // Payments 
            Map<Id, blng__Payment__c> allPaymentsMap = new Map<Id, blng__Payment__c>([
                    SELECT Id, Name, blng__PaymentDate__c, blng__PaymentType__c, blng__CardType__c, blng__BankAccountType__c, blng__CheckNumber__c,
                            blng__Account__c, blng__Balance__c, CreatedDate, blng__Amount__c, blng__ImpactAmount__c, blng__Status__c
                    FROM blng__Payment__c
                    WHERE blng__Account__c IN :AccountIds
                    AND blng__PaymentDate__c >= :lowerBoundaryDate
                    AND blng__PaymentDate__c <= :upperBoundaryDate 
                    AND blng__Status__c = 'Posted'
                    ]);

            //Add Payments to list
            for(Id key : allPaymentsMap.keyset()){
                blng__Payment__c p = allPaymentsMap.get(key);
                ActivityWrappersByAccountIdMap.get(p.blng__Account__c).add(new ActivityWrapper(null, null, p, statementType));
            }
            
            //Credit Notes
            Map<Id, blng__CreditNote__c> allCreditNotesMap = new Map<Id, blng__CreditNote__c>([
                    SELECT Id, Name, blng__CreditNoteDate__c, ZVP_Credit_Adjustment_Type__c, blng__Account__c, 
                    blng__Balance__c, CreatedDate, blng__ImpactAmount__c, blng__Status__c, blng__TotalAmount__c
                    FROM blng__CreditNote__c
                    WHERE blng__Account__c IN :AccountIds
                    AND blng__CreditNoteDate__c >= :lowerBoundaryDate
                    AND blng__CreditNoteDate__c <= :upperBoundaryDate 
                    AND blng__Status__c = 'Posted' 
                    ]);

            //Add credit notes to list
            for(Id key: allCreditNotesMap.keyset()){
                blng__CreditNote__c cn = allCreditNotesMap.get(key);
                ActivityWrappersByAccountIdMap.get(cn.blng__Account__c).add(new ActivityWrapper(null, null, cn, statementType));
            }
            
            //Debit Notes
            Map<Id, blng__DebitNote__c> allDebitNotesMap = new Map<Id, blng__DebitNote__c>([
                    SELECT Id, Name, blng__DebitNoteDate__c, ZVP_Debit_Adjustment_Type__c, blng__Account__c, 
                    blng__Balance__c, CreatedDate, blng__Status__c, blng__ImpactAmount__c, blng__TotalAmount__c, blng__TotalAvailableForAllocation__c,ZVP_Actionable_Balance__c 
                    FROM blng__DebitNote__c
                    WHERE blng__Account__c IN :AccountIds
                    AND blng__DebitNoteDate__c >= :lowerBoundaryDate
                    AND blng__DebitNoteDate__c <= :upperBoundaryDate
                    AND blng__Status__c = 'Posted' 
                    ]);

            //Add debit notes to list
            for(Id key: allDebitNotesMap.keyset()){
                blng__DebitNote__c dn = allDebitNotesMap.get(key);
                ActivityWrappersByAccountIdMap.get(dn.blng__Account__c).add(new ActivityWrapper(null, null, dn, statementType));
            }
            
            //Refunds
            Map<Id, blng__Refund__c> allRefundsMap = new Map<Id, blng__Refund__c>([ 
                SELECT Id, Name, blng__RefundDate__c, blng__Amount__c, ZVP_Refund_Type__c, blng__Account__c, CreatedDate,
                ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__c, ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__r.Name,
                ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__r.ZVP_Salesforce_Billing_Payment__r.Name, ZVP_Refunded_Payment__r.Name  
                FROM blng__Refund__c 
                WHERE blng__Account__c IN :AccountIds
                AND CreatedDate >= :lowerBoundaryDateTime
                AND CreatedDate <= :upperBoundaryDateTime
                ]);

            //Add refunds to list
            for(Id key: allRefundsMap.keyset()){
                blng__Refund__c r = allRefundsMap.get(key);
                ActivityWrappersByAccountIdMap.get(r.blng__Account__c).add(new ActivityWrapper(null, null, r, statementType));
            }

            //Payment Allocation (invoice lines)
            List<blng__PaymentAllocationInvoiceLine__c> PAIL = [
                SELECT Id, Name, blng__InvoiceLine__r.blng__Invoice__c, blng__Payment__c, blng__Notes__c, blng__Payment__r.blng__CheckNumber__c,
                CreatedDate, blng__Type__c, blng__Unallocated__c, blng__Payment__r.Name, blng__Payment__r.blng__PaymentType__c, blng__Payment__r.blng__CardType__c, 
                blng__Payment__r.blng__Account__c, blng__InvoiceLine__r.blng__Invoice__r.Name, blng__Amount__c, blng__ImpactAmount__c, ZVP_Effective_Amount__c,
                blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Type__c, blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__c, 
                blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__c, ZVP_Allocation_Date__c
                FROM blng__PaymentAllocationInvoiceLine__c
                WHERE blng__Payment__r.blng__Account__c IN :AccountIds
                AND ZVP_Allocation_Date__c >= :lowerBoundaryDateTime
                AND ZVP_Allocation_Date__c <= :upperBoundaryDateTime
                ORDER By CreatedDate
            ];

            //Add Payment allocations to invoice lines (refunds included under unallocations) to list
            for(blng__PaymentAllocationInvoiceLine__c p : PAIL){ 
                id accountId = p.blng__Payment__r.blng__Account__c;
                AllocationWrappersByAccountIdMap.get(accountId).add(new ActivityWrapper(null, null, p, statementType));
            }

            //Credit note allocations (to invoice lines)
            List<blng__CreditNoteAllocation__c> CNA = [
                SELECT id, CreatedDate, blng__Amount__c, blng__CreditNoteLine__c, blng__CreditNoteLine__r.blng__CreditNote__r.Name, 
                Name, blng__ImpactAmount__c, blng__InvoiceLine__r.Name, blng__InvoiceLine__r.blng__Invoice__r.Name, blng__Notes__c, ZVP_Effective_Amount__c, 
                blng__Type__c, blng__Unallocated__c, blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__c, blng__InvoiceLine__r.blng__Invoice__c, ZVP_Allocation_Date__c
                FROM blng__CreditNoteAllocation__c 
                WHERE blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__c IN :AccountIds
                AND ZVP_Allocation_Date__c >= :lowerBoundaryDateTime
                AND ZVP_Allocation_Date__c <= :upperBoundaryDateTime
            ];

            //Add credit note allocations (to invoice lines) to list
            for(blng__CreditNoteAllocation__c c : CNA){
                id accountId = c.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__c;
                AllocationWrappersByAccountIdMap.get(accountId).add(new ActivityWrapper(null, null, c, statementType));
            }

            //Get Debit note allocations (to invoice lines)
            List<blng__DebitNoteAllocation__c> DNA = [
                SELECT Id, Name, blng__Amount__c, blng__Balance__c, blng__DebitNote__c, blng__DebitNote__r.Name, blng__DebitNoteLine__r.Name,
                blng__ImpactAmount__c, blng__InvoiceLine__c, blng__InvoiceLine__r.blng__Invoice__r.Name,blng__Notes__c, ZVP_Effective_Amount__c,
                blng__Type__c, blng__Unallocated__c, CreatedDate, blng__DebitNote__r.blng__Account__c, blng__InvoiceLine__r.blng__Invoice__c, ZVP_Allocation_Date__c
                FROM blng__DebitNoteAllocation__c
                WHERE blng__DebitNote__r.blng__Account__c IN :AccountIds
                AND ZVP_Allocation_Date__c >= :lowerBoundaryDateTime
                AND ZVP_Allocation_Date__c <= :upperBoundaryDateTime
            ];

            //Add debit note allocations (to invoice lines) to list
            for(blng__DebitNoteAllocation__c d : DNA){
                id accountId = d.blng__DebitNote__r.blng__Account__c;
                AllocationWrappersByAccountIdMap.get(accountId).add(new ActivityWrapper(null, null, d, statementType));
            }

            //Get payment allocations to debit note lines (refunds included under unallocations)
            List<blng__PaymentAllocationDebitNoteLine__c> PADNL = [
                SELECT Id, Name, blng__Payment__r.blng__Account__c, blng__Amount__c, blng__ImpactAmount__c, 
                blng__Payment__c, blng__Payment__r.Name, blng__DebitNoteLine__c, blng__DebitNoteLine__r.blng__DebitNote__r.Name, 
                CreatedDate, blng__Unallocated__c, blng__Type__c, blng__Notes__c, blng__DebitNoteLine__r.blng__Notes__c, 
                blng__DebitNoteLine__r.blng__DebitNote__r.blng__Notes__c, ZVP_Effective_Amount__c, ZVP_Allocation_Date__c, 
                blng__InvoiceLine__c, blng__InvoiceLine__r.blng__Invoice__c
                FROM blng__PaymentAllocationDebitNoteLine__c
                WHERE blng__Payment__r.blng__Account__c IN :AccountIds
                AND ZVP_Allocation_Date__c >= :lowerBoundaryDateTime
                AND ZVP_Allocation_Date__c <= :upperBoundaryDateTime
            ];

            //Add payment allocations to debit note lines to list
            for(blng__PaymentAllocationDebitNoteLine__c pa : PADNL){
                id accountId = pa.blng__Payment__r.blng__Account__c;
                AllocationWrappersByAccountIdMap.get(accountId).add(new ActivityWrapper(null, null, pa, statementType));
            }

            //Get debit note allocations to credit note lines
            List<blng__DebitNoteAllocationCreditNoteLine__c> DNACNL = [
                SELECT Id, blng__Amount__c, blng__Balance__c, blng__CreditNoteLine__c, blng__CreditNoteLine__r.Name, blng__DebitNote__c,ZVP_Effective_Amount__c, 
                blng__DebitNote__r.Name,blng__DebitNoteLine__c, blng__DebitNoteLine__r.Name, blng__ImpactAmount__c, blng__Notes__c, Name,
                blng__Type__c, blng__Unallocated__c, CreatedDate, blng__DebitNote__r.blng__Account__c, blng__CreditNoteLine__r.blng__CreditNote__r.Name, ZVP_Allocation_Date__c
                FROM blng__DebitNoteAllocationCreditNoteLine__c
                WHERE blng__DebitNote__r.blng__Account__c IN :AccountIds
                AND ZVP_Allocation_Date__c >= :lowerBoundaryDateTime
                AND ZVP_Allocation_Date__c <= :upperBoundaryDateTime
            ];

            //Add debit note allocations to credit note lines to list
            for(blng__DebitNoteAllocationCreditNoteLine__c dn : DNACNL){
                id accountId = dn.blng__DebitNote__r.blng__Account__c;
                AllocationWrappersByAccountIdMap.get(accountId).add(new ActivityWrapper(null, null, dn, statementType));
            }
        
                //  if(statementType<>'ClientSummary'){
                getUnallocated(allPaymentsMap.values());
                getUnallocated(allCreditNotesMap.values());
                getUnallocated(allDebitNotesMap.values());
                //   }

            //sort data 
            for(id key : ActivityWrappersByAccountIdMap.keySet()){
              /*  list<ActivityWrapper> awlist = ActivityWrappersByAccountIdMap.get(key);
                list<ActivityWrapper> newawlist = new list<ActivityWrapper>();
                for(ActivityWrapper aw : awlist){
                    if(lowerBoundaryDate < aw.PostingDate) {
                        newawlist.add(aw);
                    }
                }
                ActivityWrappersByAccountIdMap.put(key, newawlist);
                */
                system.debug('ActivityWrappersByAccountIdMap accountid ' + key);
                if(ActivityWrappersByAccountIdMap.get(key).size() > 0)  BubbleSortAllocationsData(ActivityWrappersByAccountIdMap.get(key));
            }


            for(id key : AllocationWrappersByAccountIdMap.keySet()){
              /*  list<ActivityWrapper> awlist = AllocationWrappersByAccountIdMap.get(key);
                list<ActivityWrapper> newawlist = new list<ActivityWrapper>();
                for(ActivityWrapper aw : awlist){
                    if(lowerBoundaryDate < aw.PostingDate) {
                        newawlist.add(aw);
                    }
                }
                AllocationWrappersByAccountIdMap.put(key, newawlist);
                */
                system.debug('AllocationWrappersByAccountIdMap accountid ' + key);
                if(AllocationWrappersByAccountIdMap.get(key).size() > 0)  BubbleSortAllocationsData(AllocationWrappersByAccountIdMap.get(key));
            }

////////////// Client Summary or Detailed //////////////////     
        } else{
         
            // Invoices
            // Omit "Non-Billable" Invoices that were zero dollar and auto-posted without being sent to the client
            system.debug('dateSource: ' + dateSource);
            system.debug('lowerboundarydate: ' + lowerBoundaryDate);
            system.debug('upperBoundaryDate: ' + upperBoundaryDate);
            List<blng__Invoice__c> invoicesMapTemp = new List<blng__Invoice__c>();
            if(dateSource=='EarliestServiceDate'){ 
                system.debug('hit ESD invoice');
                invoicesMapTemp = [SELECT Id, Name, blng__Account__c , blng__Balance__c, blng__TotalAmount__c, blng__PaymentStatus__c,
                 blng__InvoiceStatus__c, ZVP_Sent__c, ZVP_Invoice_Posting_Date__c, blng__InvoicePostedDate__c, ZVP_Invoice_Delivery_Method__c, ZVP_Earliest_Order_Product_Service_Date__c
                 FROM blng__Invoice__c
                 WHERE blng__Account__c IN :AccountIds
                 AND blng__InvoiceStatus__c = 'Posted'
                 AND (blng__TotalAmount__c <> 0 OR ZVP_Invoice_Delivery_Method__c <> 'Do Not Send') 
                 AND ZVP_Earliest_Order_Product_Service_Date__c >= :lowerBoundaryDate   
                 AND ZVP_Earliest_Order_Product_Service_Date__c <= :upperBoundaryDate
                 ORDER BY blng__Account__c, blng__InvoicePostedDate__c];
            } else{
                invoicesMapTemp = [SELECT Id, Name, blng__Account__c , blng__Balance__c, blng__TotalAmount__c, blng__PaymentStatus__c,
                 blng__InvoiceStatus__c, ZVP_Sent__c, ZVP_Invoice_Posting_Date__c, blng__InvoicePostedDate__c, ZVP_Invoice_Delivery_Method__c, ZVP_Earliest_Order_Product_Service_Date__c
                 FROM blng__Invoice__c
                 WHERE blng__Account__c IN :AccountIds
                 AND blng__InvoiceStatus__c = 'Posted'
                 AND (blng__TotalAmount__c <> 0 OR ZVP_Invoice_Delivery_Method__c <> 'Do Not Send') 
                 AND blng__InvoiceDate__c >= :lowerBoundaryDate   
                 AND blng__InvoiceDate__c <= :upperBoundaryDate
                 ORDER BY blng__Account__c, blng__InvoicePostedDate__c];
            }
            
            system.debug('invoicemap size: ' + invoicesMapTemp.size());
		    //If client summary, exclude paid invoices
            for(blng__Invoice__c inv : invoicesMapTemp){
                if(statementType == 'ClientDetailed'){ 
                    invoicesMap.put(inv.id, inv);
                } else if(inv.blng__Balance__c <> 0){ 
                    invoicesMap.put(inv.id, inv);
                }
            }           
            set<Id> invIds = invoicesMap.keySet();
            system.debug('invIds size: ' + invIds.size());
                     
            Map<String, List<ActivityWrapper>> paymentAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
            Map<String, List<ActivityWrapper>> creditAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
            Map<String, List<ActivityWrapper>> debitAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
            //client detailed (all allocations and unallocations for payment, CN, DN)
            if(statementType == 'ClientDetailed'){
                
                for(Account a : Accounts){
                    if(AllocationWrappersByAccountIdMap.get(a.Id).size() > 0)  DisplayNonInvAllocationsByAccountIdMap.put(a.Id, true);
                }

                //Payments - get all as used for allocation info and unallocated
                Map<Id, blng__Payment__c> clientPaymentsMap = new Map<Id, blng__Payment__c>([
                    SELECT Id, Name, blng__PaymentDate__c, blng__PaymentType__c, blng__CardType__c, blng__BankAccountType__c, blng__CheckNumber__c,
                            blng__Account__c, blng__Balance__c, CreatedDate, blng__Amount__c, blng__ImpactAmount__c, blng__Status__c
                    FROM blng__Payment__c
                    WHERE blng__Account__c IN :AccountIds
                    AND blng__Status__c = 'Posted'
                /*    AND blng__Balance__c > 0
                    AND blng__PaymentDate__c >= :lowerBoundaryDate
                    AND blng__PaymentDate__c <= :upperBoundaryDate 
                    */
                    ]);

                //Credits - get all as used for allocation info and unallocated
                Map<Id, blng__CreditNote__c> clientCreditNotesMap = new Map<Id, blng__CreditNote__c>([
                    SELECT Id, Name, blng__CreditNoteDate__c, ZVP_Credit_Adjustment_Type__c, blng__Account__c, 
                    blng__Balance__c, CreatedDate, blng__ImpactAmount__c, blng__Status__c, blng__TotalAmount__c
                    FROM blng__CreditNote__c
                    WHERE blng__Account__c IN :AccountIds
                    AND blng__Status__c = 'Posted' 
                   /* AND blng__Balance__c > 0
                    AND blng__CreditNoteDate__c >= :lowerBoundaryDate
                    AND blng__CreditNoteDate__c <= :upperBoundaryDate
                    */
                    ]);

                //Debits - get all as used for allocation info and unallocated
                Map<Id, blng__DebitNote__c> clientDebitNotesMap = new Map<Id, blng__DebitNote__c>([
                    SELECT Id, Name, blng__DebitNoteDate__c, ZVP_Debit_Adjustment_Type__c, blng__Account__c, 
                    blng__Balance__c, CreatedDate, blng__Status__c, blng__ImpactAmount__c, blng__TotalAmount__c, blng__TotalAvailableForAllocation__c,ZVP_Actionable_Balance__c
                    FROM blng__DebitNote__c
                    WHERE blng__Account__c IN :AccountIds
                    AND blng__Status__c = 'Posted' 
                /*    AND blng__TotalAvailableForAllocation__c > 0
                    AND blng__DebitNoteDate__c >= :lowerBoundaryDate
                    AND blng__DebitNoteDate__c <= :upperBoundaryDate
                    */
                    ]);

                // Payment Allocations
                paymentAllocationsToInvoiceIdMap = getPaymentAllocationsToInvoiceIdMap(invoicesMap.keySet(), clientPaymentsMap);
                // Credit Note Allocations
                creditAllocationsToInvoiceIdMap = getCreditAllocationsToInvoiceIdMap(invoicesMap.keySet(), clientCreditNotesMap);
                // Debit Note Allocations
                debitAllocationsToInvoiceIdMap = getDebitAllocationsToInvoiceIdMap(invoicesMap.keySet(), clientDebitNotesMap);
            }           
            
            // Map Invoices by Account Id
            for(blng__Invoice__c invoice : InvoicesMap.values()){
                system.debug('invoice Name: ' + invoice.Name );
                // Get all allocations related to this invoice
                List<ActivityWrapper> allocs = new List<ActivityWrapper>();
                List<ActivityWrapper> paymentAllocs = paymentAllocationsToInvoiceIdMap.get(invoice.Id); 
                List<ActivityWrapper> creditAllocs = creditAllocationsToInvoiceIdMap.get(invoice.Id);
                List<ActivityWrapper> debitAllocs = debitAllocationsToInvoiceIdMap.get(invoice.Id);
                if(paymentAllocs != null) allocs.addAll(paymentAllocs);
                if(creditAllocs != null) allocs.addAll(creditAllocs);
                if(debitAllocs != null) allocs.addAll(debitAllocs);
                InvoiceWrapper invoiceWrapper = new InvoiceWrapper(invoice, allocs);

                // add the invoice wrapper to the display list
                InvoiceWrappersByAccountIdMap.get(invoice.blng__Account__c).add(invoiceWrapper);

                /*
                // update the ending balance
                Decimal endBalance = EndingBalancesByAccountIdMap.remove(invoice.blng__Account__c);
                endBalance += invoice.blng__Balance__c; 
                EndingBalancesByAccountIdMap.put(invoice.blng__Account__c, endBalance);

                // if invoice doesn't any activity in the specified Activity Range
                if(invoiceWrapper.MostRecentActivityDate < lowerBoundaryDate){
                    // update the previous balance
                    Decimal prevBalance = PreviousBalancesByAccountIdMap.remove(invoice.blng__Account__c);
                    prevBalance += invoice.blng__Balance__c;
                    PreviousBalancesByAccountIdMap.put(invoice.blng__Account__c, prevBalance);
                }else{
                    // add the invoice wrapper to the display list
                    InvoiceWrappersByAccountIdMap.get(invoice.blng__Account__c).add(invoiceWrapper);
                }
                    */
            }
        }
        
    }    
         
    private Map<String, List<ActivityWrapper>> getPaymentAllocationsToInvoiceIdMap(Set<Id> invoiceIds, Map<Id, blng__Payment__c> allPaymentsMap) {
        Map<String, List<ActivityWrapper>> paymentAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
                 
        List<AggregateResult> paymentResults = [
            SELECT blng__InvoiceLine__r.blng__Invoice__c, blng__Payment__c, SUM(blng__Amount__c) NetAmount
            FROM blng__PaymentAllocationInvoiceLine__c
            WHERE blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
            AND blng__Type__c = 'Allocation' 
            AND blng__Unallocated__c = false 
            GROUP BY blng__InvoiceLine__r.blng__Invoice__c, blng__Payment__c
            HAVING SUM(blng__Amount__c) != 0
            ORDER BY blng__InvoiceLine__r.blng__Invoice__c
        ];

        Set<String> paymentIds = new Set<String>();
        for (AggregateResult ar : paymentResults) {
            paymentIds.add((String) ar.get('blng__Payment__c'));
        }

        
        for (AggregateResult ar : paymentResults) {
            Id invoiceId = (Id) ar.get('blng__Invoice__c');
            List<ActivityWrapper> allocations = paymentAllocationsToInvoiceIdMap.remove(invoiceId);
            if (allocations == null) {
                allocations = new List<ActivityWrapper>();
            }
 
            allocations.add(new ActivityWrapper((Decimal) ar.get('NetAmount'), invoiceId, allPaymentsMap.get((String) ar.get('blng__Payment__c')), statementType));
            paymentAllocationsToInvoiceIdMap.put(invoiceId, allocations);
        }
        
        return paymentAllocationsToInvoiceIdMap;
    }

    private Map<String, List<ActivityWrapper>> getCreditAllocationsToInvoiceIdMap(Set<Id> invoiceIds, Map<Id, blng__CreditNote__c> allCreditNotesMap) {
        List<AggregateResult> creditResults = [
                SELECT blng__InvoiceLine__r.blng__Invoice__c, blng__CreditNoteLine__r.blng__CreditNote__c, SUM(blng__Amount__c) NetAmount
                FROM blng__CreditNoteAllocation__c
                WHERE blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
                AND blng__Type__c = 'Allocation' 
                AND blng__Unallocated__c = false 
                GROUP BY blng__InvoiceLine__r.blng__Invoice__c, blng__CreditNoteLine__r.blng__CreditNote__c
                HAVING SUM(blng__Amount__c) != 0
                ORDER BY blng__InvoiceLine__r.blng__Invoice__c
        ];

        Set<String> creditNoteIds = new Set<String>();
        for (AggregateResult ar : creditResults) {
            creditNoteIds.add((String) ar.get('blng__CreditNote__c'));
        }

        Map<String, List<ActivityWrapper>> creditAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
        for (AggregateResult ar : creditResults) {
            Id invoiceId = (Id) ar.get('blng__Invoice__c');
            List<ActivityWrapper> allocations = creditAllocationsToInvoiceIdMap.remove(invoiceId);
            if (allocations == null) {
                allocations = new List<ActivityWrapper>();
            }

            allocations.add(new ActivityWrapper((Decimal) ar.get('NetAmount'), invoiceId, allCreditNotesMap.get((String) ar.get('blng__CreditNote__c')), statementType));
            creditAllocationsToInvoiceIdMap.put(invoiceId, allocations);
        }
        return creditAllocationsToInvoiceIdMap;
    }

    private Map<String, List<ActivityWrapper>> getDebitAllocationsToInvoiceIdMap(Set<Id> invoiceIds, Map<Id, blng__DebitNote__c> allDebitNotesMap) {
        List<AggregateResult> debitResults = [
                SELECT blng__InvoiceLine__r.blng__Invoice__c, blng__DebitNoteLine__r.blng__DebitNote__c, SUM(blng__Amount__c) NetAmount
                FROM blng__DebitNoteAllocation__c
                WHERE blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
                AND blng__Type__c = 'Allocation' 
                AND blng__Unallocated__c = false 
                GROUP BY blng__InvoiceLine__r.blng__Invoice__c, blng__DebitNoteLine__r.blng__DebitNote__c
                HAVING SUM(blng__Amount__c) != 0
                ORDER BY blng__InvoiceLine__r.blng__Invoice__c
        ];

        Set<String> debitNoteIds = new Set<String>();
        for (AggregateResult ar : debitResults) {
            debitNoteIds.add((String) ar.get('blng__DebitNote__c'));
        }

        Map<String, List<ActivityWrapper>> debitAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
        for (AggregateResult ar : debitResults) {
            Id invoiceId = (Id) ar.get('blng__Invoice__c');
            List<ActivityWrapper> allocations = debitAllocationsToInvoiceIdMap.remove(invoiceId);
            if (allocations == null) {
                allocations = new List<ActivityWrapper>();
            }

            allocations.add(new ActivityWrapper((Decimal) ar.get('NetAmount'), invoiceId, allDebitNotesMap.get((String) ar.get('blng__DebitNote__c')), statementType));
            debitAllocationsToInvoiceIdMap.put(invoiceId, allocations);
        }
        return debitAllocationsToInvoiceIdMap;
    }

    /*
    private Map<String, List<ActivityWrapper>> getDetailedPaymentAllocationsToInvoiceIdMap(List<blng__PaymentAllocationInvoiceLine__c> PAIL) {
        Map<String, List<ActivityWrapper>> paymentAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
                        
        for (blng__PaymentAllocationInvoiceLine__c p : PAIL) {
            Id invoiceId = p.blng__InvoiceLine__r.blng__Invoice__c;
            List<ActivityWrapper> allocations = paymentAllocationsToInvoiceIdMap.remove(invoiceId);
            if (allocations == null) {
                allocations = new List<ActivityWrapper>();
            }
 			
            //if client detailed, then exclude voided payment and refund allocations 241.24
           	if(statementType=='ClientDetailed' && p.blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__c==NULL && 
                   (p.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Type__c=='Void' || p.blng__Payment__c <> p.blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__c)){
                continue;
            }
             
            allocations.add(new ActivityWrapper(null, null, p, statementType));
            paymentAllocationsToInvoiceIdMap.put(invoiceId, allocations);
            
        }
        
        return paymentAllocationsToInvoiceIdMap;
    }
*/
/*
    private Map<String, List<ActivityWrapper>> getDetailedCreditAllocationsToInvoiceIdMap(List<blng__CreditNoteAllocation__c> CNA) {

        Map<String, List<ActivityWrapper>> creditAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
        for (blng__CreditNoteAllocation__c c : CNA) {
            Id invoiceId = c.blng__InvoiceLine__r.blng__Invoice__c;
            List<ActivityWrapper> allocations = creditAllocationsToInvoiceIdMap.remove(invoiceId);
            if (allocations == null) {
                allocations = new List<ActivityWrapper>();
            }

            allocations.add(new ActivityWrapper(null, null, c, statementType));
            creditAllocationsToInvoiceIdMap.put(invoiceId, allocations);
        }
        return creditAllocationsToInvoiceIdMap;
    }
*/
/*
    private Map<String, List<ActivityWrapper>> getDetailedDebitAllocationsToInvoiceIdMap(List<blng__DebitNoteAllocation__c> DNA) {
        Map<String, List<ActivityWrapper>> debitAllocationsToInvoiceIdMap = new Map<String, List<ActivityWrapper>>();
        for (blng__DebitNoteAllocation__c d : DNA) {
            Id invoiceId = d.blng__InvoiceLine__r.blng__Invoice__c;
            List<ActivityWrapper> allocations = debitAllocationsToInvoiceIdMap.remove(invoiceId);
            if (allocations == null) {
                allocations = new List<ActivityWrapper>();
            }

            allocations.add(new ActivityWrapper(null, null, d, statementType));
            debitAllocationsToInvoiceIdMap.put(invoiceId, allocations);
        }
        return debitAllocationsToInvoiceIdMap;
    }
*/
    //for client detailed only show if end date is null or >= today
    private void getUnallocated(List<SObject> records){
        for(SObject record : records){
            string objectType = record.getSObjectType().getDescribe().getName();
            if(objectType == 'blng__DebitNote__c'){
                if(record.get('blng__TotalAvailableForAllocation__c') != 0){
                    UnallocatedWrappersByAccountIdMap.get( (Id)record.get('blng__Account__c')).add(new ActivityWrapper(0, null, record, statementType));
                    DisplayUnallocatedByAccountIdMap.put( (Id)record.get('blng__Account__c'), true);
                }
            }
            else if(record.get('blng__Balance__c') != 0){
                UnallocatedWrappersByAccountIdMap.get( (Id)record.get('blng__Account__c')).add(new ActivityWrapper(0, null, record, statementType));
                DisplayUnallocatedByAccountIdMap.put( (Id)record.get('blng__Account__c'), true);
            }
        }
    }

    public class InvoiceWrapper {
        public blng__Invoice__c Invoice {get;set;}
        public String EarliestServiceDateDisplay;
        public List<ActivityWrapper> Allocations {get;set;}
        public String Description {get;set;}
        public Date PostingDate;
        public String PostingDateDisplay{
            get {
                return PostingDate != null ? PostingDate.format() : null;
            }
        }
        public Date MostRecentActivityDate {
            get{
                Date mostRecent = null;
                for (ActivityWrapper aw : Allocations){
                    if(aw.PostingDate > mostRecent) mostRecent = aw.PostingDate;
                }
                return PostingDate > mostRecent ? mostRecent : PostingDate;
            }
        }


        public InvoiceWrapper(blng__Invoice__c inv, List<ActivityWrapper> allocs){
            Invoice = inv;
            PostingDate = Invoice.blng__InvoicePostedDate__c;
            Allocations = allocs;
            If(Invoice.ZVP_Earliest_Order_Product_Service_Date__c <> null){
                        EarliestServiceDateDisplay = Invoice.ZVP_Earliest_Order_Product_Service_Date__c.format();
                        Description = 'ESD ' + EarliestServiceDateDisplay;
                    }
            BubbleSortAllocations(Allocations);
        }

        private void BubbleSortAllocations(List<ActivityWrapper> allocs) {
            Integer n = allocs.size();
            for (Integer i = 0; i < n - 1; i++) {
                Boolean swapped = false;
                for (Integer j = 0; j < n - i - 1; j++) {
                    if (! (allocs[j].PostingDateTime < allocs[j+1].PostingDateTime) ) {
                        BubbleSwap(allocs, j); swapped = true;
                    }
                }
                if(!swapped) break;
            }
        }

        private void BubbleSwap(List<ActivityWrapper> allocs, Integer j) {
            // swap arr[j+1] and arr[i]
            ActivityWrapper temp = allocs[j]; allocs[j] = allocs[j + 1]; allocs[j + 1] = temp;
        }


    }

    public class ActivityWrapper {
        public blng__Payment__c Payment;
        public blng__DebitNote__c DebitNote;
        public blng__CreditNote__c CreditNote;
        public blng__PaymentAllocationInvoiceLine__c PAIL;
        public blng__PaymentAllocationDebitNoteLine__c PADNL;
        public blng__DebitNoteAllocation__c DNA;
        public blng__DebitNoteAllocationCreditNoteLine__c DNACNL; 
        public blng__CreditNoteAllocation__c CNA;
        public blng__Invoice__c Inv;
        public blng__Refund__c Refund;


        public String Description {get;set;}
        public String Name {get;set;}
        public Decimal NetAmount {get;set;}
        public Date PostingDate;
        public String PostingDateDisplay {get;set;}
        public String EarliestServiceDateDisplay;
        public Id RelatedInvoiceId {get;set;}
        public Decimal Balance {get;set;}
        public String Status {get;set;}
        public DateTime PostingDateTime {get;set;}
        public String paymentName;

        public ActivityWrapper(Decimal aggregateAmount, Id invoiceId, SObject alloc, String statementType){
            
            NetAmount = aggregateAmount;
            RelatedInvoiceId = invoiceId;

            switch on alloc.getSObjectType().getDescribe().getName() {
                when 'blng__Payment__c'{
                    Payment = (blng__Payment__c) alloc;
                    If(NetAmount == null){
                        NetAmount = Payment.blng__Amount__c;
                    } 
                    Balance = Payment.blng__Balance__c;
                    PostingDate = Payment.blng__PaymentDate__c;
                    PostingDateTime = Payment.CreatedDate;

                    PostingDateDisplay = PostingDate.format();
                    Name = Payment.Name;
                    Status = Payment.blng__Status__c;

                    switch on Payment.blng__PaymentType__c{
                        when 'Credit Card'{
                            Description = Payment.blng__CardType__c;
                        }
                        when 'Check (Paper)'{
                            Description = 'Check ' + Payment.blng__CheckNumber__c;
                        }
                        when 'Check'{
                            Description = 'ACH';
                        }
                        when else{
                            Description = Payment.blng__PaymentType__c;
                        }
                    }
                }
                when 'blng__CreditNote__c'{
                    CreditNote = (blng__CreditNote__c) alloc;
                    If(NetAmount == null){
                        NetAmount = CreditNote.blng__TotalAmount__c;
                    } 
                    Balance = CreditNote.blng__Balance__c;
                    PostingDateTime = CreditNote.CreatedDate; 
                    PostingDate = CreditNote.blng__CreditNoteDate__c;
                    PostingDateDisplay = PostingDate.format();
                    Name = CreditNote.Name;
                    Description = CreditNote.ZVP_Credit_Adjustment_Type__c;
                    Status = CreditNote.blng__Status__c;
                }
                when 'blng__DebitNote__c'{
                    DebitNote = (blng__DebitNote__c) alloc;
                    If(NetAmount == null){
                        NetAmount = DebitNote.blng__TotalAmount__c;
                    } 
                    Balance = DebitNote.ZVP_Actionable_Balance__c;//blng__TotalAvailableForAllocation__c
                    PostingDateTime = DebitNote.CreatedDate; 
                    PostingDate = DebitNote.blng__DebitNoteDate__c;
                    PostingDateDisplay = PostingDate.format();
                    Name = DebitNote.Name;
                    Description = DebitNote.ZVP_Debit_Adjustment_Type__c;
                    Status = DebitNote.blng__Status__c;
                }
                when 'blng__PaymentAllocationInvoiceLine__c'{
                     
                    PAIL = (blng__PaymentAllocationInvoiceLine__c) alloc;
                    PostingDateTime = PAIL.ZVP_Allocation_Date__c;
                    PostingDate =  date.newinstance(PostingDateTime.year(), PostingDateTime.month(), PostingDateTime.day());
                    PostingDateDisplay = PostingDate.format();
                    Status = PAIL.blng__Type__c;
                    NetAmount = PAIL.ZVP_Effective_Amount__c;
                    If(statementType=='ClientDetailed'){
                        Name = PAIL.blng__Payment__r.Name;
                        switch on PAIL.blng__Payment__r.blng__PaymentType__c{
                            when 'Credit Card'{
                                Description = PAIL.blng__Payment__r.blng__CardType__c + ' ' + PAIL.blng__Type__c;
                            }
                            when 'Check (Paper)'{
                                Description = 'Check ' + PAIL.blng__Payment__r.blng__CheckNumber__c + ' ' + PAIL.blng__Type__c;
                            }
                            when 'Check'{
                                Description = 'ACH' + ' ' + PAIL.blng__Type__c;
                            }
                            when else{
                                Description = PAIL.blng__Payment__r.blng__PaymentType__c + ' ' + PAIL.blng__Type__c;
                            }
                        }
                    } else{
                        Name = PAIL.Name;
                        IF(PAIL.blng__Type__c == 'Allocation'){
                            Description = PAIL.blng__Payment__r.Name + ' allocated to ' + PAIL.blng__InvoiceLine__r.blng__Invoice__r.Name;
                        } ELSE{
                            Description = PAIL.blng__Payment__r.Name + ' unallocated from ' + PAIL.blng__InvoiceLine__r.blng__Invoice__r.Name;
                        }
                    }
                    
                } 
                when 'blng__PaymentAllocationDebitNoteLine__c'{
                    PADNL = (blng__PaymentAllocationDebitNoteLine__c) alloc;
                    PostingDateTime = PADNL.ZVP_Allocation_Date__c;
                    PostingDate =  date.newinstance(PostingDateTime.year(), PostingDateTime.month(), PostingDateTime.day());
                    PostingDateDisplay = PostingDate.format(); NetAmount = PADNL.ZVP_Effective_Amount__c; Status = PADNL.blng__Type__c;
                    if(statementType=='ClientDetailed'){
                        Name = PADNL.blng__Payment__r.Name;
                        IF(PADNL.blng__Type__c == 'Allocation'){
                            Description = 'Allocated to ' + PADNL.blng__DebitNoteLine__r.blng__DebitNote__r.Name;
                        } ELSE{
                            Description = 'Unallocated from ' + PADNL.blng__DebitNoteLine__r.blng__DebitNote__r.Name;
                        }
                    } else{
                        Name = PADNL.Name;
                        IF(PADNL.blng__Type__c == 'Allocation'){
                            Description = PADNL.blng__Payment__r.Name + ' allocated to ' + PADNL.blng__DebitNoteLine__r.blng__DebitNote__r.Name;
                        } ELSE{
                            Description = PADNL.blng__Payment__r.Name + ' unallocated from ' + PADNL.blng__DebitNoteLine__r.blng__DebitNote__r.Name;
                        }
                    }
                      
                }
                when 'blng__CreditNoteAllocation__c'{
                    CNA = (blng__CreditNoteAllocation__c) alloc;
                    PostingDateTime = CNA.ZVP_Allocation_Date__c;
                    PostingDate =  date.newinstance(PostingDateTime.year(), PostingDateTime.month(), PostingDateTime.day());
                    PostingDateDisplay = PostingDate.format();
                    Status = CNA.blng__Type__c;
                    NetAmount = CNA.ZVP_Effective_Amount__c;
                    If(statementType=='ClientDetailed'){  Name = CNA.blng__CreditNoteLine__r.blng__CreditNote__r.Name;  Description = 'Credit Note ' + CNA.blng__Type__c;
                    } else{
                        Name = CNA.Name;
                        IF(CNA.blng__Type__c == 'Allocation'){
                            Description = CNA.blng__CreditNoteLine__r.blng__CreditNote__r.Name + ' allocated to ' + CNA.blng__InvoiceLine__r.blng__Invoice__r.Name;
                        } ELSE{
                            Description = CNA.blng__CreditNoteLine__r.blng__CreditNote__r.Name + ' unallocated from ' + CNA.blng__InvoiceLine__r.blng__Invoice__r.Name;
                        }
                    }
                }
                when 'blng__DebitNoteAllocation__c'{
                    DNA = (blng__DebitNoteAllocation__c) alloc;
                    PostingDateTime = DNA.ZVP_Allocation_Date__c;
                    PostingDate =  date.newinstance(PostingDateTime.year(), PostingDateTime.month(), PostingDateTime.day());
                    PostingDateDisplay = PostingDate.format();
                    Status = DNA.blng__Type__c; NetAmount = DNA.ZVP_Effective_Amount__c;
                    If(statementType=='ClientDetailed'){
                        Name = DNA.blng__DebitNote__r.Name; Description = 'Debit Note ' + DNA.blng__Type__c;
                    } else{
                        Name = DNA.Name;
                        IF(DNA.blng__Type__c == 'Allocation'){
                            Description = DNA.blng__DebitNote__r.Name + ' allocated to ' + DNA.blng__InvoiceLine__r.blng__Invoice__r.Name;
                        } ELSE{
                            Description = DNA.blng__DebitNote__r.Name + ' unallocated from ' + DNA.blng__InvoiceLine__r.blng__Invoice__r.Name;
                        }
                    }   
                    
                }
                when 'blng__DebitNoteAllocationCreditNoteLine__c'{
                    DNACNL = (blng__DebitNoteAllocationCreditNoteLine__c) alloc;
                    PostingDateTime = DNACNL.ZVP_Allocation_Date__c;
                    PostingDate =  date.newinstance(PostingDateTime.year(), PostingDateTime.month(), PostingDateTime.day());
                    PostingDateDisplay = PostingDate.format(); NetAmount = DNACNL.ZVP_Effective_Amount__c; Status = DNACNL.blng__Type__c;
                    If(statementType=='ClientDetailed'){
                        Name = DNACNL.blng__DebitNote__r.Name;
                        IF(DNACNL.blng__Type__c == 'Allocation'){
                            Description = 'Allocated to ' + DNACNL.blng__CreditNoteLine__r.blng__CreditNote__r.Name;
                        } ELSE{
                            Description = 'Unallocated from ' + DNACNL.blng__CreditNoteLine__r.blng__CreditNote__r.Name;
                        }
                    } else{
                        Name = DNACNL.Name;
                        IF(DNACNL.blng__Type__c == 'Allocation'){
                            Description = DNACNL.blng__DebitNote__r.Name + ' allocated to ' + DNACNL.blng__CreditNoteLine__r.blng__CreditNote__r.Name;
                        } ELSE{
                            Description = DNACNL.blng__DebitNote__r.Name + ' unallocated from ' + DNACNL.blng__CreditNoteLine__r.blng__CreditNote__r.Name;
                        }
                    }


                }
                when 'blng__Invoice__c'{
                    Inv = (blng__Invoice__c) alloc;
                    If(Inv.ZVP_Invoice_Posting_Date__c == null) {
                        PostingDateTime = Inv.CreatedDate;
                    }else{
                        PostingDateTime = Inv.ZVP_Invoice_Posting_Date__c;
                    }
                    PostingDate =  date.newinstance(PostingDateTime.year(), PostingDateTime.month(), PostingDateTime.day());
                    PostingDateDisplay = PostingDate.format();
                    Name = Inv.Name;
                    system.debug('inv name: ' + Inv.Name);
                    Status = Inv.blng__InvoiceStatus__c;
                    NetAmount = Inv.blng__TotalAmount__c;
                    Balance = Inv.blng__Balance__c;
                    If(Inv.ZVP_Earliest_Order_Product_Service_Date__c <> null){
                        EarliestServiceDateDisplay = Inv.ZVP_Earliest_Order_Product_Service_Date__c.format();
                        Description = 'ESD ' + EarliestServiceDateDisplay;
                    }

                }
                when 'blng__Refund__c'{
                    Refund = (blng__Refund__c) alloc; PostingDateTime = Refund.CreatedDate;
                    PostingDate =  date.newinstance(PostingDateTime.year(), PostingDateTime.month(), PostingDateTime.day());
                    PostingDateDisplay = PostingDate.format(); Name = Refund.Name; Status = 'Posted'; NetAmount = Refund.blng__Amount__c; Balance = 0;
                  /*  IF(Refund.ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__r.ZVP_Salesforce_Billing_Payment__r.Name <> null){
                        paymentName = Refund.ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__r.ZVP_Salesforce_Billing_Payment__r.Name;    
                    } ELSE {
                        paymentName = Refund.ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__r.Name;  
                    } */
                    Description = Refund.ZVP_Refund_Type__c + ' (' + Refund.ZVP_Refunded_Payment__r.Name + ')';
                }     
            }
        }
    }


        public void BubbleSortAllocationsData(List<ActivityWrapper> allocs) {
            Integer n = allocs.size();
            for (Integer i = 0; i < n - 1; i++) {
                Boolean swapped = false;
                for (Integer j = 0; j < n - i - 1; j++) {
                    if (! (allocs[j].PostingDateTime < allocs[j+1].PostingDateTime) ) {
                        BubbleSwapData(allocs, j);
                        swapped = true;
                    }
                }
                if(!swapped) break;
            }
        }

        public void BubbleSwapData(List<ActivityWrapper> allocs, Integer j) {
            // swap arr[j+1] and arr[i]
            ActivityWrapper temp = allocs[j];
            allocs[j] = allocs[j + 1];
            allocs[j + 1] = temp;
        }

    
}