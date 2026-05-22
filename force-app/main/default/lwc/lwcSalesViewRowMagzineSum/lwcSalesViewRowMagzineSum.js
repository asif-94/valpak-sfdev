import { LightningElement, api, wire, track } from 'lwc';

export default class LwcSalesViewRowMagzineSum extends LightningElement {
    @api key;
    @api item;
    @api resultmode;
    
    get jobNTAIdUrl(){
        if (this.item.Id)
            return '/' + this.item.Id;
    }

    get allocationUrl() {
        
            return '/lightning/n/Sales_View?c__chosenmyOption=All&c__chosenViewType=Allocation&c__searchKey=' + this.item.issueCode +'&c__fromDate=' + this.item.MailDate;
    }

    get frontClass() {
        return this.item.Count_Front !== 1
        ? 'slds-truncate slds-text-color_error'
        : 'slds-truncate';
    }

    get backClass() {
    return this.item.Count_Back !== 1
        ? 'slds-truncate slds-text-color_error'
        : 'slds-truncate';
    }

    get halfClass() {
    const count = this.item.Count_Half;

    return count > 0 && count % 2 === 1
        ? 'slds-truncate slds-text-color_error'
        : 'slds-truncate';
    }
    get thirdClass() {
    const count = this.item.Count_Third;

    return count > 0 && count % 3 !== 0
        ? 'slds-truncate slds-text-color_error'
        : 'slds-truncate';
    }
    get needpagesClass() {
        return this.item.needpages > 0
        ? 'slds-truncate slds-text-color_error'
        : 'slds-truncate';
    }

    handleRowSelect(event) {
        console.log('handleRowSelect called'); 
        const checked = event.target.checked;
        console.log('Row Select Event: ' + this.item.Id + ' Checked: ' + checked);

        // 🔔 notify parent instead of mutating @api
        this.dispatchEvent(
            new CustomEvent('rowselect', {
                detail: {
                    id: this.item.Id,
                    checked: checked
                },
                bubbles: true,
                composed: true
            })
        );
    }
    handlesetPagesChange(event){
         console.log('handlesetPagesChange called'); 
         const value = event.target.value;
         console.log('Row Set Pages: ' + this.item.Id + ' Pages: ' + value);

         this.dispatchEvent(
            new CustomEvent('setpages', {
                detail: {
                    id: this.item.Id,
                    value: value
                },
                bubbles: true,
                composed: true
            })
        );

    }
}