import { LightningElement, api, track } from 'lwc';

export default class LwcEnvelopeDetailsTable extends LightningElement {
    _processenvelopedata = [];

    @track sortedData = [];
    @track sortBy = 'accountName';
    @track sortDirection = 'asc';

    columns = [
        {
            label: 'Account',
            fieldName: 'accountUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'accountName' },
                target: '_blank'
            },
            sortable: true
        },
        { label: 'Ext Id', fieldName: 'externalId', sortable: true },
        { label: 'Churn%', fieldName: 'predictionScore', type: 'text', sortable: true },
        { label: 'Start Date', fieldName: 'startDateFormatted', sortable: true },
        {
            label: 'Contract',
            fieldName: 'contractUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'contractNumber' },
                target: '_blank'
            },
            sortable: true
        },
        { label: 'Product', fieldName: 'productCode', sortable: true },
        { label: 'Promotion', fieldName: 'promotion', sortable: true },
        { label: '#NTAs', fieldName: 'quantity', sortable: true },
        { label: 'Ord Amt', fieldName: 'amount', type: 'currency', sortable: true },
        { label: 'Per NTA$', fieldName: 'perNTAAmount', type: 'currency', sortable: true },
        { label: 'Commission', fieldName: 'commission', type: 'currency', sortable: true },
        { label: 'Version Name', fieldName: 'versionName', sortable: true },
        { label: 'Bundle Name', fieldName: 'bundleName', sortable: true },
        { label: 'Sales Rep', fieldName: 'salesRep', sortable: true }
    ];

    @api
    get processenvelopedata() {
        return this._processenvelopedata;
    }
    set processenvelopedata(value) {
        this._processenvelopedata = value || [];
        // Sort data immediately on data change
        this.sortedData = this.sortData([...this._processenvelopedata], this.sortBy, this.sortDirection);
    }

    handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;

        this.sortedData = this.sortData([...this._processenvelopedata], this.sortBy, this.sortDirection);
    }

    sortData(data, fieldName, direction) {
        return data.sort((a, b) => {
            let aValue = a[fieldName];
            let bValue = b[fieldName];

            // Normalize nulls
            if (aValue == null) aValue = '';
            if (bValue == null) bValue = '';

            // If values are numbers, compare as numbers
            if (typeof aValue === 'number' && typeof bValue === 'number') {
                return direction === 'asc' ? aValue - bValue : bValue - aValue;
            }

            // For dates, parse to Date objects if needed
            if (fieldName.includes('Date') && typeof aValue === 'string') {
                aValue = new Date(aValue);
                bValue = new Date(bValue);
                return direction === 'asc' ? aValue - bValue : bValue - aValue;
            }

            // String comparison
            aValue = aValue.toString().toLowerCase();
            bValue = bValue.toString().toLowerCase();
            let comparison = aValue > bValue ? 1 : aValue < bValue ? -1 : 0;

            return direction === 'asc' ? comparison : -comparison;
        });
    }

    connectedCallback() {
        // Sort initial data in case any data already set before connected
        this.sortedData = this.sortData([...this._processenvelopedata], this.sortBy, this.sortDirection);
    }
}