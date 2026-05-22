import {LightningElement, api, track, wire } from 'lwc';
import getInhomeDates from '@salesforce/apex/lwcGeneralMethods.getInhomeDates';
import INHOME_USPSMAP from '@salesforce/resourceUrl/inhome_uspsmap';
export default class LwcDeliveryEstimator extends LightningElement {
    InHomeDates;
    error;
    @track start_date;
    @track quantity = 2500;
    // Expose the static resource URL for use in the template
    inHomeDateMapUrl = INHOME_USPSMAP;

    connectedCallback() {
        // Compute today + 7 days
        const today = new Date();
        today.setDate(today.getDate() + 7);

        // Format as yyyy-mm-dd (required for input type="date")
        this.start_date = today.toISOString().split('T')[0];
    }
    
    @wire(getInhomeDates,{start_date: '$start_date', quantity: '$quantity'})
    wiredContacts({ error, data }) {
        console.log(data);
        if (data) {
            this.InHomeDates = data;
            this.error = undefined;
            this.InHomeDates = this.InHomeDates.map(item => {
            return {
                ...item,
                dayClass: this.getDayColor(item.days)
            };
            console.log(this.InHomeDates);
        });

        } else if (error) {
            this.error = 'Unknown error';
            if (Array.isArray(error.body)) {
                this.error = error.body.map(e => e.message).join(', ');
            } else if (typeof error.body.message === 'string') {
                this.error = error.body.message;
            }
            this.InHomeDates = undefined;

        }
    }
        

    handleStDateChange(event) {
        this.start_date = event.target.value;
        }
    handleQtyChange(event) {
            this.quantity = event.target.value;
        }

        getDayColor(dayValue) {
            return 'day-box day-' + dayValue;
            /*
        switch (dayValue) {
            case 5:
                return 'day-box day-5';
            case 6:
                return 'day-box day-6';
            case 7:
                return 'day-box day-7';
            case 14:
                return 'day-box day-14';
            case 15:
                return 'day-box day-15';
            case 16:
                return 'day-box day-16';
            case 18:
                return 'day-box day-18';
            case 19:
                return 'day-box day-19';
            default:
                return 'day-box';
        }
                */
    }

}