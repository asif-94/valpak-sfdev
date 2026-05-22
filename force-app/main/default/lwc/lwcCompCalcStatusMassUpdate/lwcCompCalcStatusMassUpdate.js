import {LightningElement, api, track, wire} from 'lwc';
import getCompCalcsFilter from '@salesforce/apex/CompCalcStatusController.getCompCalcsFilter';

import { NavigationMixin } from 'lightning/navigation';
import fetchPickListValue from '@salesforce/apex/lwcGeneralMethods.fetchPickListValue';
import getFranchise from '@salesforce/apex/CompCalcStatusController.getFranchiseOptions';
import getPositions from '@salesforce/apex/CompCalcStatusController.getPositionOptions';
import getRegions from '@salesforce/apex/CompCalcStatusController.getRegionOptions';
import getUsers from '@salesforce/apex/CompCalcStatusController.getUserOptions';
import getAcctNumString from '@salesforce/apex/CompCalcStatusController.getAccountNumberString';
import getUserStaffIdString from '@salesforce/apex/CompCalcStatusController.getUserStaffIdString';
//import getCompCalcs from '@salesforce/apex/CompCalcStatusController.getCompCalcs';
import updateCompCalcs from '@salesforce/apex/CompCalcStatusController.updateCompCalcs';
import uploadmanualCompData from '@salesforce/apex/CompCalcStatusController.uploadmanualCompData';
import exportSubmitted from '@salesforce/apex/CompCalcStatusController.exportSubmittedCalcs';
import getJobDetails from '@salesforce/apex/CompCalcStatusController.getJobDetails';
import getReportIdByName from '@salesforce/apex/lwcGeneralMethods.getReportIdByName';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import STAFF_FIELD from '@salesforce/schema/ZVP_Compensation_Calculations__c.ZVP_User_Staff__c';
import AMOUNT_FIELD from '@salesforce/schema/ZVP_Compensation_Calculations__c.ZVP_Calculated_Compensation_Amount__c';
import DATE_FIELD from '@salesforce/schema/ZVP_Compensation_Calculations__c.ZVP_Compensation_Date__c';
import TYPE_FIELD from '@salesforce/schema/ZVP_Compensation_Calculations__c.ZVP_Compensation_Type__c';
import STATUS_FIELD from '@salesforce/schema/ZVP_Compensation_Calculations__c.ZVP_Compensation_Status__c';
import NOTE_FIELD from '@salesforce/schema/ZVP_Compensation_Calculations__c.ZVP_Compensation_Notes__c';


 
const columnsInProgress = [
    { label: 'User Staff', fieldName: 'ZVP_User_Staff_Name__c' ,sortable: "true"},
    { label: 'Date (Earliest Delivery)', fieldName: 'ZVP_Compensation_Date__c' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},
    { label: 'Calc Comp Amount', fieldName: 'ZVP_Calculated_Compensation_Amount__c' ,type: 'currency', sortable: "true"},
    { label: 'Type', fieldName: 'ZVP_Compensation_Type__c' ,sortable: "true"},
    { label: '%Resp', fieldName: 'ZVP_Percentage_Responsible__c' , type: "number", sortable: "true"},
    { label: 'Account', fieldName: 'AccountUrl', type: 'url',  typeAttributes: {label: { fieldName: 'SellingAccount' }, target: '_self'}, sortable: "true"},//fieldName: 'ZVP_Account_Name__c' , sortable: "true"},
    { label: 'Quote', fieldName: 'QuoteUrl', type: 'url',  typeAttributes: {label: { fieldName: 'ZVP_Quote_Number__c' }, target: '_self'}, sortable: "true"},
    { label: 'Invoice', fieldName: 'InvoiceUrl', type: 'url',  typeAttributes: {label: { fieldName: 'ZVP_Invoice_Number__c' }, target: '_self'}, sortable: "true"},
    { label: 'Inv Paid Date', fieldName: 'ZVP_Invoice_Paid_in_Full_Date__c' , type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},
    { label: 'Product', fieldName: 'ProductCode' ,sortable: "true"},
   // { label: 'Inv Line Amount',  fieldName: 'ZVP_Invoice_Line_Amount__c', type: 'currency', sortable: "true"},
    { label: 'Calc Net Total', fieldName: 'ZVP_Calculated_Net_Total__c' , type: 'currency', sortable: "true"},
    { label: 'Calc Comm Rate', fieldName: 'ZVP_Calculated_Comm_Rate__c' , type: 'number', sortable: "true"},
    { label: 'Notes', fieldName: 'ZVP_Compensation_Notes__c' ,sortable: "true"},
 //   { label: 'Comp Status', fieldName: 'ZVP_Compensation_Status__c' ,sortable: "true"},
    { label: 'Franchise', fieldName: 'ZVP_Franchise__c' ,sortable: "true"},
    { label: 'Name', fieldName: 'IdUrl', type: 'url',  typeAttributes: {label: { fieldName: 'Name' }, target: '_self'}, sortable: "true"},
];

