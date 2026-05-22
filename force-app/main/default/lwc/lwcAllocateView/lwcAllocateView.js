import { LightningElement,track ,wire,api} from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getFilterFieldOptions from '@salesforce/apex/AllocationController.getFilterFieldOptions';
import getUnallocateFilteredInvoices from '@salesforce/apex/AllocationController.getUnallocateFilteredInvoices';
import getStandardAllocateTransactions from '@salesforce/apex/AllocationController.getPaymentDebitCreditAllTransactions';
import getRelatedInvoices from '@salesforce/apex/AllocationController.getRelatedInvoices';
import allocateAll from '@salesforce/apex/AllocationController.allocateAllTransactions';
import LightningConfirm from 'lightning/confirm';
import CreatedDate from '@salesforce/schema/Account.CreatedDate';
import { CurrentPageReference } from 'lightning/navigation';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi';
import getBillingRecord from '@salesforce/apex/AllocationController.getBillingRecord';
import PAYMENT_NAME from '@salesforce/schema/blng__Payment__c.Name';
import CREDIT_NAME from '@salesforce/schema/blng__CreditNote__c.Name';
import DEBIT_NAME from '@salesforce/schema/blng__DebitNote__c.Name';



export default class LwcAllocateView extends NavigationMixin(LightningElement) {
    @track isAllocate = true;
    @track isUnallocate = false;
    @track isRecordProcessing = false;
    @track isRecordSubmit = false;
    // Open AR Filters
    @track franchise;
    @track clientName;
    @track externalId;
    @track legacyId;
    @track arRep;
    @track billingRecord;
  recordId;
  objectApiName;
    @track batchId;

    // Invoice Filters
   /* @track invoiceFromDate;
    @track invoiceToDate;*/
   
    // Selected Filters
    @api selectedType = 'Standard';
    @api selectedAction = 'Allocate';
    @track FranchiseOptions;
    @track selectedFranchises = [];
    @track selectedClientNames = [];
    @track assignedRepNames = [];

  
    @track franchiseFullData = [];
    @track selectedClientIds = [];
    @track clientFullData = [];
    @track selectedARRepIds = [];
    @track arRepFullData = [];
    @track clientInvoiceData = [];
    @api selectedRowsWithClientId = [];

   @track isInvoiceProcessing = false;
   // @track clientNameOptions;
    @track assignedRepOptions;

    // Values to bind to the selected filter values (IDs) 2/28
    selectedFranchiseIds = [];
    clientSearch = '';
    assignedRep = '';
    invoiceNumber = '';
    allocateInvoiceNumber = '';
    fromDate = null;
    toDate = null;
    type = '';
    // Pagination
    pageSize = 50;
    pageNumber = 1;
    totalRecords = 0; // Total record count from Apex
    // Store the retrieved data
    @track invoices = [];
    allocateInvoiceFromDate = null; // these are for Invoce table on Allocate screen
    allocateInvoiceToDate = null; 
    billingName = ''; //1/24/2025 below
    @track displayedBillingRecords = [];
    @track displayedBillingRecordsTemp = [];
    @track isLoading = false;
    @track selectedRows = [];
    @track draftValues = [];
    //2/26
     // Variables to store the rolled-up totals
     paymentTotal = '0.00';
     creditTotal = '0.00';
     debitTotal = '0.00';
     availablePayment = '0.00';
     availableCredit = '0.00';
     availableDebit = '0.00';
     expectedBalance ='0.00';
     netTotal='0.00';
     availablenetTotal='0.00';
 
    
     /*isClearButtonDisabled = false;
     isAutoFillButtonDisabled = false
     isViewInvoiceButtonDisabled = false*/
     isViewInvoiceButtonDisabled=''; 
     isAllocateButtonDisabled='';
     selectedRep = '';
     @track searchArTerm = ''; // this for Search function
     @track initialData =[];
//2/27/2025-----allocation

selectedPayments = [];
selectedCredits = [];
selectedDebits = [];
updatedInvoices = [];

selectedAccountId=null;

//invoice search
isDataFetched = false;
searchTerm = '';
selectedTypedisable = false;
initialInvoiceData = []; // Used to store the initial data
displayedInvoiceCount = 0;
totalInvoiceCount = 0;
isLoadingInvoices = false;
stopLoadmore = false;
@track sortBy = 'clientIdLink'; // Default sorting column
@track  sortDirection = 'asc'; // Default sorting order
@api allocationData= { accounts: [] }; //this will be clear on Autofill and Clear to regenerated JSON structure
// Declare hasValidationErrors as an API property
@api hasValidationErrors = false;
isModalOpenARRow = false;
lastFetchedPaymentId= null;
lastFetchedCreditNoteId= null;
lastFetchedDebitNoteId= null;
displaySummaryText='';
isAllDataLoaded=true;
originalBillingRecords;
isInitialDataLoaded = false;
alltransactioncount;
hasMoreRecords = true;
showOnlySelected = false;
@track isCheckboxDisabled = true; // Initially disabled
    // Data for Datatable
    @track arData = [];
    @track fullArColumns  = [
        { label: 'Type', fieldName: 'type',sortable: true  },
        {label: 'Client',
            fieldName: 'clientIdLink',
            type: 'url',
            typeAttributes: { label: { fieldName: 'client' }, target: '_blank' },sortable: true  },
        { label: 'Internal Notes', fieldName: 'internalNotes',type: 'text', wrapText: true,sortable: true  },
        
        {label: 'Billing Record',
            fieldName: 'RecordLink',
            type: 'url',
            typeAttributes: { label: { fieldName: 'name' }, target: '_blank' },
            sortable: true  },
        { label: 'Offer Id', fieldName: 'offerId',sortable: true  },
        { label: 'Batch Id', fieldName: 'batchId',sortable: true  },
        { label: 'Record Date', fieldName: 'recordDate', type: 'date',typeAttributes: { 
            timeZone: 'UTC', 
            year: "numeric", 
            month: "2-digit", 
            day: "2-digit" 
        }, sortable: true  },
        { label: 'Total', fieldName: 'total', type: 'currency',sortable: true,cellAttributes: { alignment: 'left' }  },
        { label: 'Balance', fieldName: 'balance', type: 'currency',sortable: true ,cellAttributes: { alignment: 'left' } },
        { label: 'Impact Amount', fieldName: 'impactAmount', type: 'currency',sortable: true,cellAttributes: { alignment: 'left' }  },
       { label: 'External Id', fieldName: 'externalId',sortable: true  },
        { label: 'Legacy Id', fieldName: 'legacyId',sortable: true  },
        { label: 'Clipp Business Id', fieldName: 'clippBusinessId',sortable: true },
    ];


   
    @track invoiceColumns = [
        { label: 'Selling Client', fieldName: 'sellingClient',sortable: true  },
        { label: 'Invoice Number',
            fieldName: 'InvoiceLink',
            type: 'url',
            typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' },
            sortable: true },
        { label: 'Invoice Date', fieldName: 'blng__InvoiceDate__c', type: 'date',typeAttributes: { 
            timeZone: 'UTC', 
            year: "numeric", 
            month: "short", 
            day: "2-digit" 
        }, sortable: true  },
        { label: 'Products', fieldName: 'ZVP_Invoiced_Products__c',sortable: true  },
        { label: 'Contracts', fieldName: 'ZVP_Contract_Numbers__c',sortable: true  },
        { label: 'Earliest Service Date', fieldName: 'ZVP_Earliest_Order_Product_Service_Date__c', type: 'date',typeAttributes: { 
            timeZone: 'UTC', 
            year: "numeric", 
            month: "short", 
            day: "2-digit" 
        }, sortable: true  },
        { label: 'Total Amount', fieldName: 'blng__TotalAmount__c', type: 'currency',cellAttributes: { alignment: 'left' },sortable: true },
        { label: 'Balance', fieldName: 'blng__Balance__c', type: 'currency',cellAttributes: { alignment: 'left' },sortable: true },
        { label: 'Allocate Payments', fieldName: 'allocatePayments', type: 'currency',editable: true,cellAttributes: { alignment: 'left' },sortable: true },
        { label: 'Allocate Credits', fieldName: 'allocateCredits', type: 'currency',editable: true,cellAttributes: { alignment: 'left' },sortable: true },
        { label: 'Allocate Debits', fieldName: 'allocateDebits', type: 'currency',editable: true,cellAttributes: { alignment: 'left' },sortable: true },
        { label: 'Expected Balance', fieldName: 'expectedBalance', type: 'currency',cellAttributes: { alignment: 'left' },sortable: true },
    ];

   // Picklist options
   typeOptions = [
    { label: 'Standard', value: 'Standard' },
    { label: 'O&O CCO', value: 'O&O CCO' },
    { label: 'Nonowned CCO', value: 'Nonowned CCO' },
    { label: 'FAD', value: 'FAD' }
];

actionOptions = [
    { label: 'Allocate', value: 'Allocate' },
    { label: 'Unallocate', value: 'Unallocate' }
];

// Default values (first option)
//@track selectedType = this.typeOptions[0].value;
//@track selectedAction = this.actionOptions[0].value;
// Handlers for picklist changes
    handleTypeChange(event) {
        this.hasMoreRecords = true; //5/6 disbale show only selected checkbox when Type is changing from UI
        this.invoiceNumber = ''; //invoice serch
        this.allocateInvoiceNumber = ''; //invoice serch
        this.displayedInvoiceCount = 0;
        this.totalInvoiceCount = 0;
        this.isViewInvoiceButtonDisabled = true;
        this.selectedType = event.detail.value;
        if(this.selectedType === 'Standard'){
            this.selectedTypedisable = false;
        }
        else{
            this.selectedTypedisable = true;
        }
          // clear the billing and invoce tables//why is not not working first attempt??
          //console.log('Type: '+this.selectedType);
          this.displayedBillingRecords =[];
          this.arData = [];
          this.clientInvoiceData = [];
    
        if(this.selectedAction === 'Unallocate') //3/72025
        {// Call the child component's method to update the invoices 2/21
          const childComponent = this.template.querySelector('c-lwc-unallocate-view');
         childComponent.updateInvoices('NO DATA'); }
      
        
        //this.setDateRangeBasedOnTypeAndAction(); //for invoice table in allocate screen 2/21

         console.log('Dynamic colum render...');
        this.updateArColumnsBasedOnType();
    }

    handleBatchIdChange(event) {
    this.batchId = event.detail.value;
    ////console.log('BatchId'+this.batchId);


}

