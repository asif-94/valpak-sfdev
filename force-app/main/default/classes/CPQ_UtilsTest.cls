/**
 * @author Austin Turner
 * austin.turner@atginfo.com
 *
 */

@isTest
private class CPQ_UtilsTest {

    private static List<Account> createTestAccounts() {
        List<Account> accounts = new List<Account>();
        accounts.add(CPQ_TestUtils.createFranchiseAccount(false));
        accounts.add(CPQ_TestUtils.createFranchiseAccount(false));
        accounts.add(CPQ_TestUtils.createFranchiseAccount(false));

        accounts[0].Name = '1';
        accounts[1].Name = '2';
        accounts[2].Name = '3';

        insert accounts;
        return accounts;
    }

    @isTest static void getIdSetFromList() {
        List<Account> accounts = createTestAccounts();
        Set<Id> accountIds = CPQ_Utils.getIdSetFromList(accounts, 'Id');
        System.assertEquals(3, accountIds.size());
    }

    @isTest static void getStringSetFromList() {
        List<Account> accounts = createTestAccounts();
        Set<String> accountIds = CPQ_Utils.getStringSetFromList(accounts, 'Name');
        System.assertEquals(3, accountIds.size());

        System.assert(accountIds.contains('1'));
        System.assert(accountIds.contains('2'));
        System.assert(accountIds.contains('3'));
    }

    @isTest static void getMapFromSObjectListProp() {
        List<Account> accounts = createTestAccounts();
        Map<String, String> accountMap = CPQ_Utils.getMapFromSObjectListProp(accounts, 'Id', 'Name');

        System.assertEquals(accounts[0].Name, accountMap.get(accounts[0].Id));
        System.assertEquals(accounts[1].Name, accountMap.get(accounts[1].Id));
        System.assertEquals(accounts[2].Name, accountMap.get(accounts[2].Id));
    }

    @isTest static void getMapWithListFromSObjectListPropAny() {
        List<Account> accounts = createTestAccounts();
        accounts[0].Type = 'Franchise';
        accounts[1].Type = 'Franchise';
        accounts[2].Type = 'Client';

        Map<String, List<SObject>> accountMap = CPQ_Utils.getMapWithListFromSObjectListPropAny(accounts, 'Type');

        System.assertEquals(2, accountMap.get('Franchise').size());
        System.assertEquals(1, accountMap.get('Client').size());
    }

    @isTest static void getMapWithListFromSObjectListPropAnyNested() {
        List<Account> accounts = createTestAccounts();
        accounts[0].createdBy = new User(FirstName = 'Franchise');
        accounts[1].createdBy = new User(FirstName = 'Franchise');
        accounts[2].createdBy = new User(FirstName = 'Client');

        Map<String, List<SObject>> accountMap = CPQ_Utils.getMapWithListFromSObjectListPropAny(accounts, 'createdBy.FirstName');

        System.assertEquals(2, accountMap.get('Franchise').size());
        System.assertEquals(1, accountMap.get('Client').size());
    }

    @isTest static void getMapFromSObjectListPropAny() {
        List<Account> accounts = createTestAccounts();
        Map<String, Object> accountMap = CPQ_Utils.getMapFromSObjectListPropAny(accounts, 'Id', 'Name');

        System.assertEquals(accounts[0].Name, accountMap.get(accounts[0].Id));
        System.assertEquals(accounts[1].Name, accountMap.get(accounts[1].Id));
        System.assertEquals(accounts[2].Name, accountMap.get(accounts[2].Id));
    }

    @isTest static void test_getMapByProp() {
        List<Account> accounts = createTestAccounts();
        accounts[0].Type = 'Client';
        accounts[1].Type = 'Partner';
        accounts[2].Type = 'Franchise';

        Map<String, Object> accountMap = CPQ_Utils.getMapByProp(accounts, 'Type');

        System.assertEquals(accounts[0], accountMap.get('Client'));
        System.assertEquals(accounts[1], accountMap.get('Partner'));
        System.assertEquals(accounts[2], accountMap.get('Franchise'));
    }

    @isTest static void findRecsWithChangedValues() {
        List<Account> accounts = createTestAccounts();
        Map<Id, Account> accountMap = new Map<Id, Account>([SELECT Id, Name FROM Account]);

        accounts[0].Name = 'CHANGED1';
        accounts[2].Name = 'CHANGED3';


        List<SObject> changedAccounts = CPQ_Utils.findRecsWithChangedValues(accounts, accountMap, 'Name');

        System.assertEquals(2, changedAccounts.size());
        System.assertEquals(accounts[0], changedAccounts[0]);
        System.assertEquals(accounts[2], changedAccounts[1]);
    }

