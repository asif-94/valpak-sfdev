import { LightningElement, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';


export default class lwcStatementView extends NavigationMixin(LightningElement) {
    
    @api recordId;
    @track selectedType = 'ClientSummary';
    @track vfPageName = 'StatementsDunningDocument';
    @track dateSource = 'InvoiceDate';
    @track fromDate = '2000-01-01';
    @track toDate = '2999-12-31';
    @track pdfUrl = '';
    

    renderedCallback() {
    if (this.recordId && !this._recordIdLogged) {
        console.log('Record ID (from renderedCallback):', this.recordId);
        this._recordIdLogged = true; // Prevent infinite re-render logs
    }
}

    get typeOptions() {
        return [
            { label: 'Client Summary', value: 'ClientSummary' },
            { label: 'Client Detailed', value: 'ClientDetailed' },
            { label: 'Internal', value: 'Internal' }
        ];
    }

    get dateOptions() {
        return [
            { label: 'Invoice Date', value: 'InvoiceDate' },
            { label: 'Invoice Earliest Service Date', value: 'EarliestServiceDate' }
        ];
    }

    get showDateInputs() {
        return this.selectedType !== 'ClientSummary';
    }

    get showDateSourceInput(){
        return this.selectedType == 'ClientDetailed';
    }

    handleTypeChange(event) {
        this.selectedType = event.detail.value;
        if(this.selectedType == 'ClientSummary'){
            this.vfPageName = 'StatementsDunningDocument';
        } else if(this.selectedType == 'ClientDetailed'){
            this.vfPageName = 'StatementsDetailedDocument';
        } else{
            //internal
            this.vfPageName = 'StatementsInternalDocument';
        }
    }

    handleFromDateChange(event) {
        this.fromDate = event.detail.value;
    }

    handleDateSourceChange(event) {
        this.dateSource = event.detail.value;
    }

    handleToDateChange(event) {
        this.toDate = event.detail.value; 
    }

    handleViewStatement() {
        if ( !this.fromDate && !this.toDate && this.fromDate > this.toDate) {   
            alert('From Date must be before To Date.');
            return;
        }
        
        this.pdfUrl = `/apex/${this.vfPageName}?Id=${this.recordId}&renderType=pdf&statementType=${this.selectedType}&fromDate=${this.fromDate}&toDate=${this.toDate}&dateSource=${this.dateSource}`;
        console.log('pdf link: '+ this.pdfUrl);
     
        
    }
}