@isTest(seealldata=true)
private class Test_cls_ValpakWebserviceUtil {
/*  
    public class ValpakWebserviceUtilExt extends ValpakWebserviceUtil {
        public  valpakComWebserviceAccount.salesForceVO expectedResponse = null;
        public  valpakComWebserviceAccount.salesForceVO[] expectedFindResults = null;

        ValpakWebserviceUtilExt (Integer clientId, Integer organizationId) {
            super (clientId, organizationId);
        }
*/
                /**
                 * @description Default constructor.
                 */
/*        ValpakWebserviceUtilExt () {
        }


        override public valpakComWebserviceAccount.salesForceVO getRequest () {
            return super.getRequest ();
        }

        override public valpakComWebserviceAccount.SalesForceWSPort getPort () {
            return super.getPort ();
        }
*/
        /**
         * @description We have to override this method because we can't do
         * webservice callouts from a unit test.
         */
/*        override public valpakComWebserviceAccount.salesForceVO invokeStoreSalesforceAccount (valpakComWebserviceAccount.salesForceVO request) {
            System.debug ('ValpakWebserviceUtilExt.invokeStoreSalesforceAccount ()');
            return expectedResponse;
        }
*/
        /**
         * @description We have to override this method because we can't do
         * webservice callouts from a unit test.
         */
/*        override public valpakComWebserviceAccount.salesForceVO[] invokeFindMatchingClients (valpakComWebserviceAccount.salesForceVO request) {
            System.debug ('ValpakWebserviceUtilExt.invokeFindMatchingClients ()');
            return expectedFindResults;
        }
*/
        /**
         * @description We have to override this method because we can't do
         * webservice callouts from a unit test.
         */
 /*       override public valpakComWebserviceAccount.salesForceVO invokeCreateOrUpdateClient (valpakComWebserviceAccount.salesForceVO request) {
            System.debug ('ValpakWebserviceUtilExt.invokeCreateOrUpdateClient ()');
            return expectedResponse;
        }

        override virtual public valpakComWebserviceAccount.salesForceVO buildStoreSalesforceAccountRequest (Account acct, Lead theLead) {
            valpakComWebserviceAccount.salesForceVO request = super.buildStoreSalesforceAccountRequest (acct, theLead);

            return request;
        }
    }
*/
    
/****************************************************************************/
/*    static testMethod void testConstructor () {
        ValpakWebserviceUtil    util = new ValpakWebserviceUtil ();

        System.assert (util != null);
    }
*/
/****************************************************************************/
/*    static testMethod void testGetRequest () {
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt ();
        valpakComWebserviceAccount.salesForceVO request = util.getRequest ();

        System.assert (request != null);
        System.assert (request.clientId == 0);
        System.assert (request.organizationId == 0);
        System.assert (request.franchiseId == 3261);
    }
*/
/****************************************************************************/
/*    static testMethod void testGetPort () {
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt ();
        valpakComWebserviceAccount.SalesForceWSPort port = util.getPort ();

        System.assert (port != null);
        System.assert (port.inputHttpHeaders_x != null);
        System.assert (port.inputHttpHeaders_x.containsKey ('Authorization'));
    }
*/
/****************************************************************************/
 /*   static testMethod void testStoreSalesforceAccountBuildRequest () {
        ZVP_NAIC__c naic = new ZVP_NAIC__c (
            NAIC__c = '69726972'
        );
        insert naic;

            //
            // Create the parent account first (the Franchise).
            //
        Account parentAccount = new Account (
        Name = 'Valpak Of Test Franchise Account',
        Type = 'Franchise',
        AccountNumber = '9999',
        ZVP_External_ID__c = '0000009999',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        Phone = '11223344' 
        );
        insert parentAccount;

        Lead testLead = new Lead (
        Company = 'Company Name',
        Phone = '800-555-1212',
        LastName = 'Leadlast',
        FirstName = 'Leadfirst',
        ZVP_Franchise__c = parentAccount.id,
        Email = 'testlead@mailinator.com'
        );
        insert testLead;

        //
        // Create the child account that's going to have its data sent over.
        // When this account is inserted, the trigger for updating the data is
        // going to fire (and fail miserably because we're in a test case and
        // can't do callouts).  The webservice wrapper has a conditional check
        // to not throw an exception if a test is running, it just won't update
        // anything and we can continue happily along our way.
        //
        Account testAccount = new Account (
            ZVP_Franchise__c = parentAccount.id,
        Name = 'Test Account #1',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        ZVP_Valpak_Org_ID__c = 0,
            ZVP_NAIC__c = naic.id,
            ZVP_email__c = 'testacct@mailtest.com'
        );
        insert testAccount;

            Test.startTest ();

        ValpakWebserviceUtilExt wsUtil = new ValpakWebserviceUtilExt ();

        //
        // Have to reload the test account because the reference to the NAIC code
        // has to be updated.
        //
        testAccount = wsUtil.getAccount (testAccount.id);
        valpakComWebserviceAccount.salesForceVO request = wsUtil.buildStoreSalesforceAccountRequest (testAccount, testLead);

        //
        // Verify that the fields mapped into the request as we would expect.
        //
        System.assert (request.businessName == testAccount.Name);
        System.assert (request.salesForceAccountId == testAccount.id);
        System.assert (request.address == testAccount.BillingStreet);
        System.assert (request.city == testAccount.BillingCity);
        System.assert (request.state == testAccount.BillingState);
        System.assert (request.countryCode == testAccount.BillingCountry);
        System.assert (request.postalCode == testAccount.BillingPostalCode);
        System.assert (request.naicCode == '69726972');

        System.assert (request.firstName == testLead.FirstName);
        System.assert (request.lastName == testLead.LastName);
            //system.debug(request);
        String  s1 = Util.cleanupPhone (request.phone);
        String  s2 = Util.cleanupPhone (testLead.phone);
       // system.debug(s1+s2);
        System.assert (s1 == s2);
        System.assert (request.emailAddress == testAccount.ZVP_email__c);

        Test.stopTest ();
    }
*/
/****************************************************************************/
/*    static testMethod void testStoreSalesforceAccount () {
        ZVP_NAIC__c naic = new ZVP_NAIC__c (
            NAIC__c = '69726972'
        );
        insert naic;

            //
            // Create the parent account first (the Franchise).
            //
        Account parentAccount = new Account (
            Name = 'Test Parent Account',
            Type = 'Franchise',
            AccountNumber = '123456'
        );
        insert parentAccount;

        Lead testLead = new Lead (
        Company = 'Company Name',
        Phone = '800-555-1212',
        LastName = 'Leadlast',
        FirstName = 'Leadfirst',
        ZVP_Franchise__c = parentAccount.id,
        Email = 'testlead@mailinator.com'
        );
        insert testLead;

        //
        // Create the child account that's going to have its data sent over.
        // When this account is inserted, the trigger for updating the data is
        // going to fire (and fail miserably because we're in a test case and
        // can't do callouts).  The webservice wrapper has a conditional check
        // to not throw an exception if a test is running, it just won't update
        // anything and we can continue happily along our way.
        //
        Account testAccount = new Account (
            ZVP_Franchise__c = parentAccount.id,
        Name = 'Test Account #1',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        ZVP_Valpak_Org_ID__c = 0,
            ZVP_NAIC__c = naic.id
        );
        insert testAccount;

            //
            // Setup our test case's expected response data.
            //
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt ();
        util.expectedResponse = new valpakComWebserviceAccount.salesForceVO ();
        util.expectedResponse.organizationId = 6972;

        Test.startTest ();
        valpakComWebserviceAccount.salesForceVO result = util.storeSalesforceAccount (testAccount.id);

        //
        // Verify that we got the correct response.
        //
        System.assert (result.organizationId == 6972);

        //
        // Verify that the account got updated with the organization id.
        //
        Account verifyAccount = [Select ZVP_Valpak_Org_ID__c from Account where Id = :testAccount.id];
        System.assert (verifyAccount != null);
        System.assert (verifyAccount.ZVP_Valpak_Org_ID__c == 6972);

        Test.stopTest ();
    }
/*
    static testMethod void testNonFranchise () {
        ZVP_NAIC__c naic = new ZVP_NAIC__c (
            NAIC__c = '69726972'
        );
        insert naic;

            //
            // Create the parent account first (the Franchise).
            //
        Account parentAccount = new Account (
            Name = 'Test Parent Account',
            Type = 'NonFranchise',
            AccountNumber = '123456'
        );
        insert parentAccount;

        Lead testLead = new Lead (
        Company = 'Company Name',
        Phone = '800-555-1212',
        LastName = 'Leadlast',
        FirstName = 'Leadfirst',
        Email = 'testlead@mailinator.com'
        );
        insert testLead;

        //
        // Create the child account that's going to have its data sent over.
        // When this account is inserted, the trigger for updating the data is
        // going to fire (and fail miserably because we're in a test case and
        // can't do callouts).  The webservice wrapper has a conditional check
        // to not throw an exception if a test is running, it just won't update
        // anything and we can continue happily along our way.
        //
        Account testAccount = new Account (
            ZVP_Franchise__c = parentAccount.id,
        Name = 'Test Account #1',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        ZVP_Valpak_Org_ID__c = 0,
            ZVP_NAIC__c = naic.id
        );
        insert testAccount;

            Test.startTest ();

        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt ();

        //
        // Verify the account is not returned.
        //
        testAccount = util.getAccount (testAccount.id);
            System.assert (testAccount == null);

        Test.stopTest ();
    }
*/
/****************************************************************************/
 /*   static testMethod void testFindMatchingClients () {
        ZVP_NAIC__c naic = new ZVP_NAIC__c (
            NAIC__c = '69726972'
        );
        insert naic;

            //
            // Create the parent account first (the Franchise).
            //
        Account parentAccount = new Account (
            Name = 'Test Parent Account',
            Type = 'Franchise',
            AccountNumber = '123456'
        );
        insert parentAccount;

        Lead testLead = new Lead (
        Company = 'Company Name',
        Phone = '800-555-1212',
        LastName = 'Leadlast',
        FirstName = 'Leadfirst',
        ZVP_Franchise__c = parentAccount.id,
        Email = 'testlead@mailinator.com'
        );
        insert testLead;

        //
        // Create the child account that's going to have its data sent over.
        // When this account is inserted, the trigger for updating the data is
        // going to fire (and fail miserably because we're in a test case and
        // can't do callouts).  The webservice wrapper has a conditional check
        // to not throw an exception if a test is running, it just won't update
        // anything and we can continue happily along our way.
        //
        Account testAccount = new Account (
            ZVP_Franchise__c = parentAccount.id,
        Name = 'Test Account #1',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        ZVP_Valpak_Org_ID__c = 0,
            ZVP_NAIC__c = naic.id
        );
        insert testAccount;

            //
            // Setup our test case's expected response data.
            //
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt ();

        Test.startTest ();
        valpakComWebserviceAccount.salesForceVO[] result = util.findMatchingClients (testAccount.id);

        Test.stopTest ();
    }
*/
/****************************************************************************/
/*    static testMethod void testCreateOrUpateClient () {
        ZVP_NAIC__c naic = new ZVP_NAIC__c (
            NAIC__c = '69726972'
        );
        insert naic;

            //
            // Create the parent account first (the Franchise).
            //
        Account parentAccount = new Account (
            Name = 'Test Parent Account',
            Type = 'Franchise',
            AccountNumber = '123456'
        );
        insert parentAccount;

        Lead testLead = new Lead (
        Company = 'Company Name',
        Phone = '800-555-1212',
        LastName = 'Leadlast',
        FirstName = 'Leadfirst',
        ZVP_Franchise__c = parentAccount.id,
        Email = 'testlead@mailinator.com'
        );
        insert testLead;

        //
        // Create the child account that's going to have its data sent over.
        // When this account is inserted, the trigger for updating the data is
        // going to fire (and fail miserably because we're in a test case and
        // can't do callouts).  The webservice wrapper has a conditional check
        // to not throw an exception if a test is running, it just won't update
        // anything and we can continue happily along our way.
        //
        Account testAccount = new Account (
            ZVP_Franchise__c = parentAccount.id,
        Name = 'Test Account #1',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        ZVP_Valpak_Org_ID__c = 0,
            ZVP_NAIC__c = naic.id
        );
        insert testAccount;

            //
            // Setup our test case's expected response data.
            //
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt ();
        util.expectedResponse = new valpakComWebserviceAccount.salesForceVO ();

        Test.startTest ();
        valpakComWebserviceAccount.salesForceVO result = util.createOrUpdateClient (testAccount.id);
        Test.stopTest ();
    }
*/    
/****************************************************************************/
}