    @isTest static void findRecsWithChangedValuesExpectedVal() {
        List<Account> accounts = createTestAccounts();
        Map<Id, Account> accountMap = new Map<Id, Account>([SELECT Id, Name FROM Account]);

        accounts[0].Name = 'CHANGED1';
        accounts[2].Name = 'CHANGED3';


        List<SObject> changedAccounts = CPQ_Utils.findRecsWithChangedValues(accounts, accountMap, 'Name', 'CHANGED1');

        System.assertEquals(1, changedAccounts.size());
        System.assertEquals(accounts[0], changedAccounts[0]);
    }

    @isTest static void test_findRecsWithMatchingValue() {
        List<Account> accounts = createTestAccounts();
        accounts[0].Type = 'Franchise';
        accounts[1].Type = 'Franchise';
        accounts[2].Type = 'Client';

        List<SObject> foundObjects1 = CPQ_Utils.findRecsWithMatchingValue(accounts, 'Type', 'Franchise');
        List<SObject> foundObjects2 = CPQ_Utils.findRecsWithMatchingValue(accounts, 'Type', 'Client');
        List<SObject> foundObjects3 = CPQ_Utils.findRecsWithMatchingValue(accounts, 'Type', 'foo-bar');

        System.assertEquals(accounts[0], foundObjects1[0]);
        System.assertEquals(accounts[1], foundObjects1[1]);
        System.assertEquals(2, foundObjects1.size());
        System.assertEquals(1, foundObjects2.size());
        System.assertEquals(0, foundObjects3.size());
    }

    @isTest static void findRecsWithNonMatchingValue() {
        List<Account> accounts = createTestAccounts();
        accounts[0].Type = 'Franchise';
        accounts[1].Type = 'Franchise';
        accounts[2].Type = 'Client';

        List<SObject> foundObjects1 = CPQ_Utils.findRecsWithNonMatchingValue(accounts, 'Type', 'Franchise');
        List<SObject> foundObjects2 = CPQ_Utils.findRecsWithNonMatchingValue(accounts, 'Type', 'Client');
        List<SObject> foundObjects3 = CPQ_Utils.findRecsWithNonMatchingValue(accounts, 'Type', 'foo-bar');

        System.assertEquals(accounts[2], foundObjects1[0]);
        System.assertEquals(accounts[0], foundObjects2[0]);
        System.assertEquals(accounts[1], foundObjects2[1]);
        System.assertEquals(1, foundObjects1.size());
        System.assertEquals(2, foundObjects2.size());
        System.assertEquals(3, foundObjects3.size());
    }

    @isTest static void getEarliestAndLatestDate() {
        List<Contact> contacts = new List<Contact>{
            new Contact(Birthdate = Date.today().addDays(10)),
            new Contact(Birthdate = Date.today().addDays(-10)),
            new Contact(Birthdate = Date.today().addDays(20))
        };

        Date earliestDate = CPQ_Utils.getEarliestDate(contacts, 'Birthdate');
        Date latestDate = CPQ_Utils.getLatestDate(contacts, 'Birthdate');

        System.assertEquals(contacts[1].Birthdate, earliestDate);
        System.assertEquals(contacts[2].Birthdate, latestDate);
    }

    @isTest static void findRecWithDateBetween() {
        List<Asset> assets = new List<Asset>{
            new Asset(Id = CPQ_TestUtils.getFakeId(Asset.getSObjectType()), InstallDate = Date.today().addDays(0), UsageEndDate = Date.Today().addDays(29)), // 0
            new Asset(Id = CPQ_TestUtils.getFakeId(Asset.getSObjectType()), InstallDate = Date.today().addDays(30), UsageEndDate = Date.Today().addDays(39)), // 1
            new Asset(Id = CPQ_TestUtils.getFakeId(Asset.getSObjectType()), InstallDate = Date.today().addDays(40), UsageEndDate = Date.Today().addDays(49)), // 2
            new Asset(Id = CPQ_TestUtils.getFakeId(Asset.getSObjectType()), InstallDate = Date.today().addDays(50), UsageEndDate = Date.Today().addDays(59)), // 3
            new Asset(Id = CPQ_TestUtils.getFakeId(Asset.getSObjectType()), InstallDate = Date.today().addDays(60), UsageEndDate = Date.Today().addDays(69)), // 4
            new Asset(Id = CPQ_TestUtils.getFakeId(Asset.getSObjectType()), InstallDate = Date.today().addDays(70), UsageEndDate = Date.Today().addDays(79))  // 5
        };

        System.assertEquals(assets[0], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(0), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[0], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(29), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[1], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(30), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[1], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(35), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[2], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(45), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[3], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(55), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[4], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(60), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[4], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(69), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(assets[5], CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(75), 'InstallDate', 'UsageEndDate'));

        System.assertEquals(null, CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(-1), 'InstallDate', 'UsageEndDate'));
        System.assertEquals(null, CPQ_Utils.findRecWithDateBetween(assets, Date.today(), 'InstallDate', 'UsageEndDate', false));
        System.assertEquals(null, CPQ_Utils.findRecWithDateBetween(assets, Date.today().addDays(29), 'InstallDate', 'UsageEndDate', false));
    }

    @isTest static void groupByTopLevelBundle() {
        List<OrderItem> orderItems = new List<OrderItem>{
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 0
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 1
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 2
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 3
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 4
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()))  // 5
        };

        // line 1 is a child of line 0
        orderItems[1].SBQQ__RequiredBy__c = orderItems[0].Id;
        // line 2 is a child of line 0
        orderItems[2].SBQQ__RequiredBy__c = orderItems[0].Id;
        // line 3 is a child of line 2
        orderItems[3].SBQQ__RequiredBy__c = orderItems[2].Id;
        // line 4 is a child of line 5
        orderItems[4].SBQQ__RequiredBy__c = orderItems[5].Id;


        Map<Id, List<OrderItem>> bundleByTopLevelRecord = (Map<Id, List<OrderItem>>) CPQ_Utils.groupByTopLevelBundle(orderItems, 'SBQQ__RequiredBy__c');
        System.debug('bundleByTopLevelRecord: ' + bundleByTopLevelRecord);

        // Example log output
