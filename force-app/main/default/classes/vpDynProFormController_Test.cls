@isTest
public class vpDynProFormController_Test {
     // VP DynPro is Developed by Adi K and deliver to Valpak

    @testSetup 
    static void setup() {

        Account f = TestFactory.CreateFranchiseAccount('9999');
        Account pa = new Account(Name='ParentAccount', type = 'Prospect', BillingCountry='US', ZVP_Franchise__c=f.id);
        insert pa;
        Account a = new Account(Name='TestAccount', type = 'Prospect',BillingCountry='US', ZVP_Franchise__c=f.id, parentid =  pa.id);
        insert a;

        List<Contact> lstCont = New List<Contact>();
        for ( Integer i=0;i<10;i++){
            Contact c = new Contact(firstname = i + 'fname' + i,
                    lastname = i+ 'lname' + i ,
                    mailingstreet = i+ '1234 Main St' + i,
                    mailingState = 'FL',
                    mailingcity = 'Largo',
                    mailingpostalcode = '33771',
                    mailingcountry = 'USA',
                    LeadSource = 'Other',
                    Birthdate = date.today(),
                    accountid=a.id);
            lstCont.add(c);
        }

        insert lstCont  ;
        system.debug(lstcont);

    }
    @isTest
    static  void validateLicence() {
        Test.startTest();
        boolean b = vpDynProFormController.checkValidLicense();
        system.assert(b == true);
        Test.StopTest();

    }
    @isTest
    static  void validateCurrentObject() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();
        //Account a = [select id, name from Account where Name = 'TestAccount'];
        List<Account> lsta = [select id, name from Account ];
        Account a = lsta[1];

