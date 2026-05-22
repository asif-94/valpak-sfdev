import { LightningElement, api, track } from 'lwc';
import getConsentData from '@salesforce/apex/PaymentConsentController.getConsentData';
import submitConsent from '@salesforce/apex/PaymentConsentController.submitConsent';

const PAYMENT_OPTION_EXISTING = 'existing';
const PAYMENT_OPTION_CC = 'cc';
const PAYMENT_OPTION_ACH = 'ach';

export default class LwcPaymentConsent extends LightningElement {
    @api requestId = '';
 
    @track isLoading = true;
    @track loadError = null; 

    @track accountName = '';
    @track contractNumber = '';
    @track contractTotalAmount = null;  
    @track contractPeriod = '';
    @track paymentRequestName = ''; 
    @track recurrenceSummary = ''; 
    @track chargeSchedule = [];
    @track savedPaymentMethods = [];
    @track availableGatewayTypes = [];
    @track termsText = '';
    @track franchiseLogoUrl = '';

    @track paymentOption = PAYMENT_OPTION_EXISTING; 
    @track selectedSavedMethodId = '';

    @track transactionEmail = '';
    @track billingEmail = '';
    @track formCompletedBy = '';
    @track agreedToTerms = false;

    @track validationErrors = [];
    @track showSuccessMessage = false;
    @track isSubmitting = false;
    @track submitError = null;

    @track chargentFrameHeight = 720;
    @track chargentMounted = false;

    latitude = null; 
    longitude = null; 
    chargentMessageHandler = null; 

    paymentOptionList = [
        { value: PAYMENT_OPTION_EXISTING, label: 'Use Existing Payment Method', icon: 'utility:bookmark' },
        { value: PAYMENT_OPTION_CC, label: 'Add New Credit Card', icon: 'utility:money' },
        { value: PAYMENT_OPTION_ACH, label: 'Add New ACH Bank Account', icon: 'utility:moneybag' }
    ];

    connectedCallback() {
        if (typeof navigator !== 'undefined' && navigator.geolocation) {
            navigator.geolocation.getCurrentPosition(
                pos => {
                    this.latitude = pos.coords.latitude;
                    this.longitude = pos.coords.longitude;
                },
                () => { /* user declined or unavailable — proceed without */ }
            );
        }
        this.chargentMessageHandler = (evt) => {
            const data = evt && evt.data;
            if (data && data.type === 'chargent-embed-height' && typeof data.height === 'number') {
                this.chargentFrameHeight = Math.max(200, Math.ceil(data.height));
                const frame = this.template.querySelector('.chargent-frame');
                if (frame) {
                    frame.style.height = `${this.chargentFrameHeight}px`;
                }
            } 
        };
        window.addEventListener('message', this.chargentMessageHandler);
        this.loadConsent();
    }

    disconnectedCallback() {
        if (this.chargentMessageHandler) {
            window.removeEventListener('message', this.chargentMessageHandler);
            this.chargentMessageHandler = null;
        }
    }

    loadConsent() {
        const reqRaw = this.resolveRequestId();
        if (!reqRaw) {
            this.isLoading = false;
            this.loadError = 'Missing request parameter in URL.';
            return;
        }
        this.requestId = reqRaw;
        getConsentData({ reqRaw })
            .then(data => {
                this.applyConsentData(data);
                this.isLoading = false;
                this.loadError = null;
            })
            .catch(error => {
                this.isLoading = false;
                this.loadError = this.extractError(error);
            });
    }

    resolveRequestId() {
        if (this.requestId) return this.requestId;
        if (typeof window !== 'undefined' && window.location && window.location.search) {
            return new URLSearchParams(window.location.search).get('req') || '';
        }
        return '';
    }

    applyConsentData(data) {
        this.accountName = data.accountName || '';
        this.contractNumber = data.contractNumber || '';
        this.contractTotalAmount = data.contractTotalAmount;
        this.contractPeriod = data.contractPeriod || '';
        this.paymentRequestName = data.paymentRequestName || '';
        this.recurrenceSummary = data.recurrenceSummary || '';
        this.chargeSchedule = (data.chargeSchedule || []).map(item => ({
            id: item.id,
            chargeDate: item.chargeDate,
            amount: item.amount,
            description: item.description
        }));
        this.savedPaymentMethods = data.savedPaymentMethods || [];
        this.availableGatewayTypes = data.availableGatewayTypes || [];
        this.termsText = data.termsText || '';
        this.franchiseLogoUrl = data.franchiseLogoUrl || '';

        if (this.savedPaymentMethods.length === 0 && this.availableGatewayTypes.length > 0) {
            this.paymentOption = this.availableGatewayTypes[0].value === 'Bank Account'
                ? PAYMENT_OPTION_ACH : PAYMENT_OPTION_CC;
            this.chargentMounted = true;
        }
    }

    renderedCallback() {
        const target = this.template.querySelector('[data-terms]');
        if (target && this.termsText && target.dataset.populated !== 'true') {
            target.innerHTML = this.sanitizeTerms(this.termsText);
            target.dataset.populated = 'true';
        }
        const frame = this.template.querySelector('.chargent-frame');
        if (frame) {
            frame.style.height = `${this.chargentFrameHeight}px`;
        }
    }

    sanitizeTerms(html) {
        // Allow inline formatting from metadata, strip script/style/event handlers.
        return String(html)
            .replace(/<\s*script[^>]*>[\s\S]*?<\s*\/\s*script\s*>/gi, '')
            .replace(/<\s*style[^>]*>[\s\S]*?<\s*\/\s*style\s*>/gi, '')
            .replace(/\son\w+\s*=\s*"[^"]*"/gi, '')
            .replace(/\son\w+\s*=\s*'[^']*'/gi, '');
    }