//        bundleByTopLevelRecord: {
//            802000000000001AAA=(
//            OrderItem:{Id=802000000000001AAA},
//            OrderItem:{Id=802000000000002AAA, SBQQ__RequiredBy__c=802000000000001AAA},
//            OrderItem:{Id=802000000000003AAA, SBQQ__RequiredBy__c=802000000000001AAA},
//            OrderItem:{Id=802000000000004AAA, SBQQ__RequiredBy__c=802000000000003AAA}
//            ),
//            802000000000006AAA=(
//            OrderItem:{Id=802000000000006AAA},
//            OrderItem:{Id=802000000000005AAA, SBQQ__RequiredBy__c=802000000000006AAA}
//            )
//        }

        System.assert(bundleByTopLevelRecord.containsKey(orderItems[0].Id));
        System.assertEquals(orderItems[0], bundleByTopLevelRecord.get(orderItems[0].Id)[0]);
        System.assertEquals(orderItems[1], bundleByTopLevelRecord.get(orderItems[0].Id)[1]);
        System.assertEquals(orderItems[2], bundleByTopLevelRecord.get(orderItems[0].Id)[2]);
        System.assertEquals(orderItems[3], bundleByTopLevelRecord.get(orderItems[0].Id)[3]);

        System.assert(bundleByTopLevelRecord.containsKey(orderItems[5].Id));
        System.assertEquals(orderItems[5], bundleByTopLevelRecord.get(orderItems[5].Id)[0]);
        System.assertEquals(orderItems[4], bundleByTopLevelRecord.get(orderItems[5].Id)[1]);


    }

    @isTest static void groupByTopLevelBundleWhenNoParent() {
        List<OrderItem> orderItems = new List<OrderItem>{
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 0
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 1
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 2
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 3
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType())), // 4
            new OrderItem(Id = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType()))  // 5
        };

        // line 1 has a parent not included in the dataset - this makes sure that there is not an infinite loop
        orderItems[1].SBQQ__RequiredBy__c = CPQ_TestUtils.getFakeId(OrderItem.getSObjectType());
        // line 2 is a child of line 0
        orderItems[2].SBQQ__RequiredBy__c = orderItems[0].Id;
        // line 3 is a child of line 2
        orderItems[3].SBQQ__RequiredBy__c = orderItems[2].Id;
        // line 4 is a child of line 5
        orderItems[4].SBQQ__RequiredBy__c = orderItems[5].Id;


        try {
            Map<Id, List<OrderItem>> bundleByTopLevelRecord = (Map<Id, List<OrderItem>>) CPQ_Utils.groupByTopLevelBundle(orderItems, 'SBQQ__RequiredBy__c');
        } catch(CPQ_Utils.NoParentRecordIncludedException ex) {
            System.assert(true);
        } catch(Exception ex) {
            System.assert(false, 'Exception CPQ_Utils.NoParentRecordIncludedException was expected, received ' + ex);
        }
    }

    @isTest static void formatDate() {
        String dateStr = CPQ_Utils.formatDate(Date.newInstance(2000, 1, 1), 'yyyy-MM-dd');
        System.assertEquals(10, dateStr.length());
        System.assertEquals('2000-01-01', dateStr);
    }

}