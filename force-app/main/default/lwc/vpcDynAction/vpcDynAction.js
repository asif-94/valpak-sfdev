import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import submitActioin from '@salesforce/apex/vpcDynActionController.submitActioin';

export default class VpcDynAction extends LightningElement {
    @api recordId;
    @api actionKey = 'KEY1';
    @api cardTitle = 'Your Action Title'; // default value
    @api step1Comments ;
    @api step2Comments ;
    @api step3Comments ;
    isLoading = false;

    pastedData = '';

    handlePaste(event) {
        this.pastedData = event.target.value;
    }

    get hasPastedData() {
        return this.pastedData && this.pastedData.trim().length > 0;
    }

    async handleSubmit() {

        
        console.log('pastedData:' + this.pastedData);
        this.isLoading = true;
        try {
            const result = await submitActioin({
                Key : this.actionKey,
                recordId: this.recordId,
                pastedData: this.pastedData
            });
            this.showToast('Success', result, 'success');
            this.pastedData = null;
            this.isLoading = false;
        } catch (error) {
            this.showToast('Error', error.body?.message || error.message, 'error');
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
                mode: 'sticky'
            })
        );
    }
}