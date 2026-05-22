import { LightningElement, api } from 'lwc';

export default class LwcSalesBoardRowRenewable extends LightningElement {
    @api key;
    @api item;



    get AccountIdUrl(){
        if (this.item.AccountId)
         return '/' + this.item.AccountId;
    }

    get ContractIdUrl(){
         return '/' + this.item.Id;
    }
    get clientName(){
        var clientName;
        clientName = this.item.Account.Name;
        return clientName.substring(0,20);
    }

}