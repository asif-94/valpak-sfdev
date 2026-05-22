import { LightningElement, api, track } from 'lwc';
import createQuote from '@salesforce/apex/PricingAppController.createQuote';
import { ShowToastEvent } from 'lightning/platformShowToastEvent'; 
import { getLogger } from 'c/logger';


export default class LwcPricingAppQuoteBuilder extends LightningElement {

    /* INPUT FROM PRICING APP */
    @api items;
    @api engine;
    @api sessionId;

    quoteInitializationComplete = false;
    @track isSubmitting = false;
    @track isCpqBuilding = false;
    @track isBuildingPreview = false; 
    @track currentProductIndex = 0;
    quoteId;
    quoteName;
    quoteMessage;
    @track quoteStep = 'edit';  
    @track estimateNotes = '';
    @api logger = getLogger();
   
    @track engineState = {
        quote: { products: [] }
    };

    // Memoized derived state — refreshed only when the engine notifies a state change.
    _visibleProducts = [];
    _previewData = null;
    _nestedPreview = [];
    _distributionPreview = [];
    _selectedAccount = null;
    @track _isMobile = false;
    _onResize;

    _refreshDerived() {
        const products = this.engineState?.quote?.products || [];
        this._visibleProducts = products.filter(p => p.allowDistribution !== false);

        if (this.engine) {
            this._previewData = this.engine.getQuotePreview();
            this._nestedPreview = this.engine.getNestedPreview();
            this._distributionPreview = this.engine.getDistributionPreview();

            const account = this.engine.getAccount?.();
            this._selectedAccount = account?.accountId
                ? {
                    name: account.name || '',
                    contactName: account.billToContactName || '',
                    franchise: account.franchiseName || '',
                    owner: account.ownerName || '',
                    accountId: account.accountId || ''
                }
                : null;
        }
    }

    get visibleProducts() {
        return this._visibleProducts;
    }

    /* ================= GETTERS ================= */

    get engineReady() {
        return this._visibleProducts.length > 0;
    }

    get showPreviousFromPreview() {
        return this.visibleProducts.length > 0;
    }

    get currentProduct() {
        return this.visibleProducts[this.currentProductIndex] || null;
        /*
        const p = this.visibleProducts[this.currentProductIndex];

        return p
            ? {
                ...p,
                mailings: (p.mailings || []).map(m => ({
                    ...m,
                    versions: (m.versions || []).map(v => ({ ...v }))
                }))
            }
            : null;
            */
    }

    get isFirstProduct() {
        return this.currentProductIndex === 0 || !this.visibleProducts.length;
    }

    get isLastProduct() {
        return !this.visibleProducts.length || 
           this.currentProductIndex === (this.visibleProducts.length - 1);
    }

    get isPreviewStep() {
        return this.quoteStep === 'preview';
    }

    get isEditStep() {
        return this.quoteStep === 'edit';
    }

    get isCancelStep() {
        return this.quoteStep === 'cancel';
    }

    get isSuccessStep() {
        return this.quoteStep === 'success';
    }

    get hasSingleProduct() {
        return this.visibleProducts.length === 1;
    }

    get disablePrevious() {
        return this.isFirstProduct || this.hasSingleProduct;
    }

    get progressValue() {
        const total = this._visibleProducts.length;
        if (!total) return 0;
        const idx = Math.min(Math.max(this.currentProductIndex, 0), total - 1);
        return ((idx + 1) / total) * 100;
    }

    get progressLabel() {
        if (!this.visibleProducts.length) return '';

        return `Product ${this.currentProductIndex + 1} of ${this.visibleProducts.length}`;
    }

    get nextButtonLabel() {
        if(this.isMobile){
            return this.isLastProduct ? 'Preview' : 'Next';
        } else {
            return this.isLastProduct ? 'Preview Quote' : 'Next Product';
        }
    }

    get selectedAccount() {
        return this._selectedAccount;
    }

    get previewData() {
        return this._previewData || {
            productQuoteDetails: [],
            pricingSummary: {
                subtotal: '0.00',
                processingHandling: '0.00',
                surcharge: '0.00',
                tax: '0.00',
                total: '0.00'
            }
        };
    }

    get distributionPreview() {
        return this._distributionPreview;
    }

    get nestedPreview() {
        return this._nestedPreview;
    }

    get productQuoteDetails() {
        return this.previewData.productQuoteDetails;
    }

