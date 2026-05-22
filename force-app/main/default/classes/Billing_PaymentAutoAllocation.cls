/**
 * Created by austinturner on 9/12/18.
 *
 * Abstract class to hold very generic logic for creating allocations for invoices
 * This class can be used to create allocation from existing payments on an account when an invoice is posted
 * or to auto-apply new payments to existing invoices
 *
 * TODO:
 * implement debit notes
 *
 * TODO: ideas
 * Add virtual methods
 *   Could include methods to include methods to set fields certain ways, or skip in certain conditions, or add notes to an invoice or other object as it is processed
 */

public abstract class Billing_PaymentAutoAllocation {

    public static Boolean DEBUG = true;

    public class InvalidSObjectTypeException extends Exception {}
    public class NoMatchingRecordException extends Exception {}

    public enum AllocationType { PAYMENT, CREDIT_NOTE, DEBIT_NOTE, INVOICE }

    /**
     * Set when applyAvailableTransactionsToPostedInvoice() is called
     */
    public List<AccountAllocation> accountAllocations;


    /**
     * TODO: specify fields that are required in query
     * ** CALLED IN ** applyPaymentsToOpenTransactions()
     *
     * This method will be called where the caller must implement a query to obtain a list of invoices
     * If payments should not auto-apply to invoices, return null from this method
     *
     * Payments will be applied in the same order as the records are provided
     *
     * @param accountIds
     *
     * @return  Invoices grouped by accountId
     */
    abstract Map<String, List<blng__Invoice__c>> queryInvoicesToApplyPayments(Set<String> accountIds);

    /**
     * TODO: specify fields that are required in query
     * ** CALLED IN ** applyPaymentsToOpenTransactions()
     *
     * This method will be called where the caller must implement a query to obtain a list of debit notes
     * If payments should not auto-apply to debit notes, return null from this method
     *
     * Payments will be applied in the same order as the records are provided
     *
     * @param accountIds
     *
     * @return
     */
    abstract Map<String, List<blng__DebitNote__c>> queryDebitNotesToApplyPayments(Set<String> accountIds);

    /**
     * TODO: specify fields that are required in query
     * ** CALLED IN ** applyAvailableTransactionsToPostedInvoice()
     *
     * This method must be implemented and can include payments, credit notes, and debit notes as subqueries
     * Any of the available subqueries will be used in the auto-allocations.
     *
     * @param accountIds
     *
     * @return Accounts by Id with subquery of financial transactions
     */
    abstract Map<Id, Account> queryPaymentsCreditNotesForInvoices(Set<String> accountIds);

    /**
     * ** CALLED IN ** applyPaymentsToOpenInvoices()
     * ** CALLED IN ** applyAvailableTransactionsToPostedInvoice()
     *
     * This method must be implemented and the caller must create allocation records and add them to Billing_PaymentAutoAllocation.Allocations
     * This allows the caller to control header or line level allocation
     *
     * @param allocationWrappers
     * @param invLineBalMap
     * @param invLineBalWoDebitsMap
     * 
     * @return
     */
    abstract Billing_PaymentAutoAllocation.Allocations createAllocationsRecords(List<Billing_PaymentAutoAllocation.AllocationWrapper> allocationWrappers, map<Id, Decimal> invLineBalMap, Map<Id,Decimal> invLineBalWoDebitsMap);


/**
     * ** RELIES ON THE FOLLOWING METHODS TO BE IMPLEMENTED **
     * queryInvoicesToApplyPayments(), queryDebitNotesToApplyPayments() AND createAllocationsRecords()
     *
     * This method will apply a list of payments towards outstanding invoices and debit notes
     * If debit notes are not desired, return null from the abstract method and or do not include debit notes within the allocationOrder
     *
     * Caller should have payments, invoices, debit notes sorted in the order that they will be satisfied, as no sorting exists in this logic
     *
     * After this method is called, the class level property accountAllocations will be populated with data
     *
     * It is up to the caller to handle the DML in the returned Allocations object
     *
     * @param paymentsByAccountId
     * @param allocationOrder [Optional - Default = INVOICE, DEBIT_NOTE] Determines the order in which payments are applied. Omit any items that should be ignored
     */
    public Allocations applyPaymentsToOpenTransactions(Map<String, List<blng__Payment__c>> paymentsByAccountId) {
        return applyPaymentsToOpenTransactions(paymentsByAccountId, new Set<AllocationType>{ AllocationType.INVOICE });
    }
    public Allocations applyPaymentsToOpenTransactions(Map<String, List<blng__Payment__c>> paymentsByAccountId, Set<AllocationType> allocationOrder) {
        if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('applyPaymentsToOpenTransactions()'); }
        this.accountAllocations = new List<AccountAllocation>();