    handleActionChange(event) {
        this.hasMoreRecords = true; //5/6 disbale show only selected checkbox when Type is changing from UI
        const action = event.detail.value;
        this.selectedAction = action;
        this.invoiceNumber = ''; //invoice serch
        this.displayedInvoiceCount = 0;
        this.totalInvoiceCount = 0;
        this.isViewInvoiceButtonDisabled = true;
        this.allocateInvoiceNumber = ''; //invoice serch
        if (action === 'Allocate') {
            this.assignedRep='';
            this.selectedFranchises=[];
            this.clientSearch='';
            this.batchId='';
            if(!this.recordId)
            {
            this.displayedBillingRecords = [];//226 onchange of type
            this.arData = [];//226 onchange of type
            this.clientInvoiceData =[]; }
            //set date range
           /* let today = new Date();
            let sixMonthsAgo = new Date();
            sixMonthsAgo.setMonth(today.getMonth() - 6);
            this.fromDate = sixMonthsAgo.toISOString().split('T')[0]; // Format as YYYY-MM-DD
            this.toDate = today.toISOString().split('T')[0];*/
            this.isAllocate = true;
            this.isUnallocate = false;

            //button disable
           /* this.isClearButtonDisabled = true;
            this.isAutoFillButtonDisabled = true;
            this.isViewInvoiceButtonDisabled = true;*/
            

            //9/19 - 2025 
            if(this.recordId)
            {
                console.log('handleActionChange'+this.recordId + 'and '+this.billingRecord )
                this.billingName = this.billingRecord;
                this.lastFetchedPaymentId = null;
                // Fetch AR records and then auto-select row

                this.isInitialDataLoaded = false; // Set the flag  -- to load billing records on datatable 
                const row = this.arData.find(r => r.id.startsWith(this.recordId));
                console.log('Billing Row...:'+row);
                    if (row) {
                    this.processRowSelection([row]);
                    console.log('ROW Data when updating Action:...');
                    this.selectedRows = [row.id];
                    this.selectedClientIds = [row.clientId];

                    }
                this.fetchStandardAllocateTransactions();
                this.fetchClientRelatedInvoices(); // Fetch invoices automatically
            }//


        } else {
            this.assignedRep='';
            this.clientSearch='';
            this.selectedFranchises=[];
            this.invoices = []; //2/20 when user chaging from one value to other clear the data
            //set date range
           /* let today = new Date();
            let ThreeMonthsAgo = new Date();
            ThreeMonthsAgo.setMonth(today.getMonth() - 3);
            this.fromDate = ThreeMonthsAgo.toISOString().split('T')[0]; // Format as YYYY-MM-DD
            this.toDate = today.toISOString().split('T')[0];*/

            this.isAllocate = false;
            this.isUnallocate = true;

        if(this.recordId)
                    
        {
                this.invoiceNumber = this.billingName;
                this.isRecordProcessing = true;
                this.invoices = []; //2/20 when changing the filter clear the data first
                this.pageNumber = 1; // Reset to first page when retrieving new results
                this.fetchInvoices();
            
                
        } 
    
    }

       
       // this.setDateRangeBasedOnTypeAndAction(); //for invoice table in allocate screen 2/21
    }
//Model popup
isModalOpen = false;


    handleAutoAllocate() {
        // Logic for Auto Allocate button
        ////console.log('Auto Allocate clicked');
        this.clearPreviousErrors();
        this.hasValidationErrors = false;
        this.autofillInvoices();

    }
    autofillInvoices() {
        
        try {

            if (!this.selectedRowsWithClientId || this.selectedRowsWithClientId.length === 0) {
                console.warn("No rows selected for autofill.");
                return;
            }
            
    
            // If autofill has already been done, stop further processing
            if (this.isAllocationsComplete) {
                ////console.log("Allocations already completed. No further allocation will be made.");
                return; // Stop further execution if already allocated
            }
   // Clone invoice data to avoid direct mutations
let updatedInvoices = [...this.clientInvoiceData];
updatedInvoices.sort((a, b) => new Date(a.invoiceDate) - new Date(b.invoiceDate));

//let debitAllocated = {}; // not neeed 

// 1. Allocate Debits - only to oldest invoice per client
this.selectedRowsWithClientId.forEach(row => {
    if (row.type === 'Debit Note' && this.availableDebit > 0) {
      const clientInvoices = updatedInvoices.filter(inv => inv.clientId === row.clientId);
      if (clientInvoices.length) {
        const oldest = clientInvoices[0];
        let debitToApply = Math.min(this.availableDebit, row.balance);
  
        oldest.allocateDebits = parseFloat(oldest.allocateDebits) || 0;
        oldest.allocateDebits += debitToApply;  // ONLY add to allocateDebits
        this.availableDebit -= debitToApply;
      }
    }
  });
  
  // 2. Allocate Payments
  this.selectedRowsWithClientId.forEach(row => {
    if (row.type === 'Payment' && this.availablePayment > 0 && row.balance > 0) {
      let remainingPayment = this.availablePayment;
      const clientInvoices = updatedInvoices.filter(inv => inv.clientId === row.clientId);
  
      for (const inv of clientInvoices) {
        if (remainingPayment <= 0) break;
  
        inv.allocatePayments = parseFloat(inv.allocatePayments) || 0;
        inv.allocateCredits = parseFloat(inv.allocateCredits) || 0;
        inv.allocateDebits = parseFloat(inv.allocateDebits) || 0;
  
        let originalBal = parseFloat(inv.blng__Balance__c) || 0;
  
        // Calculate how much payment can be applied to cover invoice balance plus debit
        let invBalanceToCover = originalBal + inv.allocateDebits - inv.allocatePayments - inv.allocateCredits;
  
        let paymentToApply = Math.min(remainingPayment, row.balance, invBalanceToCover);
  
        if (paymentToApply > 0) {
          inv.allocatePayments += paymentToApply;
          remainingPayment -= paymentToApply;
          row.balance -= paymentToApply;
        }
      }
      this.availablePayment = remainingPayment;
    }
  });
  
  // 3. Allocate Credits - after payments and debits
this.selectedRowsWithClientId.forEach(row => {
    if (row.type === 'Credit Note' && this.availableCredit > 0 && row.balance > 0) {
      let remainingCredit = this.availableCredit;
      const clientInvoices = updatedInvoices.filter(inv => inv.clientId === row.clientId);
  
      for (const inv of clientInvoices) {
        if (remainingCredit <= 0 || row.balance <= 0) break;
  
        inv.allocatePayments = parseFloat(inv.allocatePayments) || 0;
        inv.allocateCredits = parseFloat(inv.allocateCredits) || 0;
        inv.allocateDebits = parseFloat(inv.allocateDebits) || 0;
  
        let originalBal = parseFloat(inv.blng__Balance__c) || 0;
  
        // Calculate how much credit can be applied to cover invoice balance plus debit minus payments and credits
        let invBalanceToCover = originalBal + inv.allocateDebits - inv.allocatePayments - inv.allocateCredits;
  
        let creditToApply = Math.min(remainingCredit, row.balance, invBalanceToCover);
  
        if (creditToApply > 0) {
          inv.allocateCredits += creditToApply;
          remainingCredit -= creditToApply;
          row.balance -= creditToApply;
        }
      }
      this.availableCredit = remainingCredit;
    }
  });
  
  
  // 4. Final expected balance calculation
  updatedInvoices.forEach(inv => {
    const originalBal = parseFloat(inv.blng__Balance__c) || 0;
    const payments = parseFloat(inv.allocatePayments) || 0;
    const credits = parseFloat(inv.allocateCredits) || 0;
    const debits = parseFloat(inv.allocateDebits) || 0;
  
    inv.expectedBalance = parseFloat((originalBal - payments - credits + debits).toFixed(2));
  });
  
this.clientInvoiceData = updatedInvoices;

// Mark allocations as complete
this.isAllocationsComplete = true;

// Round available values to avoid decimals
this.availablePayment = parseFloat(this.availablePayment).toFixed(2);
this.availableCredit = parseFloat(this.availableCredit).toFixed(2);
this.availableDebit = parseFloat(this.availableDebit).toFixed(2);

// Update net totals based on remaining available amounts
this.availablenetTotal = parseFloat((this.availableDebit - this.availablePayment - this.availableCredit).toFixed(2));
this.availablenetTotal = parseFloat(this.availablenetTotal).toFixed(2);


// console.log("Autofill complete");

            ////console.log("Autofill completed. Final Invoices Data:", JSON.stringify(this.clientInvoiceData));
    
            // Capture updated invoices in updatedInvoices array this can be used in main JSON
            updatedInvoices.forEach(invoice => {
                // Check if the invoice has been updated (i.e., allocated amounts changed)
                if ((invoice.allocatePayments || 0) > 0 ||
                    (invoice.allocateDebits || 0) > 0 ||
                    (invoice.allocateCredits || 0) > 0) {
    
                    let existingIndex = this.updatedInvoices.findIndex(row => row.Id === invoice.Id);
    
                    if (existingIndex !== -1) {
                        // Update existing invoice record
                        this.updatedInvoices[existingIndex] = { ...invoice };
                    } else {
                        // Add new invoice record to updatedInvoices
                        this.updatedInvoices = [...this.updatedInvoices, { ...invoice }];
                    }
                }
            });
    
            ////console.log("Updated Invoices after Autofill:", JSON.stringify(this.updatedInvoices));
            ////console.log('updatedinvoice length from autofill: ' + this.updatedInvoices.length);
    
            if (this.clientInvoiceData.length === 0) {
                // Check if user clears the data and clicks autofill
                this.isAllocationsComplete = false;
                this.isClearDisabled = true;
            }
    
            if (this.isAllocationsComplete) {
                this.isClearDisabled = false; // Enable clear button when allocations are complete
            }
    
            this.allocationData = { accounts: [] }; // Clear main allocation json data
        } catch (error) {
            console.error("Error in autofillInvoices:", error);
        }
    }
    
// Function to handle allocation logic
  // clear logic
  clearAllocations() {
    try {
        ////console.log("Clearing all allocations...");
        this.clearPreviousErrors();
        this.hasValidationErrors = false;

        // Map selected clientIds for quick lookup
        const selectedClientIds = new Set(this.selectedRowsWithClientId.map(row => row.clientId));
      

        // Reset allocated values **only for invoices related to selected client IDs**
        this.clientInvoiceData = this.clientInvoiceData.map(invoice => {
            if (selectedClientIds.has(invoice.clientId)) {
                return {
                    ...invoice,
                    allocatePayments: parseFloat(0).toFixed(2),
                    allocateDebits: parseFloat(0).toFixed(2),
                    allocateCredits: parseFloat(0).toFixed(2),
                    expectedBalance: parseFloat(invoice.blng__Balance__c).toFixed(2) // Reset expected balance
                };
            }
            return invoice;
        });

        // Log to verify changes
        ////console.log("Updated Invoice Data After Clear:", JSON.stringify(this.clientInvoiceData));

        // Recalculate available balances based on selected payment, credit, and debit rows
        let totalPayment = 0;
        let totalCredit = 0;
        let totalDebit = 0;

        this.selectedRowsWithClientId.forEach(selectedRow => {
            let rowBalance = parseFloat(selectedRow.originalBalance) || 0;
            if (selectedRow.type === 'Payment') {
                selectedRow.balance = rowBalance;
                totalPayment += rowBalance;
            } else if (selectedRow.type === 'Credit Note') {
                selectedRow.balance = rowBalance;
                totalCredit += rowBalance;
            } else if (selectedRow.type === 'Debit Note') {
                totalDebit += rowBalance;
            }
        });
console.log(totalPayment +'__'+totalCredit+'__'+totalDebit);
        // Restore available amounts and format them properly
        this.availablePayment = parseFloat(totalPayment).toFixed(2);
        this.availableCredit = parseFloat(totalCredit).toFixed(2);
        this.availableDebit = parseFloat(totalDebit).toFixed(2);
        this.availablenetTotal = parseFloat((this.debitTotal - this.availablePayment - this.availableCredit).toFixed(2));

        // Reset allocation completion flag
        this.isAllocationsComplete = false;
        this.isClearDisabled = true;
        ////console.log("Allocations cleared successfully. Clear button disabled.");
        this.updatedInvoices = [];
        this.allocationData = { accounts: [] }; // Clearing for main allocation JSON data
    } catch (error) {
        console.error("Error in clearAllocations:", error);
    }
}




  