    extractError(error) {
        if (!error) return 'Unknown error';
        if (Array.isArray(error.body)) return error.body.map(e => e.message).join(', ');
        if (error.body && error.body.message) return error.body.message;
        if (error.message) return error.message;
        return String(error);
    }

    // ---------------------------------------------------------------
    // Derived
    // ---------------------------------------------------------------
    get paymentOptionItems() {
        return this.paymentOptionList.map(o => ({
            ...o,
            selected: this.paymentOption === o.value,
            containerClass: this.paymentOption === o.value ? 'option-row option-row_selected' : 'option-row'
        }));
    }

    get savedPaymentMethodItems() {
        return this.savedPaymentMethods.map(m => ({
            ...m,
            selected: this.selectedSavedMethodId === m.id,
            iconName: m.paymentMethodType === 'Credit Card' ? 'utility:money' : 'utility:moneybag',
            containerClass: this.selectedSavedMethodId === m.id
                ? 'saved-method-row saved-method-row_selected'
                : 'saved-method-row'
        }));
    }

    get showSavedMethods() {
        return this.paymentOption === PAYMENT_OPTION_EXISTING;
    }

    get showAddNew() {
        return this.paymentOption === PAYMENT_OPTION_CC || this.paymentOption === PAYMENT_OPTION_ACH;
    }

    get chargentIframeUrl() {
        const req = encodeURIComponent(this.requestId || '');
        return `/apex/ChargentPaymentEmbed?req=${req}`;
    }

    get chargentContainerClass() {
        return this.showAddNew ? 'chargent-container' : 'chargent-container chargent-container_hidden';
    }
 
    get hasSavedMethods() {
        return this.savedPaymentMethods.length > 0;
    }

    get scheduleColumns() {
        return [
            { label: 'Charge Date', fieldName: 'chargeDate', type: 'date-local',
              typeAttributes: { year: 'numeric', month: '2-digit', day: '2-digit' } },
            { label: 'Description', fieldName: 'description', type: 'text' },
            { label: 'Amount', fieldName: 'amount', type: 'currency',
              typeAttributes: { currencyCode: 'USD' } }
        ];
    }

    get hasContractInfo() {
        return !!this.contractNumber;
    }

    get hasValidationErrors() {
        return this.validationErrors.length > 0;
    }

    get isSubmitDisabled() {
        return !this.agreedToTerms || this.showSuccessMessage || this.isSubmitting;
    }

    get hasSubmitError() {
        return !!this.submitError;
    }

    // ---------------------------------------------------------------
    // Event handlers
    // ---------------------------------------------------------------
    handlePaymentOptionChange(event) {
        this.paymentOption = event.currentTarget.dataset.value;
        if (this.paymentOption !== PAYMENT_OPTION_EXISTING) {
            this.selectedSavedMethodId = '';
            this.chargentMounted = true;
        }
        this.clearValidationErrors();
    }

    handleSavedMethodChange(event) {
        this.selectedSavedMethodId = event.currentTarget.dataset.id;
        this.clearValidationErrors();
    }

    handleTransactionEmailChange(event) {
        this.transactionEmail = event.target.value;
    }

    handleBillingEmailChange(event) {
        this.billingEmail = event.target.value;
    }

    handleFormCompletedByChange(event) {
        this.formCompletedBy = event.target.value;
    }

    handleAgreeToTerms(event) {
        this.agreedToTerms = event.target.checked;
    }

    handleSubmit() {
        this.clearValidationErrors();
        this.submitError = null;
        if (!this.validateForm()) {
            return;
        }
        this.isSubmitting = true;
        submitConsent({
            input: {
                reqRaw: this.requestId,
                paymentOption: this.paymentOption,
                selectedSavedMethodId: this.selectedSavedMethodId,
                transactionEmail: this.transactionEmail,
                billingEmail: this.billingEmail,
                formCompletedBy: this.formCompletedBy,
                agreedToTerms: this.agreedToTerms,
                latitude: this.latitude,
                longitude: this.longitude
            }
        })
            .then(result => {
                if (result && result.status === 'success') {
                    this.showSuccessMessage = true;
                } else if (result && result.status === 'needsCapture') {
                    this.submitError = result.message
                        || 'New payment method capture is not yet available. Please choose an existing payment method.';
                } else {
                    this.submitError = 'Unexpected response from server.';
                }
            })
            .catch(error => {
                this.submitError = this.extractError(error);
            })
            .finally(() => {
                this.isSubmitting = false;
            });
    }

    // ---------------------------------------------------------------
    // Validation
    // ---------------------------------------------------------------
    validateForm() {
        const errors = [];
        if (this.paymentOption === PAYMENT_OPTION_EXISTING && !this.selectedSavedMethodId) {
            errors.push('Please select a saved payment method.');
        }
        if (!this.transactionEmail || !this.isValidEmail(this.transactionEmail)) {
            errors.push('Please enter a valid transaction email.');
        } else if (this.transactionEmail.toLowerCase().includes('valpak')) {
            errors.push('Transaction email cannot contain "valpak".');
        }
        if (!this.billingEmail || !this.isValidEmail(this.billingEmail)) {
            errors.push('Please enter a valid billing email.');
        } else if (this.billingEmail.toLowerCase().includes('valpak')) {
            errors.push('Billing email cannot contain "valpak".');
        }
        if (!this.formCompletedBy || this.formCompletedBy.trim() === '') {
            errors.push('Please enter your name in "Form Completed By".');
        }
        if (!this.agreedToTerms) {
            errors.push('You must agree to the Terms of Use.');
        }
        this.validationErrors = errors;
        return errors.length === 0;
    }

    isValidEmail(value) {
        return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);
    }

    clearValidationErrors() {
        this.validationErrors = [];
    }
}