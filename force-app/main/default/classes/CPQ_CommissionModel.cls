/**
 * Created by austin.turner on 2019-02-28.
 * Data model class for Commissions Management UI
 */
public class CPQ_CommissionModel implements Comparable {
    /** Product2Id - unique way to identify a given model */
    @AuraEnabled public String key;
    /** Label shown at the outermost level for a given product (e.x. Local / Outbound / Digital */
    @AuraEnabled public String label;
    /** UI Control if the item is expanded */
    @AuraEnabled public Boolean expanded;
    /** True if all child lines are the same */
    @AuraEnabled public Boolean unifiedDetailLines;
    /** Staff Sales Header wrappers */
    @AuraEnabled public List<CommissionModelLine> lines;
    /** UI uses this to flag a line as having a save error */
    @AuraEnabled public Boolean saveError = false;


    public CPQ_CommissionModel() { }

    /**
     * Populate data model from a quote
     *
     * @param quoteLinesByProductId
     */
    public CPQ_CommissionModel(List<SBQQ__QuoteLine__c> quoteLines, Date commLockDate) {
        SBQQ__QuoteLine__c firstQuoteLine = quoteLines[0];
        key = firstQuoteLine.SBQQ__Product__c;
        label = firstQuoteLine.SBQQ__ProductName__c;

        // Add lines
        lines = new List<CommissionModelLine>();
        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            lines.add(new CommissionModelLine(quoteLine, commLockDate));
        }