        Map<String, List<blng__Invoice__c>> invoicesByAccountId = this.queryInvoicesToApplyPayments(paymentsByAccountId.keySet());
        Map<String, List<blng__DebitNote__c>> debitNotesByAccountId = this.queryDebitNotesToApplyPayments(paymentsByAccountId.keySet());

        List<AllocationWrapper> allocationWrappers = new List<AllocationWrapper>();
        map<Id, Decimal> invLineBalMap = new map<Id, Decimal>();
        map<Id, Decimal> invLineBalWoDebitsMap = new map<Id, Decimal>();

        for(String accountId : invoicesByAccountId.keySet()) {

        }

        for(String accountId : paymentsByAccountId.keySet()) {

            List<blng__Payment__c> payments = paymentsByAccountId.get(accountId);
            List<blng__Invoice__c> invoices = invoicesByAccountId != null && invoicesByAccountId.containsKey(accountId) ? invoicesByAccountId.get(accountId) : new List<blng__Invoice__c>();
            List<blng__DebitNote__c> debitNotes = debitNotesByAccountId != null && debitNotesByAccountId.containsKey(accountId) ? debitNotesByAccountId.get(accountId) : new List<blng__DebitNote__c>();

            //build map of invoices lines with balance so don't overallocate
            for(blng__Invoice__c inv : invoices){
                for(blng__InvoiceLine__c il : inv.blng__InvoiceInvoiceLines__r){
                    invLineBalMap.put(il.Id, il.blng__Balance__c);
                    invLineBalWoDebitsMap.put(il.Id, il.blng__BalancewithoutDebits__c);
                }
            }

            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('~~~~~~~~~~~~~~~~~'); }
            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Processing Account: ' + accountId); }
            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Processing invoices: ' + invoices); }
            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Processing debitNotes: ' + debitNotes); }
            AccountAllocation accountAllocation = new AccountAllocation(accountId, payments, invoices, debitNotes, allocationOrder);

            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('accountAllocation: ' + JSON.serialize(accountAllocation)); }

            accountAllocations.add(accountAllocation);
            allocationWrappers.addAll(accountAllocation.allocations);
        }

        if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('allocationWrappers: ' + JSON.serialize(allocationWrappers)); }
        return createAllocationsRecords(allocationWrappers, invLineBalMap, invLineBalWoDebitsMap);
    }


    /**
     * ** RELIES ON THE FOLLOWING METHODS TO BE IMPLEMENTED **
     * queryPaymentsCreditNotesForInvoices() and createAllocationsRecords()
     *
     * For the provided posted invoices, check the account for and auto-apply available financial transactions
     * Available transactions to auto-apply are:
     * - Payments (default)
     * - Credit Notes
     *
     * This method will call your implementation of queryPaymentsCreditNotesForInvoices() to get accounts and subqueries of financial records
     * This will return a list of AccountAllocations which can be passed to
     *
     * The returned accounts are the basis for applying allocations, the query can filter accounts in order to slip auto-allocation for all invoices belonging to that account
     *
     * Caller should have invoices sorted in the order that they will be satisfied, as no sorting exists in this logic
     *
     * After this method is called, the class level property accountAllocations will be populated with data
     *
     * @param invoicesByAccountId
     * @param allocationOrder [Optional - Default = PAYMENT] This set is the order that allocations will be applied. If an enum is not provided,
     *                        that type will not be auto-applied even if data was included in query
     *
     *
     */
    public Allocations applyAvailableTransactionsToPostedInvoice(Map<String, List<blng__Invoice__c>> invoicesByAccountId) {
        return applyAvailableTransactionsToPostedInvoice(invoicesByAccountId, new Set<AllocationType>{ AllocationType.PAYMENT });
    }
    public Allocations applyAvailableTransactionsToPostedInvoice(Map<String, List<blng__Invoice__c>> invoicesByAccountId, Set<AllocationType> allocationOrder) {
        if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('applyAvailableTransactionsToPostedInvoice()'); }
        // initialize accountAllocations so caller can access data if needed
        this.accountAllocations = new List<AccountAllocation>();
        // Query accounts
        Map<Id, Account> accountsById = this.queryPaymentsCreditNotesForInvoices(invoicesByAccountId.keySet());

        List<AllocationWrapper> allocationWrappers = new List<AllocationWrapper>();
        map<Id, Decimal> invLineBalMap = new map<Id, Decimal>();
        map<Id, Decimal> invLineBalWoDebitsMap = new map<Id, Decimal>();

        for(String accountId : accountsById.keySet()) {
            if(invoicesByAccountId.containsKey(accountId)) {
                Account account = accountsById.get(accountId);
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('~~~~~~~~~~~~~~~~~'); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Processing Account: ' + account); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Processing invoice: ' + invoicesByAccountId.get(accountId)); }
                list<blng__Invoice__c> invoices = invoicesByAccountId.get(accountId);
                AccountAllocation accountAllocation = new AccountAllocation(accountId, invoices, account.blng__Payments__r, account.blng__AccountCreditNotes__r, allocationOrder);
                accountAllocation.account = account;

                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('accountAllocation: ' + accountAllocation); }

                accountAllocations.add(accountAllocation);
                allocationWrappers.addAll(accountAllocation.allocations);

                //build map of invoices lines with balance so don't overallocate
                for(blng__Invoice__c inv : invoices){
                    for(blng__InvoiceLine__c il : inv.blng__InvoiceInvoiceLines__r){
                        invLineBalMap.put(il.Id, il.blng__Balance__c);
                        invLineBalWoDebitsMap.put(il.id, il.blng__BalancewithoutDebits__c);
                    }
                }

            } else {
                // TODO : handle error somehow - we do not have any invoices for this account, this should never happen, but figure out how to handle
                throw new NoMatchingRecordException('One or more Accounts were provided without matching invoices');
            }
        }

        if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('allocationWrappers: ' + allocationWrappers); }
        
        return createAllocationsRecords(allocationWrappers, invLineBalMap, invLineBalWoDebitsMap);
    }


    /**
     *
     * DATA MODELS
     *
     */

    /**
     * AccountInvoiceAllocation
     *
     * This class is used as an entry point to auto-apply existing payments and credit notes to a list of invoices
     */
    public class AccountAllocation {
        public Account Account; // may not be populated
        public Id accountId;
        public List<blng__Invoice__c> invoices; // only used when existing payments are being auto-allocated to new invoices
        public List<blng__Payment__c> payments; // only used when new payments are being auto-allocated to existing invoices
        public List<AllocationWrapper> allocations;
        public List<InvoiceAllocationStaging> invoiceAllocationStagings;
        public List<PaymentAllocationStaging> paymentAllocationStagings;
        // wrappers allow keeping track of running balances across multiple invoices
        public List<FinancialItemWrapper> paymentWrappers; // only used when existing payments are being auto-allocated to new invoices
        public List<FinancialItemWrapper> creditNoteWrappers;
        public List<FinancialItemWrapper> debitNoteWrappers;
        public List<FinancialItemWrapper> invoiceWrappers; // only used when new payments are being auto-allocated to existing invoices
        private Set<AllocationType> allocationOrder;

        /**
         * This method is used to allocate new payments to existing invoice and debit notes
         *
         * @param account
         * @param payments
         * @param invoices
         * @param debitNotes
         */
        public AccountAllocation(Id accountId, List<blng__Payment__c> payments, List<blng__Invoice__c> invoices, List<blng__DebitNote__c> debitNotes, Set<AllocationType> allocationOrder) {

            this.accountId = accountId;
            this.payments = payments;
            this.allocationOrder = allocationOrder;

            if(invoices != null) {
                this.invoiceWrappers = new List<FinancialItemWrapper>();
                for(blng__Invoice__c item : invoices) {
                    invoiceWrappers.add(new FinancialItemWrapper((item)));
                }
            }

            if(debitNotes != null) {
                this.debitNoteWrappers = new List<FinancialItemWrapper>();
                for(blng__DebitNote__c item : debitNotes) {
                    debitNoteWrappers.add(new FinancialItemWrapper((item)));
                }
            }

            this.createAllocationsFromPayments();
        }

        /**
         * This method is used to apply existing financial transactions to new invoices
         *
         * @param account
         * @param invoices
         * @param allocationOrder
         */
        public AccountAllocation(Id accountId, List<blng__Invoice__c> invoices, List<blng__Payment__c> payments, List<blng__CreditNote__c> creditNotes, Set<AllocationType> allocationOrder) {

            this.accountId = accountId;
            this.invoices = invoices;
            this.allocationOrder = allocationOrder;

            if(payments != null && allocationOrder.contains(AllocationType.PAYMENT)) {
                this.paymentWrappers = new List<FinancialItemWrapper>();
                for(blng__Payment__c item : payments) {
                    if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Adding payment wrapper: ' + item); }
                    paymentWrappers.add(new FinancialItemWrapper((item)));
                }
            }
            if(creditNotes != null && allocationOrder.contains(AllocationType.CREDIT_NOTE)) {
                this.creditNoteWrappers = new List<FinancialItemWrapper>();
                for(blng__CreditNote__c item : creditNotes) {
                    if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Adding credit note wrapper: ' + item); }
                    creditNoteWrappers.add(new FinancialItemWrapper((item)));
                }
            }

            this.createAllocationsFromInvoices();
        }

        /**
         * This method will clear and re-create any previous allocations
         */
        public void createAllocationsFromInvoices() {

            invoiceAllocationStagings = new List<InvoiceAllocationStaging>();
            allocations = new List<AllocationWrapper>();

            for(blng__Invoice__c invoice : invoices) {
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Creating allocation staging for invoice: ' + invoice); }
                InvoiceAllocationStaging staging = new InvoiceAllocationStaging(invoice, allocationOrder, paymentWrappers, creditNoteWrappers);
                allocations.addAll(staging.allocations);
                invoiceAllocationStagings.add(staging);
            }
        }

        public void createAllocationsFromPayments() {

            paymentAllocationStagings = new List<PaymentAllocationStaging>();
            allocations = new List<AllocationWrapper>();

            for(blng__Payment__c payment : payments) {
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Creating allocation staging for payment: ' + payment); }
                PaymentAllocationStaging staging = new PaymentAllocationStaging(payment, allocationOrder, invoiceWrappers, debitNoteWrappers);
                allocations.addAll(staging.allocations);
                paymentAllocationStagings.add(staging);
            }
        }
    }

    /**
     * FinancialItemWrapper
     *
     * This class is used to track allocations over multiple invoices
     * It should not be needed externally
     */
    public class FinancialItemWrapper {

        public SObject financialItem;
        public blng__Payment__c payment;
        public blng__Invoice__c invoice;
        public blng__CreditNote__c creditNote;
        public blng__DebitNote__c debitNote;
        public Decimal availableAmount;

        public FinancialItemWrapper(SObject financialItem) {
            this.financialItem = financialItem;
            availableAmount = (Decimal) financialItem.get('blng__balance__c');
            if (financialItem instanceof blng__Payment__c) {
                payment = (blng__Payment__c) financialItem;
            } else if (financialItem instanceof blng__Invoice__c) {
                invoice = (blng__Invoice__c) financialItem;
            } else if (financialItem instanceof blng__CreditNote__c) {
                creditNote = (blng__CreditNote__c) financialItem;
            } else if (financialItem instanceof blng__DebitNote__c) {
                debitNote = (blng__DebitNote__c) financialItem;
            } else {
                throw new InvalidSObjectTypeException('financialItem must be of type blng__Payment__c, blng__Invoice__c, blng__CreditNote__c, or blng__DebitNote__c');
            }
        }
    }

    /**
     * Base class for Payment/Invoice allocation staging objects
     * This class has the logic for handling payment transactions
     */
    public virtual class AllocationStaging {
        public Boolean baseItemFullyConsumed;
        public Decimal baseItemAmountAvailable;
        public List<AllocationWrapper> allocations;
        private Set<AllocationType> allocationOrder;

        protected Decimal calculateAllocationForItem(FinancialItemWrapper item) {
            if(baseItemFullyConsumed) {
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Base Item is fully consumed, breaking loop'); }
                return null; // indicates "do not continue loop"
            }
            if(item.availableAmount > 0) {
                Decimal amountToApply;
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('current item: ' + item); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('item.availableAmount: ' + item.availableAmount); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('baseItemAmountAvailable: ' + baseItemAmountAvailable); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('baseItemFullyConsumed: ' + (baseItemFullyConsumed ? 'true' : 'false')); }

                if(item.availableAmount > baseItemAmountAvailable) {
                    if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('item.availableAmount is > baseItemAmountAvailable: true'); }
                    // Current item will fully consume payment
                    amountToApply = baseItemAmountAvailable;
                    item.availableAmount -= baseItemAmountAvailable;
                    baseItemAmountAvailable = 0;
                    baseItemFullyConsumed = true;
                } else {
                    if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('item.availableAmount is <= baseItemAmountAvailable'); }
                    // Payment will fully pay off item
                    amountToApply = item.availableAmount;
                    baseItemAmountAvailable -= item.availableAmount;
                    item.availableAmount = 0;
                    baseItemFullyConsumed = baseItemAmountAvailable == 0;
                }

                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('amountToApply: ' + amountToApply); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('item.availableAmount: ' + item.availableAmount); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('baseItemAmountAvailable: ' + baseItemAmountAvailable); }
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('baseItemFullyConsumed: ' + (baseItemFullyConsumed ? 'true' : 'false')); }

                return amountToApply;
            } else {
                if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('Financial item does not have any amount available ' + item); }
            }
            return 0;
        }
    }

    /**
     * PaymentAllocationStaging
     *
     * This class is used to figure out which financial transactions should apply to which payments and for which amounts
     * The saved results are stored as List<AllocationWrapper> allocations;
     */
    public class PaymentAllocationStaging extends AllocationStaging {

        public blng__Payment__c payment;

        public PaymentAllocationStaging(
            blng__Payment__c payment,
            Set<AllocationType> allocationOrder,
            List<FinancialItemWrapper> invoiceWrappers,
            List<FinancialItemWrapper> debitNoteWrappers
        ) {
            this.allocations = new List<AllocationWrapper>();
            this.allocationOrder = allocationOrder;
            this.payment = payment;
            this.baseItemAmountAvailable = payment.blng__Balance__c;
            this.baseItemFullyConsumed = baseItemAmountAvailable == 0;

            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('PaymentAllocationStaging(): ' + this); }

            // Create allocations for this invoice if any are available
            createAllocations(invoiceWrappers, debitNoteWrappers);
        }

        /**
         * Create allocation instances until payment is fully paid
         *
         * @param invoiceWrappers
         * @param debitNoteWrappers
         */
        private void createAllocations(List<FinancialItemWrapper> invoiceWrappers, List<FinancialItemWrapper> debitNoteWrappers) {
            //get payment's source consent info if exists.  will be one or the other or none
            Id consentedContract = payment.ZVP_Auto_Allocate_Contract__c;
            Id consentedInvoice = payment.ZVP_Auto_Allocate_Invoice__c; 

            
            system.debug('consented invoice: ' + consentedInvoice);
            system.debug('consented contract: ' + consentedContract);

            for(AllocationType currAllocationType : allocationOrder) {
                List<FinancialItemWrapper> items;
                // For each allocation type, make sure we have data
                if(currAllocationType === AllocationType.INVOICE && invoiceWrappers != null) {
                    items = invoiceWrappers;
                } else if(currAllocationType === AllocationType.DEBIT_NOTE && debitNoteWrappers != null) {
                    items = debitNoteWrappers;
                }

                if(items != null && !baseItemFullyConsumed) {
                    for (FinancialItemWrapper item : items) {

                        if(invoiceWrappers != null){
                    
                            //skip wrapper if payment from a consent for a specific invoice
                            system.debug('recipient invoice: ' + item.invoice.Id);
                            if(consentedInvoice <> null){
                                if(consentedInvoice <> item.invoice.Id) continue;
                            }

                            //check if consented contract. Assume same contract in lines. If mixed, then manual allocate.
                            list<blng__InvoiceLine__c> invLines = item.invoice.blng__InvoiceInvoiceLines__r;
                            if(consentedContract <> null){
                                if(consentedContract <> invLines[0].blng__OrderProduct__r.Order.ZVP_Contract__c) continue;
                            }

                          
                        }

                        Decimal amountToApply = calculateAllocationForItem(item);
                        if(amountToApply == null) {
                            break;
                        } else {
                            if(amountToApply > 0) {
                                allocations.add(new AllocationWrapper(item.financialItem, amountToApply, payment));
                            }
                        }
                    }
                }
            }
        }
    }


    /**
     * InvoiceAllocationStaging
     *
     * This class is used to figure out which financial transactions should apply to which invoices and for which amounts
     * The saved results are stored as List<AllocationWrapper> allocations;
     */
    public class InvoiceAllocationStaging extends AllocationStaging {

        public blng__Invoice__c invoice;

        public InvoiceAllocationStaging(
            blng__Invoice__c invoice,
            Set<AllocationType> allocationOrder,
            List<FinancialItemWrapper> paymentWrappers,
            List<FinancialItemWrapper> creditNoteWrappers
        ) {
            this.allocations = new List<AllocationWrapper>();
            this.allocationOrder = allocationOrder;
            this.invoice = invoice;
            // get total amount of all invoice lines
            decimal balanceSum = 0;
            for(blng__InvoiceLine__c invoiceLine : invoice.blng__InvoiceInvoiceLines__r) {
                system.debug('invoice line balance: ' + invoiceLine.blng__balance__c);
                balanceSum = balanceSum + invoiceLine.blng__balance__c; // sum of inv lines balance excluding trade and barter 
            }
            this.baseItemAmountAvailable = balanceSum;
            this.baseItemFullyConsumed = baseItemAmountAvailable == 0;

            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('InvoiceAllocationStaging(): ' + this); }

            // Create allocations for this invoice if any are available
            createAllocations(paymentWrappers, creditNoteWrappers);
        }

        /**
         * Create allocation records
         *
         * @param paymentWrappers
         * @param creditNoteWrappers
         */
        private void createAllocations(List<FinancialItemWrapper> paymentWrappers, List<FinancialItemWrapper> creditNoteWrappers) {
            // Check for available items to apply in order of provided AllocationTypes
            for(AllocationType currAllocationType : allocationOrder) {

                List<FinancialItemWrapper> items;
                // For each allocation type, make sure we have data
                if(currAllocationType === AllocationType.PAYMENT && paymentWrappers != null) {
                    items = paymentWrappers;
                } else if(currAllocationType === AllocationType.CREDIT_NOTE && creditNoteWrappers != null) {
                    items = creditNoteWrappers;
                }

                if(items != null && !baseItemFullyConsumed) {
                    // Create allocations until no more available items exist or invoice is paid in full
                    for (FinancialItemWrapper item : items) {

                        //check on consent info
                        if(paymentWrappers != null){
                            Id consentedContract = item.payment.ZVP_Auto_Allocate_Contract__c;
                            Id consentedInvoice = item.payment.ZVP_Auto_Allocate_Invoice__c; 

                            //skip wrapper if payment from a consent for a specific invoice
                            system.debug('recipient invoice: ' + invoice.Id);
                            if(consentedInvoice <> null){
                                if(consentedInvoice <> invoice.Id) continue;
                            }

                            //check if consented contract. Assume same contract in lines. If mixed, then manual allocate.
                            list<blng__InvoiceLine__c> invLines = invoice.blng__InvoiceInvoiceLines__r;
                            if(consentedContract <> null){
                                if(consentedContract <> invLines[0].blng__OrderProduct__r.Order.ZVP_Contract__c) continue;
                            }

                            //skip if one time contract consent with internal request notes
                            if(consentedContract <> null && item.payment.ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Payment_Recurrence__c == 'One Time' &&
                                item.payment.ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Request_Internal_Notes__c != null){
                                    continue;
                            }

                        }

                        Decimal amountToApply = calculateAllocationForItem(item);
                        if(amountToApply == null) {
                            break;
                        } else {
                            if(amountToApply > 0) {
                                allocations.add(new AllocationWrapper(item.financialItem, amountToApply, invoice));
                            }
                        }
                    }
                }
            }
        }

    }

    /**
     * This data structure represents an amount that needs to have one or more allocation records created
     * the amountToApply will never exceed the the overall blng__Balanace__c
     * The invoice record is what the allocation should be created for
     */
    public class AllocationWrapper {
        public AllocationType baseItem;
        public SObject financialItem;
        public blng__Invoice__c invoice;
        public blng__Payment__c payment;
        public blng__CreditNote__c creditNote;
        public blng__DebitNote__c debitNote;
        public Decimal amountToApply;

        public AllocationWrapper(SObject financialItem, Decimal amountToApply, blng__Payment__c payment) {
            this.financialItem = financialItem;
            this.amountToApply = amountToApply;
            this.baseItem = AllocationType.PAYMENT;
            this.payment = payment;
            if (financialItem instanceof blng__Invoice__c) {
                invoice = (blng__Invoice__c) financialItem;
            } else if (financialItem instanceof blng__DebitNote__c) {
                debitNote = (blng__DebitNote__c) financialItem;
            } else {
                throw new InvalidSObjectTypeException('financialItem must be of type blng__Invoice__c, blng__DebitNote__c');
            }
            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('AllocationWrapper: ' + this); }
        }

        public AllocationWrapper(SObject financialItem, Decimal amountToApply, blng__Invoice__c invoice) {
            this.financialItem = financialItem;
            this.amountToApply = amountToApply;
            this.invoice = invoice;
            this.baseItem = AllocationType.INVOICE;
            if (financialItem instanceof blng__Payment__c) {
                payment = (blng__Payment__c) financialItem;
            } else if (financialItem instanceof blng__CreditNote__c) {
                creditNote = (blng__CreditNote__c) financialItem;
            } else {
                throw new InvalidSObjectTypeException('financialItem must be of type blng__Payment__c, blng__CreditNote__c');
            }
            if(Billing_PaymentAutoAllocation.DEBUG) { System.debug('AllocationWrapper: ' + this); }
        }
    }

    /**
     * Class used to house all the allocation records
     * This is populated by user-implemented methods
     */
    public class Allocations {

        public List<SObject> allRecords = new List<SObject>();

        public List<blng__CreditNoteAllocation__c> creditNoteAllocations {
            get;
            set {
                creditNoteAllocations = value;
                allRecords.addAll(value);
        }}
        public List<blng__PaymentAllocationInvoice__c> paymentAllocationInvoice {
            get;
            set {
                paymentAllocationInvoice = value;
                allRecords.addAll(value);
        }}
        public List<blng__PaymentAllocationInvoiceLine__c> paymentAllocationInvoiceLine {
            get;
            set {
                paymentAllocationInvoiceLine = value;
                allRecords.addAll(value);
        }}
        public List<blng__PaymentAllocationDebitNoteLine__c> paymentAllocationForDebitNoteLine {
            get;
            set {
                paymentAllocationForDebitNoteLine = value;
                allRecords.addAll(value);
        }}

        // Debit notes are not implemented
        // List<blng__DebitNoteAllocationCreditNoteLine__c> debitNoreAllocationsForCreditNoteLine;
        // List<blng__DebitNoteAllocation__c> debitNoreAllocationsForInvoiceLine;

        /**
         * Perform DML on all records.
         * Returns null if allRecords is empty
         *
         * @param allOrNothing [Optional] pass to database.insert
         *
         * @return null or List<Database.SaveResult>
         */
        public List<Database.SaveResult> insertAllRecords() {
            return insertAllRecords(true);
        }
        public List<Database.SaveResult> insertAllRecords(Boolean allOrNothing) {
            return allRecords.isEmpty() ? null : Database.insert(allRecords, allOrNothing);
        }
    }


}