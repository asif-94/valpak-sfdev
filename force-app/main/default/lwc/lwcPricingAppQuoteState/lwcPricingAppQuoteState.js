// ===== Cycle Helpers (LOCAL to this file) =====

const CYCLE_STEP = 10;
const MAX_CYCLE_GAP = 4;
const VARIANCE = CYCLE_STEP * MAX_CYCLE_GAP; // 40 

function getSelectedYear(distributions) {
    distributions = distributions || [];
 
    const years = distributions
        .map(d => d.year)
        .filter(y => y !== undefined);

    const uniqueYears = [...new Set(years)];

    return uniqueYears.length === 1 ? uniqueYears[0] : null;
}

function isSameYear(job, selectedYear) { 
    if (!selectedYear) return true;
    return job.ZVP_MP_YEAR__c === selectedYear;
}

function getMinMaxCycles(distributions) {
    distributions = distributions || [];

    const cycles = distributions
        .map(d => d.cycle)
        .filter(c => c !== undefined);

    if (!cycles.length) { 
        return { min: null, max: null };
    }

    return {
        min: Math.min(...cycles),
        max: Math.max(...cycles)
    };
}

function isWithinCycleWindow(cycle, min, max) {
    if (cycle === undefined) return false;
    if (min === null || max === null) return true;

    return (
        cycle >= (min - VARIANCE) &&
        cycle <= (max + VARIANCE)
    );
}

export default class LwcPricingAppQuoteState {

    /* ================= MASTER QUOTE ================= */

    quote = {
        accountId: null,
        sellingFranchiseId: null,
        internalNotes: null,
        products: []
    };

    /* UI STATE (critical for persistence) */

    uiState = {
        expandedMailings: {},     // { productKey : Set(mailingNumbers) }
        activeProductIndex: 0
    };

 //   jobsCache = {};

    marketStore = {
        marketsByProduct: {},
        jobsByMarketProduct: {},
        ntasByJob: {}
    };


    sellingFranchiseStore = {
        franchiseId: null
    };

    selectedAccountStore = {
        accountId: null,
        name: null,
        ownerName: null,
        billToContactName: null,
        franchiseName: null
    };

    listeners = [];
    mailingPricing = [];

    getState() {
        return {
            quote: this.quote
        };
    }

    /* ================= INITIALIZATION ================= */

    
    initializeFromEstimate(estimateItems) {
        console.log('ENGINE INIT:', JSON.stringify(estimateItems));

        try {
            const products = estimateItems.map((item, index) => {

                const mailingCount = item.mailings;

                const mailings = Array.from({ length: mailingCount }, (_, i) => ({
                    mailingNumber: i + 1,
                    versions: [
                        {
                            versionName: 'V1',
                            marketJobs: []
                        }
                    ]
                }));

                return {
                    key: index,
                    productName: item.product.productName,
                    productCode: item.product.productCode,
                    allowDistribution: item.product?.AllowDistribution === true,
                    allowVersions: item.product?.AllowVersions === true,
                    discount: item.discount,
                    quantity: item.quantity,
                    promotion: item.promotion,
                    unitPrice: item.unitPrice,
                    campaign: item.campaign,
                    totalPrice: item.totalPrice,
                    netTotal: item.netTotal,
                    surcharge: item.surcharge,
                    processAndHandling: item.processAndHandling,
                    mailingCount: mailingCount,
                    startDate: item.startDate,
                    mailings: mailings
                };
            });

            console.log('INITIALIZE FROM ESTIMATE: ', JSON.stringify(products));
            this.quote = {
                ...this.quote,
                products
            };
            console.log('FINAL QUOTE:', JSON.stringify(this.quote));

            this.notify();

        } catch (error) {

            console.error('ENGINE INIT FAILURE:', error);
        }
    }

    
    setAccount(account) {
        console.log('Engine received account: ' , JSON.stringify(account));
        this.quote.accountId = account.Id;
        this.quote = { ...this.quote };

        this.selectedAccountStore = {
            accountId: account.Id,
            name: account.Name,
            ownerName: account.Owner?.Name || '',
            billToContactName: account.blng__BillToContact__r?.Name || '',
            franchiseName: account.ZVP_Franchise__r?.Name || ''
        };
    }

