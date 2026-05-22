import { LightningElement, api, track } from 'lwc';
import getMarketsJobNtas from '@salesforce/apex/PricingAppController.getMarketsJobNTAs'; 
    //pass product code returns eligible markets 
    //pass product code and market returns job + jobNTAs

export default class LwcPricingAppQuoteDistributionSelector extends LightningElement {

    /* ================= API ================= */



    @api mailingNumber; 

    _activeVersionIndex;

    @api
    set activeVersionIndex(value) {
        const changed = this._activeVersionIndex !== value;

        if (changed && this.engine && !this.confirmDiscardChanges(
            'Switch version and discard NTAs?'
        )) {
            return;
        }

        this._activeVersionIndex = value;

        if (changed) {
            this.handleVersionChange();
        }
    }
    get activeVersionIndex() {
        return this._activeVersionIndex;
    }

    _engine;
    _marketJobs = [];

    @api
    set engine(value) {
        this._engine = value;

        if (!value) return;

        value.subscribe(() => {
            const p = value.getActiveProduct();
            if (!p || p.key === undefined) return;
            
          //  this._refreshKey++;
            this.handleEngineUpdate();
            Promise.resolve().then(() => {
                this.tryInitializeAll();
            });
        });
    }
    get engine() {
        return this._engine; 
    }

    @api
    set marketJobs(value) { 
        this._marketJobs = value || [];

        console.log(' marketJobs updated:', this._marketJobs.length);

        this.tryInitializeAll();
    }

    get marketJobs() {
        return this._marketJobs;
    }

    /* ================= LOCAL VARS ================= */

    @track selectedMarket = null;
    @track selectedJob = null;
    @track selectedNTAs = [];

    @track mode = 'create';
    @track editingIndex = null;
    @track pendingJobId = null;

    @track jobsForSelectedMarket = [];

    @track marketSearchKey = '';
    @track jobSearchKey = '';
    @track ntaSearchKey = '';
    @track bulkNTAInput = '';
    @track _lastProductKey;
    @track isDirty = false;

    /* ================= INIT ================= */

    isReadyToInitialize() {
        return (
            this.product?.key != null &&
            this.marketJobs?.length > 0 &&
            this.sellingFranchiseId
        );
    }

    tryInitializeAll() {
        if (!this.isReadyToInitialize()) return;

        console.log('INIT READY:', {
            product: this.product.key,
            markets: this.marketJobs.length,
            franchise: this.sellingFranchiseId
        });

        // If no market yet → auto select
        if (!this.selectedMarket?.franchiseId) {
            this.selectedMarket = null; // normalize
            this.tryAutoSelectMarket();
            return;
        }

        // If market exists but no jobs loaded → load them
        if (this.selectedMarket && !this.jobsForSelectedMarket.length) {
            this.loadMarketJobs(this.selectedMarket.franchiseId);
        }
    }

    connectedCallback() {
        this._guardFn = (message) => {
            if (!this.hasUnsavedChanges) return true;

            return window.confirm(
                message || 'You have unsaved NTAs. Continue?'
            );
        };

        this.engine?.registerGuard(this._guardFn);
    }

    disconnectedCallback() {
        this.engine?.unregisterGuard(this._guardFn);
    }


    /* ================= GETTERS ================= */

    get product() {
        return this.engine?.getActiveProduct();
    }

    get sellingFranchiseId() {
        return this.engine?.getSellingFranchiseStore()?.franchiseId || null;
    }

    get markets() {
        const map = new Map();

        (this.marketJobs || []).forEach(row => {
            const name = row.market?.ZVP_Franchise_Display_Name__c;
            if (!name) return;

            if (!map.has(row.franchiseId)) {
                map.set(row.franchiseId, {
                    name,
                    franchiseId: row.franchiseId
                });
            }
        });

        return Array.from(map.values())
            .sort((a, b) => a.name.localeCompare(b.name));
    }

