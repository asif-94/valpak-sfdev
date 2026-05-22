/**
 * Created by aturner on 2019-02-22.
 */

public without sharing class CPQ_CommissionManagementController {

/*
    @AuraEnabled
    public static Staff_Assignment_Settings__c getStaffAssignmentSettings() {
        return Staff_Assignment_Settings__c.getInstance();
    }
*/
    @AuraEnabled
    public static Boolean isAllowEditStaffAssignments() {
        return FeatureManagement.checkPermission('ZVP_Allow_Edit_Staff_Assignments');
    }

    @AuraEnabled
    public static List<CPQ_CommissionModel> getCommissionsModels(Id recordId, String sObjectName) {
        if(sObjectName.toLowerCase().contains('quote')) {
            return getQuoteCommissionsModels(recordId);
        } else {
            return getContractCommissionsModels(recordId);
        }
    }


    @AuraEnabled
    public static List<ZVP_UserStaff__c> getUserStaffs(Id recordId, String sObjectName) {

        System.debug('getUserStaff(): ' + recordId);
        List<ZVP_UserStaff__c> userStaffs;

        if(sObjectName.toLowerCase().contains('quote')) {

            SBQQ__Quote__c quote = [
                SELECT Id, SBQQ__Account__r.ZVP_Franchise__c, SBQQ__Account__r.OwnerId
                FROM SBQQ__Quote__c
                WHERE Id = :recordId
            ];

            userStaffs = [
                SELECT Id, Name, ZVP_18_User_Staff_ID__c, ZVP_Account__c, ZVP_Non_User_Contact__c,
                    ZVP_Account_Control__c, ZVP_Active__c,
                    ZVP_Primary_ID__c, ZVP_Staff_Type__c, ZVP_User__c, ZVP_User_Staff_Name__c,
                    ZVP_Staff_Position__c, ZVP_Termination_Date__c, ZVP_Termination_Reason__c
                FROM ZVP_UserStaff__c
                WHERE ZVP_Account__c = :quote.SBQQ__Account__r.ZVP_Franchise__c
                    and ZVP_Active__c = TRUE
                Order by ZVP_User_Staff_Name__c, LastModifiedDate desc 
            ];

        } else {
            Contract contract = [
                SELECT Id, Account.ZVP_Franchise__c, Account.OwnerId
                FROM Contract
                WHERE Id = :recordId
            ];

            userStaffs = [
                SELECT Id, Name, ZVP_18_User_Staff_ID__c, ZVP_Account__c, ZVP_Non_User_Contact__c,
                    ZVP_Account_Control__c, ZVP_Active__c,
                    ZVP_Primary_ID__c, ZVP_Staff_Type__c, ZVP_User__c, ZVP_User_Staff_Name__c,
                    ZVP_Staff_Position__c, ZVP_Termination_Date__c, ZVP_Termination_Reason__c
                FROM ZVP_UserStaff__c
                WHERE ZVP_Account__c = :contract.Account.ZVP_Franchise__c
                    and ZVP_Active__c = True
                Order by ZVP_User_Staff_Name__c, LastModifiedDate desc 
            ];
        }


        System.debug('userStaffs: ' + userStaffs);

        return userStaffs;
    }


    @AuraEnabled
    public static void saveStaffDetailRecords(Id recordId, String sObjectName,
            String commissionModelsJSON) {
        System.debug('saveStaffDetailRecords()');

        System.debug('commissionModelsJSON' + commissionModelsJSON);
        List<CPQ_CommissionModel> commissionModels = (List<CPQ_CommissionModel>) JSON.deserialize(commissionModelsJSON, List<CPQ_CommissionModel>.class);

        ZVP_UserStaff__c defaultUserStaff = CPQ_CommissionMgtHelper.getDefaultUserStaff(recordId, sObjectName);
        List<ZVP_Staff_Sales_Header__c> staffSalesHeadersToInsert = new List<ZVP_Staff_Sales_Header__c>();
        List<CPQ_CommissionModel.CommissionModelLine> commissionModelLinesWithInsertedSSH = new List<CPQ_CommissionModel.CommissionModelLine>();
        List<SObject> cpqLinesToUpdate = new List<SObject>(); // quote, assets, subscriptions

        List<ZVP_Staff_Sales_Detail__c> staffDetailsToDelete = new List<ZVP_Staff_Sales_Detail__c>();
        List<ZVP_Staff_Sales_Detail__c> staffDetailsToInsert = new List<ZVP_Staff_Sales_Detail__c>();
        List<ZVP_Staff_Sales_Detail__c> staffDetailsToUpdate = new List<ZVP_Staff_Sales_Detail__c>();


        /**
         * Figure out if an SSH records need to be created
         */
        for(CPQ_CommissionModel commissionModel : commissionModels) {
            for(CPQ_CommissionModel.CommissionModelLine commissionModelLine : commissionModel.lines) {
                System.debug('commissionModelLine (initial): ' + commissionModelLine);
                if(commissionModelLine.staffSalesHeader.Id == null) {
                    commissionModelLinesWithInsertedSSH.add(commissionModelLine);
                    // TODO: set original sales rep and % (maybe do in code right before insert)
                    staffSalesHeadersToInsert.add(commissionModelLine.staffSalesHeader);
                }
            }
        }

        if(!staffSalesHeadersToInsert.isEmpty()) {
            if(defaultUserStaff != null) {
                for(ZVP_Staff_Sales_Header__c staffSalesHeader : staffSalesHeadersToInsert) {
                    staffSalesHeader.ZVP_Original_Sales_Rep_UserStaff_1__c = defaultUserStaff.Id;
                    staffSalesHeader.ZVP_Original_Sales_Rep_Responsibility_1__c = 100;
                }
            }
            insert staffSalesHeadersToInsert;
            System.debug('staffSalesHeadersToInsert: ' + staffSalesHeadersToInsert);

            /**
             * Update any CPQ objects if we created a new SSH
             */
            for(CPQ_CommissionModel.CommissionModelLine commissionModelLine : commissionModelLinesWithInsertedSSH) {
                if(commissionModelLine.quoteLine != null) {
                    cpqLinesToUpdate.add(new SBQQ__QuoteLine__c(Id=commissionModelLine.quoteLine.Id, ZVP_Staff_Sales_Header__c = commissionModelLine.staffSalesHeader.Id));
                }
                if(commissionModelLine.subscriptions != null && !commissionModelLine.subscriptions.isEmpty()) {
                    for(SBQQ__Subscription__c subscription : commissionModelLine.subscriptions) {
                        cpqLinesToUpdate.add(new SBQQ__Subscription__c(Id=subscription.Id, ZVP_Staff_Sales_Header__c = commissionModelLine.staffSalesHeader.Id));
                    }
                }
                if(commissionModelLine.assets != null && !commissionModelLine.assets.isEmpty()) {
                    for(Asset asset : commissionModelLine.assets) {
                        cpqLinesToUpdate.add(new Asset(Id=asset.Id, ZVP_Staff_Sales_Header__c = commissionModelLine.staffSalesHeader.Id));
                    }
                }
            }
            if(!cpqLinesToUpdate.isEmpty()) {
                // TODO: this DOES NOT YET update order product, subscription, assets
                // PARKER WILL TAKE THIS WORK ON!!!!!!!!!
                SBQQ.TriggerControl.disable();
                System.debug('cpqLinesToUpdate ' + cpqLinesToUpdate);
                update cpqLinesToUpdate;
                SBQQ.TriggerControl.enable();
            }

        }

        /**
         * Insert/update/create and SSD records
         * Updates are only made if isDirty is true
         * Delete are indicated by flaggedForDelete
         */
        for(CPQ_CommissionModel commissionModel : commissionModels) {
            for(CPQ_CommissionModel.CommissionModelLine commissionModelLine : commissionModel.lines) {
                System.debug('commissionModelLine: ' + commissionModelLine);
                Map<String, CPQ_CommissionModel.DateSelectOptions> dateOptionsByValue = new Map<String, CPQ_CommissionModel.DateSelectOptions>();
                Integer finalKey = 0;
                /**
                 * If date adjustment is needed, then build map of values to date options
                 * The value is stored on the detail records
                 * Keep track of final key to know if we should use system end date
                 */
                if(commissionModelLine.allowDateAdjustments) {
                    for(CPQ_CommissionModel.DateSelectOptions option : commissionModelLine.dateSelectOptions) {
                        dateOptionsByValue.put(option.value, option);
                        finalKey = option.key;
                    }
                }

                System.debug('commissionModelLine.detailIdsToDelete: ' + commissionModelLine.detailIdsToDelete);
                if(commissionModelLine.detailIdsToDelete != null && !commissionModelLine.detailIdsToDelete.isEmpty()) {
                    for(String Id : commissionModelLine.detailIdsToDelete) {
                        staffDetailsToDelete.add(new ZVP_Staff_Sales_Detail__c(Id = Id));
                    }
                }

                for(CPQ_CommissionModel.CommissionModelLineDetail commissionModelLineDetail : commissionModelLine.details) {
                    System.debug('commissionModelLineDetail: ' + commissionModelLineDetail);

                    Date startDate = commissionModelLineDetail.startDate;
                    Date endDate = commissionModelLineDetail.endDate;

                    if(!commissionModelLine.allowDateAdjustments) {
                        startDate = CPQ_CommissionMgtHelper.getSystemStartDate();
                        endDate = CPQ_CommissionMgtHelper.getSystemEndDate();
                    } else {
                        /**
                         * Specify start and end dates
                         * Use system dates if first or final item
                         */
                        if(dateOptionsByValue.get(commissionModelLineDetail.selectedStartDate).key == 0) {
                            startDate = CPQ_CommissionMgtHelper.getSystemStartDate();
                        } else {
                            startDate = dateOptionsByValue.get(commissionModelLineDetail.selectedStartDate).startDate;
                        }

                        if(dateOptionsByValue.get(commissionModelLineDetail.selectedEndDate).key == finalKey) {
                            endDate = CPQ_CommissionMgtHelper.getSystemEndDate();
                        } else {
                            endDate = dateOptionsByValue.get(commissionModelLineDetail.selectedEndDate).endDate;
                        }

                    }

                    if(commissionModelLineDetail.staffSalesDetail == null || commissionModelLineDetail.staffSalesDetail.Id == null) {
                        // INSERT
                        staffDetailsToInsert.add(new ZVP_Staff_Sales_Detail__c(
                            ZVP_Commission_Type__c = 'Sales Rep',
                            ZVP_Percentage_Responsible__c = commissionModelLineDetail.responsibilityPercent,
                            ZVP_Override_Commission__c = commissionModelLineDetail.overridePercent,
                            ZVP_Staff_Sales_Header__c = commissionModelLine.staffSalesHeader.Id,
                            ZVP_Start_Date__c = startDate,
                            ZVP_End_Date__c = endDate,
                            ZVP_UserStaff__c = commissionModelLineDetail.staffId
                        ));
                    } else {
                        // UPDATE
                        if(commissionModelLineDetail.isDirty) {
                            System.debug('startDate: ' + startDate);
                            System.debug('endDate: ' + endDate);
                            staffDetailsToUpdate.add(new ZVP_Staff_Sales_Detail__c(
                                Id = commissionModelLineDetail.staffSalesDetail.Id,
                                ZVP_Commission_Type__c = 'Sales Rep',
                                ZVP_Percentage_Responsible__c = commissionModelLineDetail.responsibilityPercent,
                                ZVP_Override_Commission__c = commissionModelLineDetail.overridePercent == commissionModelLineDetail.defaultplanPercent ? null : commissionModelLineDetail.overridePercent,
                                ZVP_Notes__c = commissionModelLineDetail.Notes,
                                ZVP_Start_Date__c = startDate,
                                ZVP_End_Date__c = endDate,
                                ZVP_UserStaff__c = commissionModelLineDetail.staffId
                            ));
                        } else {
                            System.debug('staffDetail rec was not modified, skipping update: ' + commissionModelLineDetail.staffSalesDetail);
                        }
                    }
                }
            }
        }

        System.debug('staffDetailsToDelete: ' + staffDetailsToDelete);
        System.debug('staffDetailsToInsert: ' + staffDetailsToInsert);
        System.debug('staffDetailsToUpdate: ' + staffDetailsToUpdate);

        if(!staffDetailsToDelete.isEmpty()) {
            delete staffDetailsToDelete;
        }
        if(!staffDetailsToInsert.isEmpty()) {
            insert staffDetailsToInsert;
        }
        if(!staffDetailsToUpdate.isEmpty()) {
            update staffDetailsToUpdate;
        }

    }

    @AuraEnabled
    public static List<ZVP_Staff_Sales_Detail_History__c> getStaffSalesDetailHistory(Id recordId, String sObjectName) {

        List<ZVP_Staff_Sales_Detail_History__c> staffSalesDetailHistory;

        if(sObjectName.toLowerCase().contains('quote')) {
            staffSalesDetailHistory = [
                SELECT  Id, Name, CreatedDate, CreatedBy.Name, ZVP_New_Commission_Type__c,
                    ZVP_New_End_Date__c, ZVP_New_Override_Commission__c,
                    ZVP_New_Percentage_Responsible__c, ZVP_New_Start_Date__c, ZVP_New_UserStaff__c,
                    ZVP_Previous_Notes__c,ZVP_New_Notes__c,
                    ZVP_Previous_Commission_Type__c, ZVP_Previous_End_Date__c,
                    ZVP_Previous_Override_Commission__c, ZVP_Previous_Percentage_Responsible__c,
                    ZVP_Previous_Start_Date__c, ZVP_Previous_UserStaff__c, ZVP_Staff_Sales_Header__c, ZVP_Type__c,
                    ZVP_Previous_UserStaff__r.ZVP_User_Staff_Name__c,
                    ZVP_New_UserStaff__r.ZVP_User_Staff_Name__c
                FROM ZVP_Staff_Sales_Detail_History__c
                WHERE ZVP_Staff_Sales_Header__c IN (SELECT ZVP_Staff_Sales_Header__c FROM SBQQ__QuoteLine__c WHERE SBQQ__Quote__c = :recordId)
                ORDER BY CreatedDate DESC
            ];
        } else {

            List<SBQQ__Subscription__c> subscriptions = [SELECT ZVP_Staff_Sales_Header__c FROM SBQQ__Subscription__c WHERE SBQQ__Contract__c = :recordId];
            List<Asset> assets = [SELECT ZVP_Staff_Sales_Header__c FROM Asset WHERE ZVP_Contract__c = :recordId];

            Set<Id> sshIds = CPQ_Utils.getIdSetFromList(subscriptions, 'ZVP_Staff_Sales_Header__c');
            sshIds.addAll(CPQ_Utils.getIdSetFromList(assets, 'ZVP_Staff_Sales_Header__c'));

            staffSalesDetailHistory = [
                SELECT  Id, Name, CreatedDate, CreatedBy.Name, ZVP_New_Commission_Type__c,
                    ZVP_New_End_Date__c, ZVP_New_Override_Commission__c,
                    ZVP_New_Percentage_Responsible__c, ZVP_New_Start_Date__c, ZVP_New_UserStaff__c,
                    ZVP_Previous_Notes__c,ZVP_New_Notes__c,
                    ZVP_Previous_Commission_Type__c, ZVP_Previous_End_Date__c,
                    ZVP_Previous_Override_Commission__c, ZVP_Previous_Percentage_Responsible__c,
                    ZVP_Previous_Start_Date__c, ZVP_Previous_UserStaff__c, ZVP_Staff_Sales_Header__c, ZVP_Type__c,
                    ZVP_Previous_UserStaff__r.ZVP_User_Staff_Name__c,
                    ZVP_New_UserStaff__r.ZVP_User_Staff_Name__c
                FROM ZVP_Staff_Sales_Detail_History__c
                WHERE ZVP_Staff_Sales_Header__c IN :sshIds
                ORDER BY CreatedDate DESC
            ];
        }
        return staffSalesDetailHistory;
    }

    @TestVisible
    private static List<CPQ_CommissionModel> getQuoteCommissionsModels(Id quoteId) {

        /** ZVP_Staff_Sales_Header__r will be replaced with an object that contains a subquery of detail lines */
        DateTime sshReplaceFix = dateTime.newInstance(2025,3,1);
        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, Name,  ZVP_Staff_Sales_Header__c, ZVP_Staff_Sales_Header__r.Id,
                SBQQ__Product__c, SBQQ__ProductCode__c, SBQQ__ProductFamily__c, ZVP_Product_Output__c, SBQQ__Quote__c,
                ZVP_Commissionable__c, SBQQ__EffectiveEndDate__c, SBQQ__EffectiveStartDate__c, SBQQ__EndDate__c,
                ZVP_Original_Quote_Line_Start_Date__c, SBQQ__ProductName__c, ZVP_Quote_Start_Date__c, SBQQ__RequiredBy__c,
                SBQQ__StartDate__c, ZVP_StartDateFromDistribution__c, SBQQ__SubscriptionPricing__c, SBQQ__SubscriptionTerm__c,
                ZVP_Commission_Group__c, SBQQ__Quote__r.SBQQ__MasterContract__r.ZVP_Commission_Lock_Date__c, SBQQ__Quote__r.SBQQ__Status__c, SBQQ__Quote__r.SBQQ__MasterContract__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :quoteId
            AND ZVP_Commissionable__c = true
            and (SBQQ__Source__c = null or CreatedDate < :sshReplaceFix ) //hide replace bundles as same SSH starting 3/1/25 rough fix in prod
            ORDER BY SBQQ__EffectiveStartDate__c, SBQQ__ProductName__c
        ];

        System.debug('quoteLines: ' + quoteLines);

        Date commLockDate;
        List<Contract> contracts = [SELECT Id, ZVP_Commission_Lock_Date__c FROM Contract WHERE SBQQ__Quote__c = : quoteId LIMIT 1];
        if(contracts.size()>0){
            commLockDate = contracts[0].ZVP_Commission_Lock_Date__c;
        } else if(quoteLines.size()>0){
            if(quoteLines[0].SBQQ__Quote__r.SBQQ__MasterContract__c <> null) commLockDate = quoteLines[0].SBQQ__Quote__r.SBQQ__MasterContract__r.ZVP_Commission_Lock_Date__c;
        } //else null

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
            WHERE Id IN (SELECT ZVP_Staff_Sales_Header__c FROM SBQQ__QuoteLine__c WHERE SBQQ__Quote__c = :quoteId)
        ]);

        System.debug('staffSalesHeaderMap: ' + staffSalesHeaderMap);

        // Get Commission Plans
        Set<Id> userStaffIds = new Set<Id>();
        for ( Id key: staffSalesHeaderMap.keySet()){
            for ( ZVP_Staff_Sales_Detail__c ssd: staffSalesHeaderMap.get(key).Staff_Sales_Details__r ) {
                userStaffIds.add(ssd.ZVP_UserStaff__c) ;
            }
        }
        Util.getCommissionPlans(userStaffIds);


        List<SBQQ__QuoteLine__c> quoteLinesThatNeedSSH = new List<SBQQ__QuoteLine__c>();

        /**
         * Add SSH records to matching quotes lines, or attempt to create new SSH records if a matching user staff record is created
         */
        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            if(staffSalesHeaderMap.containsKey(quoteLine.ZVP_Staff_Sales_Header__c)) {
                quoteLine.ZVP_Staff_Sales_Header__r = staffSalesHeaderMap.get(quoteLine.ZVP_Staff_Sales_Header__c);
            } else {
                // No existing SSH record exists for quote line
            }
        }

        List<CPQ_CommissionModel> commissionModels =  CPQ_CommissionModel.populateDataFromQuoteLines(quoteLines, commLockDate);
        commissionModels.sort();
        return commissionModels;

    }

    @TestVisible
    private static List<CPQ_CommissionModel> getContractCommissionsModels(Id contractId) {

        List<CPQ_CommissionMgtHelper.CombinedContractLines> contractLines = CPQ_CommissionMgtHelper.getCombinedContractLines(contractId);

        List<CPQ_CommissionModel> commissionModels =  CPQ_CommissionModel.populateDataFromContract(contractLines);
        commissionModels.sort();
        return commissionModels;

    }

}