        // Handler to close the modal
        closeModal() {
            this.isModalOpen = false;
        }
      
    // Handler to confirm the allocation action
    confirmAllocation() {
        // Proceed with allocation logic here
        ////console.log('Allocation started for many records...');
        // Close the modal after confirmation
        this.closeModal();
        
      //  this.allocationData = { accounts: [] };

      // Process selected credits
    // Process selected credits and associate with accounts
this.selectedCredits.forEach(item => {
    let accountId = item.clientId;
    let accountIndex = this.allocationData.accounts.findIndex(account => account.accountId === accountId);

    if (accountIndex === -1) {
        this.allocationData.accounts.push({
            accountId: accountId,
            payments: [],
            credits: [],
            debits: [],
            invoices: []
        });
        accountIndex = this.allocationData.accounts.length - 1;
    }

    // Add the credit note to the appropriate account
    this.allocationData.accounts[accountIndex].credits.push({
        Id: item.id,
        clientId: item.clientId,
        name: item.name,
        recordDate: item.recordDate,
        impactAmount: item.impactAmount,
        balance: item.balance,
        total: item.total
    });
});

// Process selected debits and associate with accounts
this.selectedDebits.forEach(item => {
    let accountId = item.clientId;
    let accountIndex = this.allocationData.accounts.findIndex(account => account.accountId === accountId);

    if (accountIndex === -1) {
        this.allocationData.accounts.push({
            accountId: accountId,
            payments: [],
            credits: [],
            debits: [],
            invoices: []
        });
        accountIndex = this.allocationData.accounts.length - 1;
    }

    // Add the debit note to the appropriate account
    this.allocationData.accounts[accountIndex].debits.push({
        Id: item.id,
        clientId: item.clientId,
        name: item.name,
        recordDate: item.recordDate,
        impactAmount: item.impactAmount,
        balance: item.balance,
        total: item.total
    });
});

// Process selected payments and associate with accounts
this.selectedPayments.forEach(item => {
    let accountId = item.clientId;
    let accountIndex = this.allocationData.accounts.findIndex(account => account.accountId === accountId);

    if (accountIndex === -1) {
        this.allocationData.accounts.push({
            accountId: accountId,
            payments: [],
            credits: [],
            debits: [],
            invoices: []
        });
        accountIndex = this.allocationData.accounts.length - 1;
    }

    // Add the payment to the appropriate account
    this.allocationData.accounts[accountIndex].payments.push({
        Id: item.id,
        clientId: item.clientId,
        name: item.name,
        recordDate: item.recordDate,
        impactAmount: item.impactAmount,
        balance: item.balance,
        total: item.total
    });
});

// Process updated invoices and associate them with their corresponding account
this.updatedInvoices.forEach(invoice => {
    let accountId = invoice.clientId;
    let accountIndex = this.allocationData.accounts.findIndex(account => account.accountId === accountId);

    if (accountIndex === -1) {
        this.allocationData.accounts.push({
            accountId: accountId,
            payments: [],
            credits: [],
            debits: [],
            invoices: []
        });
        accountIndex = this.allocationData.accounts.length - 1;
    }

    // Prevent duplicate invoices
    let invoiceExists = this.allocationData.accounts[accountIndex].invoices.some(existingInvoice => existingInvoice.Id === invoice.Id);
    if (!invoiceExists) {
        this.allocationData.accounts[accountIndex].invoices.push({
            Id: invoice.Id,
            Name: invoice.Name,
            invoiceDate: invoice.blng__InvoiceDate__c,
            allocatePayments: invoice.allocatePayments,
            allocateCredits: invoice.allocateCredits,
            allocateDebits: invoice.allocateDebits,
            clientId: invoice.blng__Account__c,
            totalAmount: invoice.blng__TotalAmount__c,
            balance: invoice.blng__Balance__c,
            expectedBalance: invoice.expectedBalance
        });
    }
});

      // Final check: Filter out accounts and invoices without relevant data
      this.allocationData.accounts = this.allocationData.accounts.filter(account => 
          account.payments.length > 0 || 
          account.credits.length > 0 || 
          account.debits.length > 0 || 
          account.invoices.length > 0
      );
      
      
        // Final JSON Structure
        ////console.log('Final JSON Structure: ' + JSON.stringify(this.allocationData));

        // Serialize the allocationData object to JSON string before passing it to the Apex method
        let jsonInput = JSON.stringify(this.allocationData);
        let isSingleInvoice = this.updatedInvoices.length === 1;
        let invoice = isSingleInvoice ? this.updatedInvoices[0] : null;
        let isCCOAccountReceivable =
        invoice &&
        (
            invoice?.blng__Account__r?.Name === 'CCO Accounts Receivable' ||
            invoice?.sellingClient === 'CCO Accounts Receivable'
        );
        const runAsync =
        this.updatedInvoices.length > 1 ||
        (isSingleInvoice && isCCOAccountReceivable);

       // const runAsync = this.updatedInvoices.length > 1; // Adjust this condition as per your requirement 
        this.isRecordSubmit = true;
       console.log('Invoice Update:'+JSON.stringify(this.updatedInvoices));
        console.log(runAsync);
        
        console.log(JSON.stringify(this.updatedInvoices));
        allocateAll({ jsonInput: jsonInput, runAsync: runAsync })
        .then(() => {

             if (runAsync) {
                    this.showToast('Success', 'Batch process for allocation has started.', 'success');
                } else {
                    this.showToast('Success', 'Allocation has completed.', 'success');
                }
                
        
        })
        .catch(error => {
           this.showToast('Error', 'Error in records process: ' + error.body.message, 'error');
       })
       .finally(() => {
        this.arData = []; // Clear current data     
        this.displayedBillingRecords = [];
        this.clientInvoiceData = [];
        this.updatedInvoices = [];
        this.isRecordSubmit = false; 
        console.log('Billing Name'+this.billingName +'Billing Record'+ this.billingRecord);
        this.billingRecord = this.billingName; // 22sep2025 This is required after partial allocation
          
       });


    }



    handleSave() {
        // Logic for Save button
        ////console.log('Allocate clicked');
        if (this.clientInvoiceData.length === 0) {
            this.showToast("Error", "Please select at least one invoice to allocate.", "error");
            return;
        }

        if (this.hasValidationErrors) {
            // Prevent submission if there are validation errors
            this.showToast('Error', 'Please fix the errors before allocating.', 'error');
            return;
        }
        const hasAllocations = this.updatedInvoices.some(invoice => 
            Number(invoice.allocateCredits) > 0 || 
            Number(invoice.allocatePayments) > 0 || 
            Number(invoice.allocateDebits) > 0
        );
        
        // Count: If any allocation is greater than 0, return 1; otherwise, return 0
        const allocationCount = hasAllocations ? 1 : 0;
        
        ////console.log("Allocation Count:", allocationCount);
        if (allocationCount === 0) {
            if(this.billingName)
            this.showToast("Error", "Please apply " +this.billingNameMessage+ " to an invoice.", "error");
             else
         this.showToast("Error", "Please apply at least one Payment, Credit, or Debit to an invoice before allocating.", "error");
            return;
        }
        this.isModalOpen = true;
       

    }
    


    
    
    handleSaveUnallocate() {
        // Logic for Save button
        ////console.log('UnAllocate clicked');
        this.isModalOpen = true;
    }

    @track statusOptions = [
        { label: 'Active', value: 'optionA' },
        { label: 'Inactive', value: 'optionB' }
    ];

    @track selectedFranchiseNames = [];
  
    @track franchiseFullData = [];
    // code here for filter fields

    @wire(getFilterFieldOptions)
    wiredFilterOptions({ error, data }) {
        if (data) {
            this.franchiseFullData = data.franchise;
            this.clientFullData = data.clientName;
            this.arRepFullData = data.assignedRep;
            // Extract franchise options - only using Name for the dropdown
            this.franchiseOptions = this.createDropdownOptions(data.franchise);
            //this.clientNameOptions = this.createDropdownOptions(data.clientName);
            this.assignedRepOptions = this.createDropdownOptionsforARRep(data.assignedRep);
        } else if (error) {
            console.error('Error fetching filter options:', error);
        }
    }

    // Method to format the data for dropdown options (name only)
    createDropdownOptions(data) {
        let options = [];
       
        options.push({ label: '--Select--', value: '' }); // Default option
        data.forEach(item => {
            options.push({
                label: item.Name,  // Display only Name in the dropdown
                value: item.Name    // Use ID as the value for processing
            });
        });
        return options;
    }

        // Method to format the data for dropdown options Id and Name
        createDropdownOptionsforARRep(data) {
            let options = [];
           
            options.push({ label: '--Select--', value: '' }); // Default option
            data.forEach(item => {
                options.push({
                    label: item.Name,  // Display only Name in the dropdown
                    value: item.Id    // Use ID as the value for processing
                });
            });
            return options;
        }

        
        
        handleClientChange(event) {
            this.clientSearch = event.detail.value;
            ////console.log('handleClientChange:' + this.clientSearch);
        }
    handleSearch() {
        // Logic for handling search after filter selection
   
    }

    
        handleFranchiseChange(event) {

            ////console.log('Franchises: '+ JSON.stringify(event.detail.payload.values));
            this.selectedFranchises = event.detail.payload.values;
            //this.handleFilterChange();
            // Map the selected names back to their corresponding Ids from franchiseFullData
            this.selectedFranchiseIds = this.selectedFranchises
            .map(selectedName => {
            const rec = this.franchiseFullData.find(item => item.Name === selectedName);
            return rec ? rec.Id : null;
            })
            .filter(id => id !== null);
            //console.log('Mapped Franchise IDs:', JSON.stringify(this.selectedFranchiseIds));

        }