    get marketsById() {
        const map = {};
        this.markets.forEach(m => {
            map[m.franchiseId] = m;
        });
        return map;
    }

    get filteredMarkets() {
        const search = this.marketSearchKey?.toLowerCase() || '';

        return this.markets
            .filter(m => !search || m.name.toLowerCase().includes(search))
            .map(m => ({
                ...m,
                cssClass: `market-row ${
                    this.selectedMarket?.franchiseId === m.franchiseId
                        ? 'selected'
                        : ''
                }`
            }));
    }

    get jobs() {

        console.log('get jobs for market', this.selectedMarket?.franchiseId, this.product?.key);

        if (!this.selectedMarket?.franchiseId) {
            console.warn('No selected market — skipping jobs render');
            return [];
        }
        if (!this.product || this.product?.key === undefined || this.product?.key === null){
            console.warn('Product not ready — skipping jobs');
            return [];
        }

        if (this.activeVersionIndex == null) return [];
        if (!Array.isArray(this.jobsForSelectedMarket)) return [];

        const search = this.jobSearchKey?.toLowerCase();

        return (this.jobsForSelectedMarket || [])
            .filter(job => !search || job.Name?.toLowerCase().includes(search))
            .map(job => {
                const formattedMailDate = job.ZVP_MailDate__c
                    ? new Date(job.ZVP_MailDate__c).toLocaleDateString('en-US')
                    : '';

                const enrichedJob = {
                    ...job,
                    formattedMailDate
                };

                let isDisabled = false;

                try {
                    isDisabled = !this.engine.isJobSelectable(
                        this.product.key,
                        this.mailingNumber,
                        this.activeVersionIndex,
                        this.selectedMarket?.franchiseId,
                        enrichedJob
                    );
                } catch (e) {
                    console.error('isJobSelectable crash:', e);
                    isDisabled = true; // fail safe
                }

                return {
                    ...enrichedJob,
                    formattedMailDate,
                    isDisabled,
                    rowClass: `job-row slds-p-around_small ${
                        this.selectedJob?.Id === job.Id ? 'selected' : ''
                    } ${isDisabled ? 'disabled' : ''}`
                };
            });
    }

    get filteredNTAs() {

        if (!this.selectedJob) return [];

        const search = this.ntaSearchKey?.toLowerCase() || '';

        const job = (this.jobsForSelectedMarket || [])
            .find(j => j.Id === this.selectedJob?.Id);

        const ntas = (job?.Job_NTAs__r || []).map(nta => {

            const id = nta.Id;

            const isSelected = this.selectedNTAs.some(n => n.id === id);

            return {
                id,
                ntaName: nta.ZVP_NTA__c,
                ntaDesc: nta.ZVP_NTA_Desc__c,
                issue: nta.ZVP_Job_NTA_Info_Display__c,
                zip: nta.ZVP_FranchiseNTA_Lookup__r?.ZVP_PrimaryZip__c,
                qty: nta.ZVP_NTA_Qty__c,
                qtyDisplay: nta.ZVP_NTA_Qty__c?.toLocaleString(),
                isSelected,
                cssClass:
                    `nta-row ${
                        isSelected ? 'nta-selected' : ''
                    }`
            };
        });

        if (!search) return ntas;

        return ntas.filter(nta =>
            nta.ntaDesc?.toLowerCase().includes(search) ||
            nta.ntaName?.toLowerCase().includes(search)
        );
    }

    get allSelected() {
        return this.filteredNTAs.length > 0 &&
            this.filteredNTAs.every(n =>
                this.selectedNTAs.some(s => s.id === n.id)
            );
    }

    get selectedNtaCount() {
        return this.selectedNTAs?.length || 0;
    }

