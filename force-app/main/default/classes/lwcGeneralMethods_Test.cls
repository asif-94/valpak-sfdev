@IsTest
private class lwcGeneralMethods_Test {
    @TestSetup
    static void setup() {
        Test.startTest();
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        ZVP_UserStaff__c UserStaff = TestFactory.CreateFranchiseUserStaff(f1,'0022',true);

        Test.stopTest();
    }

    @IsTest
    static void testgetFranchises() {

        Test.startTest();

        List<Account> acts =  lwcGeneralMethods.getFranchiseList(null);
        Test.stopTest();
    }

    @IsTest
    static void testgetFranchises2() {

        Test.startTest();

        List<Account> acts =  lwcGeneralMethods.getFranchiseList('USERSTAFF');
        Test.stopTest();
    }
    @IsTest
    static void testgetFranchises3() {

        Test.startTest();

        List<Account> acts =  lwcGeneralMethods.getFranchiseList('SELLERS');
        Test.stopTest();
    }

    @IsTest
    static void testgetUserSTaffList() {

        Test.startTest();
        Account f = [ Select id, Name from Account where type = 'Franchise' Limit 1];
        List<ZVP_UserStaff__c> lstusf =  lwcGeneralMethods.getUserSTaffList(f.id, true, false);

        Test.stopTest();
    }
    @IsTest
    static void testgetPicklist() {

        Test.startTest();

        sObject sObj = TestFactory.createSObject(new Account());

        List<lwcGeneralMethods.FetchValueWrapper> lsrpkl = lwcGeneralMethods.fetchPickListValue(sObj, 'type');

        Test.stopTest();
    }
    @IsTest
    static void testGeneral() {

        Test.startTest();
        try{
        List<SObject> lstobj =  lwcGeneralMethods.queryData('select id, Name from User limit 5', UserInfo.getUserId());
    
        List<SObject> lstdata =  lwcGeneralMethods.selectData('User', 'User', 'Id' , UserInfo.getUserId(),'Name', '');

        Id  repid = lwcGeneralMethods.getReportIdByName('test' );       // Raise Error All Times

        }
        catch(Exception e) {
            
        }
        Test.stopTest();
    }
    @IsTest
    static void testInHomeDates() {
        Test.startTest();
        try {
            List<lwcGeneralMethods.inHomeDates> lstingDate =  lwcGeneralMethods.getInhomeDates(system.today(), 10);
    
    } catch(Exception e) {
        System.debug('An exception occurred: ' + e.getMessage());
    } finally {
        
    }
        Test.stopTest();
    }

    @IsTest
    static void testOthers() {
        Test.startTest();

        Account fran = [ select id, name, AccountNumber from Account where type = 'Franchise' limit 1];
        TestFactory.CreateFranchiseUserStaff(fran, '1234', true);

        lwcWithoutSecurityGeneralMethods cont = new lwcWithoutSecurityGeneralMethods();
        ZVP_UserStaff__c usf = lwcWithoutSecurityGeneralMethods.readUserStaffrecord([Select Id from ZVP_UserStaff__c Limit 1 ]?.id);
        Test.stopTest();
    }
    
}