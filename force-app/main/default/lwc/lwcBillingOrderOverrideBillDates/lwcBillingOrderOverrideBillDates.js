import { LightningElement, api, track } from 'lwc';
import getCombinedBundles from '@salesforce/apex/ZVP_LightningDataServiceController.getCombinedBundles';
import isOverRideBillingDatesAllowed from '@salesforce/apex/ZVP_LightningDataServiceController.isOverRideBillingDatesAllowed';
import saveOrderItems from '@salesforce/apex/ZVP_LightningDataServiceController.saveOrderItems';
import invoiceNow from '@salesforce/apex/ZVP_LightningDataServiceController.InvoiceNow';
import paymentConsents from '@salesforce/apex/ZVP_LightningDataServiceController.getPaymentConsents';
import { NavigationMixin } from 'lightning/navigation';

export default class BillingOrderOverrideBillDates extends NavigationMixin(LightningElement) {
    @api recordId;
    @api sObjectName;

    @track loading = true;
    @track informationMessage;
    @track errorMessage;
    @track orderItemTree = [];
    @track flattenedTree = [];
    @track overRideBillingDatesAllowed = false;
    @track includeCompleted = false;

    // Map contractId => consents
   @track contractConsentsMap = new Map();

   @track fullFlattenedTree = [];

    connectedCallback() {
        // Auto-detect recordId and sObjectName from URL if missing
        if (!this.recordId || !this.sObjectName) {
            const match = window.location.pathname.match(/\/([a-zA-Z0-9]+)\/([a-zA-Z0-9]{15,18})\/view/);
            if (match) {
                this.sObjectName = match[1];
                this.recordId = match[2];
            }
        }

        if (!this.recordId) {
            this.errorMessage = 'RecordId is undefined. Cannot continue.';
            this.loading = false;
            return;
        }

        this.initializeComponent();
    }

    async initializeComponent() {
        try {
            this.loading = true;

            // Check authorization
            this.overRideBillingDatesAllowed = await isOverRideBillingDatesAllowed();

            // Load order item bundles
            await this.loadBundles();

            this.loading = false;
        } catch (err) {
            this.errorMessage = err?.body?.message || 'Initialization failed';
            this.loading = false;
        }
    }

    async loadBundles() {
        let accountId = this.sObjectName === 'Account' ? this.recordId : null;
        let orderOrContractId = this.sObjectName !== 'Account' ? this.recordId : null;

        const orderItems = await getCombinedBundles({ orderOrContractId, idType: this.sObjectName, accountId });
        console.log('Order Items...'+JSON.stringify(orderItems));
        this.orderItemTree = this.buildTree(orderItems);
        this.fullFlattenedTree = this.flattenTree(this.orderItemTree);  // always keep full data
        this.flattenedTree = this.flattenTree(this.orderItemTree);
        this.markFirstRevised(this.flattenedTree);
        this.filterCompleted();

        // Load Payment Consents after tree is ready
        await this.fetchConsents();
        this.loading = false;
    }

    markFirstRevised(flattenedTree) {
    const firstRevised = new Set();

    flattenedTree.forEach(item => {
        if (item.hasRevisions) {
            const key = item.label; // or type/category if you have one
            if (!firstRevised.has(key)) {
                item.showChevronForRevised = true;
                firstRevised.add(key);
            } else {
                item.showChevronForRevised = false;
            }
        } else {
            item.showChevronForRevised = false;
        }
    });
}
async fetchConsents() {
    console.log('Fetching consents for:', this.recordId, this.sObjectName);

    try {
        const consents = await paymentConsents({ recordId: this.recordId, sObjectName: this.sObjectName });
        console.log('Raw consents response:', consents);

        // Map: contractId => consents array
        this.contractConsentsMap = new Map();
        consents.forEach(wrapper => {
            this.contractConsentsMap.set(wrapper.contractId, wrapper.consents);
        });

        // Attach consents to master list (fullFlattenedTree), not just filtered
        this.fullFlattenedTree.forEach(item => {
            if (item.isRootItem && item.contractId) {
                const consents = this.contractConsentsMap.get(item.contractId);
                item.paymentConsentGroups = this.prepareConsentGroups(consents);
            } else {
                item.paymentConsentGroups = [];
            }
        });

        // Re-apply filtering so flattenedTree stays in sync
        this.filterCompleted();

        console.log('Full flattened tree with consents:', this.fullFlattenedTree);
    } catch (err) {
        console.error('Failed to fetch Payment Consents', err);
        this.errorMessage = err?.body?.message || 'Failed to load Payment Consents';
    }
}