        handleInvoiceChange(event) {
            this.invoiceNumber = event.target.value;
            //console.log(this.invoiceNumber);

        }

        handleAllocateInvoiceChange(event) {
            this.allocateInvoiceNumber = event.target.value;
            //console.log(this.invoiceNumber);

        }
        

        
        handleBillingNameChange(event) {
            this.billingName = event.target.value;
            //console.log(this.billingName);

        }
        

        handleARChange(event) {

            this.assignedRep = event.detail.value;
            //console.log('AR Rep: '+this.assignedRep);
           
        }
        get showFranchise(){
            return this.franchiseOptions;
        }
        /*get showClient(){
            return this.clientNameOptions;
        }*/
        get showArRep(){
            return this.assignedRepOptions;
        }

     
// Retrieve filtered results and pass to child
handleViewInvoicesButtonClick() {
    //console.log('Button View Invoces... ');
    // Clear previous errors first
   
    this.isRecordProcessing = true;
        this.invoices = []; //2/20 when changing the filter clear the data first
        //console.log('Clear the data... ');
        this.pageNumber = 1; // Reset to first page when retrieving new results
        this.fetchInvoices();
        // Call the child component's method to update the invoices 2/21
        const childComponent = this.template.querySelector('c-lwc-unallocate-view');
        childComponent.updateInvoices( this.invoices);
    }

       
// Fetch invoices using Apex method and store results
fetchInvoices() {
    getUnallocateFilteredInvoices({
        franchiseIds: this.selectedFranchiseIds,
        clientSearch: this.clientSearch,
        assignedRep: this.assignedRep,
        invoiceNumber: this.invoiceNumber,
        fromDate: this.fromDate,
        toDate: this.toDate,
        type: this.selectedType

    })
    .then(result => {
        this.isRecordProcessing = false;
        //console.log('Invoices Retrieved:', JSON.stringify(result));
        this.invoices = result; // Assign entire result to invoices array
        console.log('Total Invoices Retrived: '+result.length);
    })
    .catch(error => {
        console.error('Error fetching invoices:', error);
        this.invoices = [];
    });
}
//2/21/2025 - Invoice Date Range Filter
setDateRangeBasedOnTypeAndAction() { //2/21/2025
    let today = new Date();
    let oneMonthAgo = new Date();
    oneMonthAgo.setMonth(today.getMonth() - 1);
    // Logic based on Type and Action
    if (this.selectedType === 'Standard' && this.selectedAction === 'Allocate') {
        // If type is "Standard" and action is "Allocate", leave the dates empty
        this.allocateInvoiceFromDate = null;
        this.allocateInvoiceToDate = null;
    } else if (this.selectedAction === 'Allocate') {
        // If type is not "Standard" and action is "Allocate"
        this.allocateInvoiceFromDate = oneMonthAgo.toISOString().split('T')[0]; // 1 month ago
        this.allocateInvoiceToDate = today.toISOString().split('T')[0]; // Today
    }
}
handleARViewButtonClick() {
    //console.log('Button handleARViewButtonClick...');
    this.allocationData = { accounts: [] }; // Clear main allocation json data
    //this.hasMoreRecords = true;
    this.isInitialDataLoaded = false;
    this.lastFetchedPaymentId= null;
    this.lastFetchedCreditNoteId= null;
    this.lastFetchedDebitNoteId= null;
    this.arData = []; // Clear current data
    this.displayedBillingRecords = [];
    this.clientInvoiceData = [];
    this.initialInvoiceData = []; // Used to store the initial data
    //console.log('Clear the data...');
    this.isRecordProcessing = true;
   
    this.originalBillingRecords =0;
    this.alltransactioncount = 0;
    this.fetchStandardAllocateTransactions(); // Only fetch records through the button click
}
handleArSearch(event) {
    //console.log('Search Starts here...');
    this.isSearching = true; // Block infinite scrolling while searching
    this.searchArTerm = event.target.value.toLowerCase();

    if (!this.arData.length && this.searchArTerm !== '') {
        this.showToast("Warning", "Please retrieve the billing records first.", "warning");
        return;
    }

    if (this.searchArTerm === '') {
        // Reset search and restore original dataset
        this.isSearchActive = false;
        this.filteredData = [...this.arData]; // Reset filtered data
    } else {
        this.isSearchActive = true;
        this.filteredData = this.arData.filter(billingrec => 
            (billingrec.name && billingrec.name.toLowerCase().includes(this.searchArTerm)) ||
            (billingrec.client && billingrec.client.toLowerCase().includes(this.searchArTerm)) ||
            (billingrec.externalId && billingrec.externalId.toLowerCase().includes(this.searchArTerm)) ||
            (billingrec.clippBusinessId && String(billingrec.clippBusinessId).toLowerCase().includes(this.searchArTerm))
        );
    }
    
    this.displayedBillingRecords = this.filteredData.slice(0, 50); // Show first 50 results
}

/*handleArSearch(event) {
    //console.log('ARSearch Starts here...');
    this.searchArTerm = event.target.value.toLowerCase();

    // Show a warning if the user tries to search without fetching data first
    if (this.arData.length === 0 && this.searchArTerm !== '') {
        this.showToast("Warning", "Please retrieve the billing records first.", "warning");
        return;
    }

    // If search is cleared, reset the data
    if (this.searchArTerm === '') {
        this.isSearchActive = false;

        // Do not trigger fetch when search is cleared.
        // Instead, show the original records
        if (this.initialData && this.initialData.length > 0) {
           // this.arData = [...this.initialData]; // Reset to the initial unfiltered data
           this.arData = [...this.arData]; // Reset to the initial unfiltered data
            this.loadInitialData();  // Reload the first page of initial data
        }

        //this.updateSummaryText();  // Update the summary after reset
    } else {
        this.isSearchActive = true;
        this.filterData(); // Apply filter based on the search term
    }
}*/

filterData() {
    //console.log('Filtering data...');
    //console.log('Filtering Search String data...'+this.searchArTerm);
    this.arData = this.initialData.filter(billingrec => 
        (billingrec.name && billingrec.name.toLowerCase().includes(this.searchArTerm)) ||
        (billingrec.client && billingrec.client.toLowerCase().includes(this.searchArTerm)) ||
        (billingrec.externalId && billingrec.externalId.toLowerCase().includes(this.searchArTerm)) ||
        (billingrec.clippBusinessId && String(billingrec.clippBusinessId).toLowerCase().includes(this.searchArTerm))
    );
    console.log('Filter Data:'+ JSON.stringify(this.arData));
    //this.displayedBillingRecords = this.initialData.slice(0, this.pageSize);
    this.loadInitialData(); // Reload the first page of filtered results
   // this.updateSummaryText(); // Update the summary after filtering
}
// fetchStandardAllocateTransactions function
fetchStandardAllocateTransactions(callback) {
    getStandardAllocateTransactions({
        franchiseIds: this.selectedFranchiseIds,
        clientSearch: this.clientSearch,
        assignedRep: this.assignedRep,
        batchId: this.batchId,
        billingName: this.billingName, 
        fromDate: this.fromDate,
        toDate: this.toDate,
        actionType: this.selectedType,
        lastFetchedPaymentId: this.lastFetchedPaymentId,
        lastFetchedCreditNoteId: this.lastFetchedCreditNoteId,
        lastFetchedDebitNoteId: this.lastFetchedDebitNoteId 
    })
    .then(result => {
        //console.log('Search Filters for Allocate:', JSON.stringify(this.searchFilters, null, 2));
        console.log('All transactions Retrieved:', JSON.stringify(result));
        this.alltransactioncount = result.length;
        //console.log('Records Retrived...'+this.alltransactioncount);
        this.isRecordProcessing = false;
        if(this.alltransactioncount === 0)
            {
                this.hasMoreRecords = false;
            }
            else{
                this.hasMoreRecords = true;
            }
      // Update last fetched IDs based on record type
     
            result.forEach(record => {
                // Get the record ID of the last record for each type
                if (record.Type === 'Payment') {
                    this.lastFetchedPaymentId = record.Id;  // Store the ID for Payment type
                } 
                
                
                 if (record.Type === 'Credit Note') {
                    this.lastFetchedCreditNoteId = record.Id;  // Store the ID for Credit Note type
                } 

               
                
                if (record.Type === 'Debit Note') {
                    this.lastFetchedDebitNoteId = record.Id;;  // Store the ID for Debit Note type
                }

               
            });
        // Convert IDs to Date if not already
      /*  this.lastFetchedPaymentId = new Date(this.lastFetchedPaymentId).toISOString();
        this.lastFetchedCreditNoteId = new Date(this.lastFetchedCreditNoteId).toISOString();
        this.lastFetchedDebitNoteId = new Date(this.lastFetchedDebitNoteId).toISOString();*/

        // Group and sort the data (keep your grouping logic here)
        const groupedByAccount = result.reduce((acc, record) => {
           /* const accountId = record.blng__Account__r.Name === 'CCO Accounts Receivable'
                ? record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Id
                : record.blng__Account__r.Id;*/
                const accountId = record.blng__Account__r.Name === 'CCO Accounts Receivable' && record.ZVP_Source_Inbound_Queue__r &&
                record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r
                ? record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Id
                : record.blng__Account__r.Id;

            if (!acc[accountId]) {
                acc[accountId] = [];
            }
            acc[accountId].push(record);
            return acc;
        }, {});

        const sortedGroupedByAccount = Object.keys(groupedByAccount).map(accountId => {
            const sortedRecords = groupedByAccount[accountId].sort((a, b) => {
                const typeOrder = ['Payment', 'Credit Note', 'Debit Note'];
                return typeOrder.indexOf(a.Type) - typeOrder.indexOf(b.Type);
            });
            return {
                accountId,
                transactions: sortedRecords
            };
        });

        sortedGroupedByAccount.sort((a, b) => a.accountId.localeCompare(b.accountId));

        // Flatten the sorted account groups into a single array
        const newData = sortedGroupedByAccount.reduce((acc, group) => {
            const accountTransactions = group.transactions.map(record => {
                return {
                    id: record.Id,
                    name: record.Name,
                    RecordLink: '/' + record.Id,
                    accountId: record.blng__Account__r.Id,
                    /*clientId: record.blng__Account__r.Name === 'CCO Accounts Receivable'
                        ? record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Id 
                        : record.blng__Account__r.Id,*/ /* Include DN where source inbound queue = null and account = CCO Account Receivable along with current logic*/
                        clientId: record.blng__Account__r.Id,
                    clientIdLink: '/lightning/r/Account/' + 
                        (record.blng__Account__r.Name === 'CCO Accounts Receivable' && record.ZVP_Source_Inbound_Queue__r &&
                            record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r
                            ? record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Id 
                            : record.blng__Account__r.Id) + '/view',
                    client: record.blng__Account__r.Name === 'CCO Accounts Receivable' && record.ZVP_Source_Inbound_Queue__r &&
                    record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r
                        ? record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.Name 
                        : record.blng__Account__r.Name,
                    externalId: record.blng__Account__r.Name === 'CCO Accounts Receivable'&& record.ZVP_Source_Inbound_Queue__r &&
                    record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r
                        ? record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_External_ID__c 
                        : record.blng__Account__r.ZVP_External_ID__c,
                    legacyId: record.blng__Account__r.Name === 'CCO Accounts Receivable' && record.ZVP_Source_Inbound_Queue__r &&
                    record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r
                        ? record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r.ZVP_Legacy_Acct_ID__c 
                        : record.blng__Account__r.ZVP_Legacy_Acct_ID__c,
                    clippBusinessId: record.blng__Account__r.Name === 'CCO Accounts Receivable' && record.ZVP_Source_Inbound_Queue__r &&
                    record.ZVP_Source_Inbound_Queue__r.ZVP_Selling_Client__r
                        ? record.ZVP_Source_Inbound_Queue__r.ZVP_Clipp_Business_Id__c
                        : record.blng__Account__r.ZVP_Clipp_Business_Id__c,
                    type: record.Type,
                    batchId: record.ZVP_Source_Inbound_Queue__r ? record.ZVP_Source_Inbound_Queue__r.ZVP_Batch_Id__c : '',
                    offerId: record.ZVP_Source_Inbound_Queue__r ? record.ZVP_Source_Inbound_Queue__r.ZVP_Deal_Id__c : '',
                    balance: record.blng__Balance__c,
                    impactAmount: (record.Type === 'Payment' || record.Type === 'Credit Note') 
                        ? -1 * record.blng__Balance__c
                        : record.blng__Balance__c,
                    total: record.Type === 'Payment' ? record.blng__Amount__c : record.blng__TotalAmount__c,
                    recordDate: record.Type === 'Payment' ? record.blng__PaymentDate__c 
                        : record.Type === 'Credit Note' ? record.blng__CreditNoteDate__c 
                        : record.Type === 'Debit Note' ? record.blng__DebitNoteDate__c : 'N/A',
                    internalNotes: record.Type === 'Payment' 
                    ? (record.ZVP_Chargent_Transaction__r 
                    && record.ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r 
                    ? record.ZVP_Chargent_Transaction__r.ZVP_Source_Payment_Consent__r.ZVP_Consent_Internal_Notes__c 
                    : '')
                    : ''
                };
            });
            return acc.concat(accountTransactions);
        }, []);        

            // Create a Set of existing record IDs
            const existingIds = new Set(this.arData.map(record => record.id));

            // Filter out duplicates from newData
            const uniqueNewData = newData.filter(record => !existingIds.has(record.id));

                // Merge only unique records into arData
                this.arData = [...this.arData, ...uniqueNewData];
                console.log('AR Data...'+JSON.stringify(this.arData));
                console.log('isInitialDataLoaded..'+this.isInitialDataLoaded);
                console.log('AR Data Ids:', this.arData.map(r => r.id));
                console.log(this.isRecordPage);
console.log('Current recordId:', this.recordId);
                // --- ROW SELECTION LOGIC FOR RECORD PAGE ---

        // Update the full dataset and displayed records
       // this.arData = [...this.arData, ...newData];
      
        this.originalBillingRecords = this.arData.length;
        
       // this.displayedBillingRecords = [...this.displayedBillingRecords, ...newData];

       if (!this.isInitialDataLoaded) {
        this.isInitialDataLoaded = true; // Set the flag
        this.loadInitialData(); // Call only once
    }
      
       
        // Optionally, update summary text or UI as needed after fetching data
        this.updateSummaryText();

          // Check if all data is loaded (less than max records means end of data)
          if (newData.length < 150) {
            this.isAllDataLoaded = false;
          
            this.displaySummaryText = `Showing ${this.displayedBillingRecords.length} of ${this.arData.length} + billing records`;
        }
        else{
            this.displaySummaryText = `Showing ${this.displayedBillingRecords.length} of ${this.arData.length} + billing records`;
        }
        if (callback && typeof callback === 'function') {
            console.log('Call back...'+callback);
            callback(); // Execute after data is ready
        }
    })
    .catch(error => {
        console.error('Error fetching transactions:', error);
        this.arData = []; // Reset in case of error
    });
}

// handleLoadMore function
handleLoadMore(event) {
console.log('Call Load more');
if (this.showOnlySelected) {
    return;
}
    //console.log('Load More Start here...');
    if (this.isLoading || this.isSearchActive || (this.displayedBillingRecords.length >= this.arData.length && this.alltransactioncount === 0)) {
        return;
    }

    this.isLoading = true;
    //console.log('Length:this.displayedBillingRecords.length', this.displayedBillingRecords.length);
    //console.log('Length:this.originalBillingRecords', this.originalBillingRecords);
    //console.log('Length:this.alltransactioncount', this.alltransactioncount);
    this.toggleLoadingClass(); // Update loading class when starting load

    setTimeout(() => {
        this.isLoading = false;
        this.toggleLoadingClass(); // Hide loading after delay
     
    }, 1000); // Simulate delay for loading

    const currentSize = this.displayedBillingRecords.length;
    const nextRecords = this.arData.slice(currentSize, currentSize + this.pageSize);
    
    this.displayedBillingRecords = [...this.displayedBillingRecords, ...nextRecords];

    if (this.alltransactioncount > 0 && (this.displayedBillingRecords.length  === this.originalBillingRecords))
        {
       this.fetchStandardAllocateTransactions();
   }
   
}

toggleLoadingClass() {
    let loadingElement = this.template.querySelector('.loading');
    if (loadingElement) {
        if (this.isLoading) {
            loadingElement.classList.add('visible');
        } else {
            loadingElement.classList.remove('visible');
        }
    }
}

loadInitialData() {
    // Load initial page of records
    this.displayedBillingRecords = this.arData.slice(0, this.pageSize);
}


updateSummaryText() {
    //const displayedCount = this.isSearchActive ? this.arData.length : this.displayedBillingRecords.length;
    //this.template.querySelector('.summary-text').textContent = `Showing ${displayedCount} of ${this.arData.length} Billing Records`;
}
//previousSelectedRows = new Set(); // Store previously selected row IDs
originalBalances = {}; // Store original balances before autofill
// Sep 22 2025 - refactor the core logic into a shared method
processRowSelection(selectedRows) {
    //  logic goes here (mapping, totals, allocations...)

    //await can only be used inside an async function.
    try {
        // Retrieve the selected rows from the event
       // const selectedRows = event.detail.selectedRows;
         // Store the previous selection before making changes


        // Store only the `id` in selectedRows for row selection, but also keep the full row data for allocation
        this.selectedRows = selectedRows.map(row => row.id);  // Store only the ID for lazy loading

        // Map selected rows to keep the full data (id and clientId and Type--These will be used in autofill)
        this.selectedRowsWithClientId = selectedRows.map(row => ({
            id: row.id,
            clientId: row.clientId,
            balance: row.balance,
            originalBalance: row.balance,
            type: row.type, // Include clientId for allocation purposes
            name:row.name,
            impactAmount:row.impactAmount,
            total:row.total,
            recordDate:row.recordDate,
            externalId:row.externalId,
            batchId:row.batchId,
            offerId:row.offerId,
            client:row.client,
            RecordLink:row.RecordLink,
            accountId:row.accountId,
            clientIdLink:row.clientIdLink,
            clippBusinessId:row.clippBusinessId,
            legacyId:row.legacyId
        }));

          // Enable the checkbox only when rows are selected
    this.isCheckboxDisabled = this.selectedRowsWithClientId.length === 0;

        //console.log("Selected Rows with ClientId:", this.selectedRowsWithClientId); // Debugging selected rows
        //this.selectedClientIds = selectedRows.map(row => row.clientId); // on 3/26/2025 - O&O CCO return all invoices on CCO AR account.  Do not limit on selling client
           this.selectedClientIds = selectedRows.map(row => row.accountId);
        // Check if any rows are selected to enable or disable the "View Invoices" button
        if (this.selectedRows.length === 0) {
            this.clientInvoiceData = []; // Clear the invoice data if no rows are selected
            this.displayedInvoiceCount = 0;
            this.totalInvoiceCount = 0;
            this.isViewInvoiceButtonDisabled = true;
            this.isAllocationsComplete = true;
            this.isClearDisabled = true;
        } else {
            this.isViewInvoiceButtonDisabled = false;
        }

        // Initialize totals
        let paymentTotal = 0;
        let availablePayment = 0;
        let creditTotal = 0;
        let availableCredit = 0;
        let debitTotal = 0;
        let availableDebit = 0;

        // Iterate over selected rows and categorize totals based on type
        selectedRows.forEach(row => {
            let amount = parseFloat(row.balance) || 0; // Ensure balance is a valid number
            amount = amount.toFixed(2); // Always show two decimal places

            // Convert back to float for calculation after formatting
            amount = parseFloat(amount);

            if (row.type === 'Payment') {
                paymentTotal += amount;
                availablePayment += amount;
            } else if (row.type === 'Credit Note') {
                creditTotal += amount;
                availableCredit += amount;
            } else if (row.type === 'Debit Note') {
                debitTotal += amount;
                availableDebit += amount;
            }
        });

        // Calculate derived totals with two decimals
        this.paymentTotal = paymentTotal.toFixed(2);  // Keep as string with two decimals
        this.availablePayment = availablePayment.toFixed(2);  // Keep as string with two decimals
        this.creditTotal = creditTotal.toFixed(2);  // Keep as string with two decimals
        this.availableCredit = availableCredit.toFixed(2);  // Keep as string with two decimals
        this.debitTotal = debitTotal.toFixed(2);  // Keep as string with two decimals
        this.availableDebit = availableDebit.toFixed(2);  // Keep as string with two decimals

        // Calculate net totals with two decimals
        this.netTotal = (debitTotal - availablePayment - availableCredit).toFixed(2);
        this.availablenetTotal = (debitTotal - availablePayment - availableCredit).toFixed(2);

        // Store selected Payments, Credits, and Debits separately
        this.selectedPayments = selectedRows.filter(row => row.type === 'Payment');
        //console.log('Selected Payments:', JSON.stringify(this.selectedPayments));

        this.selectedCredits = selectedRows.filter(row => row.type === 'Credit Note');
        //console.log('Selected Credits:', JSON.stringify(this.selectedCredits));

        this.selectedDebits = selectedRows.filter(row => row.type === 'Debit Note');
        //console.log('Selected Debits:', JSON.stringify(this.selectedDebits));

        // Create a grouped object for easy access
        this.selectedData = {
            payments: this.selectedPayments,
            credits: this.selectedCredits,
            debits: this.selectedDebits
        };

        //console.log('Grouped Selected Data:', JSON.stringify(this.selectedData));
       // this.clearAllocations();

    } catch (error) {
        console.error("Error in handleRowSelection:", error);
    }

   // **Check if invoices are present before clearing allocations**
               // **Check if invoices are present before clearing allocations**
        if (this.clientInvoiceData.length > 0) {

            const hasAllocations = this.updatedInvoices.some(invoice => 
                Number(invoice.allocateCredits) > 0 || 
                Number(invoice.allocatePayments) > 0 || 
                Number(invoice.allocateDebits) > 0
            );
            
            // Count: If any allocation is greater than 0, return 1; otherwise, return 0
            const allocationCount = hasAllocations ? 1 : 0;
            
            //console.log("Allocation Count:", allocationCount);
            if (allocationCount > 0) {
        
            // Clear the allocated values after the user acknowledges
            //console.log('Clearing the values on the invoice table due to selection...');
            this.clearAllocations(); // Clear auto-allocated values
           // this.showToast("Warning", "Allocated amounts have been cleared from the invoices. Please autofill the values or update them manually.", "warning");
              // Show the message with OK button
        // Trigger modal display
        this.showModalARRow();
           
        }

        }
   
}
async handleRowSelection(event) { 
    try {
        this.processRowSelection(event.detail.selectedRows);
    } catch (error) {
        console.error("Error in handleRowSelection:", error);
    }  
    
}

// Lazy load more invoices
handleLoadMoreInvoices(event) {
    try {
        if (this.displayedInvoiceCount >= this.totalInvoiceCount) {
            //console.log("All invoices loaded.");
            this.isLoadingInvoices = false;
            event.target.isLoading = false; // Ensure loading state is reset
            return;
        }

        // Set loading state
        this.isLoadingInvoices = true;
        event.target.isLoading = true;
       // document.body.style.overflow = 'hidden';  // Disable the outer scroll when loading
        setTimeout(() => {
            const start = this.displayedInvoiceCount;
            const end = start + this.pageSize;
            const newInvoices = this.initialInvoiceData.slice(start, end);

            if (newInvoices.length > 0) {
                this.clientInvoiceData = [...this.clientInvoiceData, ...newInvoices];
                this.displayedInvoiceCount = this.clientInvoiceData.length;
                //console.log(`Loaded ${this.displayedInvoiceCount} out of ${this.totalInvoiceCount} invoices`);
            }

            // Reset loading state properly
            this.isLoadingInvoices = false;
            if (event && event.target) {
                event.target.isLoading = false;
            }
            //document.body.style.overflow = '';  // Disable the outer scroll when loading
        }, 1000);
    } catch (error) {
        console.error("Error in handleLoadMoreInvoices:", error);
        this.isLoadingInvoices = false;
        if (event && event.target) {
            event.target.isLoading = false;
        }
    }
}





handleRowDeselection(event) {
    const selectedRows = event.detail.selectedRows;
//console.log('Deselected'+selectedRows);
}



// Retrieve Invoice results based on slected clients
handleInvoiceViewButtonClick() {
    //console.log('Fetching invoices...');
    this.clearPreviousErrors();
    this.isRecordProcessing = true;
    this.clientInvoiceData = []; // Clear previous data
    this.fetchClientRelatedInvoices();
}

clearPreviousErrors() {
    let editableTable = this.template.querySelector('lightning-datatable[data-id="editableTable"]');
    if (editableTable) {
        editableTable.errors = {};  // Reset errors on the table
        editableTable.draftValues = [];  // Reset draft values (which might contain errors)
    }
}

// Fetch Payment/Debit/Crit using Apex method and store results 2/24/2025
fetchClientRelatedInvoices() {
    this.isInvoiceProcessing = true; // start spinner here also
    getRelatedInvoices({
        accountIds: this.selectedClientIds,
        invoiceName: this.allocateInvoiceNumber,
        fromDate: this.allocateInvoiceFromDate,
        toDate: this.allocateInvoiceToDate,
        actionType : this.selectedType
    })
    .then(result => {
        //console.log('Invoices Retrieved:', JSON.stringify(result));
      
        if(result.length)
        {this.isAllocationsComplete = false;
        this.isAllocateButtonDisabled = false;
        }//Enable Autofill 
        // Map over the result and assign default values
        this.clientInvoiceData = result.map(allInv => ({
            ...allInv,
            InvoiceLink:'/'+allInv.Id,
            sellingClient: allInv.blng__Account__r.Name === 'CCO Accounts Receivable'
                                ? allInv.blng__InvoiceInvoiceLines__r[0].blng__OrderProduct__r.Order.Account.Name 
                                : allInv.blng__Account__r.Name,
           /* clientId: allInv.blng__Account__r.Name === 'CCO Accounts Receivable'
                            ? allInv.blng__InvoiceInvoiceLines__r[0].blng__OrderProduct__r.Order.Account.Id 
                            : allInv.blng__Account__r.Id,*/
                            clientId: allInv.blng__Account__r.Id,
            allocateCredits: Number(allInv.allocateCredits) || 0,
            allocatePayments: Number(allInv.allocatePayments) || 0,
            allocateDebits: Number(allInv.allocateDebits) || 0,
            expectedBalance: Number(allInv.blng__Balance__c),
            invoiceDate:allInv.blng__InvoiceDate__c
        }));

        // Store all data for lazy loading and searching
        this.initialInvoiceData = [...this.clientInvoiceData];

        // Ensure only the first page is displayed initially
        this.clientInvoiceData = this.clientInvoiceData.slice(0, this.pageSize);
        this.displayedInvoiceCount = this.clientInvoiceData.length;  // Should be page size (5)
        this.totalInvoiceCount = this.initialInvoiceData.length;  // Total invoices (26)

        this.isDataFetched = true; // Mark data as fetched
        //console.log('INVOICE:'+JSON.stringify(this.clientInvoiceData));
    })
    .catch(error => {
        console.error('Error fetching invoices:', error);
        this.clientInvoiceData = [];
        this.displayedInvoiceCount = 0;
        this.totalInvoiceCount = 0;
        this.isDataFetched = false;
    }) .finally(() => {
        console.log('Finally Executed....');
          this.isRecordProcessing = false;
           this.isInvoiceProcessing = false; 
    });
}


// Handle search event for invoices
handleInvoiceSearch(event) {
    this.searchTerm = event.target.value.toLowerCase();

    // If no data is fetched, show toast warning to fetch data first
    if (!this.isDataFetched) {
        this.showToast('Error', 'Please retrieve data before searching.', 'error');
        return;
    }

    if (this.searchTerm === '') {
        //console.log('Input cleared manually (X symbol)');
        // Reset to initial data considering all loaded records (account for lazy loading)
        this.clientInvoiceData = [...this.initialInvoiceData.slice(0, this.pageSize)];
        this.displayedInvoiceCount = this.clientInvoiceData.length;
        this.totalInvoiceCount = this.initialInvoiceData.length; // Total before filtering
    } else {
        const filteredInvoices = this.initialInvoiceData.filter(inv =>
            (inv.sellingClient && inv.sellingClient.toLowerCase().includes(this.searchTerm)) ||
            (inv.Name && inv.Name.toLowerCase().includes(this.searchTerm)) ||
            (inv.ZVP_Invoiced_Products__c && inv.ZVP_Invoiced_Products__c.toLowerCase().includes(this.searchTerm))
        );

        if (filteredInvoices.length === 0) {
            this.showToast('Warning', 'No invoices found matching the search criteria.', 'warning');
        }

        // Update the filtered data and slice for pagination (lazy loading)
        this.clientInvoiceData = filteredInvoices.slice(0, this.pageSize);
        this.displayedInvoiceCount = this.clientInvoiceData.length;  // Displayed count after filtering
        this.totalInvoiceCount = filteredInvoices.length;  // Total count after filtering
    }
}

