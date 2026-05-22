@IsTest
private class FlowUtilsTest {

    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
    }
    
    @IsTest
    static void testValidIndex() {
  
        Account franchiseAccount = [SELECT Id, OwnerId FROM Account WHERE Type = 'Franchise'];
        
        //insert additional account
        Account a2 = new Account();
        a2.Name = 'Test Account 2';
        a2.ZVP_Franchise__c = franchiseAccount.Id;
        a2.type = 'Client';
        a2.zvp_external_id__c = '999901235';
        a2.BillingCity = 'Clearwater';
        a2.BillingCountry = 'US';
        a2.BillingPostalCode = '19064';
        a2.BillingState = 'PA';
        a2.BillingStreet = '817 W. Clearwater Rd';
        a2.Fax = '(610) 543-4080';
        a2.Industry = 'Media';
        a2.OwnerId = franchiseAccount.OwnerId;
        a2.Phone = '(610) 325-3537';
        a2.ZVP_VIC_Category1__c = 'Dining / Food / Beverage [2]';
        a2.ZVP_VIC_Category2__c = 'Beer, Wine, Liquor [16]';
        a2.ZVP_Status__c = 'Active';
        a2.ZVP_Account_Status__c = 'Active Business';
        a2.ZVP_Franchise_Status__c = 'Others';
        insert a2;

		List<Account> acctList = new list<Account>([Select Id FROM Account WHERE type <> 'Franchise']);
        List<sObject> sObjectList = acctList;
        // Build request
        FlowUtils.Request req = new FlowUtils.Request();
        req.records = sObjectList;
        req.index = 1; // Should return a2 (0-based)

        List<FlowUtils.Response> result =
            FlowUtils.getByIndex(new List<FlowUtils.Request>{req});

        System.assertEquals(1, result.size(), 'One response should be returned');
        System.assertNotEquals(null, result[0].record, 'Record should not be null');
        System.assertEquals(a2.Id, result[0].record.Id, 'Should return second record');
    }

    @IsTest
    static void testIndexOutOfBounds() {

        List<Account> acctList = new list<Account>([Select Id FROM Account WHERE type <> 'Franchise']);
        List<sObject> sObjectList = acctList;
        
        FlowUtils.Request req = new FlowUtils.Request();
        req.records = sObjectList;
        req.index = 5;  // Out of bounds

        List<FlowUtils.Response> result =
            FlowUtils.getByIndex(new List<FlowUtils.Request>{req});

        System.assertEquals(1, result.size());
        System.assertEquals(null, result[0].record, 'Record should be null for invalid index');
    }

    @IsTest
    static void testNegativeIndex() {
        List<Account> acctList = new list<Account>([Select Id FROM Account WHERE type <> 'Franchise']);
        List<sObject> sObjectList = acctList;

        FlowUtils.Request req = new FlowUtils.Request();
        req.records = sObjectList;
        req.index = -1; // Invalid

        List<FlowUtils.Response> result =
            FlowUtils.getByIndex(new List<FlowUtils.Request>{req});

        System.assertEquals(null, result[0].record, 'Negative index should return null record');
    }

    @IsTest
    static void testNullRecordList() {
        FlowUtils.Request req = new FlowUtils.Request();
        req.records = null;
        req.index = 0;

        List<FlowUtils.Response> result =
            FlowUtils.getByIndex(new List<FlowUtils.Request>{req});

        System.assertEquals(null, result[0].record, 'Null records list should return null record');
    }

    @IsTest
    static void testNullIndex() {
        List<Account> acctList = new list<Account>([Select Id FROM Account WHERE type <> 'Franchise']);
        List<sObject> sObjectList = acctList;

        FlowUtils.Request req = new FlowUtils.Request();
        req.records = sObjectList;
        req.index = null;

        List<FlowUtils.Response> result =
            FlowUtils.getByIndex(new List<FlowUtils.Request>{req});

        System.assertEquals(null, result[0].record, 'Null index should return null record');
    }
}