    prepareConsentGroups(consents) {
        if (!consents) return [];

        const mapGroups = new Map();
        consents.forEach(c => {
            const type = c.ZVP_Payment_Recurrence__c || 'Other';
            if (!mapGroups.has(type)) mapGroups.set(type, []);
            mapGroups.get(type).push(c);
        });

        return Array.from(mapGroups.entries()).map(([type, items]) => ({
            type,
            consents: items,
            show: false,
            badgeClass: 'slds-badge slds-theme_info'
        }));
    }

    // ---------------- Existing Methods ----------------
buildTree(orderItems) {
    if (!orderItems) return [];

    let outputOrderItems = [];

    Object.keys(orderItems).forEach(bundleKey => {
        const lines = orderItems[bundleKey];
        const groupedById = {};

        // Create nodes for each line
        lines.forEach(record => {
            groupedById[record.Id] = {
                record,
                id: record.Id,
                OrderItemNumber: record.OrderItemNumber || '',
                ServiceDate: record.ServiceDate || null,
                contract: record.ZVP_Contract_Number__c || '',
                InvRunStatus: record.blng__InvoiceRunProcessingStatus__c || '',
                label: record.Product2?.Name || 'No Name',
                totalAmount: record.ZVP_Total_Amount_With_Tax__c || 0,
                estNextCharge: record.ZVP_Estimated_Next_Charge_Amount__c || 0,
                totalQuantity: record.SBQQ__OrderedQuantity__c || 0,
                userOverrideDate: record.blng__OverrideNextBillingDate__c || null,
                // initial value (will be overwritten by aggregated value below)
                isCompletedBundle: ['Completed', 'Will Not Invoice'].includes(record.blng__InvoiceRunProcessingStatus__c),
                children: [],
                revisedLines: [],
                hasChildren: false,
                hasRevisions: false,
                isDirty: false,
                contractId: record.Order?.ZVP_Contract__c || null
            };
        });

        // Link children and revisions
        lines.forEach(item => {
            const curr = groupedById[item.Id];

            if (item.SBQQ__RevisedOrderProduct__c && groupedById[item.SBQQ__RevisedOrderProduct__c]) {
                // Only push to revisedLines, do NOT push into children to avoid duplicates
                groupedById[item.SBQQ__RevisedOrderProduct__c].revisedLines.push(curr);
            } else if (item.SBQQ__RequiredBy__c && groupedById[item.SBQQ__RequiredBy__c]) {
                groupedById[item.SBQQ__RequiredBy__c].children.push(curr);
            } else {
                // Root-level items
                outputOrderItems.push(curr);
            }
        });

        // Update flags
        Object.values(groupedById).forEach(item => {
            item.hasChildren = item.children.length > 0;
            item.hasRevisions = item.revisedLines.length > 0;
        });

        //---- New: compute aggregated isCompletedBundle per bundle (root) ----
        const completedStatuses = new Set(['Completed', 'Will Not Invoice']);
        const computeBundleCompleted = (node) => {
            // if node.record is missing treat as not completed
            const status = node.record?.blng__InvoiceRunProcessingStatus__c || '';
            // node must itself be in a completed-like status
            if (!completedStatuses.has(status)) return false;

            // all revised lines must be completed
            if (node.revisedLines && node.revisedLines.length) {
                for (const r of node.revisedLines) {
                    if (!computeBundleCompleted(r)) return false;
                }
            }

            // all children must be completed
            if (node.children && node.children.length) {
                for (const c of node.children) {
                    if (!computeBundleCompleted(c)) return false;
                }
            }

            return true; // node + all descendants are completed-like
        };

        // Apply aggregated completion flag to each root-level item in this bundle
        outputOrderItems.forEach(rootItem => {
            // Only apply to roots that belong to this bundleKey; safer to check by presence in groupedById
            // but here outputOrderItems contains roots for this bundleKey only because we push within loop
            rootItem.isCompletedBundle = computeBundleCompleted(rootItem);
        });

        // Note: if your orderItems object groups multiple bundles (bundleKey covers that),
        // we only computed for roots pushed in outputOrderItems for this iteration.
    });

    return outputOrderItems;
}

filterCompleted() {
    // Step 1: filter root bundles based on toggle
    let visibleRoots = this.fullFlattenedTree.filter(item => 
        item.isRootItem && (!item.isCompletedBundle || this.includeCompleted)
    );

    // Step 2: regenerate flattened tree
    // Make sure flattenTree keeps `userOverrideDate` and `billingDateClass`
    this.flattenedTree = this.flattenTree(visibleRoots).map(item => {
        // find the matching item in fullFlattenedTree to restore overrides
        const original = this.fullFlattenedTree.find(i => i.id === item.id);
        return {
            ...item,
            userOverrideDate: original?.userOverrideDate ?? item.userOverrideDate,
            billingDateClass: original?.billingDateClass ?? item.billingDateClass,
            isDirty: original?.isDirty ?? item.isDirty
        };
    });
}