const columnsRej = [
    { label: 'User Staff', fieldName: 'ZVP_User_Staff_Name__c' ,sortable: "true"},
    { label: 'Date (Earliest Delivery)', fieldName: 'ZVP_Compensation_Date__c' ,type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"},sortable: "true"},
    { label: 'Calc Comp Amount', fieldName: 'ZVP_Calculated_Compensation_Amount__c' ,type: 'currency', sortable: "true"},
    { label: 'Rejected Date', fieldName: 'ZVP_Latest_Rejected_Date__c',type: "date-local",typeAttributes:{month: "2-digit",day: "2-digit"}, sortable: "true"},
    { label: 'Rejected Reason', fieldName: 'ZVP_Latest_Rejected_Reason__c', sortable: "true"},
    { label: 'Type', fieldName: 'ZVP_Compensation_Type__c' ,sortable: "true"},
    { label: '%Resp', fieldName: 'ZVP_Percentage_Responsible__c' , type: 'number', sortable: "true"},    
    { label: 'Account', fieldName: 'AccountUrl', type: 'url',  typeAttributes: {label: { fieldName: 'SellingAccount' }, target: '_self'}, sortable: "true"},//fieldName: 'ZVP_Account_Name__c' , sortable: "true"},
    { label: 'Quote', fieldName: 'QuoteUrl', type: 'url',  typeAttributes: {label: { fieldName: 'ZVP_Quote_Number__c' }, target: '_self'}, sortable: "true"},
    { label: 'Invoice', fieldName: 'InvoiceUrl', type: 'url',  typeAttributes: {label: { fieldName: 'ZVP_Invoice_Number__c' }, target: '_self'}, sortable: "true"},
    { label: 'Product', fieldName: 'ProductCode' ,sortable: "true"},
    { label: 'Calc Net Total', fieldName: 'ZVP_Calculated_Net_Total__c' , type: 'currency', sortable: "true"},
    { label: 'Calc Comm Rate', fieldName: 'ZVP_Calculated_Comm_Rate__c' , type: 'number', sortable: "true"},
    { label: 'Notes', fieldName: 'ZVP_Compensation_Notes__c' ,sortable: "true"},
  //  { label: 'Comp Status', fieldName: 'ZVP_Compensation_Status__c' ,sortable: "true"},
    { label: 'Franchise', fieldName: 'ZVP_Franchise__c' ,sortable: "true"},
    { label: 'Name', fieldName: 'IdUrl', type: 'url',  typeAttributes: {label: { fieldName: 'Name' }, target: '_self'}, sortable: "true"},
];


const columnsErr = [
    { label: 'Name', fieldName: 'Name', initialWidth: 100},
    { label: 'Error', fieldName: 'ErrorDetails', initialWidth: 1000},
];

export default class LwcCompCalcStatusMassUpdate extends NavigationMixin(LightningElement) {

    //tables
  //  wiredResults;  //refresh data programmatically
    @track displayColumns = columnsInProgress;
    @track fullResults = [];
    @track filteredResults = [];
    @track selectedRecords = [];
    @track selectedCalcs = [];
    @track sortBy;
    @track sortDirection;
    @track loaded = true;
    @track showFinalTable = false;
    @track navigation = false;
    @track columnsErr = columnsErr;  

    //Filters
    @track PositionOptions;
    @track l_Positions;
    @track UserOptions;
    @track l_Users;  
    @track FranchiseOptions;
    @track l_Regions;
    @track RegionOptions;
    @track l_Franchises;   
    @track selectedPositions = [];
    @track selectedUsers = [];
    @track selectedFranchises = [];
    @track selectedRegion = 'All';
    @track selectedRecordType = 'All';
    @track selectedStatus = 'Eligible for Approval';
    @track selectedRejectReason;
    @track toDate;
    @track searchKey;


    //Sums
    @track sums = [];
    @track recordsCount = 0; 
    @track commAmountSum = 0;


    //pagination
    pageNumber = 1;
    pageSize = 50;

    //modals
    @track updateReturn;
    @track bShowModal = false;
    @track isModalOpen = false;
    @track isNewModalOpen = false;
    newFields = [STAFF_FIELD, AMOUNT_FIELD, DATE_FIELD, TYPE_FIELD, NOTE_FIELD, STATUS_FIELD];

    error;
    success;

    //export 
    batchJobId;
    executedPercentage;
    executedIndicator;
    executedBatch;
    totalBatch;
    isBatchCompleted = false;
    disableExecuteBatch = false;
    _interval;

    //report
    @track inProgressReportId = this.getReportinProgressId('Commission_Review_In_Progress_kkv');
    @track staffNumbers;
    @track latestExportReportId = this.getExportReportId('Commission_Latest_Export_iEU');
    @track exportDateTime;

    /*
    //name tab
    connectedCallback(){
        document.title = 'Compensation Processing';
    }
        */

/****************************************************************************************************************
 * Build filter options
 ****************************************************************************************************************/

    @track
    recordTypeOptions = [
        {value: 'All', label: 'All'},
        {value: 'ZVP_Manual_Comp_Calculation', label: 'Manual'},
        {value: 'ZVP_System_Comp_Calculation', label: 'System'}
    ];

    @track
    statusOptions = [
        {value: 'Eligible for Approval', label: 'Eligible for Approval'},
        {value: 'Ready for Submission', label: 'Ready for Submission'},
        {value: 'Rejected', label: 'Rejected'}
    ];

    @wire(fetchPickListValue, {objInfo: {'sobjectType' : 'ZVP_Compensation_Calculations__c'}, 
                            picklistFieldApi : 'ZVP_Latest_Rejected_Reason__c'}) 
                            rejectOptions;

    @wire(getFranchise, {})
    wiredFranchiseOptions({ error, data }) {
        if (data) {
            try {
                this.l_Franchises = data; 
                let options = [];
                    
                for (var key in data) {
                    options.push({ label: data[key].FranchiseName, value: data[key].FranchiseName  });
                }
                this.FranchiseOptions = options;

            } catch (error) {
                console.error('getFranchise error here', error);
            }
        } else if (error) {
            console.error('getFranchise error here', error);
        }
    }

    @wire(getRegions, {})
    wiredRegionOptions({ error, data }) {
        if (data) {
            try {
                this.l_Regions= data; 
                let options = [];
                    
                for (var key in data) {
                    options.push({ label: data[key].opRegion, value: data[key].opRegion  });
                }
                this.RegionOptions = options;

            } catch (error) {
                console.error('getRegions error here', error);
            }
        } else if (error) {
            console.error('getRegions error here', error);
        }
    }

    @wire(getPositions, {})
    wiredPositionOptions({ error, data }) {
        if (data) {
            try {
                this.l_Positions = data; 
                let options = [];
                    
                for (var key in data) {
                    options.push({ label: data[key].ZVP_Staff_Position__c, value: data[key].ZVP_Staff_Position__c  });
                }
                this.PositionOptions = options;

            } catch (error) {
                console.error('getPosition error here', error);
            }
        } else if (error) {
            console.error('getPosition error here', error);
        }
    }

    @wire(getUsers, {})
    wiredUserOptions({ error, data }) {
        if (data) {
            try {
                this.l_Users = data; 
                let options = [];
                    
                for (var key in data) {
                    options.push({ label: data[key].UserName, value: data[key].UserName  });
                }
                this.UserOptions = options;

            } catch (error) {
                console.error('getUser error here', error);
            }
        } else if (error) {
            console.error('getUser error here', error);
        }
    }

    get showRegion(){
        return this.RegionOptions;
    }

    get showFranchise(){
        return this.FranchiseOptions;
    }

    get showPosition(){
        return this.PositionOptions;
    }

    get showUser(){
        return this.UserOptions;
    }

    get showView(){
        //wip
        //filters loaded
        return this.RegionOptions && this.FranchiseOptions && this.PositionOptions && this.UserOptions && this.loaded;
        //return this.loaded;
    }

    get showReject(){
        return this.selectedStatus=='Rejected';
    }

/****************************************************************************************************************
 * Get Comp Calc data
 ****************************************************************************************************************/
/*
@wire(getCompCalcs, {})
wiredCalcs(value) {
    this.loaded = false;
    this.wiredResults = value;
    const { data, error } = value;
    if(data) {
        console.log('data returned: ' + data.length);
        

        let tempRecs = [];
            data.forEach( ( record ) => {
                let tempRec = Object.assign( {}, record );  
                
                tempRec.UserName = null;
                tempRec.UserReportsToName = null;
                tempRec.UserReportsToReportsToName = null;
                
                tempRec.IdUrl = '/' + tempRec.Id;
                
                console.log(tempRec.Id + ': ' + 'OperationalRegion: ' + tempRec.ZVP_User_Staff__r.ZVP_Account__r.ZVP_Operational_Region__c);
                tempRec.OperationalRegion = tempRec.ZVP_User_Staff__r.ZVP_Account__r.ZVP_Operational_Region__c;
                tempRec.UserName = tempRec.ZVP_User_Staff__r.ZVP_User__r.Name;
                console.log('userName: ' + tempRec.UserName);
                if(tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r ){ 
                    tempRec.UserReportsToName = tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.Name;
                    console.log('UserReportsToName: ' + tempRec.UserReportsToName);
                    if(tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r) tempRec.UserReportsToReportsToName = tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name;
                    console.log('UserReportsToReportsToName: ' + tempRec.UserReportsToReportsToName);
                }

                if (tempRec.ZVP_Invoice_Line__r) {
                    tempRec.InvoiceUrl = '/' + tempRec.ZVP_Invoice_Line__r.blng__Invoice__c;
                    tempRec.AccountUrl = '/' + tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.AccountId;
                    tempRec.SellingAccount = tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Account.Name;
                    if(tempRec.ZVP_Invoice_Line__r.ZVP_Order_Product_Discount_Promotion__c == 'CCO'){
                        tempRec.ProductCode = tempRec.ZVP_Product_Code__c + ' [CCO]';
                    }
                    else{
                        tempRec.ProductCode = tempRec.ZVP_Product_Code__c;
                    }
                    if ( tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r){   // Ord Prod Found
                        if ( tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r){    // QL Found 
                            tempRec.QuoteUrl = '/' + tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c;
                        }  // Ord Prod 
                    }  // IN Line
                } // INV

                
                
                tempRecs.push( tempRec );
                
            });
            this.fullResults = tempRecs;

        this.filteredResults = [...this.fullResults];
        this.loaded = true;
        this.error = undefined;
        this.handleFilterChange();
        

    }
    if(error) {
        this.error = error;
        this.loaded = true;
        this.fullResults = [];
    }
}
*/


refreshData(){
    console.log('refresh data');
    this.selectedCalcs = [];
    this.selectedRecords = [];


   // refreshApex(this.wiredResults);
}
    

/****************************************************************************************************************
 * Handle Filter Changes
 * first filter search must be from full results
 * rest filter filteredResults
 
 ****************************************************************************************************************/
/*
handleFilterChange(){

    this.navigation = true;

    //Status -- MUST BE FIRST since uses fullResults
    console.log('selected status: ' + this.selectedStatus);
    this.filteredResults = this.fullResults.filter(r => r.ZVP_Compensation_Status__c == this.selectedStatus);

    //Region 
    if(this.selectedRegion && this.selectedRegion != 'All'){
        this.filteredResults = this.filteredResults.filter(r => r.OperationalRegion == this.selectedRegion);
    }
    
    //Franchise 
    var allFranchises = [];
    var singleFranchise = [];
    if(this.selectedFranchises.length>0){
        for(let i=0; i<this.selectedFranchises.length; i++){
        console.log(this.selectedFranchises[i]);
        singleFranchise = this.filteredResults.filter(r => r.ZVP_Franchise__c == this.selectedFranchises[i]);
        allFranchises.push.apply(allFranchises, singleFranchise);
        } 
        this.filteredResults = allFranchises;
    }

    //User staff position
    var allPositions = [];
    var singlePosition = [];
    if(this.selectedPositions.length>0){
        for(let i=0; i<this.selectedPositions.length; i++){
            // console.log(this.selectedPositions[i]);
            singlePosition = this.filteredResults.filter(r => r.ZVP_User_Staff_Position__c == this.selectedPositions[i]);
            allPositions.push.apply(allPositions, singlePosition);
        } 
        this.filteredResults = allPositions;
    }
    

    //Users 
    var allUsers = [];
    var singleUser = [];
    var singleUserReportsTo = [];
    var singleUserReportsToReportsTo = [];
    if(this.selectedUsers.length>0){
        for(let i=0; i<this.selectedUsers.length; i++){
            // console.log(this.selectedUsers[i]);
            singleUser = this.filteredResults.filter(r => r.UserName == this.selectedUsers[i]);
            allUsers.push.apply(allUsers, singleUser);

            singleUserReportsTo = this.filteredResults.filter(r => r.UserReportsToName == this.selectedUsers[i]);
            allUsers.push.apply(allUsers, singleUserReportsTo);

            singleUserReportsToReportsTo = this.filteredResults.filter(r => r.UserReportsToReportsToName == this.selectedUsers[i]);
            allUsers.push.apply(allUsers, singleUserReportsToReportsTo);

        } 
        this.filteredResults = allUsers;
    }
    

    //Record Type 
    if(this.selectedRecordType && this.selectedRecordType != 'All'){
        this.filteredResults = this.filteredResults.filter(r => r.RecordType.DeveloperName == this.selectedRecordType);
    }

    //To Date
    if(this.toDate){
        console.log('to date: ' + this.toDate);
        this.filteredResults = this.filteredResults.filter(r => r.ZVP_Process_Eligible_Date__c <= this.toDate);
    }

    //search
    if (this.searchKey) {
        console.log('search key: ' + this.searchKey);
        if (this.filteredResults) {
            var searchRecords = [];

            for (var record of this.filteredResults) {
                var valuesArray = []; 
                //add searchable columns to array
                valuesArray.push(record.SellingAccount);
                valuesArray.push(record.ZVP_Quote_Number__c);
                valuesArray.push(record.ZVP_Invoice_Number__c);
                valuesArray.push(record.ProductCode);

                for (var val of valuesArray) {
                    //console.log('val is ' + val);
                    var strVal = String(val);

                    if (strVal) {
                        console.log('strVal is ' + strVal);
                        if (strVal.toLowerCase().includes(this.searchKey)) {
                            console.log('search key found');
                            searchRecords.push(record);
                            break;
                        }
                    }
                }
            }

            //console.log('Matched records are ' + JSON.stringify(searchRecords));
            this.filteredResults = searchRecords;
        }
    }

    //resort if needed
    if(this.sortBy){
        let parseData = JSON.parse(JSON.stringify(this.filteredResults));
        this.filteredResults = this.sortData(this.sortBy, this.sortDirection, parseData);
    }

    this.pageNumber = 1;
    this.rowSelection(); 
    this.navigation = false;
}
    */

handleViewButtonClick(event){
    console.log('view button clicked');
    this.loaded = false;
    this.searchKey = undefined;

    getCompCalcsFilter({operatingRegion: this.selectedRegion, franList: this.selectedFranchises, positionList: this.selectedPositions, userList: this.selectedUsers, 
        recordType: this.selectedRecordType, compStatus: this.selectedStatus, toDate: this.toDate})
        .then(result =>{
            this.loaded = false;
            if(result) {
                console.log('data returned: ' + result.length);
                
                let tempRecs = [];
                result.forEach( ( record ) => {
                        let tempRec = Object.assign( {}, record );  
                        
                        tempRec.UserName = null;
                        tempRec.UserReportsToName = null;
                        tempRec.UserReportsToReportsToName = null;
                        
                        tempRec.IdUrl = '/' + tempRec.Id;
                        
                        console.log(tempRec.Id + ': ' + 'OperationalRegion: ' + tempRec.ZVP_User_Staff__r.ZVP_Account__r.ZVP_Operational_Region__c);
                        tempRec.OperationalRegion = tempRec.ZVP_User_Staff__r.ZVP_Account__r.ZVP_Operational_Region__c;
                        tempRec.UserName = tempRec.ZVP_User_Staff__r.ZVP_User__r.Name;
                        console.log('userName: ' + tempRec.UserName);
                        if(tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r ){ 
                            tempRec.UserReportsToName = tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.Name;
                            console.log('UserReportsToName: ' + tempRec.UserReportsToName);
                            if(tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r) tempRec.UserReportsToReportsToName = tempRec.ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name;
                            console.log('UserReportsToReportsToName: ' + tempRec.UserReportsToReportsToName);
                        }

                        if (tempRec.ZVP_Invoice_Line__r) {
                            tempRec.InvoiceUrl = '/' + tempRec.ZVP_Invoice_Line__r.blng__Invoice__c;
                            tempRec.AccountUrl = '/' + tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.AccountId;
                            tempRec.SellingAccount = tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Account.Name;
                            if(tempRec.ZVP_Invoice_Line__r.ZVP_Order_Product_Discount_Promotion__c == 'CCO'){
                                tempRec.ProductCode = tempRec.ZVP_Product_Code__c + ' [CCO]';
                            }
                            else{
                                tempRec.ProductCode = tempRec.ZVP_Product_Code__c;
                            }
                            if ( tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r){   // Ord Prod Found
                                if ( tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r){    // QL Found 
                                    tempRec.QuoteUrl = '/' + tempRec.ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c;
                                }  // Ord Prod 
                            }  // IN Line
                        } // INV


                        tempRecs.push( tempRec );
                        
                    });
                    this.fullResults = tempRecs;

                this.filteredResults = [...this.fullResults];
                this.loaded = true;
                this.error = undefined;
       
                }
    
        })
        .catch(error =>{
            this.error = error;
            this.loaded = true;
            this.fullResults = [];
        });
}

handlerecordtypechange(event) {
    console.log('handlerecordtypechange:' + JSON.stringify(event.detail));
    this.selectedRecordType = event.detail.value;
    //this.handleFilterChange();
}

handlestatuschange(event) {
    console.log('handlestatuschange:' + JSON.stringify(event.detail));
    this.selectedStatus = event.detail.value;

    if(this.selectedStatus=='Rejected'){
        this.displayColumns = columnsRej;
    } else {
        this.displayColumns = columnsInProgress;
    }
    //this.handleFilterChange();
}

handleRegionChange(event) {
   // console.log('Regions: '+ JSON.stringify(event.detail.payload.values));
  //  this.selectedRegions = event.detail.payload.values;

    console.log('handleRegionChange:' + JSON.stringify(event.detail));
    this.selectedRegion = event.detail.value;
    //this.handleFilterChange();
}

handleFranchiseChange(event) {
    console.log('Franchises: '+ JSON.stringify(event.detail.payload.values));
    this.selectedFranchises = event.detail.payload.values;
    //this.handleFilterChange();
}

handlePositionChange(event) {
    console.log('Positions: '+ JSON.stringify(event.detail.payload.values));
    this.selectedPositions = event.detail.payload.values;
    //this.handleFilterChange();
}

handleUserChange(event) {
    console.log('Users: '+ JSON.stringify(event.detail.payload.values));
    this.selectedUsers = event.detail.payload.values;
    //this.handleFilterChange();
}

handleSearch(event) {
    this.searchKey = event.target.value.toLowerCase();
    //this.handleFilterChange();
    if (this.searchKey && this.searchKey != '') {
        console.log('search key: ' + this.searchKey);
        if (this.fullResults) {
            var searchRecords = [];

            for (var record of this.fullResults) {
                var valuesArray = []; 
                //add searchable columns to array
                valuesArray.push(record.SellingAccount);
                valuesArray.push(record.ZVP_Quote_Number__c);
                valuesArray.push(record.ZVP_Invoice_Number__c);
                valuesArray.push(record.ProductCode);

                for (var val of valuesArray) {
                    //console.log('val is ' + val);
                    var strVal = String(val);

                    if (strVal) {
                        console.log('strVal is ' + strVal);
                        if (strVal.toLowerCase().includes(this.searchKey)) {
                            console.log('search key found');
                            searchRecords.push(record);
                            break;
                        }
                    }
                }
            }

            //console.log('Matched records are ' + JSON.stringify(searchRecords));
            this.filteredResults = searchRecords;
        }
    } else{
        console.log('empty string');
        this.filteredResults = this.fullResults;
    }
}

handleToDateChange(event){
    console.log('handletodatechange:' + JSON.stringify(event.detail));
    this.toDate = event.detail.value;
    //this.handleFilterChange();
}

handlerejectreasonchange(event) {
    this.selectedRejectReason = event.target.value;
    console.log('selectedRejectReason:' + this.selectedRejectReason);
}




/****************************************************************************************************************
* Sort
****************************************************************************************************************/
handleSortdata(event) {
    // field name
    console.log('sort fieldName' + JSON.stringify(event.detail.fieldName));
    this.sortBy = event.detail.fieldName;
    var sortByFieldName =  this.sortBy;
    
    // sort direction
    this.sortDirection = event.detail.sortDirection;

    

    // calling sortdata function to sort the data based on direction and selected field
    this.loaded = false;
    let parseData = JSON.parse(JSON.stringify(this.filteredResults));
    this.filteredResults = this.sortData(sortByFieldName, event.detail.sortDirection, parseData);
    this.loaded = true;
    this.pageNumber = 1;
    this.navigation = true;
    this.rowSelection();
    this.navigation = false;
}




sortData(fieldname, direction, parseData) {

    console.log('sortBy: ' + fieldname);
    console.log('sortDirection: ' + direction);

    // Return the value stored in the field
    let keyValue = (a) => { 
        return a[fieldname];
    };

    // checking reverse direction
    let isReverse = direction === 'asc' ? 1: -1;
    console.log('isReverse: ' + isReverse);

    // sorting data
    parseData.sort((x, y) => {
        x = keyValue(x) ? keyValue(x) : ''; // handling null values
        y = keyValue(y) ? keyValue(y) : '';

        // sorting values based on direction
        return isReverse * ((x > y) - (y > x));
    });

    // set the sorted data to data table data
    return parseData;

}

/****************************************************************************************************************
* Pagination
****************************************************************************************************************/
nextPage(event) {
    this.navigation = true;
    this.pageNumber = Math.min(
    this.pageNumber + 1,
    this.maxPageNumber
    );
    this.rowSelection();
    this.navigation = false;
}
previousPage(event) {
    this.navigation = true;
    this.pageNumber = Math.max(1, this.pageNumber - 1);
    this.rowSelection();
    this.navigation = false;
}
firstPage(event) {
    this.navigation = true;
    this.pageNumber = 1;
    this.rowSelection();
    this.navigation = false;
}
lastPage(event) {
    this.navigation = true;
    this.pageNumber = this.maxPageNumber;
    this.rowSelection();
    this.navigation = false;
}
get maxPageNumber() {
    return Math.floor(
    (this.filteredResults.length + (this.pageSize - 1)) / this.pageSize
    );
}
get currentPage() {
    return this.filteredResults.slice(
      (this.pageNumber - 1) * this.pageSize,
      this.pageNumber * this.pageSize
    );
  }
get bDisableFirst() {
    return this.pageNumber == 1;
}

get bDisableLast() {
    return this.pageNumber == this.maxPageNumber;
}

/****************************************************************************************************************
* Report
****************************************************************************************************************/
getReportinProgressId(reportName){
    let reportId = '';
    getReportIdByName({ reportDevName: reportName })
        .then(result => {
            console.log('Rep Name Result:' + JSON.stringify(result));
            reportId = result;
            console.log('Rep Id:' + reportId);
            this.inProgressReportId = reportId;
            //return reportId;
        });

} 


async handleReport1Click(){
   // event.preventDefault();
  //  event.stopPropagation();
    console.log('Report ID:' + JSON.stringify(this.inProgressReportId));
    console.log('this.selectedFranchises: ' + JSON.stringify(this.selectedFranchises));
    console.log('this.selectedUsers: ' + JSON.stringify(this.selectedUsers));

    //build parameters defaults
    var pStaffNumber = '1,2,3,4,5,6,7,8,9,0';
    var pRecordType = 'Manual Comp Calculation, System Comp Calculation';
    var pProcessEligibleDate = '2099-12-31';
    var posArray = [];
    for(var record of this.PositionOptions){
        posArray.push(record.value);
    }
    var pStaffPosition = posArray.toString(); 
  
    //override based on filter selections. user check must go first bc includes with or without franchises
    if(this.selectedUsers.length>0){
        console.log('report filter franchise and users');
        try{
            const result = await getUserStaffIdString({ franchises: this.selectedFranchises, UserNames: this.selectedUsers });
            pStaffNumber = result;
            console.log('pstaffnumber: ' + pStaffNumber);
        } catch (error){
            console.error('pStaffNumber error here', error);
        }
    }else if(this.selectedFranchises.length>0){
        console.log('report filter franchise');
        try{
            const result = await getAcctNumString({ franchises: this.selectedFranchises });
            pStaffNumber = result;
            console.log('pstaffnumber: ' + pStaffNumber);
        } catch (error){
            console.error('pStaffNumber error here', error);
        }

    }/*else if(this.selectedUsers.length>0){
        console.log('report filter users');
        try{
            const result = await getUserStaffIdString({ franchises: null, UserNames: this.selectedUsers });
            pStaffNumber = result;
        } catch (error){
            console.error('pStaffNumber error here', error);
        }
    }
*/
    if(this.selectedRecordType == 'ZVP_Manual_Comp_Calculation'){ 
        pRecordType = 'Manual Comp Calculation';
    } else if(this.selectedRecordType == 'ZVP_System_Comp_Calculation'){
        pRecordType = 'System Comp Calculation';
    }

    if(this.toDate) pProcessEligibleDate = this.toDate;
    if(this.selectedPositions) pStaffPosition = this.selectedPositions.toString();
    
    console.log('pStaffNumber ' + pStaffNumber);
    console.log('pRecordType ' + pRecordType);
    console.log('pProcessEligibleDate ' + pProcessEligibleDate);
    console.log('pStaffPosition ' + pStaffPosition);

    // Navigate to the report view and pass filters IN ORDER.
    this[NavigationMixin.GenerateUrl]({
        type: 'standard__recordPage',
        attributes: {
            recordId: this.inProgressReportId,
            objectApiName: 'Report',
            actionName: 'view',
        },
        state: {
            queryScope : 'userFolders',
            fv0 : 'Actual',             //calculation type
            fv1 : pStaffNumber,         //staff id - could be Full Staff Num or first 4 Digits
            fv2 : pRecordType,          //record type
            fv3 : this.selectedStatus,  //compensation status
            fv4 : pProcessEligibleDate, //process eligible date
            fv5 : pStaffPosition,       //user staff positions

            
        }
    }).then(url => { window.open(url) });


}

async getAcctNumStringForReport(){
    return new Promise(async (resolve, reject) =>{
        console.log('2');
        var result = await getAcctNumString({ franchises: this.selectedFranchises });
        console.log('3');
        resolve(result);
    });
}


getExportReportId(reportName){
    let reportId = '';
    getReportIdByName({ reportDevName: reportName })
        .then(result => {
            console.log('Rep Name Result:' + JSON.stringify(result));
            reportId = result;
            console.log('Rep Id:' + reportId);
            this.latestExportReportId = reportId;
            //return reportId;
        });

} 


/****************************************************************************************************************
 * Selected Calculations
 * 
 * event.detail.selectedRows - currently selected rows on current page
 * selectedRecords - all columns of selected data
 * selectedCalcs - set of final calc Name/ preselected calc Name in main table/ final table 
 * updatedItemsSet - calcs selected on current page
 * selectedItemsSet - maintained list selected calcs
 * loadedItemsSet - current page calcs
 ****************************************************************************************************************/
rowSelection(event) {
    console.log('row selection called');
    console.log('---beginning selectedCalcs---'+JSON.stringify(this.selectedCalcs));
    this.showFinalTable = true;
    // List of selected items from the data table event.
    let updatedItemsSet = new Set();
    // List of selected items we maintain.
    let selectedItemsSet = new Set(this.selectedCalcs); 
    // List of items currently loaded for the current view.
    let loadedItemsSet = new Set();

    if(!this.navigation){
        
        this.currentPage.map((event) => {
            loadedItemsSet.add(event.Name);
        });


        if (event.detail.selectedRows) {
            event.detail.selectedRows.map((event) => {
                updatedItemsSet.add(event.Name);
            });


            // Add any new items to the selection list
            updatedItemsSet.forEach((Name) => {
                console.log('updatedItemsSet: ' + Name);
                if (!selectedItemsSet.has(Name)) {
                    selectedItemsSet.add(Name);
                }
            });        
        }

        loadedItemsSet.forEach((Name) => {
            console.log('loadeditemset: ' + Name);
            if (selectedItemsSet.has(Name) && !updatedItemsSet.has(Name)) { 
                // Remove any items that were unselected.
                selectedItemsSet.delete(Name); 
            }
        });
    }

    this.selectedCalcs = [...selectedItemsSet]; 
    console.log('---end selectedCalcs---'+JSON.stringify(this.selectedCalcs));

    if(!this.navigation){
        this.buildFinalTable();            
    }

}

rowSelectionFinal(event) {
    // List of selected items from the data table event.
    let updatedItemsSet = new Set();
    if (event.detail.selectedRows) {
        event.detail.selectedRows.map((event) => {
            updatedItemsSet.add(event.Name);
        });
    }
    this.selectedCalcs = [...updatedItemsSet]; 
    console.log('---final selectedCalcs---'+JSON.stringify(this.selectedCalcs));

    this.buildFinalTable();

}

buildFinalTable(){
    var tempCalc = [];
    var tempCalcAll = [];

    for(let i = 0; i < this.selectedCalcs.length; i++){
        tempCalc = this.fullResults.filter(r => !this.selectedCalcs[i] || r.Name == this.selectedCalcs[i]);
        tempCalcAll.push.apply(tempCalcAll, tempCalc);
    } 

    this.selectedRecords = tempCalcAll;
    this.sums[0] = [];
    this.sums[0].Name = 'TOTALS';

    //this.recordsCount = this.selectedRecords.length;

    this.commAmountSum = 0; //reset
    for (let i = 0; i < this.selectedRecords.length; i++) {
        this.commAmountSum = this.commAmountSum + this.selectedRecords[i].ZVP_Calculated_Compensation_Amount__c;
    }
    this.sums[0].ZVP_Calculated_Compensation_Amount__c = this.commAmountSum;

    tempCalcAll.push.apply(tempCalcAll, this.sums);
    this.selectedRecords = tempCalcAll;
    console.log('selectedrecords length: ' + this.selectedRecords.length);

}

/****************************************************************************************************************
* Button Actions
****************************************************************************************************************/


submitReject() {
    // to close modal set isModalOpen track value as false
    //Add your code to call apex method or do some processing
    

    // what about --None--? if changed to valid then back to none
    console.log(this.selectedRejectReason);
    if ( !this.selectedRejectReason){
        const event = new ShowToastEvent({
            variant:'error',
            title: 'Mass Reject',
            message: 'No Rejection Reason Selected',
        });
        this.dispatchEvent(event);
        return;
    }

    this.loaded = false;

    console.log('Rejection in Progress...');

    updateCompCalcs({ selectedRecords: this.selectedCalcs, processAction: 'Reject', rejectReason: this.selectedRejectReason })
        .then(result => {
            this.updateReturn = result;
            this.error = undefined;
            this.loaded = true;
            if(this.updateReturn.length > 0){
                this.bShowModal = true;
            }
            else {
                console.log('reject success');
            }
    
            this.refreshData();

        })
        .catch(error => {
            this.updateReturn = undefined;
            this.error = error;
            this.loaded = true;
        });
        
 
    this.isModalOpen = false;

}

handleAdvanceButtonClick(event) {
    console.log('Advance Clicked');

    console.log(this.selectedRecords);
    if (this.selectedCalcs.length == 0){
        const event = new ShowToastEvent({
            variant:'error',
            title: 'Mass Advance',
            message: 'No Rows Selected to Advance ',
        });
        this.dispatchEvent(event);
        return;
    }

    this.loaded = false;

    console.log('Update in Progress...');
          
    updateCompCalcs({ selectedRecords: this.selectedCalcs, processAction: 'Advance', rejectReason: null })
        .then(result => {
            this.updateReturn = result;
            this.error = undefined;
            this.loaded = true;
            if(this.updateReturn.length > 0){
                this.bShowModal = true;

            }
            else {
                console.log('update success');
                
            }
            
            this.refreshData();

        })
        .catch(error => {
            this.updateReturn = undefined;
            this.error = error;
            this.loaded = true;
        });

 
}


handleUnrejectButtonClick(event) {
    console.log('Unreject Clicked');

    console.log(this.selectedRecords);
    if ( this.selectedCalcs.length == 0){
        const event = new ShowToastEvent({
            variant:'error',
            title: 'Mass Unreject',
            message: 'No Rows Selected to Unreject',
        });
        this.dispatchEvent(event);
        return;
    }

    this.loaded = false;

    console.log('Unreject in Progress...');
          
    updateCompCalcs({ selectedRecords: this.selectedCalcs, processAction: 'Unreject', rejectReason: null })
        .then(result => {
            this.updateReturn = result;
            this.error = undefined;
            this.loaded = true;
            if(this.updateReturn.length > 0){
                this.bShowModal = true;
            }else {
                console.log('unreject successful');
            }
            //this.refreshData();
        })
        .catch(error => {
            this.updateReturn = undefined;
            this.error = error;
            this.loaded = true;
        });
        

}


handleExportButtonClick(event){
    //update submitted records with Payroll Exported
    this.loaded = false;
    this.disableExecuteBatch = true;
    exportSubmitted()
    .then(result => {
        this.success = 'Records batched for export update jobId:' + result;
        this.error = undefined;
        this.batchJobId = result;
        this.getBatchStatus();
    })
    .catch(error => {
        this.updateReturn = undefined;
        this.error = error.body.message ;
        this.loaded = true;
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Export for payroll failed',
                message: this.error,
                variant: 'error'
            }),
        );
    });

    

}

