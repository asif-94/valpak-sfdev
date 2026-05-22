// contractTable.js
import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getContractsWithConsents from '@salesforce/apex/TestContractController.getContractsWithConsents';

export default class ContractTable extends NavigationMixin(LightningElement) {
    @track contracts = [];

@wire(getContractsWithConsents)
wiredContracts({ data, error }) {
    if (data) {
        // Deep clone the data
        const clone = JSON.parse(JSON.stringify(data));
        this.contracts = clone.map(c => {
            c.paymentConsentGroups = c.paymentConsentGroups.map(g => {
                g.show = false;
                if (g.type === 'One-Time') g.badgeClass = 'badge-one-time';
                else if (g.type === 'Recurring') g.badgeClass = 'badge-recurring';
                else if (g.type === 'Fixed Recurring') g.badgeClass = 'badge-fixed-recurring';
                return g;
            });
            return c;
        });
    } else if (error) {
        console.error(error);
    }
}


    togglePopover(event) {
        const contractId = event.currentTarget.dataset.contract;
        const type = event.currentTarget.dataset.type;
        this.contracts = this.contracts.map(c => {
            if (c.Id === contractId) {
                c.paymentConsentGroups = c.paymentConsentGroups.map(g => {
                    g.show = (g.type === type) ? !g.show : false;
                    return g;
                });
            } else {
                c.paymentConsentGroups = c.paymentConsentGroups.map(g => {
                    g.show = false;
                    return g;
                });
            }
            return c;
        });
    }

    navigateToRecord(event) {
        const recId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recId,
                actionName: 'view'
            }
        });
    }
}