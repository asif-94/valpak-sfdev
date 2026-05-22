@isTest
private class Test_cls_SelectClientController {
    static  ZVP_NAIC__c naic;
    static  Account parentAccount;
    static  Lead testLead;
    static  Account testAccount;
    static  Account FranAccount;
    public  static Datetime lrun = System.now() - 10000;
    class SelectClientControllerExt extends SelectClientController {
        public SelectClientControllerExt (Id acctId) {
            super (acctId);
        }
 
//      override public List<Valpak_API_Clients_Matched.client> findMatchingClients() {
//          List<Valpak_API_Clients_Matched.client> results = new List<Valpak_API_Clients_Matched.client> ();
//          for (Integer i = 0; i < 15; i++) {
//              results.add (new Valpak_API_Clients_Matched.client ());
//          }
//          return results;
//      }
    }
//---------------------------------------------------------------------------/
@TestSetup
static void setup() {
    System.debug('setup');
    Test.startTest();
    Test_cls_SelectClientController.naic = new ZVP_NAIC__c (
        NAIC__c = '69726972'
    );
    insert Test_cls_SelectClientController.naic;

    //
    // Create the parent account first (the Franchise).

//---------------------------------------------------------------------------/
    Test_cls_SelectClientController.FranAccount = new Account (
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
    insert Test_cls_SelectClientController.FranAccount;

    ZVP_Account_Control__c ac = [select id from ZVP_Account_Control__c
                            where ZVP_Account__c = :Test_cls_SelectClientController.FranAccount.id ];
    Test_cls_SelectClientController.FranAccount.ZVP_Account_Control__c = ac.id;
    update Test_cls_SelectClientController.FranAccount;
    
    //---------------------------------------------------------------------------/
    Test_cls_SelectClientController.parentAccount = new Account (
        Name = 'Test Parent Account',
        Type = 'Client',
        AccountNumber = '123456',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        Phone = '800551212',
        ZVP_Franchise__c = FranAccount.id,
        ZVP_NAIC__c = naic.id
    );
    insert Test_cls_SelectClientController.parentAccount;
        
    //---------------------------------------------------------------------------/          
    Test_cls_SelectClientController.testLead = new Lead (
        Company = 'Company Name',
        Phone = '800-555-1212',
        LastName = 'Leadlast',
        FirstName = 'Leadfirst',
        ZVP_Franchise__c = FranAccount.id,
        Email = 'testlead@mailinator.com'
    );
    insert Test_cls_SelectClientController.testLead;
    //---------------------------------------------------------------------------/
    //
    // Create the child account that's going to have its data sent over.
    // When this account is inserted, the trigger for updating the data is
    // going to fire (and fail miserably because we're in a test case and
    // can't do callouts).  The webservice wrapper has a conditional check
    // to not throw an exception if a test is running, it just won't update
    // anything and we can continue happily along our way.
    //
    Test_cls_SelectClientController.testAccount = new Account (
        ZVP_Franchise__c = FranAccount.id,
        Name = 'Test Account #1',
        BillingStreet = 'Test Street',
        BillingCity = 'Testville',
        BillingState = 'TX',
        BillingCountry = 'United States',
        BillingPostalCode = '22014',
        ZVP_Valpak_Org_ID__c = 0,
        Type = 'Client',
        Phone = '8005551212',
        ZVP_NAIC__c = naic.id
    );
    insert Test_cls_SelectClientController.testAccount;
    // Create Contact and Assign to Bill to Contact
    Contact testCont = new Contact ( FirstName = 'Test1',
                            LastName = 'VPO Test1' ,
                            Phone = '1234567678',
                            Email = 'test1_testvpo@yaya.com',
                            AccountId = Test_cls_SelectClientController.testAccount.id );
    insert testCont;
    Test_cls_SelectClientController.testAccount.blng__BillToContact__c = testCont.id;
    update Test_cls_SelectClientController.testAccount;
    Test.stopTest();
    }

//---------------------------------------------------------------------------/
    static testMethod void testConstructor () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        Test.startTest ();
        SelectClientController  controller = new SelectClientController (testAccount.id);
        Test.stopTest ();
    }
//---------------------------------------------------------------------------/
    static testMethod void testEmptyConstructor () {
       // Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        Test.stopTest ();
    }
//---------------------------------------------------------------------------/
    static testMethod void testStdControllerConstructor () {
       // Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        Test.startTest ();
        Apexpages.StandardController stdController = new Apexpages.StandardController(testAccount);
        SelectClientController  controller = new SelectClientController (stdController);
        Test.stopTest ();
    }
//---------------------------------------------------------------------------/
    static testMethod void testNoAccount () {
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        Test.startTest ();
        SelectClientController  controller = new SelectClientController ();
        System.assert (controller.initialize() == null);
        System.assert (controller.message == SelectClientController.ACCOUNT_NOT_FOUND_MESSAGE);
        System.assert (controller.showMessageDialog == true);
        Test.stopTest ();
    }
/*
    static testMethod void testNoParentAccount () {
        Test_cls_SelectClientController.setup ();

        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', Test_cls_SelectClientController.parentAccount.id);
        SelectClientController  controller = new SelectClientController ();
        System.assert (controller.initialize() == null);
        System.assert (controller.message == SelectClientController.NO_FRANCHISE_ACCOUNT_MESSAGE);
        System.assert (controller.showMessageDialog == true);
        Test.stopTest ();
    }
*/
//---------------------------------------------------------------------------/
    static testMethod void testAccountAlreadyAssociated () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        testAccount.ZVP_External_ID__c = '111111111';
        update testAccount;

        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        System.assert (controller.initialize() == null);
        System.assert (controller.message != null);
        System.assert (controller.showMessageDialog == true);
        Test.stopTest ();
    }
