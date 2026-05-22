import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import searchRateCards from '@salesforce/apex/RateCardMaintenanceController.searchRateCards';
import saveRateCards from '@salesforce/apex/RateCardMaintenanceController.saveRateCards';
import getPromoPicklistValues from '@salesforce/apex/RateCardMaintenanceController.getPromoPicklistValues';
import getDefaultFranchise from '@salesforce/apex/RateCardMaintenanceController.getDefaultFranchise';

const PAGE_SIZE = 50;

const COLUMNS = [
    { label: 'Name',          fieldName: 'Name',                  type: 'text',       initialWidth: 110 },
    { label: 'Franchise',     fieldName: 'franchiseName',         type: 'text' },
    { label: 'Product Code',  fieldName: 'ZVP_Product_Code__c',   type: 'text' },
    { label: 'Promo',         fieldName: 'ZVP_Discount_Promo__c', type: 'text' },
    { label: 'Freq From',     fieldName: 'ZVP_From_Frequency__c', type: 'number',     initialWidth: 100 },
    { label: 'Freq To',       fieldName: 'ZVP_To_Frequency__c',   type: 'number',     initialWidth: 100 },
    { label: 'Qty From',      fieldName: 'ZVP_From_Quantity__c',  type: 'number',     editable: true, initialWidth: 110 },
    { label: 'Qty To',        fieldName: 'ZVP_To_Quantity__c',    type: 'number',     editable: true, initialWidth: 110 },
    { label: 'Rate Per Qty',  fieldName: 'ZVP_Rate_Per_Qty__c',   type: 'number',     initialWidth: 120 },
    { label: 'Rate',          fieldName: 'ZVP_Rate__c',           type: 'currency',   editable: true, initialWidth: 110 },
    { label: 'Start Date',    fieldName: 'ZVP_Start_Date__c',     type: 'date-local', initialWidth: 110 },
    { label: 'End Date',      fieldName: 'ZVP_End_Date__c',       type: 'date-local', editable: true, initialWidth: 110 },
    { label: 'Sales Campaign',fieldName: 'salesCampaignName',     type: 'text' }
];

export default class RateCardMaintenance extends LightningElement {
    columns = COLUMNS;

    @track filters = {
        franchiseAccountId:   null,
        productCode:          '',
        promo:                '',
        salesCampaignFormula: 'NONE',
        freqFrom:             null,
        freqTo:               null,
        qtyFrom:              null,
        qtyTo:                null,
        effectiveDate:        null
    };

    connectedCallback() {
        this.filters = { ...this.filters, effectiveDate: this.todayIso() };
        this.injectPrintStyles();
    }

    injectPrintStyles() {
        const id = 'rcm-pivot-print-styles';
        if (typeof document === 'undefined' || document.getElementById(id)) return;
        try {
            const style = document.createElement('style');
            style.id = id;
            style.textContent = `
                @media print {
                    body.rcm-printing-pivot * { visibility: hidden !important; }
                    body.rcm-printing-pivot c-rate-card-maintenance,
                    body.rcm-printing-pivot c-rate-card-maintenance * { visibility: visible !important; }
                    body.rcm-printing-pivot c-rate-card-maintenance {
                        position: absolute !important;
                        left: 0 !important;
                        top: 0 !important;
                        width: 100% !important;
                        background: #fff !important;
                        z-index: 99999 !important;
                    }
                    body.rcm-printing-pivot { height: auto !important; overflow: visible !important; }
                    @page { margin: 0.5in; }
                }
            `;
            document.head.appendChild(style);
        } catch (e) {
            // eslint-disable-next-line no-console
            console.warn('[rateCardMaintenance] print style injection failed', e);
        }
    }

    todayIso() {
        const d = new Date();
        const m = String(d.getMonth() + 1).padStart(2, '0');
        const day = String(d.getDate()).padStart(2, '0');
        return `${d.getFullYear()}-${m}-${day}`;
    }

