public class AllocationController {

     @AuraEnabled(cacheable=true)
    public static Map<String, List<Map<String, String>>> getFilterFieldOptions() {

      Map<String, List<Map<String, String>>> filterOptionsMap = new Map<String, List<Map<String, String>>>();

        // Fetch Franchise options (with ID, Name, and City)
        List<Account> franchises = [select id, ZVP_Franchise_Status__c, Name, ZVP_Franchise_Display_Name__c, 
                                         ZVP_Franchise_Using_Billing__c, ZVP_Quote_Price_Book__c, 
                                         ZVP_Primary_Franchise__c 
                                         from Account where 
                                         Type = 'Franchise' and ZVP_Quote_Price_Book__c <> null and ZVP_Primary_Franchise__c = null and (ZVP_Franchise_Using_Billing__c = true OR ZVP_Franchise_Status__c = 'Others' )
                                         Order by Name
                                        ];
        List<Map<String, String>> franchiseOptions = new List<Map<String, String>>();
        for (Account franchise : franchises) {
            Map<String, String> franchiseData = new Map<String, String>();
            franchiseData.put('Id', franchise.Id);
            franchiseData.put('Name', franchise.ZVP_Franchise_Display_Name__c);
            franchiseOptions.add(franchiseData);
                              }
        filterOptionsMap.put('franchise', franchiseOptions);

        // Fetch Client Name options (with ID and Name) - due to high volume filter field in lwc is not loading -- anything we can supress here? 
       /* List<Account> accounts = [select Id,Name 
                                  from Account where 
                                  Type='Client' and ZVP_Client_Franchise_Using_Billing__c = true and Name <> 'CCO Accounts Receivable' 
                                  order by Name limit 5];*/
        List<Map<String, String>> clientNameOptions = new List<Map<String, String>>();
       /* for (Account account : accounts) {
            Map<String, String> clientData = new Map<String, String>();
            clientData.put('Id', account.Id);
            clientData.put('Name', account.Name);
            clientNameOptions.add(clientData);
        }*/
        filterOptionsMap.put('clientName', clientNameOptions);

        // Fetch Assigned Rep options (with ID and Name)
        // Get users who are assigned to accounts where Billing_Account__c is true
        List<User> users = [SELECT Id, Name FROM User WHERE 
                            Id IN (SELECT ZVP_AR_Rep_Assigned__c FROM Account WHERE ZVP_Franchise_Using_Billing__c = true) AND IsActive = TRUE 
                            ORDER BY Name];
        List<Map<String, String>> assignedRepOptions = new List<Map<String, String>>();
        for (User user : users) {
            Map<String, String> userData = new Map<String, String>();
            userData.put('Id', user.Id);
            userData.put('Name', user.Name);
            assignedRepOptions.add(userData);
        }
        filterOptionsMap.put('assignedRep', assignedRepOptions);
        return filterOptionsMap;
    }
    
   

  
    //2/18 retrving unallocate data for the global screen unallocations
    
