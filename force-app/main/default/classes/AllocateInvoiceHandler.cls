public class AllocateInvoiceHandler {
    
    public static void processAllocationsFromJson(String jsonInput) {
       try {
          // System.debug('JSON input: ' + jsonInput);
         // string abc = '{"accounts":[{"accountId":"0010V00002M9a71QAB","payments":[{"Id":"a3yPm000002Lx0kIAC","clientId":"0010V00002M9a71QAB","name":"P-604655","recordDate":"2025-02-27","impactAmount":-141.75,"balance":141.75,"total":141.75}],"credits":[],"debits":[],"invoices":[{"Id":"a3mPm000000P45FIAS","Name":"INV-174855","invoiceDate":"2025-01-16","allocatePayments":"141.75","allocateCredits":0,"allocateDebits":0,"clientId":"0010V00002M9a71QAB","totalAmount":283.5,"balance":283.5}]},{"accountId":"0010V00002NCzYAQA1","payments":[],"credits":[{"Id":"a3YPm000001Ef5xMAC","clientId":"0010V00002NCzYAQA1","name":"CN-238213","recordDate":"2025-01-28","impactAmount":-418.5,"balance":418.5,"total":418.5}],"debits":[],"invoices":[{"Id":"a3mPm000000Th2tIAC","Name":"INV-186406","invoiceDate":"2025-02-12","allocatePayments":0,"allocateCredits":"418.5","allocateDebits":0,"clientId":"0010V00002NCzYAQA1","totalAmount":4600,"balance":4600}]}]}';
           Map<String, Object> jsonData = (Map<String, Object>) JSON.deserializeUntyped(jsonInput);
           if (jsonData == null || !jsonData.containsKey('accounts')) {
              // System.debug('No accounts found in the input JSON');
               return;
           }

           Object accountsObj = jsonData.get('accounts');
           if (accountsObj instanceof List<Object>) {
               List<AccountWrapper> accounts = new List<AccountWrapper>();

               // Loop through each account in JSON
               for (Object acc : (List<Object>) accountsObj) {
                   if (acc instanceof Map<String, Object>) {
                       AccountWrapper accountWrapper = new AccountWrapper();
                       accountWrapper.accountId = (String) ((Map<String, Object>) acc).get('accountId');

                       accountWrapper.debits = deserializeListOfDebits((List<Object>) ((Map<String, Object>) acc).get('debits'));
                       accountWrapper.credits = deserializeListOfCredits((List<Object>) ((Map<String, Object>) acc).get('credits'));
                       accountWrapper.invoices = deserializeListOfInvoices((List<Object>) ((Map<String, Object>) acc).get('invoices'));
                       accountWrapper.payments = deserializeListOfPayments((List<Object>) ((Map<String, Object>) acc).get('payments'));

                      // System.debug('Invoices before sorting for Account ' + accountWrapper.accountId + ': '
                               //     + JSON.serializePretty(accountWrapper.invoices));
                       accountWrapper.sortInvoicesByDate();
                      // System.debug('Invoices after sorting for Account ' + accountWrapper.accountId + ': '
                             //       + JSON.serializePretty(accountWrapper.invoices));

                       accounts.add(accountWrapper);
                   }
               }

               if (!accounts.isEmpty()) {
                   processAllocations(accounts);
                  
               }
           }
       } catch (Exception e) {
          // System.debug('Error processAllocations Method: ' + e.getMessage());
           Util.sendMail('salesforcecrm@valpak.com', 'Error updating allocation records:', e.getMessage());
       }
   }

   // Deserialize debits into List<DebitWrapper>
   
   private static List<DebitWrapper> deserializeListOfDebits(List<Object> debitsList) {
       List<DebitWrapper> debits = new List<DebitWrapper>();
       if (debitsList != null) {
           for (Object debit : debitsList) {
               if (debit instanceof Map<String, Object>) {
                   DebitWrapper debitWrapper = new DebitWrapper();
                   Map<String, Object> debitMap = (Map<String, Object>) debit;
                  
                   debitWrapper.Id = (String) debitMap.get('Id');
                   debitWrapper.clientId = (String) debitMap.get('clientId');
                   debitWrapper.name = (String) debitMap.get('name');
                   debitWrapper.recordDate = (String) debitMap.get('recordDate');
                   debitWrapper.impactAmount = parseDecimal(debitMap.get('impactAmount'));
                   debitWrapper.balance = parseDecimal(debitMap.get('balance'));
                   debitWrapper.total = parseDecimal(debitMap.get('total'));
                  
                   debits.add(debitWrapper);
               }
           }
       }
       return debits;
   }
   
    // Deserialize credits into List<CreditWrapper>
     
   private static List<CreditWrapper> deserializeListOfCredits(List<Object> creditsList) {
       List<CreditWrapper> credits = new List<CreditWrapper>();
       if (creditsList != null) {
           for (Object credit : creditsList) {
               if (credit instanceof Map<String, Object>) {
                   CreditWrapper creditWrapper = new CreditWrapper();
                   Map<String, Object> creditMap = (Map<String, Object>) credit;
                  
                   creditWrapper.Id = (String) creditMap.get('Id');
                   creditWrapper.clientId = (String) creditMap.get('clientId');
                   creditWrapper.name = (String) creditMap.get('name');
                   creditWrapper.recordDate = (String) creditMap.get('recordDate');
                   creditWrapper.impactAmount = parseDecimal(creditMap.get('impactAmount'));
                   creditWrapper.balance = parseDecimal(creditMap.get('balance'));
                   creditWrapper.total = parseDecimal(creditMap.get('total'));
                  
                   credits.add(creditWrapper);
               }
           }
       }
       return credits;
   }
   
   // Deserialize credits into List<CreditWrapper>
 
   private static List<PaymentWrapper> deserializeListOfPayments(List<Object> paymentList) {
       List<PaymentWrapper> payments = new List<PaymentWrapper>();
       if (paymentList != null) {
           for (Object payment : paymentList) {
               if (payment instanceof Map<String, Object>) {
                   PaymentWrapper paymentWrapper = new PaymentWrapper();
                   Map<String, Object> paymentMap = (Map<String, Object>) payment;
                  
                   paymentWrapper.Id = (String) paymentMap.get('Id');
                   paymentWrapper.clientId = (String) paymentMap.get('clientId');
                   paymentWrapper.name = (String) paymentMap.get('name');
                   paymentWrapper.recordDate = (String) paymentMap.get('recordDate');
                   paymentWrapper.impactAmount = parseDecimal(paymentMap.get('impactAmount'));
                   paymentWrapper.balance = parseDecimal(paymentMap.get('balance'));
                   paymentWrapper.total = parseDecimal(paymentMap.get('total'));
                  
                   payments.add(paymentWrapper);
               }
           }
       }
       return payments;
   }
   
   // Deserialize invoices into List<InvoiceWrapper>
   
   private static List<InvoiceWrapper> deserializeListOfInvoices(List<Object> invoicesList) {
       List<InvoiceWrapper> invoices = new List<InvoiceWrapper>();
       if (invoicesList != null) {
           for (Object invoice : invoicesList) {
               if (invoice instanceof Map<String, Object>) {
                   InvoiceWrapper invoiceWrapper = new InvoiceWrapper();
                   Map<String, Object> invoiceMap = (Map<String, Object>) invoice;
                  
                   invoiceWrapper.Id = (String) invoiceMap.get('Id');
                   invoiceWrapper.Name = (String) invoiceMap.get('Name');
                   invoiceWrapper.invoiceDate = (String) invoiceMap.get('invoiceDate');
                   invoiceWrapper.allocatePayments = parseDecimal(invoiceMap.get('allocatePayments'));
                   invoiceWrapper.allocateCredits = parseDecimal(invoiceMap.get('allocateCredits'));
                   invoiceWrapper.allocateDebits = parseDecimal(invoiceMap.get('allocateDebits'));
                   invoiceWrapper.clientId = (String) invoiceMap.get('clientId');
                   invoiceWrapper.totalAmount = parseDecimal(invoiceMap.get('totalAmount'));
                   invoiceWrapper.balance = parseDecimal(invoiceMap.get('balance'));
                  
                   invoices.add(invoiceWrapper);
               }
           }
       }
       return invoices;
   }
  
   // Helper method to parse decimals (supports String or Decimal)
  
   private static Decimal parseDecimal(Object value) {
       if (value instanceof String) {
           return Decimal.valueOf((String) value);
       } else if (value instanceof Decimal) {
           return (Decimal) value;
       }
       return 0;
   }
  
   // Wrapper classes for JSON mapping
   public class AccountWrapper {
       public String accountId;
       public List<DebitWrapper> debits = new List<DebitWrapper>();
       public List<CreditWrapper> credits = new List<CreditWrapper>();
       public List<PaymentWrapper> payments = new List<PaymentWrapper>();
       public List<InvoiceWrapper> invoices = new List<InvoiceWrapper>();
      
       // Sort invoices by invoiceDate (oldest to newest)
       public void sortInvoicesByDate() {
           if (invoices != null && !invoices.isEmpty()) {
               invoices.sort(new InvoiceDateComparator());
           }
       }
   }
  
   public class DebitWrapper {
       public String Id;
       public String clientId;
       public String name;
       public String recordDate;
       public Decimal impactAmount;
       public Decimal balance;
       public Decimal total;
   }
   
       public class CreditWrapper {
       public String Id;
       public String clientId;
       public String name;
       public String recordDate;
       public Decimal impactAmount;
       public Decimal balance;
       public Decimal total;
   }
  
       public class PaymentWrapper {
       public String Id;
       public String clientId;
       public String name;
       public String recordDate;
       public Decimal impactAmount;
       public Decimal balance;
       public Decimal total;
   }
   public class InvoiceWrapper {
       public String Id;
       public String Name;
       public String invoiceDate;
       public Decimal allocatePayments;
       public Decimal allocateCredits;
       public Decimal allocateDebits;
       public String clientId;
       public Decimal totalAmount;
       public Decimal balance;
   }
  
  // Custom Comparator for sorting invoice dates (Oldest to Newest - ascending)
   public class InvoiceDateComparator implements Comparator<InvoiceWrapper> {
       public Integer compare(InvoiceWrapper a, InvoiceWrapper b) {
           Date dateA = (a.invoiceDate != null) ? Date.valueOf(a.invoiceDate) : Date.today();
           Date dateB = (b.invoiceDate != null) ? Date.valueOf(b.invoiceDate) : Date.today();
          
           // Ascending order (Oldest to Newest)
           return dateA.daysBetween(dateA);
       }
   }
  

   // Method to process allocations for debits, credits, and payments
    @TestVisible
       private static void processAllocations(List<AccountWrapper> accounts) {
    
       // Step 1: Get invoices with balance > 0
       //List<InvoiceWrapper> invoicesWithBalance = accounts.getInvoicesWithBalance();
       
       // Step 2: Initialize maps for tracking balances
       Map<String, Decimal> invoiceLineToBalance = new Map<String, Decimal>();  // Tracks individual invoice line balance
       Map<String, Decimal> invoiceLineToBalanceWoDebits = new Map<String, Decimal>();  // Tracks individual invoice line balance without debits
       Map<String, Decimal> invoiceToBalance = new Map<String, Decimal>();  // Tracks invoice total balance
       Map<String, Decimal> invoiceTableToAllocate = new Map<String, Decimal>();  // Tracks available allocation amounts
       Map<String, Decimal> debitNoteToBalance = new Map<String, Decimal>();  // Tracks debit note balance EB added as wrapper balance can be outdated
       Map<String, Decimal> creditNoteToBalance = new Map<String, Decimal>();  // Tracks credit note balance EB added as wrapper balance can be outdated
       Map<String, Decimal> paymentToBalance = new Map<String, Decimal>();  // Tracks payment balance EB added as wrapper balance can be outdated
       Map<Id, Decimal> dnaToPayments = new map<Id, decimal>(); //dna allocation id with running payments sum field for updates
        //  Map<String, String> debitNoteToInvoiceLineMap = new Map<String, String>();  // Tracks Debit Note -> Invoice Line allocations EB not needed
        //   Map<String, String> creditNoteToInvoiceLineMap = new Map<String, String>();  // Tracks credit Note -> Invoice Line allocations EB not needed
       Map<Id, list<blng__InvoiceLine__c>> invToInvoiceLineMap = new Map<Id, list<blng__InvoiceLine__c>>(); //Invoice to Invoice line map EB added
       Map<Id, list<blng__DebitNoteAllocation__c>> invLineToDNAmap = new Map<Id, list<blng__DebitNoteAllocation__c>>(); //Invoice line to dba allocations with a balance (prior and to be created) EB added
       
           

       // Step 3: Query invoice lines in bulk (one query for all invoices)
           Set<String> invoiceIds = new Set<String>();
           Set<String> debitNoteIds = new Set<String>();
           Set<String> creditNoteIds = new Set<String>();
           Set<String> paymentIds = new Set<String>(); //EB added
           Map<Id, Id> debitNoteToDebitLineMap = new Map<Id, Id>();
          // Map<Id, Id> creditNoteToCreditLineMap = new Map<Id, Id>();
           Map<Id, List<Id>> creditNoteToCreditLineMap = new Map<Id, List<Id>>();
           for (AccountWrapper account : accounts) {
               for (InvoiceWrapper invoice : account.invoices) {
                   invoiceIds.add(invoice.Id);
               }
               for (DebitWrapper debit : account.debits) {
                   debitNoteIds.add(debit.Id);
               }
                   for (CreditWrapper credit : account.credits) {
                   creditNoteIds.add(credit.Id);
               }   
               //EB added for requery    
               for(PaymentWrapper payment : account.payments){
                   paymentIds.add(payment.Id);
               }
           }
           
           // Query Debit Note Lines
           
           for (blng__DebitNoteLine__c dnl : [
               SELECT Id, blng__DebitNote__c, blng__TotalAvailableForAllocation__c //EB add balance in case touched between job create and process. Only 1 line per DN   
               FROM blng__DebitNoteLine__c 
               WHERE blng__DebitNote__c IN :debitNoteIds
           ]) {
               debitNoteToDebitLineMap.put(dnl.blng__DebitNote__c, dnl.Id);
               debitNoteToBalance.put(dnl.blng__DebitNote__c, dnl.blng__TotalAvailableForAllocation__c);
           }
           
                // Query credit Note Lines
           
         /*  for (blng__CreditNoteLine__c cnl : [
               SELECT Id, blng__CreditNote__c, blng__Balance__c //EB add balance in case touched between job create and process. Only 1 line per CN   
               FROM blng__CreditNoteLine__c 
               WHERE blng__CreditNote__c IN :creditNoteIds
           ]) {
               creditNoteToCreditLineMap.put(cnl.blng__CreditNote__c, cnl.Id);
               creditNoteToBalance.put(cnl.blng__CreditNote__c, cnl.blng__Balance__c);
           }*/
           
           for (blng__CreditNoteLine__c cnl : [
               SELECT Id, blng__CreditNote__c, blng__Balance__c
               FROM blng__CreditNoteLine__c 
               WHERE blng__CreditNote__c IN :creditNoteIds
           ]) {
               if (!creditNoteToCreditLineMap.containsKey(cnl.blng__CreditNote__c)) {
                   creditNoteToCreditLineMap.put(cnl.blng__CreditNote__c, new List<Id>());
               }
               creditNoteToCreditLineMap.get(cnl.blng__CreditNote__c).add(cnl.Id);
               
               // Add balance **per line**, not per credit note
               creditNoteToBalance.put(cnl.Id, cnl.blng__Balance__c);
           }
         
           //EB query payments for latest balance in case touched between job create and process
           for (blng__Payment__c payment : [SELECT Id, blng__Balance__c FROM blng__Payment__c WHERE Id IN :paymentIds]){
               paymentToBalance.put(payment.Id, payment.blng__Balance__c);
           }

         
   // Bulk query to fetch invoice lines related to the selected invoices//exclude TradeBarter invoice lines
List<blng__InvoiceLine__c> invoiceLines = [
    SELECT Id, blng__Invoice__c, blng__Balance__c, blng__BalancewithoutDebits__c, blng__Invoice__r.blng__Balance__c  //EB add balance without debits and inv bal
    FROM blng__InvoiceLine__c 
    WHERE blng__Invoice__c IN :invoiceIds 
    AND ZVP_Product_Code__c <> 'TradeBarter' 
    AND blng__Balance__c <> 0 // changed from > 0 to <> 0 to include negative balances
    ORDER BY blng__Balance__c DESC
];

//EB Get any debit allocations with a balance on invoice lines and set invoice maps
Set<Id> dbInvLineIds = new Set<Id>();
Map<Id, blng__InvoiceLine__c> invoiceLineWithDebitNoteLineMap = new Map<Id, blng__InvoiceLine__c>();
for(blng__InvoiceLine__c invLine : invoiceLines){
    //invoice to balance maps - build this from sum of lines as will include trade and barter
    decimal invBal = 0;
    if(invoiceToBalance.containsKey(invLine.blng__Invoice__c)) invBal = invoiceToBalance.get(invLine.blng__Invoice__c);
    invBal += invLine.blng__Balance__c;
    invoiceToBalance.put(invLine.blng__Invoice__c, invBal);

    invoiceLineToBalance.put(invLine.Id, invLine.blng__Balance__c);
    invoiceLineToBalanceWoDebits.put(invLine.Id, invLine.blng__BalancewithoutDebits__c);

    //invoice to invoice line map
    List<blng__InvoiceLine__c> tempList = new List<blng__InvoiceLine__c>();
    if(invToInvoiceLineMap.containsKey(invLine.blng__Invoice__c)) tempList = invToInvoiceLineMap.get(invLine.blng__Invoice__c);
    tempList.add(invLine);
    invToInvoiceLineMap.put(invLine.blng__Invoice__c, tempList);

    // This line has debit notes — changed from > to <> to include negative balances
    if(invLine.blng__Balance__c != invLine.blng__BalancewithoutDebits__c){
        dbInvLineIds.add(invLine.Id);
    }
}

           // Step 4: Process all invoices - Debit note allocations first as need to insert for Ids for PADNL
           /*********************************** Debits ****************************************/
           for (AccountWrapper account : accounts) {
               
               for (InvoiceWrapper invoice : account.invoices) {
                   system.debug('invoice for DNA alloc loop: ' + invoice.Id);
                   // Decimal invoiceBalance = invoice.balance;//will be used for credit and pyments //EB use latest balance
                   Decimal invoiceBalance = 0;
                   if (invoiceToBalance.containsKey(invoice.Id)) {
                       invoiceBalance = invoiceToBalance.get(invoice.Id);
                   } else {
                       continue; //go to next invoice as this one is paid in full/ only has T&B lines for manual allocation
                   }
                   
                   Decimal remainingAmountToAllocateDebit = invoice.allocateDebits; // Start with full allocated amount
                   Decimal remainingAmountToAllocateCredit = invoice.allocateCredits; // Start with full allocated amount
                   Decimal remainingAmountToAllocatePayment = invoice.allocatePayments; // Start with full allocated amount
                   
                   // Step 6: Process debit notes (DNL) for each invoice
                   List<blng__DebitNoteAllocation__c> dnaAllocations = new List<blng__DebitNoteAllocation__c>();  // Collect DNA allocations to insert later
                   for (DebitWrapper debit : account.debits) {
                       system.debug('Enter in Debits..');
                       // Initialize the DNL running balance
                       Decimal dnlRunningBalance = debitNoteToBalance.get(debit.Id); //debit.balance; //EB get latest
                       
                       if (dnlRunningBalance <= 0) continue; // Skip fully used debit
                       
                       // Loop through invoice lines with balance
                       for (blng__InvoiceLine__c invLine : invToInvoiceLineMap.get(invoice.Id)) {
                           
                           Decimal invLineRunningBalance = invoiceLineToBalance.get(invLine.Id);
                           
                           if (remainingAmountToAllocateDebit <= 0) break;  // Stop if desired allocation is complete 
                           if (dnlRunningBalance <= 0) break; // DN used up EB
                           
                           // Determine allocation amount — always allow allocation for negative invoice balances
                           Decimal possibleAllocation = Math.min(dnlRunningBalance, remainingAmountToAllocateDebit);
                           Decimal allocationAmount = possibleAllocation;
                           
                           if (allocationAmount <= 0) continue;
                           
                           // Allocate the debit note balance to the invoice
                           blng__DebitNoteAllocation__c dna = new blng__DebitNoteAllocation__c();
                           dna.blng__InvoiceLine__c = invLine.Id; 
                           dna.blng__Amount__c = allocationAmount;
                           dna.blng__DebitNoteLine__c = debitNoteToDebitLineMap.get(debit.Id);
                           dna.blng__Type__c = 'Allocation';
                           dna.blng__DebitNote__c = debit.Id;
                           dnaAllocations.add(dna);
                           
                           // update debit note and remaining debit to allocate
                           dnlRunningBalance -= allocationAmount;
                           remainingAmountToAllocateDebit -= allocationAmount;
                           
                           // invoice and line balances — **always increase** by debit amount
                           invLineRunningBalance += allocationAmount;
                           invoiceBalance += allocationAmount;
                           
                           //EB update balance maps
                           debitNoteToBalance.put(debit.Id, dnlRunningBalance);
                           invoice.allocateDebits = remainingAmountToAllocateDebit;
                           invoiceLineToBalance.put(invLine.Id, invLineRunningBalance);
                           invoiceToBalance.put(invoice.Id, invoiceBalance);
                           
                           //add to invoice line set to get debit notes allocs
                           dbInvLineIds.add(invLine.Id);
                           
                       }//for (blng__InvoiceLine__c invLine : invoiceLines)
                   }//debit wrapper
                   
                   //insert new allocs
                   if (!dnaAllocations.isEmpty()) {
                       insert dnaAllocations;
                   }
                   
               } //invoice loop
           } //account loop
           
           
           //get allocs including prev inserted
           list<blng__DebitNoteAllocation__c> dnaList = new list<blng__DebitNoteAllocation__c>();
           if(dbInvLineIds.size() > 0) {
               dnaList = [
                   SELECT Id, blng__Amount__c, blng__Balance__c, blng__Payments__c, blng__Type__c, blng__Unallocated__c, blng__DebitNoteLine__c, blng__InvoiceLine__c,
                   blng__DebitNoteLine__r.Id, blng__DebitNoteLine__r.Name, blng__DebitNoteLine__r.blng__AvailableBalance__c,
                   blng__DebitNoteLine__r.blng__AvailableForPayment__c, blng__DebitNoteLine__r.blng__TotalAvailableForAllocation__c,
                   blng__DebitNote__r.Id
                   FROM blng__DebitNoteAllocation__c
                   WHERE blng__Unallocated__c = false
                   AND blng__Type__c = 'Allocation'
                   AND blng__InvoiceLine__c IN :dbInvLineIds
               ];
               
               for(blng__DebitNoteAllocation__c dna : dnaList){
                   system.debug('DNA with balance post DNA insert: ' + dna);
                   if(dna.blng__Payments__c == null){
                       dnaToPayments.put(dna.Id, 0);
                   } else{
                       dnaToPayments.put(dna.Id, dna.blng__Payments__c);
                   }
                   
                   list<blng__DebitNoteAllocation__c> tempList = new list<blng__DebitNoteAllocation__c>();
                   if(invLineToDNAmap.containsKey(dna.blng__InvoiceLine__c)) tempList = invLineToDNAmap.get(dna.blng__InvoiceLine__c);
                   tempList.add(dna);
                   invLineToDNAmap.put(dna.blng__InvoiceLine__c, tempList);
               }
               
           }
           
           

        /*********************************** Credits and Payments ****************************************/        
        for (AccountWrapper account : accounts) {
            
            for (InvoiceWrapper invoice : account.invoices) {
                system.debug('invoice for CN and payment loop: ' + invoice.Id);
                // Decimal invoiceBalance = invoice.balance;//will be used for credit and pyments //EB use latest balance
                Decimal invoiceBalance = 0;
                if(invoiceToBalance.containsKey(invoice.Id)){
                    invoiceBalance = invoiceToBalance.get(invoice.Id);
                } else{
                    continue; //go to next invoice as this one is paid in full/ only has T&B lines for manual allocation
                }
                Decimal remainingAmountToAllocateDebit = invoice.allocateDebits; // Start with full allocated amount
                Decimal remainingAmountToAllocateCredit = invoice.allocateCredits; // Start with full allocated amount
                Decimal remainingAmountToAllocatePayment = invoice.allocatePayments; // Start with full allocated amount  

                // Step 7: Process credit notes (CN) similarly
                List<blng__CreditNoteAllocation__c> creditAllocations = new List<blng__CreditNoteAllocation__c>();  // Collect Credit Note allocations
                for (CreditWrapper credit : account.credits) {
 //https://valpakitss.atlassian.net/browse/CRM-59712  - Logic has been chnaged to consider One CN- Multiple CLN
                    // Loop all credit lines under this credit note
                    for (Id cnLineId : creditNoteToCreditLineMap.get(credit.Id)) {
                        
                        Decimal cnRunningBalance = creditNoteToBalance.get(cnLineId);
                        
                        for (blng__InvoiceLine__c invLine : invToInvoiceLineMap.get(invoice.Id)) {
                            
                            Decimal invLineRunningBalance = invoiceLineToBalance.get(invLine.Id);
                            Decimal invRunningBalance = invoiceToBalance.get(invLine.blng__Invoice__c);
                            
                            Decimal maxAllocAmount = Math.min(invLineRunningBalance, invRunningBalance);
                            
                            Decimal amountAvailable = Math.min(cnRunningBalance, remainingAmountToAllocateCredit);
                            Decimal allocationAmount = Math.min(amountAvailable, maxAllocAmount);
                            
                            if (allocationAmount == 0) break;
                            
                            creditAllocations.add(new blng__CreditNoteAllocation__c(
                                blng__InvoiceLine__c = invLine.Id,
                                blng__Amount__c = allocationAmount,
                                blng__Type__c = 'Allocation',
                                blng__CreditNoteLine__c = cnLineId
                            ));
                            
                            // Update balances
                            cnRunningBalance -= allocationAmount;
                            remainingAmountToAllocateCredit -= allocationAmount;
                            invLineRunningBalance -= allocationAmount;
                            invRunningBalance -= allocationAmount;
                            
                            creditNoteToBalance.put(cnLineId, cnRunningBalance);
                            invoiceLineToBalance.put(invLine.Id, invLineRunningBalance);
                            invoiceToBalance.put(invoice.Id, invRunningBalance);
                            
                            if (cnRunningBalance <= 0) break;
                        }
                    }
                }

                // Step 8: Process payments and collect payment allocations
                List<blng__PaymentAllocationInvoiceLine__c> paymentAllocations = new List<blng__PaymentAllocationInvoiceLine__c>();  // Collect Payment allocations
                List<blng__PaymentAllocationDebitNoteLine__c> paymentDebitAllocations = new List<blng__PaymentAllocationDebitNoteLine__c>(); // Collect Payment debit allocations
                set<Id> dnaUpdateIdSet = new set<Id>();
                
                for (PaymentWrapper payment : account.payments) {
                    system.debug('Enter in Payments.. ' + payment.Id);
                    
                    //Initialize payment running balance
                    Decimal payRunningBalance = paymentToBalance.get(payment.Id); //payment.balance; EB get latest balance
                    
                    // Loop through invoice lines with balance > 0
                    for (blng__InvoiceLine__c invLine : invToInvoiceLineMap.get(invoice.Id)) {  // Loop through invoice lines first
                        
                        Decimal invLineRunningBalance = invoiceLineToBalance.get(invLine.Id);
                        Decimal invRunningBalance = invoiceToBalance.get(invLine.blng__Invoice__c);
                        Decimal invLineWoDebitsRunningBalance = invoiceLineToBalanceWoDebits.get(invLine.Id);
                        Decimal maxAllocAmount = Math.min(invLineRunningBalance,invRunningBalance ); //if invoice has negative lines then do not want to cause invoice balance to go below 0 EB
                            system.debug('invLineRunningBalance: ' + invLineRunningBalance);
                        system.debug('invLineWoDebitsRunningBalance: ' + invLineWoDebitsRunningBalance);
        
                        //Determine allocation amount EB
                        Decimal totalAvailable = Math.min(payRunningBalance, remainingAmountToAllocatePayment);
                        Decimal allocAmountBalance = Math.min(totalAvailable, maxAllocAmount); //AKA min amount between inv Line Balance, inv Balance, payment Balance, Desired payment Alloc Amount. 
                        if(allocAmountBalance == 0) break;

                        //try to pay off balance without debits first
                        if(invLineWoDebitsRunningBalance > 0){ //could have only debits left so check
                            Decimal allocationAmount = Math.min(invLineWoDebitsRunningBalance, allocAmountBalance);
                            paymentAllocations.add(new blng__PaymentAllocationInvoiceLine__c(
                                blng__InvoiceLine__c = invLine.Id,
                                blng__Amount__c = allocationAmount,
                                blng__Type__c = 'Allocation',
                                blng__Payment__c = payment.Id
                            ));
                                    
                            // Update balances       
                            payRunningBalance -= allocationAmount;
                            remainingAmountToAllocatePayment -= allocationAmount;
                            invLineRunningBalance -= allocationAmount;
                            invLineWoDebitsRunningBalance -= allocationAmount;
                            invoiceBalance -= allocationAmount;

                            paymentToBalance.put(payment.Id, payRunningBalance);
                            invoice.allocateCredits = remainingAmountToAllocateCredit;
                            invoiceLineToBalance.put(invLine.Id, invLineRunningBalance  );
                            invoiceLineToBalanceWoDebits.put(invLine.Id, invLineWoDebitsRunningBalance);
                            invoiceToBalance.put(invoice.Id, invoiceBalance );

                        }

                        //pay off any debit note allocations
                        if(invLineRunningBalance > invLineWoDebitsRunningBalance){

                            //loop DNAs with balance
                            for(blng__DebitNoteAllocation__c dna : invLineToDNAmap.get(invLine.Id)){
                                    maxAllocAmount = Math.min(invLineRunningBalance,invRunningBalance ); //if invoice has negative lines then do not want to cause invoice balance to go below 0 EB
                                    totalAvailable = Math.min(payRunningBalance, remainingAmountToAllocatePayment);
                                    allocAmountBalance = Math.min(totalAvailable, maxAllocAmount); //AKA min amount between inv Line Balance, inv Balance, payment Balance, Desired payment Alloc Amount
                                    if(allocAmountBalance == 0) break;

                                    Decimal dnaBalance = dna.blng__Balance__c;
                                    Decimal dnaPayments = dnaToPayments.get(dna.Id);
                                system.debug('dnaPayments: ' + dnaPayments);
                                    Decimal allocationAmount = Math.min(dnaBalance, allocAmountBalance);
                                system.debug('allocationAmount for padnl: ' + allocationAmount);

                                    blng__PaymentAllocationDebitNoteLine__c padnl = new blng__PaymentAllocationDebitNoteLine__c();
                                    padnl.blng__DebitNoteLine__c = dna.blng__DebitNoteLine__c;
                                    padnl.blng__Amount__c = allocationAmount;
                                    padnl.blng__Type__c = 'Allocation';
                                    padnl.blng__Payment__c = payment.Id;
                                    padnl.blng__InvoiceLine__c = invLine.Id;
                                    padnl.blng__DebitNoteAllocationId__c = dna.Id;                                   

                                //extId
                                paymentDebitAllocations.add(padnl);

                                // Update balances       
                                payRunningBalance -= allocationAmount;
                                remainingAmountToAllocatePayment -= allocationAmount;
                                invLineRunningBalance -= allocationAmount;
                                invLineWoDebitsRunningBalance -= allocationAmount;
                                invoiceBalance -= allocationAmount;
                                dnaPayments += allocationAmount;
                                system.debug('updated dnaPayments: ' + dnaPayments);

                                paymentToBalance.put(payment.Id, payRunningBalance);
                                invoice.allocateCredits = remainingAmountToAllocateCredit;
                                invoiceLineToBalance.put(invLine.Id, invLineRunningBalance  );
                                invoiceLineToBalanceWoDebits.put(invLine.Id, invLineWoDebitsRunningBalance);
                                invoiceToBalance.put(invoice.Id, invoiceBalance );
                                dnaToPayments.put(dna.Id, dnaPayments);

                                //add for update
                                dnaUpdateIdSet.add(dna.Id);
                                
                            }
                        }
                    }
                    
                        
                    
                }//Payment Wrapper

                // Step 9: Insert all allocations in bulk (avoid DML in loops)- why is this inside invoice loop? error all for single invoice?
        
                
                    if (!creditAllocations.isEmpty()) {
                        insert creditAllocations;
                    }
                    if (!paymentDebitAllocations.isEmpty()) {
                        insert paymentDebitAllocations;
                    }
                    if (!dnaUpdateIdSet.isEmpty()) {
                        List<blng__DebitNoteAllocation__c> dnaUpdates = new list<blng__DebitNoteAllocation__c>();
                        
                        for(blng__DebitNoteAllocation__c dnall : dnaList ){
                            if(dnaUpdateIdSet.contains(dnall.Id)){                        
                                Decimal payments = dnaToPayments.get(dnall.Id);
                                dnall.blng__Payments__c = payments;
                                system.debug('dna to update: ' + dnall.Id + ' payments: ' + dnall.blng__Payments__c);
                                dnaUpdates.add(dnall);
                            }
                        }
                        
                        SBQQ.TriggerControl.disable();
                        update dnaUpdates;
                        SBQQ.TriggerControl.enable();
                    }
                        
                    if (!paymentAllocations.isEmpty()) {
                        insert paymentAllocations;
                    }
                
                
            }//Invoices
       
        }//Accounts

    }//processAllocations



}