import { LightningElement, api, track } from 'lwc';
import getMarketsJobNtas from '@salesforce/apex/PricingAppController.getMarketsJobNTAs'; 
    //pass product code returns eligible markets 
    //pass product code and market returns job + jobNTAs

export default class LwcPricingAppQuoteProductPanel extends LightningElement {

    @track _refreshKey = 0;
    _engine;
    _didLoadMarkets = false;   
    _lastProductKey;
    _lastVersionCount; 
    @track loadingMarkets = false;
    @track marketsLoaded = false; 
    
    @api
    set engine(value) {
        if (this._engine === value) return;
 
        if (this._engine && this._engineListener) {
            this._engine.unsubscribe?.(this._engineListener);
            this._engineListener = null;
        }

        this._engine = value;
        if (!value) return;

        console.log('Engine set in ProductPanel');

        const listener = () => { 
            this._refreshKey++; // force rerender
            this.handleEngineUpdate();
        };
        this._engineListener = listener;
        value.subscribe(listener);

        Promise.resolve().then(() => {
            this._refreshKey++;
            this.handleEngineUpdate();
        });
    }

    get engine() {
        return this._engine;
    }

    disconnectedCallback() {
        if (this._engine && this._engineListener) {
            this._engine.unsubscribe?.(this._engineListener);
            this._engineListener = null;
        }
    }
   

    // ================= Getters =================    
    
    get product() {
        this._refreshKey; // makes getter reactive
        return this.engine?.getActiveProduct();
    }
 
    get marketJobs() {
        console.log('getter markets:', this.product?.productCode, this.engine?.marketStore);
        if (!this.product?.productCode) return [];

        return this.engine?.marketStore?.marketsByProduct?.[this.product.productCode] || [];
    }

    get hasMarkets() {
        if (this.loadingMarkets) return true; // allow UI to render spinner

        const markets =
            this.engine?.marketStore?.marketsByProduct?.[this.product?.productCode];

        return !!(markets && markets.length);
    }


    // ================= LIFECYCLE =================   

    renderedCallback() {
        console.log('renderedCallback fired');
         console.log(
            'PANEL VIEW:',
            this.product?.key,
            'versions:',
            this.product?.mailings?.[0]?.versions?.length
        );

        if (!this.engine) {
            console.log('no engine');
            return;
        }

        const product = this.product; 

        console.log('product:', product);
        console.log('product.key:', product?.key);

        if (product?.key === undefined || product?.key === null) {
            console.log('no product key');
            return;
        }

        const store = this.engine.marketStore;
        
    }

    // ================= Handlers =================

    handleEngineUpdate() {
        const product = this.product;

        if (!product) return;

        const versionCount =
            product?.mailings?.[0]?.versions?.length || 0;

        if (
            this._lastProductKey !== product.key ||
            this._lastVersionCount !== versionCount
        ) {
            console.log(
                ' PRODUCT OR VERSION CHANGED:',
                product.key,
                'versions:',
                versionCount
            );

            this._lastProductKey = product.key;
            this._lastVersionCount = versionCount;

            this.resetState?.();
            this.loadMarkets();
        }
    }

    loadMarkets() {
        
        const product = this.product;
        console.log('loadMarkets called for:', product.key);
        if (!product?.productCode) return;

        if (!this.engine.marketStore) {
            this.engine.marketStore = {
                marketsByProduct: {},
                jobsByMarketProduct: {},
                ntasByJob: {}
            };
        }

        const store = this.engine.marketStore;

        if (store.marketsByProduct?.[product.productCode]?.length) {
            console.log('USING CACHED MARKETS');
            this.marketsLoaded = true;
            return;
        }

        this.loadingMarkets = true;

        getMarketsJobNtas({
            ProductCode: product.productCode,
            franchiseId: null
        })
        .then(result => {
            console.log('SETTING MARKETS FOR CODE:', product.productCode);
            console.log('RESULT LENGTH:', (result || []).length);

            store.marketsByProduct[product.productCode] = result || [];

            // preload jobs
            (result || []).forEach(wrapper => {
                const key = `${product.productCode}_${wrapper.franchiseId}`;
                store.jobsByMarketProduct[key] = (wrapper.jobs || []).map(j => ({
                    ...j,
                    _isPreview: true
                }));
            });

            this.engine.marketStore = { ...store };

            this.marketsLoaded = true;

        })
        .finally(() => {
            this.loadingMarkets = false;
        });
    }

    handleMailingUpdate(event) {
        this.dispatchEvent(new CustomEvent('mailingchange', {
            detail: {
                productKey: this.product.key,
                mailings: event.detail.mailings
            }
        }));
    }


}