import {LightningElement, api, track, wire} from 'lwc';
import getAdjustments from '@salesforce/apex/AccountingAdjustmentsController.getAdjustments';

const columns = [
    { label: 'Franchise', fieldName: 'Franchise' ,sortable: "true"},
    { label: 'Market Id', fieldName: 'MarketId' ,sortable: "true"},
  //  { label: 'Account Owner', fieldName: 'AccountOwner' ,sortable: "true"},
    { label: 'Account', fieldName: 'AccountName' ,sortable: "true"},
    { label: 'Client Id', fieldName: 'ClientExtId' ,sortable: "true"},
    { label: 'Invoice/ CN', fieldName: 'TargetName' ,sortable: "true"},
    { label: 'Adjustment', fieldName: 'NoteName' ,sortable: "true"},
    { label: 'Adjustment Date', fieldName: 'PostingDate' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"}, 
    { label: 'Allocation Date', fieldName: 'AllocationDate' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},     
  //  { label: 'Note Type', fieldName: 'NoteType', sortable: "true" },
   // { label: 'Invoice', fieldName: 'InvoiceUrl', type: 'url',  typeAttributes: {label: { fieldName: 'InvoiceNumber' }, target: '_self'}, sortable: "true"},
    { label: 'Adjustment Type', fieldName: 'AdjustmentType' ,sortable: "true"},
    { label: 'Total', fieldName: 'Total' , type: 'currency', sortable: "true"},
    { label: 'Write-Off', fieldName: 'WriteOff' , type: 'currency', sortable: "true"},
    { label: 'Non Write-Off', fieldName: 'NonWriteOff' , type: 'currency', sortable: "true", cellAttributes:{class: 'slds-cell-buffer_right'}},
];


export default class LwcAdjustments extends LightningElement {

  //  fromDate;
 //   toDate;
    columns = columns;
    sortBy;
    sortDirection;
    chosenfromDate;
    chosenToDate;
    adjustments;
    loaded = true;
    error;
    selectedRecords = [];
    TotalSum = 0;
    WriteOffSum = 0;
    NonWriteOffSum = 0;
    @api chosenFranchiseId;

    columnHeader = ['Franchise','Market Id','Account','Client Id','Invoice/CN','Adjustment','Adjustment Date', 'Allocation Date', 'Adjustment Type',  'Total', 'Write-Off', 'Non Write-Off']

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
        this.NonWriteOffSum = 0;
        this.WriteOffSum = 0;
        getAdjustments({ fromDate: this.chosenFromDate, toDate: this.chosenToDate, franId: this.chosenFranchiseId })
            .then(result => {
                this.adjustments = result;
                this.error = undefined;
                this.loaded = true;
                console.log('view button loaded');
                
                this.adjustments.forEach(function(item) {
                    console.log('item 1:' + JSON.stringify(item));
                    // Prepare URLs for Each Related ID - NOT WORKING
                 //   item['InvoiceUrl'] = '/' + item['InvoiceId'];
                  //  item['AccountUrl'] = '/'+ item['AccountId'];
                }); 
            })
            .catch(error => {
                this.error = error;
                this.adjustments = undefined;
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
        this.adjustments.forEach(record => {
            doc += '<tr>';
            doc += '<th>'+record.Franchise+'</th>';
            doc += '<th>'+record.MarketId+'</th>';
            doc += '<th>'+record.AccountName+'</th>'; 
            doc += '<th>'+record.ClientExtId+'</th>'; 
            doc += '<th>'+record.TargetName+'</th>';
            doc += '<th>'+record.NoteName+'</th>';
            doc += '<th>'+record.PostingDate+'</th>';
            doc += '<th>'+record.AllocationDate+'</th>';
            doc += '<th>'+record.AdjustmentType+'</th>';
            doc += '<th>'+record.Total+'</th>';
            doc += '<th>'+record.WriteOff+'</th>';
            doc += '<th>'+record.NonWriteOff+'</th>';
            doc += '</tr>';
        });
        doc += '</table>';
        var element = 'data:application/vnd.ms-excel,' + encodeURIComponent(doc);
        let downloadElement = document.createElement('a');
        downloadElement.href = element;
        downloadElement.target = '_self';
        // use .csv as extension on below line if you want to export data as csv
        var currentdate = new Date(); 
        downloadElement.download = 'Adjustments '+ 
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
        this.NonWriteOffSum = 0;
        this.WriteOffSum = 0;
        // getting selected record id
        for (let i = 0; i < selectedRows.length; i++) {
            ftIds.add(selectedRows[i].Id);
            this.TotalSum = this.TotalSum + selectedRows[i].Total;
            this.NonWriteOffSum = this.NonWriteOffSum + selectedRows[i].NonWriteOff;
            this.WriteOffSum = this.WriteOffSum + selectedRows[i].WriteOff;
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
      /*  if ( sortByFieldName == 'AccountUrl')
            sortByFieldName = 'Account';
        if ( sortByFieldName == 'InvoiceUrl')
            sortByFieldName = 'Invoice';
*/
        // sort direction
        this.sortDirection = event.detail.sortDirection;

        // calling sortdata function to sort the data based on direction and selected field
        this.loaded = false;
        let parseData = JSON.parse(JSON.stringify(this.adjustments));
        this.adjustments = this.sortData(sortByFieldName, event.detail.sortDirection, parseData);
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