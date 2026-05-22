/**
 * Created by pmelech on 3/13/2019.
 */

@IsTest
private class StaffSalesDetailTriggerHandlerTest {

    @TestSetup
    static void setup() {
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        ZVP_UserStaff__c userStaff1 = TestFactory.CreateFranchiseUserStaff(f1,'0022',true);
        ZVP_UserStaff__c userStaff2 = TestFactory.CreateFranchiseUserStaff(f1,'0023',true);

        ZVP_Staff_Sales_Header__c header = new ZVP_Staff_Sales_Header__c();
        insert header;
    }

    @IsTest
    static void TestHistory() {
        List<ZVP_UserStaff__c> userStaffs = [SELECT Id FROM ZVP_UserStaff__c ORDER BY Name];
        ZVP_UserStaff__c userStaff1 = userStaffs[0];
        ZVP_UserStaff__c userStaff2 = userStaffs[1];
        ZVP_Staff_Sales_Header__c header = [SELECT Id FROM ZVP_Staff_Sales_Header__c LIMIT 1];

        Test.startTest();
        // insert detail record with initial values
        ZVP_Staff_Sales_Detail__c detail = new ZVP_Staff_Sales_Detail__c();
        detail.ZVP_Staff_Sales_Header__c = header.Id;
        detail.ZVP_UserStaff__c = userStaff1.Id;
        detail.ZVP_Start_Date__c = Date.today().addDays(-2);
        detail.ZVP_End_Date__c = Date.today().addDays(1);
        detail.ZVP_Percentage_Responsible__c = 100;
        detail.ZVP_Override_Commission__c = 0;
        detail.ZVP_Commission_Type__c = 'Sales Rep';

        insert detail;

        // update detail record with new values
        detail.ZVP_UserStaff__c = userStaff2.Id;
        detail.ZVP_Start_Date__c = Date.today().addDays(-1);
        detail.ZVP_End_Date__c = Date.today().addDays(2);
        detail.ZVP_Percentage_Responsible__c = 50;
        detail.ZVP_Override_Commission__c = 5;
        detail.ZVP_Commission_Type__c = 'Supplements';

        update detail;

        // delete detail record
        delete detail;

        Test.stopTest();

        // query all history records, order by creation date
        List<ZVP_Staff_Sales_Detail_History__c> histories = [   SELECT Id, CreatedById, CreatedDate, ZVP_New_Commission_Type__c,
                                                                ZVP_New_End_Date__c, ZVP_New_Override_Commission__c,
                                                                ZVP_New_Percentage_Responsible__c, ZVP_New_Start_Date__c, ZVP_New_UserStaff__c,
                                                                ZVP_Previous_Commission_Type__c, ZVP_Previous_End_Date__c,
                                                                ZVP_Previous_Override_Commission__c, ZVP_Previous_Percentage_Responsible__c,
                                                                ZVP_Previous_Start_Date__c, ZVP_Previous_UserStaff__c, ZVP_Staff_Sales_Header__c,
                                                                SystemModstamp, ZVP_Type__c
                                                                FROM ZVP_Staff_Sales_Detail_History__c
                                                                ORDER BY CreatedDate];

        // expect to find 1 for add, update and delete
        System.assert(histories.size() == 3, 'Expected 3, found: ' + histories.size());

        // assert 1st record values
        ZVP_Staff_Sales_Detail_History__c historyRecord1 = histories[0];
        System.assert(historyRecord1.ZVP_Type__c == 'Add');
        System.assert(historyRecord1.ZVP_New_UserStaff__c == userStaff1.Id);
        System.assert(historyRecord1.ZVP_New_Start_Date__c == Date.today().addDays(-2));
        System.assert(historyRecord1.ZVP_New_End_Date__c == Date.today().addDays(1));
        System.assert(historyRecord1.ZVP_New_Percentage_Responsible__c == 100);
        System.assert(historyRecord1.ZVP_New_Override_Commission__c == 0);
        System.assert(historyRecord1.ZVP_New_Commission_Type__c == 'Sales Rep');

        // assert 2nd record values
        ZVP_Staff_Sales_Detail_History__c historyRecord2 = histories[1];
        System.assert(historyRecord2.ZVP_Type__c == 'Update');
        System.assert(historyRecord2.ZVP_Previous_UserStaff__c == userStaff1.Id);
        System.assert(historyRecord2.ZVP_Previous_Start_Date__c == Date.today().addDays(-2));
        System.assert(historyRecord2.ZVP_Previous_End_Date__c == Date.today().addDays(1));
        System.assert(historyRecord2.ZVP_Previous_Percentage_Responsible__c == 100);
        System.assert(historyRecord2.ZVP_Previous_Override_Commission__c == 0);
        System.assert(historyRecord2.ZVP_Previous_Commission_Type__c == 'Sales Rep');
        System.assert(historyRecord2.ZVP_New_UserStaff__c == userStaff2.Id);
        System.assert(historyRecord2.ZVP_New_Start_Date__c == Date.today().addDays(-1));
        System.assert(historyRecord2.ZVP_New_End_Date__c == Date.today().addDays(2));
        System.assert(historyRecord2.ZVP_New_Percentage_Responsible__c == 50);
        System.assert(historyRecord2.ZVP_New_Override_Commission__c == 5);
        System.assert(historyRecord2.ZVP_New_Commission_Type__c == 'Supplements');

        // assert 3rd record values
        ZVP_Staff_Sales_Detail_History__c historyRecord3 = histories[2];
        System.assert(historyRecord3.ZVP_Type__c == 'Delete');
        System.assert(historyRecord3.ZVP_Previous_UserStaff__c == userStaff2.Id);
        System.assert(historyRecord3.ZVP_Previous_Start_Date__c == Date.today().addDays(-1));
        System.assert(historyRecord3.ZVP_Previous_End_Date__c == Date.today().addDays(2));
        System.assert(historyRecord3.ZVP_Previous_Percentage_Responsible__c == 50);
        System.assert(historyRecord3.ZVP_Previous_Override_Commission__c == 5);
        System.assert(historyRecord3.ZVP_Previous_Commission_Type__c == 'Supplements');
    }


}