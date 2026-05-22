@isTest
public class Valpak_API_Service_Call_Wrapper_Test {
    
    static testMethod void Valpak_API_Service_Call_Wrapper_SuccessfulCall() {
        
        SingleRequestMock fakeResponse = new SingleRequestMock(200, 'OK', 'true', null);
        
        Test.startTest();
        	Test.setMock(HttpCalloutMock.class, fakeResponse);
        	HttpResponse target = Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/ent/sales/v1/clients/ping', '', null, 'test');        
        Test.stopTest();
        
        boolean result = (boolean)JSON.deserialize(target.getBody(), boolean.class);
        
        System.assert(result);
    }
    
    static testMethod void Valpak_API_Service_Call_Wrapper_FailedCall() {
        
        SingleRequestMock fakeResponse = new SingleRequestMock(401, 'UNAUTHORIZED', 'An error ocurred', null);
        
        Test.startTest();
        	Test.setMock(HttpCalloutMock.class, fakeResponse);
        	boolean exceptionThrown = false;
            try{
                HttpResponse target = Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/ent/sales/v1/clients/ping', '', null, 'test');    
            }catch(exception e){
                exceptionThrown = true;
            }        	    
        Test.stopTest();
        
        System.assert(exceptionThrown);
    }
}