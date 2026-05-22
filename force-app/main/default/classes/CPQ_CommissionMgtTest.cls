/**
 * Created by aturner on 2019-03-23.
 * TESTS FOR:
 *  - CPQ_CommissionManagementController
 *  - CPQ_CommissionMgtHelper
 *  - CPQ_CommissionModel
 */
@IsTest
private class CPQ_CommissionMgtTest {
    private static ZVP_UserStaff__c userStaff {get{
        if(userStaff == null) {
            userStaff = [SELECT Id FROM ZVP_UserStaff__c LIMIT 1];
        }
        return userStaff;
    } set;}
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();

        Test.stopTest();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();


        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

    }

    private static void populateUserStaffOnDetails(List<CPQ_CommissionModel> commissionModels) {
        for(CPQ_CommissionModel model : commissionModels) {
            for(CPQ_CommissionModel.CommissionModelLine line : model.lines) {
                line.staffSalesHeader = new ZVP_Staff_Sales_Header__c(ZVP_Short_Name__c = 'test');
                for(CPQ_CommissionModel.CommissionModelLineDetail detail : line.details) {
                    detail.staffId = userStaff.Id;
                }
            }
        }
    }

    private static void removeUnsavedDetailRecords(List<CPQ_CommissionModel> commissionModels) {
        for(CPQ_CommissionModel model : commissionModels) {
            for(CPQ_CommissionModel.CommissionModelLine line : model.lines) {
                line.staffSalesHeader = new ZVP_Staff_Sales_Header__c(ZVP_Short_Name__c = 'test');
                for(Integer i = line.details.size() - 1; i >= 0; i--){
                    if(line.details[i].staffSalesDetail.Id == null) {
                        line.details.remove(i);
                    }
                }
            }
        }
    }

    @IsTest
    static void createStaffSalesHeader() {
        List<SBQQ__QuoteLine__c> quoteLinesWithSSH = [SELECT Id FROM SBQQ__QuoteLine__c WHERE ZVP_Commissionable__c = true AND ZVP_Staff_Sales_Header__c != null];
        List<SBQQ__QuoteLine__c> quoteLinesEligibleForSSH = [SELECT Id FROM SBQQ__QuoteLine__c WHERE ZVP_Commissionable__c = true];
        System.assertEquals(quoteLinesWithSSH.size(), quoteLinesEligibleForSSH.size());
    }

    @IsTest
    static void deleteStaffSalesHeader() {
        Test.startTest();
        List<ZVP_Staff_Sales_Header__c> staffSalesHeaders = [SELECT Id FROM ZVP_Staff_Sales_Header__c];
        List<ZVP_Staff_Sales_Detail__c> staffSalesDetail = [SELECT Id FROM ZVP_Staff_Sales_Detail__c];
        List<SBQQ__QuoteLine__c> quoteLinesWithSSH = [SELECT Id FROM SBQQ__QuoteLine__c WHERE ZVP_Staff_Sales_Header__c != null];

        System.assert(staffSalesHeaders.size() > 0);
        System.assert(staffSalesDetail.size() > 0);
        System.assertEquals(staffSalesHeaders.size(), quoteLinesWithSSH.size());

        delete quoteLinesWithSSH;
        Test.stopTest();

        System.assertEquals(0, [SELECT Id FROM ZVP_Staff_Sales_Header__c].size());

    }

    @IsTest
    static void isAllowEditStaffAssignments() {
        Test.startTest();
        Boolean isEditAllowed = CPQ_CommissionManagementController.isAllowEditStaffAssignments();
         
        Test.stopTest();
    }

    @IsTest
    static void getCommissionsModels() {
        Id quoteId = [SELECT Id FROM SBQQ__Quote__c].Id;
        Id contractId = [SELECT Id FROM Contract].Id;
        List<CPQ_CommissionModel> commissionModelsFromQuote = CPQ_CommissionManagementController.getCommissionsModels(quoteId, 'SBQQ__Quote__c');
        List<CPQ_CommissionModel> commissionModelFromContract = CPQ_CommissionManagementController.getCommissionsModels(contractId, 'Contract');
        System.assert(!commissionModelsFromQuote.isEmpty());
        System.assert(!commissionModelFromContract.isEmpty());


        // Delete SSH so that one is created on the fly for code coverage
        delete [SELECT Id FROM ZVP_Staff_Sales_Header__c];

        commissionModelFromContract = CPQ_CommissionManagementController.getCommissionsModels(contractId, 'Contract');
        System.assert(!commissionModelFromContract.isEmpty());
    }


    @IsTest
    static void getUserStaffs() {
        Id quoteId = [SELECT Id FROM SBQQ__Quote__c].Id;
        Id contractId = [SELECT Id FROM Contract].Id;
        List<ZVP_UserStaff__c> userStaffsFromQuote = CPQ_CommissionManagementController.getUserStaffs(quoteId, 'SBQQ__Quote__c');
        List<ZVP_UserStaff__c> userStaffsFromContract = CPQ_CommissionManagementController.getUserStaffs(contractId, 'Contract');
        System.assert(!userStaffsFromQuote.isEmpty());
        System.assert(!userStaffsFromContract.isEmpty());
    }

    @IsTest
    static void saveStaffDetailRecordsInsertAndDelete() {
        // [x] - test delete
        // [ ] - test update
        // [ ] - test skip update
        // [x] - test insert
        Id quoteId = [SELECT Id FROM SBQQ__Quote__c].Id;
        List<ZVP_Staff_Sales_Detail__c> ssdBeforeChanges = [
            SELECT Id, Name, ZVP_Commission_Type__c, ZVP_End_Date__c,
                ZVP_Override_Commission__c, ZVP_Percentage_Responsible__c, ZVP_Staff_Sales_Header__c,
                ZVP_Start_Date__c, ZVP_UserStaff__c, ZVP_Notes__c
            FROM ZVP_Staff_Sales_Detail__c
        ];

        System.debug('ssdBeforeChanges: ' + ssdBeforeChanges);

        List<CPQ_CommissionModel> commissionModelsFromQuote = CPQ_CommissionManagementController.getCommissionsModels(quoteId, 'SBQQ__Quote__c');
        populateUserStaffOnDetails(commissionModelsFromQuote);

        CPQ_CommissionModel.CommissionModelLineDetail detail = new CPQ_CommissionModel.CommissionModelLineDetail();

        detail.key = String.valueOf(commissionModelsFromQuote[0].lines[0].nextDetailKey);
        detail.staffId = commissionModelsFromQuote[0].lines[0].details[0].staffId;
        detail.staffName = commissionModelsFromQuote[0].lines[0].details[0].staffName;
        detail.overridePercent = 5;
        detail.startDate = commissionModelsFromQuote[0].lines[0].details[0].startDate;
        detail.endDate = commissionModelsFromQuote[0].lines[0].details[0].endDate;
        detail.selectedStartDate = commissionModelsFromQuote[0].lines[0].details[0].selectedStartDate;
        detail.selectedEndDate = commissionModelsFromQuote[0].lines[0].details[0].selectedEndDate;
        detail.startDateIsSystem = true;
        detail.endDateIsSystem = true;

        detail.responsibilityPercent = 50;
        commissionModelsFromQuote[0].lines[0].details[0].responsibilityPercent = 50;

        commissionModelsFromQuote[0].lines[0].nextDetailKey ++;

        commissionModelsFromQuote[0].lines[0].details.add(detail);

        CPQ_CommissionManagementController.saveStaffDetailRecords(quoteId, 'SBQQ__Quote__c', JSON.serialize(commissionModelsFromQuote));

        List<ZVP_Staff_Sales_Detail__c> ssdAfterNewDetail = [
            SELECT Id, Name, ZVP_Commission_Type__c, ZVP_End_Date__c,
                ZVP_Override_Commission__c, ZVP_Percentage_Responsible__c, ZVP_Staff_Sales_Header__c,
                ZVP_Start_Date__c, ZVP_UserStaff__c, ZVP_Notes__c
            FROM ZVP_Staff_Sales_Detail__c
        ];

        System.debug('ssdAfterNewDetail: ' + ssdAfterNewDetail);

        System.assertEquals(ssdAfterNewDetail.size(), ssdBeforeChanges.size() + 1);

        List<CPQ_CommissionModel> commissionModelsFromQuote2 = CPQ_CommissionManagementController.getCommissionsModels(quoteId, 'SBQQ__Quote__c');

        // some records are created in this for some reason - we want to be sure no new records are created here
        removeUnsavedDetailRecords(commissionModelsFromQuote2);

        // remove first detail and mark for deletion
        commissionModelsFromQuote2[0].lines[0].detailIdsToDelete.add(commissionModelsFromQuote2[0].lines[0].details[0].staffSalesDetail.Id);
        commissionModelsFromQuote2[0].lines[0].details.remove(0);

        CPQ_CommissionManagementController.saveStaffDetailRecords(quoteId, 'SBQQ__Quote__c', JSON.serialize(commissionModelsFromQuote2));

        List<ZVP_Staff_Sales_Detail__c> ssdAfterDeleteNewDetail = [
            SELECT Id, Name, ZVP_Commission_Type__c, ZVP_End_Date__c,
                ZVP_Override_Commission__c, ZVP_Percentage_Responsible__c, ZVP_Staff_Sales_Header__c,
                ZVP_Start_Date__c, ZVP_UserStaff__c, ZVP_Notes__c
            FROM ZVP_Staff_Sales_Detail__c
        ];

        System.debug('ssdAfterDeleteNewDetail: ' + ssdAfterDeleteNewDetail);

        System.assertEquals(ssdBeforeChanges.size(), ssdAfterDeleteNewDetail.size());
    }

    @IsTest
    static void saveStaffDetailRecordsInsertWithNewSSHFromQuote() {
        // [ ] - test delete
        // [ ] - test update
        // [ ] - test skip update
        // [x] - test insert - with SSH creation
        Id quoteId = [SELECT Id FROM SBQQ__Quote__c].Id;

        List<CPQ_CommissionModel> commissionModelsFromQuote = CPQ_CommissionManagementController.getCommissionsModels(quoteId, 'SBQQ__Quote__c');

        delete [SELECT Id FROM ZVP_Staff_Sales_Header__c];

        for(CPQ_CommissionModel model : commissionModelsFromQuote) {
            for(CPQ_CommissionModel.CommissionModelLine line : model.lines) {
                line.staffSalesHeader = new ZVP_Staff_Sales_Header__c(ZVP_Short_Name__c = 'test');
                for(CPQ_CommissionModel.CommissionModelLineDetail detail : line.details) {
                    detail.staffSalesDetail = null;
                }
            }
        }

        CPQ_CommissionManagementController.saveStaffDetailRecords(quoteId, 'SBQQ__Quote__c', JSON.serialize(commissionModelsFromQuote));

        System.assertNotEquals(0, [SELECT Id FROM ZVP_Staff_Sales_Header__c].size());
        System.assertNotEquals(0, [SELECT Id FROM ZVP_Staff_Sales_Detail__c].size());
    }

    @IsTest
    static void saveStaffDetailRecordsInsertWithNewSSHFromContract() {
        // [ ] - test delete
        // [ ] - test update
        // [ ] - test skip update
        // [x] - test insert - with SSH creation
        Id contractId = [SELECT Id FROM Contract].Id;

        List<CPQ_CommissionModel> commissionModelsFromContract = CPQ_CommissionManagementController.getCommissionsModels(contractId, 'Contract');

        delete [SELECT Id FROM ZVP_Staff_Sales_Header__c];

        for(CPQ_CommissionModel model : commissionModelsFromContract) {
            for(CPQ_CommissionModel.CommissionModelLine line : model.lines) {
                line.staffSalesHeader = new ZVP_Staff_Sales_Header__c(ZVP_Short_Name__c = 'test');
                for(CPQ_CommissionModel.CommissionModelLineDetail detail : line.details) {
                    detail.staffSalesDetail = null;
                    detail.Notes = 'Test';
                }
            }
        }

        CPQ_CommissionManagementController.saveStaffDetailRecords(contractId, 'Contract', JSON.serialize(commissionModelsFromContract));

        System.assertNotEquals(0, [SELECT Id FROM ZVP_Staff_Sales_Header__c].size());
        System.assertNotEquals(0, [SELECT Id FROM ZVP_Staff_Sales_Detail__c].size());
    }

    @IsTest
    static void saveStaffDetailRecordsUpdateAndSkipUpdate() {
        // [ ] - test delete
        // [x] - test update
        // [x] - test skip update
        // [ ] - test insert
        Id quoteId = [SELECT Id FROM SBQQ__Quote__c].Id;
        List<ZVP_Staff_Sales_Detail__c> ssdBeforeChanges = [
            SELECT Id, Name, ZVP_Commission_Type__c, ZVP_End_Date__c, LastModifiedDate,
                ZVP_Override_Commission__c, ZVP_Percentage_Responsible__c, ZVP_Staff_Sales_Header__c,
                ZVP_Start_Date__c, ZVP_UserStaff__c, ZVP_Notes__c
            FROM ZVP_Staff_Sales_Detail__c
        ];
        List<CPQ_CommissionModel> commissionModelsFromQuote = CPQ_CommissionManagementController.getCommissionsModels(quoteId, 'SBQQ__Quote__c');
        CPQ_CommissionManagementController.saveStaffDetailRecords(quoteId, 'SBQQ__Quote__c', JSON.serialize(commissionModelsFromQuote));

        List<ZVP_Staff_Sales_Detail__c> ssdAfterSave = [
            SELECT Id, Name, ZVP_Commission_Type__c, ZVP_End_Date__c, LastModifiedDate,
                ZVP_Override_Commission__c, ZVP_Percentage_Responsible__c, ZVP_Staff_Sales_Header__c,
                ZVP_Start_Date__c, ZVP_UserStaff__c, ZVP_Notes__c
            FROM ZVP_Staff_Sales_Detail__c
        ];

        System.assert(ssdAfterSave.size() == ssdBeforeChanges.size());

        for(Integer i = 0; i < ssdBeforeChanges.size(); i++) {
            System.assertEquals(ssdBeforeChanges[i].LastModifiedDate, ssdAfterSave[i].LastModifiedDate);
        }

        for(CPQ_CommissionModel model : commissionModelsFromQuote) {
            for(CPQ_CommissionModel.CommissionModelLine line : model.lines) {
                for(CPQ_CommissionModel.CommissionModelLineDetail detail : line.details) {
                    detail.isDirty = true;
                }
            }
        }

        CPQ_CommissionManagementController.saveStaffDetailRecords(quoteId, 'SBQQ__Quote__c', JSON.serialize(commissionModelsFromQuote));

        List<ZVP_Staff_Sales_Detail__c> ssdAfterSaveWithUpdate = [
            SELECT Id, Name, ZVP_Commission_Type__c, ZVP_End_Date__c, LastModifiedDate,
                ZVP_Override_Commission__c, ZVP_Percentage_Responsible__c, ZVP_Staff_Sales_Header__c,
                ZVP_Start_Date__c, ZVP_UserStaff__c, ZVP_Notes__c
            FROM ZVP_Staff_Sales_Detail__c
        ];

        System.assert(ssdAfterSaveWithUpdate.size() == ssdBeforeChanges.size());

        for(Integer i = 0; i < ssdBeforeChanges.size(); i++) {
            System.assertNotEquals(ssdBeforeChanges[i].LastModifiedDate, ssdAfterSaveWithUpdate[i].LastModifiedDate);
        }
    }

}