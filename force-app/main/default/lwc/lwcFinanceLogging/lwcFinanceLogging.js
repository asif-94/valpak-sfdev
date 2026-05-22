import {LightningElement, api, track, wire} from 'lwc';
import getFinanceTransactions from '@salesforce/apex/FinanceLoggingController.getFinanceTransactions';
import { subscribe, unsubscribe, onError, setDebugFlag, isEmpEnabled }  from 'lightning/empApi';

const columns = [
    { label: 'Franchise', fieldName: 'fran' ,sortable: "true"},
    { label: 'Market Id', fieldName: 'mId' ,sortable: "true"},
    { label: 'Account Owner', fieldName: 'own' ,sortable: "true"},
    { label: 'Account', fieldName: 'act' ,sortable: "true"},
    { label: 'Client Id', fieldName: 'extId' ,sortable: "true"},
    { label: 'Record', fieldName: 'name' ,sortable: "true"},
   // { label: 'Invoice', fieldName: 'InvoiceUrl', type: 'url',  typeAttributes: {label: { fieldName: 'RecordName' }, target: '_self'}, sortable: "true"},
    { label: 'Date', fieldName: 'rDate' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},
    { label: 'Due Date', fieldName: 'dDate' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},
    { label: 'Balance', fieldName: 'bal' , type: 'currency', sortable: "true"},
    { label: 'Current', fieldName: 'curr' , type: 'currency', sortable: "true"},
    { label: '1-30', fieldName: 'x1' , type: 'currency', sortable: "true"},
    { label: '31-60', fieldName: 'x31' , type: 'currency', sortable: "true"},
    { label: '61-90', fieldName: 'x61' , type: 'currency', sortable: "true"},
    { label: '91-120', fieldName: 'x91' , type: 'currency', sortable: "true"},
    { label: 'Over 120', fieldName: 'x121' , type: 'currency', sortable: "true", cellAttributes:{class: 'slds-cell-buffer_right'}},
];


export default class LwcFinanceLogging extends LightningElement {

   // asOfDate;
  //  useDate;
    columns = columns;
    sortBy;
    sortDirection;
    chosenDate;
    
    @track asOfTrans;
    loaded = true;
    error;
    selectedRecords = [];
    balanceSum=0;
    currentSum = 0;
    x1to30Sum=0;
    x31to60Sum = 0;
    x61to90Sum = 0;
    x91to120Sum = 0;
    x120plusSum = 0;
    @api chosenFranchiseId;
    @api chosenUseDate = 'Record Date';
    @api chosenSummaryType = 'Detailed';

    @track
    summaryOptions = [
        {value: 'Client Summary', label: 'Client Summary'},
        {value: 'Detailed', label: 'Detailed'}
    ];

    @track
    useDateOptions = [
        {value: 'Record Date', label: 'Record Date'},
        {value: 'Due Date', label: 'Due Date'}
    ];

    columnHeaderDetail = ['Franchise','Market Id','Account Owner','Account','Client Id','Record','Date','Due Date','Balance','Current Bucket','1 to 30 Bucket','31 to 60 Bucket','61 to 90 Bucket','91 to 120 Bucket','120+ Bucket' ]
    columnHeaderSummary = ['Franchise','Market Id','Account Owner','Account','Client Id','Balance','Current Bucket','1 to 30 Bucket','31 to 60 Bucket','61 to 90 Bucket','91 to 120 Bucket','120+ Bucket' ]

    subscription = {};
    @api channelName = '/event/ZVP_Finance_Logging_Aging_Result__e';
    @track batchId;

    handlefranchisechange(event) {
        event.preventDefault();

        console.log('handlefranchisechange:' + JSON.stringify(event.detail));
        //console.log('handlefranchisechangedetail:' + event.detail);
        if(event.detail == ""){ 
            //console.log('select fran');
            this.chosenFranchiseId = null;
        }else{
            this.chosenFranchiseId = event.detail;
        }
        console.log('franId:' + this.chosenFranchiseId);
   
    }


    handlesummarychange(event) {
        event.preventDefault();

        console.log('handlesummarychange:' + JSON.stringify(event.detail));
        this.chosenSummaryType = event.detail.value;
        console.log('chosensummaryType:' + this.chosenSummaryType);

    }

    handleusedatechange(event) {
        event.preventDefault();

        console.log('handleusedatechange:' + JSON.stringify(event.detail));
        this.chosenUseDate = event.detail.value;
        console.log('chosenUseDate:' + this.chosenUseDate);

    }

    handledatechange(event) {
        event.preventDefault();

        console.log('handledatechange:' + JSON.stringify(event.detail));
        this.chosenDate = event.detail.value;
        console.log('chosenDate:' + this.chosenDate);
        //validate date not in future?
    }

