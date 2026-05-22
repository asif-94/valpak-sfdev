@isTest
private class bkjob_Batch_CallTrackingProcessTest {

    @TestSetup
    static void setup() {
        Test.startTest();

        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        Account clnt = TestFactory.CreateFranchiseProspectAccount(f1, true);
        clnt.zvp_external_Id__c = '999901234';
        update clnt;

        ZVP_List_Request__c dr1 = new ZVP_List_Request__c();
        dr1.ZVP_Account__c = clnt.id;
        dr1.ZVP_Preferred_Area_Code__c = 727;
        dr1.RecordTypeId = util.getRecordType('ZVP_Call_Tracking_Request');
        dr1.ZVP_List_Type__c = 'Local';
        insert dr1;

        Valpak__c vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
                    Datetime current_datetime = System.now();
                    vpConfig.Valpak_Server_URL__c = 'Test';
                    vpConfig.Web_Service_Password__c = 'Test';
                    vpConfig.Web_Service_Username__c = 'Test';
                    vpConfig.Convirza_Token__c = 'test1212@1233';
                    vpConfig.Convirza_Token_Expire_DT__c = current_datetime.addMinutes(58);
                    upsert vpConfig;

        Test.stopTest();

    }

    @IsTest
    static void testNewGrp() {
        Test.setMock(HttpCalloutMock.class, new ConvirzaAPICallsTest.MockHttpResponseGenerator());

        Test.startTest();
        Database.executeBatch(new bkjob_Batch_CallTrackingProcess(), 1);
        Test.stopTest();
    }
    @IsTest
    static void testNewCampaign() {
        Test.setMock(HttpCalloutMock.class, new ConvirzaAPICallsTest.MockHttpResponseGenerator());
        delete [Select id from ZVP_QO_INTERFACE__c];    // Delete Grp Record
        Account clnt = [select id, Name, ZVP_Convirza_Group_Id__c from Account where type != 'Franchise' Limit 1];
        clnt.ZVP_Convirza_Group_Id__c = 616161;
        update clnt;

        ZVP_List_Request__c dr2 = [Select Id, Name, ZVP_List_Request_Status__c from ZVP_List_Request__c limit 1];
        dr2.ZVP_List_Request_Status__c = 'Coordinator Approved';
        update dr2;

        Test.startTest();
        Database.executeBatch(new bkjob_Batch_CallTrackingProcess(), 1);
        Test.stopTest();
    }
    @IsTest
    static void testNewCTNum() {
        Test.setMock(HttpCalloutMock.class, new ConvirzaAPICallsTest.MockHttpResponseGenerator());
        delete [Select id from ZVP_QO_INTERFACE__c];    // Delete Grp Record
        Account clnt = [select id, Name, ZVP_Convirza_Group_Id__c from Account where type != 'Franchise' Limit 1];
        clnt.ZVP_Convirza_Group_Id__c = 616161;
        update clnt;

        ZVP_List_Request__c dr2 = [Select Id, Name,
            ZVP_List_Request_Status__c ,ZVP_Preferred_Area_Code__c, ZVP_Forwarding_Number__c
            from ZVP_List_Request__c limit 1];
        dr2.ZVP_Convirza_Campaign_Id__c = 12345;
        dr2.ZVP_Preferred_Area_Code__c = 727;
        dr2.ZVP_Call_Tracking_Line__c = '7277171234';
        dr2.ZVP_Forwarding_Number__c = '7277171111';
        dr2.ZVP_Convirza_Flow_Id__c = 1122345;
        dr2.ZVP_List_Request_Status__c = 'Coordinator Approved';
        update dr2;

        delete [Select id from ZVP_QO_INTERFACE__c where ZVP_Action_Type__c != 'CT Num'];
        Test.startTest();
        Database.executeBatch(new bkjob_Batch_CallTrackingProcess(), 1);
        Test.stopTest();
    }

    @IsTest
    static void testDeleteCT() {
        Test.setMock(HttpCalloutMock.class, new ConvirzaAPICallsTest.MockHttpResponseGenerator());
        delete [Select id from ZVP_QO_INTERFACE__c];    // Delete Grp Record
        Account clnt = [select id, Name, ZVP_Convirza_Group_Id__c from Account where type != 'Franchise' Limit 1];
        clnt.ZVP_Convirza_Group_Id__c = 616161;
        update clnt;

        ZVP_List_Request__c dr2 = [Select Id, Name,
            ZVP_List_Request_Status__c ,ZVP_Preferred_Area_Code__c, ZVP_Account__c, ZVP_Forwarding_Number__c
            from ZVP_List_Request__c limit 1]; 

            ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
            oq1.ZVP_Queue_Type__c = 'Call Tracking';
            oq1.ZVP_Action_Type__c = 'CT Delete';
            oq1.ZVP_Related_Record_Id__c = dr2.id;
            oq1.Status__c = 'NEW';
            oq1.ZVP_Data_Param_1__c  = dr2.ZVP_Account__c;
            insert oq1;

        Test.startTest();
        Database.executeBatch(new bkjob_Batch_CallTrackingProcess(), 1);
        Test.stopTest();
    }

    @IsTest
    static void testNewCampaignError() {
        Test.setMock(HttpCalloutMock.class, new ConvirzaAPICallsTest.MockHttpResponseGeneratorFail());
        delete [Select id from ZVP_QO_INTERFACE__c];    // Delete Grp Record
        Account clnt = [select id, Name, ZVP_Convirza_Group_Id__c from Account where type != 'Franchise' Limit 1];
        clnt.ZVP_Convirza_Group_Id__c = 616161;
        update clnt;

        ZVP_List_Request__c dr2 = [Select Id, Name, ZVP_List_Request_Status__c from ZVP_List_Request__c limit 1];
        dr2.ZVP_List_Request_Status__c = 'Coordinator Approved';
        update dr2;

        Test.startTest();
        Database.executeBatch(new bkjob_Batch_CallTrackingProcess(), 1);
        Test.stopTest();
    }

    @IsTest
    static void testNewCTNumError() {
        Test.setMock(HttpCalloutMock.class, new ConvirzaAPICallsTest.MockHttpResponseGeneratorFail());
        delete [Select id from ZVP_QO_INTERFACE__c];    // Delete Grp Record
        Account clnt = [select id, Name, ZVP_Convirza_Group_Id__c from Account where type != 'Franchise' Limit 1];
        clnt.ZVP_Convirza_Group_Id__c = 616161;
        update clnt;

        ZVP_List_Request__c dr2 = [Select Id, Name,
            ZVP_List_Request_Status__c ,ZVP_Preferred_Area_Code__c, ZVP_Forwarding_Number__c
            from ZVP_List_Request__c limit 1];
        dr2.ZVP_Convirza_Campaign_Id__c = 12345;
        dr2.ZVP_Preferred_Area_Code__c = 727;
        dr2.ZVP_Call_Tracking_Line__c = '7277171234';
        dr2.ZVP_Forwarding_Number__c = '7277171111';
        dr2.ZVP_Convirza_CT_Line_Id__c = 112233;
        dr2.ZVP_Convirza_Flow_Id__c = 1122345;
        dr2.ZVP_List_Request_Status__c = 'Coordinator Approved';
        update dr2;

        delete [Select id from ZVP_QO_INTERFACE__c where ZVP_Action_Type__c != 'CT Num'];
        Test.startTest();
        Database.executeBatch(new bkjob_Batch_CallTrackingProcess(), 1);
        Test.stopTest();
    }
    
}