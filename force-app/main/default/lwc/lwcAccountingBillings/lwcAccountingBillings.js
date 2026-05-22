import {LightningElement, api, track, wire} from 'lwc';
import getBillings from '@salesforce/apex/AccountingBillingsController.getBillings';

const columns = [
    { label: 'Franchise', fieldName: 'Franchise' ,sortable: "true"},
    { label: 'Market Id', fieldName: 'MarketId' ,sortable: "true"},
  //  { label: 'Account Owner', fieldName: 'AccountOwner' ,sortable: "true"},
    { label: 'Account', fieldName: 'AccountName' ,sortable: "true"},
    { label: 'Client Id', fieldName: 'ClientExtId' ,sortable: "true"},
    { label: 'Invoice', fieldName: 'InvoiceNumber' ,sortable: "true"},
    { label: 'Invoice Date', fieldName: 'InvoiceDate' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},   
    { label: 'Posted Date', fieldName: 'PostedDate' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},   
   // { label: 'Invoice', fieldName: 'InvoiceUrl', type: 'url',  typeAttributes: {label: { fieldName: 'InvoiceNumber' }, target: '_self'}, sortable: "true"},
    { label: 'Total', fieldName: 'Total' , type: 'currency', sortable: "true", cellAttributes:{class: 'slds-cell-buffer_right'}},

];


export default class LwcAccountingBillings extends LightningElement {

    columns = columns;
    sortBy;
    sortDirection;
    chosenFromDate;
    chosenToDate;
    billings;
    loaded = true;
    error;
    selectedRecords = [];
    TotalSum = 0;
  //  @api chosenFranchiseId;

    columnHeader = ['Franchise','Market Id','Account','Client Id','Invoice','Invoice Date','Posted Date', 'Total']

    handlefranchisechange(event) {
        event.preventDefault();

        console.log('handlefranchisechange:' + JSON.stringify(event.detail));
        if(event.detail == ""){ 
            //console.log('select fran');
            this.chosenFranchiseId = null;
        }else{
            this.chosenFranchiseId = event.detail;
        }
        console.log('franId:' + this.chosenFranchiseId);
   
    }



    handlefromdatechange(event) {
        event.preventDefault();

        console.log('handlefromdatechange:' + JSON.stringify(event.detail));
        this.chosenFromDate = event.detail.value;
        console.log('chosenFromDate:' + this.chosenFromDate);
        //validate date not in future?
    }

    handletodatechange(event) {
        event.preventDefault();

        console.log('handletodatechange:' + JSON.stringify(event.detail));
        this.chosenToDate = event.detail.value;
        console.log('chosenToDate:' + this.chosenToDate);
        //validate date not in future?
    }

    
    handleViewButtonClick(event) {
        console.log('view button clicked');
        this.loaded = false;
        this.TotalSum = 0;

        getBillings({ fromDate: this.chosenFromDate, toDate: this.chosenToDate, franId: this.chosenFranchiseId })
            .then(result => {
                this.billings = result;
                this.error = undefined;
                this.loaded = true;
                console.log('view button loaded');
                
                this.billings.forEach(function(item) {
                    console.log('item 1:' + JSON.stringify(item));
                    // Prepare URLs for Each Related ID - NOT WORKING
                 //   item['InvoiceUrl'] = '/' + item['InvoiceId'];
                  //  item['AccountUrl'] = '/'+ item['AccountId'];
                }); 
            })
            .catch(error => {
                this.error = error;
                this.billings = undefined;
                this.loaded = true;
            });
    }

    handleExcelButtonClick(event){
        console.log('export button clicked');

        // Prepare a html table
        let doc = '<table>';
        // Add styles for the table
        doc += '<style>';
        doc += 'table, th, td {';
    //    doc += '    border: 1px solid black;';
    //    doc += '    border-collapse: collapse;';
        doc += '    font-weight: normal;';
        doc += '}';          
        doc += '</style>';
        // Add all the Table Headers
        doc += '<tr>';
        this.columnHeader.forEach(element => {            
            doc += '<th>'+ element +'</th>'           
        });
        doc += '</tr>';
        // Add the data rows
        this.billings.forEach(record => {
            doc += '<tr>';
            doc += '<th>'+record.Franchise+'</th>';
            doc += '<th>'+record.MarketId+'</th>';
            doc += '<th>'+record.AccountName+'</th>';
            doc += '<th>'+record.ClientExtId+'</th>';             
            doc += '<th>'+record.InvoiceNumber+'</th>';
            doc += '<th>'+record.InvoiceDate+'</th>';
            doc += '<th>'+record.PostedDate+'</th>';
            doc += '<th>'+record.Total+'</th>';
            doc += '</tr>';
        });
        doc += '</table>';
        var element = 'data:application/vnd.ms-excel,' + encodeURIComponent(doc);
        let downloadElement = document.createElement('a');
        downloadElement.href = element;
        downloadElement.target = '_self';
        // use .csv as extension on below line if you want to export data as csv
        var currentdate = new Date(); 
        downloadElement.download = 'Billings '+ 
                                    (currentdate.getMonth()+1)  +
                                    currentdate.getDate() +
                                    currentdate.getFullYear()+
                                    currentdate.getHours() +
                                    currentdate.getMinutes() +
                                    currentdate.getSeconds() +
                                    '.xls';
        document.body.appendChild(downloadElement);
        downloadElement.click();
    }

    getSelectedRecords(event) {
        // getting selected rows
        const selectedRows = event.detail.selectedRows;

        this.recordsCount = event.detail.selectedRows.length;

        // this set eliminates the duplicates if any
        let ftIds = new Set();

         //reset
        this.TotalSum = 0;

        // getting selected record id
        for (let i = 0; i < selectedRows.length; i++) {
            ftIds.add(selectedRows[i].Id);
            this.TotalSum = this.TotalSum + selectedRows[i].Total;

        }

        // coverting to array
        this.selectedRecords = Array.from(ftIds);

        window.console.log('selectedRecords ====> ' +this.selectedRecords);
    }


    handleSortdata(event) {
        // field name

        console.log('sort fieldName' + JSON.stringify(event.detail.fieldName));
        this.sortBy = event.detail.fieldName;
        var sortByFieldName =  this.sortBy;
      //  if ( sortByFieldName == 'AccountUrl')
      //      sortByFieldName = 'Account';
      //  if ( sortByFieldName == 'InvoiceUrl')
      //      sortByFieldName = 'Invoice';

        // sort direction
        this.sortDirection = event.detail.sortDirection;

        // calling sortdata function to sort the data based on direction and selected field
        this.loaded = false;
        let parseData = JSON.parse(JSON.stringify(this.billings));
        this.billings = this.sortData(sortByFieldName, event.detail.sortDirection, parseData);
        this.loaded = true;
    }

    sortData(fieldname, direction, parseData) {
        // serialize the data before calling sort function

        // Return the value stored in the field
        let keyValue = (a) => {
            return a[fieldname];
        };

        // cheking reverse direction
        let isReverse = direction === 'asc' ? 1: -1;

        // sorting data
        parseData.sort((x, y) => {
            x = keyValue(x) ? keyValue(x) : ''; // handling null values
            y = keyValue(y) ? keyValue(y) : '';

            // sorting values based on direction
            return isReverse * ((x > y) - (y > x));
        });

        // set the sorted data to data table data
        //this.compDetails = parseData;
        return parseData;

    }

}