    getAccount(){
        return this.selectedAccountStore;
    }
    
    setSellingFranchise(franchiseId) {

        console.log('ENGINE RECEIVED FRANCHISE:', franchiseId);

        this.quote = {
            ...this.quote,
            sellingFranchiseId: franchiseId   
        };

        this.sellingFranchiseStore = {
            franchiseId
        };

        this.notify({ type: 'franchise', franchiseId });

    }

    
    getSellingFranchiseStore() {
        return this.sellingFranchiseStore;
    }



    /* ================= PRODUCT NAVIGATION ================= */

    
    getProducts() {
        return this.quote.products || [];
    }

    
    setActiveProduct(index) {
        const eligibleProducts = (this.quote.products || []).filter(
            p => p.allowDistribution !== false
        );

        const safeIndex =
            index >= 0 && index < eligibleProducts.length
                ? index
                : 0;

        this.uiState = {
            ...this.uiState,
            activeProductIndex: safeIndex
        };

        this.notify();
    }

    
    getActiveProduct() {
        const index = this.uiState.activeProductIndex;
        //return this.quote.products?.[index] || null;
        const eligibleProducts = (this.quote.products || []).filter(
            p => p.allowDistribution !== false
        );

        return eligibleProducts[index] || null;
    }

    /* ================= DISTRIBUTION ================= */

    
    initializeMailings(productKey) {

        const products = [...this.quote.products];

        const productIndex = products.findIndex(p => p.key === productKey);
        if (productIndex === -1) return;

        const product = { ...products[productIndex] };

        if (product.mailings.length) return;

        const mailingCount = product.mailingCount;
        console.log('mailingCount: ' , mailingCount);


        product.mailings = Array.from({ length: mailingCount }, (_, i) => ({
            mailingNumber: i + 1,
            versions: [
                {
                    versionName: 'V1',
                    id: crypto.randomUUID(),
                    marketJobs: []
                }
            ]
        }));
        
        products[productIndex] = product;

        this.quote = {
            ...this.quote,
            products
        };
    }


    
    updateMailings(productKey, mailings) {

        const product = this.quote.products.find(p => p.key === productKey);

        if (product) {
            product.mailings = mailings;
            this.quote = { ...this.quote };
        }
    }


    /* ================= VERSION MANAGEMENT ================= */

    
    addVersion(productKey, mailingNumber) {
        console.log('addversion from engine: ', productKey, mailingNumber);

        const products = [...this.quote.products];

        const productIndex = products.findIndex(p => p.key === productKey);
        if (productIndex === -1) return;
        console.log(
            'PRODUCT INDEX FOUND:',
            productIndex,
            'KEY:',
            productKey
        );

        console.log(
            'PRODUCTS BEFORE:',
            this.quote.products.map(p => p.key)
        );

        const product = { ...products[productIndex] };

        const mailings = [...product.mailings];
        const mailingIndex = mailings.findIndex(m => m.mailingNumber === mailingNumber);
        if (mailingIndex === -1) return;

        const mailing = { ...mailings[mailingIndex] };

        const versions = [...mailing.versions];
        console.log('BEFORE ADD versions:', versions.length);

        const newVersionNumber = versions.length + 1;

        const newVersion = {
            versionName: `V${newVersionNumber}`,
            id: crypto.randomUUID(),
            marketJobs: []
        };

        const updatedVersions = [...versions, newVersion];
        console.log('AFTER ADD versions:', updatedVersions.length);

        const newMailing = {
            ...mailing,
            versions: [...updatedVersions]   // new reference
        };

        const newMailings = [...mailings];
        newMailings[mailingIndex] = newMailing;

        const newProduct = {
            ...product,
            mailings: newMailings
        };

        const newProducts = [...products];
        newProducts[productIndex] = newProduct;

        this.quote = JSON.parse(JSON.stringify({
            ...this.quote,
            products: newProducts
        }));

        
       
        this.notify({ mailingNumber });
    }

    
    deleteVersion(productKey, mailingNumber, versionIndex) {

        console.log('Delete Version Called with:', { productKey, mailingNumber, versionIndex });

        const product = this.quote.products.find(
            p => p.key === productKey
        );

        if (!product) return;

        const mailing = product.mailings.find(
            m => m.mailingNumber === mailingNumber
        );

        console.log('Mailing to delete version from found:', mailing);
        if (!mailing) return;

        const versions = mailing.versions || [];

        console.log('Versions to delete from found:', versions);

        if (versions.length <= 1) {
            return; // never delete last version
        }

        versions.splice(versionIndex, 1);

        console.log('Versions after deletion:', versions);

        // Check if all version names match Vn pattern
        const allDefaultNames = versions.every(v =>
            /^V\d+$/.test(v.versionName)
        );

        if (allDefaultNames) {

            mailing.versions = versions.map((v, i) => ({
                ...v,
                versionName: `V${i + 1}`
            }));

        } else {

            // preserve user custom names
            mailing.versions = [...versions];

        }

        this.notify({ mailingNumber });
    }

    
    renameVersion(productKey, mailingNumber, versionIndex, newName) {
        if (!newName || !newName.trim()) {
            return;
        }

        const products = [...this.quote.products];

        const productIndex = products.findIndex(p => p.key === productKey);
        if (productIndex === -1) return;

        const product = { ...products[productIndex] };

        const mailings = [...product.mailings];
        const mailingIndex = mailings.findIndex(
            m => m.mailingNumber === mailingNumber
        );
        if (mailingIndex === -1) return;

        const mailing = { ...mailings[mailingIndex] };

        const versions = [...mailing.versions];
        const version = {
            ...versions[versionIndex],
            versionName: newName.trim()
        };

        versions[versionIndex] = version;
        mailing.versions = versions;
        mailings[mailingIndex] = mailing;
        product.mailings = mailings;
        products[productIndex] = product;

        this.quote = {
            ...this.quote,
            products
        };

        console.log('Version renamed:', version);

        this.notify({ mailingNumber });
    }

