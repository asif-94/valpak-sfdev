/**
 * Created by akantipu on 3/17/2020.
 */

import {LightningElement, track, wire} from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getStaffAssignments from '@salesforce/apex/StaffAssignmentController.getStaffAssignments';
import updateStaffAssignments from '@salesforce/apex/StaffAssignmentController.updateStaffAssignments';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import NAME_FIELD from '@salesforce/schema/Account.Name';
import ACCOUNTNUMBER_FIELD from '@salesforce/schema/Account.AccountNumber';

const franfields = [NAME_FIELD, ACCOUNTNUMBER_FIELD];

const columns = [
    { label: 'Date', fieldName: 'Start_Date', type: "date-local",  sortable: "true" },
    { label: 'Product', fieldName: 'Product' ,sortable: "true"},
    { label: '%Resp', fieldName: 'perResponsibe' , type: 'percent',sortable: "true"},
    { label: 'Override%', fieldName: 'overridePer' , type: 'percent',sortable: "true"},
    { label: 'Quote', fieldName: 'Quote' ,sortable: "true"},
    { label: 'QT Sts', fieldName: 'QTStatus' ,sortable: "true"},
    { label: 'Contract', fieldName: 'Contract' ,sortable: "true"},
    { label: 'Invoice', fieldName: 'Invoice' ,sortable: "true"},
    { label: 'Inv Sts', fieldName: 'InvStatus' ,sortable: "true"},
    { label: 'Inv Pay', fieldName: 'InvPaidStatus' ,sortable: "true"},
    { label: 'Comm Status', fieldName: 'CommStatus' ,sortable: "true"},
    { label: 'Client', fieldName: 'Client' ,sortable: "true"},
    { label: 'SSD', fieldName: 'Name' ,sortable: "true"},

];


export default class LwcStaffAssignMassUpdate extends LightningElement {

    @track loaded = true;

    @track chosenFranchiseId;
    @track chosenUserStaffId;
    @track toUserStaffId;
    @track chosenFranchise;
    @track recordsCount = 0;
    @track keepOverride = false;
    @track columns = columns;
    @track ssdetails ;
    @track errorList;
    @track errors = { rows: {}, table: {} };
    @track sortBy;
    @track sortDirection;
    @track error;
    @track requery;
    @track noRecords;


    @wire (getRecord, { recordId: '$chosenFranchiseId', franfields } )
        chosenFranchise;

    selectedRecords = [];

    handlefranchisechange(event) {
        event.preventDefault();

        console.log('handlefranchisechange:' + JSON.stringify(event.detail));
        this.chosenFranchiseId = event.detail;
        console.log('franId:' + this.chosenFranchiseId);

    }
    handleuserstaffchange(event) {
        event.preventDefault();

        console.log('handleuserstaffchange:' + JSON.stringify(event.detail));
        this.chosenUserStaffId = event.detail;
        console.log('chosenUserStaffId:' + this.chosenUserStaffId);

    }
    handleTostaffchange(event) {
        event.preventDefault();

        console.log('handleTostaffchange:' + JSON.stringify(event.detail));
        this.toUserStaffId = event.detail;
        console.log('toUserStaffId:' + this.toUserStaffId);

    }

    handlekeepoverridechange(event) {
        event.preventDefault();

        console.log('handlekeepoverridechange:' + JSON.stringify(event.detail));
        this.keepOverride = event.detail;
        console.log('handlekeepoverridechange:' + this.keepOverride);

    }

    get franchisename() {
        return getFieldValue(this.chosenFranchise.data, NAME_FIELD);
    }

    // Getting selected rows
    getSelectedRecords(event) {
        // getting selected rows
        const selectedRows = event.detail.selectedRows;

        this.recordsCount = event.detail.selectedRows.length;

        // this set elements the duplicates if any
        let conIds = new Set();

        // getting selected record id
        for (let i = 0; i < selectedRows.length; i++) {
            conIds.add(selectedRows[i].id);
        }

        // coverting to array
        this.selectedRecords = Array.from(conIds);

        window.console.log('selectedRecords ====> ' +this.selectedRecords);
    }

    handleViewButtonClick() {
        console.log('View Clicked');
        this.loaded = false;
        this.noRecords = false;
        this.recordsCount = 0;
        this.errors = { rows: {}, table: {} };
        
        getStaffAssignments({ franId: this.chosenFranchiseId, userStaffId: this.chosenUserStaffId  })
            .then(result => {
                this.ssdetails = result;
                this.error = undefined;
                this.loaded = true;
                if(result== null){
                    this.noRecords=true;
                }
            })
            .catch(error => {
                this.error = error;
                this.ssdetails = undefined;
                this.loaded = true;
            });

    }

    handleUpdateButtonClick(event) {
        console.log('Update Clicked');
        console.log(this.selectedRecords);

        //WIP consolidate toasts
        if (! this.selectedRecords) {
            const event = new ShowToastEvent({
                variant:'error',
                title: 'Mass Transfer',
                message: 'No Rows Selected to Transfer ',
            });
            this.dispatchEvent(event);
        }

        if ( !this.toUserStaffId){
            const event = new ShowToastEvent({
                variant:'error',
                title: 'Mass Transfer',
                message: 'Choose User Staff to Transfer ',
            });
            this.dispatchEvent(event);
        }

        if ( this.chosenUserStaffId === this.toUserStaffId){
            const event = new ShowToastEvent({
                variant:'error',
                title: 'Mass Transfer',
                message: 'You can\'t Choose Same Staff to Transfer ',
            });
            this.dispatchEvent(event);
        }

        this.loaded = false;

        console.log('Update in Progress...');
        updateStaffAssignments({ selectedRecords: this.selectedRecords, toUserStaffId: this.toUserStaffId, keepOverride: this.keepOverride })
            .then(result => {
               this.errorList = result;
               this.error = undefined;
               this.loaded = true;
               this.handleViewButtonClick(); 
               if(this.errorList.length > 0){
                    this.errorList.forEach(
                        error=>this.errors.rows[error.Id] = {title: [error.title], messages: [error.message], fieldNames: [error.fieldNames] }
                    ); 
                    this.errors.table.title = "We found "+this.errorList.length+" error(s). ...";
                    //this.errors.table.messages = "";
                }

            })
            .catch(error => {
                this.error = error;
                this.loaded = true;
            });

        

        console.log('Update Done');


    }


    handleSortdata(event) {
        // field name
        this.sortBy = event.detail.fieldName;

        // sort direction
        this.sortDirection = event.detail.sortDirection;

        // calling sortdata function to sort the data based on direction and selected field
        this.loaded = false;
        this.sortData(event.detail.fieldName, event.detail.sortDirection);
        this.loaded = true;
    }

    async sortData(fieldname, direction) {
        // serialize the data before calling sort function
        let parseData = JSON.parse(JSON.stringify(this.ssdetails));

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
        this.ssdetails = parseData;

    }
}