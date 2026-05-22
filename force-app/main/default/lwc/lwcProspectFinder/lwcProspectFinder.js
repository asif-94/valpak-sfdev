import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

import getInit from '@salesforce/apex/ProspectFinderInitService.getInit';
import search from '@salesforce/apex/ProspectFinderService.search';
import saveSelected from '@salesforce/apex/ProspectFinderService.saveSelected';

export default class LwcProspectFinder extends NavigationMixin(LightningElement) {
  @track initLoaded = false;
  @track showAccessError = false;
  @track accessMessage = '';
  @track showFranSelect = false;
  @track franchiseOptions = [];
  @track franchisesRaw = [];
  @track selectedFranchiseId = '';
  @track selectedFranchiseNumber = '';
  @track disableCreateLeads = false;

  @track currLat = null;
  @track currLong = null;
  @track geoReady = false;

  // Categories from InitDTO
  @track categoryOptions = [{ label: 'All', value: 'All' }];
  @track subCategoryOptionsByCategory = { All: [{ label: 'All', value: 'All' }] };
  @track showHelp = false;

  // --------------------
  // RESULTS
  // --------------------
  @track companies = [];
  @track lastApexRows = [];

  // NEW: loading state
  @track isSearching = false;
  @track isCreating = false;
  @track showVfBanner = false;
  @track bannerSuccess = false;
  @track bannerDuplicate = false;

  @track savedCount = 0;
  @track duplicateCount = 0;

  @track duplicateLeadRows = [];
  duplicateColumns = [
    { label: 'Lead Company', fieldName: 'company', type: 'text' },
    { label: 'Owner', fieldName: 'ownerName', type: 'text' },
    {
      label: 'Last Modified Date',
      fieldName: 'lastModified',
      type: 'date',
      typeAttributes: {
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit'
      }
    }
  ];

  ////geo code
  @track geoStatus = 'idle'; // idle | loading | ready | denied | timeout | unavailable | unsupported
  @track geoMessage = ''; // common message shown to user
  @track geoLoading = false;

  get showGeoBanner() {
    // Show banner only when current GPS is selected and something needs attention
    return this.locationType === 'currentGPS' && this.geoStatus !== 'ready';
  }

  get geoBannerVariant() {
    return this.geoStatus === 'denied' ? 'error' : 'info';
  }

  get geoBannerText() {
    if (this.geoStatus === 'loading' || this.geoStatus === 'idle') {
      return 'Getting your current location… please wait a few seconds. If prompted, click Allow.';
    }
    if (this.geoStatus === 'denied') {
      return 'Location access is blocked. Please allow location access for this Salesforce site (browser popup) or choose Address/Zip.';
    }
    if (this.geoStatus === 'timeout') {
      return 'We couldn’t get your location in time. Please wait and try again, or choose Address/Zip.';
    }
    if (this.geoStatus === 'unavailable') {
      return 'Your location is unavailable right now. Please try again, or choose Address/Zip.';
    }
    if (this.geoStatus === 'unsupported') {
      return 'Your browser does not support location services. Please choose Address/Zip.';
    }
    return '';
  }

  get leadsListUrl() {
    return '/lightning/o/Lead/list';
  }

  get hasResults() {
    return Array.isArray(this.companies) && this.companies.length > 0;
  }

  get showMain() {
    return this.initLoaded && !this.showAccessError && !this.showFranSelect;
  }

  get disableFranContinue() {
    return !this.selectedFranchiseId;
  }

  get isZipMode() {
    return this.locationType === 'zip';
  }

  get isNoLocationType() {
    return !this.locationType;
  }

  // --------------------
  // FORM STATE
  // --------------------
  @track category = 'All';
  @track subCategory = 'All';

  @track locationType = 'currentGPS'; // Current GPS | address | zip | ''
  @track address = '';
  @track radius = 10;
  @track zip = '';

  @track onlyMyMarket = true;

  @track showAdvanced = false;
  @track businessKeyword = '';
  @track fromYear = '';
  @track toYear = '';

  selectedAddress = new Set();
  selectedBudget = new Set();
  selectedSales = new Set();
  selectedEmp = new Set();
  selectedQuick = new Set();

  // --------------------
 // load init
  // --------------------
  async connectedCallback() {
    this._handleEsc = (e) => {
      if (e.key === 'Escape' && this.showHelp) {
        this.closeHelp();
      }
    };
    window.addEventListener('keydown', this._handleEsc);

    await this.loadInit();
    this.getBrowserLocation();
  }

