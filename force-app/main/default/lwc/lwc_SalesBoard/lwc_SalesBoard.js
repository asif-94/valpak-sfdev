/**
 * Created by akantipu on 6/29/2020.
 */

import {LightningElement, track, api, wire} from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import timezone from '@salesforce/i18n/timeZone';
//import {copyToClipBoard} from 'c/vpGenericMethods';


import getjobs from '@salesforce/apex/SalesBoardCtrl.getjobs';
import getAcceptedSales from '@salesforce/apex/SalesBoardCtrl.getacceptedSales';
import getSLHvpoOrders from '@salesforce/apex/SalesBoardCtrl.getSLHvpoOrders';
import getInProgressSales from '@salesforce/apex/SalesBoardCtrl.getSales';
import getPotentialSales from '@salesforce/apex/SalesBoardCtrl.getPotentialSales';
import getPipeline from '@salesforce/apex/SalesBoardCtrl.getinPipeline';
import getRenewable from '@salesforce/apex/SalesBoardCtrl.getRenewable';
import NAME_FIELD from '@salesforce/schema/Account.Name';
import ACCOUNTNUMBER_FIELD from '@salesforce/schema/Account.AccountNumber';
const franfields = [NAME_FIELD, ACCOUNTNUMBER_FIELD];
/*
const jobCol = [
    { label: 'Future Job', fieldName: 'futurejob',  },
];
*/
export default class LwcSalesBoard extends LightningElement {

    @api flexipageRegionWidth;
    @track localTimeZone = timezone;
    @track showControlPanel = "1";
    loaded = true;
   // futureJob = true;
    @track chosenFranchiseId;
    @track chosenUserStaffId;
    @track chosenFranchise;
    @track chosenProductGroup = 'All';
    @track chosenJob;
    @track jobs;
   // activeSections = ['In_Progress']; //default open section
    @track acceptedSales;
    @track inProgressSales;
    @track vpoOrders;
    @track potential;
    @track pipeline;
    @track renewable;
    @track sortBy;
    @track sortDirection;
    @track sortArray;
    @track jobCol;
    @track openSections = ['In_Progress']; //default open section;
   // @track currentJobId;

    inpcol1 = 'Col1Name';
  //  @track noJobs;
    Stylevalue = '';

    @track prodGroupOptions = [{value:'All', label:'All'},
                                {value:'Coupon', label:'Coupon'},
                                {value:'Flyer', label:'Flyer'},
                                {value:'Circular', label:'Circular'},
                                {value:'PlusOne', label:'PlusOne'},
                                {value:'OnPak', label:'OnPak'},
                                {value:'Digital', label:'Digital'},
                                {value:'Solo', label:'Solo'},
                                {value:'Other', label:'Other'}];


  @track xlsHeader = []; // store all the headers of the the tables
  @track workSheetNameList = []; // store all the sheets name of the the tables
  @track xlsData = []; // store all tables data
  @track filename = "SalesBoard.xlsx"; // Name of the file

    @wire (getRecord, { recordId: '$chosenFranchiseId', franfields } )
    chosenFranchise;

    handleChangeprodGroup(event){
        console.log('Prod Group:' + event.target.value);
        this.chosenProductGroup = event.target.value;

        console.log('chosenJob:' + this.chosenJob );
        
        if ( this.chosenJob != undefined)
            this.handleRefresh();
        
    }

    handlefranchisechange(event) {
        event.preventDefault();
        this.showControlPanel = "0";
        this.loaded = false;
        this.jobs = undefined;
        console.log('handlefranchisechange:' + JSON.stringify(event.detail));
        this.chosenFranchiseId = event.detail;
        console.log('franId:' + this.chosenFranchiseId);

        getjobs({ franId: this.chosenFranchiseId  })
            .then(result => {
                console.log('result:' + JSON.stringify(result));
                this.jobs = result;
                this.error = undefined;

                console.log('jobs:' + JSON.stringify(this.jobs));
                this.loaded = true;

            })
            .catch(error => {
                this.error = error;
                this.jobs = undefined;
                this.loaded = true;
            });
                    
    }
    handleuserstaffchange(event) {
        event.preventDefault();

        console.log('handleuserstaffchange:' + JSON.stringify(event.detail));
        this.chosenUserStaffId = event.detail;

        if ( this.chosenUserStaffId === '')
            this.chosenUserStaffId = undefined;
        console.log('chosenUserStaffId:' + this.chosenUserStaffId);

        this.handleRefresh();
    }
    get Styleoptions() {
        return [
            { label: 'Monthly View', value: 'monthly' },
            { label: '6 Months View', value: 'months6' },
        ];
    }
    handleRefresh(){
        this.loaded = false;
        this.jobs = undefined;

        //call this.handleSectionToggle()??
        getjobs({ franId: this.chosenFranchiseId, jobParam: this.chosenJob })
            .then(result => {
                this.jobs = result;
                this.error = undefined;
                this.loaded = true;
            })
            .catch(error => {
                this.error = error;
                this.jobs = undefined;
                this.loaded = true;
            });
    }

