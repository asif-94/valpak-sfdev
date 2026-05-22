import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import LightningConfirm from 'lightning/confirm';
import { NavigationMixin } from 'lightning/navigation';
import getPaymentRequest from '@salesforce/apex/PaymentRequestEditorController.getPaymentRequest';
import getContracts from '@salesforce/apex/PaymentRequestEditorController.getContracts';
import getOrderProductSummaries from '@salesforce/apex/PaymentRequestEditorController.getOrderProductSummaries';
import calculateChargeSchedule from '@salesforce/apex/PaymentRequestEditorController.calculateChargeSchedule';
import updatePaymentRequest from '@salesforce/apex/PaymentRequestEditorController.updatePaymentRequest';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';


export default class LwcPaymentRequestEditor extends NavigationMixin(LightningElement) {
    @api recordId;

    @track isLoading = true;
    @track isSubmitting = false; 
    @track error = null;

    @track paymentRequestData = {};
    @track contractNumber = '';
    @track contractStatus = '';
    @track contractAmount = '';
    @track accountName = '';
    @track accountId = '';
    @track availableContracts = [];
    @track selectedContractId = '';
    @track showContractSelection = false;
    @track contractStartDate = '';
    @track contractEndDate = '';
    @track requestStatus = '';
    @track requestSource = '';
    @track selectedFrequency = '';
    @track selectedRecurringType = '';

    // Charge Type
    @track selectedChargeType = '';
    chargeTypeOptions = [
        {
            value: 'One Time',
            label: 'One Time',
            description: 'Single payment on a specific date',
            icon: 'utility:currency'
        },
        {
            value: 'One Time + Recurring',
            label: 'One Time + Recurring',
            description: 'Initial payment followed by recurring charges',
        },
        {
            value: 'Recurring',
            label: 'Recurring',
            description: 'Multiple payments on a schedule',
            icon: 'utility:sync'
        }
    ];

    // Recurring Type
    recurringTypeOptions = [
        {
            value: 'Variable Amount - Order Based',
            label: 'Order Based',
            description: 'Amounts and dates vary based on mailings/ services',
            icon: 'utility:list'
        },
        {
            value: 'Variable Amount - Monthly',
            label: 'Monthly',
            description: 'Same day each month, amount varies based on mailings/ services',
            icon: 'utility:date_input'
        },
        {
            value: 'Flat Amount - Monthly',
            label: 'Flat Amount - Monthly',
            description: 'Same amount charged on the same day each month',
            icon: 'utility:file'
        },
        {
            value: 'Flat Amount - Biweekly',
            label: 'Flat Amount - Biweekly',
            description: 'Same amount charged on the same day every 2 weeks',
            icon: 'utility:file'
        },
        {
            value: 'Flat Amount - Weekly',
            label: 'Flat Amount - Weekly',
            description: 'Same amount charged on the same day each week',
            icon: 'utility:file'
        }        
        
    ];

    // Amounts & Schedule
    @track oneTimeAmount = 0;
    @track oneTimePaymentDate = '';
    @track preferredBillingDayOfWeek = '';
    @track preferredBillingDayOfMonth = '';

    // Flat Recurring fields
    @track flatAmount = 0;
    @track flatNumberOfCharges = 1;
    @track chargeSchedule = [];
    scheduleColumns = [
        {
            label: 'Charge Date',
            fieldName: 'chargeDate',
            type: 'date',
            typeAttributes: { year: 'numeric', month: '2-digit', day: '2-digit', timeZone: 'UTC' }
        },
        {
            label: 'Amount',
            fieldName: 'amount',
            type: 'currency',
            cellAttributes: { alignment: 'left' }
        },
        {
            label: 'Description',
            fieldName: 'description',
            type: 'text'
        }
    ];

    billingDayOptions = [
        { label: 'Monday', value: 'Monday' },
        { label: 'Tuesday', value: 'Tuesday' },
        { label: 'Wednesday', value: 'Wednesday' },
        { label: 'Thursday', value: 'Thursday' },
        { label: 'Friday', value: 'Friday' }
    ];

    monthlyDayOptions = [
        ...Array.from({ length: 31 }, (_, i) => ({
            label: String(i + 1),
            value: String(i + 1)
        }))
    ];

