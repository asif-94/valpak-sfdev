import { LightningElement, api, wire } from 'lwc';
import getAccountSummary from '@salesforce/apex/AgentForceCustomController.getAccountSummary';

export default class AgentForceRecordSummary extends LightningElement {
    @api recordId;
    summaryText;
    error;
    loading = false;
    showContent = false;

    handleShowSummary() {
        this.loading = true;
        this.showContent = false;
        getAccountSummary({ recordId: this.recordId })
            .then(result => {
                this.summaryText = result;
                this.error = undefined;
                this.showContent = true;
            })
            .catch(error => {
                this.error = error.body ? error.body.message : error.message;
                this.summaryText = undefined;
                this.showContent = true;
            })
            .finally(() => {
                this.loading = false;
            });
    }
}