//get the batch status
getBatchStatus() {
    getJobDetails({ jobId: this.batchJobId }).then(res => {
        console.log('response => ', res);
        if (res[0]) {
            this.totalBatch = res[0].TotalJobItems;
            if (res[0].TotalJobItems == res[0].JobItemsProcessed && res[0].Status == 'Completed') {
                this.isBatchCompleted = true;
            }
            this.executedPercentage = ((res[0].JobItemsProcessed / res[0].TotalJobItems) * 100).toFixed(0);
            this.executedBatch = res[0].JobItemsProcessed;
            var executedNumber = Number(this.executedPercentage);
            this.executedIndicator = Math.floor(executedNumber);
            this.refreshBatchOnInterval();  //enable this if you want to refresh on interval 
        }
    }).catch(err => {
        console.log('err ', err);

    })
}

refreshBatchOnInterval() {
    console.log('interval start Batch completed: ' + this.isBatchCompleted);
    console.log('this._interval: ' + this._interval);
    //initial call set interval timer
    if(!this.isBatchCompleted && this._interval === undefined){
        console.log('interval getBatchstatus');
        this._interval = setInterval(() => {
            this.getBatchStatus();
        }, 10000); //refresh view every 10 sec
    }

    //batch complete
    if(this.isBatchCompleted){
        console.log('interval completed');
        clearInterval(this._interval);
        this._interval = undefined;
        this.loaded = true;
        this.disableExecuteBatch = false;
        this.openPayrollReport();
    } 

}