    get distributions() {
        console.log('get distributions');
        try {
          //  this._refreshKey;

            if (!this.engine) return [];
            if (!this.product || this.product.key == null || this.product.key === undefined) return [];
            if (this.activeVersionIndex === undefined || this.activeVersionIndex === null) return [];
           
            if (!this.selectedMarket && !this.engine.getDistributions) {
                return [];
            }

            const rows = this.engine.getDistributions(
                this.product.key,
                this.mailingNumber,
                this.activeVersionIndex
            ) ;

            if (!Array.isArray(rows)) return [];

            return rows
                .filter(m => m) // prevent undefined crash
                .map((m, index) => {
                    if (!m) return null;

                    const ntas = Array.isArray(m.ntas) ? m.ntas : [];

                    const totalQty = ntas.reduce(
                        (sum, n) => sum + (n?.qty || 0),
                        0
                    );

                    const ntaList = ntas
                        .map(n => n?.ntaName)
                        .filter(Boolean)
                        .sort((a, b) => a.localeCompare(b))
                        .join(', ');

                    return {
                        id: `${m?.franchiseId || 'x'}-${m?.jobId || 'x'}-${index}`,
                        franchiseId: m?.franchiseId,
                        jobId: m?.jobId,

                        market: m?.marketName || '',
                        jobNumber: m?.jobName || '',
                        mailDate: m?.mailDate || '',

                        ntas: ntas.map(n => ({
                            id: n?.id,
                            number: n?.id,
                            ntaName: n?.ntaName,
                            abbrev: n?.ntaName,
                            qty: n?.qty 
                        })),

                        ntaList,
                        ntaCount: ntas.length,
                        totalQty: totalQty.toLocaleString(),

                        index
                    };
                })
                .filter(Boolean);

        } catch (e) {
            console.error('DISTRIBUTION CRASH:', e);
            return [];
        }
    }

    get distributionCount() {
        return this.distributions.length;
    }

    get saveButtonLabel() {
        const count = this.selectedNTAs.length;

        return this.mode === 'edit'
            ? count ? `Update (${count} NTAs)` : 'Update'
            : count ? `Save (${count} NTAs)` : 'Save';
    }

    get isSubmitDisabled() {
        return !this.selectedMarket || !this.selectedJob || !this.selectedNTAs.length;
    }

    get hasMarket() {
        return !!this.selectedMarket?.franchiseId;
    }

    get hasJob() {
        return Boolean(this.selectedJob && this.selectedJob.Id);
    }

    get jobsContainerClass() {
        return `slds-col slds-size_1-of-1 slds-medium-size_2-of-6 column ${
            this.showJobs  ? '' : 'slds-hide'
        }`;
    }
        
    get ntasContainerClass() {
        console.log('hasJob from ntas: ', this.hasJob);

        return `slds-col slds-size_1-of-1 slds-medium-size_3-of-6 column ${
            this.hasJob ? '' : 'slds-hide'
        }`;
    }

    get marketName() {
        return this.selectedMarket?.name || '';
    }

    get jobName() {
        return this.selectedJob?.Name || '';
    }

    get isMobile() {
        return window.innerWidth < 768;
    }

    get showMarkets() {
        return !this.isMobile || !this.hasMarket;
    }

    get showJobs() {
        console.log('showJobs', { hasMarket: this.hasMarket, hasJob: this.hasJob, isMobile: this.isMobile });
        return !this.isMobile || (this.hasMarket && !this.hasJob);
    }

    get showNTAs() {
        return !this.isMobile || this.hasJob;
    }

    get hasDistributions() {
        return this.distributions.length > 0;
    }

    get hasUnsavedChanges() {
        return this.isDirty;
    }

    /* ================= EVENT HANDLERS ================= */    

    handleEngineUpdate() {
        const product = this.product;
        if (!product) return;

        const isFirstLoad = this._lastProductKey === undefined;
        const isProductChange = this._lastProductKey !== product.key;

        if (isFirstLoad) {
            this._lastProductKey = product.key;
            return;
        }

        if (isProductChange) {

            console.log('DIST PRODUCT CHANGED:', product.key);

            this._lastProductKey = product.key;

            this.resetState();

            Promise.resolve().then(() => {
                this.tryInitializeAll();
                this.rehydrateFromEngine();
            });
        }
    }