    handleTabActive(event) {
        this.loaded = false;

        /*this.futureJob = true;
        //console.log(`Tab with value ${event.target.value} is now active`) ;
        var mailDate = event.target.value;
        var today = new Date(); //datetime but should be ok
        console.log('Mail Date: ' + mailDate);
        console.log('Today: ' + today);
        if(mailDate < today) { //NOT WORKING
            this.futureJob = false;
            console.log('mail date in past');
        }
        */
        console.log('Tab:' +  event.target.id);
        var jobIdExtra = event.target.id;
        this.chosenJob = jobIdExtra.substring(0, jobIdExtra.indexOf('-') ); //why is -XXX being added to end?
        console.log('Job:' + this.chosenJob);
        //this.getInProgressSalesRecords();
       // this.openSections = this.activeSections;
        console.log('openSections:' + this.openSections);
        //this.activeSections = ['In_Progress'];
        //this.activeSections = ['Accepted']; //default open section

        this.xlsHeader = [];
        this.workSheetNameList = [];
        this.xlsData = [];

        this.loaded = true;
    }

    getAcceptedSalesRecords(){
        console.log('Accepted Sales Calling');
        this.loaded = false;
        
       getAcceptedSales({ jobId: this.chosenJob, StaffId: this.chosenUserStaffId , ProductGroup: this.chosenProductGroup })
            .then(result => {
                this.acceptedSales = result;
                this.error = undefined;
                this.loaded = true;
                //this.xlsFormatter(this.acceptedSales, "Accepted");
               // console.log('acceptedSales:' + JSON.stringify(this.acceptedSales));
            })
            .catch(error => {
                this.error = error;
                this.acceptedSales = undefined;
                this.loaded = true;
            });
        
    }

    getInProgressSalesRecords(){
        console.log('In Progress Sales Calling');
        this.loaded = false;
       
       getInProgressSales({ jobId: this.chosenJob, StaffId: this.chosenUserStaffId , sts: "In Progress", ProductGroup: this.chosenProductGroup })
            .then(result => {

                this.inProgressSales = result;
                this.error = undefined;
                this.loaded = true;
                //this.xlsFormatter(this.inProgressSales, "InProgress");
            })
            .catch(error => {
                this.error = error;
                this.inProgressSales = undefined;
                this.loaded = true;
            });
        
    }

    getPotentialRecords(){
        console.log('Potential Sales Calling');
        this.loaded = false;
        
        getPotentialSales({ jobId: this.chosenJob, StaffId: this.chosenUserStaffId, ProductGroup: this.chosenProductGroup })
            .then(result => {
                this.potential = result;
                this.error = undefined;
                this.loaded = true;
                //this.xlsFormatter(this.potential, "Potential");
            })
            .catch(error => {
                this.error = error;
                this.potential = undefined;
                this.loaded = true;
            });
        
    }

    getPipelineRecords(){
        console.log('Pipeline Calling');
        this.loaded = false;
        
        getPipeline({ jobId: this.chosenJob, StaffId: this.chosenUserStaffId, ProductGroup: this.chosenProductGroup })
            .then(result => {
                this.pipeline = result;
                this.error = undefined;
                this.loaded = true;
                //this.xlsFormatter(this.pipeline, "Pipeline");
            })
            .catch(error => {
                this.error = error;
                this.pipeline = undefined;
                this.loaded = true;
            });
        
    }

    getRenewableRecords(){
        console.log('Renewable Calling');
        this.loaded = false;
        
        getRenewable({ jobId: this.chosenJob, StaffId: this.chosenUserStaffId, ProductGroup: this.chosenProductGroup })
            .then(result => {
                this.renewable = result;
                this.error = undefined;
                this.loaded = true;

            })
            .catch(error => {
                this.error = error;
                this.renewable = undefined;
                this.loaded = true;
            });
        
    }
    getSLHvpoOrders(){
        console.log('vpo Orders Calling');
        this.loaded = false;
        
        getSLHvpoOrders({ jobId: this.chosenJob, StaffId: this.chosenUserStaffId, ProductGroup: this.chosenProductGroup })
            .then(result => {
                this.vpoOrders = result;
                this.error = undefined;
                this.loaded = true;
                console.log('vpoOrders:' + JSON.stringify(result));
            })
            .catch(error => {
                this.error = error;
                this.vpoOrders = undefined;
                this.loaded = true;
            });
        
    }

