import { LightningElement, track,api} from 'lwc';
import calculateRatesforCart from '@salesforce/apex/PricingAppController.calculateRatesforCart';
import getMarketsJobNtas from '@salesforce/apex/PricingAppController.getMarketsJobNTAs';
import USER_ID from '@salesforce/user/Id';
import { getLogger } from 'c/logger';
import FORM_FACTOR from '@salesforce/client/formFactor';
import PricingAppQuoteState from 'c/lwcPricingAppQuoteState';

/*
===========================================================
LWC COMPONENT HIERARCHY – PRICING ESTIMATOR
===========================================================  

c-lwc-pricing-app (Absolute Parent / Console Container)
│
├── c-lwc-pricing-app-product-selector
│     → Product search / cart additions 
│
├── c-lwc-pricing-app-estimate-builder 
│     → Estimate cart / quantity / pricing logic
|     → PDF download and email
│     → Emits: startquote including client selection
│
└── c-lwc-pricing-app-quote-builder (FULL SCREEN MODE)
      |   → Handles preview and finalization of quote
      │
      └── c-lwc-pricing-app-quote-product-panel
            │   → Product navigation and header
            |
            └── c-lwc-pricing-app-quote-mailing-panel
                  |   → Includes Copy from Previous Version button
                  │
                  |── c-lwc-pricing-app-quote-version-tabs
                  |
                  └── c-lwc-pricing-app-quote-distribution-selector
                          → Select mailing market, job, and NTAs


*/

export default class LwcPricingApp extends LightningElement {

  @track estimateItems = [];
  @track isloading = false;
  //@api logger;
  isRendered = false;
  hasLoggedRender = false;
  userId = USER_ID;
  logger = getLogger();
  @api sessionId= crypto.randomUUID();
  @track showQuoteBuilder = false;
  engine = new PricingAppQuoteState();

  // ================= Getters =================

  get deviceType() {
    if (FORM_FACTOR === 'Small') return 'MOBILE';

    // iPad detection (Salesforce treats it as Large)
    const isIPad =
        navigator.userAgent.includes('iPad') ||
        (navigator.userAgent.includes('Mac') && 'ontouchend' in document);

    if (isIPad) return 'TABLET';

    if (FORM_FACTOR === 'Medium') return 'TABLET';
    return 'DESKTOP';
  }

  get formFactor() {
    return FORM_FACTOR; // Small | Medium | Large
  }

  get itemsLength() {
    return this.estimateItems.length;
  }


  // ================= Lifecycle =================

  async connectedCallback(){
    this.logger.setScenario('Pricing Estimator Load');
    console.log('Log Starts here...');
 
    this.logger.info('Pricing app rendered')
      .addTag('Pricing Estimator')
      .addTag('DeviceType: ' , this.deviceType)
      .addTag('LWC-SessionId: ' , this.sessionId)
    this.logger.saveLog();
  }

  // ================= Handlers =================

  handleAddProduct(event) {
    const { product, quantity } = event.detail;

    // Get first line item (if exists)
    const firstItem = this.estimateItems?.length
      ? this.estimateItems[0]
      : null;

    const newItem = {
      product,
      quantity,
      mailings: 1,   
      discount: 0,   
      // Copy from first line item
      promotion: firstItem?.promotion || 'Standard',
      campaign: firstItem?.campaign || 'None',
      startDate: firstItem?.startDate || new Date(Date.now() + (10 * 24 * 60 * 60 * 1000)).toISOString().split('T')[0] //10 days from today

    
    };

    this.estimateItems = [...this.estimateItems, newItem];
    this.prefetchMarketsForProduct(product);
    this.recalculateCart(); //  Call Apex here
  }

  // Kick off market/job/NTA load as soon as a distributable product hits the
  // cart so the data is cached by the time the user reaches the distribution
  // screen. Cache is keyed by productCode (the fetched data depends only on
  // productCode + franchiseId, not on cart line identity) so duplicate cart
  // lines share the same fetch and remove/reorder/re-add all hit cache.
  prefetchMarketsForProduct(product) {
    if (!product?.AllowDistribution || !product?.productCode) return;
    if (!this.engine) return;

    if (!this.engine.marketStore) {
      this.engine.marketStore = {
        marketsByProduct: {},
        jobsByMarketProduct: {},
        ntasByJob: {}
      };
    }

    const store = this.engine.marketStore;
    if (store.marketsByProduct?.[product.productCode]?.length) return;

    getMarketsJobNtas({ ProductCode: product.productCode, franchiseId: null })
      .then(result => {
        store.marketsByProduct[product.productCode] = result || [];
        (result || []).forEach(wrapper => {
          const key = `${product.productCode}_${wrapper.franchiseId}`;
          store.jobsByMarketProduct[key] = (wrapper.jobs || []).map(j => ({
            ...j,
            _isPreview: true
          }));
        });
        this.engine.marketStore = { ...store };
      })
      .catch(err => {
        console.warn('Market prefetch failed for', product.productCode, err);
      });
  }

