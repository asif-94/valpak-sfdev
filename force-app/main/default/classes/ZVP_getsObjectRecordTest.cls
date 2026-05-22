/**
 * Created by akantipu on 2/2/2020.
 */

@IsTest
private class ZVP_getsObjectRecordTest {

    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        Account f = TestFactory.CreateFranchiseAccount('9999');
        Test.stopTest();
    }

    @IsTest
    static void testBehavior(){
        Test.startTest();

        Account fran = [select Id from Account limit 1];


        List<ZVP_getsObjectRecord.Requests> lstReq = new List<ZVP_getsObjectRecord.Requests>();
        List<ZVP_getsObjectRecord.Results> lstResults = new List<ZVP_getsObjectRecord.Results>();
        ZVP_getsObjectRecord.Requests req = new ZVP_getsObjectRecord.Requests();
        req.inputId = fran.id;
        req.inputFieldNames = 'Name,ZVP_External_ID__c ';
        lstReq.add(req);



        lstResults = ZVP_getsObjectRecord.execute(lstReq);

        system.debug('lstResults:' + lstResults);

        Test.stopTest();
    }

}