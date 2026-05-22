public with sharing class UnallocateInvoiceHandler {
    public static void processInvoices(List<Id> invoiceIds, String billingrecord) {
        try {
            system.debug('Invoices from UnallocateInvoiceHandler:'+invoiceIds+'Billing Record:'+billingrecord);
           
             Map<String, List<SObject>> allocationsMap;
            // Fetch all allocations in a single call to reduce SOQL queries
            if (String.isBlank(billingrecord) || billingrecord.trim().toUpperCase().startsWith('INV')) {
                allocationsMap = queryAllocations(invoiceIds);
                system.debug('Invoice related allocation records Map : '+allocationsMap);
            } else {
                allocationsMap = queryAllocationsOfbillingRecord(invoiceIds, billingrecord);
                 system.debug('Billing records allocation Map1 : '+allocationsMap);
            }
           
            // Lists to store unallocation records and updates for bulk processing
            List<SObject> unallocationRecordsPhase1 = new List<SObject>();
            List<SObject> allocationsToUpdatePhase1 = new List<SObject>();
            
            // Unallocate Payments from Debit Notes
            for (Id invoiceId : invoiceIds) {
                system.debug('Phase 1 records process for Payment to Debit');
                processAllocations(invoiceId, 'PaymentDebitNote', allocationsMap, unallocationRecordsPhase1, allocationsToUpdatePhase1);
            }
            
            //execure insert
            executeBulkOperations(unallocationRecordsPhase1, allocationsToUpdatePhase1);
            
            // Clear lists before another insert
            unallocationRecordsPhase1.clear();
            allocationsToUpdatePhase1.clear();
            allocationsMap.clear();
            List<SObject> unallocationRecordsPhase2 = new List<SObject>();
            List<SObject> allocationsToUpdatePhase2 = new List<SObject>();
            
            //does it really required ?? one more soql for get allocations
            if (String.isBlank(billingrecord) || billingrecord.trim().toUpperCase().startsWith('INV')) {
                allocationsMap = queryAllocations(invoiceIds);
                system.debug('Invoice related allocation records Map : '+allocationsMap);
            } else {
                allocationsMap = queryAllocationsOfbillingRecord(invoiceIds, billingrecord);
                 system.debug('Billing records allocation Map1 : '+allocationsMap);
            }
            
            // Now safely unallocate Debit Notes and other types
            for (Id invoiceId : invoiceIds) {
                 system.debug('Phase 2 records process for Payment/Debit/credit to Invoice');
                processAllocations(invoiceId, 'DebitNote', allocationsMap, unallocationRecordsPhase2, allocationsToUpdatePhase2);
                processAllocations(invoiceId, 'CreditNote', allocationsMap, unallocationRecordsPhase2, allocationsToUpdatePhase2);
                processAllocations(invoiceId, 'Payment', allocationsMap, unallocationRecordsPhase2, allocationsToUpdatePhase2);
            }
            
            //execure final insert
            executeBulkOperations(unallocationRecordsPhase2, allocationsToUpdatePhase2);
           

        } catch (Exception e) {
            System.debug('Exception: ' + e.getMessage());
            Util.sendMail('salesforceCRM@valpak.com', 'Error updating Unallocation records:', e.getMessage());
        }
    }

    // Helper method to process allocations
    private static void processAllocations(
        Id invoiceId, 
        String allocationType, 
        Map<String, List<SObject>> allocationsMap, 
        List<SObject> unallocationRecords, 
        List<SObject> allocationsToUpdate
    ) {
        List<SObject> allocations = allocationsMap.get(invoiceId + '_' + allocationType);
        if (allocations == null || allocations.isEmpty()) return;

        for (SObject alloc : allocations) {
            if (alloc != null) {
                SObject unallocRecord = createUnallocationRecord(alloc, allocationType);
                unallocationRecords.add(unallocRecord);
                alloc.put('blng__Unallocated__c', true);  // Mark as unallocated
                // On DNA unallocate, when update allocation record unallocated to true, also need to update blng_Refunds__c field to match blng_Payments__c field
                if (alloc instanceof blng__DebitNoteAllocation__c) {
                    blng__DebitNoteAllocation__c dnAlloc = (blng__DebitNoteAllocation__c) alloc;
                    dnAlloc.blng__Refunds__c = dnAlloc.blng__Payments__c;
                }
                allocationsToUpdate.add(alloc);
            }
        }
    }

    // Fetch all allocation records in a single call to reduce queries
    private static Map<String, List<SObject>> queryAllocations(List<Id> invoiceIds) {
        Map<String, List<SObject>> allocationsMap = new Map<String, List<SObject>>();

        // Query all allocations at once
        List<blng__CreditNoteAllocation__c> creditAllocations = [
            SELECT Id, blng__Unallocated__c, blng__InvoiceLine__c, blng__CreditNoteLine__c, blng__Amount__c, 
                   blng__InvoiceLine__r.blng__Invoice__c
            FROM blng__CreditNoteAllocation__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE 
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
        ];
        system.debug('Credit Allocations Count'+creditAllocations.size() +'Allocations Records: '+creditAllocations);
        List<blng__DebitNoteAllocation__c> debitAllocations = [
            SELECT Id, blng__Unallocated__c, blng__InvoiceLine__c, blng__DebitNoteLine__c, blng__Amount__c,blng__DebitNote__c, blng__Refunds__c,blng__Payments__c,
                   blng__InvoiceLine__r.blng__Invoice__c, blng__PaymentAmount__c, blng__RefundAmount__c
            FROM blng__DebitNoteAllocation__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE 
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
        ];
         system.debug('Debit Allocations Count'+debitAllocations.size() +'Allocations Records: '+debitAllocations);
        List<blng__PaymentAllocationInvoiceLine__c> paymentAllocations = [
            SELECT Id, blng__Unallocated__c, blng__Payment__c, blng__InvoiceLine__c, blng__Amount__c, 
                   blng__InvoiceLine__r.blng__Invoice__c
            FROM blng__PaymentAllocationInvoiceLine__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE 
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
        ];
         system.debug('Payment Allocation Invoice Lines Count'+paymentAllocations.size() +'Allocations Records: '+paymentAllocations);
        List<blng__PaymentAllocationDebitNoteLine__c> paymentDebitNoteAllocations = [
            SELECT Id, blng__Unallocated__c, blng__Payment__c, blng__InvoiceLine__c, blng__Amount__c, blng__DebitNoteLine__c,blng__DebitNoteAllocationId__c,
                   blng__InvoiceLine__r.blng__Invoice__c
            FROM blng__PaymentAllocationDebitNoteLine__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE 
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
        ];
       system.debug('Payment Allocation Debit Lines Count'+paymentDebitNoteAllocations.size() +'Allocations Records: '+paymentDebitNoteAllocations);
        addToAllocationsMap(creditAllocations, allocationsMap, 'CreditNote');
        addToAllocationsMap(debitAllocations, allocationsMap, 'DebitNote');
        addToAllocationsMap(paymentAllocations, allocationsMap, 'Payment');
        addToAllocationsMap(paymentDebitNoteAllocations, allocationsMap, 'PaymentDebitNote');
system.debug('Allocation Map:'+allocationsMap);
        return allocationsMap;
    }

    private static void addToAllocationsMap(List<SObject> allocations, Map<String, List<SObject>> allocationsMap, String allocationType) {
    for (SObject alloc : allocations) {
        if (alloc == null) continue;

        SObject invoiceLine = alloc.getSObject('blng__InvoiceLine__r');
        if (invoiceLine == null) continue;

        Id invoiceId = (Id) invoiceLine.get('blng__Invoice__c');
        if (invoiceId == null) continue;

        //  map key with invoiceId and allocationType
        String mapKey = invoiceId + '_' + allocationType;

        // key  to track map population
        System.debug('Adding allocation to map with key: ' + mapKey);

        // Check if the map already contains the key; if not, create a new entry
        if (!allocationsMap.containsKey(mapKey)) {
            allocationsMap.put(mapKey, new List<SObject>());
        }

        // Add the current allocation to the list in the map
        allocationsMap.get(mapKey).add(alloc);
    }
}

    private static SObject createUnallocationRecord(SObject alloc, String allocationType) {
        SObject unallocRecord;

        if (allocationType == 'CreditNote') {
            unallocRecord = new blng__CreditNoteAllocation__c();
            unallocRecord.put('blng__CreditNoteLine__c', alloc.get('blng__CreditNoteLine__c'));
        } else if (allocationType == 'DebitNote') {
            unallocRecord = new blng__DebitNoteAllocation__c();
            unallocRecord.put('blng__DebitNoteLine__c', alloc.get('blng__DebitNoteLine__c'));
            unallocRecord.put('blng__DebitNote__c', alloc.get('blng__DebitNote__c'));//4/7 missing debit note on unallocation
            unallocRecord.put('blng__RefundAmount__c', alloc.get('blng__PaymentAmount__c'));
            unallocRecord.put('blng__Payments__c', alloc.get('blng__Payments__c'));
            unallocRecord.put('blng__Refunds__c', alloc.get('blng__Payments__c')); //this could be out of date based on unalloc of PADNL so use payment bc doing full unalloc of invoice

        } else if (allocationType == 'Payment') {
            unallocRecord = new blng__PaymentAllocationInvoiceLine__c();
            unallocRecord.put('blng__Payment__c', alloc.get('blng__Payment__c'));
        } else {
            unallocRecord = new blng__PaymentAllocationDebitNoteLine__c();
            unallocRecord.put('blng__DebitNoteLine__c', alloc.get('blng__DebitNoteLine__c'));
            unallocRecord.put('blng__Payment__c', alloc.get('blng__Payment__c'));
            System.debug('Updating External Id 1: '+alloc.get('blng__DebitNoteAllocationId__c'));
             // Set the DebitNoteAllocationId field for Payment Allocation (Debit Note Line)
            unallocRecord.put('blng__DebitNoteAllocationId__c', alloc.get('blng__DebitNoteAllocationId__c')); // Set the external ID field 
        }
    
        unallocRecord.put('blng__InvoiceLine__c', alloc.get('blng__InvoiceLine__c'));
        unallocRecord.put('blng__Type__c', 'Unallocation');
        unallocRecord.put('blng__Amount__c', alloc.get('blng__Amount__c'));
        return unallocRecord;
    }

    private static void executeBulkOperations(List<SObject> unallocationRecords, List<SObject> allocationsToUpdate) {
        if (!unallocationRecords.isEmpty()) {
            SBQQ.TriggerControl.disable();
            system.debug('Insert unallocation count'+unallocationRecords.size()+' Unallocation Records: '+unallocationRecords);
            insert unallocationRecords;
            SBQQ.TriggerControl.enable();
            system.debug('Insert Success: '+unallocationRecords.size());
        }

        if (!allocationsToUpdate.isEmpty()) {
            SBQQ.TriggerControl.disable();
            system.debug('Update allocation count'+allocationsToUpdate.size()+' allocation Records: '+allocationsToUpdate);
            update allocationsToUpdate;
            SBQQ.TriggerControl.enable();
            system.debug('Update Success: '+allocationsToUpdate.size());
        }
    }
    
     // Fetch all allocation records in a single call to reduce queries
    private static Map<String, List<SObject>> queryAllocationsOfbillingRecord(List<Id> invoiceIds, String billingrecord) {
        Map<String, List<SObject>> allocationsMap = new Map<String, List<SObject>>();

        // Query specific billing record allocations
        if (billingrecord.startsWithIgnoreCase('CN-')){
        List<blng__CreditNoteAllocation__c> creditAllocations = [
            SELECT Id, blng__Unallocated__c, blng__InvoiceLine__c, blng__CreditNoteLine__c, blng__Amount__c, 
                   blng__InvoiceLine__r.blng__Invoice__c
            FROM blng__CreditNoteAllocation__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE and blng__CreditNoteLine__r.blng__CreditNote__r.Name = :billingrecord
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
        ];
         addToAllocationsMap(creditAllocations, allocationsMap, 'CreditNote');
         system.debug('Credit Allocations Count'+creditAllocations.size() +'Allocations Records: '+creditAllocations);
        }
          if (billingrecord.startsWithIgnoreCase('DN-')){
        List<blng__DebitNoteAllocation__c> debitAllocations = [
            SELECT Id, blng__Unallocated__c, blng__InvoiceLine__c, blng__DebitNoteLine__c, blng__Amount__c,blng__DebitNote__c, blng__Refunds__c,blng__Payments__c,
                   blng__InvoiceLine__r.blng__Invoice__c, blng__PaymentAmount__c, blng__RefundAmount__c
            FROM blng__DebitNoteAllocation__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE 
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds  and blng__DebitNote__r.Name =:billingrecord
        ];
              
              List<blng__PaymentAllocationDebitNoteLine__c> paymentDebitNoteAllocations = [
                  SELECT Id, blng__Unallocated__c, blng__Payment__c, blng__InvoiceLine__c, blng__Amount__c, blng__DebitNoteLine__c,blng__DebitNoteAllocationId__c,
                  blng__InvoiceLine__r.blng__Invoice__c
                  FROM blng__PaymentAllocationDebitNoteLine__c
                  WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE and blng__DebitNoteLine__r.blng__DebitNote__r.Name = :billingrecord
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
              ];
              
              system.debug('Debit Allocations Count'+debitAllocations.size() +'Allocations Records: '+debitAllocations);
              system.debug('Payment Allocation Debit Lines Count'+paymentDebitNoteAllocations.size() +'Allocations Records: '+paymentDebitNoteAllocations);
              addToAllocationsMap(debitAllocations, allocationsMap, 'DebitNote');
              addToAllocationsMap(paymentDebitNoteAllocations, allocationsMap, 'PaymentDebitNote');
          }
        if (billingrecord.startsWithIgnoreCase('P-')){
        List<blng__PaymentAllocationInvoiceLine__c> paymentAllocations = [
            SELECT Id, blng__Unallocated__c, blng__Payment__c, blng__InvoiceLine__c, blng__Amount__c, 
                   blng__InvoiceLine__r.blng__Invoice__c
            FROM blng__PaymentAllocationInvoiceLine__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE and blng__Payment__r.Name = :billingrecord
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
        ];
            
    
         /*   List<blng__PaymentAllocationDebitNoteLine__c> paymentDebitNoteAllocations = [
            SELECT Id, blng__Unallocated__c, blng__Payment__c, blng__InvoiceLine__c, blng__Amount__c, blng__DebitNoteLine__c,blng__DebitNoteAllocationId__c,
                   blng__InvoiceLine__r.blng__Invoice__c
            FROM blng__PaymentAllocationDebitNoteLine__c
            WHERE blng__Type__c = 'Allocation' AND blng__Unallocated__c = FALSE and blng__Payment__r.Name = :billingrecord
                  AND blng__InvoiceLine__r.blng__Invoice__c IN :invoiceIds
        ];*/
            system.debug('Payment Allocation Invoice Lines Count'+paymentAllocations.size() +'Allocations Records: '+paymentAllocations);
            
            addToAllocationsMap(paymentAllocations, allocationsMap, 'Payment');
            
        }
    
        system.debug('Allocation Map:'+allocationsMap);
        return allocationsMap;
    }
}