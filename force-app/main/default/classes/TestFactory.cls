//------------------------------------------------------------------------------
/*                          Class Document
1. Test Factory is Downloaded from Shared Resource from Git and Added required
    Valpak Help Classes to Support Testing
*/

/*                          Class History
SP93 - Download from Web and Added Valpak Classes
*/

//------------------------------------------------------------------------------

@isTest
public class TestFactory {

public static SObject createSObject(SObject sObj) {
    // Check what type of object we are creating and add any defaults that are needed.
    String objectName = String.valueOf(sObj.getSObjectType());
    // Construct the default values class. Salesforce doesn't allow '__' in class names
    String defaultClassName = 'TestFactory.' + objectName.replace('__c', '') + 'Defaults';
    // If there is a class that exists for the default values, then use them
    if (Type.forName(defaultClassName) != null) {
        sObj = createSObject(sObj, defaultClassName);
    }
    return sObj;
}

public static SObject createSObject(SObject sObj, String defaultClassName) {
    // Create an instance of the defaults class so we can get the Map of field defaults
    Type t = Type.forName(defaultClassName);
    if (t == null) {
        Throw new TestFactoryException('Invalid defaults class.');
    }
    FieldDefaults defaults = (FieldDefaults)t.newInstance();
    addFieldDefaults(sObj, defaults.getFieldDefaults());
    return sObj;
}

public static SObject[] createSObjectList(Sobject sObj, Integer numberOfObjects) {
    return createSObjectList(sObj, numberOfObjects, null);
}

public static SObject[] createSObjectList(Sobject sObj, Integer numberOfObjects, String defaultClassName) {
    SObject[] sObjs = new SObject[]{};
    SObject newObj;

    // Get one copy of the object
    if (defaultClassName == null) {
        newObj = createSObject(sObj);
    } else {
        newObj = createSObject(sObj, defaultClassName);
    }

    // Get the name field for the object
    String nameField = nameFieldMap.get(String.valueOf(sObj.getSObjectType()));
    if (nameField == null) {
        nameField = 'Name';
    }

    // Clone the object the number of times requested. Increment the name field so each record is unique
    for (Integer i = 0; i < numberOfObjects; i++) {
        SObject clonedSObj = newObj.clone(false, true);
        clonedSObj.put(nameField, (String)clonedSObj.get(nameField) + ' ' + i);
        sObjs.add(clonedSObj);
    }
    return sObjs; 
}

private static void addFieldDefaults(SObject sObj, Map<String, Object> defaults) {
    // Loop through the map of fields and if they are null on the object, fill them.
    for (String field : defaults.keySet()) {
        if (sObj.get(field) == null) {
            sObj.put(field, defaults.get(field));
        }
    }
}

// When we create a list of SObjects, we need to 
private static Map<String, String> nameFieldMap = new Map<String, String> {
    'Contact' => 'LastName',
    'Case' => 'Subject'
};

public class TestFactoryException extends Exception {}

// Use the FieldDefaults interface to set up values you want to default in for all objects.
public interface FieldDefaults {
    Map<String, Object> getFieldDefaults();
}

// To specify defaults for objects, use the naming convention [ObjectName]Defaults.
// For custom objects, omit the __c from the Object Name

public class AccountDefaults implements FieldDefaults{
    public Map<String, Object> getFieldDefaults() {
        return new Map<String, Object> {
            'Name' => 'Test Account'
        };
    }
}

public class ContactDefaults implements FieldDefaults{
    public Map<String, Object> getFieldDefaults() {
        return new Map<String, Object> {
            'FirstName' => 'First',
            'LastName' => 'Last'
        };
    }
}

public class OpportunityDefaults implements FieldDefaults{
    public Map<String, Object> getFieldDefaults() {
        return new Map<String, Object> {
            'Name' => 'Test Opportunity',
            'StageName' => 'Closed Won',
            'CloseDate' => System.today()
        };
    }
}

public class CaseDefaults implements FieldDefaults{
    public Map<String, Object> getFieldDefaults() {
        return new Map<String, Object> {
            'Subject' => 'Test Case'
        };
    }
}

// Create Franchise Account for Required Account Number 
public Static Account CreateFranchiseAccount(string AccountNumber)  {
    Account a = (Account)TestFactory.createSObject(new Account());
    a.Name = 'Valpak Of Test Franchise Account' + AccountNumber;
    a.ZVP_External_ID__c = '000000' + AccountNumber;
    a.AccountNumber = AccountNumber;
    a.ZVP_Primary_Contact__c = UserInfo.getUserId();
    a.ZVP_Franchise_Default_Owner__c = UserInfo.getUserId();
    a.type = 'Franchise';
    a.recordtypeId = Util.getRecordType('VP_Franchise');
    insert a;
    
    ZVP_Account_Control__c ac = [select id from ZVP_Account_Control__c
                            where ZVP_Account__c = :a.id ];
    a.ZVP_Account_Control__c = ac.id;
    update a;
    /*
    ZVP_Account_Control__c ac = (ZVP_Account_Control__c) TestFactory.createSObject(new ZVP_Account_Control__c());
    ac.ZVP_Account__c = a.id;
    ac.ZVP_External_ID__c = a.id;
    ac.ZVP_Opt_in_Approval_Process__c = true;
    insert ac;
*/
    Return a;
}

// Create Prospect Account for Franchise Business Record Type
public Static Account CreateFranchiseProspectAccount(Account Franchise,
            boolean save)  {
    Account a = (Account)TestFactory.createSObject(new Account());
    a.Name = 'Prospect Account' ;
    a.ZVP_Franchise__c = Franchise.id;
    a.type = 'Prospect';
    a.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
    a.phone = '8008887777';
    a.ZVP_Email__c = 'atest@yaya.com';
    a.BillingStreet = '1234 Main St';
    a.BillingCity = 'Largo';
    a.BillingState = 'FL';
    a.BillingPostalCode = '33773';
    a.BillingCountry = 'US';
    if ( save) insert a;
    
    Return a;
                            
}
    
// Create Client Account for Franchise Business Record Type
public Static Account CreateFranchiseClientAccount(Account Franchise, string extId,  
            boolean save)  {
    Account c1 = TestFactory.CreateFranchiseProspectAccount(Franchise,save);
    if ( save){
        c1.type = 'Client';
        c1.zvp_external_ID__c = extid;  
        Update c1;
    }
    
    Return c1;
                            
}
        
// Create Prospect Account for NS Business Record Type
public Static Account CreateNSProspectAccount(boolean save) {
    Account a1 = (Account)TestFactory.createSObject(new Account());

    a1.Name = 'NS Sold to Cust1';
    a1.Type = 'Prospect';
    a1.Description = 'This is Auto Number Test Case 1';
    a1.recordtypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
    a1.BillingStreet = 'Street1';
    a1.BillingCity = 'City1';
    a1.BillingState = 'State1';
    a1.BillingPostalCode = 'PostCode1';
    a1.BillingCountry = 'Country1';
    a1.ZVP_Email__c = 'anstest@yaya.com';
    a1.ZVP_Acct_Sales_Org_470__c = true;
    a1.ZVP_Acct_Sales_District__c = 'Marketing Related [MKTREL]';
    if (save) insert a1;
    
    return a1;                              
}
    




public Static Contact CreateFranchiseContact(Account a, boolean save)   {
    Contact c = (Contact)TestFactory.createSObject(new Contact());
    c.FirstName = 'Test First Name';
    c.LastName = 'Test Last Name';
    c.AccountId = a.id;
    c.Phone = '8887778888';
    c.Email = 'Francontact@yaya.com';
    c.MailingStreet = a.BillingStreet; 
    c.MailingCity = a.BillingCity;
    c.MailingState = a.BillingState;
    c.MailingPostalCode = a.BillingPostalCode;
    c.MailingCountry = a.BillingCountry;
    if (save) insert c;
    
    return c;
                            
}

public Static Contact CreateContact(Account a, boolean save)    {
    Contact c = (Contact)TestFactory.createSObject(new Contact());
    c.FirstName = 'Test First Name';
    c.LastName = 'Test Last Name';
    c.AccountId = a.id;
    c.Phone = '8887778888';
    c.Email = 'contact@yaya.com';
    if (save) insert c;
    
    return c;                       
}

public Static zvp_UserStaff__c CreateFranchiseUserStaff(Account Franchise,
                String staffID, boolean save)  {
    zvp_UserStaff__c us = (zvp_UserStaff__c)TestFactory.createSObject(new zvp_UserStaff__c());
    us.Name = Franchise.AccountNumber + staffID;
    us.ZVP_Account__c = Franchise.id;
    us.ZVP_User__c = UserInfo.getUserId();
    us.ZVP_Primary_ID__c = 'Y';
    us.ZVP_Staff_Position__c = 'Sales Representative[S]';
    us.ZVP_Active__c = true;
    if (save) insert us;
    
    return us;
                            
}
public Static zvp_UserStaff__c CreateFranchiseUserStaffForUser(Account Franchise,
                String staffID, User u, boolean save)  {
    zvp_UserStaff__c us = (zvp_UserStaff__c)TestFactory.createSObject(new zvp_UserStaff__c());
    us.Name = Franchise.AccountNumber + staffID;
    us.ZVP_Account__c = Franchise.id;
    us.ZVP_User__c = u.id;
    us.ZVP_Primary_ID__c = 'Y';
    us.ZVP_Active__c = true;
    if (save) insert us;
    
    return us;
                            
}

//@future
public Static void CreateUserandUserStaff(String Profile, string frannum, Id francid,
                                        String staffID) {
    User u =  TestFactory.getUser(Profile, false);
    u.firstname = 'Joe';
    u.lastname = 'Smith';
    insert u;
        
    zvp_UserStaff__c us = (zvp_UserStaff__c)TestFactory.createSObject(new zvp_UserStaff__c());
    us.Name = frannum + staffID;
    us.ZVP_Account__c = francid;
    us.ZVP_User__c = u.id;
    us.ZVP_Primary_ID__c = 'Y';
    us.ZVP_Active__c = true;
    insert us;
                                                
}
    
// Create Franchise Lead for Franchise Business Record Type
public Static Lead CreateFranchiseLead(Account Franchise, boolean save) {
    Lead l = (Lead)TestFactory.createSObject(new Lead());
    l.Company = 'Lead - Test' ;
    l.LastName = 'TestLastName';
    l.ZVP_Franchise__c = Franchise.id;
    l.leadSource = 'Other';
    l.recordtypeId = Util.getRecordType('ZVP_Franchise_Lead');
    l.phone = '7273993110';
    l.Email = 'aleadtest1@yaya.com';
    l.Street = '1234 Main Rd';
    l.City = 'Clearwater';
    l.State = 'FL';
    l.PostalCode = '33761';
    l.Country = 'US';
    if ( save ) insert l;
    
    Return l;
                            
}   

public Static User getUser(String Profile, boolean save)    {
//public Static void getUser(String Profile, boolean save)  {
    Profile p = [SELECT Id FROM Profile WHERE Name = :Profile]; 
User u = new User(Alias = ('UA' + Profile).replace(' ','').substring(0,7),
                Email= (Profile+'testuser@valpak.com').replace(' ',''), 
                EmailEncodingKey='UTF-8', 
                LastName='Testing' + Profile , 
                LanguageLocaleKey='en_US', 
                LocaleSidKey='en_US', 
                ProfileId = p.Id, 
                TimeZoneSidKey='America/Los_Angeles', 
                isactive = true,
                UserName=('testuser@vptest.com' + Profile ).replace(' ',''));   
    if ( save ) insert u;               
    return u;
                            
}
@future
public Static void CreateUser(String Profile)   {
//public Static void getUser(String Profile, boolean save)  {
    Profile p = [SELECT Id FROM Profile WHERE Name = :Profile]; 
    User u = new User(Alias = ('UA' + Profile).replace(' ','').substring(0,7),
                Email= (Profile + 'testuser2@valpak.com' ).replace(' ',''), 
        EmailEncodingKey='UTF-8', 
        LastName='Testing' + Profile , 
        LanguageLocaleKey='en_US', 
        LocaleSidKey='en_US', 
        ProfileId = p.Id, 
        TimeZoneSidKey='America/Los_Angeles', 
        isactive = true,
        UserName=('testuser2@vptest.com' + Profile ).replace(' ',''));  
        insert u;                                             
}

// Create National Lead for National Business Record Type
public Static Lead CreateNationalLead(boolean save) {
    Lead l = (Lead)TestFactory.createSObject(new Lead());
    l.Company = 'NS Lead - Test' ;
    l.LastName = 'TestLastName-NS';
    l.leadSource = 'Other';
    l.recordtypeId = Util.getRecordType('ZVP_National_Sales_Lead');
    l.phone = '7273993110';
    l.Email = 'nsleadtest1@yaya.com';
    l.Street = '1234 Main Rd';
    l.City = 'Clearwater';
    l.State = 'FL';
    l.PostalCode = '33761';
    l.Country = 'US';
    l.ZVP_Sales_Org_470_US__c = true;
    l.Status = 'Open';
    if ( save ) insert l;
    
    Return l;
                            
}

// Create National Oppt for National Business Record Type
public Static Opportunity CreateNationalOppt(Account a1, boolean save)  {
    Opportunity o = (Opportunity)TestFactory.createSObject(new Opportunity());
    o.Name = 'NS Oppt Test 1';
    o.RecordTypeId = 
            Util.getRecordType('ZVP_National_Sales_Opportunity'); 
    o.AccountId = a1.id;
    o.StageName = 'Planning';
    o.CloseDate =  date.valueof(datetime.now());
    o.ZVP_Opp_Sales_Org__c = '470';
    if ( save ) insert o;
    
    Return o;
                            
}
// NAIC Code
public Static ZVP_NAIC__c CreateNAIC(String Naiccode, boolean save) {
    ZVP_NAIC__c na = (ZVP_NAIC__c)TestFactory.createSObject(new ZVP_NAIC__c());
    na.Name = naiccode + ' Description';
    na.NAIC__c = Naiccode;
    na.ZVP_Category1__c = 'Other [8]';
    na.ZVP_Category2__c = 'Other [84]';
    na.ZVP_Category3__c = 'Other [71]';

    na.ZVP_Category1_ID__c = 1;
    na.ZVP_Category2_ID__c = 2;
    na.ZVP_Category3_ID__c = 3;
    na.ZVP_VIC_ID__c = 123;

    
    if (save) insert na;
    
    return na;
                            
}
// Create Catg1/Catg2 Mapping
public Static ZVP_CategoryMapping__c CreateCatgMap(Integer radius , boolean save)   {
    ZVP_CategoryMapping__c cm = new ZVP_CategoryMapping__c();
    cm.name = 'Test';
    cm.ZVP_Category1__c = 'Other[8]';
    cm.ZVP_Category2__c = 'Other[84]';
 //   cm.ZVP_MapExpress_Raduis__c = radius;
    if (save) insert cm;
    
    return cm;
                
}

// Order
public Static Order__c CreateOrder(Account a1, boolean save)    {
    Order__c ord = (Order__c)TestFactory.createSObject(new Order__c());

    ord.Name = '123456789';
    ord.ZVP_Account__c = a1.id;
    ord.ZVP_Earliest_Delivery_Date__c = system.Today();
    ord.ZVP_Bill_Date__c = system.Today();
    ord.ZVP_Bill_Job__c = '616616';
    ord.ZVP_Distribution_Qty__c = 90000;
    ord.ZVP_Bulk_Qty__c = 10000;
    ord.ZVP_Description__c = 'Test Unit 1';
    ord.ZVP_External_Order_ID__c = ord.name;
    ord.ZVP_Graphic_Status__c = 'RFO';
    ord.ZVP_Mailing_Program__c = 'Standard Printing Price [02]';
    ord.ZVP_Order_Qty__c = 100000;
    ord.ZVP_Order_Status__c = 'Approved';
    ord.ZVP_Print_And_Hold_Flag__c = false;
    ord.ZVP_Product__c = 'CP44';
    ord.ZVP_Proof_URL__c = 'https://www.insidevalpak.com/pdfs/123456789_final.pdf';
    
    
    if (save) insert ord;
    
    return ord;
                            
}
// Valpak Custom Settings   
public Static Valpak__c setValpakConfig(){
    Valpak__c   vpConfig;
    vpConfig = Valpak__c.getOrgDefaults() ;  
    vpConfig.Valpak_Server_URL__c = 'url Test';
    vpConfig.Web_Service_Username__c = 'user';
    vpConfig.Web_Service_Password__c = 'pwd';
    vpConfig.Freeze_Email_cc__c = 'a@b.com';
    vpConfig.SalesforceCRM_Email__c = 'p@q.com';
    upsert vpConfig;
    return vpConfig;
    


}   
public Static Valpak_Pardot_Lead_Source__c setPardotLeadSrcMap(){
    Valpak_Pardot_Lead_Source__c cslsm = new Valpak_Pardot_Lead_Source__c();
    cslsm.name = 'FHP Home Page';
    cslsm.Data_Load_Id__c = 'FHP';
    cslsm.Lead_Source__c = 'FHP Web';
    cslsm.Record_Type_Name__c = 'ZVP_Franchise_Lead';
    upsert cslsm;
    return cslsm;

}


public Static ZVP_FranchiseNTA__c CreateFranchsieNTA(Account fran, 
                                        String nta, boolean save)   {
        
    ZVP_FranchiseNTA__c fn = (ZVP_FranchiseNTA__c)TestFactory.createSObject(new ZVP_FranchiseNTA__c());
    fn.name = fran.AccountNumber + '-' + nta;
    fn.ZVP_Franchise__c = fran.id;
    fn.ZVP_NTA__c = nta;
    fn.ZVP_PrimaryZip__c = '33773';
    fn.ZVP_Active__c = true;
    if (save) {
        insert fn;
        ZVP_Franchise_NTA_Route__c fnr = (ZVP_Franchise_NTA_Route__c)TestFactory.createSObject(new ZVP_Franchise_NTA_Route__c());
        fnr.ZVP_FranchiseNTA__c = fn.id;
        fnr.ZVP_Carrier_Route__c = 'R001';
        fnr.ZVP_ZIP_Code__c = '33773';
        insert fnr;
    }
    return fn;                                      
}
// Order
public Static ZVP_Job__c Createjob(Account a1, String jobid , boolean save) {
    ZVP_Job__c j = (ZVP_Job__c)TestFactory.createSObject(new ZVP_Job__c());

    j.Name = jobid;
    j.zvp_maildate__c = system.today();
    if (save) insert j;
    
    return j;
                            
}   
//-----------------------------------------------------------------------------//
// Test Setup Data
public static void SetupTestData(){
// Setup Test Data for , so can be reused for many Test Cases    



Valpak__c vc =  TestFactory.setValpakConfig();
Valpak_Pardot_Lead_Source__c pls = TestFactory.setPardotLeadSrcMap();

Account f = TestFactory.CreateFranchiseAccount('9999');

Schema.DescribeFieldResult fieldResult = Lead.LeadSource.getDescribe();
List<Schema.PicklistEntry> lsrc = fieldResult.getPicklistValues();
system.debug(lsrc);

// Create Lead Source for Each Lead
    
List<Lead> lstLeads = new List<Lead>();
Integer i = -1;
for ( Schema.PicklistEntry ls : lsrc ){
    i++;
    
    Lead l = TestFactory.CreateFranchiseLead(f, false);
    l.Leadsource = ls.getValue();
    l.Company = l.Company + i; 
    l.LastName = l.LastName + i;
    l.Phone = i + l.Phone ;
    l.Email = i + l.Email ;
    l.street = i + l.street ;
    lstLeads.add(l);
}
insert lstLeads;

// Create Prospect  and Client 
Account fp = TestFactory.CreateFranchiseProspectAccount(f, true);
Contact fpc1 = TestFactory.CreateFranchiseContact(fp,true);

Account fc = TestFactory.CreateFranchiseClientAccount(f, '999901234', true);
Contact fcc1 = TestFactory.CreateFranchiseContact(fc,true);

// Create Franchise Queue and Assign to Lead
Group testGroup = new Group(Name = '9999 Queue', Type = 'Queue');
    insert testGroup;

    QueueSobject testQueue = new QueueSObject(QueueId = testGroup.Id, SobjectType = 'Lead');
    
    System.runAs(new User(Id = UserInfo.getUserId())) {   
            insert testQueue;
    }

// Create Telemarketing Queue
Group testGroup2 = new Group(Name = 'Tele Queue', Type = 'Queue');
    insert testGroup2;

    QueueSobject testQueue2 = new QueueSObject(QueueId = testGroup2.Id, SobjectType = 'Lead');
    
    System.runAs(new User(Id = UserInfo.getUserId())) {   
            insert testQueue2;
    }

// Create User Staff Ids
    zvp_UserStaff__c us1 =  TestFactory.CreateFranchiseUserStaff(f, '0011',true);

     User u = [ Select Id, name, AccountId from User where IsActive = True
                                and Alias = 'SFINT' Limit 1];

    zvp_UserStaff__c us2 =  TestFactory.CreateFranchiseUserStaffForUser(f, '0012', u, true);
    

}       // Setup Test Data

//-----------------------------------------------------------------------------//
// Test Setup Data
    public static void Setup_NS_TestData() {

        List<Valpak_Record_Type_Mapping__c> rtypemaps = new LIst<Valpak_Record_Type_Mapping__c>();
        rtypemaps.add( new Valpak_Record_Type_Mapping__c (
                Name = 'Map1',
                From_Record_Type_name__c = 'ZVP_National_Sales_Lead',
                Target_Object_Name__c = 'ACCOUNT',
                To_Record_Type_Name__c = 'ZVP_National_Sales_Business_Account' ) );
        rtypemaps.add( new Valpak_Record_Type_Mapping__c (
                Name = 'Map2',
                From_Record_Type_name__c = 'ZVP_National_Sales_Lead',
                Target_Object_Name__c = 'OPPORTUNITY',
                To_Record_Type_Name__c = 'ZVP_National_Sales_Opportunity' ) );
        insert rtypemaps;

        Valpak_NumberRange__c vpConfigNR  = new Valpak_NumberRange__c();
        vpConfigNR.Name = 'NS_OPPORTUNITY_NUMBER';
        vpConfigNR.NR_Current_Number__c = 2000;
        upsert vpConfigNR;
        Valpak_NumberRange__c vpConfigNR2  = new Valpak_NumberRange__c();
        vpConfigNR2.Name = 'NS_ACCOUNT_NUMBER';
        vpConfigNR2.NR_Current_Number__c = 1000;
        upsert vpConfigNR2;

        // to use SeeAllData=true, so this is a big improvement
        Id pricebookId = Test.getStandardPricebookId();

//Create your product
        Product2 prod = new Product2(
                Name = 'Single Panel Insert 2 Sided',
                ProductCode = 'CP44',
                isActive = true,
                CanUseQuantitySchedule = true,
                CanUseRevenueSchedule = true
        );
        insert prod;

//Create your pricebook entry
        PricebookEntry pbEntry = new PricebookEntry(
                Pricebook2Id = pricebookId,
                Product2Id = prod.Id,
                UnitPrice = 100.00,
                IsActive = true
        );
        insert pbEntry;


        Account a1 = New Account();
        a1.Name = 'NS Sold to Cust1';
        a1.Type = 'Prospect';
        a1.Description = 'This is Auto Number Test Case 1';
        a1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
        a1.BillingStreet = 'Street1';
        a1.BillingCity = 'City1';
        a1.BillingState = 'State1';
        a1.BillingPostalCode = 'PostCode1';
        a1.BillingCountry = 'Country1';
        a1.ZVP_Acct_Sales_Org_470__c = true;
        a1.ZVP_Acct_Sales_District__c = 'Marketing Related [MKTREL]';
        insert a1;
        a1.type = 'Sold-to Party';
        update a1;
        System.debug('Account ID:' + a1.id);


    // Create NS Oppt
        Opportunity o1 = New Opportunity();
        o1.Name = 'NS Oppt Test 1';
        o1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Opportunity');
        o1.AccountId = a1.id;
        o1.StageName = 'Planning';
        o1.CloseDate =  date.valueof(datetime.now());
        o1.ZVP_Opp_Sales_Org__c = '470';
        insert o1;

        // Add Oppt Lines

        OpportunityLineItem o1L1 = new OpportunityLineItem(
                OpportunityId = o1.Id,
                Quantity=100,
                ZVP_UoM__c = '/M',
                TotalPrice = 0,
                ZVP_Print_Price__c = 3,
                ZVP_Insert_Price__c = 2,
                PricebookEntryId = pbEntry.Id);
        insert o1L1;

        // Add Sch Lines
        List<OpportunityLineItemSchedule> olsl2 = new List<OpportunityLineItemSchedule>();

        OpportunityLineItemSchedule o12s1 = new OpportunityLineItemSchedule(
                ScheduleDate = datetime.now().date() ,
                Quantity = 10,
                Revenue = 100,
                Type = 'Both',
                OpportunityLineItemId = o1L1.Id );
        olsl2.add(o12s1);


        OpportunityLineItemSchedule o12s2 = new OpportunityLineItemSchedule(
                ScheduleDate = datetime.now().date().addDays(30),
                Quantity = 20,
                Revenue = 200,
                Type = 'Both',
                OpportunityLineItemId = o1L1.Id );
        olsl2.add(o12s2);


        Insert olsl2;
    }

    public static void CreateNewProduct(String pcode, String pFamily ){
        //Create Product
        Product2 pro = new Product2(Name = pcode + '-Name', Family = pFamily,
                                    ProductCode = pFamily, 
                                    
                                    ZVP_External_ID__c = pcode);
        Insert pro;
        PricebookEntry pbe1 = new PricebookEntry(Pricebook2id=Test.getStandardPricebookId(),
                Product2id=pro.ID, isActive=true, CurrencyIsoCode='USD', unitPrice=1);
        insert pbe1;
        /*
        //Instantiate the Pricebook2 record with StandardPricebookId
        Pricebook2 standardPricebook = new Pricebook2(
            Id = Test.getStandardPricebookId(),
            IsActive = true
        );
        
        //Execute an update DML on the Pricebook2 record, to make IsStandard to true
        upsert standardPricebook;
        */
    }
}