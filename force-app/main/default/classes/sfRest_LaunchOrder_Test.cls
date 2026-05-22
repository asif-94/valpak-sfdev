@isTest
public  class sfRest_LaunchOrder_Test {

    @TestSetup
    static void setup() {

        test.startTest();
        test.stopTest();

    }

    static testMethod void  Test_AccountLaunchOrderFinalize() {
    test.startTest();

        Account f = TestFactory.CreateFranchiseAccount('9999');
        Account a2 = TestFactory.CreateFranchiseProspectAccount(f,true);

        Task t = New Task(Subject = 'Launch Order', Whatid = a2.id, Type = 'Other');
        insert t;

        ZVP_Launch_Campaign__c exo = new ZVP_Launch_Campaign__c();
        exo.ZVP_LaunchId__c = '12345678';
        exo.ZVP_Account__c = a2.id;
        exo.ZVP_Franchise__c =  f.id;
        exo.ZVP_Process_Status__c = 'Pending';
        exo.ZVP_TaskId__c = t.id;

        insert exo;

        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('mock_LaunchOrder_Test1');
        mock.setStatusCode(200);
        mock.setStatus('OK');

        mock.setHeader('Content-Type', 'application/json');

        Test.setMock(HttpCalloutMock.class, mock);

        sfRest_LaunchOrder.finalized('12345678');
    test.stopTest();
    }

    static testMethod void  Test_AccountLaunchOrderProcess() {
    test.startTest();

        Account intmktFran = TestFactory.CreateFranchiseAccount('9990'); // Intmkt Fran
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        List<Product2> lstProd = testData.createProductsAsBundle2(  );
        system.debug('Products:' + lstProd);

        CPQ_TestUtils.createCCG(testData.productsAsBundle[1]);  // CP44
        testData.opportunity.StageName = 'Closed Lost';
        testData.opportunity.ZVP_Reason__c = 'Unknown';
        update testData.opportunity;

        system.debug('Std Price Book' + Test.getStandardPricebookId());
        //testData.franchiseAccount.ZVP_Quote_Price_Book__c = testData.pbe[0].Pricebook2Id;
        //update testData.franchiseAccount;

        testData.createNTAData(3);
        system.debug('Jobs' + testData.jobs);
        system.debug('NTAs' + testData.ntas);

        List<ZVP_Job__c> jobs =CPQ_TestUtils.createJobsWithNtas(intmktFran, 3, Date.today(),666990);
        List<ZVP_JobNTA__c> ntas =  CPQ_TestUtils.createZVPJobNTAs(jobs);
        testData.jobs.addall(jobs);
        testData.ntas.addall(ntas);

        ZVP_Launch_Campaign__c exo = new ZVP_Launch_Campaign__c();

        exo.ZVP_LaunchId__c = '12345678';
        exo.ZVP_Account__c = testData.account.id;
        exo.ZVP_Franchise__c =  testData.franchiseAccount.id;
        exo.ZVP_Franchise_Number__c = '9999';
        exo.ZVP_Process_Status__c = 'Pending';

        insert exo;



        exo.ZVP_Process_Status__c = 'Initialized';
        exo.ZVP_Material__c = 'CP44';
        exo.ZVP_Instructions__c = 'Adi Test';
        exo.ZVP_Distribution__c = '[{"ntas":["AA"],"jobs":["666001","666002"],"franchiseId":"9999"}, ' +
                                    '{"ntas":["AA"],"jobs":["666991","666992"],"franchiseId":"9990"}' +
                                    ']';
        exo.ZVP_NTA_Cost__c = 100;

        update exo;
        //sfRest_LaunchOrder.Process_Create_Quote_Header(exo);

    test.stopTest();
    }
    static testMethod void  Test_LaunchOrderVariables() {
        test.startTest();
        sfRest_LaunchOrder.Campaign  testCampaign = new sfRest_LaunchOrder.Campaign();
        testCampaign.advFirstName = '';
        testCampaign.advLastName = '';
        testCampaign.advStreetAddress = '';
        testCampaign.advCity = '';
        testCampaign.advState = '';
        testCampaign.advZipCode = '';
        testCampaign.advEmail = '';
        testCampaign.advPhone = '';
        testCampaign.advTerms = '';
        testCampaign.repName = '';
        testCampaign.repEmail = '';
        testCampaign.advTotalCost = 0;
        testCampaign.advContractDate = system.now();
        testCampaign.advNtaCost = 0;
        testCampaign.repNotes = '';
        testCampaign.advAddFees = new List<sfRest_LaunchOrder.advAddFee>();

        sfRest_LaunchOrder.advAddFee advfee = new sfRest_LaunchOrder.advAddFee();
        advfee.title='';
        advfee.amount = 0;
        testCampaign.advAddFees.add( advfee );


        sfRest_LaunchOrder.Franchise  testFranchise = new sfRest_LaunchOrder.Franchise();
        testFranchise.franchiseId = '9999';
        testFranchise.franchiseName = 'test';
        testFranchise.franchiseTypeId = '';
        testFranchise.email = '';
        testFranchise.phoneNumber = '';
        testFranchise.faxNumber = '';
        testFranchise.streetAddress = '';
        testFranchise.city = '';
        testFranchise.state = '';
        testFranchise.postalCode = '';
        testFranchise.country = '';
        testFranchise.franchiseURL = '';
        testFranchise.mailRegionCode = '';
        testFranchise.owner = '';
        testFranchise.marketSizeId = '';


        sfRest_LaunchOrder.Demographics  testDemographics = new sfRest_LaunchOrder.Demographics();


        testDemographics.businessName = '';
        testDemographics.formattedAddress = '';
        testDemographics.formattedPhoneNumber = '';
        testDemographics.franchise = testFranchise;
        testDemographics.lat = '';
        testDemographics.lng = '';
        testDemographics.radius = '';
        testDemographics.physicalAddress = '';
        testDemographics.physicalAddressState = '';
        testDemographics.physicalAddressCity = '';
        testDemographics.physicalAddressZip = '';
        testDemographics.phone = '';
        testDemographics.email = '';
        testDemographics.url = '';
        testDemographics.urlFacebook = '';


        sfRest_LaunchOrder.Authuser testauthUser = new sfRest_LaunchOrder.Authuser();
        testauthUser.userId = '';
        testauthUser.type = '';
        testauthUser.userName = '';

        sfRest_LaunchOrder.LaunchOrder Lord = new sfRest_LaunchOrder.LaunchOrder();
        Lord.Createts = system.now();
        Lord.Updatets = system.now();
        Lord.status = 'Test';
        Lord.busInformation = 'Business  Test';
        Lord.env = 'TST';
        Lord.authUser = testauthUser;


        test.stopTest();
    }

    static testMethod void  Test_LeadLaunchOrderFinalize() {
        test.startTest();

        Account f = TestFactory.CreateFranchiseAccount('9999');
        Lead l = TestFactory.CreateFranchiseLead(f, true);

        ZVP_Launch_Campaign__c exo = new ZVP_Launch_Campaign__c();
        exo.ZVP_LaunchId__c = '12345678';
        exo.ZVP_Lead__c = l.id;
        exo.ZVP_Franchise__c = f.id;
        exo.ZVP_Process_Status__c = 'Pending';

        insert exo;

        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('mock_LaunchOrder_Test1');
        mock.setStatusCode(200);
        mock.setStatus('OK');

        mock.setHeader('Content-Type', 'application/json');

        Test.setMock(HttpCalloutMock.class, mock);

        sfRest_LaunchOrder.finalized('12345678');

        test.stopTest();
    }
 
}