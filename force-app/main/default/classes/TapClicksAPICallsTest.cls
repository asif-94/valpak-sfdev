@IsTest
public class TapClicksAPICallsTest {
    // Test the creation of a client using the TapClicksAPICalls.createClient method
    @IsTest
    static void testCreateClient() {
        // Create a mock response for the HTTP callout
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        // Create a new Client object
        TapClicksAPICalls.Client newClient = new TapClicksAPICalls.Client();
        newClient.name = 'Test Client';
        newClient.email = 'testclient@example.com';
        newClient.phone = '123-456-7890';

        // Call the createClient method
        String response = TapClicksAPICalls.createClient(newClient);

        // Verify that the response is as expected
        System.assertEquals('{"id": 1, "name": "Test Client", "email": "testclient@example.com", "phone": "123-456-7890"}', response);

        // Verify that the TapClicksAPICalls class is instantiated
        TapClicksAPICalls tapClicks = new TapClicksAPICalls();
    }

    // Test the HTTP callout mock for a successful response
    public class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setBody('{"id": 1, "name": "Test Client", "email": "testclient@example.com", "phone": "123-456-7890"}');
            response.setStatusCode(201);
            return response;
        }
    }

    // Test the HTTP callout mock for a failure response
    public class MockHttpResponseGeneratorFail implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setBody('{"error": "Invalid API Key"}');
            response.setStatusCode(401);
            return response;
        }
    }
}