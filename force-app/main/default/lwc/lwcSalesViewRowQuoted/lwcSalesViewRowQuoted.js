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
    get AdReqIdUrl(){
        if (this.item.firstAdReq)
            return '/' + this.item.firstAdReq.caseId;
    }
    get QuoteIdUrl(){
        if (this.item.QuoteId)
            return '/' + this.item.QuoteId;
    }
    get clientName(){
        var clientName;
        clientName = this.item.AccountName;
        return clientName.substring(0,20);
    }
    get distversionsFound(){
        //console.log('this.distversions:' + JSON.stringify(this.item.distversions));
        if ( this.item.distversions === 'undefined' )
            return false;
        else
            return this.item.distversions.length > 0;
    }

}