    handleSectionToggle(event){
        console.log('event.detail:' + JSON.stringify(event.detail));
        console.log('event.detail.openSections:' + JSON.stringify(event.detail.openSections));
        const openSections = event.detail.openSections;
        this.openSections = openSections;
        

        if (openSections.length === 0) {
            console.log('All sections are closed');
        } else{ 
            console.log('Open sections: ' + openSections.join(', '));
            //load open sections
            if (openSections.includes('Accepted')){
                this.getAcceptedSalesRecords();
            }
            if (openSections.includes('In_Progress')){
                this.getInProgressSalesRecords();
            }
            if (openSections.includes('Potential')){
                this.getPotentialRecords();
            }
            if (openSections.includes('Pipeline')){
                this.getPipelineRecords();
            }
            if (openSections.includes('Renewable')){
                this.getRenewableRecords();
            }
            if (openSections.includes('vpoOrders')){
                this.getSLHvpoOrders();
            }
        }
    }

    get currentJobId() {
        let curjobId;
        this.jobs.forEach(function(j) {
            if (j.currentJobFlag === true){
                curjobId = j.job.Id;
            }
        });


       return curjobId;
    }

    get totinProgressAmount(){
        var sumAmount = 0;
        this.inProgressSales.forEach(function (item) {
            sumAmount += item.quoteline.SBQQ__PackageTotal__c;
        })
        return sumAmount;
    }
    get totinProgressComm(){
        var sumAmount = 0;
        this.inProgressSales.forEach(function (item) {
            sumAmount += item.CommissionTotal;
        })
        return sumAmount;
    }
    get totinacceptedAmount(){
        var sumAmount = 0;
        this.acceptedSales.forEach(function (item) {
            sumAmount += item.PackageTotal;
        })
        return sumAmount;
    }
    get totinacceptedComm(){
        var sumAmount = 0;
        this.acceptedSales.forEach(function (item) {
            sumAmount += item.CommissionTotal;
        })
        return sumAmount;
    }
    get totinpotentialAmount(){
        var sumAmount = 0;
        this.potential.forEach(function (item) {
            sumAmount += item.PackageTotal;
        })
        return sumAmount;
    }
    get totinpotentialComm(){
        var sumAmount = 0;
        this.potential.forEach(function (item) {
            sumAmount += item.CommissionTotal;
        })
        return sumAmount;
    }