//---------------------------------------------------------------------------/
    static testMethod void testNotClientAccount () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        testAccount.type = 'Franchise';
        update testAccount;

        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        System.assert (controller.initialize() == null);
        System.assert (controller.message != null);
        System.assert (controller.showMessageDialog == true);
        Test.stopTest ();
    }
//---------------------------------------------------------------------------/
    static testMethod void testCreateOrUpdateNull () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name, BillingStreet
            from Account where Name = 'Test Account #1'];

        Test.startTest ();
        SelectClientController  controller = new SelectClientController (testAccount.id);
        controller.initialize();
        controller.createOrUpdateClient(null);
        Test.stopTest ();
    }
//---------------------------------------------------------------------------/
    static testMethod void testMiscellaneousActions () {
        
       // Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name, BillingStreet, BillingCity, BillingState,
        BillingCountry,BillingPostalCode, blng__BillToContact__r.Phone
            from Account where Name = 'Test Account #1'];
        test.startTest();
        SelectClientController  controller = new SelectClientController (testAccount.id);

        //
        // This will return a non-null value because, since we can't do callouts
        // in a webservice, the controller will have just a single client in the
        // list of clients (which is the new client that was created).
        //
        System.assert (controller.initialize() == null);

        //
        // Assert that we can find the "New Client" entry in the list.
        //
        system.debug('Size:' +  controller.clients.size ());
        System.assert (controller.clients.size () == 2);
        SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        System.assert (wrapper != null);
        System.assert (wrapper.getUniqueId () == -1);
        System.assert (wrapper.isNew() == true);
        System.assert (wrapper.getAddress() == testAccount.BillingStreet);
        System.assert (wrapper.getCity() == testAccount.BillingCity);
        System.assert (wrapper.getState() == testAccount.BillingState);
        System.assert ( Util.Convert_Country_to_Formated(wrapper.getcountryCode()) 
                    == Util.Convert_Country_to_Formated(testAccount.BillingCountry));
                    System.System.debug('ph:' + wrapper.getPhone())  ;          
                    System.System.debug('ph2:' + testAccount.blng__BillToContact__r.Phone)  ;          
        //System.assert (wrapper.getPhone() == Test_cls_SelectClientController.testAccount.blng__BillToContact__r.Phone);
        System.assert (wrapper.getPostalCode() == testAccount.BillingPostalCode);
        System.assert (wrapper.getBusinessName() == 'New Client (' + testAccount.Name + ')');
        System.assert (wrapper.getVO() != null);
        System.assert (wrapper.getClientId() == 0);
        System.assert (wrapper.getScore () == 0);
        System.assert (wrapper.getorganizationId () == 0);
        System.assert (controller.showMessageDialog() == null);
        System.assert (controller.showMessageDialog == true);

        System.assert (controller.isContinueDisabled == null);

        System.assert (controller.dismissMessageDialog() != null);
        System.assert (controller.showMessageDialog == false);

        System.assert (controller.cancel() != null);

        //
        // Test unique id not in page parameters.
        //
        System.assert (controller.selectClient() == null);
        System.assert (ApexPages.getMessages().size () > 0);
        ApexPages.getMessages ().clear ();

        //
        /// Test that client is not found.
        //
        ApexPages.currentPage().getParameters().put('uniqueId', '6972');
        System.assert (controller.selectClient() == null);
        System.assert (ApexPages.getMessages().size () > 0);
        ApexPages.getMessages ().clear ();
        test.stopTest();
    }
