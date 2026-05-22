import { LightningElement, api, wire } from 'lwc';

export default class LwcSalesBoardRowPipeline extends LightningElement {
    @api key;
    @api item;

    get AccountIdUrl(){
        return '/' + this.item.AccountId;
    }
    get IdUrl(){
        return '/' + this.item.Id;
    }
    get clientName(){
        var clientName;
        clientName = this.item.Account.Name;
        return clientName.substring(0,20);
    }

}