/**
 * Created by akantipu on 3/17/2020.
 */

import {LightningElement, api, track, wire } from 'lwc';
import getFranchiseList from '@salesforce/apex/lwcGeneralMethods.getFranchiseList';

let i=0;

export default class LwcFranchiseCombo extends LightningElement {

    @track items = []; //this holds the array for records with value & label
    @api complabel = 'Franchise';
    @api isrequired = false;
    @api additionalfilter = '';
    @track selectedFranchise;

    parameterObject = {
        additionalfilter: this.additionalfilter
    };

    @wire(getFranchiseList, { additionalfilter: '$additionalfilter' })
    wiredFranchises({ error, data }) {
        if (data) {
            this.items = [];
            //if ( data.length > 1){
                this.items = [ { label: 'Select Franchise', value: '', selected: true }];
            //}

            for(i=0; i<data.length; i++) {
                //console.log('id=' + data[i].Id);
                this.items = [...this.items ,{value: data[i].Id , label:data[i].Name + ' [' + data[i].AccountNumber + ']'}];
            }
            this.error = undefined;
            if ( data.length == 1) {
                this.selectedFranchise = data[0].Id;
                const franchisechangeEvent = new CustomEvent('franchisechange', {
                    detail: this.selectedFranchise
                });
                // 3. Fire the custom event
                this.dispatchEvent(franchisechangeEvent);
            }
        } else if (error) {
            this.error = error;
            this.items = undefined;
        }

    }

    get options() {
        return this.items;
    }

    handleChange(event) {
        this.selectedFranchise = event.target.value;
        //this.selectedFranchise = event.detail.value;
        // 1. Prevent default behavior of anchor tag click which is to navigate to the href url
        event.preventDefault();
        // 2. Read about event best practices at http://developer.salesforce.com/docs/component-library/documentation/lwc/lwc.events_best_practices
        const franchisechangeEvent = new CustomEvent('franchisechange', {
            detail: this.selectedFranchise
        });
        // 3. Fire the custom event
        this.dispatchEvent(franchisechangeEvent);


    }


}