openPayrollReport(){
    console.log('openPayrollReport');
// Navigate to the report view and pass filters IN ORDER.
    this[NavigationMixin.GenerateUrl]({
        type: 'standard__recordPage',
        attributes: {
            recordId: this.latestExportReportId,
            objectApiName: 'Report',
            actionName: 'view',
        },
        state: {
            queryScope : 'userFolders',
        
        }
        
    }).then(url => { window.open(url) });
}



/****************************************************************************************************************
 * Modals
 ****************************************************************************************************************/
//Reject
openRejectModal() {
    
    if ( this.selectedCalcs.length == 0 ){
        const event = new ShowToastEvent({
            variant:'error',
            title: 'Mass Reject',
            message: 'No Rows Selected to Reject ',
        });
        this.dispatchEvent(event);
        return;
    } else {
        // to open modal set isModalOpen track value as true
        this.isModalOpen = true;
    }
}
closeRejectModal() {
    // to close modal set isModalOpen track value as false
    this.isModalOpen = false;
}



//Errors
closeModal() {    
    // to close modal window set 'bShowModal' tarck value as false
    this.bShowModal = false;
    this.updateReturn = undefined;
}

//NEW actions
handleNewButtonClick(event) {
    console.log('New Clicked');
    this.isNewModalOpen = true;
}