  // Handle Cell Change in DataTable
  handleCellChange(event) {
   // Clear errors before handling new cell change
    this.clearPreviousErrors();
    const updatedFields = event.detail.draftValues;
    //console.log('Updated Fields:', JSON.stringify(updatedFields));

    if (!updatedFields || updatedFields.length === 0) {
        console.warn('No updates detected.');
        return;
    }

    let validationErrors = {};

    updatedFields.forEach(updated => {
        const { Id, allocatePayments, allocateCredits, allocateDebits } = updated;
         let isValidRow = true;
        let errorMessages = {
            allocatePayments: [],
            allocateCredits: [],
            allocateDebits: []
        };

        //console.log(`Validating value for allocatePayments:`, allocatePayments);
        //console.log(`Validating value for allocateCredits:`, allocateCredits);
        //console.log(`Validating value for allocateDebits:`, allocateDebits);

        let matchingRow = this.clientInvoiceData.find(row => row.Id === Id);
        if (!matchingRow) return;
        
        let invoiceBalance = Number(matchingRow.blng__Balance__c) || 0;
        let currentAllocatePayments = Number(matchingRow.allocatePayments) || 0;
        let currentAllocateCredits = Number(matchingRow.allocateCredits) || 0;
        let currentAllocateDebits = Number(matchingRow.allocateDebits) || 0;
        
        // Running balances for payments, credits, and debits
        let availablePayment = Number(this.availablePayment) || 0;
        let availableCredit = Number(this.availableCredit) || 0;
        let availableDebit = Number(this.availableDebit) || 0;
        
        if (allocatePayments !== undefined && allocatePayments !== null) {
            let value = String(allocatePayments);
        

            //console.log('Invoice Row Client: ' + matchingRow.clientId);

            // Find the matching payment for the selected client
            let matchingPayment = this.selectedPayments.find(
                (payment) => payment.clientId === matchingRow.clientId
            );

            //console.log('let matchingPayment: ', matchingPayment);

            // Get the entered amount for allocation
            const numericValue1 = parseFloat(value);
if(this.selectedType === 'Standard')
{
            if (!matchingPayment) {
                errorMessages.allocatePayments.push(
                    `No payment found for the client related to this invoice. Cannot allocate payments (${numericValue1.toFixed(2)}).`
                );
                isValidRow = false;
            } else {
                // Check if there are any invoices for the client related to this payment
                let matchingInvoices = this.clientInvoiceData.filter(
                    (invoice) => invoice.clientId === matchingPayment.clientId
                );

                // If there are no invoices for the selected payment's client, prevent allocation
                if (matchingInvoices.length === 0) {
                    errorMessages.allocatePayments.push(
                        `No invoices found for the client related to this payment. Cannot allocate payments (${numericValue1.toFixed(2)}).`
                    );
                    isValidRow = false;
                }
            }
        }

            // Validate if value is a valid number
            const validNumberRegex = /^-?\d*(\.\d+)?$/;
            if (!validNumberRegex.test(value)) {
                errorMessages.allocatePayments.push(`Allocate Payments must be a valid number.`);
                isValidRow = false;
            }
        
            const numericValue = parseFloat(value);
            if (numericValue < 0) {
                errorMessages.allocatePayments.push(`${numericValue.toFixed(2)} is invalid. Allocate Payments cannot be negative.`);
                isValidRow = false;
            }
        
            // Expected balance check
            let expectedBalance = invoiceBalance - numericValue - currentAllocateCredits + currentAllocateDebits;
            if (expectedBalance < 0) {
                errorMessages.allocatePayments.push(`Allocate Payments (${numericValue.toFixed(2)}) cannot cause Expected Balance (${expectedBalance.toFixed(2)}) to be negative.`);
                isValidRow = false;
            }
        
            // If user is reducing the allocation, return the difference back to availablePayment
            if (numericValue < currentAllocatePayments) {
                let difference = currentAllocatePayments - numericValue;
                this.availablePayment += difference; // Increase available payment balance
            }
        
            // If user is increasing the allocation, ensure it does not exceed availablePayment
            if (numericValue > currentAllocatePayments) {
                let increaseAmount = numericValue - currentAllocatePayments;
                if (increaseAmount > availablePayment) {
                    errorMessages.allocatePayments.push(`Allocate Payments (${numericValue.toFixed(2)}) cannot exceed Available Payment Balance (${availablePayment.toFixed(2)}).`);
                    isValidRow = false;
                } else {
                    this.availablePayment -= increaseAmount; // Reduce available payment balance
                }
            }
        
            // Ensure available payment does not go negative
            this.availablePayment = Math.max(0, this.availablePayment);
        }
        
        // Validate allocateCredits
                    
                if (allocateCredits !== undefined && allocateCredits !== null) {
                    let value = String(allocateCredits);
                    // Find the corresponding selected credit note for this invoice row
                    //console.log('Invoice Row Client: ' + matchingRow.clientId);
                        // Find the matching credit note for the selected client
                        let matchingCredit = this.selectedCredits.find(
                            (credit) => credit.clientId === matchingRow.clientId
                        );

                        //console.log('let matchingCredit: ', matchingCredit);
                        const numericValue1 = parseFloat(value);
                        // Check if matchingCredit is found
                        if(this.selectedType === 'Standard'){
                            if(numericValue1 != 0)
                            {
                        if (!matchingCredit) {
                            errorMessages.allocateCredits.push(
                                `No credit note found for the client related to this invoice. Cannot allocate credits (${numericValue1.toFixed(2)}).`
                            );
                            isValidRow = false;
                        } else {
                            // Check if there are any invoices for the client related to this credit note
                            let matchingInvoices = this.clientInvoiceData.filter(
                                (invoice) => invoice.clientId === matchingCredit.clientId
                            );

                            // If there are no invoices for the selected credit's client, prevent allocation
                            if (matchingInvoices.length === 0) {
                                errorMessages.allocateCredits.push(
                                    `No invoices found for the client related to this credit note. Cannot allocate credits.`
                                );
                                isValidRow = false;
                            }
                        }
                    }// if(numericValue1 != 0)
                            
                    }//if(this.selectedType === 'Standard')


                    // Validate if value is a valid number
                    const validNumberRegex = /^-?\d*(\.\d+)?$/;
                    if (!validNumberRegex.test(value)) {
                        errorMessages.allocateCredits.push(`Allocate Credits must be a valid number.`);
                        isValidRow = false;
                    }

                    const numericValue = parseFloat(value);
                    if (numericValue < 0) {
                        errorMessages.allocateCredits.push(`${numericValue.toFixed(2)} is invalid. Allocate Credits cannot be negative.`);
                        isValidRow = false;
                    }

                    // Expected balance check
                    let expectedBalance = invoiceBalance - currentAllocatePayments - numericValue + currentAllocateDebits;
                    if (expectedBalance < 0) {
                        errorMessages.allocateCredits.push(`Allocate Credits (${numericValue.toFixed(2)}) cannot cause Expected Balance (${expectedBalance.toFixed(2)}) to be negative.`);
                        isValidRow = false;
                    }

                    // If user is reducing the allocation, return the difference back to availableCredit
                    if (numericValue < currentAllocateCredits) {
                        let difference = currentAllocateCredits - numericValue;
                        this.availableCredit += difference; // Increase available credit balance
                    }

                    // If user is increasing the allocation, ensure it does not exceed availableCredit
                    if (numericValue > currentAllocateCredits) {
                        let increaseAmount = numericValue - currentAllocateCredits;
                        if (increaseAmount > availableCredit) {
                            errorMessages.allocateCredits.push(`Allocate Credits (${numericValue.toFixed(2)}) cannot exceed Available Credit Balance (${availableCredit.toFixed(2)}).`);
                            isValidRow = false;
                        } else {
                            this.availableCredit -= increaseAmount; // Reduce available credit balance
                        }
                    }

                    // Ensure available credit does not go negative
                    this.availableCredit = Math.max(0, this.availableCredit);
                }


        // Validate allocateDebits
            if (allocateDebits !== undefined && allocateDebits !== null) {
                let value = String(allocateDebits);

                //console.log('Invoice Row Client: ' + matchingRow.clientId);

                    // Find the matching debit note for the selected client
                    let matchingDebit = this.selectedDebits.find(
                        (debit) => debit.clientId === matchingRow.clientId
                    );

                   ;

                    const numericValue1 = parseFloat(value);
                     console.log('Applied Amount ', numericValue1)
                    if(this.selectedType === 'Standard'){
                        if(numericValue1 != 0)
                        {
                    if (!matchingDebit && numericValue1 != 0) {
                        errorMessages.allocateDebits.push(
                            `No debit note found for the client related to this invoice. Cannot allocate debits (${numericValue1.toFixed(2)}).`
                        );
                        isValidRow = false;
                    } else {
                        // Check if there are any invoices for the client related to this debit note
                        let matchingInvoices = this.clientInvoiceData.filter(
                            (invoice) => invoice.clientId === matchingDebit.clientId
                        );

                        // If there are no invoices for the selected debit's client, prevent allocation
                        if (matchingInvoices.length === 0) {
                            errorMessages.allocateDebits.push(
                                `No invoices found for the client related to this debit note. Cannot allocate debits (${numericValue1.toFixed(2)}).`
                            );
                            isValidRow = false;
                        }
                    }
                }//if(numericValue1 != 0)
                }//if(this.selectedType === 'Standard')

                // Validate if value is a valid number
                const validNumberRegex = /^-?\d*(\.\d+)?$/;
                if (!validNumberRegex.test(value)) {
                    errorMessages.allocateDebits.push(`Allocate Debits must be a valid number.`);
                    isValidRow = false;
                }

                const numericValue = parseFloat(value);
                if (numericValue < 0) {
                    errorMessages.allocateDebits.push(`${numericValue.toFixed(2)} is invalid. Allocate Debits cannot be negative.`);
                    isValidRow = false;
                }

                // Expected balance check
                let expectedBalance = invoiceBalance - currentAllocatePayments - currentAllocateCredits + numericValue;
               /* if (expectedBalance < 0) {
                    errorMessages.allocateDebits.push(`Allocate Debits (${numericValue.toFixed(2)}) cannot cause Expected Balance (${expectedBalance.toFixed(2)}) to be negative.`);
                    isValidRow = false;
                }*///11/13/2025 https://valpakitss.atlassian.net/browse/CRM-59712

                // If user is reducing the allocation, return the difference back to availableDebit
                if (numericValue < currentAllocateDebits) {
                    let difference = currentAllocateDebits - numericValue;
                    this.availableDebit += difference; // Increase available debit balance
                }

                // If user is increasing the allocation, ensure it does not exceed availableDebit
                if (numericValue > currentAllocateDebits) {
                    let increaseAmount = numericValue - currentAllocateDebits;
                    if (increaseAmount > availableDebit) {
                        errorMessages.allocateDebits.push(`Allocate Debits (${numericValue.toFixed(2)}) cannot exceed Available Debit Balance (${availableDebit.toFixed(2)}).`);
                        isValidRow = false;
                    } else {
                        this.availableDebit -= increaseAmount; // Reduce available debit balance
                    }
                }

                // Ensure available debit does not go negative
                this.availableDebit = Math.max(0, this.availableDebit);
            }


        // Only apply validation errors for the fields that are invalid
        if (errorMessages.allocatePayments.length > 0) {
            validationErrors[Id] = {
                title: 'Validation Error',
                messages: errorMessages.allocatePayments,
                fieldNames: ['allocatePayments']
            };
        }

        if (errorMessages.allocateCredits.length > 0) {
            validationErrors[Id] = {
                title: 'Validation Error',
                messages: errorMessages.allocateCredits,
                fieldNames: ['allocateCredits']
            };
        }

        if (errorMessages.allocateDebits.length > 0) {
            validationErrors[Id] = {
                title: 'Validation Error',
                messages: errorMessages.allocateDebits,
                fieldNames: ['allocateDebits']
            };
        }

    
            if (isValidRow) {
                
                const newRow = { ...matchingRow, ...updated };
                newRow.expectedBalance = invoiceBalance - 
                    (Number(newRow.allocatePayments) || 0) - 
                    (Number(newRow.allocateCredits) || 0) + 
                    (Number(newRow.allocateDebits) || 0);
            
                let existingIndex = this.updatedInvoices.findIndex(row => row.Id === Id);
                if (existingIndex !== -1) {
                    // Update the existing row with the latest values
                    this.updatedInvoices[existingIndex] = newRow;
                } else {
                    // Add new row if not already present
                    this.updatedInvoices = [...this.updatedInvoices, newRow];
                }
            
                // Update the main data table as well
                this.clientInvoiceData = this.clientInvoiceData.map(row => 
                    row.Id === Id ? newRow : row
                );
                 // Enable the clear button if any row has been updated
       
                //console.log('Updated Invoices:', JSON.stringify(this.updatedInvoices));
            }
    });

    // Set errors and update data table -- enable this 3/1
    this.errors = Object.keys(validationErrors).length > 0 ? { rows: validationErrors } : {};
    let editableTable = this.template.querySelector('lightning-datatable[data-id="editableTable"]');
    if (editableTable) {
       editableTable.errors = this.errors;
    }

     // Set the validation error flag
     this.hasValidationErrors = Object.keys(validationErrors).length > 0;
 
    this.recalculateAvailableAmounts();

   if (editableTable) {
        editableTable.draftValues = [];
    }

 
        
}






// Recalculate Available Balances after data update
recalculateAvailableAmounts() {
    let allocatedPayment = this.clientInvoiceData.reduce((sum, row) => sum + (Number(row.allocatePayments) || 0), 0);
    let allocatedCredit = this.clientInvoiceData.reduce((sum, row) => sum + (Number(row.allocateCredits) || 0), 0);
    let allocatedDebit = this.clientInvoiceData.reduce((sum, row) => sum + (Number(row.allocateDebits) || 0), 0);

    this.availablePayment = Math.max(0, Math.round((this.paymentTotal - allocatedPayment) * 100) / 100);
    this.availableCredit = Math.max(0, Math.round((this.creditTotal - allocatedCredit) * 100) / 100);
    this.availableDebit = Math.max(0, Math.round((this.debitTotal - allocatedDebit) * 100) / 100);

    this.availablenetTotal = Math.round((this.availableDebit - this.availablePayment - this.availableCredit) * 100) / 100;

   /* //console.log('Available Payment:', this.availablePayment.toFixed(2));
    //console.log('Available Credit:', this.availableCredit.toFixed(2));
    //console.log('Available Debit:', this.availableDebit.toFixed(2));
    //console.log('Available Net Total:', this.availablenetTotal.toFixed(2));*/
}



get isAutoFillButtonDisabled() {
    return this.clientInvoiceData.length === 0; 
}
get isViewInvoiceButtonDisabled() {
    return this.selectedRows.length === 0; 
}

get isClearButtonEnabled() {
    return this.updatedInvoices.length === 0;
}

get isStandard() {
    return this.selectedType === 'Standard'; 
}
handleFilterChange(event) {
    const field = event.target.dataset.field;
    this[field] = event.target.value; 
}
handleFromDateChangeAllocate(event) {
    this.fromDate = event.detail.value;
    //console.log('handleFromDateChange:' + this.fromDate);
}
handleToDateChangeAllocate(event) {
    this.toDate = event.detail.value;
    //console.log('handleFromDateChange:' + this.toDate);
}
handleFromDateChangeUnAllocate(event) {
    this.fromDate = event.detail.value;
    //console.log('handleFromDateChange:' + this.fromDate);
}
handleToDateChangeUnAllocate(event) {
    this.toDate = event.detail.value;
    //console.log('handleFromDateChange:' + this.toDate);
}
handleInvoiceFromDateChange(event) {
    this.allocateInvoiceFromDate = event.detail.value;
    //console.log('handleFromDateChange:' + this.allocateInvoiceFromDate);
}
handleInvoiceToDateChange(event) {
    this.allocateInvoiceToDate = event.detail.value;
    //console.log('handleToDateChange:' + this.allocateInvoiceToDate);
}
showToast(title, message, variant) {
    const event = new ShowToastEvent({
        title: title,
        message: message,
        variant: variant
    });
    this.dispatchEvent(event);
}


// All sorting here.....
 // Biling table records
 billlinghandleSort(event) {
    this.sortBy = event.detail.fieldName;
    this.sortDirection = event.detail.sortDirection;
    //console.log('billingSort..'+this.sortBy + this.sortDirection);

    // Sort entire dataset before slicing for lazy load
    this.arData = this.sortData([...this.arData], this.sortBy, this.sortDirection);
    
    // Update displayed records
    this.displayedBillingRecords = [...this.arData.slice(0, this.displayedBillingRecords.length)];
}

sortData(data, fieldName, direction) {
    return data.sort((a, b) => {
        let aValue = a[fieldName];
        let bValue = b[fieldName];

        // Ensure undefined/null values don't cause errors
        aValue = aValue !== undefined && aValue !== null ? aValue : '';
        bValue = bValue !== undefined && bValue !== null ? bValue : '';

        // Sorting for URL fields based on related labels
        if (fieldName === 'clientIdLink') {
            aValue = a.client ? a.client.toLowerCase() : '';
            bValue = b.client ? b.client.toLowerCase() : '';
        } else if (fieldName === 'RecordLink') {
            aValue = a.name ? a.name.toLowerCase() : '';
            bValue = b.name ? b.name.toLowerCase() : '';
        }

        // Numeric fields sorting
        if (['total', 'balance', 'impactAmount'].includes(fieldName)) {
            aValue = parseFloat(aValue) || 0;
            bValue = parseFloat(bValue) || 0;
            return direction === 'asc' ? aValue - bValue : bValue - aValue;
        }

        // Date sorting
        if (fieldName === 'recordDate') {
            return direction === 'asc'
                ? new Date(aValue) - new Date(bValue)
                : new Date(bValue) - new Date(aValue);
        }

        // Default string comparison
        aValue = aValue.toString().toLowerCase();
        bValue = bValue.toString().toLowerCase();
        return direction === 'asc' ? aValue.localeCompare(bValue) : bValue.localeCompare(aValue);
    });
}


handleSortInvoices(event) {
    this.sortBy = event.detail.fieldName;
    this.sortDirection = event.detail.sortDirection;
    // Sort data and update billing records
    this.clientInvoiceData = this.sortData([...this.clientInvoiceData], this.sortBy, this.sortDirection);
    this.clientInvoiceData = [...this.clientInvoiceData.slice(0, this.pageSize)];
}

// Show the modal
showModalARRow() {
    this.isModalOpenARRow = true;
}

// Close the modal
handleClose() {
    this.isModalOpenARRow = false;
}
connectedCallback(){
    //initial data range set on AR filters
    /*let today = new Date();
    let sixMonthsAgo = new Date();
    sixMonthsAgo.setMonth(today.getMonth() - 6);
    this.fromDate = sixMonthsAgo.toISOString().split('T')[0]; // Format as YYYY-MM-DD
    this.toDate = today.toISOString().split('T')[0];*/
        //disable Clear and Autofill
    this.isClearDisabled = true;
    this.isAllocationsComplete = true;
    this.isAllocateButtonDisabled = true;

}
// When checkbox is toggled
handleShowSelectedToggle(event) {
    this.showOnlySelected = event.target.checked;

    if (this.showOnlySelected) {
        this.isLoading = true;
        this.displayedBillingRecordsTemp = [...this.displayedBillingRecords];
        this.displayedBillingRecords = [...this.selectedRowsWithClientId];
       this.isLoading = false;
    } else {
        this.isLoading = false;
        //this.displayedBillingRecords = this.displayedBillingRecordsTemp.slice(0, this.pageSize);
        this.displayedBillingRecords = [...this.displayedBillingRecordsTemp];
    }
}


// Track recordId and objectApiName from URL
@wire(CurrentPageReference)
getStateParameters(currentPageReference) {
    if (currentPageReference) {
        this.recordId = currentPageReference.state.c__recordId;
        this.objectApiName = currentPageReference.state.c__object;
        this.isRecordPage = !!this.recordId;
       
/*
       this.billingRecord = null;
        this.billingName = null;
        this.billingNameMessage = null;
        this.isArDataLoadedForRecordPage = false;*/

        console.log('Navigated to new recordId: ' + this.recordId+'Object:'+this.objectApiName );
    }
}



