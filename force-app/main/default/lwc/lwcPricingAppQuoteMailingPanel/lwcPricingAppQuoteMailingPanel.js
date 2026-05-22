import { LightningElement, api, track } from 'lwc';

export default class LwcPricingAppQuoteMailingPanel extends LightningElement {

    /* ================= API ================= */
    @api mailingCount;
    @api marketJobs;
    @api engine;
    

    /* ================= LOCAL ONLY ================= */

    @track _refreshKey = 0;
    @track activeVersionMailing = null;
    @track activeSections = [];
    @track activeVersionByMailing = {};
    @track _lastProductKey;
    @track _productClone;

    
    
    /* ================= GETTERS ================= */

    get product() {
       return this._productClone;
    }

    get mailings() {
       // this._refreshKey;
        return (this.product?.mailings || []).map(m => ({
            ...m,
            versions: [...(m.versions || [])]
        }));
    }

    get hasMailings() {
        console.log('this.mailings.length: ' , this.mailings.length);
        return this.mailings.length > 0;
    }


    get mailingSlots() {
        console.log('mailingSlots');

        console.log(
            'MAILING PANEL PRODUCT KEY:',
            this.product?.key
        );

        console.log(
            'MAILING PANEL VERSION COUNT:',
            this.product?.mailings?.[0]?.versions?.length
        );

        const mailings = this.product?.mailings || [];

        try {
            return mailings.filter(m => m).map((mailing, index) => {

                const mailingNumber = mailing?.mailingNumber;
                if (!mailingNumber) return null;

                const versions = Array.isArray(mailing?.versions)
                    ? [...mailing.versions]
                    : [];

                console.log('ACTUAL VERSION LENGTH:', mailing.versions?.length);

                const mailingHasNTAs = versions.some(v =>
                    (v?.marketJobs || []).some(m => (m?.ntas || []).length)
                );

                const previousMailing = index > 0 ? mailings[index - 1] : null;

                const previousMailingHasNTAs =
                    Array.isArray(previousMailing?.versions) &&
                    previousMailing.versions.some(v =>
                        (v?.marketJobs || []).some(m => (m?.ntas || []).length)
                    );

                const activeIndex =
                    this.activeVersionByMailing?.[mailingNumber] ?? 0;
                
                let marketSet = new Set();
                let ntas = 0;
                let ntaQty = 0;
                let versionCount = versions.length;
                
                let earliestMailDate = null;


                (Array.isArray(mailing.versions) ? mailing.versions : []).forEach(v => {
                    (v?.marketJobs || []).forEach(m => {

                        if (m?.franchiseId) {
                            marketSet.add(m.franchiseId);
                        }

                        const ntaList = m?.ntas || [];

                        ntas += ntaList.length;

                        ntaList.forEach(n => {
                            ntaQty += (n?.qty || 0);
                        });

                        let date = null;

                        if (m?.mailDate) {
                            const parts = m.mailDate.split('/'); // MM/DD/YYYY

                            if (parts.length === 3) {
                                const [month, day, year] = parts;
                                date = new Date(year, month - 1, day);
                            }
                        }

                        if (date && !isNaN(date)) {
                            if (!earliestMailDate || date < earliestMailDate) {
                                earliestMailDate = date;
                            }
                        }


                    });
                });

                let markets = marketSet.size;

                let label = `Mailing ${mailing?.mailingNumber || ''}`;

                console.log('label', earliestMailDate, versionCount, markets, ntas, ntaQty);
                if (earliestMailDate) {
                    const formatted = earliestMailDate.toLocaleDateString('en-US');
                    label += ` [${formatted}]`; // space before bracket included
                }

                if (versionCount && versionCount > 1) {
                    label += ` • ${versionCount} Version${versionCount > 1 ? 's' : ''}`;
                }
                
                if (markets) {
                    label += ` • ${markets} Market${markets > 1 ? 's' : ''}`;
                }

                if (ntas) {
                    let formattedQty = ntaQty.toLocaleString(); 
                    label += ` • ${ntas} NTA${ntas > 1 ? 's' : ''} [${formattedQty}]`;
                }

                return {
                    ...mailing,
                    key: String(mailingNumber), 
                    mailingNumber,
                    label,
                    versions,
                    activeVersionIndex: activeIndex,
                    showAddVersion: this.product?.allowVersions ,
                    showCopyPrevious:
                        this.product?.allowVersions &&
                        mailingNumber > 1 &&
                        previousMailingHasNTAs &&
                        !mailingHasNTAs
                };

            }).filter(Boolean);
        } catch (e) {
            console.error('MAILING SLOTS CRASH:', e);
            throw e;
        }

    }



    /* ================= INITIALIZATION ================= */

    connectedCallback() {
        console.log('Mailing Panel connected, subscribing to engine', this.engine);
        if (!this.engine) return;

        const handleUpdate = () => {
            const p = this.engine.getActiveProduct();

            console.log(
                'MAILING PANEL ENGINE UPDATE, product key:',
                p?.key,
                this._lastProductKey
            );

            const isNewProduct = this._lastProductKey !== p?.key;
            this._lastProductKey = p?.key;

            this._productClone = p;

            const mailings = this._productClone?.mailings || [];

            // set first mailing when data exists
            if (mailings.length && (isNewProduct || !this.activeSections?.length)) {
                console.log('SETTING FIRST MAILING OPEN');

                this.activeSections = [
                    String(mailings[0].mailingNumber)
                ];
            }
        };

        // subscribe
        this.engine.subscribe(handleUpdate);

        // CRITICAL: run once immediately
        handleUpdate();
    }


    /* ================= EVENT HANDLERS ================= */

    handleVersionChange(event) {
        const { mailingNumber, index } = event.detail;

        this.activeVersionByMailing = {
            ...this.activeVersionByMailing,
            [mailingNumber]: index
        };
    }
    
    handleAddVersion(event) {
        console.log('Add Version clicked');

        if (!this.engine.canProceed('You have unsaved NTAs. Discard changes and continue?')) {
            return;
        }

        let mailingNumber;

        if (event.detail?.mailingNumber !== undefined) {
                mailingNumber = event.detail.mailingNumber;
            } else if (event.currentTarget?.dataset?.index) {
                mailingNumber = Number(event.currentTarget.dataset.index);
            }

            if (mailingNumber === undefined) return;

            const mailing = this.product.mailings.find(
                m => m.mailingNumber === mailingNumber
            );

            const nextIndex = (mailing?.versions?.length || 0); // next index

            this.engine.addVersion(this.product.key, mailingNumber);

            //  SET ACTIVE TO NEW VERSION
            this.activeVersionByMailing = {
                ...this.activeVersionByMailing,
                [mailingNumber]: nextIndex
            };
    }


    handleRenameVersion(event) {
        const { mailingNumber, index, name } = event.detail;

        this.engine.renameVersion(
            this.product.key,
            mailingNumber,
            index,
            name
        );

    }

    handleDeleteVersion(event) {

        const { mailingNumber, index } = event.detail;

        this.engine.deleteVersion(
            this.product.key,
            mailingNumber,
            index
        );

    }


    handleCopyPreviousMailing(event) {
        const mailingNumber = Number(event.currentTarget.dataset.index);
 
        this.engine.copyFromPreviousMailing(
            this.product.key,
            mailingNumber
        );
    }



}