  disconnectedCallback() {
    window.removeEventListener('keydown', this._handleEsc);
  }

  async loadInit() {
    try {
      const dto = await getInit();
      this.initLoaded = true;

      // set picklists (even if requiresAccess === false)
      this.categoryOptions = dto?.categoryOptions || [{ label: 'All', value: 'All' }];
      this.subCategoryOptionsByCategory = dto?.subCategoryOptionsByCategory || {
        All: [{ label: 'All', value: 'All' }]
      };
      this.category = dto?.defaultCategory || 'All';
      this.subCategory = dto?.defaultSubCategory || 'All';
      this.ensureSubCategoryValid();

      // Access warning (NO return)
      if (dto?.requiresAccess === false) {
        this.showAccessError = true;
        this.accessMessage = dto?.message || 'You are not allowed to use Prospect Finder.';
        this.disableCreateLeads = true; // disable create leads when no franchise
      } else {
        this.showAccessError = false;
        this.disableCreateLeads = false;
      }

      // Franchise data (works even if franchises is empty)
      this.franchisesRaw = dto?.franchises || [];
      this.franchiseOptions = (dto?.franchises || []).map((f) => ({
        label: f.label,
        value: f.id
      }));

      // Default select first franchise if available
      if (!this.selectedFranchiseId && this.franchiseOptions.length > 0) {
        this.selectedFranchiseId = this.franchiseOptions[0].value;
      }

      if (dto?.mustSelectFranchise === true) {
        this.showFranSelect = true;
      } else {
        this.selectedFranchiseId = dto?.selectedFranchiseId || '';
        this.selectedFranchiseNumber = dto?.selectedFranchiseNumber || '';
        this.showFranSelect = false;
      }
    } catch (e) {
      this.initLoaded = true;
      this.showAccessError = true;
      this.accessMessage =
        e?.body?.message || e?.message || 'Initialization failed. Check Apex errors.';
      // eslint-disable-next-line no-console
      console.error('Init error:', JSON.parse(JSON.stringify(e)));
    }
  }

  // --------------------
  // Franchise handlers
  // --------------------
  handleFranchisePick(e) {
    this.selectedFranchiseId = e.detail.value;
  }

  handleFranchiseContinue() {
    const chosen = (this.franchisesRaw || []).find((x) => x.id === this.selectedFranchiseId);
    this.selectedFranchiseNumber = chosen?.franchiseNumber || '';
    this.showFranSelect = false;
    // now franchise chosen, allow create leads again
    this.disableCreateLeads = false;
  }

  // --------------------
  // Years
  // --------------------
  get yearOptions() {
    const current = new Date().getFullYear();
    const start = current - 75;
    const opts = [];
    for (let y = current; y >= start; y--) {
      opts.push({ label: String(y), value: String(y) });
    }
    return opts;
  }

  // --------------------
  // Checkboxes options
  // --------------------
  get addressInfoOptions() {
    const base = [
      { label: 'Email', value: 'Email' },
      { label: 'Website', value: 'Website' },
      { label: 'Facebook', value: 'Facebook' },
      { label: 'Google+', value: 'GooglePlus' },
      { label: 'Instagram', value: 'Instagram' },
      { label: 'LinkedIn', value: 'LinkedIn' },
      { label: 'Twitter', value: 'Twitter' },
      { label: 'YouTube', value: 'YouTube' }
    ];
    return base.map((x) => ({ ...x, checked: this.selectedAddress.has(x.value) }));
  }

  get adBudgetOptions() {
    const base = [
      { label: '$0 - $999', value: '0_999' },
      { label: '$1,000 - $4,999', value: '1000_4999' },
      { label: '$5,000 - $14,999', value: '5000_14999' },
      { label: '$15,000 - $24,999', value: '15000_24999' },
      { label: '$25,000 - $99,999', value: '25000_99999' },
      { label: '$100,000+', value: '100000_plus' }
    ];
    return base.map((x) => ({ ...x, checked: this.selectedBudget.has(x.value) }));
  }

