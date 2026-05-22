import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import ACCOUNT_NAME from '@salesforce/schema/Account.Name';
import BILLING_STREET from '@salesforce/schema/Account.BillingStreet';
import BILLING_CITY from '@salesforce/schema/Account.BillingCity';
import BILLING_STATE from '@salesforce/schema/Account.BillingState';
import BILLING_POSTAL_CODE from '@salesforce/schema/Account.BillingPostalCode';

export default class LwcAccountCustomLinks extends LightningElement {
    @api recordId;

    accountName;
    billingStreet;
    billingCity;
    billingState;
    billingPostalCode;

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_NAME, BILLING_STREET, BILLING_CITY, BILLING_STATE, BILLING_POSTAL_CODE] })
    wiredAccount({ error, data }) {
        if (data) {
            this.accountName = data.fields.Name.value;
            this.billingStreet = data.fields.BillingStreet.value;
            this.billingCity = data.fields.BillingCity.value;
            this.billingState = data.fields.BillingState.value;
            this.billingPostalCode = data.fields.BillingPostalCode.value;
        } else if (error) {
            console.error('Error fetching account data:', error);
        }
    }

    get googleMapsUrl() {
        return `http://maps.google.com/maps?f=q&hl=en&q=${this.billingStreet}+${this.billingCity}+${this.billingState}&om=1`;
    }

    get googleSearchUrl() {
        return `http://www.google.com/search?q=${this.accountName}`;
    }

    get mantaSearchUrl() {
        return `http://www.manta.com/search?search_source=nav&pt=&search=${this.accountName}`;
    }

    get facebookSearchUrl() {
        return `http://www.google.com/search?q=facebook+${this.accountName}`;
    }

    get googleNewsUrl() {
        return `http://www.google.com/news?&q=${this.accountName}&btnG=Search+News`;
    }

    get yelpSearchUrl() {
        return `http://www.yelp.com/search?find_desc=${this.accountName}&find_loc=${this.billingPostalCode}`;
    }

    get linkedinSearchUrl() {
        return `http://www.google.com/search?q=linkedin+${this.accountName}`;
    }

    openUrl(event) {
        const url = event.target.dataset.url;
        window.open(url, '_blank');
    }
}