    get subtotal() {
        return this.previewData.pricingSummary.subtotal;
    }

    get processingHandling() {
        return this.previewData.pricingSummary.processingHandling;
    }

    get surcharge() {
        return this.previewData.pricingSummary.surcharge;
    }

    get tax() {
        return this.previewData.pricingSummary.tax;
    }

    get total() {
        return this.previewData.pricingSummary.total;
    }

    get isMobile() {
        return this._isMobile;
    }

    get previousLabel() {
        return this.isMobile ? 'Previous' : 'Previous Product';
    }

    get cancelLabel(){
        return this.isMobile ? 'Cancel' : 'Cancel Quote';
    }


    /* ================= LIFECYCLE ================= */
    connectedCallback() {
        this._isMobile = window.innerWidth < 768;
        this._onResize = () => {
            const next = window.innerWidth < 768;
            if (next !== this._isMobile) this._isMobile = next;
        };
        window.addEventListener('resize', this._onResize);

        // Populate caches before first render so template reads (e.g.
        // {selectedAccount.name}) don't hit null. Parent hydrates the engine
        // with the account before mounting this component.
        this._refreshDerived();
    }

    disconnectedCallback() { 
        if (this._onResize) {
            window.removeEventListener('resize', this._onResize);
            this._onResize = null;
        }
        if (this._engineListener && this.engine?.unsubscribe) {
            this.engine.unsubscribe(this._engineListener);
            this._engineListener = null;
        }
    }

    renderedCallback() {
        if (this.quoteInitializationComplete) return;

        if (!this.items?.length || !this.engine) return;

        this.quoteInitializationComplete = true;

        this.engine.initializeFromEstimate(this.items);
        this.engine.setActiveProduct(0);

        //  INITIAL STATE
        this.engineState = this.engine.getState();
        this._refreshDerived();

        // Nothing to distribute → skip the edit step and jump straight to preview.
        // Pricing was already populated from the estimate cart, so the preview
        // can render without an engine recalculation.
        const totalProducts = this.engineState?.quote?.products?.length || 0;
        if (totalProducts > 0 && !this._visibleProducts.length) {
            this.quoteStep = 'preview';
        }

        //  SUBSCRIBE
        this._engineListener = (state) => {
            this.engineState = { ...state }; // reactive update
            this._refreshDerived();

            // once pricing is available, go to preview
            if (this.isBuildingPreview && this.engine.mailingPricing?.length) {
                this.isBuildingPreview = false;
                this.quoteStep = 'preview';
            }
        };
        this.engine.subscribe(this._engineListener);
    }


    /* ================= EVENT HANDLERS ================= */

    handleMailingChange(event) {

        const { productKey, mailings } = event.detail;

        this.engine.updateMailings(productKey, mailings);

    }