    // Navigate back to Payment record in a new tab
 handleBackToPayment() {
   

        

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,        // the Payment Id you passed in URL
                objectApiName: this.objectApiName,
                actionName: 'view'
            }
        });
    }

isArDataLoadedForRecordPage = false;



     // Get billing record details
 @wire(getBillingRecord, { recordId: '$recordId', objectApiName: '$objectApiName' })
wiredBillingRecord({ error, data }) {

      // Only proceed if recordId exists
    if (!this.recordId) {
        return;
    }

    if (data) {
        
        console.log('Wire called for record: ' + this.recordId, JSON.parse(JSON.stringify(data)));
        this.hasMoreRecords = false; // Showing 1 of 1+ billing records this showing +1 
        // Name comes directly from the SObject
        this.billingName = data.Name;
        console.log('billingName :' + this.billingName);

        // Message depends on record type
        if (this.objectApiName === 'blng__Payment__c') {
            this.billingNameMessage = 'payments';
        } else if (this.objectApiName === 'blng__CreditNote__c') {
            this.billingNameMessage = 'credits';
        } else if (this.objectApiName === 'blng__DebitNote__c') {
            this.billingNameMessage = 'debits';
        }

        // Derive action type from related fields
        const franchiseName = data.blng__Account__r?.ZVP_Franchise__r?.Name;
        const isFAD = data.ZVP_Source_Inbound_Queue__r?.ZVP_Is_FAD__c;
        const sellingClientStatus =
            data.ZVP_Source_Inbound_Queue__r?.ZVP_Selling_Client__r?.ZVP_Franchise__r?.ZVP_Franchise_s_Status__c;
        const inboundQueueId = data.ZVP_Source_Inbound_Queue__c;

        this.selectedType = this.determineActionType(
            franchiseName,
            isFAD,
            sellingClientStatus,
            inboundQueueId
        );

        console.log('Derived actionType => ' + this.selectedType);

        this.billingRecord = this.billingName; // this the key input 

          // Update arColumns based on derived type
        this.updateArColumnsBasedOnType();

        // Reset state & fetch fresh (your existing logic)
        this.clientInvoiceData = [];
        this.arData = [];
        this.lastFetchedPaymentId = null;
        this.lastFetchedCreditNoteId = null;
        this.lastFetchedDebitNoteId = null;
        this.isInitialDataLoaded = false;

        this.fetchStandardAllocateTransactions(
            this.selectRowAndFetchInvoices.bind(this)
        );

    } else if (error) {
        console.error('Error fetching record:', error);
    }
}

      // Callback: select row and fetch invoices
    selectRowAndFetchInvoices() {
        console.log('I am executing...');
    this.isInvoiceProcessing= true;
        const row = this.arData.find(r => r.id.startsWith(this.recordId));
         console.log('ROW Data:'+row);
        if (row) {
             this.processRowSelection([row]);
            console.log('I am executing2...');
             this.selectedRows = [row.id];
            this.selectedClientIds = [row.clientId];
            this.fetchClientRelatedInvoices(); // Fetch invoices automatically
       
        }
    }