    /* ================= MARKET / JOB / NTA ================= */

    async loadMarkets(product) {

        const productCode = product.productCode;
        if (!productCode) return;

        if (!this.marketStore) {
            this.marketStore = {
                marketsByProduct: {},
                jobsByMarketProduct: {}
            };
        }

        //  already loaded
        if (this.marketStore.marketsByProduct[productCode]?.length) {
            return;
        }

        const result = await getMarketsJobNtas({
            ProductCode: productCode,
            franchiseId: null
        });

        this.marketStore.marketsByProduct[productCode] = result || [];

        // preload jobs
        (result || []).forEach(wrapper => {
            const key = `${productCode}_${wrapper.franchiseId}`;
            this.marketStore.jobsByMarketProduct[key] = wrapper.jobs || [];
        });

        this.notify('marketsLoaded');
    }


    setJobs(product, franchiseId, jobs) {

        if (!product?.productCode) return [];

        const key = `${product.productCode}_${franchiseId}`;

        const store = this.marketStore || {
            marketsByProduct: {},
            jobsByMarketProduct: {}
        };

        const cleanJobs = (jobs || []).map(j => ({
            ...j,
            _isPreview: false
        }));

        store.jobsByMarketProduct[key] = cleanJobs;

        this.marketStore = { ...store };

        console.log('ENGINE STORED JOBS:', key, cleanJobs.length);

        this.notify('jobsLoaded');
    }

    getJobs(product, franchiseId) {

        if (!product?.productCode) return [];

        const key = `${product.productCode}_${franchiseId}`;

        return this.marketStore?.jobsByMarketProduct?.[key] || [];
    }

    addMarketJob(productKey, mailingNumber, versionIndex, marketJobData) {

        const product = this.quote.products.find(p => p.key === productKey);
        if (!product) return;

        const mailing = product.mailings.find(m => m.mailingNumber === mailingNumber);
        if (!mailing) return;

        mailing.versions[versionIndex].marketJobs.push({
            ...marketJobData,
            ntas: []
        });

        this.quote = { ...this.quote };
        this.notify({ mailingNumber });
    }

    
    isFranchiseUsedInMailing(productKey, mailingNumber, franchiseId) {

        const product = this.quote.products.find(p => p.key === productKey);
        if (!product) return false;

        const mailing = product.mailings.find(m => m.mailingNumber === mailingNumber);
        if (!mailing) return false;

        return mailing.versions.some(version =>
            version.marketJobs.some(mj =>
                mj.franchiseId === franchiseId
            )
        );
    }

   