    // Contacts & Email
    @track contacts = [];
    @track selectedContactId = '';
    @track franchisePaymentRequestNotes = '';
    @track internalNotes = '';
    @track externalNotes = '';
    @track overrideEmailAddress = '';

    // Contract Details (collapsible)
    @track orderProductBundles = [];
    @track contractDetailsExpanded = false;

    @track contractsById = {};

    @wire(getContracts, { accountId: '$accountId' })
    wiredContracts({ error, data }) {
        if (data) {
            const active = data.filter(contract => new Date(contract.EndDate) > new Date());
            this.availableContracts = [
                { label: '- No Contract -', value: '' },
                ...active.map(contract => ({
                    label: contract.ZVP_Contract_Details__c || contract.ContractNumber,
                    value: contract.Id
                }))
            ];
            const byId = {};
            for (const c of active) {
                byId[c.Id] = c;
            }
            this.contractsById = byId;
        } else if (error) {
            this.handleError(error);
        }
    }

    connectedCallback() {
        this.loadPaymentRequest();
    }

    loadPaymentRequest() {
        this.isLoading = true;
        this.error = null;

        getPaymentRequest({ recordId: this.recordId })
            .then((result) => {
                this.paymentRequestData = result;
                const pr = result.paymentRequest;

                if (pr) {
                    // Populate contract/account info
                    this.contractNumber = pr.ZVP_Contract__r?.ContractNumber || '';
                    this.contractStatus = pr.ZVP_Contract__r?.Status || '';
                    this.contractAmount = pr.ZVP_Contract__r?.ZVP_Contract_Amount__c ? 
                        '$' + pr.ZVP_Contract__r.ZVP_Contract_Amount__c.toLocaleString('en-US', { minimumFractionDigits: 2 }) : '$0.00';
                    this.accountName = pr.Account__r?.Name || '';
                    this.contractStartDate = pr.ZVP_Contract__r?.StartDate || '';
                    this.contractEndDate = pr.ZVP_Contract__r?.EndDate || '';
                    this.requestStatus = pr.ZVP_Request_Status__c || '';
                    this.requestSource = pr.ZVP_Request_Source__c || '';

                    // Populate existing notes (mirrors what updatePaymentRequest writes)
                    this.internalNotes = pr.ZVP_Internal_Notes__c || '';
                    this.externalNotes = pr.ChargentOrders__Notes__c || '';

                    // Preselect schedule fields if rep saved a draft (status still Pending Rep Action)
                    if (pr.ZVP_Payment_Recurrence__c) {
                        this.selectedChargeType = pr.ZVP_Payment_Recurrence__c;
                        this.selectedRecurringType = pr.ZVP_Recurring_Type__c || '';
                        this.selectedFrequency = pr.ZVP_Frequency__c || '';
                        this.oneTimeAmount = pr.ZVP_One_Time_Charge_Amount__c || 0;
                        this.oneTimePaymentDate = pr.ZVP_One_Time_Requested_Date__c || '';
                        this.flatAmount = pr.ZVP_Recurring_Charge_Amount__c || 0;
                        this.flatNumberOfCharges = pr.ZVP_Number_of_Payments__c || 1;
                        this.preferredBillingDayOfMonth = pr.ZVP_Preferred_Billing_Date__c
                            ? String(pr.ZVP_Preferred_Billing_Date__c)
                            : '';
                        this.preferredBillingDayOfWeek = pr.ZVP_Preferred_Billing_Day__c || '';

                        if (pr.ChargentOrders__Billing_Contact__c) {
                            this.selectedContactId = pr.ChargentOrders__Billing_Contact__c;
                        } else if (pr.ChargentOrders__Email_Address__c) {
                            this.selectedContactId = 'CUSTOM';
                            this.overrideEmailAddress = pr.ChargentOrders__Email_Address__c;
                        }
                    }
                } else {
                    // No existing payment request, set defaults
                    this.contractNumber = '';
                    this.contractStatus = '';
                    this.contractAmount = '$0.00';
                    this.contractStartDate = '';
                    this.contractEndDate = '';
                    this.requestStatus = 'Pending Rep Action';
                    this.internalNotes = '';
                    this.externalNotes = '';
                }

                // Set account info
                this.accountId = result.accountId || '';
                this.accountName = result.accountName || this.accountName; // Use from pr if available

                // Show contract selection if no contract and we have account
                if (!this.contractNumber && this.accountId) {
                    this.showContractSelection = true;
                }

                // Populate contact options
                this.contacts = result.contacts.map(contact => ({
                    label: contact.Name + ' (' + contact.Email + ')',
                    value: contact.Id
                }));

                // Set franchise payment request notes
                this.franchisePaymentRequestNotes = result.franchisePaymentRequestNotes || '';

                this.isLoading = false;

                this.loadOrderProductSummaries();

                if (this.selectedChargeType) {
                    this.updateChargeSchedule();
                }
            })
            .catch((error) => { 
                this.handleError(error);
                this.isLoading = false;
            });
    }

