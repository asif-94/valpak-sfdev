@isTest
public with sharing class ClientSupportControllerTest {
    @TestSetup
    static void setup() {
        //create contact record
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        
        Test.stopTest();

    }
    
    @IsTest
    static void testParam() {
        Contact con = [SELECT Id FROM Contact LIMIT 1];

        Test.StartTest(); 

			ApexPages.currentPage().getParameters().put('sfId', String.valueOf(con.Id));
			ClientSupportController  control = new ClientSupportController();

		Test.StopTest();



    }

}