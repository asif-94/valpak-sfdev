import { LightningElement, api, wire, track } from 'lwc';

export default class LwcSalesViewRowMailing extends LightningElement {
    
    @api key;
    @api item;

    get AccountIdUrl(){
        if (this.item.AccountId)
            return '/' + this.item.AccountId;
    }
    get CaseIdUrl(){
        if (this.item.CaseId)
            return '/' + this.item.CaseId;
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
    get caseStsColor(){
        if ( this.item.graphicLinks)
            return 'slds-text-color--error'
        else
            return '';
    }

}