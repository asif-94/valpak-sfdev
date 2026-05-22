/**
 * Created by akantipu on 11/27/2019.
 */
@IsTest
private class AccountTriggerHandler_Test {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        testData.createQuoteData();

        Test.stopTest();

        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        testData.manuallyCreateOrder();
        testData.activateOrder();


        // force contract creation

        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;

        ZVP_NAIC__c n1 = TestFactory.CreateNAIC('999999',True);

    }

    @IsTest
    static void testreprocessOutQueue() {
        Contract cont = [ select id, Name, AccountId from Contract limit 1];
        Account clnt = [ Select id, Name, ZVP_External_ID__c
        from Account where Id = :cont.AccountId];
        clnt.ZVP_External_ID__c = '';
        update clnt;

        Test.startTest();
        clnt.ZVP_External_ID__c = '999901234';
        update clnt;



        Test.stopTest();


    }
/*
    @IsTest
    static void testAssignCommTemplate() {



        Test.startTest();
            Account fran = [ Select id, Name, ZVP_External_ID__c, ZVP_Franchise_Using_Billing__c
                    from Account where type = 'Franchise' Limit 1];
            fran.ZVP_Franchise_Using_Billing__c =  false;
            try{
                update fran;
            }
            catch (Exception e){

            }

        fran.ZVP_Franchise_Using_Billing__c =  true;
        update fran;

        Test.stopTest();


    }
*/

    @IsTest
    static void testAssignCommTemplate2() {



        Test.startTest();

        Account f = TestFactory.CreateFranchiseAccount('9000');

        f.ZVP_Franchise_Using_Billing__c =  true;
        update f;

        Test.stopTest();


    }

    @IsTest
    static void delteFranTest() {
        Account f1 =  [ Select Id from Account where  type = 'Franchise' Limit 1];

        try
        {
            delete f1;
        }
        catch(System.DMLException e)
        {
            System.assert(e.getMessage().contains('security privileges'));
        }

    }

    @IsTest
    static void NSAutoAssignNumberTest() {
        // TO DO: implement unit test
        Test.startTest();
        ID Valid_Record_Typeid = Util.getRecordType('ZVP_National_Sales_Business_Account');

        Valpak_NumberRange__c vpConfigNR ;
        vpConfigNR = Valpak_NumberRange__c.getOrgDefaults();
        vpConfigNR.Name = 'NS_ACCOUNT_NUMBER';
        vpConfigNR.NR_Current_Number__c = 10000001;
        upsert vpConfigNR;

        Account a1 = New Account();
        a1.Name = 'NS Sold to Cust1';
        a1.Type = 'Prospect';
        a1.Description = 'This is Auto Number Test Case 1';
        a1.RecordTypeId = Valid_Record_Typeid;
        a1.BillingStreet = 'Street1';
        a1.BillingCity = 'City1';
        a1.BillingState = 'State1';
        a1.BillingPostalCode = 'PostCode1';
        a1.BillingCountry = 'Country1';
        insert a1;
        System.debug('Account ID:' + a1.id);


        a1.Type = 'Sold-to Party';
        a1.ZVP_Acct_Sales_Org_470__c = true;
        a1.ZVP_Acct_Sales_District__c = 'PROMO';
        update a1;

        Account a2 = New Account();
        a2.Name = 'NSAdvt2';
        a2.Type = 'Prospect';
        a2.Description = 'This is Auto Number Test Case 2';
        a2.RecordTypeId = Valid_Record_Typeid;
        a2.BillingStreet = 'Street1';
        a2.BillingCity = 'City1';
        a2.BillingState = 'State1';
        a2.BillingPostalCode = 'PostCode1';
        a2.BillingCountry = 'Country1';
        insert a2;
        System.debug('Account ID:' + a2.id);


        a2.Type = 'End Advertiser';
        a2.ZVP_Acct_Sales_Org_470__c = true;
        a2.ZVP_Acct_Sales_District__c = 'PROMO';
        update a2;
        Test.stopTest();
    }

    static testMethod void AcctExtIdAssignTest() {


        Account a2 = [Select Id, Name from Account where type = 'Client' Limit 1];
        Test.startTest();

        Contact c1 = New Contact();
        c1.LastName = 'Test Prospect 2-Contact 1';
        c1.accountid = a2.id;
        insert c1;

        Contact c2 = New Contact();
        c2.LastName = 'Test Prospect 2-Contact 2';
        c2.accountid = a2.id;
        insert c2;

        ZVP_NAIC__c naic1 = [select Id, Name from ZVP_NAIC__c limit 1];
        a2.type = 'Client';
        a2.BillingStreet = 'Contact 2-Street';
        a2.BillingCity = 'Largo';
        a2.BillingState = 'FL';
        a2.BillingPostalCode = '33773';
        a2.BillingCountry = 'US';
        a2.Phone = '1112223333';
        a2.ZVP_NAIC__c = naic1.id;

        a2.ZVP_External_ID__c = '999900002';
        update a2;

        Test.stopTest();
    }



    @IsTest
    static void testChangeFran() {




        Test.startTest();

        Account f = TestFactory.CreateFranchiseAccount('9000');

        Account clnt  = [select id, Name from Account where type = 'Client' Limit 1];
        clnt.ZVP_Franchise__c = f.id;

        try
        {
            update clnt;
        }
        catch(System.DMLException e)
        {
            System.assert(e.getMessage().contains('not possible'));
        }

        Test.stopTest();
    }

    @IsTest
    static void testChangeFranSuccess() {

        Test.startTest();

        Account f = [select id, Name from Account where type = 'Franchise' Limit 1];
        Account f2 = TestFactory.CreateFranchiseAccount('9000');

        Account prop = TestFactory.CreateFranchiseClientAccount(f2, '1234', true);
        prop.ZVP_Franchise__c = f.id;
        update prop;
        Test.stopTest();


    }
    @IsTest
    static void testClientDelete() {

       // Account f = [Select Id, Name from Account where type = 'Franchise' limit 1];
       // Account clnt  = [select id, Name from Account where type = 'Client' Limit 1];

        Test.startTest();
        User repUser =  TestFactory.getUser(Util.c_Fran_Rep_Profile, true);

    System.runAs( repUser) { 
        Account f = TestFactory.CreateFranchiseAccount('9999');
        Account clnt = TestFactory.CreateFranchiseClientAccount(f, '1234', true);
        ChargentOrders__ChargentOrder__c orderOne = new ChargentOrders__ChargentOrder__c(ChargentOrders__Account__c = clnt.Id, ZVP_Primary__c = true);
        insert orderOne;
        system.debug('chargent order id: ' + orderOne.Id);
        try
        {
            delete clnt;
            system.debug('successful delete');
        }
        catch(System.DMLException e)
        {
            system.debug('error: ' + e.getMessage());
       //     System.assert(e.getMessage().contains('not possible'));
        }
    }
        Test.stopTest();

    }

    @IsTest
    static void testPrimaryNTA() {


        Account f = [select id, Name from Account where type = 'Franchise' Limit 1];
        
        ZVP_FranchiseNTA__c frnta = new ZVP_FranchiseNTA__c();
        frnta.ZVP_Franchise__c = f.id;
        frnta.ZVP_NTA__c = 'AA';
        insert frnta;
        ZVP_Franchise_NTA_Route__c ntart = new ZVP_Franchise_NTA_Route__c();
        ntart.ZVP_FranchiseNTA__c = frnta.id;
        ntart.ZVP_ZIP_Code__c = '33333';
        ntart.ZVP_Carrier_Route__c = '1234';
        insert ntart;
        
        Test.startTest();

        Account prop = TestFactory.CreateFranchiseClientAccount(f, '1234', true);

        prop.BillingPostalCode = '33333';
        update prop;

        Test.stopTest();


    }
    
      @IsTest
    static void populateISCFieldTest() {
        Account frnchise = TestFactory.CreateFranchiseAccount('9000');
        frnchise.ZVP_Franchise_Status__c = 'Owned & Operated';
        frnchise.ZVP_ISC_1__c = UserInfo.getUserId();
        update frnchise;
        Test.startTest();
        ID Valid_Record_Typeid = Util.getRecordType('ZVP_Franchise_Business_Account');
        Account acc = New Account();
        acc.Name = 'NS Sold to Cust1';
        acc.Type = 'Prospect';
        acc.Description = 'This is Auto Number Test Case 1';
        acc.RecordTypeId = Valid_Record_Typeid;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'City1';
        acc.BillingState = 'FL';
        acc.BillingPostalCode = '12345';
        acc.BillingCountry = 'US';
        acc.ZVP_Franchise__c = frnchise.Id;
        insert acc;
        Test.stopTest();
    }

}