    @track rows = [];
    @track draftValues = [];
    @track promoOptions = [{ label: '-- Any --', value: '' }];
    @track isLoading = false;
    @track errorMessage = '';
    @track filtersCollapsed = false;
    @track defaultFranchiseName = '';
    @track activeTab = 'data'; // 'data' | 'pivot'
    @track pivotProducts = [];
    lastSeenId = null;
    hasMore = false;

    @wire(getDefaultFranchise)
    wiredDefaultFranchise({ data, error }) {
        if (data && data.id && !this.filters.franchiseAccountId) {
            this.filters = { ...this.filters, franchiseAccountId: data.id };
            this.defaultFranchiseName = data.name;
        } else if (error) {
            console.error('Failed to load default franchise', error);
        }
    }

    @wire(getPromoPicklistValues)
    wiredPromos({ data, error }) {
        if (data) {
            this.promoOptions = [
                { label: '-- Any --', value: '' },
                ...data.map((v) => ({ label: v, value: v }))
            ];
        } else if (error) {
            console.error('Failed to load promo picklist', error);
        }
    }

    get hasRows() {
        return this.rows.length > 0;
    }

    get loadMoreDisabled() {
        return !this.hasMore || this.isLoading;
    }

    get applyDisabled() {
        const f = this.filters;
        const hasFran  = !!f.franchiseAccountId;
        const hasPromo = !!(f.promo && String(f.promo).trim() !== '');
        return !(hasFran && hasPromo) || this.isLoading;
    }

    get requiredStatus() {
        const f = this.filters;
        const fran  = f.franchiseAccountId ? 'set' : 'missing';
        const promo = (f.promo && String(f.promo).trim() !== '') ? `"${f.promo}"` : 'missing';
        return `Franchise: ${fran} | Promo: ${promo}`;
    }

    get toggleLabel() {
        return this.filtersCollapsed ? 'Show Filters' : 'Hide Filters';
    }

    get toggleIcon() {
        return this.filtersCollapsed ? 'utility:chevronright' : 'utility:chevrondown';
    }

    get filtersExpanded() {
        return !this.filtersCollapsed;
    }

    handleToggleFilters() {
        this.filtersCollapsed = !this.filtersCollapsed;
    }

    handleFilterChange(event) {
        const field = event.target.dataset.field;
        const value = (event.detail && event.detail.value !== undefined)
            ? event.detail.value
            : event.target.value;
        this.filters = { ...this.filters, [field]: value === '' ? null : value };
    }

    handleLookupChange(event) {
        const field = event.target.dataset.field;
        const value = event.detail.recordId;
        this.filters = { ...this.filters, [field]: value || null };
    }

    handleApply() {
        const missing = this.validateSelectiveFilter();
        if (missing) {
            this.errorMessage = missing;
            return;
        }
        this.rows = [];
        this.lastSeenId = null;
        this.hasMore = false;
        this.errorMessage = '';
        this.draftValues = [];
        this.filtersCollapsed = true;
        this.runSearch();
    }

    validateSelectiveFilter() {
        const f = this.filters;
        const missing = [];
        if (!f.franchiseAccountId)                                 missing.push('Franchise Account');
        if (!f.promo || String(f.promo).trim() === '')             missing.push('Discount Promo');
        if (!missing.length) return null;
        return `Required filter${missing.length > 1 ? 's' : ''} missing: ${missing.join(' and ')}.`;
    }

    handleLoadMore() {
        this.runSearch();
    }

    handleClear() {
        this.filters = {
            franchiseAccountId:   this.filters.franchiseAccountId,
            productCode:          '',
            promo:                '',
            salesCampaignFormula: '',
            freqFrom:             null,
            freqTo:               null,
            qtyFrom:              null,
            qtyTo:                null,
            effectiveDate:        this.todayIso()
        };
        this.rows = [];
        this.draftValues = [];
        this.errorMessage = '';
        this.lastSeenId = null;
        this.hasMore = false;
    }

