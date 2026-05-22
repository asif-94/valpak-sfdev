/**
 * Created by austin.turner on 2019-02-25.
 *
 * This class contains utility/helper methods for commission management
 * This may be accessed from various triggerHandlers as well any other classes that interact with commissions management
 *
 */
public with sharing class CPQ_CommissionMgtHelper {

    public static String COMM_TYPE_SALES_REP = 'Sales Rep';
    public static String COMM_TYPE_SUPP_STAFF = 'Supplements';


    /**
     * userStaffsByQuoteId will map the user staff records to a give quote
     * This data is stored for use across multiple calls within the same transaction
     *
     */
    @TestVisible
    private static Map<String, ZVP_UserStaff__c> userStaffsByQuoteId;

    /**
     * Data Structure to hold all revised assets or subscriptions and the associated SSH header
     */
    public class CombinedContractLines {
        // Type - either asset or subscription
        public Schema.sObjectType objectType;
        public ZVP_Staff_Sales_Header__c staffSalesHeader;
        // latest subscription across all revisions - this is derived by CreatedDate
        public SBQQ__Subscription__c subscription;
        // latest asset across all revisions - this is derived by CreatedDate
        public Asset asset;
        // Product from first line
        public Product2 product;
        // List of all records, including revisions, that originated from one original quote line (either asset or subscription)
        public List<SObject> lines;

        public CombinedContractLines(List<SBQQ__Subscription__c> lines, Map<Id, ZVP_Staff_Sales_Header__c> staffSalesHeaderMap) {
            this.objectType = Schema.SBQQ__Subscription__c.getSObjectType();
            this.subscription = lines[0];
            this.product = lines[0].SBQQ__Product__r;
            this.lines = lines;
            setMostRecentLine();
            setStaffSalesHeader(staffSalesHeaderMap);
            System.debug('subscription: ' + subscription);
            System.debug('subscriptions: ' + lines);
        }

        public CombinedContractLines(List<Asset> lines, Map<Id, ZVP_Staff_Sales_Header__c> staffSalesHeaderMap) {
            this.objectType = Schema.Asset.getSObjectType();
            this.product = lines[0].Product2;
            this.lines = lines;
            setMostRecentLine();
            setStaffSalesHeader(staffSalesHeaderMap);
            System.debug('asset: ' + asset);
            System.debug('assets: ' + lines);
        }

        public Boolean isSubscription() {
            return objectType == Schema.SBQQ__Subscription__c.getSObjectType();
        }

        public void setStaffSalesHeader(Map<Id, ZVP_Staff_Sales_Header__c> staffSalesHeaderMap) {
            for(SObject line : lines) {
                Id staffSalesHeaderId = (Id) line.get('ZVP_Staff_Sales_Header__c');
                if(staffSalesHeaderId != null && staffSalesHeaderMap.containsKey(staffSalesHeaderId)) {
                    staffSalesHeader =  staffSalesHeaderMap.get(staffSalesHeaderId);
                    break;
                }
            }
        }

        public void setMostRecentLine() {
            SObject mostRecentLine;
            Datetime currCreatedDate;
            for (SObject line : lines) {
                if(currCreatedDate == null) {
                    currCreatedDate = (DateTime) line.get('CreatedDate');
                    mostRecentLine = line;
                    continue;
                }
                if(currCreatedDate <= (DateTime) line.get('CreatedDate')) {
                    currCreatedDate = (DateTime) line.get('CreatedDate');
                    mostRecentLine = line;
                }
            }
            if(isSubscription()) {
                this.subscription = (SBQQ__Subscription__c) mostRecentLine;
            } else {
                this.asset = (Asset) mostRecentLine;
            }

        }

        public String getProduct() {
            if(isSubscription()) {
                return subscription.SBQQ__Product__r.Name;
            } else {
                return asset.Product2.Name;
            }
        }

        public String getCommissionGroup() {
            if(isSubscription()) {
                return subscription.SBQQ__Product__r.ZVP_Default_Commission_Group__c;
            } else {
                return asset.Product2.ZVP_Default_Commission_Group__c;
            }
        }

        public Date getContractLockDate() {
            if(isSubscription()) {
                return subscription.SBQQ__Contract__r.ZVP_Commission_Lock_Date__c;
            } else {
                return asset.ZVP_Contract__r.ZVP_Commission_Lock_Date__c;
            }
        }

        public Account getAccount() {
            if(isSubscription()) {
                return subscription.SBQQ__Contract__r.Account;
            } else {
                return asset.ZVP_Contract__r.Account;
            }
        }


        public String getKey() {
            if(isSubscription()) {
                return String.valueOf(subscription.Id);
            } else {
                return String.valueOf(asset.Id);
            }
        }

        public String getLabel() {
            if(isSubscription()) {
                return String.valueOf(subscription.ZVP_Original_Quote_Line_Start_Date__c);
            } else {
                return String.valueOf(asset.ZVP_Start_Date__c);
            }
        }

        public Date getStartDate() {
            if(isSubscription()) {
                return subscription.SBQQ__StartDate__c;
            } else {
                return asset.ZVP_Start_Date__c;
            }
        }

        public Date getEndDate() {
            if(isSubscription()) {
                return subscription.SBQQ__EndDate__c;
            } else {
                // We do not have an end date for assets - this is also not shown in UI anywhere
                return asset.ZVP_Start_Date__c;
            }
        }

    }

    /**
     * Data structure used to associate quote lines to staff sales head/detail records
     */
    @TestVisible
    private class StaffSalesHeaderMap {

        public SBQQ__QuoteLine__c quoteLine {get; set;}
        public ZVP_UserStaff__c userStaff {get; set;}
        public ZVP_Staff_Sales_Header__c staffSalesHeader {get; set;}
        public ZVP_Staff_Sales_Detail__c staffSalesDetail {get; set;}

        public void addStaffLookupToQuoteLine() {
            if(staffSalesHeader != null && staffSalesHeader.Id != null) {
                quoteLine.ZVP_Staff_Sales_Header__c = staffSalesHeader.Id;
            }
        }

        public ZVP_Staff_Sales_Detail__c initStaffSalesDetail() {
            if(staffSalesHeader != null && userStaff != null) {
                staffSalesDetail = CPQ_CommissionMgtHelper.initStaffSalesDetail(quoteLine, userStaff.Id);
            }
            return staffSalesDetail;
        }

    }

    /**
     * Create staff sales header lines for provided quotes lines
     * (using in quote line trigger handler)
     *
     * @param quoteLines
     */
    public static void createStaffSalesHeader(List<SBQQ__QuoteLine__c> quoteLines) {
        System.debug('getUserStaffByQuoteId(): ' + quoteLines);

        // If quote line is being inserted and the source field is populated, we know it is cloned and should clear the SSH lookup to ensure a new one is created
        //EMB comment out. Source is for Replace not Clone so need to keep
        /*for(SBQQ__QuoteLine__c quoteLine : (List<SBQQ__QuoteLine__c>) CPQ_Utils.findRecsWithNonMatchingValue(quoteLines, 'SBQQ__Source__c', null)) {
            quoteLine.ZVP_Staff_Sales_Header__c = null;
        }
        */

        // If quote line is being inserted and the type field is Renewal, we know it is part of a renewal and should clear the SSH lookup to ensure a new one is created
        for(SBQQ__QuoteLine__c quoteLine : (List<SBQQ__QuoteLine__c>) CPQ_Utils.findRecsWithMatchingValue(quoteLines, 'ZVP_Quote_Line_Type__c', 'Renewal')) {
            quoteLine.ZVP_Staff_Sales_Header__c = null;
        }

        // Filter quote lines that are not using billing
        quoteLines = (List<SBQQ__QuoteLine__c>) CPQ_Utils.findRecsWithMatchingValue(quoteLines, 'ZVP_Franchise_Using_Billing__c', true);
        System.debug('quoteLines using billing: ' + quoteLines);
        // Get quote lines that are commissionable and do not already have SSH (amendment lines will already have SSH)
        quoteLines = (List<SBQQ__QuoteLine__c>) CPQ_Utils.findRecsWithMatchingValue(quoteLines, 'ZVP_Commissionable__c', true);
        System.debug('quoteLines that are commissionable: ' + quoteLines);

        quoteLines = (List<SBQQ__QuoteLine__c>) CPQ_Utils.findRecsWithMatchingValue(quoteLines, 'ZVP_Staff_Sales_Header__c', null);
        System.debug('quoteLines without a SSH: (creating SSH/SSD for these records) ' + quoteLines);

        if(quoteLines.size() > 0) {
            // Query all user staff records for quotes (or obtain data from cache if already obtained for quote)
            userStaffsByQuoteId = getUserStaffByQuoteId(quoteLines);

            List<StaffSalesHeaderMap> userStaffsMaps = new List<StaffSalesHeaderMap>();
            List<ZVP_Staff_Sales_Header__c> staffSalesHeaders = new List<ZVP_Staff_Sales_Header__c>();
            List<ZVP_Staff_Sales_Detail__c> staffSalesDetails = new List<ZVP_Staff_Sales_Detail__c>();

            Boolean hasError = false;

            for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
                StaffSalesHeaderMap userStaffsMap = new StaffSalesHeaderMap();
                userStaffsMaps.add(userStaffsMap);
                userStaffsMap.quoteLine = quoteLine;

                if(userStaffsByQuoteId.containsKey(quoteLine.SBQQ__Quote__c)) {
                    userStaffsMap.userStaff = userStaffsByQuoteId.get(quoteLine.SBQQ__Quote__c);
                    userStaffsMap.staffSalesHeader = initStaffSalesHeader(quoteLine);
                    staffSalesHeaders.add(userStaffsMap.staffSalesHeader);
                } else {
                   // quoteLine.addError('A user staff record could not be found for this quote. This must be corrected before a quote can be created. Please contact a Valpak administrator for assistance.');
                    hasError = true;
                }
            }
            if(hasError) {
                // We marked quote lines as erroneous, transaction cannot be continued
                return;
            }

            insert staffSalesHeaders;
            System.debug('staffSalesHeaders: ' + staffSalesHeaders);

            System.debug('userStaffsMaps: ' + userStaffsMaps);

            for(StaffSalesHeaderMap userStaffsMap : userStaffsMaps) {
                System.debug('userStaffsMap: ' + userStaffsMap);

                userStaffsMap.addStaffLookupToQuoteLine();
                ZVP_Staff_Sales_Detail__c staffSalesDetail = userStaffsMap.initStaffSalesDetail();

                if(staffSalesDetail != null) {
                    staffSalesDetails.add(staffSalesDetail);
                }
            }
            insert staffSalesDetails;
            System.debug('staffSalesDetails: ' + staffSalesDetails);
        }
    }


    /**
     * Create a default record for ZVP_Staff_Sales_Header__c
     * Used as a central place as it is called from multiple locations (trigger / UI)
     *
     * This method just ensures there is one single place to map the fields of a new record
     *
     * @param quoteLine
     *
     * @return
     */
    public static ZVP_Staff_Sales_Header__c initStaffSalesHeader(SBQQ__QuoteLine__c quoteLine) {
        return new ZVP_Staff_Sales_Header__c(
            ZVP_Short_Name__c = quoteLine.Id
        );
    }

    public static ZVP_Staff_Sales_Header__c initStaffSalesHeader(CPQ_CommissionMgtHelper.CombinedContractLines contractLine) {
        if(contractLine.isSubscription()) {
            return new ZVP_Staff_Sales_Header__c(
                ZVP_Short_Name__c = contractLine.subscription.SBQQ__OriginalQuoteLine__c
            );
        } else {
            return new ZVP_Staff_Sales_Header__c(
                ZVP_Short_Name__c = contractLine.asset.SBQQ__LatestQuoteLine__c
            );
        }
    }

    /**
     * Create a default record for ZVP_Staff_Sales_Detail__c
     * Used as a central place as it is called from multiple locations (trigger / UI)
     *
     * @param quoteLine
     * @param staffSalesHeaderId (can be null)
     * @param userStaffId (can be null)
     *
     * @return
     */
    public static ZVP_Staff_Sales_Detail__c initStaffSalesDetail(SBQQ__QuoteLine__c quoteLine, Id userStaffId) {
        System.debug('initStaffSalesDetail(): ' + quoteLine);
        ZVP_UserStaff__c userStaff;
        if(userStaffsByQuoteId == null) {
            userStaffsByQuoteId = getUserStaffByQuoteId(new List<SBQQ__QuoteLine__c>{quoteLine});
            if(userStaffsByQuoteId.containsKey(quoteLine.SBQQ__Quote__c)) {
                userStaff = userStaffsByQuoteId.get(quoteLine.SBQQ__Quote__c);
                System.debug('Assigning user staff record to staff detail for quoteLine');
            } else {
                System.debug('No default user staff record found to assign to new detail line for quoteLine');
            }
        }
        // TODO: what if this is from an amendment quote line?
        // TODO: do we need to handle differently for subscription lines that are not part of a bundle?
        ZVP_Staff_Sales_Detail__c staffDetail = new ZVP_Staff_Sales_Detail__c(
            ZVP_Commission_Type__c = COMM_TYPE_SALES_REP,
            ZVP_Start_Date__c = getSystemStartDate(),
            ZVP_End_Date__c = getSystemEndDate(),
            ZVP_Override_Commission__c = null,
            ZVP_Percentage_Responsible__c = 100,
            ZVP_Staff_Sales_Header__c = quoteLine.ZVP_Staff_Sales_Header__c,
            ZVP_UserStaff__c = userStaffId,
            ZVP_UserStaff__r = userStaff
        );

        System.debug('Created new staffDetail instance: ' + staffDetail);
        return staffDetail;
    }

    public static ZVP_Staff_Sales_Detail__c initStaffSalesDetail(CPQ_CommissionMgtHelper.CombinedContractLines contractLine) {
        System.debug('initStaffSalesDetail(): ' + contractLine);
        ZVP_UserStaff__c userStaff = getDefaultUserStaffForAccount(contractLine.getAccount());
        Id userStaffId;
        if(userStaff != null) {
            userStaffId = userStaff.Id;
        }

        ZVP_Staff_Sales_Detail__c staffDetail = new ZVP_Staff_Sales_Detail__c(
            ZVP_Commission_Type__c = COMM_TYPE_SALES_REP,
            ZVP_Start_Date__c = contractLine.getStartDate(),
            ZVP_End_Date__c = contractLine.getEndDate(),
            ZVP_Override_Commission__c = null,
            ZVP_Percentage_Responsible__c = 100,
            ZVP_Staff_Sales_Header__c = contractLine.staffSalesHeader.Id,
            ZVP_UserStaff__c = userStaffId,
            ZVP_UserStaff__r = userStaff
        );

        System.debug('Created new staffDetail instance: ' + staffDetail);
        return staffDetail;
    }

    /**
     * When quote lines are deleted, the staff sales header lines must also be deleted to avoid leaving orphaned lines
     *
     * @param quoteLinesBeingDeleted
     */
   // @Future
    public static void deleteStaffSalesHeader(Set<Id> staffSalesHeaderIdsToDelete) {
        System.debug('deleteStaffSalesHeader: ' + staffSalesHeaderIdsToDelete);
        List<ZVP_Staff_Sales_Header__c> staffSalesHeaders = new List<ZVP_Staff_Sales_Header__c>();

        for(Id recId : staffSalesHeaderIdsToDelete) {
            staffSalesHeaders.add(new ZVP_Staff_Sales_Header__c(Id = recId));
        }
        if(!staffSalesHeaders.isEmpty()) {
            System.debug('staffSalesHeaders: ' + staffSalesHeaders);
            delete staffSalesHeaders;
        }
    }

    public static Date getSystemStartDate() {
        return Date.newInstance(1700, 1, 1);
    }
    public static Date getSystemEndDate() {
        return Date.newInstance(2999, 12, 31);
    }


    /**
     * For either a quote or contract id, find the default user staff record
     *
     * @param recordId
     * @param sObjectName
     *
     * @return
     */
    public static ZVP_UserStaff__c getDefaultUserStaff(Id recordId, String sObjectName) {
        System.debug('getDefaultUserStaff(): ' + sObjectName + ' - ' + recordId);
        Id franchiseId;
        Id ownerId;
        if(sObjectName.toLowerCase().contains('quote')) {
            SBQQ__Quote__c quote = [
                SELECT Id, SBQQ__Account__r.ZVP_Franchise__c, SBQQ__Account__r.OwnerId
                FROM SBQQ__Quote__c
                WHERE Id = :recordId
            ];
            // Set franchise and owner
            franchiseId = quote.SBQQ__Account__r.ZVP_Franchise__c;
            ownerId = quote.SBQQ__Account__r.OwnerId;

        } else {
            Contract contract = [
                SELECT Id, Account.ZVP_Franchise__c, Account.OwnerId
                FROM Contract
                WHERE Id = :recordId
            ];
            // Set franchise and owner
            franchiseId = contract.Account.ZVP_Franchise__c;
            ownerId = contract.Account.OwnerId;
        }

        List<ZVP_UserStaff__c> userStaffs = [
            SELECT Id, Name, ZVP_18_User_Staff_ID__c, ZVP_Account__c, ZVP_Non_User_Contact__c,
                ZVP_Account_Control__c, ZVP_Active__c,
                ZVP_Primary_ID__c, ZVP_Staff_Type__c, ZVP_User__c, ZVP_User_Staff_Name__c,
                ZVP_User__r.ZVP_Full_Name__c
            FROM ZVP_UserStaff__c
            WHERE ZVP_User__c = :ownerId
            AND ZVP_Account__c = :franchiseId
//            AND ZVP_Primary_ID__c = 'Y'
            Order by LastModifiedDate desc      // Latest Updated Record Used
            LIMIT 1
        ];

        if(!userStaffs.isEmpty()) {
            System.debug('Found default user staff: ' + userStaffs[0]);
            return userStaffs[0];
        } else {
            System.debug('Could not find default user staff');
            return null;
        }
    }


    /**
     * Get user staffs for the quotes belonging to quote lines
     * This method caches the results in the static variable "userStaffsByQuoteId"
     * so that if called multiple times, the same data will be used and queries will be avoided
     *
     * If the quote.account.owner does not havea userStaff record for this franchise, then the a userStaff record for the franchise owner will be used
     *
     * @param quoteLines
     *
     * @return
     */
    @TestVisible
    private static Map<String, ZVP_UserStaff__c> getUserStaffByQuoteId(List<SBQQ__QuoteLine__c> quoteLines) {
        System.debug('getUserStaffByQuoteId(): ' + quoteLines);

        Set<Id> quoteIds = CPQ_Utils.getIdSetFromList(quoteLines, 'SBQQ__Quote__c');

        if(userStaffsByQuoteId == null) {
            userStaffsByQuoteId = new Map<String, ZVP_UserStaff__c>();
        }

        for(Id quoteId : quoteIds) {
            if(userStaffsByQuoteId.containsKey(quoteId)) {
                quoteIds.remove(quoteId);
            }
        }

        if(quoteIds.size() > 0) {
            // User Staff where user == Quote.Account.Account Owner and UserStaff.Franchise equals Quote.Account.FranchiseAccount and UserStaff.Primary == true (edited)
            List<SBQQ__Quote__c> quotes = [
                SELECT Id, SBQQ__Account__r.ZVP_Franchise__c,
                    SBQQ__Account__r.ZVP_Franchise__r.OwnerId, 
                    SBQQ__Account__r.OwnerId
                FROM SBQQ__Quote__c
                WHERE Id IN :quoteIds
            ];

            System.debug('quotes: ' + quotes);

           // Map<String, SBQQ__Quote__c> quotesByAccountOwnerId = new Map<String, SBQQ__Quote__c>();
           // Map<String, SBQQ__Quote__c> quotesFranchiseOwnerId = new Map<String, SBQQ__Quote__c>();

           // for(SBQQ__Quote__c quote : quotes) {
           //     quotesByAccountOwnerId.put(quote.SBQQ__Account__r.OwnerId, quote);
           //     quotesFranchiseOwnerId.put(quote.SBQQ__Account__r.ZVP_Franchise__r.OwnerId, quote);
           // }

            Set<Id> userIds = CPQ_Utils.getIdSetFromList(quotes, 'SBQQ__Account__r.OwnerId');
            Set<Id> franchiseOwnerIds = CPQ_Utils.getIdSetFromList(quotes, 'SBQQ__Account__r.ZVP_Franchise__r.OwnerId');
            Set<Id> franchiseIds = CPQ_Utils.getIdSetFromList(quotes, 'SBQQ__Account__r.ZVP_Franchise__c');

            //System.debug('quotesByAccountOwnerId: ' + quotesByAccountOwnerId);
            System.debug('userIds: ' + userIds);
            System.debug('franchiseIds: ' + franchiseIds);


            List<ZVP_UserStaff__c> userStaffs = [
                SELECT Id, Name, ZVP_18_User_Staff_ID__c, ZVP_Account__c, ZVP_Non_User_Contact__c,
                    ZVP_Account_Control__c, ZVP_Active__c,
                    ZVP_Primary_ID__c, ZVP_Staff_Type__c, ZVP_User__c, ZVP_User_Staff_Name__c,
                    ZVP_User__r.ZVP_Full_Name__c
                FROM ZVP_UserStaff__c
                WHERE (ZVP_User__c IN :userIds OR ZVP_User__c IN :franchiseOwnerIds)
                AND ZVP_Account__c IN :franchiseIds
                Order by ZVP_Active__c , LastModifiedDate   // So Last Updated one will be used for Quote. prioritizing active userstaff
//                AND ZVP_Primary_ID__c = 'Y'
            ];
            Map<Id,ZVP_UserStaff__c> mapUsrstff = new Map<id, ZVP_UserStaff__c>();
            for ( ZVP_UserStaff__c usf: userStaffs){
                mapUsrstff.put(usf.ZVP_User__c, usf);  
            }
            System.debug('userStaffs: ' + userStaffs);
            System.debug('mapUsrstff: ' + mapUsrstff);

            /**
             * For each user staff, look at the quote record and ensure that the user staff matches up to the franchise
             */
            for(SBQQ__Quote__c qt : quotes) {
                ZVP_UserStaff__c usf = mapUsrstff.get(qt.SBQQ__Account__r.OwnerId);
                if ( usf <> null && qt.SBQQ__Account__r.ZVP_Franchise__c == usf.ZVP_Account__c){
                    userStaffsByQuoteId.put(qt.Id, usf);
                }
                else {
                    ZVP_UserStaff__c usf2 = mapUsrstff.get(qt.SBQQ__Account__r.ZVP_Franchise__r.OwnerId);
                    if ( usf2 <> null && qt.SBQQ__Account__r.ZVP_Franchise__c == usf2.ZVP_Account__c){
                        userStaffsByQuoteId.put(qt.Id, usf2);
                    }
                    else {
                        System.debug('User staff record does not match the quote account owner or franchise owner: ' + qt); 
                    }
                }
            }
            /*
            for(ZVP_UserStaff__c userStaff : userStaffs) {
                // Get userStaff record for account owner
                if(quotesByAccountOwnerId.containsKey(userStaff.ZVP_User__c) && quotesByAccountOwnerId.get(userStaff.ZVP_User__c).SBQQ__Account__r.ZVP_Franchise__c == userStaff.ZVP_Account__c) {
                    SBQQ__Quote__c quote = quotesByAccountOwnerId.get(userStaff.ZVP_User__c);
                    if(quote.SBQQ__Account__r.ZVP_Franchise__c == userStaff.ZVP_Account__c) {
                        userStaffsByQuoteId.put(quote.Id, userStaff);
                    }
                    // Get the userStaff record for the Franchise Owner, since the account owner did not seem to belong to the franchise for this quote
                } else if(quotesFranchiseOwnerId.containsKey(userStaff.ZVP_User__c) && quotesFranchiseOwnerId.get(userStaff.ZVP_User__c).SBQQ__Account__r.ZVP_Franchise__c == userStaff.ZVP_Account__c) {
                    SBQQ__Quote__c quote = quotesFranchiseOwnerId.get(userStaff.ZVP_User__c);
                    if(quote.SBQQ__Account__r.ZVP_Franchise__c == userStaff.ZVP_Account__c) {
                        userStaffsByQuoteId.put(quote.Id, userStaff);
                    }
                } else {
                    System.debug('User staff record does not match the quote account owner or franchise owner: ' + userStaff);
                }
                
            }
            */
        }
        System.debug('userStaffsByQuoteId: ' + userStaffsByQuoteId);
        return userStaffsByQuoteId;
    }

    @TestVisible
    private static ZVP_UserStaff__c getDefaultUserStaffForAccount(Account account) {
        System.debug('getDefaultUserStaffForAccount(): ' + account);


        List<ZVP_UserStaff__c> userStaffs = [
            SELECT Id, Name, ZVP_18_User_Staff_ID__c, ZVP_Account__c, ZVP_Non_User_Contact__c,
                ZVP_Account_Control__c, ZVP_Active__c,
                ZVP_Primary_ID__c, ZVP_Staff_Type__c, ZVP_User__c, ZVP_User_Staff_Name__c,
                ZVP_User__r.ZVP_Full_Name__c
            FROM ZVP_UserStaff__c
            WHERE ZVP_User__c = :account.OwnerId
            AND ZVP_Account__c = :account.ZVP_Franchise__c
            order by LastModifiedDate desc  // Latest Updated Record Used
            Limit 1
//            AND ZVP_Primary_ID__c = 'Y'
        ];

        if(userStaffs.isEmpty()) {
            return null;
        } else {
            return userStaffs[0];
        }
    }

    /**
     * Combine all contract lines into sets across all amendments
     * If a line was amended many times, then one CombinedContractLines instance will contain all the lines
     * If a line was never amended, then the CombinedContractLines instance will only have one record in the list
     *
     * @param contractId
     *
     * @return
     */
    public static List<CombinedContractLines> getCombinedContractLines(Id contractId) {

        List<SBQQ__Subscription__c> subscriptions = [
            SELECT Id, Name, SBQQ__Contract__c, SBQQ__OrderProduct__c, ZVP_Staff_Sales_Header__c,
                ZVP_Original_Quote_Line_Start_Date__c, SBQQ__ProductName__c, SBQQ__QuoteLine__c, SBQQ__RequiredById__c,
                SBQQ__OriginalQuoteLine__c, SBQQ__RevisedSubscription__c, SBQQ__StartDate__c, SBQQ__EndDate__c,
                SBQQ__Contract__r.Account.Id, SBQQ__Contract__r.Account.OwnerId, SBQQ__Contract__r.Account.ZVP_Franchise__c,
                SBQQ__Product__c, SBQQ__Product__r.Id, SBQQ__Product__r.Name, SBQQ__Product__r.ZVP_Default_Commission_Group__c,
                CreatedDate, SBQQ__Contract__r.ZVP_Commission_Lock_Date__c
            FROM SBQQ__Subscription__c
            WHERE SBQQ__Contract__c = :contractId
            AND SBQQ__Product__r.ZVP_Commissionable__c = true
            ORDER BY ZVP_Original_Quote_Line_Start_Date__c, SBQQ__RevisedSubscription__c NULLS FIRST, Name
        ];

        List<Asset> assets = [
            SELECT Id, Name, ZVP_Asset_Display_Name__c, ZVP_Start_Date__c,
                //ZVP_Latest_QL_Start_Date__c, ZVP_Latest_QL_End_Date__c,
                SBQQ__LatestQuoteLine__c, SBQQ__OrderProduct__c, SBQQ__QuoteLine__c, ZVP_Staff_Sales_Header__c, ZVP_Contract__c,
                ZVP_Contract__r.Account.Id, ZVP_Contract__r.Account.OwnerId, ZVP_Contract__r.Account.ZVP_Franchise__c,
                SBQQ__RequiredBySubscription__c, SBQQ__RevisedAsset__c, Product2Id, Product2.Id, Product2.Name,
                Product2.ZVP_Default_Commission_Group__c, ZVP_Contract__r.ZVP_Commission_Lock_Date__c, 
                CreatedDate
            FROM Asset
            WHERE ZVP_Contract__c = :contractId
            AND Product2.ZVP_Commissionable__c = true
            ORDER BY ZVP_Start_Date__c, SBQQ__RevisedAsset__c NULLS FIRST, CreatedDate
        ];

        Set<Id> SSHIds = CPQ_Utils.getIdSetFromList(subscriptions, 'ZVP_Staff_Sales_Header__c');
        SSHIds.addAll(CPQ_Utils.getIdSetFromList(assets, 'ZVP_Staff_Sales_Header__c'));

        Map<Id, ZVP_Staff_Sales_Header__c> staffSalesHeaderMap = new Map<Id, ZVP_Staff_Sales_Header__c>([
            SELECT Id, Name, LastModifiedDate, ZVP_Short_Name__c,
            (
                SELECT Id, Name, ZVP_Commission_Type__c, ZVP_Start_Date__c, ZVP_End_Date__c,
                    ZVP_Override_Commission__c, ZVP_Percentage_Responsible__c,ZVP_Notes__c,
                    ZVP_Staff_Sales_Header__c, ZVP_User_Staff_Name__c, ZVP_UserStaff__c, ZVP_UserStaff__r.ZVP_User__c
                FROM Staff_Sales_Details__r
                ORDER BY ZVP_Start_Date__c, ZVP_End_Date__c
            )
            FROM ZVP_Staff_Sales_Header__c
            WHERE Id IN :SSHIds
        ]);

        // Get Commission Plans
        Set<Id> userStaffIds = new Set<Id>();
        for ( Id key: staffSalesHeaderMap.keySet()){
            for ( ZVP_Staff_Sales_Detail__c ssd: staffSalesHeaderMap.get(key).Staff_Sales_Details__r ) {
                userStaffIds.add(ssd.ZVP_UserStaff__c) ;
            }
        }
        Util.getCommissionPlans(userStaffIds);

        List<CombinedContractLines> contractLines = new List<CombinedContractLines>();

        Map<String, List<Asset>> assetsByLatestQuoteLine = (Map<String, List<Asset>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(assets, 'SBQQ__LatestQuoteLine__c');
        for(List<Asset> currAssets : assetsByLatestQuoteLine.values()) {
            contractLines.add(new CombinedContractLines(currAssets, staffSalesHeaderMap));
        }

        Map<String, List<SBQQ__Subscription__c>> subscriptionsByOriginalQuoteLine = (Map<String, List<SBQQ__Subscription__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(subscriptions, 'SBQQ__OriginalQuoteLine__c');
        for(List<SBQQ__Subscription__c> currSubscriptions : subscriptionsByOriginalQuoteLine.values()) {
            contractLines.add(new CombinedContractLines(currSubscriptions, staffSalesHeaderMap));
        }

        return contractLines;

    }

}