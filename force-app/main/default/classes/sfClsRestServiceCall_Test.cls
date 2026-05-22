@isTest
private class sfClsRestServiceCall_Test {

    static testMethod void myUnitTest1() {
         SingleRequestMock fakeResponse = new SingleRequestMock(200,
                                                 'OK',
                                                 '[{"Key": "Value"}]',
                                                 null);
          
          
          
          List<sfClsRestServiceCall.RestServiceCallReq> lstReq = new List<sfClsRestServiceCall.RestServiceCallReq>();
          sfClsRestServiceCall.RestServiceCallReq req = new sfClsRestServiceCall.RestServiceCallReq();
          req.Method = 'POST';
          req.CallUrl = 'https://test.vptest.com/api/message/CallBlitzQueue?type=queue'  ;
          req.AuthorizationKey = '123445';
          req.JsonBody = '{ "franchiseId" : 3944,    "campaignId" : "701q0000000K5EFAA0",    "leadDateTime" : "2017-02-20 18:22:47Z" }'  ;
          lstReq.add(req);
                                   
         Test.startTest();
          Test.setMock(HttpCalloutMock.class, fakeResponse);
          sfClsRestServiceCall.CallOutRestService(lstReq);
          
         Test.stopTest();
        
    }
}