import { LightningElement, api, track } from 'lwc';
import generatePricingAppEstimatePDF from '@salesforce/apex/PricingAppPdfService.generatePricingAppEstimatePDF';
import emailPricingAppEstimatePDF from '@salesforce/apex/PricingAppPdfService.emailPricingAppEstimatePDF';
import getGeneratedPdfContentVersion from '@salesforce/apex/PricingAppPdfService.getGeneratedPdfContentVersion';
import USER_ID from '@salesforce/user/Id';
import { getLogger } from 'c/logger';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAccounts from '@salesforce/apex/PricingAppController.getAccounts';
import validateCart from '@salesforce/apex/PricingAppController.performCartValidation';
import getMarketsJobNtas from '@salesforce/apex/PricingAppController.getMarketsJobNTAs';

export default class LwcPricingAppEstimateBuilder extends NavigationMixin(LightningElement) {
    @track _items = [];
    @track costBreakdownExpanded = false;
    @track selectedPromotion = 'Standard';
    @track selectedCampaign = 'None';
    @track userId = USER_ID; //running user info 
    @api logger = getLogger();
    @api sessionId; 
    @api isloading = false;
    @api engine; 

    @track quoteStartDate = new Date(Date.now() + (10 * 24 * 60 * 60 * 1000)).toISOString().split('T')[0]; //10 days from today - also defaulted in lwcPricingApp for initial add of products

 // Fields for form
    @track formAction = ''; // "download" or "email"
    @track formActionLabel = '';
    @track businessName = '';
    @track contactName = '';
    @track contactPhone = '';
    @track contactEmail = '';
    @track clippOnlyBranding = false;
    @track showClientForm = false;
    @track isFormValid = false;
    @track isGeneratingPdf = false;
    @track pdfProgressMessage = '';
    @track showGeneratingCard = false;
    @track cvId ='';

    //quote and account select
    @track showAccountSelector = false;
    @track accounts = [];
    @track accountSearchKey = '';
    @track selectedAccountId = null;
    @track selectedAccountName = null;
    @track sellingFranchiseId = null;
    @track accountValidationMessage = null;
    @track showQuoteBuilder = false;
    @track quoteItems = [];

    promotionOptions = [
        { label: 'Standard', value: 'Standard' },
        { label: 'Dining', value: 'Dining' },
        { label: 'Entertainment/Retail', value: 'Entertainment/Retail' },
    ];

    campaignOptions = [
        { label: 'None', value: 'None' },
        { label: 'Neighborly', value: 'Neighborly' },
        { label: 'Cross-Sell', value: 'Cross-Sell' },
    ];

    @api
    get items() {
        return this._items;
    }
    set items(value) {
        this._items = (value || []).map(item => ({
            ...item,
            quantity: item.quantity ?? item.product.initialQty,
            mailings: item.mailings ?? 1,
            discount: item.discount ?? 0,
            promotion: this.selectedPromotion,
            campaign: this.selectedCampaign,
            startDate: this.quoteStartDate
        }));
      
    }

    // ================= Getters =================
    get noItems() {
        return !this.items || this.items.length === 0;
    }

    get showCart(){
        return this.items && this.items.length > 0 && this.showClientForm === false && this.showAccountSelector === false;
    }

    get isEmailRequired() {
        return this.formAction === 'email';
    }

    get isSalesforceMobileApp() {
        const ua = navigator.userAgent || '';
        return (
            ua.includes('SalesforceHybridContainer') ||
            ua.includes('SalesforceMobileSDK')
        );
    }

    get isSubmitDisabled() {
        return this.isGeneratingPdf || !this.isFormValid || this.isloading;
    }

    get isLoadingCart() {
        return this.isloading;
    }

        get subtotal() {
        // Sum of all netTotal from Apex
        return this.items.reduce((sum, it) => sum + (it.netTotal || 0), 0).toFixed(2);
    }

    get totalProcessAndHandling() {
        return this.items.reduce((sum, it) => sum + (it.processAndHandling || 0), 0).toFixed(2);
    }

    get totalSurcharge() {
        return this.items.reduce((sum, it) => sum + (it.surcharge || 0), 0).toFixed(2);
    }