  get annualSalesOptions() {
    const base = [
      { label: '$0 - $500K', value: '0_500k' },
      { label: '$500K - $1M', value: '500k_1m' },
      { label: '$1M - $2.5M', value: '1m_2_5m' },
      { label: '$2.5M - $5M', value: '2_5m_5m' },
      { label: '$5M - $10M', value: '5m_10m' },
      { label: '$10M - $50M', value: '10m_50m' },
      { label: '$50M - $100M', value: '50m_100m' },
      { label: '$100M - $500M', value: '$100M - $500M' },
      { label: '$500M - $1B', value: '$500M - $1B' },
      { label: '$1B+', value: '$1B+' }
    ];
    return base.map((x) => ({ ...x, checked: this.selectedSales.has(x.value) }));
  }

  get employeeCountOptions() {
    const base = [
      { label: '0 - 49', value: '0_49' },
      { label: '50 - 99', value: '50_99' },
      { label: '100 - 249', value: '100_249' },
      { label: '250 - 499', value: '250_499' },
      { label: '500 - 999', value: '500_999' },
      { label: '1,000 - 4,999', value: '1000_4999' },
      { label: '5,000 - 9,999', value: '5000_9999' },
      { label: '10,000+', value: '10,000+' }
    ];
    return base.map((x) => ({ ...x, checked: this.selectedEmp.has(x.value) }));
  }

  get quickFilterOptions() {
    const base = [
      { label: 'Small Business', value: 'SmallBusiness' },
      { label: 'New Business', value: 'NewBusiness' },
      { label: 'Nonprofit', value: 'Nonprofit' }
    ];
    return base.map((x) => ({ ...x, checked: this.selectedQuick.has(x.value) }));
  }

  handleMultiSelect(e) {
    const group = e.target.dataset.group;
    const value = e.target.dataset.value;
    const checked = e.target.checked;

    let setRef;
    if (group === 'address') setRef = this.selectedAddress;
    else if (group === 'budget') setRef = this.selectedBudget;
    else if (group === 'sales') setRef = this.selectedSales;
    else if (group === 'emp') setRef = this.selectedEmp;
    else if (group === 'quick') setRef = this.selectedQuick;

    if (!setRef) return;
    if (checked) setRef.add(value);
    else setRef.delete(value);

    // force rerender
    this.selectedAddress = new Set(this.selectedAddress);
    this.selectedBudget = new Set(this.selectedBudget);
    this.selectedSales = new Set(this.selectedSales);
    this.selectedEmp = new Set(this.selectedEmp);
    this.selectedQuick = new Set(this.selectedQuick);
  }

  // --------------------
  // Category/Subcategory
  // --------------------
  get subCategoryOptions() {
    return this.subCategoryOptionsByCategory?.[this.category] || [{ label: 'All', value: 'All' }];
  }

  handleCategoryChange(e) {
    this.category = e.detail.value;
    this.subCategory = 'All';
    this.ensureSubCategoryValid();
  }

  handleSubCategoryChange(e) {
    this.subCategory = e.detail.value;
  }

  ensureSubCategoryValid() {
    const subs = this.subCategoryOptions || [];
    const ok = subs.some((o) => o.value === this.subCategory);
    if (!ok) this.subCategory = 'All';
  }

  // --------------------
  // Location
  // --------------------
  get locationTypeOptions() {
    return [
      { label: 'Current Location', value: 'currentGPS' },
      { label: 'Address with Radius', value: 'address' },
      { label: 'Zip Code', value: 'zip' }
    ];
  }

  get locationTypeOptionsUi() {
    return (this.locationTypeOptions || []).map((o) => ({
      ...o,
      checked: o.value === this.locationType
    }));
  }

  get isAddressMode() {
    return this.locationType === 'address';
  }

  get isZipMode() {
    return this.locationType === 'zip';
  }

  handleLocationTypeChange(e) {
    this.locationType = e.target.value;

    if (this.locationType === 'currentGPS') {
      this.address = '';
      this.zip = '';
      this.getBrowserLocation(); // kick off location again when they switch back
    } else if (this.locationType === 'zip') {
      this.address = '';
    } else {
      this.zip = '';
    }
  }

  handleAddressChange(e) {
    this.address = e.target.value;
  }

  handleRadiusChange(e) {
    const val = Number(e.detail.value);
    this.radius = Math.min(25, Math.max(1, Number.isNaN(val) ? 10 : val));
  }

  handleZipChange(e) {
    this.zip = e.detail.value;
  }

  handleOnlyMyMarketChange(e) {
    this.onlyMyMarket = e.target.checked;
  }

