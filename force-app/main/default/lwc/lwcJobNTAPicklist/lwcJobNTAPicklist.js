import { LightningElement, wire, api, track } from 'lwc';
import getJobNTAs from '@salesforce/apex/lwcJobNTAPicklistController.getJobNTAs';
let i=0;

export default class LwcJobNTAPicklist extends LightningElement {

@api recordId;
@track listOptions = [];
@api selectedNTAList = [];
@api selectedNTAs = ''; // tracks the selected values
@track items = []; //this will hold key, value pair

@wire(getJobNTAs, {jobId: '$recordId'}) 
wiredJobNTAs({ error, data }) {
    if (data) {
        console.log('data returned');
        //create array with elements which has been retrieved controller
        for(i=0; i<data.length; i++)  {
            this.items = [...this.items ,{value: data[i].ZVP_NTA__c , label: data[i].ZVP_NTA__c} ];                                   
        }            
        this.error = undefined;
        this.listOptions = this.items;
    } else if (error) {
        console.log('error returned' + JSON.stringify(error));
        this.error = error;
        this.contacts = undefined;
    }
}


// Handling the change event
handleChange(event) {
    this.selectedNTAList = event.detail.value;
    this.selectedNTAs = this.selectedNTAList.join(';');
}


}