import { LightningElement, api, wire, track } from 'lwc';
import {  NavigationMixin ,CurrentPageReference } from 'lightning/navigation';


export default class LwcSalesBoardRowInProgress extends NavigationMixin(LightningElement) {
   // @wire(CurrentPageReference) pageRef;
    @api key;
    @api item;
    /*
    recordUrl;

    navigateToRecordViewPage(event) {
        // Generate a URL to account record page
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.target.value,
                actionName: 'view',
            },
        }).then(url => {
            this.recordUrl = url;
        });
    }

     */

    @track showDistributionComp = false;
    showDistribution() {
        this.showDistributionComp = true;
    }
    hideDistribution() {
        this.showDistributionComp = false;
    }
    get clientIdUrl() {
        return '/' + this.item.quoteline.SBQQ__Quote__r.SBQQ__Account__c;
    }
    get quoteIdUrl() {
        return '/' + this.item.QuoteId;
    }
    get quoteLineUrl(){
        return '/apex/sbqq__sb?id=' + this.item.QuoteId + '#quote/le?qId=' + this.item.QuoteId;
    }
    get clientName(){
        var clientName;
        clientName = this.item.quoteline.SBQQ__Quote__r.SBQQ__Account__r.Name;
        return clientName.substring(0,20);
    }
    get qtTypeColor(){
        if ( this.item.QuoteType == 'Amendment')
            return 'slds-text-color--error'
        else
            return '';
    }
    get twoormoreVers(){
        return this.item.distversions.length > 1;
    }
    get distversionsFound(){
   //     console.log('this.distversions:' + JSON.stringify(this.item.distversions));
        if ( this.item.distversions === 'undefined' )
            return false;
        else
            return this.item.distversions.length > 0;
    }


}