@isTest
private class RateCardMaintenanceControllerTest {

    @testSetup
    static void setup() {
        Account fran = new Account(Name = 'Test Franchise');
        insert fran;

        Product2 prod = new Product2(Name = 'Test Product', ProductCode = 'TST-001', IsActive = true);
        insert prod;

        List<ZVP_Rate_Card__c> rcs = new List<ZVP_Rate_Card__c>();
        for (Integer i = 0; i < 5; i++) {
            rcs.add(new ZVP_Rate_Card__c(
                ZVP_Franchise_Account__c = fran.Id,
                ZVP_Product__c           = prod.Id,
                ZVP_Discount_Promo__c    = 'Standard',
                ZVP_From_Frequency__c    = 1,
                ZVP_To_Frequency__c      = 12,
                ZVP_From_Quantity__c     = 1000 * (i + 1),
                ZVP_To_Quantity__c       = 1000 * (i + 2),
                ZVP_Rate__c              = 10 + i,
                ZVP_Start_Date__c        = Date.today().addDays(-30),
                ZVP_End_Date__c          = Date.today().addYears(1)
            ));
        }
        insert rcs;
    }

    private static Map<String, Object> buildFilters(Id franId, String promo) {
        Map<String, Object> m = new Map<String, Object>();
        m.put('franchiseAccountId', franId);
        m.put('promo',              promo);
        return m;
    }

    @isTest
    static void search_withFranchiseAndPromo_returnsRows() {
        Account fran = [SELECT Id FROM Account WHERE Name = 'Test Franchise' LIMIT 1];

        Test.startTest();
        RateCardMaintenanceController.RateCardPage page =
            RateCardMaintenanceController.searchRateCards(buildFilters(fran.Id, 'Standard'), null, 10);
        Test.stopTest();

        System.assertEquals(5, page.rows.size(), 'Expected 5 rate cards for the franchise');
        System.assertEquals(false, page.hasMore, 'Should not paginate at page size 10');
    }

    @isTest
    static void search_keysetPagination_returnsNextPage() {
        Account fran = [SELECT Id FROM Account WHERE Name = 'Test Franchise' LIMIT 1];

        RateCardMaintenanceController.RateCardPage first =
            RateCardMaintenanceController.searchRateCards(buildFilters(fran.Id, 'Standard'), null, 2);
        System.assertEquals(2, first.rows.size());
        System.assert(first.hasMore, 'First page should report hasMore=true');

        RateCardMaintenanceController.RateCardPage second =
            RateCardMaintenanceController.searchRateCards(buildFilters(fran.Id, 'Standard'), first.lastSeenId, 2);
        System.assertEquals(2, second.rows.size());
        System.assert(second.rows[0].Id > first.lastSeenId, 'Keyset should advance past prior page');
    }

    @isTest
    static void search_missingFranchise_throws() {
        Map<String, Object> f = new Map<String, Object>();
        f.put('promo', 'Standard');

        Boolean threw = false;
        try {
            RateCardMaintenanceController.searchRateCards(f, null, 10);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Should require Franchise Account');
    }

    @isTest
    static void search_missingPromo_throws() {
        Account fran = [SELECT Id FROM Account WHERE Name = 'Test Franchise' LIMIT 1];
        Map<String, Object> f = new Map<String, Object>();
        f.put('franchiseAccountId', fran.Id);

        Boolean threw = false;
        try {
            RateCardMaintenanceController.searchRateCards(f, null, 10);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Should require Discount Promo');
    }

    @isTest
    static void save_updatesRate() {
        ZVP_Rate_Card__c rc = [SELECT Id, ZVP_Rate__c FROM ZVP_Rate_Card__c LIMIT 1];
        rc.ZVP_Rate__c = 99.99;

        Test.startTest();
        List<ZVP_Rate_Card__c> saved =
            RateCardMaintenanceController.saveRateCards(new List<ZVP_Rate_Card__c>{ rc });
        Test.stopTest();

        System.assertEquals(1, saved.size());
        System.assertEquals(99.99, saved[0].ZVP_Rate__c);
    }

    @isTest
    static void getPromoPicklistValues_returnsList() {
        Test.startTest();
        List<String> values = RateCardMaintenanceController.getPromoPicklistValues();
        Test.stopTest();
        System.assertNotEquals(null, values);
    }

    @isTest
    static void getDefaultFranchise_returnsAccountWhenPresent() {
        insert new Account(Name = 'Valpak of Home Office');

        Test.startTest();
        Map<String, String> result = RateCardMaintenanceController.getDefaultFranchise();
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals('Valpak of Home Office', result.get('name'));
        System.assertNotEquals(null, result.get('id'));
    }
}