    removeDistribution(productKey, mailingNumber, versionIndex, distributionIndex) {
        console.log('engine removeDistribution');
        try{
            const products = [...this.quote.products];

            const productIndex = products.findIndex(p => p.key === productKey);
            if (productIndex === -1) return;

            const product = { ...products[productIndex] };

            const mailings = [...product.mailings];
            const mailingIndex = mailings.findIndex(m => m.mailingNumber === mailingNumber);
            if (mailingIndex === -1) return;

            const mailing = { ...mailings[mailingIndex] };

            const versions = [...mailing.versions];
            const version = { ...versions[versionIndex] };

            const current = version.marketJobs || [];

            const marketJobs = current.filter((_, i) => i !== distributionIndex);

            version.marketJobs = marketJobs;
            versions[versionIndex] = version;
            mailing.versions = versions;
            mailings[mailingIndex] = mailing;
            product.mailings = mailings;
            products[productIndex] = product;

            this.quote = {
                ...this.quote,
                products
            };
            console.log('QUOTE AFTER DELETE', JSON.parse(JSON.stringify(this.quote)));

            Promise.resolve().then(() => {
                this.notify({ mailingNumber });
            });
        } catch (e) {
            console.error('REMOVE DISTRIBUTION CRASH:', e);
        }
    }
        

    upsertDistribution(productKey, mailingNumber, versionIndex, market, ntas) {

        console.log('upsertDistribution');
        const product = this.quote.products.find(p => p.key === productKey);
        if (!product) return;

        const mailing = product.mailings.find(m => m.mailingNumber === mailingNumber);
        if (!mailing) return;

        const version = mailing.versions[versionIndex];
        if (!version) return;

        const existingIndex = version.marketJobs.findIndex(
            m =>
                String(m.franchiseId) === String(market.franchiseId) &&
                String(m.jobId) === String(market.jobId) &&
                String(m.versionId) === String(version.id)
        );

        const newEntry = {
            ...market,
            cycle: market.cycle,
            year: market.year,
            ntas,
            versionId: version.id
        };

        const current = version.marketJobs || [];

        let updatedMarketJobs;

        if (existingIndex >= 0) {
            updatedMarketJobs = current.map((m, i) =>
                i === existingIndex ? newEntry : m
            );
        } else {
            updatedMarketJobs = [...current, newEntry];
        }

        const updatedVersion = {
            ...version,
            marketJobs: updatedMarketJobs
        };

        const updatedVersions = [...mailing.versions];
        updatedVersions[versionIndex] = updatedVersion;

        const updatedMailing = {
            ...mailing,
            versions: updatedVersions
        };

        const updatedMailings = product.mailings.map(m =>
            m.mailingNumber === mailingNumber ? updatedMailing : m
        );

        const updatedProduct = {
            ...product,
            mailings: updatedMailings
        };

        this.quote = {
            ...this.quote,
            products: this.quote.products.map(p =>
                p.key === productKey ? updatedProduct : p
            )
        };

        this.notify({ mailingNumber });

    }


    getDistributions(productKey, mailingNumber, versionIndex) {

        const product = this.quote.products.find(p => p.key === productKey);
        if (!product) return [];

        const mailing = product.mailings.find(m => m.mailingNumber === mailingNumber);
        if (!mailing) return [];

        const version = mailing.versions[versionIndex];
        if (!version) return [];

        return version.marketJobs || [];
    }

    getDistributionByMarket(productKey, mailingNumber, versionIndex, franchiseId) {

        const distributions = this.getDistributions(
            productKey,
            mailingNumber,
            versionIndex
        );

        return distributions.find(d => d.franchiseId === franchiseId);
    }

