/**
 * Created by pmelech on 10/16/2019.
 */
@IsTest
public with sharing class Launch_ShowOptionsControllerTest {

    static testMethod void Test1(){
        Account f = TestFactory.CreateFranchiseAccount('0000');
        Account a = TestFactory.CreateFranchiseClientAccount(f, '123', true);

        Launch_ShowOptionsController.GetExistingLaunchCampaignsByRecordId(a.Id, 'Account');
    }

    static testMethod void Test2(){
        Account f = TestFactory.CreateFranchiseAccount('0000');
        Lead l = TestFactory.CreateFranchiseLead(f, true);

        Launch_ShowOptionsController.GetExistingLaunchCampaignsByRecordId(l.Id, 'Lead');
    }

    static testMethod void Test3(){
        Account f = TestFactory.CreateFranchiseAccount('0000');
        Lead l = TestFactory.CreateFranchiseLead(f, true);

        Launch_ShowOptionsController.GetExistingLaunchCampaignsByRecordId(l.Id, 'fake for test');
    }

    static testMethod void Test4(){
        SingleRequestMock fakeResponse = new SingleRequestMock(200, 'OK', Json.serialize(new Launch_ShowOptionsController.NewLaunchCampaignContract()), null);
        Account f = TestFactory.CreateFranchiseAccount('0000');
        Account a = TestFactory.CreateFranchiseClientAccount(f, '123', true);

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, fakeResponse);

        Launch_ShowOptionsController.CreateNewLaunchCampaign(a.Id, 'Account');

        Test.stopTest();
    }

    static testMethod void Test5(){
        SingleRequestMock fakeResponse = new SingleRequestMock(200, 'OK', Json.serialize(new Launch_ShowOptionsController.NewLaunchCampaignContract()), null);
        Account f = TestFactory.CreateFranchiseAccount('0000');
        Lead l = TestFactory.CreateFranchiseLead(f, true);

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, fakeResponse);

        Launch_ShowOptionsController.CreateNewLaunchCampaign(l.Id, 'Lead');

        Test.stopTest();
    }

    static testMethod void Test6(){
        SingleRequestMock fakeResponse = new SingleRequestMock(200, 'OK', Json.serialize(new Launch_ShowOptionsController.NewLaunchCampaignContract()), null);
        Account f = TestFactory.CreateFranchiseAccount('0000');
        Lead l = TestFactory.CreateFranchiseLead(f, true);

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, fakeResponse);

        Launch_ShowOptionsController.CreateNewLaunchCampaign(l.Id, 'fake for test');

        Test.stopTest();
    }

}