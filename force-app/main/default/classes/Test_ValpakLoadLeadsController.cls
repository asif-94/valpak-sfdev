@isTest 
public class Test_ValpakLoadLeadsController {

static testMethod void myUnitTest1() {

Test.startTest(); 

    Account f1 = TestFactory.CreateFranchiseAccount('9999');
    ZVP_NAIC__c n1 = TestFactory.CreateNAIC('44831',true);

    ValpakLoadLeadsController cntr = new ValpakLoadLeadsController();
    cntr.getinputLead();  
    cntr.inputLead.ZVP_franchise__c = f1.id;
    cntr.inputLead.OwnerId = UserInfo.getUserId();
    cntr.rdOwnerOptionVal = '2';    // MySelf
     list<SelectOption> ls = cntr.getrdOwnerOptions();
    cntr.csvNameString = 'myUnitTest1.csv';
    cntr.OwnerOptSet();

    String blobCreator = 'Company Name,Address,City Name,State Code,Zip ' + 'Code,Country,Carrier ' + 'Route,FirstName,LastName,Phone,Mobile,Fax,Email,Web ' + 'Site,Description,Franchise ID,Title,NAIC Code,Category,Subcategory' +
       'Email Checker Status,Email Checker Reason' +
      '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead,9999,Manager,44831,,,,' ;

    cntr.csvFileBody = blob.valueof(blobCreator);
    cntr.csvAsString = 'c:\Test\Test.csv';


    cntr.importLeadsFromCSVFile();
    cntr.step1();
    cntr.step2();
    cntr.LoadLeadData_inBkgJob();
    cntr.cancel();

     
    
Test.stopTest();
}   // Test 1



static testMethod void myUnitTestErrFile() {

Test.startTest(); 

    Account f1 = TestFactory.CreateFranchiseAccount('9999');

    ValpakLoadLeadsController cntr = new ValpakLoadLeadsController();
    cntr.getinputLead();  
    cntr.inputLead.ZVP_franchise__c = f1.id;
    cntr.inputLead.OwnerId = UserInfo.getUserId();

    cntr.OwnerOptSet();

    String blobCreator = 'Company Name,Address,City Name,State Code,Zip ' + 'Code,Country,Carrier ' + 'Route,FirstName,LastName,Phone,Mobile,Fax,Email,Web ' + 'Site,Description,Franchise ID,Title,NAIC Code,Category,Subcategory' +
        'Email Checker Status,Email Checker Reason' +
         '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead,9999,Manager,44831,,,,' ;
    cntr.csvFileBody = blob.valueof(blobCreator);
    cntr.csvAsString = 'c:\Test\Test.txt';      // ERROR

    cntr.importLeadsFromCSVFile();
    cntr.step1();
    cntr.step2();
    cntr.cancel();

     
    
Test.stopTest();
}   // Test 2


static testMethod void myUnitTestOther() {

Test.startTest(); 

    Account f1 = TestFactory.CreateFranchiseAccount('9999');
    ZVP_NAIC__c n1 = TestFactory.CreateNAIC('44831', true);

    Group testGroup = new Group(Name='x9999-test group', type='Queue');
    insert testGroup;

    ValpakLoadLeadsController cntr = new ValpakLoadLeadsController();
    cntr.getinputLead();  
    cntr.inputLead.ZVP_franchise__c = f1.id;
    cntr.inputLead.OwnerId = UserInfo.getUserId();
    cntr.rdOwnerOptionVal = '3';    // Other
    cntr.OwnerOptSet();

    String blobCreator = 'Company Name,Address,City Name,State Code,Zip ' + 'Code,Country,Carrier ' + 'Route,FirstName,LastName,Phone,Mobile,Fax,Email,Web ' + 'Site,Description,Franchise ID,Title,NAIC Code,Category,Subcategory' +
        'Email Checker Status,Email Checker Reason' +
      '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead1,9999,Manager,44831,,,,' +
     '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead2,9999,Manager,N/A,,,,' ;

    cntr.csvFileBody = blob.valueof(blobCreator);
    cntr.csvAsString = 'c:\Test\Test.csv';

    cntr.importLeadsFromCSVFile();
    cntr.step1();
    cntr.step2();
    cntr.cancel();

    List<ValpakLoadLeadsController.imp_file_Data> el = 
                    cntr.getErrleadlist();
    
    cntr.LoadLeadData_inBkgJob();
    cntr.LoadLeadData_inBkgJob();       // Call 2 Time to Test Erros in Batch

Test.stopTest();
}   // Test 3


static testMethod void myUnitTestOther2() {

Test.startTest(); 

    Account f1 = TestFactory.CreateFranchiseAccount('9999');
    ZVP_NAIC__c n1 = TestFactory.CreateNAIC('44831', true);

    Group testGroup = new Group(Name='x9999-test group', type='Queue');
    insert testGroup;

    ValpakLoadLeadsController cntr = new ValpakLoadLeadsController();
    cntr.getinputLead();  
    cntr.inputLead.ZVP_franchise__c = f1.id;
    cntr.inputLead.OwnerId = testGroup.id;      // Group ID
    cntr.rdOwnerOptionVal = '3';    // Other/Grp
    cntr.OwnerOptSet();


    String blobCreator = 'Company Name,Address,City Name,State Code,Zip ' + 'Code,Country,Carrier ' + 'Route,FirstName,LastName,Phone,Mobile,Fax,Email,Web ' + 'Site,Description,Franchise ID,Title,NAIC Code,Category,Subcategory' +
        'Email Checker Status,Email Checker Reason' +
      '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead1,9999,Manager,44831,,,,' +
     '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead2,9999,Manager,N/A,,,,' ;

    cntr.csvFileBody = blob.valueof(blobCreator);
    cntr.csvAsString = 'c:\Test\Test.csv';

    cntr.importLeadsFromCSVFile();
    cntr.step1();
    cntr.step2();
    cntr.cancel();

    List<ValpakLoadLeadsController.imp_file_Data> el = 
                    cntr.getErrleadlist();
    


Test.stopTest();
}   // Test 3.2

static testMethod void myUnitTestQueue() {

Test.startTest(); 

    Account f1 = TestFactory.CreateFranchiseAccount('9999');
    ZVP_NAIC__c n1 = TestFactory.CreateNAIC('44831', true);

    Group testGroup = new Group(Name='x9999-test group', type='Queue');
    insert testGroup;

    ValpakLoadLeadsController cntr = new ValpakLoadLeadsController();
    cntr.getinputLead();  
    cntr.inputLead.ZVP_franchise__c = f1.id;
    cntr.inputLead.OwnerId = UserInfo.getUserId();
    cntr.rdOwnerOptionVal = '1';    // Queue
    cntr.OwnerOptSet();

// Error Data Validations
    String blobCreator = 'Company Name,Address,City Name,State Code,Zip ' + 'Code,Country,Carrier ' + 'Route,FirstName,LastName,Phone,Mobile,Fax,Email,Web ' + 'Site,Description,Franchise ID,Title,NAIC Code,Category,Subcategory' +
        'Email Checker Status,Email Checker Reason' +
      '\r\n' +
      ',142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead1,,Manager,44831,,,,' +
     '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest.comx,www.yayatest.com, ' + 
               'Adi Test Lead2,9990,Manager,N/A,,,,' ;

    cntr.csvFileBody = blob.valueof(blobCreator);
    cntr.csvAsString = 'c:\Test\Test.csv';

    cntr.importLeadsFromCSVFile();
    cntr.step1();
    cntr.step2();
    cntr.cancel();

    List<ValpakLoadLeadsController.imp_file_Data> el = 
                    cntr.getErrleadlist();
    


Test.stopTest();
}   // Test 4


static testMethod void myUnitTestUpdateBadStatus() {

Test.startTest(); 

    Account f1 = TestFactory.CreateFranchiseAccount('9999');
    ZVP_NAIC__c n1 = TestFactory.CreateNAIC('44831', true);
    Lead l1 = TestFactory.CreateFranchiseLead(f1,false);
    l1.Email = 'abcd@yayatest1.comx';
    insert l1;
    Lead l2 = TestFactory.CreateFranchiseLead(f1,false);
    l2.company = 'Company 2';
    l2.phone = '083272087';
    l2.Email = 'abcd2@yayatest2.comx';
    insert l2;

    Group testGroup = new Group(Name='x9999-test group', type='Queue');
    insert testGroup;

    ValpakLoadLeadsController cntr = new ValpakLoadLeadsController();
    cntr.getinputLead();  
    cntr.inputLead.ZVP_franchise__c = f1.id;
    cntr.inputLead.OwnerId = UserInfo.getUserId();
    cntr.rdOwnerOptionVal = '1';    // Queue
    cntr.OwnerOptSet();
    cntr.isUpdateLeads = true;              // Update leads Status

// Error Data Validations
    String blobCreator = 'Company Name,Address,City Name,State Code,Zip ' + 'Code,Country,Carrier ' + 'Route,FirstName,LastName,Phone,Mobile,Fax,Email,Web ' + 'Site,Description,Franchise ID,Title,NAIC Code,Category,Subcategory' +
        'Email Checker Status,Email Checker Reason' +
      '\r\n' +
      ',142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,,9854479039,349446833' +  ',32786213876,abcd@yayatest1.comx,www.yayatest.com, ' + 
               'Adi Test Lead1,,Manager,44831,,,bad,This is Bad Email' +
     '\r\n' +
      'BILLS JEWELERS,142 LAURA DR STE C,THIBODAUX,LA,70301,US, ' + 'C001,BILL,GEORGE,9854479039,349446833' +  ',32786213876,abcd@yayatest2.comx,www.yayatest.com, ' + 
               'Adi Test Lead2,9990,Manager,N/A,,,Ok,' ;

    cntr.csvFileBody = blob.valueof(blobCreator);
    cntr.csvAsString = 'c:\Test\Test.csv';

    cntr.importLeadsFromCSVFile();
    cntr.LoadLeadData_inBkgJob();
    cntr.step1();
    cntr.step2();
    cntr.cancel();

    List<ValpakLoadLeadsController.imp_file_Data> el = 
                    cntr.getErrleadlist();
    


Test.stopTest();
}   // Test 5

 }