    handleSubmitQuote() {

        if (!this.engine) return;
        if (this.isSubmitting) return;

        const cartItems = this.engine.getQuote();

        if (!cartItems?.length) {
            console.warn('No products in quote');
            return;
        }

        if (!this.selectedAccount?.accountId) {

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Missing Account',
                    message: 'Please select an account before submitting.',
                    variant: 'warning'
                })
            );
            return;
        }

        this.isSubmitting = true;

        console.log('Submitting Quote:', JSON.stringify(cartItems), this.selectedAccount.accountId); 

        createQuote({
            cartItems: cartItems,
            accountId: this.selectedAccount.accountId
        })
        .then(result => {

            console.log('Quote Response:', result);

            // HANDLE STRING ERRORS FROM APEX 
            if (typeof result === 'string' && result.trim().startsWith('Error')) {

                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Quote Failed',
                        message: result,
                        variant: 'error'
                    })
                );

                this.logger.setScenario('Pricing Estimator Quote Failure');
                this.logger
                    .info('For Account: ' , this.selectedAccount.accountId , ' from Cart: ' , JSON.stringify(cartItems))
                    .addTag('Pricing Estimator')
                    .addTag('LWC-SessionId: ' , this.sessionId)  
                this.logger.saveLog(); 

                return; // stop execution, don't treat as success
            }

            this.quoteMessage = result;  

            /* Extract Quote Name (first token) */
            const quoteNameMatch = result.match(/^(\S+)/);

            /* Extract Quote Id */
            const idMatch = result.match(/Id:\s*([a-zA-Z0-9]+)/);

            if (quoteNameMatch) {
                this.quoteName = quoteNameMatch[1];
            }

            if (idMatch) {
                this.quoteId = idMatch[1]; 
            }

            this.logger.setScenario('Pricing Estimator Quote Success');
            this.logger
                .info('Quote Created: ' , this.quoteId , ' for Account: ' , this.selectedAccount.accountId , ' from Cart: ' , JSON.stringify(cartItems))
                .addTag('Pricing Estimator')
                .addTag('LWC-SessionId: ' , this.sessionId)  
            this.logger.saveLog(); 

            this.quoteStep = 'success';  // switch screen
            this.isCpqBuilding = true;

            // Give CPQ ~10s to finish building, then unlock the "View in Salesforce" button
            // Adjust timing to match your org's observed CPQ build time
            setTimeout(() => {
                this.isCpqBuilding = false;
            }, 10000);


        })
        .catch(error => {

            console.error('Quote Creation Error:', error);

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Quote Failed',
                    message: error.body?.message || 'Unexpected error',
                    variant: 'error'
                })
            );

            this.logger.setScenario('Pricing Estimator Quote Failure');
            this.logger
                .info('For Account: ' , this.selectedAccount.accountId , ' from Cart: ' , JSON.stringify(cartItems))
                .addTag('Pricing Estimator')
                .addTag('LWC-SessionId: ' , this.sessionId)  
            this.logger.saveLog(); 

        })
        .finally(() => {
            this.isSubmitting = false;
        });
    }


    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleViewQuote() {
        window.open(`/lightning/r/Quote/${this.quoteId}/view`, '_blank');
    }


    handleBackToEstimate() {
        this.quoteStep = 'cancel';
        this.handleCancel(); // reset to estimate screen, or could just toggle screen without resetting state
    }


    handleEngineUpdate() {
        this.product = this.engine.getActiveProduct(); 
    }

 
    handleNext() {
        console.log('Next or Preview clicked. isLastProduct:', this.isLastProduct);

        //check for unsaved changes before navigating away from product
        if (!this.engine.canProceed('You have unsaved NTAs. Discard changes and continue?')) {
            return;
        }

        //const products = this.engine.quote?.products || [];
        const products = this.visibleProducts || [];

        console.log('PRODUCT COUNT:', products.length);

        if (!this.isLastProduct) {

            const nextIndex = this.currentProductIndex + 1;

            if (!products[nextIndex]) {
                console.warn('No product at index:', nextIndex);
                return;
            }

            this.currentProductIndex = nextIndex;

            this.engine.setActiveProduct(this.currentProductIndex);
            this.engine.notify();
        }
    }

    handlePrevious() {
        if (!this.isFirstProduct) {
            if (!this.engine.canProceed('You have unsaved NTAs. Discard changes and continue?')) {
                return;
            }
            this.currentProductIndex--;
            this.engine.setActiveProduct(this.currentProductIndex);
            this.engine.notify();
        }
    }

    handleNextOrReview() {
        console.log('Next or Preview clicked. isLastProduct:', this.isLastProduct);

        if (this.isLastProduct) {
            if (!this.engine.canProceed('You have unsaved NTAs. Discard changes and continue?')) {
                return;
            }
            this.isBuildingPreview = true;
            this.dispatchEvent(new CustomEvent('recalculatefromengine'));

        } else {
            this.handleNext();
        }
    }

    handleBackFromPreview() {

        //  If no distributable products → go all the way back
        if (!this.visibleProducts.length) {
            this.handleCancel(); // bubbles to account select
            return;
        }

        //  Otherwise go back to last product
        this.quoteStep = 'edit';

        this.currentProductIndex = this.visibleProducts.length - 1;
        this.normalizeIndex();
        this.engine.setActiveProduct(this.currentProductIndex);

    }

    handleEditProducts(event) {
        const index = Number(event.currentTarget.dataset.index);

        if (!Number.isNaN(index)) {
            this.currentProductIndex = index;
            this.normalizeIndex();
            this.engine.setActiveProduct(this.currentProductIndex);
        }

        this.quoteStep = 'edit';
    }


    normalizeIndex() {
        const total = this.visibleProducts.length;

        if (!total) {
            this.currentProductIndex = 0;
            return;
        }

        if (this.currentProductIndex >= total) {
            this.currentProductIndex = total - 1;
        }

        if (this.currentProductIndex < 0) {
            this.currentProductIndex = 0;
        }
    }

    /*
    handleNotesChange(event) {
        this.estimateNotes = event.target.value;
    }
*/
}