    isJobSelectable(productKey, mailingNumber, versionIndex, franchiseId, job) {
      //  console.log('isJobSelectable', productKey, mailingNumber, versionIndex, franchiseId, job);

        const product = this.quote.products.find(p => p.key === productKey);
        if (!product){ 
          //  console.log('no product found');
            return false;
        }

        const mailing = product.mailings.find(m => m.mailingNumber === mailingNumber);
        if (!mailing){
          //  console.log('no mailing found');
            return false;
        }

        const allDistributions = (mailing.versions || [])
            .flatMap(v => v.marketJobs || []);

        // Rule 1: one job per market per version
        const currentVersion = mailing.versions[versionIndex];

        const existingForMarket = (currentVersion?.marketJobs || []).find(
            d => d.franchiseId === franchiseId
        );

        if (existingForMarket && existingForMarket.jobId !== job.Id) {
          //  console.log('job already exists for this market');
            return false;
        }
 
        // NEW: enforce same year
        const selectedYear = getSelectedYear(allDistributions);

        if (!isSameYear(job, selectedYear)) {
          //  console.log('job year does not match selected year');
            return false;
        }

        // NEW: correct cycle window
        const { min, max } = getMinMaxCycles(allDistributions);

        if (!isWithinCycleWindow(job.ZVP_MP_CYCLE__c, min, max)) {
          //  console.log('job cycle does not match cycle window');
            return false;
        }

        return true;
    }


    /* ================= COPY LOGIC ================= */

    
    copyFromPreviousMailing(productKey, mailingNumber) {

        const product = this.quote.products.find(p => p.key === productKey);
        if (!product) return;

        if (mailingNumber <= 1) return;

        const source = product.mailings.find(m => m.mailingNumber === mailingNumber - 1);
        const target = product.mailings.find(m => m.mailingNumber === mailingNumber);

        if (!source || !target) return;

        target.versions = source.versions.map(version => {

            const newMarketJobs = (version.marketJobs || []).map(mj => {

                const nextJob = this.findNextValidJobForMarket(
                    product,
                    mailingNumber,
                    mj.franchiseId,
                    mj.cycle,
                    mj.year,
                    product.productCode
                );

                return {
                    ...mj,
                    jobId: nextJob?.Id || mj.jobId,
                    jobName: nextJob?.Name || mj.jobName,
                    mailDate: nextJob?.ZVP_MailDate__c
                        ? new Date(nextJob.ZVP_MailDate__c).toLocaleDateString('en-US')
                        : mj.mailDate,
                    cycle: nextJob?.ZVP_MP_CYCLE__c || mj.cycle,
                    year: nextJob?.ZVP_MP_YEAR__c || mj.year
                };
            });

            return {
                ...version,
                marketJobs: newMarketJobs
            };
        });

        this.quote = { ...this.quote };
    }

    findNextValidJobForMarket(product, mailingNumber, franchiseId, currentJob, productCode) {

        const key = productCode + '_' + franchiseId;
        const jobs = this.marketStore.jobsByMarketProduct[key] || [];

        if (!jobs.length) return null;

        const targetMailing = product.mailings.find(m => m.mailingNumber === mailingNumber);

        const allDistributions = (targetMailing.versions || [])
            .flatMap(v => v.marketJobs || []);

        // NEW: enforce same year
        const selectedYear = getSelectedYear(allDistributions);

        const filteredJobs = selectedYear
            ? jobs.filter(j => j.ZVP_MP_YEAR__c === selectedYear)
            : jobs;

        if (!filteredJobs.length) return null;

        const { min, max } = getMinMaxCycles(allDistributions);

        const currentCycle = currentJob.ZVP_MP_CYCLE__c;

        // Sort within same year (safe now)
        const sorted = [...filteredJobs].sort(
            (a, b) => (a.ZVP_MP_CYCLE__c || 0) - (b.ZVP_MP_CYCLE__c || 0)
        );

        // PRIMARY: next valid
        const nextValid = sorted.find(j => {
            const cycle = j.ZVP_MP_CYCLE__c;

            return (
                cycle > currentCycle &&
                isWithinCycleWindow(cycle, min, max)
            );
        });

        if (nextValid) return nextValid;

        console.warn('Falling back to relaxed cycle for market:', franchiseId);

        // FALLBACK 1
        const relaxed = sorted.find(j =>
            j.ZVP_MP_CYCLE__c >= currentCycle
        );

        if (relaxed) return relaxed;

        // FALLBACK 2
        return sorted[sorted.length - 1] || null;
    }



    /* ================= FINAL PAYLOAD ================= */
    setMailingPricing(pricingRows) {
        this.mailingPricing = pricingRows || [];
    }

