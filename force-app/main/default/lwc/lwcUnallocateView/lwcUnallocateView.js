import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import unallocateInvoices from '@salesforce/apex/AllocationController.unallocateInvoices';
import { NavigationMixin } from 'lightning/navigation';


export default class LwcUnallocateView extends NavigationMixin(LightningElement) {
    @track Columns = [
        {label: 'Selling Client',
            fieldName: 'accountId',
            type: 'url',
            typeAttributes: { label: { fieldName: 'sellingClient' }, target: '_blank' },sortable: true  },
        { label: 'Invoice Number',
            fieldName: 'InvoiceLink',
            type: 'url',
            typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' },
            sortable: true
 },
        { label: 'Invoice Date', fieldName: 'blng__InvoiceDate__c', type: 'date',typeAttributes: { 
            timeZone: 'UTC', 
            year: "numeric", 
            month: "short", 
            day: "2-digit" 
        }, sortable: true },
        { label: 'Products', fieldName: 'ZVP_Invoiced_Products__c' ,sortable: true},
        { label: 'Earliest Service Date', fieldName: 'ZVP_Earliest_Order_Product_Service_Date__c', type: 'date',typeAttributes: { 
            timeZone: 'UTC', 
            year: "numeric", 
            month: "short", 
            day: "2-digit" 
        }, sortable: true },
        { label: 'Total Amount', fieldName: 'blng__TotalAmount__c', type: 'currency',cellAttributes: { alignment: 'left' },sortable: true },
        { label: 'Balance', fieldName: 'blng__Balance__c', type: 'currency' , cellAttributes: { alignment: 'left' },sortable: true},
    ];

@api recordId;
@api objectApiName;
    @track isRecordProcessing = false;
    @track isRecordSubmit = false;
    @track  _invoices = [];
    @track displayedInvoices = [];
    @track isLoading = false;
    pageSize = 50;
    @track selectedRows = [];
    @track sortedData = []; // This will hold the sorted data 2/19/2025
    @track sortBy = 'sellingClient'; // Default sorting column
    @track sortDirection = 'asc'; // Default sorting order
    @track searchTerm = ''; // this for Search function
    //Model popup
    isModalOpen = false; // Popup 2/20/2025
    emailAddress = 'chiru_pabbu@valpak.com';
    @api bllingrecord;
    @api 
    get invoices() {
        return this._invoices;
    }

     // Method to show the spinner
     showSpinner() {
        this.isRecordProcessing = true;
    }

    // Method to hide the spinner
    hideSpinner() {
        this.isRecordProcessing = false;
    }
    set invoices(value) {
        if (value && value.length > 0) {
            // Transform the data to flatten reference fields
            this._invoices = value.map(inv => ({
                ...inv,
                //sellingClient: inv.blng__Account__r.Name === 'CCO Accounts Receivable' ? inv.blng__InvoiceInvoiceLines__r.blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.Name : inv.blng__Account__r.Name, // set selling client
               //sellingClient: inv.blng__Account__r.Name === 'CCO Accounts Receivable' ? inv.blng__InvoiceInvoiceLines__r.blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.Name : inv.blng__Account__r.Name, // set selling client
               sellingClient: inv.blng__Account__r?.Name === 'CCO Accounts Receivable'
               ? (inv.blng__InvoiceInvoiceLines__r?.length > 0 &&
                  inv.blng__InvoiceInvoiceLines__r[0]?.blng__OrderProduct__r?.Order?.Account?.Name
                   ? inv.blng__InvoiceInvoiceLines__r[0].blng__OrderProduct__r.Order.Account.Name
                   : 'Unknown Account') 
               : inv.blng__Account__r?.Name || 'Unknown Account',

accountId: `/lightning/r/Account/${
               inv.blng__Account__r?.Name === 'CCO Accounts Receivable'
                   ? (inv.blng__InvoiceInvoiceLines__r?.length > 0 &&
                      inv.blng__InvoiceInvoiceLines__r[0]?.blng__OrderProduct__r?.Order?.Account?.Id
                       ? inv.blng__InvoiceInvoiceLines__r[0].blng__OrderProduct__r.Order.Account.Id
                       : 'UNKNOWN_ID') 
                   : inv.blng__Account__r?.Id || 'UNKNOWN_ID'
           }/view`,
                InvoiceLink:'/'+inv.Id,
                
            }));
    
            this.loadInitialData();
        }
    }

    loadInitialData() {
        this.displayedInvoices = this._invoices.slice(0, this.pageSize);
    }