    onColumClickInp(event){
        console.log('Inp Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.inProgressSales));
        this.inProgressSales = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickAct(event){
        console.log('Act Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.acceptedSales));
        this.acceptedSales = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickPot(event){
        console.log('POt Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.potential));
        this.potential = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickRen(event){
        console.log('Ren Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.renewable));
        this.renewable = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    onColumClickvpo(event){
        console.log('VPO Sort:' + event.currentTarget.dataset.key);
        this.loaded = false;
        this.sortDirection = this.sortDirection === 'asc' ? 'desc': 'asc';
        let parseData = JSON.parse(JSON.stringify(this.vpoOrders));
        this.vpoOrders = this.sortData(event.currentTarget.dataset.key,this.sortDirection,  parseData);

        this.loaded = true;

    }
    handleCopyButtonClick(event){
        console.log('Copy to Clipboard Event:' + this.openSections);
        
        let flds;
        let fldHeadings;

        if ( this.openSections == undefined)    return;

        this.loaded = false;
        if (this.openSections.includes('In_Progress')){
            flds = ['quoteline.SBQQ__Quote__r.SBQQ__Account__r.Name',
                'quoteline.SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c',
                'quoteline.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c',
                'quoteline.SBQQ__EffectiveStartDate__c',
                    'QuoteName',
                    'quoteline.SBQQ__Number__c','subProducts','QuoteStatus','quoteline.SBQQ__ProductCode__c',
                    'quoteline.ZVP_QL_Deal_Name__c',
                    'quoteline.SBQQ__Quantity__c','PackageTotal','CPM','CommissionTotal',
                    'quoteline.ZVP_Discount_Promotion__c','quoteline.SBQQ__Quote__r.SBQQ__SalesRep__r.Name',];
            fldHeadings = ['Account','Ext Id','Churn%','Start Date',
                    'Quote','Line #','Sub Products','Status','Product',
                    'Deal Name',
                    'Qty','Amount','Per NTA','Commission',
                    'Promotion','Sales Rep'];


            this.copyToClipBoard(this.inProgressSales, flds, fldHeadings); 
            this.loaded = true;  
            return;
        }
        if (this.openSections.includes('Accepted')){
            flds = ['AccountName','ClientExtId','churnScore','StartDate',
            'ContractNumber','subProducts','ProductCode','DealName',
            'Quantity','PackageTotal','CPM','CommissionTotal',
            'Discount_Promotion','ContractOwnerName'];

            fldHeadings = ['Account','Ext Id','Churn%','Start Date',
            'Contract','Sub Products','Product','Deal Name',
            'Qty','Amount','Per NTA','Commission',
            'Promotion','Sales Rep'];

            this.copyToClipBoard(this.acceptedSales, flds, fldHeadings);
            this.loaded = true;  
            return;
        }
        if (this.openSections.includes('Renewable')){
            flds = ['Account.Name','Account.ZVP_External_ID__c','Account.ZVP_Prediction_Score__c','StartDate',
            'ContractNumber','ZVP_Contract_Amount__c','EndDate','ContractTerm',
            'Owner.Name'];

            fldHeadings = ['Account','Ext Id','Churn%','Start Date',
            'Contract','Amount', 'End Date', 'Term',
            'Sales Rep'];

            this.copyToClipBoard(this.renewable, flds, fldHeadings);
            this.loaded = true;  
            return;
        }
        if (this.openSections.includes('vpoOrders')){
            flds = ['AccountName','ClientExtId','churnScore','EarliestDeliveryDate',
            'vpoOrderNum','OrderStatus','GraphicStatus','ProductCode','VersionName','Quantity',
            'AccountOwnerName'];

            fldHeadings = ['Account','Ext Id','Churn%','Start Date',
            'VPO Order','Ord Status','Graphic', 'Product', 'Ver Name','Quantity',
            'Sales Rep'];
            this.copyToClipBoard(this.vpoOrders, flds, fldHeadings);
            this.loaded = true;  
            return;
        }
        if (this.openSections.includes('Potential')){
            flds = ['AccountName','ClientExtId','churnScore','StartDate',
            'ContractNumber','subProducts','ProductCode','DealName',
            'Quantity','PackageTotal','CPM','CommissionTotal',
            'Discount_Promotion','ContractOwnerName'];

            fldHeadings = ['Account','Ext Id','Churn%','Start Date',
            'Contract','Sub Products','Product','Deal Name',
            'Qty','Amount','Per NTA','Commission',
            'Promotion','Sales Rep'];

            this.copyToClipBoard(this.potential, flds, fldHeadings);
            this.loaded = true;  
            return;
        }
        if (this.openSections.includes('Pipeline')){


            flds = ['Account.Name','Account.ZVP_External_ID__c','Account.ZVP_Prediction_Score__c','Name',
            'Type','StageName','Probability',
            'Amount','ZVP_VIC_Category1__c','ZVP_VIC_Category2__c','CloseDate',
            'Owner.Name'];


            fldHeadings = ['Account','Ext Id','Churn%','Opportunity',
            'Type','Stage', '%','Amount',
            'Catg','Sub Catg','Close Date',
            'Sales Rep'];

            this.copyToClipBoard(this.pipeline, flds, fldHeadings);
            this.loaded = true;  
            return;
        }
        
        
        this.loaded = true;  
    }

    copyToClipBoard(vdata, vflds, vfldHeadings){
        console.log('vdata: ' + vdata);
        if ( vdata == '') return;
        console.log('Copy to Clipboard vdata: ' + JSON.stringify(vdata));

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
        if (vflds) fields = vflds;        // Use Required Fields
		var replacer = function (key, value) {
			return value === null ? '' : value
		}
		var csv = jsondata.map(function (row) {
			return fields.map(function (fieldName) {
				return JSON.stringify((row[fieldName]), replacer)
			}).join('\t')
		})
		//csv = csv.split('"').join('');
        if ( vfldHeadings)
            csv.unshift(vfldHeadings.join('\t')) // add header column
        else
            csv.unshift(fields.join('\t'))

		csv = csv.join('\r\n');
		console.log(csv);
		el.value = csv;
		document.body.appendChild(el);
		el.select();
		document.execCommand('copy');
		document.body.removeChild(el);   
    }
    sortData(fieldname, direction, parseData) {
        // serialize the data before calling sort function
        //let parseData = JSON.parse(JSON.stringify(this.compDetails));

        // Return the value stored in the field
        let keyValue = (a) => {
            var curr = a;
            var retValue;
            var result = fieldname.split('.');
            result.forEach(function(val,index,array){
                retValue = curr[val];
                curr = retValue;
            });

            return retValue;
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
    /*
// formating the data to send as input to  xlsxMain component
    xlsFormatter(data, sheetName) {
        
        //if (! this.workSheetNameList.contains(sheetName) ){
            let Header = Object.keys(data[0]);
            this.xlsHeader.push(Header);
            this.workSheetNameList.push(sheetName);
            this.xlsData.push(data);
        //}
        
    }

   // calling the download function from xlsxMain.js 
   download() {
        
        if ( this.inProgressSales != undefined )
            this.xlsFormatter(this.inProgressSales, "InProgress");
        if ( this.acceptedSales != undefined)
            this.xlsFormatter(this.acceptedSales, "Accepted");
       

        this.template.querySelector("c-xlsx-main").download();
    }

    */


}