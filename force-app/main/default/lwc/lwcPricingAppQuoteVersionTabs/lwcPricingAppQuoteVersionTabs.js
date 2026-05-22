import { LightningElement, api, track } from 'lwc';

export default class LwcPricingAppQuoteVersionTabs extends LightningElement {

    // =================== API ================
    @api mailingNumber;
    
    @api
    set versions(value) {

        this._versions = Array.isArray(value)
            ? value.map(v => ({ ...v }))
            : [];

        this._rebuildDecoratedVersions();

        if (!this._versions.length) {
            this.selectedVersionKey = null;
            return;
        }

        const safeIndex =
            typeof this.activeVersionIndex === 'number' &&
            this.activeVersionIndex < this._versions.length
                ? this.activeVersionIndex
                : 0;

        const v = this._decoratedVersions[safeIndex];

        this.selectedVersionKey =
            v?.id || `${this.mailingNumber}-${safeIndex}`;

        this.isDropdownReady = true;
    }

    get versions() {
        return this._versions;
    }
    
 
    @api
    set activeVersionIndex(value) {
        this._activeVersionIndex = value;
        this._rebuildDecoratedVersions();

        const decorated = this._decoratedVersions;

        // only reset if NOT in rename flow
        if (this.editingIndex !== value) {
            this.editingIndex = null;
        }

        if (!decorated.length) return; // CRITICAL

        const safeIndex =
            value < decorated.length ? value : 0;

        const v = decorated[safeIndex];

        if (v?.key) {
            this.selectedVersionKey = v.key;
        }
    }

    get activeVersionIndex() {
        return this._activeVersionIndex;
    }
    
    //=====================Local Vars========================
    @track _versions = [];
    @track _decoratedVersions = [];
    @track renameDraft = '';
    maxVisibleTabs  = 6;
    @track selectedVersionKey;
    @track isDropdownReady = false;
    @track showMenu = false;
    @track forceTabMode = false;
    hasInitializedTabs = false;

    _editingIndex = null;

    set editingIndex(value) {
        this._editingIndex = value;
        this._rebuildDecoratedVersions(); // 🔥 FORCE refresh
    }


    //=================GETTERS=========================
    get editingIndex() {
        return this._editingIndex;
    }

    get isEditing() {
            return this.editingIndex !== null;
        }

    get useDropdown() {
        console.log('useDropdown: ', this.forceTabMode, this.maxVisibleTabs, this.decoratedVersions?.length || 0);
  
        const count = this.decoratedVersions?.length || 0;
        return !this.forceTabMode && count >= this.maxVisibleTabs;
    }

    get hasVersions() {
        return (this.decoratedVersions || []).length > 0;
    }

    get hasMultipleVersions() {
        return (this._versions?.length || 0) > 1;
    }

    get decoratedVersions() {
        return this._decoratedVersions;
    }


    get versionOptions() {
        const opts = this.decoratedVersions.map(v => ({
            label: v.versionLabel,
            value: v.key
        }));

        console.log('OPTIONS:', JSON.stringify(opts));

        return opts;
    }

    
    get activeVersionKey() {
        const active = this.decoratedVersions?.find(v => v.isActive);
        return active?.key || this.decoratedVersions?.[0]?.key;
    }

    get activeVersionIndexComputed() {
        return this.decoratedVersions?.findIndex(v => v.isActive) ?? -1;
    }

    get activeVersionLabel() {
        const active = this.decoratedVersions?.find(v => v.isActive);
        return active?.versionLabel || 'Select Version';
    }

    //================= LIFE CYCLE ========================= 

    connectedCallback() {
        this.updateMaxTabs();
        window.addEventListener('resize', this.handleResize);
        document.addEventListener('click', this.handleOutsideClick);
    }

    renderedCallback() {
        console.log('VERSION TABS INPUT:', this.versions?.length);

        if (!this.hasInitializedTabs) {
            this.updateMaxTabs();
        }

        if (this.isEditing) {
            const input = this.template.querySelector('lightning-input');
            if (input) input.focus();
        }

    }

    disconnectedCallback() {
        window.removeEventListener('resize', this.handleResize);
        document.removeEventListener('click', this.handleOutsideClick);
    }


    //================= EVENT HANDLERS =========================    

    isEditingVersion(index) {
        return this.editingIndex === index;
    }

    initializeDropdown() {
        const versions = Array.isArray(this._versions)
            ? this._versions
            : [];

        if (!versions.length) return;

        const index =
            typeof this.activeVersionIndex === 'number'
                ? this.activeVersionIndex
                : 0;

        const safeIndex =
            index < versions.length ? index : 0;

        const v = versions[safeIndex];

        if (!v) return; // critical guard

        this.selectedVersionKey =
            v.id || `${this.mailingNumber}-${safeIndex}`;

        this.isDropdownReady = true;
    }


    handleOutsideClick = (event) => {
        if (!this.template.contains(event.target)) {
            this.showMenu = false;
        }
    };

    handleResize = () => {
        this.updateMaxTabs();
    };

    updateMaxTabs() {
        if (this.hasInitializedTabs) return; //  stop loop

        const container = this.template.querySelector('.version-main');
        const width = container?.offsetWidth;

        if (!width || width < 100) return;

        if (width < 400) this.maxVisibleTabs = 4;
        else if (width < 600) this.maxVisibleTabs = 5;
        else this.maxVisibleTabs = 11;

        this.hasInitializedTabs = true; //  lock it
    }

