@isTest 
public class Test_ClientAccountInfoController {
Public Static Account f1 = TestFactory.CreateFranchiseAccount('9999');
Public Static Account c1 = TestFactory.CreateFranchiseProspectAccount(f1,true);

public static testMethod void TestProspectInfo() {

    Test.startTest();

        //Account c1 = TestFactory.CreateFranchiseProspectAccount(f1,true);
        update c1;

        Test.setCurrentPage(Page.ClientAccountInfo); 
        ApexPages.currentPage().getParameters().put('Id', c1.Id); 

        ClientAccountInfoController ext = new ClientAccountInfoController(new ApexPages.StandardController(c1)); 
        PageReference pageRef = ext.initialize(); 

    Test.stopTest();
}

public static testMethod void TestClientwoExtNo() {

    Test.startTest();

        //Account c1 = TestFactory.CreateFranchiseProspectAccount(f1,true);
        c1.type = 'Client';
        update c1;

     
        Test.setCurrentPage(Page.ClientAccountInfo); 
        ApexPages.currentPage().getParameters().put('Id', c1.Id); 

        ClientAccountInfoController ext = new ClientAccountInfoController(new ApexPages.StandardController(c1)); 
        PageReference pageRef = ext.initialize(); 

    Test.stopTest();
}


public static testMethod void TestClientWithExtNo() {

    Test.startTest();

        //Account c1 = TestFactory.CreateFranchiseProspectAccount(f1,true);
        c1.zvp_external_id__c = '999901234';
        c1.type = 'Client';
        update c1;

        // Set Mock Http Results
    StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
    mock.setStaticResource('ClientAccountInfo_Results');
    mock.setStatusCode(200);
    mock.setStatus('OK');
    mock.setHeader('Content-Type', 'application/json'); 
    Test.setMock(HttpCalloutMock.class, mock);


        Test.setCurrentPage(Page.ClientAccountInfo); 
        ApexPages.currentPage().getParameters().put('Id', c1.Id); 

        ClientAccountInfoController ext = new ClientAccountInfoController(new ApexPages.StandardController(c1)); 
        ext.accountId = c1.id;
        PageReference pageRef = ext.initialize(); 

    Test.stopTest();
}

 
@isTest static void  TestClientWithExtNo2() {

 
    Test.startTest();

//      Account c1 = TestFactory.CreateFranchiseProspectAccount(f1,false);
//      insert c1;
        Account c2 = new Account();
        c2.Name = 'Test Ext 2Prospect Account' ;
        c2.ZVP_Franchise__c = f1.id;
        c2.type = 'Prospect';
        c2.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
        c2.phone = '8008887777';
        c2.ZVP_Email__c = 'atest@yaya.com';
        c2.BillingStreet = '1234 Main St';
        c2.BillingCity = 'Largo';
        c2.BillingState = 'FL';
        c2.BillingPostalCode = '33773';
        c2.BillingCountry = 'US';
        c2.zvp_external_id__c = '999901234';
        c2.type = 'Client';
        insert   c2;
  

        SingleRequestMock fakeResponse = new SingleRequestMock(200,
                                                 'OK', 
           '[ { "InvoiceNo": 78205, "JobDateId": 659109, "DueDate": "2015-08-10T04:00:00Z",  "InvoiceTotal": 89, "InvoiceBalance": 89 }, ' +
            ' { "InvoiceNo": 90070, "JobDateId": 659124, "DueDate": "2016-11-08T05:00:00Z",  "InvoiceTotal": 89, "InvoiceBalance": 178 }]', null);
        Test.setMock(HttpCalloutMock.class, fakeResponse);


 

        Test.setCurrentPage(Page.ClientAccountInfo); 
        ApexPages.currentPage().getParameters().put('Id', c2.Id); 

        ClientAccountInfoController ext = new ClientAccountInfoController(new ApexPages.StandardController(c2)); 
        ext.accountId = c2.id;
        PageReference pageRef = ext.initialize(); 

        HttpResponse resp = new HttpResponse();
            resp.setStatusCode(200);
            resp.setStatus('OK');
            resp.setBody('[ { "InvoiceNo": 78205, "JobDateId": 659109, "DueDate": "2015-08-10T04:00:00Z",  "InvoiceTotal": 89, "InvoiceBalance": 89 }, ' +
            ' { "InvoiceNo": 90070, "JobDateId": 659124, "DueDate": "2016-11-08T05:00:00Z",  "InvoiceTotal": 89, "InvoiceBalance": 178 }]');
        ext.Process_json_Data(resp);

        pageRef = ext.showMessageDialog();
        pageRef = ext.dismissMessageDialog();
        pageRef = ext.close();
/*
        HttpResponse resp2 = new HttpResponse();
            resp.setStatusCode(500);
            resp.setStatus('Error');
            resp.setBody('{"franchiseId":9999,"ClientAccountSummaries":' + 
           ' [{"ClientId":1234,"TotalBalance":220.00,"ErrorMessage":"Invalid ID" }]}');
        ext.Process_json_Data(resp2);

        HttpResponse resp3 = new HttpResponse();
            resp.setStatusCode(200);
            resp.setStatus('OK');
            resp.setBody('{"franchiseId":9999,"ClientAccountSummaries":' + 
           ' [{"ClientId":1111,"TotalBalance":0.00,"ErrorMessage":"Invalid ID" }]}');
        ext.Process_json_Data(resp3);
*/
    Test.stopTest();
}


 }