public with sharing class TapClicksAPICalls {
  
    private static final String TAPCLICKS_API_URL = 'https://api.tapclicks.com/v2/clients';
    private static final String API_KEY = 'YOUR_API_KEY'; // Replace with your actual API key

    public TapClicksAPICalls() {

    }
    

    public static String createClient(Client newClient) {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint(TAPCLICKS_API_URL);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setHeader('Authorization', 'Bearer ' + API_KEY);

        String requestBody = JSON.serialize(newClient);
        request.setBody(requestBody);

        try {
            HttpResponse response = http.send(request);
            if (response.getStatusCode() == 201) {
                // Client created successfully
                return response.getBody();
            } else {
                // Handle errors
                System.debug('Error: ' + response.getStatusCode() + ' - ' + response.getBody());
                return null;
            }
        } catch (Exception e) {
            System.debug('Exception: ' + e.getMessage());
            return null;
        }
    }

    public class Client {
        public String name;
        public String address;
        public String city;
        public String state;
        public String zip;
        public String country;
        public String phone;
        public String email;
        // Add other fields as necessary
    }
}