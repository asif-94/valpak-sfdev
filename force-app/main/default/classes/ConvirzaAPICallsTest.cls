@IsTest
public class ConvirzaAPICallsTest {
    @TestSetup
    static void setup() {
        Test.startTest();
        Valpak__c vpConfig = new Valpak__c();

        vpConfig.Convirza_Token__c = 'mockAccessToken123';
        vpConfig.Convirza_Base_URL__c = 'https://apicfa.convirza.com';
        vpConfig.Valpak_Server_URL__c = 'Test';
        vpConfig.Web_Service_Password__c = 'Test';
        vpConfig.Web_Service_Username__c = 'Test';
        vpConfig.Convirza_Token_Expire_DT__c = system.Now().addMinutes(58);
        upsert vpConfig;
        Test.stopTest();
    }

    // Test mock for successful token response
    public class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            
            if (req.getEndpoint().contains('/oauth/token')) {
                res.setBody('{"access_token":"mockAccessToken123","token_type":"bearer"}');
                res.setStatusCode(200);
            } else if (req.getEndpoint().contains('/v2/call/list')) {
                res.setBody('{"result":"success","data":[{"call_id":"123"}]}');
                res.setStatusCode(200);
            } else if (req.getEndpoint().contains('/v2/number/search?match')) {
                res.setBody('{"result":"success","data":[{"number_id":"12345","number":"7271234567","source":1}]}');
                res.setStatusCode(200);
            } else if (req.getEndpoint().contains('/v2/number/search')) {
                res.setBody('{"result":"success","data":[{"number_id":"12345","number":"7271234567","source":1}]}');
                res.setStatusCode(200);
            } else if (req.getEndpoint().contains('/v2/callflow?id=')) {
                res.setBody('{    "result": "success",    "err": null}' );
                res.setStatusCode(200);

            } else if (req.getEndpoint().contains('/v2/callflow')) {
                res.setBody('{"result": "success", "err": null,"data": [{"result": "success","data": 112233, "entry_count": 1}]}' );
                res.setStatusCode(200);

            } else if (req.getEndpoint().contains('/v2/campaign')) {
                res.setBody('[ {"result": "success", "data": 621566,  "entry_count": 1}]');
                res.setStatusCode(200);
            } else if (req.getEndpoint().contains('/v2/group')) {
                res.setBody('{"result": "success","err": null,"data": [' + 
                        '{ "result": "success", "data": 616161,  "entry_count": 1 } ]}');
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
            if (req.getEndpoint().contains('/v2/callflow')) {
                res.setBody('{"result": "error", "err": "This is Call Flow Error","data": null}' );
            }
            else  if (req.getEndpoint().contains('/v2/number/search')) {
                res.setBody('{"result":"error","err": "This is Call Flow Error","data":null}');
            }
            else {
                    res.setBody('[ {"result": "error", "data": "This is Error from Convirza",  "entry_count": 1}]');
            }
            
            return res;
        }
    }
    
    @IsTest
    static void testGetAccessToken_Success() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Valpak__c vpConfig = Valpak__c.getOrgDefaults();

        vpConfig.Convirza_Token__c = 'mockAccessToken123';
        vpConfig.Convirza_Base_URL__c = 'https://apicfa.convirza.com';
        vpConfig.Valpak_Server_URL__c = 'Test';
        vpConfig.Web_Service_Password__c = 'Test';
        vpConfig.Web_Service_Username__c = 'Test';
        vpConfig.Convirza_Token_Expire_DT__c = system.Now().addMinutes(-300);
        update vpConfig;


        Test.startTest();
        String accessToken = ConvirzaAPICalls.getAccessToken();
        Test.stopTest();
        
        System.assertEquals('mockAccessToken123', accessToken, 'Access token should match mock response');
    }
    
    @IsTest
    static void testGetAccessToken_Failure() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGeneratorFail());
        
        Test.startTest();
        String accessToken = ConvirzaAPICalls.getAccessToken();
        Test.stopTest();
        
        //System.assertEquals(null, accessToken, 'Access token should be null on failure');
    }
    /*
    @IsTest
    static void testGetCallList() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        ConvirzaAPICalls.getCallList();
        Test.stopTest();
        
        // Since the method doesn't return anything, we're just verifying it runs without throwing exceptions
    }
    */
    @IsTest
    static void testGetNumbersSearch() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        ConvirzaAPICalls.getNumbersSearch('727', null, null);
        Test.stopTest();
        
        // Since the method doesn't return anything, we're just verifying it runs without throwing exceptions
    }
    
    @IsTest
    static void testCampaignUpsert() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        String result = ConvirzaAPICalls.UpsertCampaign(
            12345, 
            'Test Campaign', 
            'EXT123', 
            'Active', 
            Datetime.now(), 
            Datetime.now().addDays(30),
            603544,
            '7274003555'
        );
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Campaign upsert should return a response');
    }
    /*
    @IsTest
    static void testGetCampaignCallFlow() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        ConvirzaAPICalls.CampaignResponse response = ConvirzaAPICalls.getCampaignCallFlow(12345, null);
        Test.stopTest();
        
        //System.assertNotEquals(null, response, 'Campaign call flow response should not be null');
        ConvirzaAPICalls.CampaignResponse  campflow = new ConvirzaAPICalls.CampaignResponse();
        campflow.result = 'success';
        campflow.data = new List<ConvirzaAPICalls.CampData>();
        ConvirzaAPICalls.CampData cd = new ConvirzaAPICalls.CampData();
        cd.campaign_name = 'Test111';
        cd.campaign_id = 12345;
        cd.campaign_ext_id = 'Test123';
        cd.campaign_status = 'active';

        cd.campaign_routes = new List<ConvirzaAPICalls.CampaignRoute>();
        ConvirzaAPICalls.CampaignRoute cr = new ConvirzaAPICalls.CampaignRoute();
        cr.call_flow_id = 1234;
        cr.call_flow_name = 'Test Flow';
        cr.call_flow_status = 'active';
        cd.campaign_routes.add(cr);

        campflow.data.add(cd);

        //campflow.data = new     ConvirzaAPICalls.CampData();
        //campflow.data.campaign_routes = new List<ConvirzaAPICalls.CampaignRoute>();

       // System.assertEquals('success', response.result, 'Response result should be success');
    }
    
    // Test inner classes serialization/deserialization
    @IsTest
    static void testInnerClasses() {
        ConvirzaAPICalls.Campaign campaign = new ConvirzaAPICalls.Campaign();
        campaign.campaign_id = 12345;
        campaign.campaign_name = 'Test Campaign';
        campaign.campaign_users = new List<Integer>{55334};
        
        String serializedCampaign = JSON.serialize(campaign);
        ConvirzaAPICalls.Campaign deserializedCampaign = 
            (ConvirzaAPICalls.Campaign)JSON.deserialize(serializedCampaign, ConvirzaAPICalls.Campaign.class);
        
        System.assertEquals(campaign.campaign_id, deserializedCampaign.campaign_id, 
                           'Campaign serialization/deserialization should work correctly');
    }
*/
    @IsTest
    static void testGroupUpsert() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        String result = ConvirzaAPICalls.upsertGroup(
            null, 
            'Test Account (999900123)', 
            '999900123'
        );
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Group upsert should return a response');
    }
    @IsTest
    static void testCallFlowUpsert() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        String result =  ConvirzaAPICalls.upsertCallFlow(1763012, 'Test Flow Name',
                    102936, '8883146410', '7274003555',
                    603305, 621262, true, system.now(), null) ;

        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Callflow upsert should return a response');
    }
    @IsTest
    static void testdeleteCallFlow() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        String result =  ConvirzaAPICalls.deleteCallFlow(1763012) ;

        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Callflow delete should return a response');
    } 


}