    rehydrateFromEngine() {
        if (!this.product || !this.engine) return;

        const rows = this.engine.getDistributions(
            this.product.key,
            this.mailingNumber,
            this.activeVersionIndex
        ) || [];

        if (!rows.length) {
            console.log('No distributions to rehydrate');
            return;
        }

        let target = null;

        // Priority 1: exact current job match
        if (this.selectedMarket?.franchiseId && this.selectedJob?.Id) {
            target = rows.find(r =>
                String(r.franchiseId) === String(this.selectedMarket.franchiseId) &&
                String(r.jobId) === String(this.selectedJob.Id)
            );
        }

        // Priority 2: market-only match
        if (!target && this.selectedMarket?.franchiseId) {
            target = rows.find(r =>
                String(r.franchiseId) === String(this.selectedMarket.franchiseId)
            );
        }

        if (!target) return;

        console.log('REHYDRATING FROM ENGINE:', target);

        this.selectedMarket = {
            franchiseId: target.franchiseId,
            name: target.marketName
        };

        this.pendingJobId = target.jobId;

        this.loadMarketJobs(target.franchiseId);
    }


    tryAutoSelectJob(jobs) {
        if (!jobs?.length) return;
        if (this.selectedJob) return;

        this.autoSelectFirstJob(jobs);
    }
   
    handleVersionChange() {
        console.log('Version changed → resetting selector');
      //  this.selectedMarket = null;
        this.resetState();
        this.jobsForSelectedMarket = [];
        //this.tryAutoSelectMarket();
        this.tryInitializeAll();
    }

    resetState() {
        this.selectedMarket = null;
        this.selectedJob = null;
        this.selectedNTAs = [];
        this.jobsForSelectedMarket = [];
        this.mode = 'create';
        this.editingIndex = null;
        this.pendingJobId = null;
        this.isDirty = false;
        this.marketSearchKey = '';
        this.jobSearchKey = '';
        this.ntaSearchKey = '';
    }

    rehydrateSelectedNTAs(franchiseId, jobId) {
        const existing = this.getExistingDistribution(franchiseId, jobId);

        if (existing) {
            this.selectedNTAs = (existing.ntas || []).map(n => ({
                id: n.id || n.number,
                ntaName: n.ntaName || n.abbrev,
                qty: n.qty || 0,              
                qtyDisplay: (n.qty || 0).toLocaleString()
            }));
            this.mode = 'edit';
            this.isDirty = false; // critical to prevent false unsaved state when selecting existing distribution
        } else {
            this.selectedNTAs = [];
            this.mode = 'create';
            this.isDirty = false;
        }
    }

    handleMarketChange(event) {
        
        if (!this.engine.canProceed('You have unsaved NTAs. Discard changes and continue?')) {
            return;
        }

        const franchiseId = event.currentTarget.dataset.id;
        console.log('handleMarketChange FRANCHISE ID:', franchiseId); 

        const market = this.markets.find(
            m => m.franchiseId === franchiseId
        );

        if (!market) return;

        // FORCE new reference (important for LWC)
        this.selectedMarket = { ...market };

        this.selectedJob = null;
        this.selectedNTAs = [];
        this.mode = 'create';

        // CLEAR jobs first so UI resets properly
        this.jobsForSelectedMarket = [];

        // Load jobs AFTER update
        Promise.resolve().then(() => {
            this.loadMarketJobs(franchiseId);
            console.log('loadmarketjobs called from handle market change');
        });

    
    }

