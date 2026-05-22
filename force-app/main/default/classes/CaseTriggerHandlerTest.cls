@isTest
public class  CaseTriggerHandlerTest { 
    @TestSetup
    static void setup() {

        Test.startTest();

        TestFactory.CreateNewProduct('SOLO4X6SA','Solo');

        Account fran = TestFactory.CreateFranchiseAccount('9999');
        fran.ZVP_Quote_Price_Book__c = Test.getStandardPricebookId();
        fran.ZVP_Open_Account_Sharing__c = true;
        update fran;
        Account pros = TestFactory.CreateFranchiseClientAccount(fran, '99990123', true);

        Group g = new group();
        g.Name = '9999-Programmatic Share';
        
        insert g;
        
        Test.stopTest();
    }

    @IsTest
    public static void testCaseCreation() {

        Account pros = [select Id, Name from Account where type = 'Client' Limit 1];

        Test.startTest();

        Case c = New Case();
        c.RecordTypeId =  Util.getRecordType('ZVP_AD_Request_Record_Type');
        c.Subject = 'Test 1';
        c.Description = 'Test Desc';
        c.type = 'Sales';
        c.ZVP_Material_Codes__c =  'SOLO4X6SA';
        c.AccountId = pros.id;
        insert c;

        Test.stopTest();
    }
    
    @IsTest
    public static void testCaseUpdate() {

        Account pros = [select Id, Name from Account where type = 'Client' Limit 1];

        Test.startTest();

        Case c = New Case();
        c.RecordTypeId =  Util.getRecordType('ZVP_AD_Request_Record_Type');
        c.Subject = 'Test 1';
        c.Description = 'Test Desc';
        c.type = 'Sales';
        c.ZVP_Material_Codes__c =  'SOLO4X6SA';
        c.AccountId = pros.id;
        insert c;

        c.ZVP_Other__c = 'Notes';
        c.Status = 'Working';
        update c;
        
        Test.stopTest();
    }    
    
    @IsTest
    public static void testCaseError() {

        Account pros = [select Id, Name from Account where type = 'Client' Limit 1];

        Test.startTest();

        Case c = New Case();
        c.RecordTypeId =  Util.getRecordType('ZVP_AD_Request_Record_Type');
        c.Subject = 'Test 1';
        c.Description = 'Test Desc';
        c.type = 'Sales';
        c.ZVP_Material_Codes__c =  'SOLO4X6TA';
        c.AccountId = pros.id;
        try {
            insert c;

        }
        catch(DmlException e) {
            System.debug('The following exception has occurred: ' + e.getMessage());
        }


        Test.stopTest();
    }
    
        @IsTest
    public static void testCaseShare() {

        Account pros = [select Id, Name from Account where type = 'Client' Limit 1];

        Test.startTest();

        Case c = New Case();
        c.RecordTypeId =  Util.getRecordType('ZVP_Franchise_Operations');
        c.Subject = 'Test 1';
        c.Description = 'Test Desc';
        c.type = 'Manual Supplements';
        c.AccountId = pros.id;
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        try {
            insert c;

        }
        catch(DmlException e) {
            System.debug('The following exception has occurred: ' + e.getMessage());
        }


        List<CaseShare> cs = new list<CaseShare>([SELECT ID FROM CaseShare WHERE CaseId =: c.Id AND UserOrGroup.Name like '%Program%']);
        System.assert(cs.size()>0);
        Test.stopTest();
    }

    @IsTest
    public static void testCaseShareRemove() {

        Account pros = [select Id, Name from Account where type = 'Client' Limit 1];

        Test.startTest();

        Case c = New Case();
        c.RecordTypeId =  Util.getRecordType('ZVP_Franchise_Operations');
        c.Subject = 'Test 1';
        c.Description = 'Test Desc';
        c.type = 'Manual Supplements';
        c.AccountId = pros.id;
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        try {
            insert c;
            c.type = 'Commissions';
            update c;

        }
        catch(DmlException e) {
            System.debug('The following exception has occurred: ' + e.getMessage());
        }


    
    }


}