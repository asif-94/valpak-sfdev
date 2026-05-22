import { LightningElement, api, wire, track } from 'lwc';

import getvpoOrders from '@salesforce/apex/SalesBoardCtrl.getvpoOrders';

export default class lwc_SalesBoardRowAccepted extends LightningElement {


    @api key;
    @api item;
    @api job;

    @track vpoOrders;
    error;

    @track showDistributionComp = false;
    @track showVPOOrdersComp = false;
    showDistribution() {
        this.showDistributionComp = true;
    }
    hideDistribution() {
        this.showDistributionComp = false;
    }
    showVPOOrders() {
        console.log('Job:' + JSON.stringify(this.job));
        console.log('item:' + JSON.stringify(this.item));

        getvpoOrders({ AccountId: this.item.AccountId, 
                    st_date: this.job.st_date,
                    end_date: this.job.end_date,
                    ProductCode: this.item.ProductCode
                        })
            .then(result => {
                //console.log('result:' + JSON.stringify(result));
                this.vpoOrders = result;
                this.error = undefined;

                console.log('vpoOrders:' + JSON.stringify(this.vpoOrders));
                this.loaded = true;

            })
            .catch(error => {
                this.error = error;
                this.vpoOrders = undefined;
                this.loaded = true;
            });

            this.showVPOOrdersComp = true;
    }
    hideVPOOrders() {
        this.showVPOOrdersComp = false;
    }
    
    get AccountIdUrl(){
        if (this.item.AccountId)
         return '/' + this.item.AccountId;
    }

    get ContractIdUrl(){
        if (this.item.ContractId)
         return '/' + this.item.ContractId;
    }
    get clientName(){
        var clientName;
        clientName = this.item.AccountName;
        return clientName.substring(0,20);
    }
    get twoormoreVers(){
        return this.item.distversions.length > 1;
    }
    get distversionsFound(){
        console.log('this.distversions:' + JSON.stringify(this.item.distversions));
        if ( this.item.distversions === 'undefined' )
            return false;
        else
            return this.item.distversions.length > 0;
    }
}