    tryAutoSelectMarket() {

        const franchiseId = this.sellingFranchiseId;
        if (!franchiseId) return;

        // ONLY skip if SAME market
        if (this.selectedMarket?.franchiseId === franchiseId) return;

        const market = this.marketsById[franchiseId];
        if (!market) return;

        this.selectedMarket = { ...market };

        console.log('AUTO SELECT MARKET:', this.selectedMarket);

        this.loadMarketJobs(franchiseId);

        requestAnimationFrame(() => {
            this.scrollToSelectedMarket(franchiseId);
        });
    }

    scrollToSelectedMarket(franchiseId) {
        try {
            const el = this.template.querySelector(
                `[data-id="${franchiseId}"]`
            );

            if (el) {
                el.scrollIntoView({
                    behavior: 'smooth',
                    block: 'center'
                });
            }
        } catch (e) {
            console.warn('Scroll failed:', e);
        }
    }

    handleMarketSearch(event) {
        this.marketSearchKey = event.target.value;
    }

    /* ================= JOBS ================= */

    handleJobSearch(event) {
        this.jobSearchKey = event.target.value;
    }

    async loadMarketJobs(franchiseId) {

        const currentMarketId = this.selectedMarket?.franchiseId;

        // if state changed before async resolves → bail
        if (!currentMarketId || currentMarketId !== franchiseId) {
            console.warn('Stale job load skipped');
            return;
        }

        if (!this.product || this.product.key == null) {
            console.warn('Product not ready, skipping job load');
            return;
        }
        if (!this.engine) return;

        console.log('LOAD MARKET JOBS:', franchiseId);

        // -------------------------
        // 1. GET PREVIEW (instant UI)
        // -------------------------
        const previewJobs = this.marketJobs
            .filter(m => m.franchiseId === franchiseId)
            .flatMap(m => (m.jobs || []).map(j => ({
                ...j,
                _isPreview: true
            })));

        if (previewJobs.length) {
            console.log('USING PREVIEW JOBS:', previewJobs.length);
            this.jobsForSelectedMarket = [...previewJobs];
            this.tryAutoSelectJob(previewJobs);
        }

        // -------------------------
        // 2. CHECK ENGINE CACHE
        // -------------------------
        const product = this.product;
        if (!product) return;

        const cached = this.engine.getJobs(product, franchiseId);

        let needsRefresh =
            !cached.length ||
            cached.some(j => j._isPreview);

        if (cached.length) {

            const maxMailDate = cached.reduce((max, job) => {
                const date = new Date(job.ZVP_MailDate__c || job.mailDate);
                return date > max ? date : max;
            }, new Date(0));

            const ninetyDaysFromNow = new Date();
            ninetyDaysFromNow.setDate(ninetyDaysFromNow.getDate() + 90);

            const inside90Days = maxMailDate < ninetyDaysFromNow;

            //  KEY: preview OR outside window triggers fetch
            needsRefresh = needsRefresh || inside90Days;

            console.log(
                'CACHE CHECK:',
                { maxMailDate, ninetyDaysFromNow, inside90Days, needsRefresh }
            );
        }

        // -------------------------
        // 3. USE CACHE IF VALID
        // -------------------------
        if (!needsRefresh) {
            console.log('USING CACHED JOBS');

            this.jobsForSelectedMarket = [...cached];
            this.tryAutoSelectJob(cached);
            return;
        }

        // -------------------------
        // 4. FETCH FULL JOBS
        // -------------------------
        console.log('FETCHING FULL JOBS FROM APEX');

        let jobs = [];

        try {

            const result = await getMarketsJobNtas({
                ProductCode: this.product.productCode,
                franchiseId
            });

            jobs = result?.flatMap(r => r.jobs || []) || [];

        } catch (e) {
            console.error('APEX LOAD FAILED:', e);
            return;
        }

        console.log('FULL JOBS:', jobs.length);

        // -------------------------
        // 5. STORE IN ENGINE
        // -------------------------
        this.engine.setJobs(this.product, franchiseId, jobs);

        const stored = this.engine.getJobs(this.product, franchiseId);

        this.jobsForSelectedMarket = [...stored];

       // this._refreshKey++;
        this.selectedJob = null;

        this.tryAutoSelectJob(stored);
    }

    