    getMailingPricing(productKey, mailingNumber) {
        if (!this.mailingPricing?.length) return null;

        // each row = 1 mailing
        const row = this.mailingPricing.find(r =>
            r.key === productKey &&
            r.mailingNumber === mailingNumber
        );

        if (!row) return null;

        return {
            subtotal: this.formatCurrency(row.netTotal),
            processingHandling: this.formatCurrency(row.processAndHandling),
            surcharge: this.formatCurrency(row.surcharge),
            total: this.formatCurrency(
                Number(row.netTotal || 0) +
                Number(row.processAndHandling || 0) +
                Number(row.surcharge || 0)
            )
        };
    }


    getQuotePreview() {
        const products = this.getProducts() || [];

        const productQuoteDetails = products.map((product, index) => ({
            productIndex: index,
            productName: product.productName,
            sku: product.productCode,
            numberOfMailings: product.mailingCount,
            discount: product.discount ?? 0,
            totalPrice: this.formatCurrency(product.totalPrice)
        }));

        const pricingRows = this.mailingPricing || [];

        const subtotalNumber = pricingRows.reduce((sum, row) =>
            sum + Number(row.netTotal || 0), 0
        );

        const processingHandlingNumber = pricingRows.reduce((sum, row) =>
            sum + Number(row.processAndHandling || 0), 0
        );

        const surchargeNumber = pricingRows.reduce((sum, row) =>
            sum + Number(row.surcharge || 0), 0
        );

        const taxNumber = 0;

        const totalNumber =
            subtotalNumber +
            processingHandlingNumber +
            surchargeNumber +
            taxNumber;

        return {
            productQuoteDetails,
            pricingSummary: {
                subtotal: this.formatCurrency(subtotalNumber),
                processingHandling: this.formatCurrency(processingHandlingNumber),
                surcharge: this.formatCurrency(surchargeNumber),
                tax: this.formatCurrency(taxNumber),
                total: this.formatCurrency(totalNumber)
            }
        };
    }



    getDistributionPreview() {

        const rows = [];

        (this.quote.products || []).forEach(product => {

            (product.mailings || []).forEach(mailing => {

                (mailing.versions || []).forEach(version => {

                    (version.marketJobs || []).forEach(marketJob => {

                        /* If NTAs exist -> show each */
                        if (marketJob.ntas?.length) {

                            marketJob.ntas.forEach(nta => {

                                rows.push({
                                    productName: product.productName,
                                    mailingNumber: mailing.mailingNumber,
                                    versionName: version.versionName,
                                    market: marketJob.marketName,
                                    job: marketJob.jobName,
                                    nta: nta.ntaName
                                });

                            });

                        }
                        else {

                            rows.push({
                                productName: product.productName,
                                mailingNumber: mailing.mailingNumber,
                                versionName: version.versionName,
                                market: marketJob.marketName,
                                job: marketJob.jobName,
                                nta: ''
                            });

                        }

                    });

                });

            });

        });

        return rows;

    }

    getNestedPreview() {

        const products = this.getProducts() || [];

        return products.map(product => {

            /* Products without distribution should not show mailings */
           /* if (product.allowDistribution === false) {

                return {
                    id: product.key,
                    productName: product.productName,
                    sku: product.productCode,
                    allowDistribution: false,
                    mailings: []
                };

            } */

            const mailings = (product.mailings || []).map(mailing => {

                let earliestDate = null;

                const versions = (mailing.versions || []).map(version => {

                    const distributions = [];

                    (version.marketJobs || []).forEach(marketJob => {

                        const ntaList = (marketJob.ntas || [])
                            .map(n => n.ntaName)
                            .sort((a,b)=>a.localeCompare(b))
                            .join(', ');

                        const mailDate = marketJob.mailDate || product.startDate;

                        if (mailDate) {
                            const d = new Date(mailDate);
                            if (!earliestDate || d < earliestDate) {
                                earliestDate = d;
                            }
                        }

                        distributions.push({
                            id: `${product.key}-${mailing.mailingNumber}-${version.versionName}-${marketJob.jobId}`,
                            display:
                                `${marketJob.marketName} - ${marketJob.jobName}` +
                                (mailDate ? ` [${new Date(mailDate).toLocaleDateString()}]` : '') +
                                (ntaList ? ` - ${ntaList}` : '')
                        });

                    });

                    return {
                        id: `${product.key}-${mailing.mailingNumber}-${version.versionName}`,
                        versionName: version.versionName,
                        distributions
                    };

                });

                const collapseVersions =
                    versions.length === 1 &&
                    versions[0].versionName === 'V1';

                const mailingDate =
                    earliestDate ? ` [${earliestDate.toLocaleDateString()}]` : '';

                const pricing = this.getMailingPricing(product.key, mailing.mailingNumber); 

                return {
                    id: `${product.key}-${mailing.mailingNumber}`,
                    mailingNumber: mailing.mailingNumber,
                    mailingDate,
                    collapseVersions,
                    versions,
                    distributions: collapseVersions ? versions[0].distributions : [],
                    pricing
                };

            }); 

            return {
                id: product.key,
                productName: product.productName,
                sku: product.productCode,
                allowDistribution: product.allowDistribution,
                mailings
            };

        });

    }