    handleCheck(event) {
        this.includeCompleted = event.target.checked;
        this.filterCompleted();
    }
handleDateChange(event) {
    const id = event.target.dataset.id;
    const value = event.target.value;

    // Update root + children in fullFlattenedTree (this persists data!)
    this.fullFlattenedTree = this.fullFlattenedTree.map(item => {
        if (item.id === id) {
            return { 
                ...item, 
                userOverrideDate: value, 
                isDirty: true, 
                billingDateClass: 'billing-date-col'
            };
        }
        if (item.rootBundleId === id && !item.isTotalRow) {
            return { 
                ...item, 
                userOverrideDate: value, 
                isDirty: true, 
                billingDateClass: 'billing-date-col override-orange'
            };
        }
        return item;
    });

    // Apply the same persisted data to the visible flattenedTree
    this.flattenedTree = this.flattenedTree.map(item => {
        const original = this.fullFlattenedTree.find(i => i.id === item.id);
        return {
            ...item,
            userOverrideDate: original?.userOverrideDate,
            billingDateClass: original?.billingDateClass,
            isDirty: original?.isDirty
        };
    });
}


// If called from a button with data-id (root id), it undoes only that bundle.
// If called with no event (or no dataset.id), it undoes ALL overrides.
handleUndo(event) {
    const rootId = event?.target?.dataset?.id || null;

    const resetOne = (item) => {
        const originalDate = item.record?.blng__OverrideNextBillingDate__c || null;
        // remove only the orange override, keep other base classes
        let baseClass = item.billingDateClass || '';
        baseClass = baseClass.replace('override-orange', '').trim();

        return {
            ...item,
            userOverrideDate: originalDate,
            isDirty: false,
            billingDateClass: baseClass
        };
    };

    if (rootId) {
        // Undo just that root + its children in BOTH master and visible lists
        this.fullFlattenedTree = this.fullFlattenedTree.map(it => {
            if (it.id === rootId || it.rootBundleId === rootId) return resetOne(it);
            return it;
        });

        this.flattenedTree = this.flattenedTree.map(it => {
            if (it.id === rootId || it.rootBundleId === rootId) return resetOne(it);
            return it;
        });
    } else {
        // Undo everything
        this.fullFlattenedTree = this.fullFlattenedTree.map(it => resetOne(it));
        this.flattenedTree = this.flattenedTree.map(it => resetOne(it));
    }
}



handleSave() {
    // Track initial number of dirty items
    const dirtyItems = this.flattenedTree.filter(i => i.isDirty);
    const initSize = dirtyItems.length;

    // Only update items that are Pending Billing
    const itemsToUpdate = dirtyItems
        .filter(i => i.record?.blng__InvoiceRunProcessingStatus__c === 'Pending Billing')
        .map(i => ({
            Id: i.id,
            blng__OverrideNextBillingDate__c: i.userOverrideDate
        }));

    console.log('Items to update:', itemsToUpdate);

    saveOrderItems({ orderItemListJson: JSON.stringify(itemsToUpdate) })
        .then(() => {
            // Info message if some records were skipped
            if (initSize !== itemsToUpdate.length) {
                this.informationMessage = 'Some order lines are Not Pending Billing and were not updated.';
            } else {
                this.informationMessage = null;
            }
             // Reload latest data
        this.initializeComponent();
        })
        .catch(err => {
            this.errorMessage = err?.body?.message || 'Save failed';
            this.loading = false;
        });
}