    runSearch() {
        this.isLoading = true;
        const payload = this.buildFilterPayload();
        // eslint-disable-next-line no-console
        console.log('[rateCardMaintenance] payload', JSON.stringify(payload));
        searchRateCards({
            filters: payload,
            lastSeenId: this.lastSeenId,
            pageSize: PAGE_SIZE
        })
            .then((page) => {
                const flattened = (page.rows || []).map((r) => ({
                    ...r,
                    franchiseName:     r.ZVP_Franchise_Account__r ? r.ZVP_Franchise_Account__r.Name : '',
                    productName:       r.ZVP_Product__r           ? r.ZVP_Product__r.Name           : '',
                    salesCampaignName: r.ZVP_Sales_Campaign_Formula__c || ''
                }));
                this.rows = [...this.rows, ...flattened];
                this.lastSeenId = page.lastSeenId;
                this.hasMore = page.hasMore;
                this.errorMessage = '';
            })
            .catch((err) => {
                this.errorMessage = (err && err.body && err.body.message) || 'Search failed.';
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    buildFilterPayload() {
        const f = this.filters;
        return {
            franchiseAccountId:   f.franchiseAccountId || null,
            productCode:          f.productCode || null,
            promo:                f.promo || null,
            salesCampaignFormula: f.salesCampaignFormula || null,
            freqFrom:             this.toNumber(f.freqFrom),
            freqTo:               this.toNumber(f.freqTo),
            qtyFrom:              this.toNumber(f.qtyFrom),
            qtyTo:                this.toNumber(f.qtyTo),
            effectiveDate:        f.effectiveDate || null
        };
    }

    toNumber(v) {
        if (v === null || v === undefined || v === '') return null;
        const n = Number(v);
        return isNaN(n) ? null : n;
    }

    get isDataTab()  { return this.activeTab === 'data'; }
    get isPivotTab() { return this.activeTab === 'pivot'; }

    get dataTabClass() {
        return this.activeTab === 'data'
            ? 'slds-tabs_default__item slds-is-active'
            : 'slds-tabs_default__item';
    }
    get pivotTabClass() {
        return this.activeTab === 'pivot'
            ? 'slds-tabs_default__item slds-is-active'
            : 'slds-tabs_default__item';
    }

    get pivotHasData()    { return this.pivotProducts && this.pivotProducts.length > 0; }
    get pivotTabDisabled() { return !this.rows.length; }

    handleSelectDataTab() {
        this.activeTab = 'data';
    }

    handleSelectPivotTab() {
        if (!this.rows.length) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'No data',
                message: 'Apply filters in the Data Table tab first.',
                variant: 'warning'
            }));
            return;
        }
        this.pivotProducts = this.buildPivotData();
        this.activeTab = 'pivot';
    }

    handlePrintPivot() {
        try { document.body.classList.add('rcm-printing-pivot'); } catch (e) { /* ignore */ }
        // small delay so the body class is applied before the print dialog snapshots layout
        setTimeout(() => {
            window.print();
            setTimeout(() => {
                try { document.body.classList.remove('rcm-printing-pivot'); } catch (e) { /* ignore */ }
            }, 500);
        }, 50);
    }

    buildPivotData() {
        const fmtRange = (from, to) => {
            const f = (from == null) ? '' : from;
            const t = (to   == null) ? '' : to;
            return (f === '' && t === '') ? '—' : `${f} – ${t}`;
        };
        const fmtRate = (v) => (v == null) ? '' : `$${Number(v).toFixed(2)}`;

        const byProduct = new Map();
        for (const r of this.rows) {
            const code = r.ZVP_Product_Code__c || '(no code)';
            if (!byProduct.has(code)) byProduct.set(code, []);
            byProduct.get(code).push(r);
        }

        const products = [];
        for (const code of Array.from(byProduct.keys()).sort()) {
            const prodRows = byProduct.get(code);
            const freqMap = new Map();
            const qtyMap = new Map();
            for (const r of prodRows) {
                const fKey = `${r.ZVP_From_Frequency__c}|${r.ZVP_To_Frequency__c}`;
                const qKey = `${r.ZVP_From_Quantity__c}|${r.ZVP_To_Quantity__c}`;
                if (!freqMap.has(fKey)) freqMap.set(fKey, {
                    key: fKey,
                    from: r.ZVP_From_Frequency__c,
                    to:   r.ZVP_To_Frequency__c,
                    label: fmtRange(r.ZVP_From_Frequency__c, r.ZVP_To_Frequency__c)
                });
                if (!qtyMap.has(qKey)) qtyMap.set(qKey, {
                    key: qKey,
                    from: r.ZVP_From_Quantity__c,
                    to:   r.ZVP_To_Quantity__c,
                    label: fmtRange(r.ZVP_From_Quantity__c, r.ZVP_To_Quantity__c)
                });
            }
            const freqs = Array.from(freqMap.values()).sort((a, b) => (a.from || 0) - (b.from || 0));
            const qtys  = Array.from(qtyMap.values()).sort((a, b) => (a.from || 0) - (b.from || 0));

            const cells = new Map();
            for (const r of prodRows) {
                const k = `${r.ZVP_From_Quantity__c}|${r.ZVP_To_Quantity__c}|${r.ZVP_From_Frequency__c}|${r.ZVP_To_Frequency__c}`;
                cells.set(k, r.ZVP_Rate__c);
            }

            // Raw qty rows with value-only cells (used for collapse comparison)
            const rawRows = qtys.map((q) => ({
                from: q.from,
                to:   q.to,
                values: freqs.map((f) =>
                    fmtRate(cells.get(`${q.from}|${q.to}|${f.from}|${f.to}`))
                )
            }));

            // Collapse adjacent rows whose values are identical across all freq columns
            const collapsed = [];
            for (const r of rawRows) {
                const prev = collapsed[collapsed.length - 1];
                if (prev && prev.values.every((v, i) => v === r.values[i])) {
                    prev.to = r.to;
                } else {
                    collapsed.push({ from: r.from, to: r.to, values: r.values.slice() });
                }
            }

            const qtyRows = collapsed.map((q, idx) => ({
                key: `q${idx}-${q.from}-${q.to}`,
                label: fmtRange(q.from, q.to),
                cells: q.values.map((v, j) => ({
                    key: `q${idx}-${j}`,
                    value: v
                }))
            }));

            products.push({ code, freqs, qtyRows });
        }
        return products;
    }

    get pivotSubtitle() {
        const parts = [];
        if (this.defaultFranchiseName) parts.push(`Franchise: ${this.defaultFranchiseName}`);
        if (this.filters.promo)         parts.push(`Promo: ${this.filters.promo}`);
        if (this.filters.effectiveDate) parts.push(`Effective: ${this.filters.effectiveDate}`);
        parts.push(`Rows: ${this.rows.length}${this.hasMore ? ' (partial — Load More for full set)' : ''}`);
        return parts.join(' · ');
    }

    handleSave(event) {
        const drafts = event.detail.draftValues.map((d) => ({ ...d }));
        if (!drafts.length) return;
        this.isLoading = true;
        saveRateCards({ drafts })
            .then((saved) => {
                const byId = new Map(saved.map((r) => [r.Id, r]));
                this.rows = this.rows.map((row) => {
                    const updated = byId.get(row.Id);
                    if (!updated) return row;
                    return {
                        ...row,
                        ...updated,
                        franchiseName:     updated.ZVP_Franchise_Account__r ? updated.ZVP_Franchise_Account__r.Name : row.franchiseName,
                        productName:       updated.ZVP_Product__r           ? updated.ZVP_Product__r.Name           : row.productName,
                        salesCampaignName: updated.ZVP_Sales_Campaign_Formula__c || row.salesCampaignName
                    };
                });
                this.draftValues = [];
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Saved',
                    message: `${saved.length} rate card(s) updated.`,
                    variant: 'success'
                }));
            })
            .catch((err) => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Save failed',
                    message: (err && err.body && err.body.message) || 'Unknown error',
                    variant: 'error'
                }));
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
}