  handleRemoveItem(event) {
    const index = event.detail.index;
    this.estimateItems = this.estimateItems.filter((_, i) => i !== index);
  }

  handleUpdateQuantity(event) {
    const { index, quantity } = event.detail;
    const item = this.estimateItems[index];
    const unitPrice = this.calculatePrice(item.product.rate, quantity);
    const totalPrice = +(unitPrice * quantity).toFixed(2);

    const updated = {
      product: item.product,
      quantity,
      unitPrice,
      totalPrice,
    };

    this.estimateItems = [
      ...this.estimateItems.slice(0, index),
      updated,
      ...this.estimateItems.slice(index + 1),
    ];
      this.recalculateCart(); 
  }

  handleClearEstimate() {
    this.estimateItems = [];
  }

  handleUpdateEstimate(event) {
    this.estimateItems = event.detail.items;
    this.recalculateCart(); // call Apex with the updated array
  }

  recalculateCart() {
    if (!this.estimateItems.length) return;

    this.isloading = true; // show spinner
    const cartItems = this.estimateItems.map((item, idx) => ({
        index: idx, // row identity
        key: item.product.key,
        productCode: item.product.productCode,
        quantity: Number(item.quantity),
        numberofMailings: Number(item.mailings ?? 1),
        discountPer: Number(item.discount ?? 0),
        promotion: item.promotion || 'Standard',
        campaign: item.campaign || 'None',
        startDate: item.startDate 
    }));

    calculateRatesforCart({ cartItems, Action: 'Calculate', CartName: 'myOption1', recordId: null })
        .then(result => {
            console.log('Inputs', JSON.stringify(cartItems)); 
            console.log('Result from Apex', JSON.stringify(result));

            this.mailingPricing = result;
            this.engine.setMailingPricing(result);

            //  map back by index, NOT product key
            this.estimateItems = result.map(rc => {
                const orig = this.estimateItems[rc.index]; // 

                return {
                    ...orig,
                    unitPrice: rc.rate ?? 0,
                    totalPrice:
                        (rc.netTotal ?? 0) +
                        (rc.processAndHandling ?? 0) +
                        (rc.surcharge ?? 0),
                    grossTotal: rc.grossTotal ?? 0,
                    discountAmount: rc.discountAmount ?? 0,
                    netTotal: rc.netTotal ?? 0,
                    surcharge: rc.surcharge ?? 0,
                    processAndHandling: rc.processAndHandling ?? 0
                };
            });
        })
        .catch(err => {
            console.error('Failed to recalc cart', err);
        })
        .finally(() => {
            this.isloading = false; 
        });
  }

  handleRecalculateFromEngine() {
      this.recalculateFromEngine();
  }

  recalculateFromEngine() {
      console.log('handle recalculate from engine');
      if (!this.engine) return;

      const cartItems = this.engine.getQuote();
      if (!cartItems.length) return;

      this.isloading = true;

      calculateRatesforCart({
          cartItems,
          Action: 'Calculate',
          CartName: 'myOption1',
          recordId: null
      })
      .then(result => {
          console.log('CART ITEMS', JSON.stringify(cartItems));
          console.log('RESULT', JSON.stringify(result));

          this.engine.setMailingPricing(
              result.map((r, index) => ({
                  key: Number(r.key),
                  mailingNumber: cartItems[index].mailingNumber,
                  netTotal: r.netTotal || 0,
                  processAndHandling: r.processAndHandling || 0,
                  surcharge: r.surcharge || 0
              }))
          );

          this.engine.notify();
      })
      .catch(err => {
          console.error('Failed to recalc cart', err);
      })
      .finally(() => {
          this.isloading = false;
      });
  }

  handleStartQuote(event) {
    this.showQuoteBuilder = true;
  }

  handleCloseQuoteBuilder() {
      this.showQuoteBuilder = false;
  }


}