//handle new success
handleNewSuccess(event) {
    const evt = new ShowToastEvent({
        title: 'Compensation record created',
        message: 'Record ID: ' + event.detail.id,
        variant: 'success',
    });

    this.isNewModalOpen = false;
    this.refreshData();
    this.dispatchEvent(evt);
    
}

closeNewModal(){
    this.isNewModalOpen = false;
}



/****************************************************************************************************************
* Manual Upload
****************************************************************************************************************/
handlefileloaded(event) {
    console.log('Parent Event Detail:' + JSON.stringify( event.detail ));
    if ( event.detail.status === 'Success'){
        var datatable = [[],[]];
        datatable = event.detail.tableData;
        console.log('datatable:' + datatable); 
        
        this.loaded = false;

    console.log('Update in Progress...');

    uploadmanualCompData({  manualCompData : datatable })
        .then(result => {
            this.success = 'Manual Compensation Load Success. Records Inserted:' + result;
            this.error = undefined;
            this.loaded = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Manual Compensation Load',
                    message: this.success,
                    variant: 'success'
                }),
            );
    
        })
        .catch(error => {
            this.updateReturn = undefined;
            this.error = error.body.message ;
            this.loaded = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Manual Compensation Load',
                    message: this.error,
                    variant: 'error'
                }),
            );
        });

    }
} 

