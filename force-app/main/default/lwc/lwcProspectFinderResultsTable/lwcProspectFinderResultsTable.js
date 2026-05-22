import { LightningElement, api, track } from 'lwc';

export default class ProspectFinderResultsTable extends LightningElement {
    @api companies = []; // [{id,name,address,website,category,subCategory,leads:[{id,name,phone,email}]}]

    @track expandedById = {};
    @track selectedCompanies = new Set(); // companies that have any selected leads (or were selected via company checkbox)
    @track selectedLeadsByCompany = {};   // { companyId: Set(leadId) }
    @api isCreating = false;
    // ---------- counts ----------
    get companyCount() {
        return (this.companies || []).length;
    }
@api disableCreate = false;   // parent will pass this
    get totalLeadCount() {
        return (this.companies || []).reduce((sum, c) => sum + (c.leads || []).length, 0);
    }

    get selectedLeadCount() {
        let count = 0;
        Object.keys(this.selectedLeadsByCompany || {}).forEach(cid => {
            count += (this.selectedLeadsByCompany[cid] ? this.selectedLeadsByCompany[cid].size : 0);
        });
        return count;
    }

    // Header checkbox checked when ALL leads are selected
    get allCompaniesSelected() {
        return this.totalLeadCount > 0 && this.selectedLeadCount === this.totalLeadCount;
    }

    // Header checkbox indeterminate when SOME leads selected
    get headerIndeterminate() {
        return this.selectedLeadCount > 0 && this.selectedLeadCount < this.totalLeadCount;
    }

    get hasSelectedLeads() {
        return this.selectedLeadCount > 0;
    }

    get createLeadsLabel() {
        return `Create ${this.selectedLeadCount} Leads`;
    }

    // ---------- view model ----------
    get vmCompanies() {
        return (this.companies || []).map((c, idx) => {
            const expanded = !!this.expandedById[c.id];
            const stripe = idx % 2 === 1;
            const rowClass = `grid company-row ${stripe ? 'stripe' : ''}`;

            const leadsSet = this.selectedLeadsByCompany[c.id] || new Set();
            const leads = (c.leads || []).map(l => ({
                ...l,
                selected: leadsSet.has(l.id),
                emailHref: l.email ? `mailto:${l.email}` : '#',
                 badgeClass: (l.labelExisting === 'Update') ? 'pf-badge pf-badge_update' : 'pf-badge pf-badge_new'
            }));

            return {
                ...c,
                expanded,
                rowClass,
                chevronIcon: expanded ? 'utility:chevrondown' : 'utility:chevronright',
                leadsCount: (c.leads || []).length,
                websiteHref: c.website ? (c.website.startsWith('http') ? c.website : `https://${c.website}`) : '#',
                leads,

                // Company checkbox behavior
                selected: this.selectedCompanies.has(c.id)
            };
        });
    }
    // ---------- expand/collapse ----------
    toggleCompanyExpand(event) {
        const id = event.currentTarget.dataset.id;
        this.expandedById = { ...this.expandedById, [id]: !this.expandedById[id] };
    }

    handleExpandAll() {
        const next = {};
        (this.companies || []).forEach(c => { next[c.id] = true; });
        this.expandedById = next;
    }

    handleCollapseAll() {
        this.expandedById = {};
    }

    // ---------- HEADER select all ----------
    toggleSelectAllCompanies(event) {
         if (this.disableCreate) return;
        const checked = event.target.checked;

        if (!checked) {
            this.selectedCompanies = new Set();
            this.selectedLeadsByCompany = {};
            this.fireSelectionChange();
            return;
        }

        const nextCompanies = new Set();
        const nextLeadsMap = {};

        (this.companies || []).forEach(c => {
            nextCompanies.add(c.id);
            nextLeadsMap[c.id] = new Set((c.leads || []).map(l => l.id));
        });

        this.selectedCompanies = nextCompanies;
        this.selectedLeadsByCompany = nextLeadsMap;

        this.fireSelectionChange();
    }

    // ---------- Company checkbox ----------
    toggleCompanySelection(event) {
         if (this.disableCreate) return;
        const id = event.target.dataset.id;
        const checked = event.target.checked;

        const nextCompanies = new Set(this.selectedCompanies);
        const nextLeadsMap = { ...(this.selectedLeadsByCompany || {}) };

        const company = (this.companies || []).find(c => c.id === id);
        const allLeadIds = (company?.leads || []).map(l => l.id);

        if (checked) {
            nextCompanies.add(id);
            nextLeadsMap[id] = new Set(allLeadIds);
        } else {
            nextCompanies.delete(id);
            delete nextLeadsMap[id];
        }

        this.selectedCompanies = nextCompanies;
        this.selectedLeadsByCompany = nextLeadsMap;

        this.fireSelectionChange();
    }

    // ---------- Lead checkbox ----------
    toggleLeadSelection(event) {
        if (this.disableCreate) return; 
        const companyId = event.target.dataset.companyId;
        const leadId = event.target.dataset.leadId;
        const checked = event.target.checked;

        const current = this.selectedLeadsByCompany[companyId] || new Set();
        const nextSet = new Set(current);

        if (checked) nextSet.add(leadId);
        else nextSet.delete(leadId);

        const nextLeadsMap = { ...(this.selectedLeadsByCompany || {}) };
        const nextCompanies = new Set(this.selectedCompanies);

        if (nextSet.size === 0) {
            delete nextLeadsMap[companyId];
            nextCompanies.delete(companyId);
        } else {
            nextLeadsMap[companyId] = nextSet;
            nextCompanies.add(companyId);
        }

        this.selectedLeadsByCompany = nextLeadsMap;
        this.selectedCompanies = nextCompanies;

        this.fireSelectionChange();
    }

    // ---------- Create leads click ----------
handleCreateLeads() {
    if (this.disableCreate) return;
  const selectedLeads = [];

  (this.companies || []).forEach((c) => {
    const set = this.selectedLeadsByCompany[c.id];
    if (!set || set.size === 0) return;

    (c.leads || []).forEach((l) => {
      if (set.has(l.id) && l.rawLead) {
        selectedLeads.push(l.rawLead);
      }
    });
  });

  this.dispatchEvent(
    new CustomEvent('createleads', {
      detail: { selectedLeads }
    })
  );
}


    // ---------- bubble selection ----------
    fireSelectionChange() {
        const leads = {};
        Object.keys(this.selectedLeadsByCompany || {}).forEach(cid => {
            leads[cid] = Array.from(this.selectedLeadsByCompany[cid] || []);
        });

        this.dispatchEvent(new CustomEvent('selectionchange', {
            detail: {
                companyIds: Array.from(this.selectedCompanies),
                leadIdsByCompany: leads
            }
        }));
    }

    @api resetSelection() {
  this.selectedCompanies = new Set();
  this.selectedLeadsByCompany = {};
  this.expandedById = {};
  this.fireSelectionChange();
}
}