//---------------------------------------------------------------------------/
    static testMethod void testLimits () {
        
       // Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        test.startTest();
        SelectClientControllerExt   controller = new SelectClientControllerExt (testAccount.id);

        System.assert (controller.initialize() == null);
        controller.populateClients ();
        System.debug ('Client list size: ' + controller.clients.size ());
        System.assert (controller.clients.size () == 2);
        test.stopTest();
    }
  
//---------------------------------------------------------------------------/  
//---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];

        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
      SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }
    
//---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate2 () {

        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        testAccount.ZVP_NAIC__c = null;
        update testAccount;

        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
      SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }
    
//---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate3 () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        testAccount.phone = null;
        update testAccount;

        
        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
      SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }

//---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate4 () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        testAccount.Billingcity = null;
        update testAccount;
        
        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
      SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }

    //---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate5 () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        Account FranAccount = [Select id, Name,AccountNumber, ZVP_Franchise_Using_Billing__c 
            from Account where type = 'Franchise'];
        FranAccount.AccountNumber = null;           // Franchise Acct Number
        update FranAccount;
        
        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
      SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }
    //---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate6 () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        testAccount.blng__BillToContact__c = null;
        update testAccount;
        
        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
      SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }  
    //---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate7 () {
        //Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
        Contact c1 = [Select Id, Name from Contact limit 1 ];
        c1.Phone = null;
        update c1;
        
        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
        SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }    
    //---------------------------------------------------------------------------/
    static testMethod void testAccountCreateUpdate8 () {
       // Test_cls_SelectClientController.setup ();
        Account testAccount = [Select id, Name, blng__BillToContact__c
            from Account where Name = 'Test Account #1'];
        Account FranAccount = [Select id, Name, ZVP_Franchise_Using_Billing__c 
            from Account where type = 'Franchise'];
       FranAccount.ZVP_Franchise_Using_Billing__c = true;           // Franchise using Billing
        update FranAccount;
        testAccount.blng__BillToContact__c = null;
        update testAccount;

        Test.startTest ();
        ApexPages.currentPage().getParameters().put ('id', testAccount.id);
        SelectClientController  controller = new SelectClientController ();
        controller.initialize();
      SelectClientController.ClientWrapper wrapper = controller.findClient (-1);
        controller.createOrUpdateClient(wrapper);
        Test.stopTest ();
    }

        //---------------------------------------------------------------------------/
        static testMethod void testAccountCreateUpdate9 () {
           // Test_cls_SelectClientController.setup ();
            Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
            Account FranAccount = [Select id, Name, ZVP_Franchise_Using_Billing__c 
                from Account where type = 'Franchise'];
            ZVP_NAIC__c naic = [select id, Name from ZVP_NAIC__c limit 1];
            system.debug('Fran' + FranAccount);
            system.debug('Client' + testAccount);
            
            //testAccount.ZVP_External_ID__c = '999901234';
            //update testAccount;
    
            Account testAccount2 = new Account (
                    ZVP_Franchise__c = FranAccount.id,
                    Name = 'Test 2 ',
                    BillingStreet = '1234 Main St',
                    BillingCity = 'Largo',
                    BillingState = 'FL',
                    BillingCountry = 'United States',
                    BillingPostalCode = '33773',
                    ZVP_Valpak_Org_ID__c = 0,
                    Type = 'Client',
                    Phone = '8005551299',
                    ZVP_NAIC__c = naic.id,
                    ZVP_External_ID__c = '999901234'
                );
            insert testAccount2;
    // Create Contact and Assign to Bill to Contact
            Contact testCont2 = new Contact ( FirstName = 'Test1',
                            LastName = 'Test Contact' ,
                            Phone = '1234567699',
                            Email = 'test1_test2o@yaya.com',
                            AccountId = testAccount2.id );
            insert testCont2;
            testAccount2.blng__BillToContact__c = testCont2.id;
            update testAccount2;

            Test.startTest ();
            ApexPages.currentPage().getParameters().put ('id', testAccount.id);
            SelectClientController  controller = new SelectClientController ();
            controller.initialize();
            SelectClientController.ClientWrapper wrapper = controller.findClient(-1);
            controller.createOrUpdateClient(wrapper);
            Test.stopTest ();
        }

        //---------------------------------------------------------------------------/
        static testMethod void testAccountBatch1 () {
            //Test_cls_SelectClientController.setup ();
            Account testAccount = [Select id, Name, ZVP_External_ID__c
                from Account where Name = 'Test Account #1'];
            Account FranAccount = [Select id, Name, ZVP_Franchise_Using_Billing__c 
                from Account where type = 'Franchise'];
            ZVP_NAIC__c naic = [select id, Name from ZVP_NAIC__c limit 1];
            system.debug('Fran' + FranAccount);
            system.debug('Client' + testAccount);
            
            List<ZVP_Background_Job__c> lstbkg = new List<ZVP_Background_Job__c>();

            lstbkg.add( new  ZVP_Background_Job__c(ZVP_Apex_Class_Name__c = 'bkjob_CreateVPOClients' ,
                    Background_Job_Key__c  = 'RunCreateVPOClients',
                    ZVP_Active__c = true,
                    zvp_job_type__c = 'Batch',
                    ZVP_Frequency__c = 'Minutes' ,
                    ZVP_Minutes_Frequency__c = 5,
                    ZVP_Last_Run__c = lrun,
                    ZVP_Query_to_Archive__c = ' Limit 100',
                    ZVP_Start_Date__c = Date.today(),
                    ZVP_End_Date__c = Date.Today() ) );

            insert lstbkg;
            
            testAccount.ZVP_External_ID__c = '999901234';
            update testAccount;
    
            Account testAccount2 = new Account (
                    ZVP_Franchise__c = FranAccount.id,
                    Name = 'Test Cre VPO ',
                    BillingStreet = '990 McMullen Booth Rd',
                    BillingCity = 'Clearwater',
                    BillingState = 'FL',
                    BillingCountry = 'United States',
                    BillingPostalCode = '33771',
                    ZVP_Valpak_Org_ID__c = 0,
                    Type = 'Client',
                    Phone = '8135551299',
                    ZVP_NAIC__c = naic.id, 
                    ZVP_Number_of_Clipper_Quotes__c = 1
                );
            insert testAccount2;
    // Create Contact and Assign to Bill to Contact
            Contact testCont2 = new Contact ( FirstName = 'TestCreVPO',
                            LastName = 'Test Contact' ,
                            Phone = '8138139919',
                            Email = 'crevpo_test9o@yaya.com',
                            AccountId = testAccount2.id );
            insert testCont2;
            testAccount2.blng__BillToContact__c = testCont2.id;
            update testAccount2;

            Test.startTest ();
            Database.executeBatch(new bkjob_CreateVPOClients(), 1);
            Test.stopTest ();
        }

         //---------------------------------------------------------------------------/
        static testMethod void testAccountBatch2 () {
            Account testAccount = [Select id, Name from Account where Name = 'Test Account #1'];
            Account acct = SelectClientController.getAccount(testAccount.id);
            Test.startTest ();
            
            bkjob_CreateVPOClients.Now_Create_Client(acct);
            Test.stopTest ();
        }
}