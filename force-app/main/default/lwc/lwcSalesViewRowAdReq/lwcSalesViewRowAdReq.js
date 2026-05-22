import { LightningElement, api, wire, track } from 'lwc';

export default class LwcSalesViewRowQuoted extends LightningElement {
    
    @api key;
    @api item;
    @track showDistributionComp = false;

    showDistribution() {
        this.showDistributionComp = true;
    }
    hideDistribution() {
        this.showDistributionComp = false;
    }
    get AccountIdUrl(){
        if (this.item.AccountId)
            return '/' + this.item.AccountId;
    }
    get CaseIdUrl(){
        if (this.item.CaseId)
            return '/' + this.item.CaseId;
    }
    get QuoteIdUrl(){
        if (this.item.QuoteId)
            return '/' + this.item.QuoteId;
    }
    get vpoordIdUrl(){
        if (this.item.vpoordId)
            return '/' + this.item.vpoordId;
    }
    
    get clientName(){
        var clientName;
        clientName = this.item.AccountName;
        return clientName.substring(0,20);
    }
    get caseStsColor(){
        if ( this.item.graphicLinks)
            return 'slds-text-color--error'
        else
            return '';
    }
    get formatedProductCode(){
        if ( this.item.supportLevel == 'Premium' )
            return this.item.ProductCode + ' [Concierge]'
        else
            return this.item.ProductCode
    }


      get deadlineClass() {
        if (!this.item?.graphicDeadlineTime) {
            return 'slds-cell-shrink';
        }

        const deadline = new Date(this.item.graphicDeadlineTime);
        const today = new Date();

        // Compare only YYYY-MM-DD
        const isToday =
            deadline.getFullYear() === today.getFullYear() &&
            deadline.getMonth() === today.getMonth() &&
            deadline.getDate() === today.getDate();

        return isToday
            ? 'slds-cell-shrink deadline-today'
            : 'slds-cell-shrink';
    }
}