    // Add this getter to build contacts list with custom option appended
    get contactsWithCustomOption() {
        return [
            { label: '- No Email -', value: '' },
            ...this.contacts,
            { label: '- Enter Custom Email -', value: 'CUSTOM' }
        ];
    }

    // Add this getter to show/hide the email input
    get showCustomEmail() {
        return this.selectedContactId === 'CUSTOM';
    }

    handleChargeTypeSelect(event) {
        const value = event.currentTarget.dataset.value;
        this.selectedChargeType = value;
        this.selectedFrequency = '';
        this.chargeSchedule = [];
        this.preferredBillingDayOfWeek = ''; // Reset billing day when recurring type changes
        this.preferredBillingDayOfMonth = ''; // Reset day of month when recurring type changes

        // Scroll to recurring type section if recurring
        if (this.showRecurringType) {
            setTimeout(() => {
                this.template.querySelector('.step-section:nth-of-type(3)')?.scrollIntoView({ behavior: 'smooth' });
            }, 100);
        }
    }

    handleRecurringTypeSelect(event) {
        const value = event.currentTarget.dataset.value;
        this.selectedRecurringType = value;
        this.preferredBillingDayOfWeek = ''; // Reset billing day when recurring type changes
        this.preferredBillingDayOfMonth = ''; // Reset day of month when recurring type changes
        
        // Extract frequency type from 'Flat Amount - Monthly' format
        if (value.includes('Flat Amount')) {
            const frequencyType = value.split(' - ')[1]; // Extract 'Monthly', 'Weekly', or 'Biweekly'
            this.selectedFrequency = frequencyType;
        } else if(value.includes('Variable Amount - Monthly')) {
            this.selectedFrequency = 'Monthly';
        }
        
        this.updateChargeSchedule();

      /*  setTimeout(() => {
            this.template.querySelector('.step-section:nth-of-type(4)')?.scrollIntoView({ behavior: 'smooth' });
        }, 100); */
    }
    handleBillingDayChange(event) {
        this.preferredBillingDayOfWeek = event.detail.value;
        this.updateChargeSchedule();
    }

    handleMonthlyDayChange(event) {
        this.preferredBillingDayOfMonth = event.detail.value;
        this.updateChargeSchedule();
    }

    handleOneTimeAmountChange(event) {
        this.oneTimeAmount = parseFloat(event.target.value) || 0;
        this.updateChargeSchedule();
    }

    handleOneTimePaymentDateChange(event) {
        this.oneTimePaymentDate = event.target.value;
        this.updateChargeSchedule();
    }

    handleRecurringAmountChange(event) {
        this.recurringAmount = parseFloat(event.target.value) || 0;
        this.updateChargeSchedule();
    }

    // Flat Recurring handlers
    handleFlatAmountChange(event) {
        this.flatAmount = parseFloat(event.target.value) || 0;
        this.updateChargeSchedule();
    }

    handleFlatNumberOfChargesChange(event) {
        this.flatNumberOfCharges = parseInt(event.target.value) || 1;
        this.updateChargeSchedule();
    }

    handleFlatBillingDayChange(event) {
        this.preferredBillingDayOfWeek = event.detail.value;
        this.updateChargeSchedule();
    }

