@isTest
public class bkjob_Batch_Advisor_IntegrationTest {
    @TestSetup
    static void setup() {
        Test.startTest();
        Valpak__c vpConfig = new Valpak__c();

        vpConfig.Advisor_Token__c = 'mockAccessToken123';
        vpConfig.Advisor_Base_URL__c = 'https://api.tapclicks.com';
        vpConfig.Advisor_ClientId__c = 'TestClientId';
        vpConfig.Advisor_ClientSecret__c = 'TestSecreat';
        vpConfig.Valpak_Server_URL__c = 'Test';
        vpConfig.Web_Service_Password__c = 'Test';
        vpConfig.Web_Service_Username__c = 'Test';
        vpConfig.Advisor_token_expdt__c = system.Now().addMinutes(58);
        upsert vpConfig;

            // Create Franchise and Set Advisor Ids 
        TestFactory.CreateFranchiseAccount('9999');
        Account fran = [select id, Name, ZVP_Advisor_Client_Group_Id__c, ZVP_Advisor_Business_Unit_Id__c
         from Account where type = 'Franchise' Limit 1];
         fran.ZVP_Advisor_Client_Group_Id__c = 101;
         fran.ZVP_Advisor_Business_Unit_Id__c = 222;
         update fran;
        // Create Client and Set Ext Id
        Account clnt = TestFactory.CreateFranchiseProspectAccount(fran, false);
        clnt.ZVP_Valpak_Org_ID__c = 1234;
        insert clnt;

        clnt.Type = 'Client';
        clnt.ZVP_External_ID__c = '999912345';
        update clnt;    

        Test.stopTest();
    }

    @IsTest
    static void testGetAccessToken_Success() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGeneratorAdvisor());
        
        Valpak__c vpConfig = Valpak__c.getOrgDefaults();

        vpConfig.Advisor_Token__c = 'mockAccessToken123';
        vpConfig.Advisor_Base_URL__c = 'https://api.tapclicks.com';
        vpConfig.Advisor_ClientId__c = 'TestClientId';
        vpConfig.Advisor_ClientSecret__c = 'TestSecreat';
        vpConfig.Valpak_Server_URL__c = 'Test';
        vpConfig.Web_Service_Password__c = 'Test';
        vpConfig.Web_Service_Username__c = 'Test';
        vpConfig.Advisor_token_expdt__c = system.Now().addMinutes(-300);
        update vpConfig;


        Test.startTest();
        String accessToken = bkjob_Batch_Advisor_Integration.getAccessToken();
        Test.stopTest();
        
        System.assertEquals('mockAccessToken123', accessToken, 'Access token should match mock response');
    }
    
    @IsTest
    static void testClientCreate() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGeneratorAdvisor());

       Account clnt = [select id, Name, type, ZVP_External_ID__c ,
                    BillingStreet, BillingCity, BillingState, BillingPostalCode, BillingCountry
        from Account where type = 'Client' and ZVP_External_ID__c != null limit 1];

       Contact c = TestFactory.CreateFranchiseContact(clnt, true);
       clnt.blng__BillToContact__c = c.id;
       update clnt;

        Test.startTest();
  /*
        ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
        oq1.ZVP_Queue_Type__c = 'Advisor';
        oq1.ZVP_Action_Type__c = 'Client';
        oq1.Status__c = 'NEW';
        oq1.ZVP_Related_Record_Id__c = clnt.id;
        insert oq1;

*/
        database.executeBatch(new bkjob_Batch_Advisor_Integration(), 1);

        Test.stopTest();
    }
    @IsTest
    static void testgetClientData() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGeneratorAdvisor());

       Account clnt = [select id, Name, type, ZVP_External_ID__c, ZVP_Advisor_Client_Id__c
                 from Account where type = 'Client' and ZVP_External_ID__c != null limit 1];
        clnt.ZVP_Advisor_Client_Id__c = 1234;
        update clnt;

        Test.startTest();
        /*
        ZVP_QO_INTERFACE__c oq1 = new ZVP_QO_INTERFACE__c();
        oq1.ZVP_Queue_Type__c = 'Advisor';
        oq1.ZVP_Action_Type__c = 'Client';
        oq1.Status__c = 'NEW';
        oq1.ZVP_Related_Record_Id__c = clnt.id;
        insert oq1;
        */
        //Map<String, Object> det = bkjob_Batch_Advisor_Integration.getClientDetails(1234);
        database.executeBatch(new bkjob_Batch_Advisor_Integration(), 1);
        Test.stopTest();
    }

     // Test mock for successful token response
     public class MockHttpResponseGeneratorAdvisor implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            
            res.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            if (req.getEndpoint().contains('/oauth/accesstoken')) {
                res.setBody('{"access_token":"mockAccessToken123","expires_in":"3599"}');
                res.setStatusCode(200);
            } else if (req.getEndpoint().contains('/v2/clients')) {
                res.setBody('{"data": {"id": "133536", "company_name": "New Company Name", "crm_id": "0100010786"}, "error": false, "status": 200}');
                res.setStatusCode(200);
            } 
            
            return res;
        }
    }
    
    // Test mock for failed responses
    public class MockHttpResponseGeneratorFail implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(400);
            res.setBody('{"error":"bad_request"}');
            return res;
        }
    }

}