  // --------------------
  // Advanced
  // --------------------
  get advancedIcon() {
    return this.showAdvanced ? 'utility:chevrondown' : 'utility:chevronright';
  }

  toggleAdvanced() {
    this.showAdvanced = !this.showAdvanced;
  }

  handleBusinessKeyword(e) {
    this.businessKeyword = e.detail.value;
  }
  handleFromYear(e) {
    this.fromYear = e.detail.value;
  }
  handleToYear(e) {
    this.toYear = e.detail.value;
  }

  // --------------------
  // Reset
  // --------------------
  handleReset() {
    // reset filters (your existing code)
    this.category = 'Dining / Food / Beverage';
    this.subCategory = 'All';
    this.locationType = 'currentGPS';
    this.address = '';
    this.radius = 10;
    this.zip = '';
    this.onlyMyMarket = true;
    this.showAdvanced = false;

    this.businessKeyword = '';
    this.fromYear = '';
    this.toYear = '';

    this.selectedAddress = new Set();
    this.selectedBudget = new Set();
    this.selectedSales = new Set();
    this.selectedEmp = new Set();
    this.selectedQuick = new Set();

    this.lastApexRows = [];
    this.companies = [];

    // also clear banners + selection
    this.resetVfBanners();
    this.disableCreateLeads = false; // reset back to default (parent decides below)

    // franchise gate on reset
    const franchiseCount = (this.franchisesRaw || []).length;

    // If they have multiple franchises, force them back to the franchise selection card
    if (franchiseCount > 1) {
      this.showFranSelect = true;

      // clear chosen franchise so "Continue" requires a pick
      this.selectedFranchiseId = '';
      this.selectedFranchiseNumber = '';

      // prevent lead creation until they choose franchise
      this.disableCreateLeads = true;
    } else {
      // 0 or 1 franchise => stay on main screen
      this.showFranSelect = false;

      // If exactly 1, keep it selected (or reselect it)
      if (franchiseCount === 1) {
        this.selectedFranchiseId = this.franchisesRaw[0].id;
        this.selectedFranchiseNumber = this.franchisesRaw[0].franchiseNumber;
        this.disableCreateLeads = false;
      }
    }
  }

  // --------------------
  // Search -> Apex -> group
  // --------------------
  async handleSearch() {
    if (this.isSearching) return;
    this.resetVfBanners();

    // If Current GPS selected: WAIT for location or show message and stop
    if (this.locationType === 'currentGPS') {
      const ok = await this.ensureGeoReady();
      if (!ok) {
        this.toast('Location Needed', this.geoBannerText, 'warning');
        return;
      }
    }

    // Existing address/zip validations stay same
    if (this.isAddressMode) {
      if (!this.address || !this.address.trim()) {
        this.toast('Required', 'Please enter an address.', 'error');
        return;
      }
    } else if (this.isZipMode) {
      if (!this.zip || !this.zip.trim()) {
        this.toast('Required', 'Please enter a zip code.', 'error');
        return;
      }
    }

    this.radius = Math.min(25, Math.max(1, Number(this.radius || 10)));

    // clear previous results + show overlay
    this.isSearching = true;
    this.lastApexRows = [];
    this.companies = [];

    // ---------- payload ----------
    const payload = {
      selectedFranchiseId: this.selectedFranchiseId,
      selectedFranchiseNumber: this.selectedFranchiseNumber,

      category: this.category,
      subCategory: this.subCategory,

      locationType: this.locationType, // '' | 'address' | 'zip'
      address: this.isAddressMode ? this.address : null,
      zip: this.isZipMode ? this.zip : null,
      radius: this.radius,

      browserLat: String(this.currLat),
      browserLong: String(this.currLong),

      onlyMyMarket: this.onlyMyMarket,

      showAdvanced: this.showAdvanced,
      businessKeyword: this.businessKeyword,
      fromYear: this.fromYear,
      toYear: this.toYear,

      selectedAddressInfos: Array.from(this.selectedAddress),
      selectedAdBudgets: Array.from(this.selectedBudget),
      selectedLocationSales: Array.from(this.selectedSales),
      selectedEmployeeCounts: Array.from(this.selectedEmp),
      selectedQuickFilters: Array.from(this.selectedQuick)
    };

    // eslint-disable-next-line no-console
    console.log('ProspectFinder payload =', JSON.parse(JSON.stringify(payload)));

    try {
      const res = await search({ req: payload });

      // eslint-disable-next-line no-console
      console.log('ProspectFinder raw response =', JSON.parse(JSON.stringify(res)));

      const rows = res?.records || [];
      this.lastApexRows = [...rows];

      // eslint-disable-next-line no-console
      console.log('ProspectFinder rows count =', rows.length);

      const grouped = this.groupByCompany(rows);

      // IMPORTANT: assign new array so child rerenders on mobile
      this.companies = grouped.map((c) => ({
        ...c,
        leads: (c.leads || []).map((l) => ({ ...l }))
      }));

      // eslint-disable-next-line no-console
      console.log('ProspectFinder grouped companies =', JSON.parse(JSON.stringify(this.companies)));
    } catch (e) {
      // eslint-disable-next-line no-console
      console.error('Apex search error:', JSON.parse(JSON.stringify(e)));
      const msg =
        e?.body?.message ||
        e?.body?.pageErrors?.[0]?.message ||
        e?.message ||
        'Search failed (see console).';

      this.toast('Search Failed', msg, 'error');
    } finally {
      this.isSearching = false;
    }
  }