    handleFlatMonthlyDayChange(event) {
        this.preferredBillingDayOfMonth = event.detail.value;
        console.log('Selected flat preferred day of month:', this.preferredBillingDayOfMonth);
        this.updateChargeSchedule();
    }

    handleContactSelect(event) {
        this.selectedContactId = event.detail.value;
        if (this.selectedContactId !== 'CUSTOM') {
            this.overrideEmailAddress = ''; // Clear custom email if switching back to a contact
        }
    }

    handleOverrideEmailChange(event) {
        this.overrideEmailAddress = event.target.value;
    }

    handleContractSelect(event) {
        this.selectedContractId = event.detail.value;
        // Keep the picklist visible so the user can change selection while the PR has no contract of its own.
        // It auto-hides only once the PR is saved with a contract (showContractSelection initialized in loadPaymentRequest).

        // Populate displayed contract fields from the selected contract
        const c = this.contractsById[this.selectedContractId];
        if (c) {
            this.contractNumber = c.ContractNumber || '';
            this.contractStartDate = c.StartDate || '';
            this.contractEndDate = c.EndDate || '';
            this.contractStatus = c.Status || '';
            this.contractAmount = c.ZVP_Contract_Amount__c != null
                ? '$' + Number(c.ZVP_Contract_Amount__c).toLocaleString('en-US', { minimumFractionDigits: 2 })
                : '$0.00';
        } else {
            this.contractNumber = '';
            this.contractStartDate = '';
            this.contractEndDate = '';
            this.contractStatus = '';
            this.contractAmount = '$0.00';
        }

        // Refresh contract-dependent data
        this.loadOrderProductSummaries();
        this.updateChargeSchedule();
    }

    loadOrderProductSummaries() {
        const contractId = this.effectiveContractId;
        if (!contractId) {
            this.orderProductBundles = [];
            return;
        }
        getOrderProductSummaries({ contractId })
            .then((result) => {
                this.orderProductBundles = this.groupBundles(result || []);
            })
            .catch((error) => {
                this.handleError(error);
            });
    }

    groupBundles(opsList) {
        const groups = new Map();
        for (const ops of opsList) {
            let bundleId = ops.bundleGroupingId;
            if (!bundleId) {
                bundleId = `UNB-${ops.id}`;
            }
            let bundle = groups.get(bundleId);
            if (!bundle) {
                bundle = { id: bundleId, earliestStartDate: ops.startDate, totalPrice: 0, lines: [] };
                groups.set(bundleId, bundle);
            } else if (ops.startDate && (!bundle.earliestStartDate || ops.startDate < bundle.earliestStartDate)) {
                bundle.earliestStartDate = ops.startDate;
            }
            bundle.lines.push({
                id: ops.id,
                productCode: ops.productCode || ops.name || '',
                startDate: ops.startDate,
                totalPrice: ops.totalPrice || 0
            });
            bundle.totalPrice += ops.totalPrice || 0;
        }
        const sorted = Array.from(groups.values()).sort((a, b) => {
            const aDate = a.earliestStartDate || '';
            const bDate = b.earliestStartDate || '';
            if (aDate < bDate) return -1;
            if (aDate > bDate) return 1;
            return 0;
        });
        return sorted.map((bundle, idx) => ({
            ...bundle,
            label: `Bundle ${idx + 1}`
        }));
    }

    toggleContractDetails() {
        this.contractDetailsExpanded = !this.contractDetailsExpanded;
    }

