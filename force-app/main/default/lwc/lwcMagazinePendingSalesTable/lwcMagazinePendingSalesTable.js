import { LightningElement, api, track } from 'lwc';

export default class LwcMagazinePendingSalesTable extends LightningElement {
    @api pendingsalesdata = []; // Data received from Parent Component
    @track sortedData = []; // This will hold the sorted data
    @track sortBy = 'Account'; // Default sorting column
    @track sortDirection = 'asc'; // Default sorting order

    // Column Definitions with Sorting Enabled
    columns = [
        {
            label: 'Account',
            fieldName: 'AccounLink',
            type: 'url',
            typeAttributes: { label: { fieldName: 'Account' }, target: '_blank' },
            sortable: true
        },
        { label: 'Ext Id', fieldName: 'ClientExtId', sortable: true },
        { label: 'Start Date', fieldName: 'StartDate', sortable: true },
        {
            label: 'Quote',
            fieldName: 'QuoteLink',
            type: 'url',
            typeAttributes: { label: { fieldName: 'Quote' }, target: '_blank' },
            sortable: true
        },
        { label: 'Qt Status', fieldName: 'quoteStatus', sortable: true },
        { label: 'Product', fieldName: 'ProductName', sortable: true },
        { label: 'Qty', fieldName: 'Quantity', sortable: true },
        { label: 'Amount', fieldName: 'TotalPrice', type: 'currency', sortable: true },
        { label: 'Promo', fieldName: 'Discount_Promotion', sortable: true },
        { label: 'Acct Owner', fieldName: 'AccountOwnerName', sortable: true },
        { label: 'Market', fieldName: 'Franchise', sortable: true }
    ];

    // Getter to process data and sort it
    get processedSalesData() {
        let formattedData = this.pendingsalesdata.map((row) => ({
            ...row,
            Account: row.AccountName,
            AccounLink: '/' + row.AccountId,
            Quote: row.quoteName,
            QuoteLink: '/' + row.QuoteId
        }));

        // Apply sorting to the processed data
        return this.sortData(formattedData, this.sortBy, this.sortDirection);
    }

    // Handle sorting when a column header is clicked
    handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;

        // Update the sorted data after sorting
        this.sortedData = this.sortData([...this.pendingsalesdata], this.sortBy, this.sortDirection);
    }

    // Function to sort the data based on column and direction
    sortData(data, fieldName, direction) {
        return data.sort((a, b) => {
            let aValue = a[fieldName] || '';
            let bValue = b[fieldName] || '';

            // Convert to lowercase for case-insensitive comparison
            if (typeof aValue === 'string') aValue = aValue.toLowerCase();
            if (typeof bValue === 'string') bValue = bValue.toLowerCase();

            // Compare values and return sorted data
            let comparison = aValue > bValue ? 1 : aValue < bValue ? -1 : 0;
            return direction === 'asc' ? comparison : -comparison;
        });
    }

    // Make sure sortedData is updated when data is passed to the component
    connectedCallback() {
        if (this.pendingsalesdata) {
            this.sortedData = this.sortData([...this.pendingsalesdata], this.sortBy, this.sortDirection);
        }
    }

}