    getExistingDistribution(franchiseId, jobId) {
        if (!this.engine) return null;

        const rows = this.engine.getDistributions(
            this.product.key,
            this.mailingNumber,
            this.activeVersionIndex
        ) || [];

        return rows.find(d =>
            String(d.franchiseId) === String(franchiseId) &&
            String(d.jobId) === String(jobId)
        );
    }

    handleJobSelect(event) {
        if (!this.engine.canProceed('You have unsaved NTAs. Discard changes and continue?')) {
            return;
        }

        const jobId = event.currentTarget.dataset.id;

        const job = this.jobs.find(j => j.Id === jobId);
        if (!job || job.isDisabled) return;

        this.selectedJob = job;

        // Check if distribution already exists
        this.rehydrateSelectedNTAs(
            this.selectedMarket?.franchiseId,
            job.Id
        );
    }

    autoSelectFirstJob(jobs) {
        if (!jobs?.length) return;
        if (this.selectedJob) return;

        const franchiseId = this.selectedMarket?.franchiseId;
        if (!franchiseId) return;

        // find first selectable job
        const selectable = jobs.find(job => {
            return this.engine.isJobSelectable(
                this.product.key,
                this.mailingNumber,
                this.activeVersionIndex,
                franchiseId,
                job
            );
        });

        // fallback (optional): if none selectable, do nothing OR pick first
        if (!selectable) {
            console.warn('No selectable jobs found');
            return;
            // OR fallback:
            // selectable = jobs[0];
        }

        this.selectedJob = {
            ...selectable,
            formattedMailDate: selectable.ZVP_MailDate__c
                ? new Date(selectable.ZVP_MailDate__c).toLocaleDateString('en-US')
                : ''
        };

        this.rehydrateSelectedNTAs(
            franchiseId,
            selectable.Id
        );
    }

    /* ================= NTAs ================= */

    handleNTAToggle(event) {
        const id = event.target.dataset.id;

        const exists = this.selectedNTAs.some(n => n.id === id);

        const nta = this.filteredNTAs.find(n => n.id === id);

        this.selectedNTAs = exists
            ? this.selectedNTAs.filter(n => n.id !== id)
            : [
                ...this.selectedNTAs,
                {
                    id: nta.id,
                    ntaName: nta.ntaName,
                    ntaDesc: nta.ntaDesc,
                    issue: nta.issue,
                    zip: nta.zip,
                    qty: nta.qty,                  
                    qtyDisplay: nta.qtyDisplay
                }
            ];
        this.isDirty = true;
    }

    handleNTASearch(event) {
        this.ntaSearchKey = event.target.value;
    }

    handleBulkInput(event) {

        const value = event.target.value;

        this.bulkNTAInput = value;

        if (value.includes('\n')) {
            this.handleBulkAdd();
        }

    }

    parseBulkNTAs(input) {

        if (!input) return [];

        return input
            .toUpperCase()
            .replace(/[\n\r;]+/g, ',')      // newline or semicolon → comma
            .replace(/\s+/g, ',')           // spaces → comma
            .split(',')
            .map(v => v.trim())
            .filter(v => v.length > 0);

    }

    handleBulkAdd() {

        const ntaCodes = this.parseBulkNTAs(this.bulkNTAInput);

        if (!ntaCodes.length) return;

        const availableNTAs = this.filteredNTAs || [];

        const existingIds = new Set(
            this.selectedNTAs.map(n => n.id)
        );

        const additions = availableNTAs
            .filter(n => ntaCodes.includes(n.ntaName?.toUpperCase()))
            .filter(n => !existingIds.has(n.id))
            .map(n => ({
                id: n.id,
                ntaName: n.ntaName,
                ntaDesc: n.ntaDesc,
                issue: n.issue,
                zip: n.zip,
                qty: n.qty,
                qtyDisplay: n.qty?.toLocaleString()
            }));

        if (additions.length) {

            this.selectedNTAs = [
                ...this.selectedNTAs,
                ...additions
            ];

        }

        this.isDirty = true;
        this.bulkNTAInput = '';

    }