    handleTabClick(event) {
        if (this.isEditing) return;

        const index = Number(event.currentTarget.dataset.index);
        if (isNaN(index)) return;

        //  CLEAR EDIT MODE
        this.editingIndex = null;

        this.dispatchEvent(new CustomEvent('versionchange', {
            detail: {
                mailingNumber: this.mailingNumber,
                index
            }
        }));
    }

    handleKey(event) {

        console.log('Key event:', event.key, 'editingIndex:', this.editingIndex);
        if (event.key === 'Enter') {
            this.handleRenameSave();
        }

        if (event.key === 'Escape') {
            this.handleRenameCancel();
        }
    }

    handleRename(event) {
        event.stopPropagation();

        const index = Number(event.currentTarget.dataset.index);
        if (isNaN(index)) return;

        const versions = Array.isArray(this.versions) ? this.versions : [];
        const v = versions[index];
        if (!v) return;

        //  STEP 1: switch active version FIRST
        this.dispatchEvent(new CustomEvent('versionchange', {
            detail: {
                mailingNumber: this.mailingNumber,
                index
            }
        }));

        //  STEP 2: delay mode switch + editing until after rerender
        setTimeout(() => {
            this.forceTabMode = true;
            this.editingIndex = index;
            this.renameDraft = v.versionName || '';
            this.showMenu = false;
        }, 0);
    }

    handleRenameChange(event) {
        this.renameDraft = event.target.value;
        console.log('Rename draft updated:', this.renameDraft);
    }

    handleRenameSave(event) {
        if (event) {
            event.stopPropagation();
            event.preventDefault();
        }

        const name = (this.renameDraft || '').trim();
        const index = this.editingIndex;

        if (!name || index === null) {
            this.editingIndex = null;
            this.forceTabMode = false;
            return;
        }

        this.editingIndex = null;
        this.forceTabMode = false;

        this.dispatchEvent(
            new CustomEvent('renameversion', {
                detail: {
                    mailingNumber: this.mailingNumber,
                    index,
                    name
                }
            })
        );
    }

    handleRenameCancel(event) {

        event.stopPropagation();

        this.editingIndex = null;
        this.forceTabMode = false;

    }

    handleDelete(event) {

        event.stopPropagation();
        event.preventDefault();

        const key = event.currentTarget.dataset.key;
        const index = Number(event.currentTarget.dataset.index);

        this.dispatchEvent(
            new CustomEvent('deleteversion', {
                detail: {
                    mailingNumber: this.mailingNumber,
                    index
                }
            })
        );
    }

    handleAddVersion() {
        // reset editing before firing event
        this.editingIndex = null;
        this.forceTabMode = false;

        this.dispatchEvent(
            new CustomEvent('addversion', {
                detail: { mailingNumber: this.mailingNumber }
            })
        );

    }


    _rebuildDecoratedVersions() {
        try{
            const tabColors = [
                'version-color-1',
                'version-color-2',
                'version-color-3',
                'version-color-4',
                'version-color-5',
                'version-color-6'
            ];

            const versions = Array.isArray(this._versions) ? this._versions : [];

            const safeActiveIndex =
                typeof this._activeVersionIndex === 'number' &&
                this._activeVersionIndex >= 0
                    ? this._activeVersionIndex
                    : 0;

            this._decoratedVersions = versions
                .map((v, i) => {
                    if (!v) return null;

                    const marketJobs = Array.isArray(v?.marketJobs)
                        ? v.marketJobs
                        : [];

                    const ntaCount = marketJobs.reduce(
                        (total, m) => total + (m?.ntas?.length || 0),
                        0
                    );

                    const versionName = v.versionName || `V${i + 1}`;

                    return {
                        ...v,
                       // key: String(v.id || `${this.mailingNumber}-${i}-${v.versionName}`),
                        key: String(v.id || `${this.mailingNumber}-${i}`),
                        versionIndex: i,
                        versionLabel:
                            ntaCount > 0
                                ? `${versionName} (${ntaCount})`
                                : versionName,
                        ntaCount,
                        tabClass: `version-tab ${tabColors[i % tabColors.length]} ${
                            safeActiveIndex === i ? 'active' : ''
                        }`,
                        isActive: safeActiveIndex === i,
                        isEditing: this.editingIndex === i
                    };
                })
                .filter(Boolean);
        } catch (e) {
            console.error('VERSION TAB CRASH:', e);
            this._decoratedVersions = [];
        }
    }



    handleDropdownRename() {
        const index = this.activeVersionIndexComputed;

        if (index >= 0) {
            this.editingIndex = index;
            const version = this.versions[index];
            this.renameDraft = version?.versionName || '';
        }
    }

    handleDropdownDelete() {
        const index = this.activeVersionIndexComputed;

        if (index >= 0) {
            this.dispatchEvent(new CustomEvent('deleteversion', {
                detail: {
                    mailingNumber: this.mailingNumber,
                    index
                }
            }));
        }
    }


    toggleMenu(event) {
        event.stopPropagation();
        this.showMenu = !this.showMenu;
    }

    handleMenuSelect(event) {
        const index = Number(event.currentTarget.dataset.index);
        if (isNaN(index)) return;

        //  CLEAR EDIT MODE
        this.editingIndex = null;

        this.dispatchEvent(new CustomEvent('versionchange', {
            detail: {
                mailingNumber: this.mailingNumber,
                index
            }
        }));

        setTimeout(() => {
            this.showMenu = false;
        }, 0);
    }


}