    get total() { 
        return this.items.reduce(
            (sum, it) => sum + (it.netTotal || 0) + (it.processAndHandling || 0) + (it.surcharge || 0),
            0
        ).toFixed(2);
    }

    get computedAccounts() {
        return this.accounts.map(acct => ({
            ...acct,
            franchiseDisplayName: acct.ZVP_Franchise__r ? acct.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c : '',
            ownerName: acct.Owner ? acct.Owner.Name : '',
            rowClass: acct.Id === this.selectedAccountId
                ? 'slds-box slds-m-vertical_x-small account-row account-selected'
                : 'slds-box slds-m-vertical_x-small account-row'
        }));
    }



    // ================= Handlers =================
    handlePromotionChange(event) {
        this.selectedPromotion = event.detail.value || event.target.value;
        this.dispatchUpdate();
    }

    handleCampaignChange(event) {
        this.selectedCampaign = event.detail.value || event.target.value;
        this.dispatchUpdate();
    }

    handleStartDateChange(event){
        this.quoteStartDate = event.detail.value;
        this.dispatchUpdate();
    }

    removeItem(evt) {
        const index = parseInt(evt.currentTarget.dataset.index, 10);
        const updatedItems = [...this.items];
        updatedItems.splice(index, 1);
        this.items = updatedItems;
        this.dispatchUpdate();
    }

    updateFieldValue(index, field, value) {
        // clone array to keep reactivity
        const items = [...this.items];

        items[index] = {
            ...items[index],
            [field]: value
        };

        this.items = items;

        this.dispatchUpdate();
    }


    handleInputChange(evt) {
        const index = parseInt(evt.target.dataset.index, 10);
        const field = evt.target.dataset.field;
        let value = parseFloat(evt.target.value);

        const item = this.items[index];
        if (!item) return;

        value = this.normalizeEstimatorValue(item, field, value);

        this.updateFieldValue(index, field, value);
    }

    handleDiscountInput(event) {
        let value = event.target.value;

        // Allow empty while typing
        if (value === '') return;

        // Regex: numbers with up to 2 decimal places
        const valid = /^\d*\.?\d{0,2}$/;

        if (!valid.test(value)) {
            // Trim extra decimals instead of blocking typing harshly
            const parts = value.split('.');
            if (parts.length > 1) {
                parts[1] = parts[1].slice(0, 2);
                value = parts[0] + '.' + parts[1];
            }
            event.target.value = value;
        }
    }

    handleIncrease(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;

        const item = this.items[index];
        if (!item) return;

        let step = field === 'quantity' ? Number(item.product.qtyIncrements || 1) : 1;
        let value = Number(item[field] || 0) + step;

        value = this.normalizeEstimatorValue(item, field, value);

        this.updateFieldValue(index, field, value);
    }


    handleDecrease(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;

        const item = this.items[index];
        if (!item) return;

        let step = field === 'quantity' ? Number(item.product.qtyIncrements || 1) : 1;
        let value = Number(item[field] || 0) - step;

        value = this.normalizeEstimatorValue(item, field, value);

        this.updateFieldValue(index, field, value);
    }

    dispatchUpdate() {
        // Add promotion & campaign to each item before sending
        const updatedItems = this.items.map(it => ({
            ...it,
            promotion: this.selectedPromotion,
            campaign: this.selectedCampaign,
            startDate: this.quoteStartDate
        }));

        this.dispatchEvent(new CustomEvent('updateestimate', { 
            detail: { 
                items: updatedItems
            } 
        }));
    }

    // ================= Totals / Cost Breakdown =================

    toggleCostBreakdown() {
        this.costBreakdownExpanded = !this.costBreakdownExpanded;
    }

    get costBreakdownIcon() {
        return this.costBreakdownExpanded ? 'utility:chevrondown' : 'utility:chevronright';
    }

    clearEstimate() {
        // Reset items and dropdowns to default
        this._items = [];
        this.selectedPromotion = 'Standard';
        this.selectedCampaign = 'None';
    
        this.dispatchEvent(new CustomEvent('clearestimate'));
    }