    getQuote() {

        const cartItems = [];

        (this.quote.products || []).forEach((product, index) => {

            (product.mailings || []).forEach(mailing => {

                let ntaQuantityTotal = 0;

                // Calculate NTA quantity sum first
                (mailing.versions || []).forEach(version => {
                    (version.marketJobs || []).forEach(marketJob => {

                        if (marketJob.ntas?.length) {
                            marketJob.ntas.forEach(nta => {
                                ntaQuantityTotal += Number(nta.qty || 0);
                            });
                        }

                    });
                });

                const finalQuantity = ntaQuantityTotal > 0
                    ? ntaQuantityTotal
                    : product.quantity;

                const mailingRow = {

                    //index: product.index,
                    index: index,
                   // productIndex: index,
                    key: product.key,
                    productCode: product.productCode,
                    //productName: product.productName,
                    numberofMailings: 1, //product.mailingCount,
                    mailingNumber: mailing.mailingNumber,
                    quantity: finalQuantity,
                   // unitPrice: product.unitPrice,
                    discountPer: product.discount,
                    campaign: product.campaign,
                    promotion: product.promotion,
                    startDate: product.startDate,

                    distribution: []
                };

                (mailing.versions || []).forEach(version => {

                    (version.marketJobs || []).forEach(marketJob => {

                        /* If NTAs exist → repeat version */
                        if (marketJob.ntas?.length) {

                            marketJob.ntas.forEach(nta => {

                                mailingRow.distribution.push({
                                    Version: version.versionName,
                                    jobNTAName: `${marketJob.jobName}-${nta.ntaName}` //may need tweak
                                });

                            });

                        }
                        /* No NTAs → still create entry?? */
                        else {

                            mailingRow.distribution.push({
                                Version: version.versionName,
                                jobNTAName: marketJob.jobName
                            });

                        }

                    });

                });

                cartItems.push(mailingRow);

            });

        });

        console.log('QUOTE PAYLOAD:', JSON.stringify(cartItems));

        return cartItems;
    }




    /* ================= SUBSCRIPTIONS  ================= */
    subscribe(listener) {
        this.listeners.push(listener);
    }

    unsubscribe(listener) {
        this.listeners = this.listeners.filter(l => l !== listener);
    }

    notify(change) { 
        console.log('ENGINE NOTIFY START');
            
         const payload = {
            quote: this.quote,
            change
        };

        this.listeners.forEach(listener => {
            try {
                listener(payload);
            } catch (e) {
                console.error(e);
            }
        });

        console.log('ENGINE NOTIFY END');

    }

    /* ================= GUARDS ================= */

    guards = new Set();

    registerGuard(fn) {
        this.guards.add(fn);
    }

    unregisterGuard(fn) {
        this.guards.delete(fn);
    }

    canProceed(message) {
        console.log('Running guards:', this.guards.size);
        for (const guard of this.guards) {
            try {
                const result = guard(message);

                if (result === false) {
                    return false; // block immediately
                }
            } catch (e) {
                console.error('Guard error:', e);
            }
        }

        return true;
    }


    formatCurrency(value) {
        return Number(value || 0).toLocaleString('en-US', {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        });
    }
}