    handleLoadMore() {
        if (this.searchTerm || this.displayedInvoices.length >= this._invoices.length || this.isLoading) return;

        this.isLoading = true;
        this.toggleLoadingClass(); // Update loading class when starting load
        setTimeout(() => {
            const currentSize = this.displayedInvoices.length;
            const nextRecords = this._invoices.slice(currentSize, currentSize + this.pageSize);

            this.displayedInvoices = [...this.displayedInvoices, ...nextRecords];

            // Reset loading state
            this.isLoading = false;
            this.toggleLoadingClass(); // Hide loading after delay
            // Update UI text
            this.updateSummaryText();
        }, 1000);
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

    updateSummaryText() {
        // Updates the summary text dynamically
        this.template.querySelector('.summary-text').textContent = `Showing ${this.displayedInvoices.length} of ${this._invoices.length} Invoices`;
    }
    handleRowSelection(event) {
        //console.log('Unallocating.....');
        const selectedRows = event.detail.selectedRows;
        
        // Update the selectedRows property to keep track of selected invoice rows
        this.selectedRows = selectedRows.map(row => row.Id); // Using row.Id to track by Invoice ID
        //console.log("Selected Rows: ", this.selectedRows);
    }

    handleUnallocate() {
        if (this.selectedRows.length === 0) {
            this.showToast("Error", "Please select at least one invoice to unallocate.", "error");
            return;
        }
        if (this.selectedRows.length > 10) {
            this.showToast("Error", "You can only select up to 10 invoices to process unallocation.", "error");
            return;
        }
        this.isModalOpen = true;
    
    }

     // Handle sorting when a column header is clicked
     handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        
        //console.log('Sorting by:', this.sortBy, 'Direction:', this.sortDirection);
        
        // Sort data and update displayedInvoices
        this._invoices = this.sortData([...this._invoices], this.sortBy, this.sortDirection);
        this.displayedInvoices = [...this._invoices.slice(0, this.pageSize)];
    }
// Function to sort the data based on column and direction
sortData(data, fieldName, direction) {
    return data.sort((a, b) => {
        let aValue = a[fieldName] || '';
        let bValue = b[fieldName] || '';

        // Handle different data types
        if (typeof aValue === 'string') aValue = aValue.toLowerCase();
        if (typeof bValue === 'string') bValue = bValue.toLowerCase();

        if (typeof aValue === 'number' || aValue instanceof Date) aValue = aValue;
        if (typeof bValue === 'number' || bValue instanceof Date) bValue = bValue;

        let comparison = aValue > bValue ? 1 : aValue < bValue ? -1 : 0;
        return direction === 'asc' ? comparison : -comparison;
    });
}

handleSearch(event) {
    //console.log('Search Starts here...');
    this.searchTerm = event.target.value.toLowerCase();
    if (event.target.value === '') {
        //console.log('Input cleared manually (X symbol)');
        this.displayedInvoices = [...this._invoices.slice(0, this.pageSize)]; // Reset to default display
    }
    else{
            if (this.searchTerm) {
                this.displayedInvoices = this._invoices.filter(inv => 
                    (inv.sellingClient && inv.sellingClient.toLowerCase().includes(this.searchTerm)) ||
                    (inv.Name && inv.Name.toLowerCase().includes(this.searchTerm)) ||
                    (inv.ZVP_Invoiced_Products__c && inv.ZVP_Invoiced_Products__c.toLowerCase().includes(this.searchTerm))
                );

                // If no matching records, show a toast
            if (this.displayedInvoices.length === 0) {
                    this.showToast("Warning", "Please retrieve invoices.", "warning");
                }
            } 
            else {
                console,log('do nothing....');
            this.displayedInvoices = [...this._invoices.slice(0, this.pageSize)]; // Reset to default display
            }
  }
}

// close the modal popup
      closeModal() {
        this.isModalOpen = false;
    }

     // Handler to confirm the Unallocation action
     confirmAllocation() {
        //console.log('Allocation started for many records...');
        // Close the modal after confirmation
        this.closeModal();

     // Find the selected invoices in the displayedInvoices array
     const selectedInvoices = this.displayedInvoices.filter(inv => this.selectedRows.includes(inv.Id));
    
     // Map the selected invoices for further processing -- maybe we can procees only with Invoice ids in APEX for Unallocation
    /* const invoiceData = selectedInvoices.map(inv => ({  NOT working
         invoiceId: inv.Id,
         //accountId: inv.accountId,
         invoiceNumber: inv.Name
     }));*/
     // Update the invoiceData map to correctly pass the invoice Ids
      const invoiceData = selectedInvoices.map(inv => inv.Id); // This is an array of Ids
 
          //console.log("Unallocating Invoices:", JSON.stringify(invoiceData));
          const runAsync = invoiceData.length > 1; // Adjust this condition as per your requirement 
          this.isRecordSubmit = true;
          console.log('Filter field from child component:'+this.bllingrecord);
          //console.log('runAsync: '+runAsync);
                 // Call the Apex method to start the batch process //skipping account id based logic and will be used for allocations
                // unallocateInvoices({ invoiceIds: invoiceData.invoiceId, accountIds: invoiceData.accountId })
             unallocateInvoices({ invoiceIds: invoiceData, billingrecord: this.bllingrecord,runAsync: runAsync })
             .then(() => {
              
                 if (runAsync) {
                    this.showToast('Success', 'Batch process for unallocation has started.', 'success');
                } else {
                    this.showToast('Success', 'Unallocation process has completed.', 'success');
                }
        
                 // Clear data after submitting 2/20/2025
                 this.displayedInvoices = [];
                 this._invoices = []; // for summary length invovices
             
             })
             .catch(error => {
                this.showToast('Error', 'Error in records process: ' + error.body.message, 'error');
            })
            .finally(() => {
              this.isRecordSubmit = false; 
            });
    }//confirmAllocation()

    // clearing of search (X symbol click) - Otherwise it gives error popup
handleInputClear(event) {
    if (event.target.value === '') {
        //console.log('Input cleared manually (X symbol)');
        this.displayedInvoices = [...this._invoices]; // Reset to show all invoices
    }
}

@api
updateInvoices(filteredInvoices) {

    if(filteredInvoices == 'NO DATA') //feedig from parent lwc on chnage of Type filter
    {
        //console.log('from parent lwc:'+filteredInvoices);
       this.displayedInvoices = [];
       this._invoices = [];
    }
    else{
        //console.log('from parent lwc:'+filteredInvoices);
    this._invoices = filteredInvoices; // Update invoices with filtered data - 2/21/2025
    this.loadInitialData(); // Reset displayed invoices to the first page
}
}

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }


        // Navigate back to Payment record in a new tab
 handleBackToPayment() {
    this.dispatchEvent(new CustomEvent('allocate'));
    console.log('Event Fired...');
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,        // the Payment Id you passed in URL
                objectApiName: this.objectApiName,
                actionName: 'view'
            }
        });
    }


}