    handleInvoiceNow() {
        invoiceNow({ recordId: this.recordId })
            .then(runNowStatus => {
                this.informationMessage = runNowStatus
                    ? 'Invoice Scheduler Scheduled to run in next 2 Minutes.'
                    : 'Failed to Schedule Invoice Scheduler. Contact Support.';
            })
            .catch(err => this.errorMessage = err?.body?.message || 'InvoiceNow failed');
    }

flattenTree(items, level = 0, result = [], rootBundleId = null, parentIsRoot = true) {
    if (!items) return result;

    items.forEach(item => {
        const isRoot = level === 0 || parentIsRoot;
        const currentRootId = isRoot ? item.id : rootBundleId;

        const rawTotal = Number(item.record?.ZVP_Total_Amount_With_Tax__c) || 0;
        const rawNext = Number(item.record?.ZVP_Estimated_Next_Charge_Amount__c) || 0;

        const flattenedItem = { 
            ...item,
            level,
            rawTotalAmount: rawTotal,
            rawEstNextCharge: rawNext,
            totalAmount: this.formatCurrency(rawTotal),
            estNextCharge: this.formatCurrency(rawNext),
            rootBundleId: currentRootId,
            indentStyle: `padding-left:${level * 20}px;`,
            isRootItem: isRoot,
            rowClass: item.isTotalRow ? 'totals-row' : '',
            contractLink: item.record?.Order?.ZVP_Contract__c ? '/' + item.record.Order.ZVP_Contract__c : null,
            orderItemLink: item.id ? '/' + item.id : null,
            fullRowClass: (item.isTotalRow ? 'totals-row ' : '') + (isRoot ? 'bundle-root' : 'bundle-row'),
            paymentConsentGroups: isRoot && item.contractId 
                ? this.prepareConsentGroups(this.contractConsentsMap.get(item.contractId)) 
                : [],
            showChevron: item.hasChildren || item.hasRevisions
        };

        result.push(flattenedItem);

        if (item.revisedLines && item.revisedLines.length > 0) {
            this.flattenTree(item.revisedLines, level + 1, result, currentRootId, false);
        }

        if (item.children && item.children.length > 0) {
            this.flattenTree(item.children, level + 1, result, currentRootId, false);
        }

        // Totals row
        if (isRoot) {
            const rootVisible = !item.isCompletedBundle || this.includeCompleted;
            if (rootVisible) {
                const sumDescendants = (node) => {
                    let total = Number(node.record?.ZVP_Total_Amount_With_Tax__c) || 0;
                    let next = Number(node.record?.ZVP_Estimated_Next_Charge_Amount__c) || 0;

                    (node.children || []).forEach(child => {
                        const childSums = sumDescendants(child);
                        total += childSums.total;
                        next += childSums.next;
                    });

                    (node.revisedLines || []).forEach(rev => {
                        const revSums = sumDescendants(rev);
                        total += revSums.total;
                        next += revSums.next;
                    });

                    return { total, next };
                };

                const totals = sumDescendants(item);

                result.push({
                    id: 'total-' + item.id,
                    label: 'Totals',
                    isTotalRow: true,
                    totalAmount: this.formatCurrency(totals.total),
                    estNextCharge: this.formatCurrency(totals.next),
                    level: level + 1,
                    contractLink: null,
                    orderItemLink: null,
                    rowClass: 'totals-row',
                    fullRowClass: 'totals-row bundle-row',
                    showChevron: false,
                    rootBundleId: currentRootId
                });
            }
        }
    });

    return result;
}




formatCurrency(amount) {
    // Ensure amount is a valid number
    const num = parseFloat(amount);
    return '$' + (isNaN(num) ? 0 : num).toFixed(2);
}


    toggleConsentPopover(event) {
    const contractId = event.currentTarget.dataset.contract;
    const type = event.currentTarget.dataset.type;
this.flattenedTree = this.flattenedTree.map(item => {
    if (item.isRootItem && item.record?.ZVP_Contract__c === contractId) {
        item.paymentConsentGroups = item.paymentConsentGroups.map(g => {
            g.show = (g.type === type) ? !g.show : false;

            // Assign badgeClass for the badge itself
           g.variant = this.getBadgeVariant(g.type);

            // Assign statusClass for each consent in the group
            if (g.consents) {
                g.consents = g.consents.map(c => {
                    c.statusClass = this.getStatusClass(c.ZVP_Payment_Recurrence__c);
                    return c;
                });
            }

            return g;
        });
    } else if (item.paymentConsentGroups) {
        item.paymentConsentGroups = item.paymentConsentGroups.map(g => {
            g.show = false;
            return g;
        });
    }
    return item;
});
}
handlePopoverMouseEnter(event) {
    const rowId = event.currentTarget.dataset.rowid;
    const groupType = event.currentTarget.dataset.grouptype;

    this.flattenedTree = this.flattenedTree.map(row => {
        if (row.id === rowId) {
            row.paymentConsentGroups = row.paymentConsentGroups.map(g => ({
                ...g,
                show: g.type === groupType // only show current group
            }));
        }
        return row;
    });
}

handlePopoverMouseLeave(event) {
    const rowId = event.currentTarget.dataset.rowid;

    this.flattenedTree = this.flattenedTree.map(row => {
        if (row.id === rowId) {
            row.paymentConsentGroups = row.paymentConsentGroups.map(g => ({
                ...g,
                show: false
            }));
        }
        return row;
    });
}




navigateToConsentRecord(event) {
    event.stopPropagation();
    const recId = event.currentTarget.dataset.id;

    // Construct Salesforce record URL
    const recordUrl = `/lightning/r/ZVP_Payment_Consent__c/${recId}/view`;

    // Open in new tab
    window.open(recordUrl, "_blank");
}

getBadgeVariant(type) {
    switch(type) {
        case 'One Time':
            return 'success';
        case 'Fixed Recurring':
            return 'warning';
        case 'Flat Amount Recurring':
            return 'brand';
        case 'One Time + Fixed Recurring':
            return 'inverse';
        default:
            return 'neutral';
    }
}
/*
get cellClass() {
    
    if (!this.item.isRootItem) {
        return 'child-padding';
    }
    return '';
}


get showChevron() {
    return this.item?.hasChildren || this.item?.hasRevisions;
}*/
}