  // ================= PDF / Email =================
    generatePdf() {
        const estimate = this.buildEstimatePayload();
        this.logger.setScenario('Pricing Estimator PDF');
        this.logger
            .info(JSON.stringify(estimate))
            .addTag('Pricing Estimator')
            .addTag('LWC-SessionId: ' , this.sessionId)  
        this.logger.saveLog(); 
        
        generatePricingAppEstimatePDF({
        sessionId: this.sessionId,
        estimateJson: JSON.stringify(estimate)
    })
        .then(templateId => {
            this.pollForPdf(templateId);
        })
        .catch(err => {
            console.error('PDF generation failed', err);
            this.isGeneratingPdf = false;
        });
    }


    pollForPdf(templateId) {
        const MAX_ATTEMPTS = 60; 
        const INTERVAL_MS = 3000;

        let attempts = 0;
        let intervalId;

        intervalId = setInterval(() => {
            attempts++;
            this.pdfProgressMessage = `Preparing your PDF (${attempts * 3}s elapsed)...`;
            console.log(this.pdfProgressMessage);
            getGeneratedPdfContentVersion({ templateId })
                .then(cvId => {
                    if (cvId) {
                        clearInterval(intervalId);
                        this.cvId = cvId;
                        if (this.formAction === 'email') {
                            this.emailEstimate();
                        } else {
     

                            window.open(
                            `/sfc/servlet.shepherd/version/download/${cvId}`,
                            '_blank');
                        }
                        
                        this.isGeneratingPdf = false;
                        this.showGeneratingCard = false;
                        this.pdfProgressMessage = '';
                    } else if (attempts >= MAX_ATTEMPTS) {
                        clearInterval(intervalId);
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Timeout',
                                message:
                                    'PDF generation timed out.',
                                variant: 'info'
                            })
                        );
                        console.error('PDF generation timed out');
                        this.isGeneratingPdf = false;
                    }
                    // IMPORTANT: do nothing if cvId is null
                })
                .catch(err => {
                    clearInterval(intervalId);
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message:
                                'An error occurred while generating the PDF.',
                            variant: 'error'
                        })
                    );
                    console.error('Error checking PDF status', err);
                    this.isGeneratingPdf = false;
                });
        }, INTERVAL_MS);
    }

    hideGeneratingState() {
        this.showGeneratingCard = false;
    }

    emailEstimate() {
        const estimate = this.buildEstimatePayload();
        this.logger.setScenario('Pricing Estimator Email');
        this.logger
            .info(JSON.stringify(estimate))
            .addTag('Pricing Estimator')
            .addTag('LWC-SessionId: ' , this.sessionId);
        this.logger.saveLog();

        emailPricingAppEstimatePDF({
            sessionId: this.sessionId,
            estimateJson: JSON.stringify(estimate),
            cvId: this.cvId
        })
        .then(() => {
            // optional toast
            console.log('Email sent successfully');
            this.isGeneratingPdf = false;
            const evt = new ShowToastEvent({
                    title: 'Email Sent',
                    message: 'The email was sent successfully.',
                    variant: 'success',
                });
            this.dispatchEvent(evt);
        })
        .catch(err => {
            console.error('Email failed', err);
            this.isGeneratingPdf = false;
        });
        
    }

    buildEstimatePayload() {
        return {
            id: Date.now().toString(),
            estimateNumber: `EST-${Date.now()}`,
            estimateDate: new Date().toISOString(),
            subtotal: +this.subtotal,
            total: +this.total,
            items: this.items,
            clippOnlyBranding: this.clippOnlyBranding,
            userId: this.userId,
            businessName: this.businessName,
            contactName: this.contactName,
            contactPhone: this.contactPhone,
            contactEmail: this.contactEmail,
            surcharge: this.totalSurcharge,
            processAndHandling: this.totalProcessAndHandling
        };
    }


    normalizeEstimatorValue(item, field, value) {
    
        if (isNaN(value)) {
            return field === 'discount' ? 0 : 1;
        }

        switch (field) {
            case 'quantity':

                if (value <= 0) {
                    return 1;
                }
                return Math.floor(value);

            case 'mailings':
                
                if (value <= 0) {
                    return 1;
                }
                return Math.floor(value);

            case 'discount':
            
                if (value < 0) {
                    return 0;
                }
                if (value > 100) {
                    return 100;
                }

                // keep 2 decimal places
                return Math.round(value * 100) / 100;

            default:
                return value;
        }
    }

 // ================= Client Form =================
    openFormForDownload() {
        this.formAction = 'download';
        this.formActionLabel = 'Download PDF';
        this.showClientForm = true;
    }

    openFormForEmail() {
        this.formAction = 'email';
        this.formActionLabel = 'Send Email';
        this.showClientForm = true;
    }

    closeForm() {
        this.showClientForm = false;
    }

    handleFormSubmit() {
        const inputs = this.template.querySelectorAll('lightning-input');
        let isValid = true;

        inputs.forEach(input => {
            // shows error messages
            if (!input.reportValidity()) {
                isValid = false;
            }
        });

        if (!isValid) {
            return; // stop submit
        }

        //both download and email need PDF generation
        this.isGeneratingPdf = true;
        this.showGeneratingCard = true;
        this.pdfProgressMessage = 'Preparing your PDF for download/ email...';
        this.generatePdf();
        this.closeForm();
    }

    handleFieldChange(event) {
        const field = event.target.dataset.field;
        const value =
        event.target.type === 'checkbox'
            ? event.target.checked
            : event.target.value;

        this[field] = value;

        this.validateForm();
    }

    validateForm() {
        const inputs = this.template.querySelectorAll('lightning-input');
        this.isFormValid = Array.from(inputs).every(input => input.checkValidity());
    }

    /******* Quote Related ************/
    handleCreateQuote() {
        console.log('Create Quote clicked, building estimate payload and logging before showing account selector');
        // Log asynchronously to avoid blocking
        Promise.resolve().then(() => {
            const estimate = this.buildEstimatePayload();
            console.log('Creating quote with estimate:', JSON.stringify(estimate));

            this.logger.setScenario('Pricing Estimator Quote Start');
            this.logger
                .info(JSON.stringify(estimate))
                .addTag('Pricing Estimator')
                .addTag('LWC-SessionId: ' , this.sessionId);
            this.logger.saveLog();
        }).catch(err => console.error('Logging error:', err));

        this.showAccountSelector = true;
        this.loadRecentAccounts();
    }

    _searchDebounceTimer;
    _searchRequestToken = 0;

    loadRecentAccounts() {
        console.log('Loading recent accounts for quote creation');
        const myToken = ++this._searchRequestToken;
        this.isloading = true;

        getAccounts({ searchkey: null }) 
            .then(result => {
                if (myToken !== this._searchRequestToken) return;
                this.accounts = result || [];
                console.log('Accounts loaded:', this.accounts.length);
            })
            .catch(error => {
                if (myToken !== this._searchRequestToken) return;
                console.error('Error loading accounts:', error);
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'Failed to load accounts. Please try again.',
                    variant: 'error'
                }));
                this.showAccountSelector = false;
            })
            .finally(() => {
                if (myToken === this._searchRequestToken) {
                    this.isloading = false;
                }
            });
    }

    handleAccountSearchChange(event) {
        const value = (event.target.value || '').trim();
        this.accountSearchKey = value;

        if (this._searchDebounceTimer) {
            clearTimeout(this._searchDebounceTimer);
            this._searchDebounceTimer = null;
        }

        // Empty search → snap back to recent accounts immediately.
        if (!value) {
            this.loadRecentAccounts();
            return;
        }

        // A single character against Name LIKE '%x%' is a full table scan that
        // returns almost everything — skip it.
        if (value.length < 2) {
            return;
        }

        // Debounce so a 6-char query fires 1 Apex call, not 6.
        this._searchDebounceTimer = setTimeout(() => {
            this._searchDebounceTimer = null;
            this.runAccountSearch(value);
        }, 300);
    }

    runAccountSearch(searchkey) {
        console.log('Searching:', searchkey);
        const myToken = ++this._searchRequestToken;
        this.isloading = true;

        getAccounts({ searchkey })
            .then(result => {
                // Drop stale responses so a slow earlier query can't overwrite
                // the result the user is actually waiting on.
                if (myToken !== this._searchRequestToken) return;
                this.accounts = result || [];
            })
            .catch(error => {
                if (myToken !== this._searchRequestToken) return;
                console.error('Account search error', error);
            })
            .finally(() => {
                if (myToken === this._searchRequestToken) {
                    this.isloading = false;
                }
            });
    }

    getRowClass(accountId) {
        return accountId === this.selectedAccountId
           ? 'slds-box slds-m-vertical_x-small account-row account-selected'
        : 'slds-box slds-m-vertical_x-small account-row'; 
    }


    handleAccountSelect(event) {
        console.log('DATASET:', JSON.stringify(event.currentTarget.dataset));
      
        const accountId = event.currentTarget.dataset.id;

        const account = this.accounts.find(a => a.Id === accountId);
        console.log('account found: '  , JSON.stringify(account));
        if (!account) return;

        this.selectedAccountId = account.Id;
        this.selectedAccountName = account.Name;

        // assuming franchise lookup exists on account
        const franchiseId = account.ZVP_Franchise__c;

        this.sellingFranchiseId = franchiseId;

        // hydrate engine immediately
        console.log('Setting account and franchise in engine:', account.Id, franchiseId);
        this.engine.setAccount(account);
        this.engine.setSellingFranchise(franchiseId);

        // Prefetch markets for the first distributable product in parallel with
        // validateCart so the distribution screen is ready by the time the user
        // gets there. Cache key (product index) matches what the product panel
        // expects, so its loadMarkets short-circuits.
        this.prefetchFirstProductMarkets();

        console.log('Account set in engine, now loading markets');
        this.handleAccountNext();
    }

    prefetchFirstProductMarkets() {
        const items = this.items || [];
        const item = items.find(it => it?.product?.AllowDistribution === true);
        const productCode = item?.product?.productCode;
        if (!productCode) return;

        if (!this.engine.marketStore) {
            this.engine.marketStore = {
                marketsByProduct: {},
                jobsByMarketProduct: {},
                ntasByJob: {}
            };
        }
        const store = this.engine.marketStore;
        if (store.marketsByProduct?.[productCode]?.length) return;

        getMarketsJobNtas({ ProductCode: productCode, franchiseId: null })
            .then(result => {
                store.marketsByProduct[productCode] = result || [];
                (result || []).forEach(wrapper => {
                    const key = `${productCode}_${wrapper.franchiseId}`;
                    store.jobsByMarketProduct[key] = (wrapper.jobs || []).map(j => ({
                        ...j,
                        _isPreview: true
                    }));
                });
                this.engine.marketStore = { ...store };
            })
            .catch(err => {
                console.warn('Market prefetch failed; product panel will fetch on demand', err);
            });
    }
    


    handleQuoteCancel() {
        this.accountValidationMessage = null;
        this.showAccountSelector = false;
    }

    async handleAccountNext() {

        this.accountValidationMessage = 'Validating cart for selected account...';

        if (!this.selectedAccountId) {
            this.accountValidationMessage = 'Please select an account.';
            return;
        }

        try {
            const cartPayload = this.items.map(item => ({
                productCode: item.product.productCode,
                quantity: item.quantity,
                numberofMailings: item.mailings,
                discountPer: item.discount,
                startDate: item.startDate,
                promotion: item.promotion,
                campaign: item.campaign
            }));

            const result = await validateCart({
                cartItems: cartPayload,
                recordId: this.selectedAccountId
            });

            console.log('Validation result:', JSON.stringify(result));

            const errors = result.filter(item => item.errorMessage);

            if (errors.length > 0) {
                this.accountValidationMessage = errors
                    .map(e => `• ${e.errorMessage}`)
                    .join('\n');
                return;
            }

        } catch (error) {
            console.error('Cart validation failed:', error);
            this.accountValidationMessage = 'Error validating cart. Please try again.';
            return;
        }

        // VALID → CONTINUE
        this.accountValidationMessage = null;
        this.showAccountSelector = false;

        this.dispatchEvent(new CustomEvent('startquote'));
    }







}