  @AuraEnabled
public static List<blng__Invoice__c> getUnallocateFilteredInvoices(
    List<String> franchiseIds, 
    String clientSearch,  // Single input for Client ID, Name, or Legacy ID
    String assignedRep, 
    String invoiceNumber, 
    Date fromDate, 
    Date toDate, 
    String type
) {
    Boolean isStandard = String.isNotBlank(type) && type == 'Standard';
    system.debug('getUnallocateFilteredInvoices Input varibales: '+isStandard+':'+franchiseIds+':'+clientSearch+':'+assignedRep+':'+invoiceNumber+':'+fromDate+':'+toDate);
    // Base query conditions
    List<String> conditions = new List<String>();
       if(type == 'Standard'){
            conditions.add(
                'ZVP_Franchise__c <> \'CCO Accounts Receivable\''
            );
        }
        else if(type == 'O&O CCO'){
            conditions.add(
                'ZVP_Franchise__c = \'CCO Accounts Receivable\''
            );
        }
         else if(type == 'Nonowned CCO' || type == 'FAD' ){
            conditions.add(
                'ZVP_Franchise__c = \'CCO Accounts Receivable\''
            );
        }
system.debug('Result from LWC: '+franchiseIds + 'Type: '+isStandard);
    // Franchise filtering
    if (franchiseIds != null && !franchiseIds.isEmpty()) {
        if (isStandard) {
            system.debug('conditions.add fro franchise '+franchiseIds);
            conditions.add('blng__Account__r.ZVP_Franchise__r.Id IN :franchiseIds');
        } else {
            conditions.add('Id IN (SELECT blng__Invoice__c FROM blng__InvoiceLine__c ' + 
                           'WHERE blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.Id IN :franchiseIds)');
        }
    }

    // Client search filter
    if (String.isNotBlank(clientSearch)) {
        String searchClientName = '%' + clientSearch + '%';
        if (isStandard) {
            conditions.add('(blng__Account__r.ZVP_External_ID__c = :clientSearch OR ' + 
                           'blng__Account__r.Name LIKE :searchClientName OR ' + 
                           'blng__Account__r.ZVP_Legacy_Acct_ID__c = :clientSearch)');
        } else {
            conditions.add('Id IN (SELECT blng__Invoice__c FROM blng__InvoiceLine__c ' +
                           'WHERE blng__OrderProduct__r.Order.Account.Name LIKE :searchClientName OR ' +
                           'blng__OrderProduct__r.Order.Account.ZVP_External_ID__c = :clientSearch OR ' +
                           'blng__OrderProduct__r.Order.Account.ZVP_Legacy_Acct_ID__c = :clientSearch)');
        }
    }

    // Assigned AR Rep filter
    if (String.isNotBlank(assignedRep)) {
        if (isStandard) {
            conditions.add('blng__Account__r.ZVP_Franchise__r.ZVP_AR_Rep_Assigned__c = :assignedRep');
        } else {
            conditions.add('Id IN (SELECT blng__Invoice__c FROM blng__InvoiceLine__c ' +
                           'WHERE blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.ZVP_AR_Rep_Assigned__c = :assignedRep)');
        }
    }
    //EC02. Allocation Screen Unallocate Billing Records
    Set<String> invoiceNamesFromAllocations = new Set<String>();
    if (String.isNotBlank(invoiceNumber)) {
        if (invoiceNumber.startsWith('P-')) {
            system.debug('Payment Record:'+invoiceNumber);
            for (blng__PaymentAllocationInvoiceLine__c alloc : [
                SELECT blng__InvoiceLine__r.blng__Invoice__r.Name 
                FROM blng__PaymentAllocationInvoiceLine__c 
                WHERE blng__Payment__r.Name = :invoiceNumber and blng__Type__c = 'Allocation' and blng__Unallocated__c = false
            ]) {
                invoiceNamesFromAllocations.add(alloc.blng__InvoiceLine__r.blng__Invoice__r.Name);
            }
            system.debug('Payment Invoice Name:'+invoiceNamesFromAllocations);
        }
        
        else if (invoiceNumber.startsWith('CN-')) {
            for (blng__CreditNoteAllocation__c alloc : [
                SELECT blng__InvoiceLine__r.blng__Invoice__r.Name 
                FROM blng__CreditNoteAllocation__c 
                WHERE blng__CreditNoteLine__r.blng__CreditNote__r.Name = :invoiceNumber and blng__Type__c = 'Allocation' and blng__Unallocated__c = false
            ]) {
                invoiceNamesFromAllocations.add(alloc.blng__InvoiceLine__r.blng__Invoice__r.Name);
            }
        } 
        else if (invoiceNumber.startsWith('DN-')) {
            for (blng__DebitNoteAllocation__c alloc : [
                SELECT blng__InvoiceLine__r.blng__Invoice__r.Name 
                FROM blng__DebitNoteAllocation__c 
                WHERE blng__DebitNote__r.Name = :invoiceNumber and blng__Type__c = 'Allocation' and blng__Unallocated__c = false
            ]) {
                invoiceNamesFromAllocations.add(alloc.blng__InvoiceLine__r.blng__Invoice__r.Name);
            }
        }
        else {
            // Direct invoice name match
            conditions.add('Name = :invoiceNumber');
        }
        
        if (!invoiceNamesFromAllocations.isEmpty()) {
            conditions.add('Name IN :invoiceNamesFromAllocations');
        }
        // incase no allocations for billing search
         else {
            // Direct invoice name match
            conditions.add('Name = :invoiceNumber');
        }
        
        
    }
    // Invoice number filter
   /* if (String.isNotBlank(invoiceNumber)) {
        conditions.add('Name = :invoiceNumber');
    }*/

    // Date range filters
    if (fromDate != null) {
        conditions.add('blng__InvoiceDate__c >= :fromDate');
    }
    if (toDate != null) {
        conditions.add('blng__InvoiceDate__c <= :toDate');
    }

    // Standard conditions
    //conditions.add('blng__Balance__c > 0'); we have to check balance != amount
    conditions.add('blng__InvoiceStatus__c = \'Posted\'');
  // conditions.add('blng__PaymentStatus__c  <> \'Unpaid\''); // Added this extra to include Partially Paid results as well
conditions.add('(blng__Debits__c > 0 OR blng__Credits__c > 0 OR blng__PaymentStatus__c <> \'Unpaid\')');
    // Construct final SOQL query
    String soql = 'SELECT Id, blng__InvoiceDate__c, Name, blng__Account__r.ZVP_Franchise__c, ' +
                  'blng__Account__r.Name, blng__Account__r.ZVP_External_ID__c, blng__Account__r.ZVP_Legacy_Acct_ID__c, ' +
                  'blng__Account__r.ZVP_AR_Rep_Assigned__c, blng__Account__r.Id, ZVP_Invoiced_Products__c, ' +
                  'ZVP_Earliest_Order_Product_Service_Date__c, blng__InvoiceStatus__c, blng__TotalAmount__c, ' +
                  'blng__Balance__c,(SELECT Id ,blng__OrderProduct__r.Order.Account.Name,blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.Name '+
                  'FROM blng__InvoiceInvoiceLines__r limit 1) FROM blng__Invoice__c WHERE blng__TotalAmount__c > 0 AND ' + String.join(conditions, ' AND ') + 
                  ' ORDER BY blng__InvoiceDate__c DESC Limit 1000'; // CPU exception so reduced the limit?

    System.debug('Generated SOQL: ' + soql);
    
    // Execute the query
    List<blng__Invoice__c> invoices = Database.query(soql);

    // **Filter out invoices where TotalAmount = Balance**
    //List<blng__Invoice__c> filteredInvoices = new List<blng__Invoice__c>();
    /*for (blng__Invoice__c inv : invoices) {
        if (inv.blng__TotalAmount__c != null && inv.blng__TotalAmount__c > 0 && inv.blng__Balance__c != null && 
            inv.blng__TotalAmount__c != inv.blng__Balance__c && inv.blng__Balance__c > 0) {
            filteredInvoices.add(inv);
        }
    }*/
       /* for (blng__Invoice__c inv : invoices) {
        if (inv.blng__TotalAmount__c != null && inv.blng__TotalAmount__c > 0 && inv.blng__Balance__c != null && 
            inv.blng__TotalAmount__c != inv.blng__Balance__c) {
            filteredInvoices.add(inv);
        }
    }*/

   // return filteredInvoices;
    return invoices;
}


//This is the method invoked from LWC:lwcAllocateView for Unallocate transactions
 @AuraEnabled
public static void unallocateInvoices(List<Id> invoiceIds, String billingrecord, Boolean runAsync) {
    if (runAsync) {
        System.debug('Running as Batch...');
        Database.executeBatch(new BatchUnallocateInvoices(invoiceIds, billingrecord), 10); 
    } else {
        System.debug('Running Synchronously...'+invoiceIds);
       UnallocateInvoiceHandler.processInvoices(invoiceIds, billingrecord); 
    }
}
    