    handleToggleAll(event) {

        const checked = event.target.checked;

        if (checked) {

            this.selectedNTAs = this.filteredNTAs.map(n => ({
                id: n.id,
                ntaName: n.ntaName,
                ntaDesc: n.ntaDesc,
                issue: n.issue,
                zip: n.zip,
                qty: n.qty,
                qtyDisplay: n.qty?.toLocaleString()
            }));

        } else {

            this.selectedNTAs = [];

        }
        this.isDirty = true;
    }


    handleDeleteDistribution(event) {

        console.log('handleDeleteDistribution called with index:', event.currentTarget.dataset.index);
        const index = Number(event.currentTarget.dataset.index);

        if (Number.isNaN(index)) {
            console.error('Invalid index on delete');
            return;
        }

        this.engine.removeDistribution(
            this.product?.key,
            this.mailingNumber,
            this.activeVersionIndex,
            index
        );

        // FULL RESET
        this.resetState();

        // Re-init cleanly AFTER render
        Promise.resolve().then(() => {
            this.tryInitializeAll();
        });

    }

    handleEditDistribution(event) {

        const index = Number(event.currentTarget.dataset.index);
        const dist = this.distributions[index];

        if (!dist) {
            console.warn('Edit skipped — distribution no longer exists');
            return;
        }

        const market = {
            franchiseId: dist.franchiseId,
            name: dist.market
        };


        this.selectedMarket = market;
        this.selectedJob = null;
        this.selectedNTAs = dist.ntas.map(n => ({
            id: n.id || n.number,
            ntaName: n.abbrev
        })),
        this.mode = 'edit';
        this.editingIndex = index;
        this.pendingJobId = dist.jobId;

        this.loadMarketJobs(dist.franchiseId);
    }



    /* ================= SAVE ================= */

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleSaveDistribution() {
        console.log('handleSaveDistribution A', this.selectedMarket.franchiseId, this.selectedJob.Id, this.selectedNTAs.length);
        if (!this.selectedMarket || !this.selectedJob || !this.selectedNTAs.length) return;

        console.log('handleSaveDistribution B', this.selectedMarket.franchiseId, this.selectedJob.Id, this.selectedNTAs.length);
        this.engine.upsertDistribution(
            this.product.key,
            this.mailingNumber,
            this.activeVersionIndex,
            {
                franchiseId: this.selectedMarket.franchiseId,
                marketName: this.selectedMarket.name,
                jobId: this.selectedJob.Id,
                jobName: this.selectedJob.Name,
                mailDate: this.selectedJob.formattedMailDate,
                cycle: this.selectedJob.ZVP_MP_CYCLE__c,
                year: this.selectedJob.ZVP_MP_YEAR__c 
            },
            [...this.selectedNTAs]
        );

        Promise.resolve().then(() => {
            //skip full reset
            this.selectedJob = null;
            this.selectedNTAs = [];
            this.mode = 'create';
            this.editingIndex = null;
            this.pendingJobId = null;
            this.isDirty = false;
            this.marketSearchKey = '';
            this.jobSearchKey = '';
            this.ntaSearchKey = '';
        });
        
    }

    handleBackToMarkets() {
        this.selectedMarket = null;
        this.selectedJob = null;
        this.selectedNTAs = [];
    }

    handleBackToJobs() {
        this.selectedJob = null;
        this.selectedNTAs = [];
    }

    confirmDiscardChanges(message) {
        if (!this.hasUnsavedChanges) return true;

        return window.confirm(
            message || 'You have unsaved NTAs. Discard them and continue?'
        );
    }

}