        retData = vpDynProFormController.getGridData (a.Id ,
                'TestCase Test 1', 'standard:account',
                'Account' ,
                'Id',
                null ,
                'Name',
                null,
                null,
                'Name',
                'Tab',
                'View' );
        system.debug('validateCurrentObject:' + retData);
        system.assert( retData.lstTabData.size() > 0 );
        Test.stopTest();
    }
    @isTest
    static  void validateChild1Object() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();
        //Account a = [select id, name from Account where Name = 'TestAccount'];
        List<Account> lsta = [select id, name from Account  where Name='TestAccount'];
        Account a = lsta[0];
        System.debug('Account:' + a);
        retData = vpDynProFormController.getGridData (a.Id ,  'Test 2', 'standard:account',
                'Account' ,
                'Id',
                'Contacts' ,  // Child Relation
                'Name',		// Child Title Field
                'mailingState = \'FL\'',		// Filter
                'Id',		// Sort
                'Id,Name,LeadSource,CreatedDate, HasOptedOutOfEmail,Data_Quality_Score__c,  Account.Name', // Display Fields
                'Grid',
                'View' );
        system.debug('validateChild1Object:' + retData);
        system.assert( retData.lstTabData.size() > 0 );
        Test.stopTest();
    }
    @isTest
    static  void validateChild1Map() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();
        List<Account> lsta = [select id, name from Account where Name='TestAccount' ];
        Account a = lsta[0];
        retData = vpDynProFormController.getGridData (a.Id ,  'Test 3', 'standard:contact',
                'Account' ,
                'Id',
                'Contacts' ,  // Child Relation
                'Name',		// Child Title Field
                'mailingState = \'FL\'',		// Filter
                'Id',		// Sort
                'Id,Name, mailingstreet,mailingState,mailingcity,mailingpostalcode,mailingcountry', // Display Fields
                'Map',
                'View' );
        system.debug('validateChild1Map:' + retData);
        system.assert( retData.mapMarkers.size() > 0 );

        Test.stopTest();
    }
    @isTest
    static  void TestWrongObject() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();
        List<Account> lsta = [select id, name from Account ];
        Account a = lsta[1];
        try {
            retData = vpDynProFormController.getGridData (a.Id ,  'Test 1', 'standard:account',
                    'AccountINVALID' ,
                    'Id',
                    null ,
                    'Name',
                    null,
                    null,
                    'Name',
                    'Tab',
                    'View' );
            system.debug('TestWrongObject:' + retData);
        }
        catch (Exception e)  {
            system.assert( retData.lstTabData.size() == 0 );

        }
        Test.stopTest();
    }

    @isTest
    static  void validateChild2List() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();
        List<Account> lsta = [select id, name from Account ];
        Account a = lsta[1];
        try {
            retData = vpDynProFormController.getGridData (a.Id, 'Test 5', 'standard:contact',
                    'Account',
                    'ParentId',            // Lookup Id
                    'ChildAccounts;Contacts',  // Child Relation
                    'Name',        // Child Title Field
                    ';mailingState <> ::Name and CreatedDate <> ::LastModifiedDate',        // Filter
                    '',        // Sort
                    'Id,Name,CreatedDate,Birthdate', // Display Fields
                    'Stack',
                    'Edit');
            system.debug('validateChild2List:' + retData);
        }
        catch (Exception e) {
            system.assert( retData.lstTabData.size() == 0 );
        }
        Test.stopTest();
    }


    @isTest
    static void otherTests() {
        vpDynProGridCols gc = new vpDynProGridCols('Created', 'CreatedDate','DATE', false);
        gc.wrapText = true;

        gc.typeAttributes = new vpDynProGridCols.tA();
        gc.cellAttributes = new vpDynProGridCols.cA();

        vpDynProGridCols.tA ta1 = new vpDynProGridCols.tA();
        ta1.currencyCode = 'USD';
        ta1.minimumFractionDigits = '1';
        ta1.maximumFractionDigits = '9';
        ta1.step = 'test';
        ta1.iconName = 'Test';
        ta1.menuAlignment = 'Left';

        vpDynProGridCols.rA ra1 = new vpDynProGridCols.rA();
        vpDynProGridCols.cA ca1 = new vpDynProGridCols.cA();
        ca1.iconName = 'Test';
        ca1.iconLabel = 'Test';
        ca1.iconPosition = 'Left';
        ca1.iconAlternativeText = 'Test2';

        vpDynProGridCols.lA la1 = new vpDynProGridCols.lA();
        la1.fieldName = 'Test';

        String s = vpDynProFormController.getIDFieldNames('Account');
        system.assert( s <> null );

    }

    static testMethod void validateCustomData() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();
        List<Account> lsta = [select id, name from Account ];
        Account a = lsta[1];

        Opportunity o = new Opportunity(Name = 'Test', AccountId = a.id, CloseDate = System.Today(), StageName = 'Planning');
        insert o;
        retData = vpDynProFormController.getGridData (a.Id ,
                'TestCase_validateCustomData',
                'standard:account',
                'Account' ,
                'Id',
                null ,
                'Name',
                null,
                null,
                'Name',
                'Grid',
                'View' );
        system.debug('validateCustomData:' + retData);
        system.assert( retData.lstTabData.size() > 0 );
        Test.stopTest();
    }

    @isTest
    static  void validatesaveGridData() {
        Test.startTest();
        List<vpDynProFormidData> idListData = new List<vpDynProFormidData>();

        Account a = [select id, name
        from Account Limit 1];
        List<Contact> lstCont = [select id, name, LastName, Email, Phone, LeadSource from Contact ];
        ZVP_vpDynPro_Setup__mdt setup = new ZVP_vpDynPro_Setup__mdt();
        vpDynProGridErrors returnErors = new vpDynProGridErrors();

        Map<id,Sobject> oldDatamap = new Map<id,Sobject> ();
        Map<Id,Sobject> updatedDatamap = new Map<Id,Sobject>();
        List<Sobject> draftValues = new List<Sobject> ();
        Integer index = 0;
        for (Contact c: lstCont){
            if ( index < 2)
                c.leadsource = 'abcd';

            if ( index < 10){
                c.LastName = c.Lastname + '-Test';
                c.leadsource = 'Web';
            }
            else
                    c.email = 'aa@bb@cc.com';

            updatedDatamap.put(c.id,c);
            index++;
        }

        returnErors = vpDynProFormController.savegridData ( lstCont,
                //  oldDatamap,
                updatedDatamap,
                //  draftValues,
                'Account',
                'Name',
                'LeadSource,Email,Phone',
                setup        );

        Test.stopTest();
    }
    @isTest
    static void testPicklist() {
        Test.startTest();
    List<String> ls = vpDynProFormController.getPickListValues('Contact', 'leadsource');
    Test.stopTest();
    }