    //This is the method invoked from LWC:lwcAllocateView for Unallocate transactions
 @AuraEnabled
public static void allocateAllTransactions(String jsonInput, Boolean runAsync) {
    if (runAsync) {
        System.debug('Running as Batch...');
        // call the batch
         Database.executeBatch(new BatchAllocateInvoices(jsonInput));
    } else {
        System.debug('Allocate Transactions Running Synchronously...'+jsonInput);
       AllocateInvoiceHandler.processAllocationsFromJson(jsonInput); 
    }
}
    
  
 
@AuraEnabled
public static List<Map<String, Object>> getPaymentDebitCreditAllTransactions(
    List<String> franchiseIds, 
    String clientSearch, 
    String assignedRep, 
    String batchId, 
    String billingName, 
    Date fromDate, 
    Date toDate, 
    String actionType,
    Id lastFetchedPaymentId,  
    Id lastFetchedCreditNoteId,  
    Id lastFetchedDebitNoteId  
) {
    List<Map<String, Object>> results = new List<Map<String, Object>>();
    // Convert lastFetched IDs to Id type
    Id lastFetchedPaymentIdId = (lastFetchedPaymentId != null) ? (Id)lastFetchedPaymentId : null;
    Id lastFetchedCreditNoteIdId = (lastFetchedCreditNoteId != null) ? (Id)lastFetchedCreditNoteId : null;
    Id lastFetchedDebitNoteIdId = (lastFetchedDebitNoteId != null) ? (Id)lastFetchedDebitNoteId : null;
    
   system.debug('RecordIds...'+lastFetchedPaymentId+lastFetchedCreditNoteId+lastFetchedDebitNoteId);
    // Defining a constant for max records per type (to keep the total under 50,000 == 16666)
    Integer maxRecordsPerType = 5000;
   // Check if billingName is provided
if (String.isBlank(billingName)) {
    // If no billingName is provided, run all queries
    String paymentQuery = 'SELECT Id, CreatedDate, Name, blng__Account__r.Id, blng__Account__r.Name, ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name, ' +
                          'ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c,ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, blng__Account__r.ZVP_External_ID__c, blng__Account__r.ZVP_Legacy_Acct_ID__c, ' +
                          'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c, blng__ImpactAmount__c, blng__Balance__c, blng__Amount__c, blng__PaymentDate__c, ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c, ' +
                          'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_Clipp_Business_Id__c,ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Consent_Internal_Notes__c FROM blng__Payment__c';
    results.addAll(runQuery(paymentQuery, franchiseIds, clientSearch, assignedRep, batchId, billingName, fromDate, toDate, actionType, 'Payment', maxRecordsPerType, lastFetchedPaymentId));

    String creditQuery = 'SELECT Id, CreatedDate, Name, blng__Account__r.Id, blng__Account__r.Name, ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name, ' +
                         'ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, blng__Account__r.ZVP_External_ID__c, blng__Account__r.ZVP_Legacy_Acct_ID__c, ' +
                         'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c, blng__ImpactAmount__c, blng__Balance__c, blng__TotalAmount__c, blng__CreditNoteDate__c, ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c, ' +
                         'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_Clipp_Business_Id__c FROM blng__CreditNote__c';
    results.addAll(runQuery(creditQuery, franchiseIds, clientSearch, assignedRep, batchId, billingName, fromDate, toDate, actionType, 'Credit Note', maxRecordsPerType, lastFetchedCreditNoteId));

    String debitQuery = 'SELECT Id, CreatedDate, Name, blng__Account__r.Id, blng__Account__r.Name, ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name, ' +
                        'ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, blng__Account__r.ZVP_External_ID__c, blng__Account__r.ZVP_Legacy_Acct_ID__c, ' +
                        'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c, blng__ImpactAmount__c, blng__Balance__c, blng__TotalAmount__c, blng__DebitNoteDate__c, ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c, ' +
                        'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_Clipp_Business_Id__c FROM blng__DebitNote__c';
    results.addAll(runQuery(debitQuery, franchiseIds, clientSearch, assignedRep, batchId, billingName, fromDate, toDate, actionType, 'Debit Note', maxRecordsPerType, lastFetchedDebitNoteId));

} else {
    // Split the billingName by commas and identify types
    Set<String> billingNamesSet = new Set<String>(billingName.split(','));

    // Determine which types to query
    Boolean shouldQueryPayment = false;
    Boolean shouldQueryCreditNote = false;
    Boolean shouldQueryDebitNote = false;

    for (String name : billingNamesSet) {
        name = name.trim(); // Remove leading/trailing whitespace

        // Check for Payment, Credit Note, and Debit Note
        if (name.startsWith('P-')) {
            shouldQueryPayment = true;
        } else if (name.startsWith('CN-')) {
            shouldQueryCreditNote = true;
        } else if (name.startsWith('DN-')) {
            shouldQueryDebitNote = true;
        }
    }

    // Execute the queries based on identified types
    if (shouldQueryPayment) {
        String paymentQuery = 'SELECT Id, CreatedDate, Name, blng__Account__r.Id, blng__Account__r.Name, ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name, ' +
                              'ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c,ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, blng__Account__r.ZVP_External_ID__c, blng__Account__r.ZVP_Legacy_Acct_ID__c, ' +
                              'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c, blng__ImpactAmount__c, blng__Balance__c, blng__Amount__c, blng__PaymentDate__c, ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c, ' +
                              'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_Clipp_Business_Id__c,ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Consent_Internal_Notes__c FROM blng__Payment__c';
        results.addAll(runQuery(paymentQuery, franchiseIds, clientSearch, assignedRep, batchId, billingName, fromDate, toDate, actionType, 'Payment', maxRecordsPerType, lastFetchedPaymentId));
    }

    if (shouldQueryCreditNote) {
        String creditQuery = 'SELECT Id, CreatedDate, Name, blng__Account__r.Id, blng__Account__r.Name, ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name, ' +
                             'ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, blng__Account__r.ZVP_External_ID__c, blng__Account__r.ZVP_Legacy_Acct_ID__c, ' +
                             'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c, blng__ImpactAmount__c, blng__Balance__c, blng__TotalAmount__c, blng__CreditNoteDate__c, ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c, ' +
                             'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_Clipp_Business_Id__c FROM blng__CreditNote__c';
        results.addAll(runQuery(creditQuery, franchiseIds, clientSearch, assignedRep, batchId, billingName, fromDate, toDate, actionType, 'Credit Note', maxRecordsPerType, lastFetchedCreditNoteId));
    }

    if (shouldQueryDebitNote) {
        String debitQuery = 'SELECT Id, CreatedDate, Name, blng__Account__r.Id, blng__Account__r.Name, ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name, ' +
                            'ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c, blng__Account__r.ZVP_External_ID__c, blng__Account__r.ZVP_Legacy_Acct_ID__c, ' +
                            'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c, blng__ImpactAmount__c, blng__Balance__c, blng__TotalAmount__c, blng__DebitNoteDate__c, ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c, ' +
                            'ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_Clipp_Business_Id__c FROM blng__DebitNote__c';
        results.addAll(runQuery(debitQuery, franchiseIds, clientSearch, assignedRep, batchId, billingName, fromDate, toDate, actionType, 'Debit Note', maxRecordsPerType, lastFetchedDebitNoteId));
    }
}

    return results;
}

private static List<Map<String, Object>> runQuery(
    String baseQuery,
    List<String> franchiseIds,
    String clientSearch,
    String assignedRep,
    String batchId,
    String name,
    Date fromDate,
    Date toDate,
    String actionType,
    String trans,
    Integer maxRecordsPerType,
    Id lastRecordId    
) {
    List<String> conditions = new List<String>();
    
    Boolean isStandard = String.isNotBlank(actionType) && actionType == 'Standard';
    
    //conditions.add('blng__Balance__c > 0'); // bring all payment/credit/debit balance > 0
if (actionType == 'Standard') {
       maxRecordsPerType = 2000;
   }
   else{
       maxRecordsPerType = 50;
   }
     // Action Type Filters
     if (actionType == 'Standard') {
        conditions.add('blng__Account__r.ZVP_Franchise__r.Name <> \'CCO Accounts Receivable\'');
            } else if (actionType == 'O&O CCO') {
                String core = '(' +
                    'blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\' ' +
                    'AND ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c = false ' +
                    'AND ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c = \'Owned & Operated\'' +
                ')';
                //Non standard open AR allow CN and payments direct on CCO AR account where inbound queue is null then include AKA match DN logic
                conditions.add('(' + core + ' OR (ZVP_Source_Inbound_Queue__r.Id = null AND blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\'))');
               /* if (baseQuery.contains('FROM blng__DebitNote__c')) {
                    conditions.add('(' + core + ' OR (ZVP_Source_Inbound_Queue__r.Id = null AND blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\'))');
                } else {
                    conditions.add(core);
                }*/
            } else if (actionType == 'Nonowned CCO') {
                String core = '(' +
                    'blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\' ' +
                    'AND ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c = false ' +
                    'AND ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c = \'Others\'' +
                ')';
               conditions.add('(' + core + ' OR (ZVP_Source_Inbound_Queue__r.Id = null AND blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\'))');
                /*if (baseQuery.contains('FROM blng__DebitNote__c')) {
                    conditions.add('(' + core + ' OR (ZVP_Source_Inbound_Queue__r.Id = null AND blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\'))');
                } else {
                    conditions.add(core);
                }*/
                    } else if (actionType == 'FAD') {
                        String core = '(' +
                            'blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\' ' +
                            'AND ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Id <> null ' +
                            'AND ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c = true' +
                        ')';
                    conditions.add('(' + core + ' OR (ZVP_Source_Inbound_Queue__r.Id = null AND blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\'))');
                       /* if (baseQuery.contains('FROM blng__DebitNote__c')) {
                            conditions.add('(' + core + ' OR (ZVP_Source_Inbound_Queue__r.Id = null AND blng__Account__r.ZVP_Franchise__r.Name = \'CCO Accounts Receivable\'))');
                        } else {
                            conditions.add(core);
                        }*/
                    }
    // Franchise Filtering
    if (franchiseIds != null && !franchiseIds.isEmpty() && actionType == 'Standard') {
        conditions.add('blng__Account__r.ZVP_Franchise__r.Id IN :franchiseIds');
    }
    
      if (franchiseIds != null && !franchiseIds.isEmpty() && actionType <> 'Standard') {
        conditions.add('ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Franchise__r.Id IN :franchiseIds');
    }
    
    
    system.debug('Billing Client Serach..'+clientSearch);
    
          // Client Search Filter
        if (String.isNotBlank(clientSearch) && actionType == 'Standard') {
            String searchClientName = '%' + clientSearch + '%';
            String escapedClientSearch = String.escapeSingleQuotes(clientSearch);
            String escapedSearchClientName = String.escapeSingleQuotes(searchClientName);
        
            conditions.add('(blng__Account__r.ZVP_External_ID__c = \'' + escapedClientSearch + '\' OR ' + 
                           'blng__Account__r.Name LIKE \'' + escapedSearchClientName + '\' OR ' + 
                           'blng__Account__r.ZVP_Legacy_Acct_ID__c = \'' + escapedClientSearch + '\')');
        }
                else if (String.isNotBlank(clientSearch) && actionType <> 'Standard') {
                String searchClientName = '%' + clientSearch + '%';
                String escapedClientSearch = String.escapeSingleQuotes(clientSearch);
                String escapedSearchClientName = String.escapeSingleQuotes(searchClientName);
            
                conditions.add(
                    '(ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c = \'' + escapedClientSearch + 
                    '\' OR ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name LIKE \'' + escapedSearchClientName + 
                    '\' OR ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c = \'' + escapedClientSearch + '\')'
                );
            }
    // Assigned AR Rep Filter
    if (String.isNotBlank(assignedRep) && actionType == 'Standard') {
        conditions.add('blng__Account__r.ZVP_Franchise__r.ZVP_AR_Rep_Assigned__c = :assignedRep'); 
    }
    else if(String.isNotBlank(assignedRep) && actionType <> 'Standard') {
        conditions.add('ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Franchise__r.ZVP_AR_Rep_Assigned__c = :assignedRep'); 
    }
     // Assigned AR Rep filter

    
    // Billing Record Filter
   /*if (String.isNotBlank(name)) {
        conditions.add('Name = :name');
    }*/
    // EC03. Allocation Screen Open AR Enhancements
   if (String.isNotBlank(name)) {
        Set<String> paymentNames = new Set<String>();
        Set<String> creditNoteNames = new Set<String>();
        Set<String> debitNoteNames = new Set<String>();
        
        for (String n : name.split(',')) {
            String trimmed = n.trim();
            if (trimmed.startsWith('P-')) {
                paymentNames.add(trimmed);
            } else if (trimmed.startsWith('CN-')) {
                creditNoteNames.add(trimmed);
            } else if (trimmed.startsWith('DN-')) {
                debitNoteNames.add(trimmed);
            }
        }
        
        // Add appropriate condition based on `trans`
        if (trans == 'Payment' && !paymentNames.isEmpty()) {
            conditions.add('Name IN :paymentNames');
        } else if (trans == 'Credit Note' && !creditNoteNames.isEmpty()) {
            conditions.add('Name IN :creditNoteNames');
        } else if (trans == 'Debit Note' && !debitNoteNames.isEmpty()) {
            conditions.add('Name IN :debitNoteNames');
        }
    }

    // Date Range Filters
    if (baseQuery.contains('FROM blng__Payment__c')) {
              
        if (fromDate != null) conditions.add('blng__PaymentDate__c >= :fromDate');
        if (toDate != null) conditions.add('blng__PaymentDate__c <= :toDate');
        conditions.add('blng__Balance__c > 0'); 
    } else if (baseQuery.contains('FROM blng__CreditNote__c')) {
        if (fromDate != null) conditions.add('blng__CreditNoteDate__c >= :fromDate');
        if (toDate != null) conditions.add('blng__CreditNoteDate__c <= :toDate');
        conditions.add('blng__Balance__c > 0'); 
    } else if (baseQuery.contains('FROM blng__DebitNote__c')) {
        if (fromDate != null) conditions.add('blng__DebitNoteDate__c >= :fromDate');
        if (toDate != null) conditions.add('blng__DebitNoteDate__c <= :toDate');
        conditions.add('blng__TotalAvailableForAllocation__c > 0'); 
    }

    // Batch Id Filter
    if (String.isNotBlank(batchId)) {
        conditions.add('ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c = :batchId');
    }
     // Last Fetched Id Filter for Payment, Credit Note, Debit Note (Separate for each)
     system.debug('Last Record Date:'+lastRecordId);
   if (trans == 'Payment' && lastRecordId != null) {
       //conditions.add('Id > :lastRecordId');
        conditions.add('Id > :lastRecordId'); // Fetch older records
           system.debug('Payment Id > :lastRecordId...');
    } 
    if (trans == 'Credit Note' && lastRecordId != null) {
        conditions.add('Id > :lastRecordId');
         system.debug('Credit Id > :lastRecordId...');
    }
    if (trans == 'Debit Note' && lastRecordId != null) {
        conditions.add('Id > :lastRecordId');
         system.debug('Debit Id > :lastRecordId...');
    }
      conditions.add('blng__Status__c = \'Posted\''); //4/7 on;y poseted billing records

    
    if (!conditions.isEmpty()) {
        baseQuery += ' WHERE ' + String.join(conditions, ' AND ');
        System.debug('Final Query: ' + baseQuery);
        baseQuery += ' ORDER BY Id ASC';  // Order by CreatedDate descending - but still there would be a mismatch on results since these are separate object queries
        //baseQuery += ' LIMIT :maxRecordsPerType';  // Apply limit
    }
    // Initialize new last fetched ID for each transaction type
    Id newLastFetchedPaymentId;
    Id newLastFetchedCreditNoteId;
    Id newLastFetchedDebitNoteId;

    List<sObject> records = Database.query(baseQuery+ ' LIMIT 500');
   // List<sObject> records = Database.query(baseQuery);
    List<Map<String, Object>> recordMaps = new List<Map<String, Object>>();
    
   // Get the last record ID in the result set
    sObject lastRecord = records.isEmpty() ? null : records[records.size() - 1];

   

    // Set the LastFetchedId based on the last record
    if (lastRecord != null) {
        if (trans == 'Payment') {
            newLastFetchedPaymentId = (Id)lastRecord.get('Id');
        } else if (trans == 'Credit Note') {
            newLastFetchedCreditNoteId = (Id)lastRecord.get('Id');
        } else if (trans == 'Debit Note') {
            newLastFetchedDebitNoteId = (Id)lastRecord.get('Id');
        }
    }


    for (sObject record : records) {
        Map<String, Object> recordMap = (Map<String, Object>)JSON.deserializeUntyped(JSON.serialize(record));
        recordMap.put('Type', trans);  // Tag the transaction type (Payment, Credit Note, or Debit Note)
        recordMap.put('Id', record.Id);  // Add record Id for reference
        recordMap.put('LastFetchedPaymentId', newLastFetchedPaymentId);  // Add LastFetchedId for Payment
        recordMap.put('LastFetchedCreditNoteId', newLastFetchedCreditNoteId);  // Add LastFetchedId for Credit Note
        recordMap.put('LastFetchedDebitNoteId', newLastFetchedDebitNoteId);  // Add LastFetchedId for Debit Note
        recordMaps.add(recordMap);
    }
    
    
    return recordMaps;
}

    
@AuraEnabled
public static List<blng__Invoice__c> getRelatedInvoices(List<Id> accountIds, String invoiceName, Date fromDate, Date toDate, string actionType) {
    if (accountIds == null || accountIds.isEmpty()) {
        return new List<blng__Invoice__c>(); // Return empty list if no accounts provided
    }
     List<String> conditions = new List<String>();
    String query;
    Boolean isStandard = String.isNotBlank(actionType) && actionType == 'Standard';
    // Remove duplicates using a Set
    Set<Id> uniqueAccountIds = new Set<Id>(accountIds);

    // Build the SOQL query dynamically
    system.debug('Action Type: '+actionType);
    if(actionType == 'Standard')
    {
  query = 'SELECT Id, blng__InvoiceDate__c, Name, blng__Account__r.ZVP_Franchise__c, ' +
                   'blng__Account__r.Name, blng__Account__r.ZVP_External_ID__c, ' +
                   'blng__Account__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_AR_Rep_Assigned__c, ' +
                   'blng__Account__r.Id, ZVP_Invoiced_Products__c, ' +
                   'ZVP_Earliest_Order_Product_Service_Date__c, blng__InvoiceStatus__c, ' +
                   'blng__TotalAmount__c, blng__Balance__c,ZVP_Contract_Numbers__c, ' +
                   '(SELECT Id ,blng__OrderProduct__r.Order.Account.Name,blng__OrderProduct__r.Order.Account.Id FROM blng__InvoiceInvoiceLines__r limit 1) '+
                   'FROM blng__Invoice__c WHERE blng__Account__r.Id IN :uniqueAccountIds AND blng__Balance__c <> 0 AND blng__InvoiceStatus__c  = \'Posted\'';
   }
   else{
      /* query = 'SELECT Id, blng__InvoiceDate__c, Name, blng__Account__r.ZVP_Franchise__c, ' +
                   'blng__Account__r.Name, blng__Account__r.ZVP_External_ID__c, ' +
                   'blng__Account__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_AR_Rep_Assigned__c, ' +
                   'blng__Account__r.Id, ZVP_Invoiced_Products__c, ' +
                   'ZVP_Earliest_Order_Product_Service_Date__c, blng__InvoiceStatus__c, ' +
                   'blng__TotalAmount__c, blng__Balance__c, ' +
                   '(SELECT Id ,blng__OrderProduct__r.Order.Account.Name,blng__OrderProduct__r.Order.Account.Id FROM blng__InvoiceInvoiceLines__r where blng__OrderProduct__r.Order.Account.Id IN :uniqueAccountIds limit 1) '+
                   'FROM blng__Invoice__c WHERE blng__Balance__c > 0 AND blng__InvoiceStatus__c  = \'Posted\' AND Id IN (SELECT blng__Invoice__c FROM blng__InvoiceLine__c '+
                    'WHERE blng__OrderProduct__r.Order.Account.Id IN :uniqueAccountIds)';*/
        query = 'SELECT Id, blng__InvoiceDate__c, Name, blng__Account__r.ZVP_Franchise__c, ' +
                   'blng__Account__r.Name, blng__Account__r.ZVP_External_ID__c, ' +
                   'blng__Account__r.ZVP_Legacy_Acct_ID__c, blng__Account__r.ZVP_AR_Rep_Assigned__c, ' +
                   'blng__Account__r.Id, ZVP_Invoiced_Products__c, ' +
                   'ZVP_Earliest_Order_Product_Service_Date__c, blng__InvoiceStatus__c, ' +
                   'blng__TotalAmount__c, blng__Balance__c,ZVP_Contract_Numbers__c, ' +
                   '(SELECT Id ,blng__OrderProduct__r.Order.Account.Name,blng__OrderProduct__r.Order.Account.Id FROM blng__InvoiceInvoiceLines__r limit 1) '+
                   'FROM blng__Invoice__c WHERE blng__Account__r.Id IN :uniqueAccountIds AND blng__Balance__c <> 0 AND blng__InvoiceStatus__c  = \'Posted\'';
    }

    // Add additional filters if provided
    if (invoiceName != null && invoiceName.trim() != '') {
        query += ' AND Name = :invoiceName'; // Exact match for Invoice Name
    }
    
    if (fromDate != null) {
        query += ' AND blng__InvoiceDate__c >= :fromDate';
    }

    if (toDate != null) {
        query += ' AND blng__InvoiceDate__c <= :toDate';
    }
     query += ' LIMIT 50000'; // 
    system.debug('Final Query for invoices: '+query);
    
    List<blng__Invoice__c> invoices = Database.query(query);
    return invoices;
}

 @AuraEnabled(cacheable=true)
    public static sObject getBillingRecord(Id recordId, String objectApiName) {
        if (objectApiName == 'blng__Payment__c') {
            return [
                SELECT Id, Name,
                       blng__Account__r.ZVP_Franchise__r.Name,
                       ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c,
                       ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
                       ZVP_Source_Inbound_Queue__c
                FROM blng__Payment__c
                WHERE Id = :recordId
            ];
        } else if (objectApiName == 'blng__CreditNote__c') {
            return [
                SELECT Id, Name,
                       blng__Account__r.ZVP_Franchise__r.Name,
                       ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c,
                       ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
                       ZVP_Source_Inbound_Queue__c
                FROM blng__CreditNote__c
                WHERE Id = :recordId
            ];
        } else if (objectApiName == 'blng__DebitNote__c') {
            return [
                SELECT Id, Name,
                       blng__Account__r.ZVP_Franchise__r.Name,
                       ZVP_Source_Inbound_Queue__r.ZVP_Is_FAD__c,
                       ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
                       ZVP_Source_Inbound_Queue__c
                FROM blng__DebitNote__c
                WHERE Id = :recordId
            ];
        }
        return null;
    }


}