/****************************************************************************************************************
 * OLD
 ****************************************************************************************************************/
/*
 
    copyToClipBoard (vdata) {

        // $roots keeps previous parent properties as they will be added as a prefix for each prop.
        // $sep is just a preference if you want to seperate nested paths other than dot.
        const flatten = (obj, roots = [], sep = '.') => Object
        // find props of given object
            .keys(obj)
            // return an object by iterating props
            .reduce((memo, prop) => Object.assign(
                // create a new object
                {},
                // include previously returned object
                memo,
                Object.prototype.toString.call(obj[prop]) === '[object Object]'
                    // keep working if value is an object
                    ? flatten(obj[prop], roots.concat([prop]))
                    // include current prop and value and prefix prop with the roots
                    : {[roots.concat([prop]).join(sep)]: obj[prop]}
            ), {})


        var flatdata = vdata.map(function (row) {
            return flatten(row)
        })
        console.log('Copy to Clipboard flatdata: ' + JSON.stringify(flatdata));


        const el = document.createElement('textarea');
        var jsondata = flatdata;
        var fields = Object.keys(jsondata[0])
        var replacer = function (key, value) {
            return value === null ? '' : value
        }
        var csv = jsondata.map(function (row) {
            return fields.map(function (fieldName) {
                return JSON.stringify((row[fieldName]), replacer)
            }).join('\t')
        })
        //csv = csv.split('"').join('');

        csv.unshift(fields.join('\t')) // add header column
        csv = csv.join('\r\n');
        console.log(csv);
        el.value = csv;
        document.body.appendChild(el);
        el.select();
        document.execCommand('copy');
        document.body.removeChild(el);

    }
    
*/
}