@isTest
static void validateCurrentObjectPdf() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();
        List<Account> lsta = [select id, name from Account ];
        Account a = lsta[1];

        retData = vpDynProFormController.getGridData (a.Id ,
                'TestCase Test 1', 'standard:account',
                'Account' ,
                'Id',
                null ,
                'Name',
                null,
                null,
                'Name',
                'Pdf',
                'View' );
        system.debug('validateCurrentObject:' + retData);
        system.assert( retData.lstTabData.size() > 0 );
        Test.stopTest();
    }

    @isTest
static void tetdynProExtPdf() {

    Document document = new Document();
    document.AuthorId = UserInfo.getUserId();
    document.FolderId = UserInfo.getUserId();
    document.Name = 'Small Valpak Logo';
    insert document;

        Test.startTest();

        List<Account> lsta = [select id, name from Account Limit 1];
        Account a = lsta[0];

        PageReference pageRef = Page.vpDynProPdfVf;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('Id', a.id);
        ApexPages.currentPage().getParameters().put('renderType', 'Pdf');
        ApexPages.currentPage().getParameters().put('title', 'Test PDF');
        ApexPages.currentPage().getParameters().put('lookupField', 'Id');
        ApexPages.currentPage().getParameters().put('fieldsToDisplay', 'Name');
        ApexPages.currentPage().getParameters().put('ChildRecordTitleField', 'Name');
        ApexPages.currentPage().getParameters().put('mode', 'View');
        ApexPages.currentPage().getParameters().put('Style', 'Pdf');


        vpdynprovfExtController vpdynExt = new vpdynprovfExtController();
        
        Test.stopTest();
    }

    @isTest
    static  void TestTimer() {
        Test.startTest();
        vpDynProGridData retData = new vpDynProGridData();

        List<Account> lsta = [select id, name from Account ];
        Account a = lsta[1];

        retData = vpDynProFormController.getGridData (a.Id ,
                'Timer 1', 'standard:account',
                'Account' ,
                'Id',
                null ,
                'Name',
                null,
                null,
                'LastModifiedDate',
                'Timer',
                'View' );
        Test.stopTest();
    }

    
    @isTest
    static  void testmetadataCustom() {
        Test.startTest();

        //User u = [select id, name  from Account Limit 1];
        ZVP_vpDynPro_Setup__mdt setup = new ZVP_vpDynPro_Setup__mdt();
        setup.Label = 'Test CustomData';
        setup.ObjectName__c = 'User';
        setup.DeveloperName = 'UserLogin_on_User';
        setup.Custom_Apex_Data_Class__c = 'ZVP_dynpro_Custom_data';

        vpDynProGridData retData = new vpDynProGridData();


        retData = vpDynProFormController.getGridData (UserInfo.getUserId() ,
                'User Detail', 'standard:account',
                'User' ,
                'Id',
                null ,
                'UserId',
                null,
                null,
                'UserId',
                'Grid',
                'View' );

    }
    @isTest
    static  void testGeoGrid() {
        Test.startTest();
        vpDynProGeoLocation gl = new vpDynProGeoLocation();
        gl.City = 'Largo';
        gl.Street = '124 Main St';
        gl.PostalCode = '33771';
        gl.State = 'FL';
        gl.Country = 'USA';
        gl.Latitude = 1.000;
        gl.Longitude = 0.066;

        vpDynProGridErrors.GridError ge = new vpDynProGridErrors.GridError();
        ge.id = UserInfo.getUserId();
        ge.message = 'Test';
        ge.messages = new List<String>();
        ge.code = 'Test';
        ge.title = 'Test';

        String fname =vpDynProFormController.getFields('Account', 'type' );

        Test.stopTest();
    }

}