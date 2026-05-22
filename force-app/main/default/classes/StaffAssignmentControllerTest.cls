@isTest
public class StaffAssignmentControllerTest {
 	
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        testData.createQuoteData();
     //   testData.markQuoteAccepted();
        
        //create toUserStaffId
        Account franchise = testData.franchiseAccount;
        ZVP_Account_Control__c acctControl = testData.accountControl;
        
        ZVP_UserStaff__c zVPUserStaff = new ZVP_UserStaff__c();
        zVPUserStaff.Name = '9999999';
        zVPUserStaff.ZVP_Account__c = franchise.Id;
        zVPUserStaff.ZVP_Account_Control__c = acctControl.Id;
        zVPUserStaff.ZVP_Active__c = true;
        zVPUserStaff.ZVP_Hire_Date__c = Date.newInstance(2018, 1, 1);
        zVPUserStaff.ZVP_Primary_ID__c = 'Y';
        zVPUserStaff.ZVP_Staff_Position__c = 'Sales Representative[S]';
        zVPUserStaff.ZVP_Staff_Type__c = 'Full Time[FT]';
        zVPUserStaff.ZVP_User__c = [SELECT Id, OwnerId FROM Account WHERE Id = :franchise.Id].OwnerId;

		insert zVPUserStaff;

        
        
        /*
        //temp
        List<ZVP_UserStaff__c> userstaffs = new List<ZVP_UserStaff__c>([SELECT Id, Name FROM ZVP_UserStaff__c]);
        for(ZVP_UserStaff__c us : userstaffs){
            system.debug('EMB userstaff name: ' + us.Name);
        }
        
        ZVP_UserStaff__c fromUserStaff = testData.zVPUserStaff;
        
        SBQQ__Quote__c q = testData.quote;
       // ZVP_UserStaff__c toUserStaff = CPQ_TestUtils.createZVPUserStaff(franchise, acctControl, true);
        system.debug('EMB fromUserStaff Id: ' + fromUserStaff.Id);
        system.debug('EMB quote Id: ' + q.Id);
        system.debug('EMB franchise Id: ' + franchise.Id);
        
        
        List<ZVP_Staff_Sales_Detail__c> staffSalesDetails = [SELECT Id, Name, 	ZVP_UserStaff__c from ZVP_Staff_Sales_Detail__c];
        for(ZVP_Staff_Sales_Detail__c ssd : staffSalesDetails){
            system.debug('EMB ssd id: ' + ssd.Id);
            system.debug('EMB ssd userstaff id: ' + ssd.ZVP_UserStaff__c);

        }
        //end temp
        */
        
    }
    
    
    @IsTest
    static void test_transferSsd() {
        //get SSDs
        Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];
        ZVP_Staff_Sales_Detail__c staffSalesDetails = [SELECT Id, Name, ZVP_UserStaff__c FROM ZVP_Staff_Sales_Detail__c LIMIT 1];
        List<Id> selRecords = new List<Id>();
        selRecords.add(staffSalesDetails.Id);
        Id fromUserStaffId = staffSalesDetails.ZVP_UserStaff__c;
        ZVP_UserStaff__c toUserStaff = [SELECT Id FROM ZVP_UserStaff__c WHERE Id <> :fromUserStaffId LIMIT 1];    

        staffAssignmentController.errorData errd = new staffAssignmentController.errorData();
        
        Test.startTest();
        //get
        List<staffAssignmentController.staffAssignData> lststfAssignData = new List<staffAssignmentController.staffAssignData>();
        lststfAssignData =  staffAssignmentController.getStaffAssignments(franchise.Id, fromUserStaffId);
        //update
        List<staffAssignmentController.errorData> failedUpdateList = New List<staffAssignmentController.errorData>();
        failedUpdateList = staffAssignmentController.updateStaffAssignments(selRecords, toUserStaff.Id, false );
        Test.stopTest();
        
        List<ZVP_Staff_Sales_Detail__c> staffSalesDetailsUpdated = [SELECT Id, Name, ZVP_UserStaff__c FROM ZVP_Staff_Sales_Detail__c WHERE ZVP_UserStaff__c = :toUserStaff.Id];
        system.assertEquals(1, staffSalesDetailsUpdated.size());
    }
    @IsTest
    static void test_updateFail() {
        //get SSDs
        Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];
        ZVP_Staff_Sales_Detail__c staffSalesDetails = [SELECT Id, Name, ZVP_UserStaff__c FROM ZVP_Staff_Sales_Detail__c LIMIT 1];
        staffSalesDetails.ZVP_Percentage_Responsible__c = 150;
        update staffSalesDetails;
        List<Id> selRecords = new List<Id>();
        selRecords.add(staffSalesDetails.Id);
        Id fromUserStaffId = staffSalesDetails.ZVP_UserStaff__c;
        ZVP_UserStaff__c toUserStaff = [SELECT Id FROM ZVP_UserStaff__c WHERE Id <> :fromUserStaffId LIMIT 1];    
 
        Test.startTest();
        StaffAssignmentController con = new StaffAssignmentController();

        //update
        List<staffAssignmentController.errorData> failedUpdateList = New List<staffAssignmentController.errorData>();
        staffAssignmentController.errorData ed = new staffAssignmentController.errorData();
        ed.message = 'test';
        ed.id = staffSalesDetails.Id;
        ed.title = 'Test';
        ed.fieldNames = new List<String>();
        failedUpdateList.add(ed);

        failedUpdateList = staffAssignmentController.updateStaffAssignments(selRecords, toUserStaff.Id, false );
        Test.stopTest();

    }
}