    handleViewButtonClick(event) {
        console.log('view button clicked');
        this.loaded = false;
        this.currentSum = 0;
        this.x1to30Sum = 0;
        this.x31to60Sum = 0;
        this.x61to90Sum = 0;
        this.x91to120Sum = 0;
        this.x120plusSum = 0;

        //call background job
        //save batch ID
        //subscribe
        //if event batch id matches background job call
            //display data
            //unsubscribe

        getFinanceTransactions({ asOfDate: this.chosenDate, franId: this.chosenFranchiseId, view: this.chosenSummaryType, useDate: this.chosenUseDate })
            .then(result => {
                this.batchId = result;
                this.error = undefined;
                this.loaded = false;
                console.log('background job called: ' + this.batchId);
                this.registerErrorListener();
                this.handleSubscribe();


            })
            .catch(error => {
                this.error = error;
                this.batchId = undefined;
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
        if(this.chosenSummaryType=="Client Summary"){
            this.columnHeaderSummary.forEach(element => {            
                doc += '<th>'+ element +'</th>'           
            });
        } else {
            this.columnHeaderDetail.forEach(element => {            
                doc += '<th>'+ element +'</th>'           
            });
        }
        doc += '</tr>';
        // Add the data rows
        this.asOfTrans.forEach(record => {
            doc += '<tr>';
            doc += '<th>'+record.fran+'</th>';
            doc += '<th>'+record.mId+'</th>';
            doc += '<th>'+record.own+'</th>';
            doc += '<th>'+record.act+'</th>';
            doc += '<th>'+record.extId+'</th>';  
             //detailed only
            if(this.chosenSummaryType=="Detailed"){
                doc += '<th>'+record.name+'</th>';
                doc += '<th>'+record.rDate+'</th>';
                doc += '<th>'+record.dDate+'</th>';
             }//end detailed only
            doc += '<th>'+record.bal+'</th>';
            doc += '<th>'+record.curr+'</th>';
            doc += '<th>'+record.x1+'</th>';
            doc += '<th>'+record.x31+'</th>';
            doc += '<th>'+record.x61+'</th>';
            doc += '<th>'+record.x91+'</th>';
            doc += '<th>'+record.x121+'</th>';
            doc += '</tr>';
        });
        doc += '</table>';
        var element = 'data:application/vnd.ms-excel,' + encodeURIComponent(doc);
        let downloadElement = document.createElement('a');
        downloadElement.href = element;
        downloadElement.target = '_self';
        // use .csv as extension on below line if you want to export data as csv
        var currentdate = new Date(); 
        downloadElement.download = 'Invoice Aging '+ 
                                    this.chosenSummaryType+ ' ' +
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
        this.balanceSum = 0;
        this.currentSum = 0;
        this.x1to30Sum = 0;
        this.x31to60Sum = 0;
        this.x61to90Sum = 0;
        this.x91to120Sum = 0;
        this.x120plusSum = 0;
        // getting selected record id
        for (let i = 0; i < selectedRows.length; i++) {
            ftIds.add(selectedRows[i].Id);
            this.balanceSum = this.balanceSum + selectedRows[i].bal;
            this.currentSum = this.currentSum + selectedRows[i].curr;
            this.x1to30Sum = this.x1to30Sum + selectedRows[i].x1;
            this.x31to60Sum = this.x31to60Sum + selectedRows[i].x31;
            this.x61to90Sum = this.x61to90Sum + selectedRows[i].x61;
            this.x91to120Sum = this.x91to120Sum + selectedRows[i].x91;
            this.x120plusSum = this.x120plusSum + selectedRows[i].x121;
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
        let parseData = JSON.parse(JSON.stringify(this.asOfTrans));
        this.asOfTrans = this.sortData(sortByFieldName, event.detail.sortDirection, parseData);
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

    handleSubscribe() {
        // Callback invoked whenever a new event message is received
        const thisReference = this;
          const messageCallback = function(response) {
            console.log('New message received 1: ', JSON.stringify(response));
            console.log('New message received 2: ', response);
            
            var obj = JSON.parse(JSON.stringify(response));
            console.log('New message received 3: ', obj.data.payload.ZVP_Finance_Transaction_List__c);
            console.log('New message received 4: ', obj.data.payload.ZVP_Batch_ID__c);
            console.log('orig batch id: ' + thisReference.batchId);
            
            if(obj.data.payload.ZVP_Batch_ID__c === thisReference.batchId){
                console.log('batch id match');
                thisReference.asOfTrans = JSON.parse(obj.data.payload.ZVP_Finance_Transaction_List__c);
                thisReference.loaded = true; 
                thisReference.handleUnsubscribe();

            }

            // Response contains the payload of the new message received
        };

        // Invoke subscribe method of empApi. Pass reference to messageCallback
        subscribe(this.channelName, -1, messageCallback).then(response => {
            // Response contains the subscription information on subscribe call
            console.log('Subscription request sent to: ', JSON.stringify(response.channel));
            this.subscription = response;


        });
    }

    registerErrorListener() {
        // Invoke onError empApi method
        onError(error => {
            console.log('Received error from server: ', JSON.stringify(error));
            // Error contains the server-side error
        });
    }

    handleUnsubscribe() {

        // Invoke unsubscribe method of empApi
        unsubscribe(this.subscription, response => {
            console.log('unsubscribe() response: ', JSON.stringify(response));
            // Response is true for successful unsubscribe
        });
    }

}