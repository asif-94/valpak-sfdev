/**
 * Created by akantipu on 3/18/2020.
 */

import {LightningElement, api, track, wire } from 'lwc';

// Call  Without Security method to read all Staff Records for the Franchise
//import getUserSTaffList from '@salesforce/apex/lwcGeneralMethods.getUserSTaffList';
import getUserSTaffList from '@salesforce/apex/lwcWithoutSecurityGeneralMethods.getUserSTaffList';

let i=0;

export default class LwcUserStaffCombo extends LightningElement {

    @api chosenFranchiseId;
    @api complabel;
    @api isrequired;
    @api includeActive = null;
    @api includeInactive = null;
    @track items = []; //this holds the array for records with value & label

    @track selecteduserstaff = '';

    @wire(getUserSTaffList,{franchiseId: '$chosenFranchiseId', includeActive: '$includeActive', includeInactive: '$includeInactive'})
    wireduserstaffs({ error, data }) {
        if (data) {
            this.items = [];
            //if ( data.length > 1) {
                this.items = [{label: 'Select User Staff', value: '', selected: true}];
            //}
            for(i=0; i<data.length; i++) {
                //console.log('id=' + data[i].Id);
                this.items = [...this.items ,{value: data[i].Id , label: data[i].ZVP_User_Staff_Name__c + ' [' + data[i].Name + ']'}];
            }
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.items = undefined;
        }
    }

    get options() {
        return this.items;
    }

    handleChange(event) {
        this.selecteduserstaff = event.target.value;
        //this.selecteduserstaff = event.detail.value;
        // 1. Prevent default behavior of anchor tag click which is to navigate to the href url
        event.preventDefault();
        // 2. Read about event best practices at http://developer.salesforce.com/docs/component-library/documentation/lwc/lwc.events_best_practices
        const userstaffchangeEvent = new CustomEvent('userstaffchange', {
            detail: this.selecteduserstaff
        });
        // 3. Fire the custom event
        this.dispatchEvent(userstaffchangeEvent);


    }


}