  // --------------------
  // Transform: Apex LeadRowDTO[] -> companies[]
  // --------------------
  groupByCompany(rows) {
    const map = new Map();

    (rows || []).forEach((r) => {
      const ld = r?.ld || {};
      const companyName = String(ld.Company || 'Unknown Company').trim();

      const addrKey = this.buildAddressKey(ld);
      const key = `${companyName}__${addrKey}`;

      if (!map.has(key)) {
        map.set(key, {
          id: key,
          name: companyName,
          address: this.formatAddress(ld),
          website: ld.Website || '',
          category: ld.ZVP_VIC_Category1__c || '',
          subCategory: ld.ZVP_VIC_Category2__c || '',
          dataSource: r.dataSource || 'VP',
          existingLead: !!r.existingLead,
          labelExisting: r.labelExisting || 'Add New',
          leads: []
        });
      }

      //  normalize + suppress: skip lead if no phone AND no email
      const phone = String(ld.Phone || '').trim();
      const email = String(ld.Email || '').trim();
      if (!phone && !email) {
        return; // skip this lead row completely
      }

      const leadId =
        ld.Id ||
        ld.ZVP_Data_Load_ID__c ||
        `${key}__lead__${map.get(key).leads.length}`;

      const leadObj = {
        id: leadId,
        name: this.formatContactName(ld, r),
        phone,
        email,
        rawLead: JSON.parse(JSON.stringify(ld)),
        labelExisting: r.labelExisting || 'Add New'
      };

      const existing = map.get(key).leads;
      const dup = existing.some(
        (x) =>
          (x.name || '') === (leadObj.name || '') &&
          (x.phone || '') === (leadObj.phone || '') &&
          (x.email || '') === (leadObj.email || '')
      );
      if (!dup) existing.push(leadObj);
    });

    // also hide companies that ended up with zero leads after filtering
    return Array.from(map.values()).filter((c) => (c.leads || []).length > 0);
  }

