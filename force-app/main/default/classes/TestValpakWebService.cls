/**
 * @description This is a test class for testing the Valpak webservice calls.
 *
 * @author  drbixler@gmail.com
 */
@isTest(seealldata=true)
private class TestValpakWebService {
    /**
     * @description Test that passing a null for the Salesforce ID value forces
     * an error to be returned.
     */
/*   
    static testMethod void testCreateOrUpdateAccountFailure () {
        //
        // Setup the Valpak webservice port:
        //  Endpoint URL, Username, and Password
        //
        valpakComWebserviceAccount.SalesForceWSPort port = new valpakComWebserviceAccount.SalesForceWSPort ();
        port.endpoint_x = 'http://vpdev.valpak.com/OrganizationWS/sfws';
        port.clientCertName_x = 'vpo';
        port.clientCertPasswd_x = 'vpo123';
        
        //
        // Setup the request.  We're testing failure, so the only field we need to
        // supply is the Salesforce account ID and set it to null.  This will force
        // an error to be returned to us.
        //
        valpakComWebserviceAccount.salesForceVO request = new valpakComWebserviceAccount.salesForceVO ();
        request.salesForceAccountId = null;
        
        //
        // Call the webservice and verify the response.  (Can't call webservices in
        // test methods).
        //
        // valpakComWebserviceAccount.salesForceVO response = port.createOrUpdateClient(request);
        
    }
*/  
}