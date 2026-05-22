@isTest
public class CompCalcStatusControllerTest {
    @TestSetup 
    static void setup() {
        Test.startTest();
		CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        ZVP_UserStaff__c userStaff = testData.zVPUserStaff;
        
        ZVP_Compensation_Calculations__c cc = new ZVP_Compensation_Calculations__c();
        cc.ZVP_User_Staff__c = userStaff.Id;
        cc.ZVP_Compensation_Status__c = 'Eligible for Approval';
        cc.ZVP_Calculated_Compensation_Amount__c = 100.00;
        cc.ZVP_Compensation_Date__c = system.today();
        //cc.RecordTypeId = '';
        insert cc;

        Test.stopTest();
    }

    @isTest
    static void test_getFranchise() {
        list<CompCalcStatusController.Franchise> frans = new list<CompCalcStatusController.Franchise>();
        frans = CompCalcStatusController.getFranchiseOptions();
        system.Assert(frans.size() > 0);
        
    }
    
    @isTest
    static void test_getUserStaffString1() {
        string franString;
        List<String> franchises = new list<string>();
        List<String> UserNames = new list<string>();
        franString = CompCalcStatusController.getUserStaffIdString(franchises, UserNames);
        system.Assert(franString <> '');    
    }
    
    @isTest
    static void test_getFranchiseString() {
        string franString;
        List<String> franchises = new list<string>();
        Account a = [select id, ZVP_Franchise_Display_Name__c from account where type = 'Franchise' limit 1];
        franchises.add(a.ZVP_Franchise_Display_Name__c);
        franString = CompCalcStatusController.getAccountNumberString(franchises);
        system.Assert(franString <> '');    
    }
    
    
    
    @isTest
    static void test_getPositions() {
        list<sObject> pos = new list<sObject>();
        pos = CompCalcStatusController.getPositionOptions();
        system.Assert(pos.size() > 0);
        
    }
    
    @isTest
    static void test_getUsers() {
        list<CompCalcStatusController.Users> uList = new list<CompCalcStatusController.Users>();
        uList = CompCalcStatusController.getUserOptions();
        system.Assert(uList.size() > 0); 
    }    
    
    @isTest
    static void test_getRegions() {
        list<CompCalcStatusController.Region> uList = new list<CompCalcStatusController.Region>();
        uList = CompCalcStatusController.getRegionOptions();
        system.Assert(uList.size() > 0); 
    }   

    @IsTest
    static void test_advanceCompCalcStatus() {
        Test.startTest();
        List <ZVP_Compensation_Calculations__c> compCalcs = new List<ZVP_Compensation_Calculations__c>();
        List<string> ids = new List<string>();
        
        list<string> franList = new list<string>();
        list<string> positionList = new list<string>();
        list<string> userList = new list<string>();
        compCalcs = CompCalcStatusController.getCompCalcsFilter(null, franList, positionList, userList, 'All', 'Eligible for Approval', null);
        
        for(ZVP_Compensation_Calculations__c c : compCalcs){
            ids.add(c.Name);
        }
        
        CompCalcStatusController.updateCompCalcs(ids, 'Advance', null);
		compCalcs.clear();
        compCalcs = CompCalcStatusController.getCompCalcsFilter(null, franList, positionList, userList, 'All', 'Ready for Submission', null);
        system.assertEquals(1, compCalcs.size());
        Test.stopTest();
    }
    
    @IsTest
    static void test_rejectCompCalcStatus() {
        Test.startTest();
        List <ZVP_Compensation_Calculations__c> compCalcs = new List<ZVP_Compensation_Calculations__c>();
        List<string> ids = new List<string>();
        
        list<string> franList = new list<string>();
        list<string> positionList = new list<string>();
        list<string> userList = new list<string>();
        compCalcs = CompCalcStatusController.getCompCalcsFilter(null, franList, positionList, userList, 'All', 'Eligible for Approval', null);
        
        for(ZVP_Compensation_Calculations__c c : compCalcs){
            ids.add(c.Name);
        }
        
        CompCalcStatusController.updateCompCalcs(ids, 'Reject', 'Other');
		compCalcs.clear();
        compCalcs = CompCalcStatusController.getCompCalcsFilter(null, franList, positionList, userList, 'All', 'Rejected', null);
        system.assertEquals(1, compCalcs.size());
        Test.stopTest();
    }
    @IsTest
    static void test_manualCompLoad() {
        Test.startTest();
        List<List<String>> compData = new List<List<String>>();

        ZVP_UserStaff__c usf = [Select id, Name from ZVP_UserStaff__c Limit 1];

        compData.add(('STAFF_NUM,COMP_AMT,COMP_DATE,COMP_TYPE,COMP_NOTES').split(','));
        compData.add((usf.Name + ',100,12/31/2099,Bonus,Test Manual Load').split(','));
        Integer recordsSuccess = CompCalcStatusController.uploadmanualCompData(compData);

        Test.stopTest();
    }
    
        @IsTest
    static void test_exportCompCalcs() {
        Test.startTest();
        List <ZVP_Compensation_Calculations__c> compCalcs = new List<ZVP_Compensation_Calculations__c>();
        List<string> ids = new List<string>();
        Id batchId;
        
        list<string> franList = new list<string>();
        list<string> positionList = new list<string>();
        list<string> userList = new list<string>();
        compCalcs = CompCalcStatusController.getCompCalcsFilter(null, franList, positionList, userList, 'All', 'Eligible for Approval', null);
        
        for(ZVP_Compensation_Calculations__c c : compCalcs){
            ids.add(c.Name);
        }
        
        CompCalcStatusController.updateCompCalcs(ids, 'Advance', null);
        CompCalcStatusController.updateCompCalcs(ids, 'Advance', null);
        
        batchId = CompCalcStatusController.exportSubmittedCalcs();
        List<AsyncApexJob> jobDetails = new list<AsyncApexJob>();
        jobDetails = CompCalcStatusController.getJobDetails(batchId);
        Test.stopTest();
    }
    
}