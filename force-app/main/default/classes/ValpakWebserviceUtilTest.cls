@isTest(seealldata=true)
private class ValpakWebserviceUtilTest {
//  static  Account parentAccount;
/*
    static  Account testAccount;
    static  Lead        testLead;
    static  Account FranAccount;
    
    public class ValpakWebserviceUtilExt extends ValpakWebserviceUtil {
        public  valpakComWebserviceAccount.salesForceVO expectedResponse = null;

        ValpakWebserviceUtilExt (Integer clientId, Integer organizationId) {
            super (clientId, organizationId);
        }

        ValpakWebserviceUtilExt (Id accountid) {
            super (accountid);
        }

        public void setAccount (Account acct) {
            this.acct = acct;
        }

        override public valpakComWebserviceAccount.salesForceVO getRequest () {
            return super.getRequest ();
        }

        override public valpakComWebserviceAccount.SalesForceWSPort getPort () {
            return super.getPort ();
        }

        public valpakComWebserviceAccount.salesForceVO updateExistingClient (Account acct, Lead theLead) {
            valpakComWebserviceAccount.salesForceVO vo = super.buildCreateOrUpdateClientRequest (acct, theLead);
            return super.updateExistingClient (vo);
        }
*/
        /**
         * @description We have to override this method because we can't do
         * webservice callouts from a unit test.
         */
/*       
        override public valpakComWebserviceAccount.salesForceVO invokeStoreSalesforceAccount (valpakComWebserviceAccount.salesForceVO request) {
            return expectedResponse;
        }
*/
        /**
         * @description We have to override this method because we can't do
         * webservice callouts from a unit test.
         */
         
/*       
        override public valpakComWebserviceAccount.salesForceVO invokeCreateOrUpdateClient (valpakComWebserviceAccount.salesForceVO request) {
            return expectedResponse;
        }
    }

    static void setupTestCase () {
        

    ValpakWebserviceUtilTest.FranAccount = new Account (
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
    insert ValpakWebserviceUtilTest.FranAccount;
    
    
        ValpakWebserviceUtilTest.testAccount = new Account (
            Name = 'Test Account #1',
            BillingStreet = 'Test Street',
            BillingCity = 'Testville',
            BillingState = 'TX',
            BillingCountry = 'United States',
            BillingPostalCode = '22014',
            ZVP_Franchise__c = ValpakWebserviceUtilTest.FranAccount.id,
            ZVP_Valpak_Org_ID__c = 0
        );
        insert ValpakWebserviceUtilTest.testAccount;

        testLead = new Lead (
            Company = 'Company Name',
            Phone = '800-555-1212',
            LastName = 'Leadlast',
            FirstName = 'Leadfirst',
            ZVP_Franchise__c = ValpakWebserviceUtilTest.FranAccount.id,
            Email = 'testlead@mailinator.com'
        );
        insert ValpakWebserviceUtilTest.testLead;
    }

    static testMethod void testConstructor () {
        ValpakWebserviceUtil    util = new ValpakWebserviceUtil (0, 0);
        System.assert (util != null);
    }

    static testMethod void testConstructor2 () {
        ValpakWebserviceUtilTest.setupTestCase ();

        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO result = util.createOrUpdateClient ();
        util.getAccount ();
        Test.stopTest ();
    }

    static testMethod void testGetRequest () {
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (0, 0);
        valpakComWebserviceAccount.salesForceVO request = util.getRequest ();

        System.assert (request != null);
        System.assert (request.clientId == 0);
        System.assert (request.organizationId == 0);
        System.assert (request.franchiseId == 3261);
    }

    static testMethod void testGetPort () {
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (0, 0);
        valpakComWebserviceAccount.SalesForceWSPort port = util.getPort ();

        System.assert (port != null);
        System.assert (port.inputHttpHeaders_x != null);
        System.assert (port.inputHttpHeaders_x.containsKey ('Authorization'));
    }

    static testMethod void testStoreSalesforceAccount () {
        ValpakWebserviceUtilTest.setupTestCase ();


        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (0, 0);
        valpakComWebserviceAccount.salesForceVO result = util.storeSalesforceAccount (testAccount.id);
        Test.stopTest ();
    }

    static testMethod void testFindMatchingClients () {
        ValpakWebserviceUtilTest.setupTestCase ();

        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO[] result = util.findMatchingClients ();
        Test.stopTest ();
    }

    static testMethod void testInvalidAccount () {
        ValpakWebserviceUtilTest.setupTestCase ();

        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        delete testAccount;
        System.assert (util.getAccount (testAccount.id) == null);
        Test.stopTest ();
    }

    static testMethod void testFindMatchingClientsWithAccountId () {
        ValpakWebserviceUtilTest.setupTestCase ();

        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO[] result = util.findMatchingClients (testAccount.id);
        Test.stopTest ();
    }

    static testMethod void testCreateOrUpdate () {
        ValpakWebserviceUtilTest.setupTestCase ();
    
        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO result = util.createOrUpdateClient ();
        Test.stopTest ();
    }

    static testMethod void testCreateOrUpdate2 () {
// This is to Test Account w/ Contact w/o Owner Role        
        ValpakWebserviceUtilTest.setupTestCase ();
        
        Contact c = new contact();
        c.Email = 'a@b.com';
        c.FirstName = 'FirstTest';
        c.Lastname = 'LastTest';
        c.Phone = '7273993000';
        insert c;
        
    List <AccountContactRole> lstAcr = [Select a.Contact.Email,
                                     a.Contact.FirstName, a.Contact.LastName,
                                    a.Contact.Phone
       From AccountContactRole a
       where a.AccountId = :testAccount.id
            and a.role = 'Owner'];
      for( AccountContactRole Acr : lstAcr ){
        Acr.role = 'Billing';           // Change the Contact Role from Owner to Non Owner
      }
      if(lstAcr.size() > 0){
        update lstAcr;
      }
        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO result = util.createOrUpdateClient ();
        Test.stopTest ();
    }
    
    static testMethod void testCreateOrUpdateWithAccountId () {
        ValpakWebserviceUtilTest.setupTestCase ();

        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO result = util.createOrUpdateClient (testAccount.id);
        Test.stopTest ();
    }

    static testMethod void testUpdateExistingClient () {
        ValpakWebserviceUtilTest.setupTestCase ();

        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO result = util.updateExistingClient (testAccount, testLead);
        Test.stopTest ();
    }

    public static testMethod void testCreateNewClient () {
        setupTestCase ();

        Test.startTest ();
        ValpakWebserviceUtilExt util = new ValpakWebserviceUtilExt (testAccount.id);
        valpakComWebserviceAccount.salesForceVO result = util.createNewClient ();
        Test.stopTest ();
    }
*/
}