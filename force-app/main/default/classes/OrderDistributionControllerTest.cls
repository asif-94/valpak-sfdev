@isTest
private class OrderDistributionControllerTest {
public static Account f1 = TestFactory.CreateFranchiseAccount('9999');
public static Account c1 = TestFactory.CreateFranchiseClientAccount(f1,'999901234' ,true);
/*
    static testMethod void myUnitTest1() {
    
        Order__c o1 = TestFactory.CreateOrder(c1,true);
        o1.ZVP_External_Order_ID__c = '9999000333';
        update o1;
    
        


        OrderDistributionController orddist = new OrderDistributionController();
         // Invoke the continuation by calling the action method
        Continuation conti = (Continuation) OrderDistributionController.getOrderDistribution(null);
        
        test.startTest(); 
        SingleRequestMock fakeResponse = new SingleRequestMock(200,
                                                'OK', 
            '[     {  "mailing_franchise_id": 3103, "mailing_franchise_name": "Maryland", "mailing_job_id": 656729, ' +
            '   "projected_mail_date": "2017-05-14T03:59:00Z", "nta": "AGC  ", "nta_name": "South Glen Burnie/Old Mill"  },' +
            '   {  "mailing_franchise_id": 3103, "mailing_franchise_name": "Maryland","mailing_job_id": 656729, ' +
            '   "projected_mail_date": "2017-05-14T03:59:00Z", "nta": "ALL  ",  "nta_name": "Pasadena" }]', null);
        Test.setMock(HttpCalloutMock.class, fakeResponse);

        HttpResponse response = new HttpResponse();
        response.setStatusCode(200);
        response.setBody('[     {  "mailing_franchise_id": 3103, "mailing_franchise_name": "Maryland", "mailing_job_id": 656729, ' +
        '   "projected_mail_date": "2017-05-14T03:59:00Z", "nta": "AGC  ", "nta_name": "South Glen Burnie/Old Mill"  },' +
        '   {  "mailing_franchise_id": 3103, "mailing_franchise_name": "Maryland","mailing_job_id": 656729, ' +
        '   "projected_mail_date": "2017-05-14T03:59:00Z", "nta": "ALL  ",  "nta_name": "Pasadena" }]');   
        Test.setContinuationResponse(orddist.requestLabel, response);

        // List<OrderDistributionController.OrderDist> lstOrderDist = OrderDistributionController.getOrderDistribution(o1.id);
        // object objtest = OrderDistributionController.getOrderDistribution(o1.id);
        Object result = Test.invokeContinuationMethod(orddist, conti);
        test.stopTest();
        
    
    }
    */
     // Case 1: Valid HttpRequest using a Continuation
    @IsTest private static void testOrderDistribution1() {
        String mockResponseBody = '[     {  "mailing_franchise_id": 3103, "mailing_franchise_name": "Maryland", "mailing_job_id": 656729, ' +
        '   "projected_mail_date": "2017-05-14T03:59:00Z", "nta": "AGC  ", "nta_name": "South Glen Burnie/Old Mill"  },' +
        '   {  "mailing_franchise_id": 3103, "mailing_franchise_name": "Maryland","mailing_job_id": 656729, ' +
        '   "projected_mail_date": "2017-05-14T03:59:00Z", "nta": "ALL  ",  "nta_name": "Pasadena" }]';

        
        Order__c o1 = TestFactory.CreateOrder(c1,true);
        o1.ZVP_External_Order_ID__c = '9999000333';
        update o1;
    
        Test.startTest();
        Continuation con = (Continuation) OrderDistributionController.getOrderDistribution(o1.id);

        // Verify that the continuation has the correct number of requests
        Map<String, HttpRequest> requests = con.getRequests();
        System.assertEquals(1, requests.size(), 'The number of requests associated to the Continuation is not correct');

        // Create a mock response
        HttpResponse response = new HttpResponse();
        response.setStatusCode(200);
        response.setBody(mockResponseBody);

        // Assign the mock response to the variable created for testing - for keeping the reference to the correct Continuation
        Test.setContinuationResponse(OrderDistributionController.continuationState, response);

        String result = (String) OrderDistributionController.continuationCallback(OrderDistributionController.continuationState);
        Test.stopTest();

       // System.assertEquals(mockResponseBody, result, 'Continuation failed: response body not valid');
    }


}