    get chevronIcon() {
        return this.contractDetailsExpanded ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get hasOrderProductBundles() {
        return this.orderProductBundles && this.orderProductBundles.length > 0;
    }

    get contractDetailsSummary() {
        const bundleCount = this.orderProductBundles.length;
        const total = this.orderProductBundles.reduce((sum, b) => sum + (b.totalPrice || 0), 0);
        const formatted = total.toLocaleString('en-US', { style: 'currency', currency: 'USD' });
        return `${bundleCount} bundle${bundleCount === 1 ? '' : 's'} · ${formatted}`;
    }

    get effectiveContractId() {
        return this.selectedContractId || this.paymentRequestData?.contractId || '';
    }

    get hasContract() {
        return !!this.effectiveContractId;
    }

    get availableRecurringTypeOptions() {
        if (!this.hasContract) {
            return this.recurringTypeOptions.filter(opt => !opt.value.startsWith('Variable Amount'));
        }
        return this.recurringTypeOptions;
    }

    handleInternalNotesChange(event) {
        this.internalNotes = event.target.value;
    }

    handleExternalNotesChange(event) {
        this.externalNotes = event.target.value;
    }

    isOneTimePlusRecurring(value) {
        return value === 'One Time + Recurring';
    }

    get isPendingRepAction() {
        return this.requestStatus === 'Pending Rep Action';
    }

    updateChargeSchedule() {
        if (!this.selectedChargeType) {
            this.chargeSchedule = [];
            return;
        }

        let totalAmount = 0;
        let flatAmount = 0;
        let flatNumberOfCharges = 0;

        const isFlatRecurring = this.selectedRecurringType && this.selectedRecurringType.includes('Flat Amount');
        const isVariableMonthly = this.selectedRecurringType === 'Variable Amount - Monthly';
        const isOrderBased = this.selectedRecurringType === 'Variable Amount - Order Based';

        if (isFlatRecurring) {
            // Check if all required fields are filled
            let hasRequiredFields = this.flatAmount > 0 && this.flatNumberOfCharges > 0 && this.selectedFrequency;

            if (this.selectedFrequency === 'Weekly' || this.selectedFrequency === 'Biweekly') {
                hasRequiredFields = hasRequiredFields && this.preferredBillingDayOfWeek;
            } else if (this.selectedFrequency === 'Monthly') {
                hasRequiredFields = hasRequiredFields && this.preferredBillingDayOfMonth;
            }

            if (!hasRequiredFields) {
                this.chargeSchedule = [];
                return;
            }

            flatAmount = this.flatAmount;
            flatNumberOfCharges = this.flatNumberOfCharges;
            totalAmount = this.flatAmount * this.flatNumberOfCharges;
        } else if (isVariableMonthly) {
            if (!this.effectiveContractId || !this.preferredBillingDayOfMonth) {
                this.chargeSchedule = [];
                return;
            }
            totalAmount = this.oneTimeAmount || 0;
        } else if (isOrderBased) {
            if (!this.effectiveContractId) {
                this.chargeSchedule = [];
                return;
            }
            totalAmount = this.oneTimeAmount || 0;
        } else {
            totalAmount = this.oneTimeAmount;
            if (totalAmount <= 0) {
                this.chargeSchedule = [];
                return;
            }
        }

        const tomorrow = new Date();
        tomorrow.setDate(tomorrow.getDate() + 1);

        const startDate =
            tomorrow.getFullYear() + '-' +
            String(tomorrow.getMonth() + 1).padStart(2, '0') + '-' +
            String(tomorrow.getDate()).padStart(2, '0');
        console.log('Start Date Sent:', startDate);

        calculateChargeSchedule({
            contractId: this.effectiveContractId,
            chargeType: this.selectedChargeType,
            recurringType: this.selectedRecurringType,
            frequency: this.selectedFrequency,
            totalAmount: totalAmount,
            startDate: startDate,
            flatAmount: flatAmount,
            flatNumberOfCharges: flatNumberOfCharges,
            preferredBillingDayOfWeek: this.preferredBillingDayOfWeek,
            preferredBillingDayOfMonth: this.preferredBillingDayOfMonth,
            oneTimePaymentDate: this.oneTimePaymentDate || null
        })
            .then((result) => {
                console.log('Charge schedule result:', result);
                this.chargeSchedule = result.map((item, index) => ({
                    id: index,
                    chargeDate: item.chargeDate,
                    amount: item.amount,
                    description: item.description
                }));
            })
            .catch((error) => {
                this.handleError(error);
            });
    }

    handleCancel() {
        LightningConfirm.open({
            message: 'Are you sure you want to cancel? Any unsaved changes will be lost.',
            label: 'Confirm Cancel',
            theme: 'warning'
        }).then((result) => {
            if (result) {
                this[NavigateTo]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: this.recordId,
                        actionName: 'view'
                    }
                });
            }
        });
    }

    handleSubmit() {
        // Validation
        if (!this.selectedChargeType) {
            this.showToast('Error', 'Please select a charge schedule type', 'error');
            return;
        }

        if (this.selectedChargeType.includes('Recurring') && !this.selectedRecurringType) {
            this.showToast('Error', 'Please select a recurring type', 'error');
            return;
        }

        // Validate flat recurring fields
        if (this.selectedRecurringType && this.selectedRecurringType.includes('Flat Amount')) {
            if (this.flatAmount <= 0) {
                this.showToast('Error', 'Please enter a valid amount per charge', 'error');
                return;
            }
            if (this.flatNumberOfCharges <= 0) {
                this.showToast('Error', 'Please enter a valid number of charges', 'error');
                return;
            }
            if ((this.selectedFrequency === 'Weekly' || this.selectedFrequency === 'Biweekly') && !this.preferredBillingDayOfWeek) {
                this.showToast('Error', 'Please select a preferred billing day of the week', 'error');
                return;
            }
            if (this.selectedFrequency === 'Monthly' && !this.preferredBillingDayOfMonth) {
                this.showToast('Error', 'Please select a preferred day of the month', 'error');
                return;
            }
        } else if (this.oneTimeAmount <= 0 && this.recurringAmount <= 0) {
            this.showToast('Error', 'Please enter a charge amount', 'error');
            return;
        }

        this.isSubmitting = true;

        updatePaymentRequest({
            recordId: this.recordId,
            selectedContractId: this.selectedContractId,
            chargeType: this.selectedChargeType,
            recurringType: this.selectedRecurringType,
            frequency: this.selectedFrequency,
            oneTimeAmount: this.oneTimeAmount,
            oneTimePaymentDate: this.oneTimePaymentDate || null,
            internalNotes: this.internalNotes,
            externalNotes: this.externalNotes,
            sendEmail: this.selectedContactId || this.overrideEmailAddress ? true : false,
            contactId: this.selectedContactId === 'CUSTOM' || this.selectedContactId === '' ? null : this.selectedContactId,
            //if custom email option is selected, pass the override email, else check if a contact is selected and pass that email, otherwise pass null
            emailAddress: this.selectedContactId === 'CUSTOM' ? this.overrideEmailAddress : (this.contacts.find(c => c.value === this.selectedContactId)?.label.split('(')[1].replace(')', '') || null),
            flatAmount: this.flatAmount,
            flatNumberOfCharges: this.flatNumberOfCharges,
            preferredBillingDayOfWeek: this.preferredBillingDayOfWeek,
            preferredBillingDayOfMonth: this.preferredBillingDayOfMonth,
            franchisePaymentRequestNotes: this.franchisePaymentRequestNotes
        })
            .then((updatedRecord) => {
                this.showToast('Success', 'Payment Request updated successfully', 'success');
                
                // Update local status so isPendingRepAction re-evaluates
                if (updatedRecord) {
                    this.requestStatus = updatedRecord.ZVP_Request_Status__c;
                }

                // Notify the platform so other components on the page (flexipage) refresh
                notifyRecordUpdateAvailable([{ recordId: this.recordId }]);

                setTimeout(() => {
                    this[NavigationMixin.Navigate]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: this.recordId,
                            actionName: 'view'
                        }
                    });
                }, 1000);
            })
            .catch((error) => {
                this.handleError(error);
                this.isSubmitting = false;
            });
    }

    // Getter methods
    get showRecurringType() {
        return this.selectedChargeType && this.selectedChargeType.includes('Recurring');
    }

    get showSchedulePreview() {
        if (!this.selectedChargeType) return false;
        console.log('Evaluating showSchedulePreview with chargeType:', this.selectedChargeType, 'recurringType:', this.selectedRecurringType, 'frequency:', this.selectedFrequency);

        if (this.selectedRecurringType && this.selectedRecurringType.includes('Flat Amount')) {
            let hasRequiredFields = this.flatAmount > 0 && this.flatNumberOfCharges > 0 && this.selectedFrequency;

            if (this.selectedFrequency === 'Weekly' || this.selectedFrequency === 'Biweekly') {
                hasRequiredFields = hasRequiredFields && this.preferredBillingDayOfWeek;
            } else if (this.selectedFrequency === 'Monthly') {
                hasRequiredFields = hasRequiredFields && this.preferredBillingDayOfMonth;
            }

            console.log('Flat Amount Recurring - hasRequiredFields:', hasRequiredFields);
            return hasRequiredFields;
        } else if (this.selectedRecurringType === 'Variable Amount - Monthly') {
            return !!(this.hasContract && this.preferredBillingDayOfMonth);
        } else if (this.selectedRecurringType === 'Variable Amount - Order Based') {
            return this.hasContract;
        } else {
            return this.oneTimeAmount > 0;
        }
    }

    isChargeTypeSelected(value) {
        return this.selectedChargeType === value;
    }

    isRecurringTypeSelected(value) {
        return this.selectedRecurringType === value;
    }

    getChargeTypeCardClass(value) {
        const baseClass = 'card';
        return this.isChargeTypeSelected(value) ? baseClass + ' selected' : baseClass;
    }

    getRecurringTypeCardClass(value) {
        const baseClass = 'card';
        return this.isRecurringTypeSelected(value) ? baseClass + ' selected' : baseClass;
    }

    get isContractEditable() {
        return this.requestSource === 'Manual' || !this.requestSource;
    }

    get showOneTimeChargeDetails() {
        return this.selectedChargeType === 'One Time' || this.selectedChargeType === 'One Time + Recurring';
    }

    get showBillingDaySelection() {
        return this.selectedFrequency === 'Weekly' || this.selectedFrequency === 'Biweekly';
    }

    get showMonthlyDaySelection() {
        return this.selectedRecurringType === 'Variable Amount - Monthly';
    }

    // Dynamic step number getters
    get stepNumberContractInfo() {
        return 1;
    }

    get stepNumberChargeType() {
        return 2;
    }

    get stepNumberOneTimeDetails() {
        return this.showOneTimeChargeDetails ? 3 : null;
    }

    get stepNumberRecurringType() {
        if (!this.showRecurringType) return null;
        let step = 3;
        if (this.showOneTimeChargeDetails) step++;
        return step;
    }

    get stepNumberFlatRecurringDetails() {
        if (!this.showFlatAmountRecurringDetails) return null;
        let step = 3;
        if (this.showOneTimeChargeDetails) step++;
        if (this.showRecurringType) step++;
        return step;
    }

    get stepNumberSchedulePreview() {
        if (!this.showSchedulePreview) return null;
        let step = 3;
        if (this.showOneTimeChargeDetails) step++;
        if (this.showRecurringType) step++;
        if (this.showFlatAmountRecurringDetails) step++;
        return step;
    }

    get stepNumberEmailNotes() {
        let step = 3;
        if (this.showOneTimeChargeDetails) step++;
        if (this.showRecurringType) step++;
        if (this.showFlatAmountRecurringDetails) step++;
        if (this.showSchedulePreview) step++;
        return step;
    }

    // Flat Recurring getters
    get showFlatAmountRecurringDetails() {
        return this.selectedRecurringType && this.selectedRecurringType.includes('Flat Amount');
    }

    get showFlatBillingDaySelection() {
        return this.showFlatAmountRecurringDetails && (this.selectedFrequency === 'Weekly' || this.selectedFrequency === 'Biweekly');
    }

    get showFlatMonthlyDaySelection() {
        return this.showFlatAmountRecurringDetails && this.selectedFrequency === 'Monthly';
    }

    get flatTotalAmount() {
        const total = this.flatAmount * this.flatNumberOfCharges;
        return total.toLocaleString('en-US', { style: 'currency', currency: 'USD' });
    }

    get flatTotalAmountText() {
        const total = this.flatAmount * this.flatNumberOfCharges;
        return `Total Expected Charge Amount: ${total.toLocaleString('en-US', { style: 'currency', currency: 'USD' })} (${this.flatNumberOfCharges} charges × $${this.flatAmount.toFixed(2)})`;
    }

    // Utility methods
    handleError(error) {
        const message = error?.body?.message || error?.message || 'An unexpected error occurred';
        this.error = message;
        this.showToast('Error', message, 'error');
        console.error('Error:', error);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}