// this is called from child when action is being changed from unallocate to allocate
handleAllocateEvent() {
    console.log('Event listned...');
     //Bug/Issue reported by Carly:if switch from allocate to unallocate and then do redirect again, it is staying on unallocate
    this.isAllocate = true;
    this.isUnallocate = false;
    this.selectedAction = 'Allocate';
    this.hasMoreRecords = false; //will remove + from Showing 1 of 1+ billing records t
}


determineActionType(franchiseName, isFAD, sellingClientStatus, inboundQueueId) {
    if (franchiseName !== 'CCO Accounts Receivable') {
        return 'Standard';
    }
    if (franchiseName === 'CCO Accounts Receivable' && !isFAD && sellingClientStatus === 'Owned & Operated') {
        return 'O&O CCO';
    }
    if (franchiseName === 'CCO Accounts Receivable' && !isFAD && sellingClientStatus === 'Others') {
        return 'Nonowned CCO';
    }
    if (franchiseName === 'CCO Accounts Receivable' && isFAD && inboundQueueId) {
        return 'FAD';
    }
    return 'O&O CCO';
}


updateArColumnsBasedOnType() {
    if (this.selectedType === 'Standard') {
        this.arColumns = this.fullArColumns.filter(col => col.fieldName !== 'offerId' && col.fieldName != 'clippBusinessId' && col.fieldName !== 'batchId');
    } else {
        this.arColumns = [...this.fullArColumns]; // show all columns
    }
}

connectedCallback (){

 // Update arColumns based on derived type
 console.log('Call from connected call back...');
        this.updateArColumnsBasedOnType();
}



}