  buildAddressKey(ld) {
    const norm = (s) =>
      String(s || '')
        .toLowerCase()
        .trim()
        .replace(/\s+/g, ' ')
        .replace(/[.,#]/g, '');

    const street = norm(ld.Street);
    const city = norm(ld.City);
    const state = norm(ld.State);
    const zip5 = norm(ld.PostalCode).split('-')[0];

    return [street, city, state, zip5].filter(Boolean).join('__');
  }

  formatAddress(ld) {
    const parts = [];
    if (ld.Street) parts.push(ld.Street);

    const city = ld.City || '';
    const state = ld.State || '';
    const postal = ld.PostalCode || '';
    const line2 = [city, state].filter(Boolean).join(', ') + (postal ? ` ${postal}` : '');
    if (line2.trim()) parts.push(line2.trim());

    if (ld.Country) parts.push(ld.Country);

    return parts.join(' • ');
  }

  formatContactName(ld, row) {
    const fn = String(ld.FirstName || '').trim();
    const ln = String(ld.LastName || '').trim();
    const full = `${fn} ${ln}`.trim();
    if (full) return full;

    if (row?.firstLastName && row.firstLastName.trim()) return row.firstLastName.trim();
    return 'Unknown';
  }

  handleResultsSelection() {
    // keep your existing selection logic here
  }

  toast(title, message, variant) {
    this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
  }

  getBrowserLocation() {
    // mark as loading when they are in currentGPS mode (or on page load)
    this.geoLoading = true;
    this.geoStatus = 'loading';
    this.geoReady = false;
    this.currLat = null;
    this.currLong = null;

    if (!navigator.geolocation) {
      this.geoLoading = false;
      this.geoStatus = 'unsupported';
      return Promise.resolve(false);
    }

    const optionsFast = { enableHighAccuracy: false, timeout: 15000, maximumAge: 600000 };
    const optionsSlow = { enableHighAccuracy: false, timeout: 30000, maximumAge: 600000 };

    return new Promise((resolve) => {
      const onSuccess = (pos) => {
        this.currLat = pos.coords.latitude;
        this.currLong = pos.coords.longitude;
        this.geoReady = true;

        this.geoStatus = 'ready';
        this.geoLoading = false;

        resolve(true);
      };

      const onError = (err) => {
        this.geoReady = false;
        this.geoLoading = false;

        if (err?.code === 1) this.geoStatus = 'denied';
        else if (err?.code === 2) this.geoStatus = 'unavailable';
        else if (err?.code === 3) this.geoStatus = 'timeout';
        else this.geoStatus = 'unavailable';

        resolve(false);
      };

      navigator.geolocation.getCurrentPosition(
        onSuccess,
        (err) => {
          if (err?.code === 3) {
            navigator.geolocation.getCurrentPosition(onSuccess, onError, optionsSlow);
          } else {
            onError(err);
          }
        },
        optionsFast
      );
    });
  }

  resetVfBanners() {
    this.showVfBanner = false;
    this.bannerSuccess = false;
    this.bannerDuplicate = false;
    this.savedCount = 0;
    this.duplicateCount = 0;
    this.duplicateLeadRows = [];
  }

  async handleCreateLeads(event) {
    if (!this.selectedFranchiseId || !this.selectedFranchiseNumber) {
      this.toast('Franchise Required', 'Please select a franchise before creating leads.', 'error');
      return;
    }
    if (this.isCreating) return;

    const selectedLeads = event?.detail?.selectedLeads || [];
    if (!selectedLeads.length) {
      this.toast('Required', 'Please select at least one prospect.', 'error');
      return;
    }

    this.resetVfBanners();
    this.isCreating = true;

    try {
      const res = await saveSelected({
        selectedLeads,
        selectedFranchiseId: this.selectedFranchiseId,
        selectedFranchiseNumber: this.selectedFranchiseNumber
      });

      this.savedCount = res?.savedCount || 0;
      if (this.savedCount > 0) {
        this.showVfBanner = true;
        this.bannerSuccess = true;
      }

      if ((res?.savedCount || 0) === 0 && (res?.duplicateLeads || []).length === 0) {
        this.toast('Save Failed', 'No leads were created. Check messages for details.', 'error');
      }

      const dupLeads = res?.duplicateLeads || [];
      this.duplicateCount = dupLeads.length;
      if (this.duplicateCount > 0) {
        this.showVfBanner = true;
        this.bannerDuplicate = true;

        this.duplicateLeadRows = dupLeads.map((l) => ({
          id: l.Id,
          company: l.Company,
          ownerName: l.Owner?.Name || '',
          lastModified: l.LastModifiedDate,
          leadUrl: `/lightning/r/Lead/${l.Id}/view`
        }));
      }

      const child = this.template.querySelector('c-lwc-prospect-finder-results-table');
      if (child) child.resetSelection();
    } catch (e) {
      const msg =
        e?.body?.message ||
        e?.body?.pageErrors?.[0]?.message ||
        e?.message ||
        'Save failed.';
      this.toast('Save Failed', msg, 'error');
    } finally {
      this.isCreating = false;
    }
  }

  handleAccessContinue() {
    this.showAccessError = false;
    this.disableCreateLeads = true;
  }

  async ensureGeoReady() {
    if (this.geoReady && this.currLat != null && this.currLong != null) {
      return true;
    }
    return await this.getBrowserLocation();
  }

  openHelp = () => {
    this.showHelp = true;
  };

  closeHelp = () => {
    this.showHelp = false;
  };

   handleGoToLeads() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Lead',
                actionName: 'list'
            },
            state: {
                filterName: 'Recent' 
            }
        });
    }
}