        unifiedDetailLines = true; // this is determined on the client
        expanded = false; // might be set to tru on client if !unifiedDetailLines
    }

    /**
     * Build structure from a Contract
     *
     * @param quoteLinesByProductId
     */
    public CPQ_CommissionModel(List<CPQ_CommissionMgtHelper.CombinedContractLines> contractLines) {
        Product2 productFromFirstLine = contractLines[0].product;
        key = productFromFirstLine.Id;
        label = productFromFirstLine.Name;

        lines = new List<CommissionModelLine>();

        for(CPQ_CommissionMgtHelper.CombinedContractLines contractLine : contractLines) {
            lines.add(new CommissionModelLine(contractLine));
        }

    }

    /**
     * Sort algorithm to allow sorting a list of commission models
     *
     * @param compareTo
     *
     * @return
     */
    public Integer compareTo(Object compareTo) {
        CPQ_CommissionModel commissionModel = (CPQ_CommissionModel) compareTo;
        if(label < commissionModel.label) {
            return -1;
        } else if(label > commissionModel.label) {
            return 1;
        }
        return 0;
    }

    /**
     * CommissionModelLine is a wrapper for ZVP_Staff_Sales_Header__c and the associated data record (QL, Subscription, Asset)
     */
    public class CommissionModelLine {
        /** SBQQ__QuoteLine__c/SBQQ__Subscription__c/Asset Id - unique way to identify a given model */
        @AuraEnabled public String key;
        /** Staff Sales Header Record - if this does not exist, a temporary record will be popualted */
        @AuraEnabled public ZVP_Staff_Sales_Header__c staffSalesHeader;
        // This property is not exposed to UI
        private List<ZVP_Staff_Sales_Detail__c> staffSalesDetails;
        @AuraEnabled public String label;
        /** True for stand-alone subscriptions not in a bundle, false for one-time (Asset) */
        @AuraEnabled public Boolean allowDateAdjustments;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public Date contractLockDate;
        @AuraEnabled public String commissionGroup;
        /** Based on data source (quote or contract), one of the following will be populated */
        @AuraEnabled public SBQQ__QuoteLine__c quoteLine;
        @AuraEnabled public List<SBQQ__Subscription__c> subscriptions;
        @AuraEnabled public List<Asset> assets;
        /** Staff Sales Detail wrappers */
        @AuraEnabled public List<CommissionModelLineDetail> details;
        @AuraEnabled public List<String> detailIdsToDelete = new List<String>(); // ui may populate this

        // UI only attributes
        /** ensure unique keys can be used for in-memory identification */
        @AuraEnabled public Integer nextDetailKey = 0;
        /** UI uses to determine if data was modified */
        @AuraEnabled public Boolean isDirty = false;
        /** UI uses this to flag a line as having a save error */
        @AuraEnabled public Boolean saveError = false;
        @AuraEnabled public List<String> saveErrorMessages = new List<String>();
        @AuraEnabled public List<DateSelectOptions> dateSelectOptions = new List<DateSelectOptions>();
        /** UI uses to compare to current state in order to flag if dirty */
        @AuraEnabled public Map<String, CommissionModelLineDetail> originalDetailsByKey = new Map<String, CommissionModelLineDetail>();
        /** The UI uses this to determine what fields to ignore when figuring out if a detail record matches the original values. this is stored on the server for easier maintenance */
        // NOTE: additional fields will be added if allowDateAdjustments == false
        // TODO: the start and end date MIGHT need to be ignored (e.x. every start date will be different for each month), but if dates were indeed changed, then they matter ;(
        // Note: selectedStaff is a field that UI adds to store the rep, but is not represented in the model and should be ignored on comparison checks
        @AuraEnabled public List<String> fieldsToIgnoreInDetailComparison = new List<String>{'key', 'staffSalesDetail', 'selectedStaff', 'startDate', 'endDate'};
        @AuraEnabled public List<String> fieldsToIgnoreInIsDirtyComparison = new List<String>{'key', 'staffSalesDetail', 'selectedStaff', 'isDirty'};

        public CommissionModelLine() { }

        /**
         * * Constructor for Quote
         *
         * @param quoteLine
         */
        public CommissionModelLine(SBQQ__QuoteLine__c quoteLine, Date commLockDate) {

            key = String.valueOf(quoteLine.Id);
            /**  If SSH record does not exist, create one */
            if(quoteLine.ZVP_Staff_Sales_Header__r == null) {
                staffSalesHeader = CPQ_CommissionMgtHelper.initStaffSalesHeader(quoteLine);
                // This is needed for CPQ_CommissionMgtHelper.initStaffSalesDetail()
                quoteLine.ZVP_Staff_Sales_Header__r = staffSalesHeader;
            }

            allowDateAdjustments = false;
            commissionGroup = quoteLine.ZVP_Commission_Group__c;

            //contract lock date
            
            contractLockDate = commLockDate;


            /**
             * For subscriptions that are not part of a bundle, allow date adjustment
             * NOTE: this is here for stand-alone digital, but there might be cases that don't fit into this logic
             * code will need to be modified if/when other bundled products might need date adjustments
             */
            if(quoteLine.SBQQ__RequiredBy__c == null && quoteLine.SBQQ__SubscriptionPricing__c != null) {
                allowDateAdjustments = true;
            }

            /**  Set Staff Sales Details - if this is null, a default record wil lbe created */
            staffSalesDetails = quoteLine.ZVP_Staff_Sales_Header__r.Staff_Sales_Details__r;

            /**  If SSD record does not exist, create one */
            if(staffSalesDetails == null || staffSalesDetails.size() == 0) {
                staffSalesDetails = new List<ZVP_Staff_Sales_Detail__c>{
                    CPQ_CommissionMgtHelper.initStaffSalesDetail(quoteLine, null)
                };
            }

            this.quoteLine = quoteLine;
            label = String.valueOf(quoteLine.SBQQ__EffectiveStartDate__c);
            staffSalesHeader = quoteLine.ZVP_Staff_Sales_Header__r;
            startDate = quoteLine.SBQQ__EffectiveStartDate__c;
            endDate = quoteLine.SBQQ__EffectiveEndDate__c;

            CommissionModelLineInitShared();

        }

        /**
         * Constructor for Contract
         *
         * @param contractLine
         */
        public CommissionModelLine(CPQ_CommissionMgtHelper.CombinedContractLines contractLine) {

            key = contractLine.getKey();
            label = contractLine.getLabel();
            staffSalesHeader = contractLine.staffSalesHeader;
            allowDateAdjustments = false; // possibly changed later
            startDate = contractLine.getStartDate();
            endDate = contractLine.getEndDate();
            commissionGroup = contractLine.getCommissionGroup();

            /**  If SSH record does not exist, create one */
            if(staffSalesHeader == null) {
                // FIXME: needs to be created from asset or subscription
                 staffSalesHeader = CPQ_CommissionMgtHelper.initStaffSalesHeader(contractLine);
                contractLine.staffSalesHeader = staffSalesHeader;
            } else {
                staffSalesHeader = contractLine.staffSalesHeader;
            }

            /**  Set Staff Sales Details - if this is null, a default record wil lbe created */
            staffSalesDetails = staffSalesHeader.Staff_Sales_Details__r;

            /**  If SSD record does not exist, create one */
            if(staffSalesDetails == null || staffSalesDetails.size() == 0) {
                // FIXME: we need a contract version of this
                staffSalesDetails = new List<ZVP_Staff_Sales_Detail__c>{
                    CPQ_CommissionMgtHelper.initStaffSalesDetail(contractLine)
                };
            }

            if(contractLine.isSubscription()) {
                // SUBSCRIPTION BASED
                if(contractLine.subscription.SBQQ__RequiredById__c == null) {
                    allowDateAdjustments = true; // TODO: should only
                }

                this.subscriptions = contractLine.lines;

            } else {
                // ASSET BASED
                this.assets = contractLine.lines;
            }

            CommissionModelLineInitShared();

        }

        /**
         * Shared logic for constructing initial instance
         * This is called from both constructors to avoid having two versions of the same code
         * as it is likely one of them would get missed on a code update
         */
        public void CommissionModelLineInitShared() {
            details = new List<CommissionModelLineDetail>();

            buildDateSelection();

            for(ZVP_Staff_Sales_Detail__c staffSalesDetail : staffSalesDetails) {
                CommissionModelLineDetail detail = new CommissionModelLineDetail(staffSalesDetail, String.valueOf(nextDetailKey), startDate, endDate, dateSelectOptions,
                                                        commissionGroup , contractLockDate);
                details.add(detail);
                originalDetailsByKey.put(detail.key, detail);
                nextDetailKey++;
            }

            if(!allowDateAdjustments) {
                fieldsToIgnoreInDetailComparison.add('selectedStartDate');
                fieldsToIgnoreInDetailComparison.add('selectedEndDate');
            }
        }

        /**
         * Build select options for the date selection
         */
        public void buildDateSelection() {
            Date tempEndDate = endDate != null ? endDate : startDate;
            Date tempStartDate = Date.newInstance(startDate.year(), startDate.month(), 1);
            Integer key = 0;
            dateSelectOptions.add(new DateSelectOptions());

            if(endDate != null && startDate.addMonths(1) > endDate) {
                // this is a one month product, this is a special case where we want one date selection option that:
                // Starts on the first day of the start month and ends on the last day of the end month (which could be a different month)
                tempStartDate = Date.newInstance(startDate.year(), startDate.month(), 1);
                tempEndDate = Date.newInstance(endDate.year(), endDate.month(), 1).addMonths(1).addDays(-1);
                dateSelectOptions.add(new DateSelectOptions(key, tempStartDate, tempEndDate));
            } else {
                // Handle standard case
                do {
                    dateSelectOptions.add(new DateSelectOptions(key, tempStartDate, tempStartDate.addMonths(1).addDays(-1)));
                    tempStartDate = tempStartDate.addMonths(1);
                    key++;
                } while(tempStartDate <= tempEndDate);
            }
            System.debug('dateSelectOptions: ' + dateSelectOptions);
        }
    }
    /**
     * CommissionModelLineDetail is a wrapper for ZVP_Staff_Sales_Detail__c
     */
    public class CommissionModelLineDetail {
        /** record index - unique way to identify a given model */
        @AuraEnabled public String key;
        @AuraEnabled public ZVP_Staff_Sales_Detail__c staffSalesDetail;
        @AuraEnabled public Id staffId;
        @AuraEnabled public String staffName;
        @AuraEnabled public Decimal responsibilityPercent;
        @AuraEnabled public Decimal defaultplanPercent;
        @AuraEnabled public Decimal overridePercent;
        @AuraEnabled public String Notes;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public Date contractLockDate;
        @AuraEnabled public String selectedStartDate;
        @AuraEnabled public String selectedEndDate;
        @AuraEnabled public Boolean startDateIsSystem;
        /** If dates were changed on the quote, then it is possible that some dates are now invalid */
        @AuraEnabled public Boolean invalidDates;
        @AuraEnabled public Boolean endDateIsSystem;
        @AuraEnabled public Boolean supplementalStaff;
        // UI only attributes
        /** UI uses to determine if data was modified */
        @AuraEnabled public Boolean isDirty = false;

        public CommissionModelLineDetail() { }

        public CommissionModelLineDetail(
            ZVP_Staff_Sales_Detail__c staffSalesDetail,
            String key,
            Date lineStartDate,
            Date lineEndDate,
            List<DateSelectOptions> dateSelectOptions,
            String commissionGroup,
            Date contractLockDate
        ) {
            this.staffSalesDetail = staffSalesDetail;
            this.key = key;
            staffId = staffSalesDetail.ZVP_UserStaff__c;
            staffName = staffSalesDetail.ZVP_User_Staff_Name__c;
            responsibilityPercent = staffSalesDetail.ZVP_Percentage_Responsible__c != null ? staffSalesDetail.ZVP_Percentage_Responsible__c : 100;
            overridePercent = staffSalesDetail.ZVP_Override_Commission__c != null ? staffSalesDetail.ZVP_Override_Commission__c : null;
            Notes = staffSalesDetail.ZVP_Notes__c;
            startDate = staffSalesDetail.ZVP_Start_Date__c;
            endDate = staffSalesDetail.ZVP_End_Date__c;
            startDateIsSystem = staffSalesDetail.ZVP_Start_Date__c == CPQ_CommissionMgtHelper.getSystemStartDate();
            endDateIsSystem = staffSalesDetail.ZVP_End_Date__c == CPQ_CommissionMgtHelper.getSystemEndDate();
            supplementalStaff = staffSalesDetail.ZVP_Commission_Type__c == CPQ_CommissionMgtHelper.COMM_TYPE_SUPP_STAFF;
           
            /* OLD
            String mapkey = staffSalesDetail.ZVP_UserStaff__c + ':Flat Sale:' + commissionGroup;
            system.debug('mapkey:' + mapkey);
            //system.debug('Util.commissionPlans:' + Util.commissionPlans.get(mapkey));
            List<ZVP_Commission_Component__c> planlines =  new List<ZVP_Commission_Component__c>();
            planlines = Util.getCommissionPlans(mapkey);
            if ( planlines != null) {
                for (ZVP_Commission_Component__c cc : planlines) {
                    // loop through each component until you find the one that matches the commission group
                    if ( lineStartDate >= cc.ZVP_Start_Date__c && lineStartDate < cc.ZVP_Effective_End_Date__c ) {
                        system.debug(' Def Comm%:' + cc.ZVP_Commission_Percentage__c);
                        defaultplanPercent = cc.ZVP_Commission_Percentage__c;
                        break; //assumes exactly 1 component for commission group and term
                    }
                }
            }
            */
         
            
            defaultplanPercent = CommissionCalculator.CalculateFlatRatePlanPercent(staffSalesDetail, Util.commissionPlans, commissionGroup, lineStartDate, contractLockDate);
            system.debug(' Def Comm%:' + defaultplanPercent);



            //defaultplanPercent = 3.33;         // Get Default %
            // TODO: figure out how to determine which date option is selected even if start/end dates change
            // TODO: we might have to know when dates change and auto-adjust commission detail records
            Integer i = 0;
            for(DateSelectOptions dateSelectOption : dateSelectOptions) {
                Boolean isFirst = i == 1; // very first option is INVALID (blank), so isFirst is the second position
                Boolean isLast = i == dateSelectOptions.size() - 1;

                if(isFirst && startDateIsSystem) {
                    selectedStartDate = dateSelectOption.value;
                } else if(dateSelectOption.startDate == startDate) {
                    selectedStartDate = dateSelectOption.value;
                }

                if(isLast && endDateIsSystem) {
                    selectedEndDate = dateSelectOption.value;
                } else if(dateSelectOption.endDate == endDate) {
                    selectedEndDate = dateSelectOption.value;
                }

                if(selectedStartDate != null && selectedEndDate != null) {
                    break;
                }

                i ++;
            }
            if(selectedStartDate == null) {
                selectedStartDate = dateSelectOptions[1].value;

            }
            if(selectedEndDate == null) {
                selectedEndDate = dateSelectOptions[dateSelectOptions.size() - 1].value;
            }

            checkValidDates(lineStartDate, lineEndDate);
        }

        public void checkValidDates(Date lineStartDate, Date lineEndDate) {
            if(startDate < lineStartDate && endDate < lineStartDate) {
                invalidDates = true;
            } else if(startDate > lineEndDate && endDate > lineEndDate) {
                invalidDates = true;
            } else {
                invalidDates = false;
            }

            if(invalidDates) {
                selectedStartDate = 'INVALID';
                selectedEndDate = 'INVALID';
            }
        }
    }


    public class DateSelectOptions {

        @AuraEnabled public Integer key;
        @AuraEnabled public String value;
        @AuraEnabled public String startLabel;
        @AuraEnabled public String endLabel;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public Integer responsibilityPercent;

        public DateSelectOptions() {
            this.key = -1;
            this.startLabel = '';
            this.endLabel = '';
            this.value = 'INVALID';
        }

        public DateSelectOptions(Integer key, Date startDate, Date endDate) {
            this.key = key;
            this.startDate = startDate;
            this.endDate = endDate;
            this.responsibilityPercent = 100;
            this.startLabel = CPQ_Utils.formatDate(startDate, 'MMM d, yyyy');
            this.endLabel = CPQ_Utils.formatDate(endDate, 'MMM d, yyyy');
            this.value = startDate.format() + '-' + endDate.format();
        }
    }

    /**
     * Give a list of quote lines and contract created if nonamendment quote, return a list of CPQ_CommissionModel based on products
     *
     * This is the only method that should be called externally for working with quotes
     *
     * @param quoteLines
     *
     * @return
     */
    public static List<CPQ_CommissionModel> populateDataFromQuoteLines(List<SBQQ__QuoteLine__c> quoteLines, Date commLockDate) {
        Map<String, List<SBQQ__QuoteLine__c>> quoteLinesByProductId = (Map<String, List<SBQQ__QuoteLine__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(quoteLines, 'SBQQ__Product__c');
        List<CPQ_CommissionModel> commissionModels = new List<CPQ_CommissionModel>();

        for(String productId : quoteLinesByProductId.keySet()) {
            // TODO: break-out stand-alone digital
            commissionModels.add(new CPQ_CommissionModel(quoteLinesByProductId.get(productId), commLockDate));
        }

        System.debug('CPQ_CommissionModel: ' + JSON.serialize(commissionModels));
        return commissionModels;
    }

    /**
     *
     * @param contractId
     *
     * @return
     */
    public static List<CPQ_CommissionModel> populateDataFromContract(List<CPQ_CommissionMgtHelper.CombinedContractLines> contractLines) {
        List<CPQ_CommissionModel> commissionModels = new List<CPQ_CommissionModel>();


        // Group all contractLines by product (name)
        Map<String, List<CPQ_CommissionMgtHelper.CombinedContractLines>> contractLinesByProduct = new Map<String, List<CPQ_CommissionMgtHelper.CombinedContractLines>>();
        for(CPQ_CommissionMgtHelper.CombinedContractLines contractLine :contractLines) {
            String product = contractLine.getProduct();
            if(!contractLinesByProduct.containsKey(product)) {
                contractLinesByProduct.put(product, new List<CPQ_CommissionMgtHelper.CombinedContractLines>());
            }
            contractLinesByProduct.get(product).add(contractLine);
        }

        for(List<CPQ_CommissionMgtHelper.CombinedContractLines> currCombinedContractLines : contractLinesByProduct.values()) {
            // TODO: break-out stand-alone digital
            commissionModels.add(new CPQ_CommissionModel(currCombinedContractLines));
        }



        System.debug('CPQ_CommissionModel: ' + JSON.serialize(commissionModels));
        return commissionModels;
    }

}