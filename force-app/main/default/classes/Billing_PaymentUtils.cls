/**
 * Created by austinturner on 9/11/18.
 * This class contains a list of utility and helper methods for payment related functionality
 *
 * EMB 3/19/2020 Suppress creating chargent orders and payment requests for invoices until redesign of process CRM 200.9
 * EMB 2/21/2022 Handle new Bank Account chargent payment method
 */

public without sharing class Billing_PaymentUtils {


    public class InvalidSObjectTypeException extends Exception {}

    /**
    * CALLED FROM PaymentTriggerHandler
    *
     * Allocate payments to existing invoices
     *
     * @param payments
     */
    public static void autoAllocatePayments(List<blng__Payment__c> payments) {

        Map<String, List<blng__Payment__c>> paymentsByAccountId = (Map<String, List<blng__Payment__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(payments, 'blng__Account__c');

        PaymentAutoAllocationImpl invoiceAllocation = new PaymentAutoAllocationImpl();
        Billing_PaymentAutoAllocation.Allocations allocations = invoiceAllocation.applyPaymentsToOpenTransactions(paymentsByAccountId);

        System.debug('allocations: ' + JSON.serialize(allocations));

        insert allocations.allRecords;
		
    }

    /**
     * Called From InvoiceTriggerHandler
     *
     * For a list of invoices, create the following:
     * Payment allocations (if any are outstanding)
     * Chargent payment request
     *
     * The following records are updated
     * Invoice
     * Chargent Order - total account balance outstanding
     *
     * @param invoices
     */
    public static void processPostedInvoice(List<blng__Invoice__c> invoices) {
        System.debug('createAllocationsForPostedInvoice(): ' + invoices);

        Map<String, List<blng__Invoice__c>> invoicesByAccountId = (Map<String, List<blng__Invoice__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(invoices, 'blng__Account__c');

        System.debug('invoicesByAccountId: ' + invoicesByAccountId);

        // Figure out all allocations of existing payments
        PaymentAutoAllocationImpl pmtAutoAllocation = new PaymentAutoAllocationImpl();
        Billing_PaymentAutoAllocation.Allocations allocations = pmtAutoAllocation.applyAvailableTransactionsToPostedInvoice(invoicesByAccountId);

        /*
        List<ChargentOrders__Payment_Request__c> paymentRequests = new List<ChargentOrders__Payment_Request__c>();
        List<blng__Invoice__c> invoicesToUpdate = new List<blng__Invoice__c>();
        Set<Id> chargentOrderIds = new Set<Id>();

        for(Billing_PaymentAutoAllocation.AccountAllocation accountAllocation : pmtAutoAllocation.accountAllocations) {
            for(Billing_PaymentAutoAllocation.InvoiceAllocationStaging invoiceStaging : accountAllocation.invoiceAllocationStagings) {

            }
        }
*/

        System.debug('Allocations to insert: ' + allocations.allRecords);

        if(!allocations.allRecords.isEmpty()) { insert allocations.allRecords;
        }
        
        
    }


    /**
     * Called from Billing_ChargentTransactionTrgHandler
     *
     * Create salesforce billing payments based on chargent transactions
     * It is assumed that transactions passed in are approved charges or voided refunds
     *
     * @param approvedChargeTransaction
     */
    public static List<blng__Payment__c> createSfbPaymentsFromChargentTrans(List<ChargentOrders__Transaction__c> transactions) {
        System.debug('createSfbPaymentsFromChargentTrans() ' + transactions);
        List<blng__Payment__c> payments = new List<blng__Payment__c>();

        // Create Salesforce payments from transaction
        for(ChargentOrders__Transaction__c trans : transactions) {
            Id accountId = trans.ChargentOrders__Account__c != null ? trans.ChargentOrders__Account__c : trans.ChargentOrders__Order__r.ChargentOrders__Account__c;

            // For check payments, get the payment date (converted from the charge datetime) - otherwise set to null
        //    Date checkDate = null;
            String cardType = null;
       //     if(trans.ZVP_Check_Number__c != null && trans.ZVP_Payment_Date_Time__c != null) {
       //         checkDate = date.newInstance(trans.ZVP_Payment_Date_Time__c.year(), trans.ZVP_Payment_Date_Time__c.month(), trans.ZVP_Payment_Date_Time__c.day());
       //     }

            if(trans.ChargentOrders__Credit_Card_Type__c != null) {
                cardType = CPQ_Constants.CHARGENT_TRANS_CC_TO_SFB_CC.get(trans.ChargentOrders__Credit_Card_Type__c.toLowerCase());
                if(cardType == null) {
                    cardType = 'Visa';
                }
            }

            date payDate;
            if(trans.ChargentOrders__Gateway_Date__c <> null){
                payDate = date.newInstance(trans.ChargentOrders__Gateway_Date__c.year(), trans.ChargentOrders__Gateway_Date__c.month(), trans.ChargentOrders__Gateway_Date__c.day());
            }else {
                payDate = system.today();
            }
            
            decimal amount;
            string notes;
            if(trans.ChargentOrders__Type__c == 'Void'){
                    amount = -1*trans.ChargentOrders__Amount__c;
                	notes = 'Created from voided refund';
            } else{
                	amount = trans.ChargentOrders__Amount__c;
            }
            
            //compensate for 6.41 chargent upgrade to use bank account instead of check
            string paymentType;
            if(trans.ChargentOrders__Payment_Method__c == 'Bank Account'){
                paymentType = 'Check';
            } else{
                paymentType = trans.ChargentOrders__Payment_Method__c;
            } 
            
            
            payments.add(new blng__Payment__c(
                blng__Account__c = accountId,
                blng__Amount__c = amount,
				blng__PaymentDate__c = payDate,           
                blng__PaymentType__c = paymentType,
                ZVP_Payment_Type_Detailed__c = paymentType,
                blng__Status__c = 'Posted',
                blng__PaymentMode__c = 'External',
                ZVP_Chargent_Transaction__c = trans.Id,
                ZVP_Chargent_Order__c = trans.ChargentOrders__Order__c,
                blng__CardType__c = cardType,
             //   blng__CheckDate__c = checkDate,
                blng__CheckNumber__c = trans.ZVP_Check_Number__c,
                blng__Notes__c = notes,
                ZVP_Auto_Allocate_Contract__c = trans.ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Contract__c,
                ZVP_Auto_Allocate_Invoice__c = trans.ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__r.ZVP_Invoice_Ext_Id__c
            ));
        }

        insert payments;

        // Update the chargent transaction with payment id in future context
        updateChargentTransactionWithSFBPaymentId(new List<Id>(CPQ_Utils.getIdSetFromList(payments, 'Id')));

        System.debug('payments() ' + payments);
        return payments;
    }

    /**
     * Called from Billing_ChargentTransactionTrgHandler
     *
     * Create Salesforce Billing refunds based on chargent transactions
     * It is assumed that transactions passed in are approved refund transactions
     *
     * FIXME: (NOTE: this does not apply the refund or unapply any payments, as we cannot determine which payment it is associated to)
     *
     * @param transactions
     *
     * @return
     */
    public static List<blng__Refund__c> createSfbRefundsFromChargentTrans(List<ChargentOrders__Transaction__c> transactions) {
        System.debug('createSfbRefundsFromChargentTrans() ' + transactions);
        List<blng__Refund__c> refunds = new List<blng__Refund__c>();
        Set<Id> originalPaymentIds = new Set<Id>();

        // Create Salesforce payments from transaction
        for(ChargentOrders__Transaction__c trans : transactions) {
            Id accountId = trans.ChargentOrders__Account__c != null ? trans.ChargentOrders__Account__c : trans.ChargentOrders__Order__r.ChargentOrders__Account__c;

            date refDate;
            if(trans.ChargentOrders__Gateway_Date__c <> null){
                refDate = date.newInstance(trans.ChargentOrders__Gateway_Date__c.year(), trans.ChargentOrders__Gateway_Date__c.month(), trans.ChargentOrders__Gateway_Date__c.day());
            }else {
                refDate = system.today();
            }
            
            refunds.add(new blng__Refund__c(
                blng__Account__c = accountId,
                blng__BaseCurrencyAmount__c = null,
                blng__BaseCurrencyFXDate__c = null,
                blng__BaseCurrencyFXRate__c = null,
                blng__BaseCurrency__c = null,
                blng__GLRule__c = null,
                blng__GLTreatment__c = null,
                blng__LegalEntity__c = null,
                blng__Notes__c = 'Refund created by system from Chargent Transaction from Transaction ' + trans.Name,
                blng__RefundDescription__c = 'Refund created by system from Chargent Transaction from Transaction ' + trans.Name,
                blng__RefundDate__c = refDate,
                blng__RefundType__c = null,
                blng__Status__c = CPQ_Constants.PAYMENT_STATUS_DRAFT, // updates to Posted after draft lines are inserted
                ZVP_Chargent_Transaction__c = trans.Id,
                ZVP_Chargent_Order__c = trans.ChargentOrders__Order__c
            ));

            // If we know the SFB payment record associated to transaction, we will apply refund to it
            if(trans.ZVP_Salesforce_Billing_Payment__c != null) {
                originalPaymentIds.add(trans.ZVP_Salesforce_Billing_Payment__c);
                // TODO: in these cases we know which payment to refund - so we should unallocate it and apply refund to payment allocation
            }

        }

        insert refunds;
        System.debug('refunds ' + refunds);

        unallocatePaymentsAndApplyRefund(CPQ_Utils.getIdSetFromList(refunds, 'Id'));

        // re-query refunds to ensure that we

        // Update the chargent transaction with payment id in future context
        updateChargentTransactionWithSFBRefundId(new List<Id>(CPQ_Utils.getIdSetFromList(refunds, 'Id')));

        return refunds;
    }

    public static void unallocatePaymentsAndApplyRefund(Set<Id> refundIds) {
        System.debug('unallocatePaymentsAndApplyRefund() ' + refundIds);
        Map<Id, blng__Refund__c> refundsByPaymentId = new Map<Id, blng__Refund__c>();
        List<blng__Refund__c> refundsToPost = new List<blng__Refund__c>();

        // NOTE: we cannot use generic SObject becaues we have to upsert otherwise SFB validation errors seemed to fire because of amount mis-matches
        List<blng__PaymentAllocationInvoice__c> pmtInvAllocationRecordsUnallocations = new List<blng__PaymentAllocationInvoice__c>();
        List<blng__PaymentAllocationInvoice__c> pmtInvAllocationRecordsNewAllocations = new List<blng__PaymentAllocationInvoice__c>();

        List<blng__PaymentAllocationInvoiceLine__c> pmtInvLineAllocationRecordsUnallocations = new List<blng__PaymentAllocationInvoiceLine__c>();
        List<blng__PaymentAllocationInvoiceLine__c> pmtInvLineAllocationRecordsNewAllocations = new List<blng__PaymentAllocationInvoiceLine__c>();

        List<blng__PaymentAllocationDebitNoteLine__c> debitNoteAllocationRecordsUnallocations = new List<blng__PaymentAllocationDebitNoteLine__c>();
        List<blng__PaymentAllocationDebitNoteLine__c> debitNoteAllocationRecordsNewAllocations = new List<blng__PaymentAllocationDebitNoteLine__c>();

        List<blng__RefundLinePayment__c> refundLineToInsert = new List<blng__RefundLinePayment__c>();

        List<blng__Refund__c> refunds = [
            SELECT Id, ZVP_Chargent_Transaction__r.ChargentOrders__Amount__c, CurrencyIsoCode,
                ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__c,blng__RefundDate__c,
                ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__r.ZVP_Salesforce_Billing_Payment__c,
                ZVP_Refunded_Payment__c, ZVP_Source_Inbound_Queue__c, ZVP_Amount__c
            FROM blng__Refund__c
            WHERE Id IN :refundIds
            AND blng__Status__c = :CPQ_Constants.PAYMENT_STATUS_DRAFT
            AND (
                ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__c != null
                OR ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__r.ZVP_Salesforce_Billing_Payment__c != null
                OR ZVP_Source_Inbound_Queue__c != null
            )
        ];

        System.debug('refunds: ' + JSON.serialize(refunds));

        // If the refunds do not have the original payment populated, this list will be empty - user will need to manually handle
        if(!refunds.isEmpty()) {
            // Group refunds by payment id
            for(blng__Refund__c refund : refunds) {
                Id paymentId;
                if(refund.ZVP_Source_Inbound_Queue__c != null && refund.ZVP_Refunded_Payment__c != null){ paymentId = refund.ZVP_Refunded_Payment__c; //created from inbound queue w/o chargent
                } else if(refund.ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__r != null){ paymentId = refund.ZVP_Chargent_Transaction__r.ZVP_Original_Transaction__r.ZVP_Salesforce_Billing_Payment__c;
                } else {
                    paymentId = refund.ZVP_Chargent_Transaction__r.ZVP_Salesforce_Billing_Payment__c;
                }

                refundsByPaymentId.put(paymentId, refund);
            }
            // Query all payments and allocations
            List<blng__Payment__c> payments = [
                SELECT Id, Name, ZVP_Chargent_Order__c, ZVP_Chargent_Transaction__c, blng__Account__c,
                    blng__AllocatedtoDebitNoteLines__c, blng__AllocatedtoInvoiceLines__c, blng__AllocatedtoInvoices__c,
                    blng__Allocations__c, blng__Amount__c, blng__Balance__c, blng__Invoice__c, blng__RefundsAllocations__c,
                    blng__RefundsUnallocations__c, blng__Refunds__c, blng__Status__c, blng__Transaction__c,
                    (
                        SELECT Id, Name, blng__Amount__c, blng__Payment__c, blng__Type__c, blng__Unallocated__c, blng__Invoice__c,
                            blng__BillingFinanceBook__c, blng__BillingFinancePeriod__c, CurrencyIsoCode
                        FROM blng__Payment_Invoice_Allocations__r // blng__PaymentAllocationInvoice__c
                        WHERE blng__Type__c = :CPQ_Constants.ALLOCATION_STATUS_ALLOCATION
                        AND blng__Unallocated__c = false
                        AND blng__Amount__c > 0
                    ),
                    (
                        SELECT Id, Name, blng__Amount__c, blng__Payment__c, blng__Type__c, blng__Unallocated__c, blng__InvoiceLine__c,
                            blng__BillingFinanceBook__c, blng__BillingFinancePeriod__c, CurrencyIsoCode, blng__LegalEntity__c
                        FROM blng__PaymentAllocations_del__r // blng__PaymentAllocationInvoiceLine__c
                        WHERE blng__Type__c = :CPQ_Constants.ALLOCATION_STATUS_ALLOCATION
                        AND blng__Unallocated__c = false
                        AND blng__Amount__c > 0
                    ),
                    (
                        SELECT Id, Name, blng__Amount__c, blng__Payment__c, blng__Type__c, blng__Unallocated__c, blng__DebitNoteLine__c, blng__InvoiceLine__c,
                            blng__BillingFinanceBook__c, blng__BillingFinancePeriod__c, CurrencyIsoCode, blng__LegalEntity__c
                        FROM blng__PaymentAllocationsDebitNoteLine__r // blng__PaymentAllocationDebitNoteLine__c
                        WHERE blng__Type__c = :CPQ_Constants.ALLOCATION_STATUS_ALLOCATION
                        AND blng__Unallocated__c = false
                        AND blng__Amount__c > 0
                    )
                FROM blng__Payment__c
                WHERE Id IN :refundsByPaymentId.keySet()
            ];
            System.debug('payments: ' + payments);

            // Create/Modify all allocation records required for refund
            for(blng__Payment__c payment : payments) {
                System.debug('Curr payment: ' + payment);

                blng__Refund__c refund = refundsByPaymentId.get(payment.Id);
                Decimal refundAmountRemaining;
                if(refund.ZVP_Amount__c != null){ refundAmountRemaining = refund.ZVP_Amount__c;
                } else{
                    refundAmountRemaining = Math.abs(refund.ZVP_Chargent_Transaction__r.ChargentOrders__Amount__c);
                }
                System.debug('refundAmountRemaining: ' + refundAmountRemaining);

                date reflinedate;
                if(refund.blng__RefundDate__c <> null){
                    reflinedate = refund.blng__RefundDate__c;
                } else{
                    reflinedate = date.today();
                }
                
                refundLineToInsert.add(new blng__RefundLinePayment__c(
                    blng__Payment__c = payment.Id,
                    blng__Refund__c = refund.Id,
                    blng__Amount__c = refundAmountRemaining,
//                    blng__BillingFinanceBook__c = '',
//                    blng__BillingFinancePeriod__c = '',
                    CurrencyIsoCode = refund.CurrencyIsoCode,
//                    blng__GLRule__c = '',
//                    blng__GLTreatment__c = '',
//                    blng__LegalEntity__c = '',
                    blng__Notes__c = 'Created systematically for a refund of payment ' + payment.Id + '.',
                    blng__PaymentMode__c = 'External',
                    blng__RefundLineDate__c = reflinedate, 
                    blng__Status__c = CPQ_Constants.PAYMENT_STATUS_DRAFT,
                    blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                    blng__Unallocated__c = false
                ));

                refundsToPost.add(new blng__Refund__c(
                    Id = refund.Id,
                    blng__Status__c = CPQ_Constants.PAYMENT_STATUS_POSTED
                ));

                System.debug('payment.blng__Payment_Invoice_Allocations__r: ' + payment.blng__Payment_Invoice_Allocations__r);
                System.debug('payment.blng__PaymentAllocations_del__r: ' + payment.blng__PaymentAllocations_del__r);
                System.debug('payment.blng__PaymentAllocationsDebitNoteLine__r: ' + payment.blng__PaymentAllocationsDebitNoteLine__r);

                for(blng__PaymentAllocationInvoice__c allocationRecord : payment.blng__Payment_Invoice_Allocations__r) {
                    if(refundAmountRemaining == 0) { break; }
                    refundAmountRemaining = createUnallocationsAndUpdateAllocationRecs(refundAmountRemaining, allocationRecord, pmtInvAllocationRecordsUnallocations, pmtInvAllocationRecordsNewAllocations);
                }
                for(blng__PaymentAllocationInvoiceLine__c allocationRecord : payment.blng__PaymentAllocations_del__r) {
                    if(refundAmountRemaining == 0) { break; }
                    refundAmountRemaining = createUnallocationsAndUpdateAllocationRecs(refundAmountRemaining, allocationRecord, pmtInvLineAllocationRecordsUnallocations, pmtInvLineAllocationRecordsNewAllocations);
                }
                for(blng__PaymentAllocationDebitNoteLine__c allocationRecord : payment.blng__PaymentAllocationsDebitNoteLine__r) {
                    if(refundAmountRemaining == 0) { break; }
                    refundAmountRemaining = createUnallocationsAndUpdateAllocationRecs(refundAmountRemaining, allocationRecord, debitNoteAllocationRecordsUnallocations, debitNoteAllocationRecordsNewAllocations);
                }

                System.debug('refundAmountRemaining: ' + refundAmountRemaining);
            }

            System.debug('performing DML on lines');
            System.debug('refundLineToInsert: ' + refundLineToInsert);
            System.debug('refundsToPost: ' + refundsToPost);

            if(pmtInvAllocationRecordsUnallocations.size() > 0 || pmtInvAllocationRecordsNewAllocations.size() > 0) {
                System.debug('pmtInvAllocationRecordsUnallocations: ' + pmtInvAllocationRecordsUnallocations);
                System.debug('pmtInvAllocationRecordsNewAllocations: ' + pmtInvAllocationRecordsNewAllocations);

                upsert pmtInvAllocationRecordsUnallocations Id; // create allocation record and update existing allocation record to flag as unallocated
                insert pmtInvAllocationRecordsNewAllocations; // this MUST come after the unallocation inert and update or it will fail BUG #96581 #93587
            }

            if(pmtInvLineAllocationRecordsUnallocations.size() > 0 || pmtInvLineAllocationRecordsNewAllocations.size() > 0) {
                System.debug('pmtInvLineAllocationRecordsUnallocations: ' + pmtInvLineAllocationRecordsUnallocations);
                System.debug('pmtInvLineAllocationRecordsNewAllocations: ' + pmtInvLineAllocationRecordsNewAllocations);

                upsert pmtInvLineAllocationRecordsUnallocations Id; // create allocation record and update existing allocation record to flag as unallocated
                insert pmtInvLineAllocationRecordsNewAllocations; // this MUST come after the unallocation inert and update or it will fail BUG #96581 #93587
            }

            if(debitNoteAllocationRecordsUnallocations.size() > 0 || debitNoteAllocationRecordsUnallocations.size() > 0) {
                System.debug('debitNoteAllocationRecordsUnallocations: ' + debitNoteAllocationRecordsUnallocations);
                System.debug('debitNoteAllocationRecordsNewAllocations: ' + debitNoteAllocationRecordsNewAllocations);

                upsert debitNoteAllocationRecordsUnallocations Id; // create allocation record and update existing allocation record to flag as unallocated
                insert debitNoteAllocationRecordsNewAllocations; // this MUST come after the unallocation inert and update or it will fail BUG #96581 #93587
            }

            insert refundLineToInsert;
            update refundsToPost;
        }
    }

    /**
     * For a given allocation record (invoice, invoice line, debit note line)
     *  Clone record and craeet unallocation record.
     *  Mark as unallocated
     *  If needed - create another allocation record if a partial amount needs to be unallocated
     *
     *
     * @param refundAmountRemaining
     * @param allocationRecord
     * @param allocationRecordsToUpdate
     * @param allocationRecordsToInsert
     *
     * @return
     */
    @TestVisible
    private static Decimal createUnallocationsAndUpdateAllocationRecs(
        Decimal refundAmountRemaining,
        SObject allocationRecord,
        List<SObject> allocationRecordsUnallocations,
        List<SObject> allocationRecordsNewAllocations
    ) {
        if(refundAmountRemaining == 0) {
            return refundAmountRemaining;
        }

        Decimal amount = (Decimal)allocationRecord.get('blng__Amount__c') <= refundAmountRemaining
            ? (Decimal)allocationRecord.get('blng__Amount__c')
            : refundAmountRemaining;

        // create unallocation record for full amount
        SObject unAllocation = allocationRecord.clone(false, true);
        unAllocation.put('blng__Type__c', CPQ_Constants.ALLOCATION_STATUS_UNALLOCATION);
        unAllocation.put('blng__Notes__c', 'Un-allocation record created from automated refund.');
        allocationRecordsUnallocations.add(unAllocation);

        System.debug('unAllocation record: ' + unAllocation);

        // update existing allocation record
        allocationRecord.put('blng__Unallocated__c', true);
        allocationRecordsUnallocations.add(allocationRecord);

        System.debug('allocationRecord record: ' + allocationRecord);

        // for partial refunds, we need to unallocate the full allocation and create a new partial allocation for the left over amount
        if((Decimal)allocationRecord.get('blng__Amount__c') > amount) {
            SObject partialReAllocation = allocationRecord.clone(false, true);
            partialReAllocation.put('blng__Unallocated__c', false);
            partialReAllocation.put('blng__Amount__c', (Decimal)allocationRecord.get('blng__Amount__c') - amount);
            allocationRecordsNewAllocations.add(partialReAllocation);

            System.debug('partialReAllocation: ' + partialReAllocation);
        }

        return refundAmountRemaining - amount;
    }


    /**
     * Record update was causing the transaction to fail if updated synchronously
     *
     * @param paymentIds
     */
    public static void updateChargentTransactionWithSFBPaymentId(List<Id> paymentIds) {
        updateChargentTransactionWithSFBPaymentId(paymentIds, false);
    }
    @Future
    public static void updateChargentTransactionWithSFBPaymentIdFuture(List<Id> paymentIds) {
        updateChargentTransactionWithSFBPaymentId(paymentIds, true);
    }

    public static void updateChargentTransactionWithSFBPaymentId(List<Id> paymentIds, Boolean doRun) {
        System.debug('updateChargentTransactionWithSFBPaymentId() - doRun=' + doRun);
        System.debug('paymentIds: ' + paymentIds);
        // If already in async context, we need to process these changes synchronously, otherwise they should be processed now
        if(doRun == null || !doRun) {
            if(!System.isScheduled() && !System.isBatch() && !System.isFuture() && !System.isQueueable()) {
                updateChargentTransactionWithSFBPaymentIdFuture(paymentIds);
                return;
            }
        }

        List<blng__Payment__c> payments = [SELECT Id, ZVP_Chargent_Transaction__c, blng__Notes__c FROM blng__Payment__c WHERE Id IN :paymentIds];
        List<ChargentOrders__Transaction__c> updatedTransactions = new List<ChargentOrders__Transaction__c>();
        //Need trans to get orig trans
        Set<Id> transIds = new Set<Id>();
        transIds = CPQ_Utils.getIdSetFromList(payments, 'ZVP_Chargent_Transaction__c');
        Map<Id,ChargentOrders__Transaction__c> chargentTrans = new Map<Id,ChargentOrders__Transaction__c>([
            SELECT Id, ZVP_Original_Transaction__c FROM ChargentOrders__Transaction__c WHERE Id IN: transIds
        ]);
        
        for(blng__Payment__c payment : payments) {
            updatedTransactions.add(new ChargentOrders__Transaction__c(
                Id = payment.ZVP_Chargent_Transaction__c,
                ZVP_Salesforce_Billing_Payment__c = payment.Id
            ));
            //voided refunds need to also update orig charge trans
            if(payment.blng__Notes__c == 'Created from voided refund'){
                updatedTransactions.add(new ChargentOrders__Transaction__c(
                Id = chargentTrans.get(payment.ZVP_Chargent_Transaction__c).ZVP_Original_Transaction__c,
                ZVP_Salesforce_Billing_Payment__c = payment.Id
            ));
            }
        }     
        
        //update trans
        update updatedTransactions;
    }



    /**
     * Record update was causing the transaction to fail if updated synchronously
     *
     * @param refundIds
     */

    public static void updateChargentTransactionWithSFBRefundId(List<Id> refundIds) {
        updateChargentTransactionWithSFBRefundId(refundIds, false);
    }
    @Future
    public static void updateChargentTransactionWithSFBRefundIdFuture(List<Id> refundIds) {
        updateChargentTransactionWithSFBRefundId(refundIds, true);
    }
    public static void updateChargentTransactionWithSFBRefundId(List<Id> refundIds, Boolean doRun) {
        System.debug('updateChargentTransactionWithSFBRefundId() - doRun=' + doRun);
        System.debug('refundIds: ' + refundIds);

        // If already in async context, we need to process these changes synchronously, otherwise they should be processed now
        if(doRun == null || !doRun) {
            if(!System.isScheduled() && !System.isBatch() && !System.isFuture() && !System.isQueueable()) {
                updateChargentTransactionWithSFBRefundIdFuture(refundIds);
                return;
            }

        }

        List<blng__Refund__c> refunds = [SELECT Id, ZVP_Chargent_Transaction__c FROM blng__Refund__c WHERE Id IN :refundIds];
        List<ChargentOrders__Transaction__c> updatedTransactions = new List<ChargentOrders__Transaction__c>();
        for(blng__Refund__c refund : refunds) {
            updatedTransactions.add(new ChargentOrders__Transaction__c(
                Id = refund.ZVP_Chargent_Transaction__c,
                ZVP_Salesforce_Billing_Refund__c = refund.Id
            ));
        }

        update updatedTransactions;
    }



    /**
     *
     * Implementation of Billing_PaymentAutoAllocation
     *
     *
     *
     * Implementation details can be found in Billing_PaymentAutoAllocation
     *
     *
     *
     *
     */
    public class PaymentAutoAllocationImpl extends Billing_PaymentAutoAllocation {

        /**
         * METHODS FOR ALLOCATING NEW PAYMENTS TO EXISTING INVOICES AND DEBIT NOTE LINES
         */
        public Map<String, List<blng__Invoice__c>> queryInvoicesToApplyPayments(Set<String> accountIds) {
            List<String> invoiceStatusAllowed = new List<String>{CPQ_Constants.INVOICE_STATUS_POSTED};
            if(Test.isRunningTest()) {
                invoiceStatusAllowed.add('Post In progress');
            }
            List<blng__Invoice__c> invoices = [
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
                        ORDER BY blng__Balance__c
                    )
                FROM blng__Invoice__c
                WHERE blng__Account__c IN :accountIds
                AND blng__InvoiceStatus__c IN :invoiceStatusAllowed
                AND blng__ARStatus__c = null
                AND blng__Balance__c > 0
                ORDER BY blng__DueDate__c
            ];
            System.debug('invoices to apply to payments: ' + invoices);
            Map<String, List<blng__Invoice__c>> invoicesByAccountId = (Map<String, List<blng__Invoice__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(invoices, 'blng__Account__c');
            return invoicesByAccountId;
        }

        public Map<String, List<blng__DebitNote__c>> queryDebitNotesToApplyPayments(Set<String> accountIds) {
            return null;
        }


        /**
         * METHODS FOR ALLOCATING EXISTING PAYMENTS TO NEW INVOICES
         * AND CREATING CHARGENT ORDERS FOR REMAINING INVOICE AMOUNT
         * 
         * Skip payments for auto allocate that do not have a consented invoice or contract
         * Skip payments for auto allocate that are one time consent with internal notes
         */
        public Map<Id, Account> queryPaymentsCreditNotesForInvoices(Set<String> accountIds) {
            Map<Id, Account> accountsById = new Map<Id, Account>([
                SELECT Id, (
                    SELECT Id, ChargentOrders__Account__c, ChargentOrders__Billing_Email__c, ChargentOrders__Card_Type__c,
                        ChargentOrders__Charge_Amount__c, ChargentOrders__Charge_Date__c, ChargentOrders__Credit_Amount__c,
                        ChargentOrders__Manual_Charge__c, ZVP_Payment_Collection_Type__c, ChargentOrders__Next_Transaction_Date__c,
                        ChargentOrders__Payment_Method__c, ChargentOrders__Payment_Status__c, ZVP_Primary__c
                    FROM ChargentOrders__Orders__r
                    WHERE ZVP_Primary__c = true
                    ORDER BY LastModifiedDate
                    LIMIT 1
                ), (
                    SELECT Id, Name, blng__Account__c, blng__AllocatedtoDebitNoteLines__c, blng__AllocatedtoInvoiceLines__c,
                        blng__AllocatedtoInvoices__c, blng__Allocations__c, blng__Amount__c, blng__Balance__c, blng__PaymentDate__c,
                        blng__RefundsAllocations__c, blng__RefundsUnallocations__c, blng__Status__c, ZVP_Chargent_Transaction__c, ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__c, 
                        ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Payment_Request__c,  
                        ZVP_Auto_Allocate_Invoice__c, ZVP_Auto_Allocate_Contract__c, ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Payment_Recurrence__c,
                        ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Request_Internal_Notes__c
                    FROM blng__Payments__r
                    WHERE blng__Status__c = :CPQ_Constants.PAYMENT_STATUS_POSTED
                    AND blng__Amount__c > 0
                    AND blng__Balance__c > 0
                    AND (ZVP_Auto_Allocate_Invoice__c != null OR ZVP_Auto_Allocate_Contract__c != null)
                    ORDER BY blng__PaymentDate__c ASC, CreatedDate ASC
                ), (
                    SELECT Id, Name, CreatedDate,  blng__Account__c, blng__Allocations__c,
                        blng__Balance__c, blng__CreditNoteDate__c, blng__Refunds__c, blng__RelatedInvoice__c,
                        blng__Status__c, blng__TotalAmount__c, blng__Unallocations__c
                    FROM blng__AccountCreditNotes__r
                    WHERE blng__Status__c = :CPQ_Constants.CREDIT_MEMO_STATUS_POSTED
                    AND blng__Balance__c > 0
                )
                FROM Account
                WHERE Id IN :accountIds
            ]);

            System.debug('accountsById: ' + JSON.serialize(accountsById));
            return accountsById;
        }

        /**
         * If invoice lines have debit notes allocated to them, then we need to get the debit notes to apply payments to
         *
         * @param allocationWrappers
         */
        private  Map<Id, blng__InvoiceLine__c> queryDebitNoteLinesIfNeeded(List<Billing_PaymentAutoAllocation.AllocationWrapper> allocationWrappers) {
            Set<Id> invoiceLineIds = new Set<Id>();
            Map<Id, blng__InvoiceLine__c> invoiceLineWithDebitNoteLineMap = new Map<Id, blng__InvoiceLine__c>();
            for(Billing_PaymentAutoAllocation.AllocationWrapper wrapper : allocationWrappers) {
                for(blng__InvoiceLine__c invoiceLine : wrapper.invoice.blng__InvoiceInvoiceLines__r) {
                    if(invoiceLine.blng__Balance__c > invoiceLine.blng__BalancewithoutDebits__c) {
                        // This line has debit notes
                        invoiceLineIds.add(invoiceLine.Id);
                    }
                }
            }
            if(invoiceLineIds.size() > 0) {
                invoiceLineWithDebitNoteLineMap = new Map<Id, blng__InvoiceLine__c>([
                    SELECT Id, blng__Balance__c, blng__BalancewithoutDebits__c,
                        (
                            SELECT Id, blng__Amount__c, blng__Balance__c, blng__Type__c, blng__Unallocated__c, blng__DebitNoteLine__c,
                                blng__DebitNoteLine__r.Id, blng__DebitNoteLine__r.Name, blng__DebitNoteLine__r.blng__AvailableBalance__c,
                                blng__DebitNoteLine__r.blng__AvailableForPayment__c, blng__DebitNoteLine__r.blng__TotalAvailableForAllocation__c,
                                blng__DebitNote__r.Id
                            FROM blng__DebitNoteAllocations__r
                            WHERE blng__Unallocated__c = false
                            AND blng__Type__c = :CPQ_Constants.ALLOCATION_STATUS_ALLOCATION
                            AND blng__Balance__c > 0
                        )
                    FROM blng__InvoiceLine__c
                    WHERE Id IN :invoiceLineIds
                ]);
            }

            return invoiceLineWithDebitNoteLineMap;
        }

        /**
         * Implementation of interface method
         *
         * @param allocationWrappers
         * @param invLineBalMap
         * @param invLineBalWoDebitsMap
         *
         * @return
         */
        
        public Billing_PaymentAutoAllocation.Allocations createAllocationsRecords(List<Billing_PaymentAutoAllocation.AllocationWrapper> allocationWrappers, map<Id, Decimal> invLineBalMap, map<Id, Decimal> invLineBalWoDebitsMap) {
            Allocations allocations = new Allocations();

            // Create payment allocations
            if(!allocationWrappers.isEmpty()) {
                List<blng__PaymentAllocationInvoiceLine__c> paymentAllocationInvoiceLine = new List<blng__PaymentAllocationInvoiceLine__c>();
                List<blng__PaymentAllocationDebitNoteLine__c> debitNoteAllocation = new List<blng__PaymentAllocationDebitNoteLine__c>();
                // Invoice lines may have debit notes - if so, then we need to create records to allocate
                Map<Id, blng__InvoiceLine__c> invoiceLineWithDebitNoteLineMap = queryDebitNoteLinesIfNeeded(allocationWrappers);

                for(Billing_PaymentAutoAllocation.AllocationWrapper wrapper : allocationWrappers) {
                    System.debug('Processing allocation wrapper: ' + JSON.serialize(wrapper));
                  //  Decimal totalValue = 0;
                    Decimal totalApplied = 0;
                    Map<Id, Decimal> linePercentageMap = new Map<Id, Decimal>();
                    Map<Id, Decimal> lineAmountMap = new Map<Id, Decimal>();

                    //allocate invoice lines in full before going to next line
                    for(blng__InvoiceLine__c invoiceLine : wrapper.invoice.blng__InvoiceInvoiceLines__r) {
                        decimal invLineBal = invLineBalMap.get(invoiceLine.Id);
                        if(invLineBal == 0) continue;
                        decimal invLineBalWoDebit = invLineBalWoDebitsMap.get(invoiceLine.Id);
                        decimal amountAvailable = wrapper.amountToApply - totalApplied;
                        if(amountAvailable == 0) break;

                        //if invoice line balance <= payment amount avail to allocate then pay in full
                        if(invLineBal <= amountAvailable){
                            
                            //invoiceLine.blng__BalancewithoutDebits__c > 0 then create PAIL for invoiceLine.blng__BalancewithoutDebits__c
                            if(invLineBalWoDebit > 0){
                                paymentAllocationInvoiceLine.add(new blng__PaymentAllocationInvoiceLine__c(
                                    blng__Amount__c = invLineBalWoDebit,
                                    blng__InvoiceLine__c = invoiceLine.Id,
                                    blng__Payment__c = wrapper.payment.Id,
                                    blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                    blng__Notes__c = 'Created automatically by system'
                                ));
                            }                            
                            
                            //if invoiceLine has unpaid debits then create PADNL for invoiceLine.blng__Debits__c
                            if(invLineBal > invLineBalWoDebit) {
                                System.debug('Line has debit notes applied to it - creating allocation for debit note lines');
                                for(blng__DebitNoteAllocation__c debitAllocation : invoiceLineWithDebitNoteLineMap.get(invoiceLine.Id).blng__DebitNoteAllocations__r) {
                                    /*debitNoteAllocation.add(new blng__PaymentAllocationDebitNoteLine__c(
                                        blng__Amount__c = debitAllocation.blng__Balance__c,
                                        blng__Payment__c = wrapper.payment.Id,
                                        blng__InvoiceLine__c = invoiceLine.Id,
                                        blng__DebitNoteLine__c = debitAllocation.blng__DebitNoteLine__c,
                                        blng__DebitNoteAllocationId__c = debitAllocation.Id,
                                        blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                        blng__Notes__c = 'Created automatically by system'
                                    )); */
                                    debitNoteAllocation.add(
                                        createDebitNoteAllocation(
                                            debitAllocation.blng__Balance__c,
                                            wrapper.payment.Id,
                                            invoiceLine.Id,
                                            debitAllocation
                                        )
                                    );
                                }
                            }

                            //update amount allocated
                            totalApplied += invLineBal;
                            invLineBalMap.put(invoiceLine.Id, 0);
                            invLineBalWoDebitsMap.put(invoiceLine.Id, 0);
                        
                        } //else payment amount avail < invoice line balance then pay what's available   
                        else{    

                            //invoiceLine.blng__BalancewithoutDebits__c > 0 then create PAIL for MIN(invoiceLine.blng__BalancewithoutDebits__c, payment amount avail to allocate)
                            if(invLineBalWoDebit > 0){
                                decimal applyAmount = Math.min(amountAvailable, invLineBalWoDebit);
                                paymentAllocationInvoiceLine.add(new blng__PaymentAllocationInvoiceLine__c(
                                    blng__Amount__c = applyAmount,
                                    blng__InvoiceLine__c = invoiceLine.Id,
                                    blng__Payment__c = wrapper.payment.Id,
                                    blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                    blng__Notes__c = 'Created automatically by system'
                                ));
                            
                                totalApplied += applyAmount;
                                amountAvailable -= applyAmount;
                                invLineBal -= applyAmount;
                                invLineBalWoDebit -= applyAmount;

                                invLineBalMap.put(invoiceLine.Id, invLineBal );
                                invLineBalWoDebitsMap.put(invoiceLine.Id, invLineBalWoDebit);
                            }
                            
                            //if invoiceLine has unpaid debits then create PADNL for MIN(debit amount, payment amount avail to allocate)
                            if(invLineBal > invLineBalWoDebit) {
                                System.debug('Line has debit notes applied to it - creating allocation for debit note lines');
                                for(blng__DebitNoteAllocation__c debitAllocation : invoiceLineWithDebitNoteLineMap.get(invoiceLine.Id).blng__DebitNoteAllocations__r) {
                                    if(amountAvailable > 0){
                                        decimal applyAmount = Math.min(amountAvailable, debitAllocation.blng__Balance__c);
                                        /*debitNoteAllocation.add(new blng__PaymentAllocationDebitNoteLine__c(
                                            blng__Amount__c = applyAmount,
                                            blng__Payment__c = wrapper.payment.Id,
                                            blng__InvoiceLine__c = invoiceLine.Id,
                                            blng__DebitNoteLine__c = debitAllocation.blng__DebitNoteLine__c,
                                            blng__DebitNoteAllocationId__c = debitAllocation.Id,
                                            blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                            blng__Notes__c = 'Created automatically by system'
                                        ));*/
                                        debitNoteAllocation.add(
                                            createDebitNoteAllocation(
                                                applyAmount,
                                                wrapper.payment.Id,
                                                invoiceLine.Id,
                                                debitAllocation
                                            )
                                        );

                                        totalApplied += applyAmount;
                                        amountAvailable -= applyAmount;
                                        invLineBal -= applyAmount;

                                        invLineBalMap.put(invoiceLine.Id, invLineBal );
                                    }                                 
                                }
                            }
                        }


                    }
                    


/*

                    //OLD LOGIC
                    // get total amount of all invoice lines
                    for(blng__InvoiceLine__c invoiceLine : wrapper.invoice.blng__InvoiceInvoiceLines__r) {
                        totalValue += invoiceLine.blng__balance__c; // This includes debit note allocations
                    }

                    System.debug('totalValue of invoice lines in wrapper: ' + totalValue);

                    if(wrapper.amountToApply >= totalValue) {
                        System.debug('Invoice is being paid in full, creating allocation for each line');

                        for(blng__InvoiceLine__c invoiceLine : wrapper.invoice.blng__InvoiceInvoiceLines__r) {
                            // Check if there are debit notes that need some a
                            if(invoiceLine.blng__Balance__c > invoiceLine.blng__BalancewithoutDebits__c) {
                                System.debug('Line has debit notes applied to it - creating allocation for debit note lines');
                                for(blng__DebitNoteAllocation__c debitAllocation : invoiceLineWithDebitNoteLineMap.get(invoiceLine.Id).blng__DebitNoteAllocations__r) {
                                    debitNoteAllocation.add(new blng__PaymentAllocationDebitNoteLine__c(
                                        blng__Amount__c = debitAllocation.blng__Balance__c,
                                        blng__Payment__c = wrapper.payment.Id,
                                        blng__InvoiceLine__c = invoiceLine.Id,
                                        blng__DebitNoteLine__c = debitAllocation.blng__DebitNoteLine__c,
                                        blng__DebitNoteAllocationId__c = debitAllocation.Id,
                                        blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                        blng__Notes__c = 'Created automatically by system'
                                    ));
                                }
                            }

                            paymentAllocationInvoiceLine.add(new blng__PaymentAllocationInvoiceLine__c(
                                blng__Amount__c = invoiceLine.blng__BalancewithoutDebits__c,
                                blng__InvoiceLine__c = invoiceLine.Id,
                                blng__Payment__c = wrapper.payment.Id,
                                blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                blng__Notes__c = 'Created automatically by system'
                            ));
                        }


                    } else {
                      
                        // weight each line
                        for(blng__InvoiceLine__c invoiceLine : wrapper.invoice.blng__InvoiceInvoiceLines__r) {
                            linePercentageMap.put(invoiceLine.Id, invoiceLine.blng__balance__c / totalValue);
                        }
                        System.debug('linePercentageMap: ' + linePercentageMap);
                        // Figure out amount for each line
                        for(blng__InvoiceLine__c invoiceLine : wrapper.invoice.blng__InvoiceInvoiceLines__r) {
                            Decimal currAmount = (linePercentageMap.get(invoiceLine.Id) * wrapper.amountToApply).setScale(2, RoundingMode.HALF_DOWN);
                            totalApplied += currAmount;
                            // Check if we have allocated more than we have available to apply - if so, adjust to max
                            if(totalApplied > wrapper.amountToApply) {
                                System.debug('Calculated amount is > amount to apply - re-adjusting amount for line: ' + invoiceLine.Id);
                                totalApplied -= currAmount; // remove last current amount, as it is changing
                                currAmount = wrapper.amountToApply - totalApplied; // set current amount to the difference
                                totalApplied += currAmount; // add back correct current amount
                                System.debug('line currAmount: ' + currAmount);
                            }
                            lineAmountMap.put(invoiceLine.Id, currAmount);
                        }
                        System.debug('lineAmountMap (init): ' + lineAmountMap);
                        // If we have money left, apply to the first line
                        // It is unlikely this should break, but possibly could if there are lots of lines with really small amounts
                        if(totalApplied < wrapper.amountToApply) {
//                            Decimal amountRemaining = wrapper.amountToApply - totalApplied;
//                            lineAmountMap.put(wrapper.invoice.blng__InvoiceInvoiceLines__r[0].Id, amountRemaining);

                            Decimal adjustedAmount = (wrapper.amountToApply - totalApplied) + lineAmountMap.get(wrapper.invoice.blng__InvoiceInvoiceLines__r[0].Id);
                            lineAmountMap.put(wrapper.invoice.blng__InvoiceInvoiceLines__r[0].Id, adjustedAmount);
                            System.debug('adjusting payment amount to ensure payment evenly applied: ' + adjustedAmount);

                        }
                            
                        System.debug('lineAmountMap: ' + lineAmountMap);
                        // Create allocation records
                        for(blng__InvoiceLine__c invoiceLine : wrapper.invoice.blng__InvoiceInvoiceLines__r) {
                            // Set amount to apply - could be reduced if this is greater than amount without debit notes
                            Decimal amountToApply = lineAmountMap.get(invoiceLine.Id);
                            System.debug('amountToApply: ' + amountToApply);

                            // If there are debit notes AND the amount to apply is greater than the core invoice line amount available, apply remaining to debit note line
                            if(amountToApply > invoiceLine.blng__BalancewithoutDebits__c && invoiceLine.blng__Debits__c > 0) {
                                System.debug('Line has debit notes applied to it - creating allocation for debit note lines');
                                Decimal debitLineAmountAvailable = amountToApply - invoiceLine.blng__BalancewithoutDebits__c;
                                amountToApply = Math.max(0, invoiceLine.blng__BalancewithoutDebits__c);
                                System.debug('amountToApply (updated): ' + amountToApply);
                                System.debug('debitLineAmountAvailable: ' + debitLineAmountAvailable);
                                for(blng__DebitNoteAllocation__c debitAllocation : invoiceLineWithDebitNoteLineMap.get(invoiceLine.Id).blng__DebitNoteAllocations__r) {
                                    Decimal debitNoteAllocationAmount = Math.min(debitLineAmountAvailable, debitAllocation.blng__Balance__c);
                                    System.debug('Applying allocation for debit note line in amount of ' + debitNoteAllocationAmount);
                                    debitNoteAllocation.add(new blng__PaymentAllocationDebitNoteLine__c(
                                        blng__Amount__c = debitNoteAllocationAmount,
                                        blng__Payment__c = wrapper.payment.Id,
                                        blng__InvoiceLine__c = invoiceLine.Id,
                                        blng__DebitNoteLine__c = debitAllocation.blng__DebitNoteLine__c,
                                        blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                        blng__DebitNoteAllocationId__c = debitAllocation.Id,
                                        blng__Notes__c = 'Created automatically by system'
                                    ));
                                    debitLineAmountAvailable = debitLineAmountAvailable - debitNoteAllocationAmount;
                                    if(debitLineAmountAvailable <= 0) { break; }
                                }
                            }
                            // It is possible there were only debit note applications
                            if(amountToApply > 0) {
                                paymentAllocationInvoiceLine.add(new blng__PaymentAllocationInvoiceLine__c(
                                    blng__Amount__c = amountToApply,
                                    blng__InvoiceLine__c = invoiceLine.Id,
                                    blng__Payment__c = wrapper.payment.Id,
                                    blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
                                    blng__Notes__c = 'Created automatically by system'
                                ));
                            }
                        }

                    } */
                }
                    

                allocations.paymentAllocationInvoiceLine = paymentAllocationInvoiceLine;
                allocations.paymentAllocationForDebitNoteLine = debitNoteAllocation;
            }

            return allocations;
        }

    } // END CLASS

    @TestVisible
    private static blng__PaymentAllocationDebitNoteLine__c createDebitNoteAllocation(
    Decimal applyAmount,
    Id paymentId,
    Id invoiceLineId,
    blng__DebitNoteAllocation__c debitAllocation
) {
    return new blng__PaymentAllocationDebitNoteLine__c(
        blng__Amount__c = applyAmount,
        blng__Payment__c = paymentId,
        blng__InvoiceLine__c = invoiceLineId,
        blng__DebitNoteLine__c = debitAllocation.blng__DebitNoteLine__c,
        blng__DebitNoteAllocationId__c = debitAllocation.Id,
        blng__Type__c = CPQ_Constants.ALLOCATION_STATUS_ALLOCATION,
        blng__Notes__c = 'Created automatically by system'
    );
}

}