import { LightningElement, api, wire, track } from 'lwc';
import {  NavigationMixin ,CurrentPageReference } from 'lightning/navigation';

export default class LwcSalesBoardRowvpoOrder extends LightningElement {

    @api key;
    @api item;

    get clientName(){
        var clientName;
        clientName = this.item.AccountName;
        return clientName.substring(0,20);
    }
    get clientIdUrl() {
        return '/' + this.item.AccountId;
    }

    get vpoOrderIdUrl() {
        return '/' + this.item.vpoOrderId;
    }
    get graphicUrl(){
        console.log('ProofUrl', this.item.ProofUrl);
        if ( this.item.ProofUrl === '')
            return '/' + this.item.vpoOrderId;
        else 
            return this.item.ProofUrl;
    }
    get graphicStatus(){
        var grfstatus = '-';
        if ( this.item.GraphicStatus === '')
            return grfstatus;
        else 
            return this.item.GraphicStatus;
    }
    

    
    

}