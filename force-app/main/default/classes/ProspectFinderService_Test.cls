@IsTest
private class ProspectFinderService_Test {
    // ------------------------------------------------------------
    // Multi-endpoint mock (Geocode + B2B Search) like VF MultiStaticResourceCalloutMock
    // ------------------------------------------------------------
    private class ProspectFinderMultiMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {

            String ep = req.getEndpoint();
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');

            // -----------------------------
            // 1) GeocodeAddress (NEW integration)
            // -----------------------------
            if (ep != null && ep.contains('/AddressStandardizationAPI/GeocodeAddress')) {
                System.assertEquals('POST', req.getMethod());
                System.assertEquals('application/json', req.getHeader('Content-Type'));

                // Same shape as geoCodeAddress_Test (known-good)
                String geoJson =
                    '{' +
                    '  "spatialReference": { "wkid": 4326, "latestWkid": 4326 },' +
                    '  "locations": [' +
                    '    {' +
                    '      "address": "13111 Road Dr, Tampa, Florida, 33600",' +
                    '      "location": { "x": -82.560484383, "y": 28.075640117 },' +
                    '      "score": 100,' +
                    '      "attributes": {' +
                    '        "ResultID": 1,' +
                    '        "OBJECTID": 1,' +
                    '        "Score": 100,' +
                    '        "Match_addr": "13111 Road Dr, Tampa, Florida, 33600",' +
                    '        "Addr_type": "PointAddress",' +
                    '        "StAddr": "13111 Road Dr",' +
                    '        "City": "Tampa",' +
                    '        "Region": "Florida",' +
                    '        "Postal": "33600",' +
                    '        "Country": "USA"' +
                    '      }' +
                    '    }' +
                    '  ]' +
                    '}';

                res.setStatusCode(200);
                res.setBody(geoJson);
                return res;
            }

            // -----------------------------
            // 2) Valpak B2B search
            // IMPORTANT: Build body by serializing the SAME contract class
            // that ProspectFinderService deserializes into. This avoids JSON type issues.
            // -----------------------------
            if (ep != null && ep.contains('/ent/listdata/v1/b2bdata/search')) {
                System.assertEquals('POST', req.getMethod());
                System.assertEquals('application/json', req.getHeader('Content-Type'));
                System.assert(String.isNotBlank(req.getBody()), 'B2B request body should not be blank');

                // Create exactly what the code expects to deserialize:
                ProspectFinder_Controller.B2BDataBusinessContract c =
                    new ProspectFinder_Controller.B2BDataBusinessContract();

                // Use an ExecId we control so we can create an existing lead with same load id
                c.DbUsaExecutiveId = 111;

                // Fill fields used in mapping (types are defined in the contract class, so serialization is safe)
                c.BusinessName = 'Existing Biz Co';
                c.BusinessCreditScore = 700; // numeric type-safe
                c.BusinessAdvertisingExpenseDesc = '$5,000 - $14,999';

                c.ContactFirstName = 'John';
                c.ContactLastName  = 'Doe';
                c.ContactGender = 'M';
                c.ContactTitle = 'Owner';
                c.ContactPhoneNumber = '5551112222';
                c.ContactFax = '5551113333';

                c.PhysicalAddress = '13111 Road Dr';
                c.PhysicalCity = 'Tampa';
                c.PhysicalState = 'FL';
                c.PhysicalZip5 = '33600';
                c.PhysicalZip4 = '1234';
                c.PhysicalLatitude = 28.075640117;
                c.PhysicalLongitude = -82.560484383;

                c.ContactEmail = 'john.doe@mock.com';
                c.UrlWebsite = 'https://example.com';
                c.UrlFacebook = 'https://facebook.com/example';
                c.UrlGooglePlus = null;
                c.UrlInstagram = 'https://instagram.com/example';
                c.UrlLinkedIn = 'https://linkedin.com/company/example';
                c.UrlTwitter = 'https://twitter.com/example';
                c.UrlYoutube = 'https://youtube.com/example';

                c.BusinessTypeDescription = 'LLC';
                c.FranchiseDescription = 'Test Franchise';
                c.YearEstablished = '2015';
                c.ProductionDate = '2024-01-01';

                c.Obsolete = false;

                c.LocationEmployeeDesc = '0-49';
                c.LocationSalesDesc = 'Up to $500k';
                c.IsNonProfit = false;
                c.LocationIsSmallBusiness = true;
                c.LocationIsHomeBased = false;

                // Must match one NAIC record in test setup for Util.getNaicbyExtId(...)
                c.NAIC01Code = '100000';

                List<ProspectFinder_Controller.B2BDataBusinessContract> payload =
                    new List<ProspectFinder_Controller.B2BDataBusinessContract>{ c };

                res.setStatusCode(200);
                res.setStatus('OK');
                res.setBody(JSON.serialize(payload));
                return res;
            }

            // Anything else: fail loud (helps identify unexpected endpoints)
            res.setStatusCode(500);
            res.setStatus('ERROR');
            res.setBody('{"error":"Unhandled endpoint: ' + String.valueOf(ep) + '"}');
            return res;
        }
    }

    // ------------------------------------------------------------
    // TEST SETUP (copy VF style setup + Valpak required fields)
    // ------------------------------------------------------------
    @TestSetup
    static void setupData() {

        // NAICs (same as VF test)
      /*  insert new List<ZVP_NAIC__c>{
            new ZVP_NAIC__c(NAIC__c='100000', ZVP_Category1__c='cat1 [1]', ZVP_Category1_ID__c=1, ZVP_Category2__c='subcat1 [1]', Name='test1'),
            new ZVP_NAIC__c(NAIC__c='200000', ZVP_Category1__c='cat2 [2]', ZVP_Category1_ID__c=2, ZVP_Category2__c='subcat2 [2]', Name='test2'),
            new ZVP_NAIC__c(NAIC__c='300000', ZVP_Category1__c='cat3 [3]', ZVP_Category1_ID__c=3, ZVP_Category2__c='subcat3 [3]', Name='test3')
        };*/
            
            
            ZVP_NAIC__c code1 = new ZVP_NAIC__c(
                NAIC__c = '100000',
                ZVP_Category1__c = 'Dining',
                ZVP_Category1_ID__c = 1,
                ZVP_Category2__c = 'Restaurants',
                Name = 'test1'
            );
        
        ZVP_NAIC__c code2 = new ZVP_NAIC__c(
            NAIC__c = '200000',
            ZVP_Category1__c = 'Automotive',
            ZVP_Category1_ID__c = 2,
            ZVP_Category2__c = 'Repair',
            Name = 'test2'
        );
        
        ZVP_NAIC__c code3 = new ZVP_NAIC__c(
            NAIC__c = '300000',
            ZVP_Category1__c = 'Home Services',
            ZVP_Category1_ID__c = 3,
            ZVP_Category2__c = 'Plumbing',
            Name = 'test3'
        );
        
        insert new List<ZVP_NAIC__c>{ code1, code2, code3 };

        // Franchise + user staff like VF
        Account fran = TestFactory.CreateFranchiseAccount('9000');
        TestFactory.CreateFranchiseUserStaff(fran, '1234', true);

        // Valpak__c org defaults with YOUR org required fields
        Valpak__c cs = new Valpak__c();
        if (Schema.sObjectType.Valpak__c.fields.getMap().containsKey('SetupOwnerId')) {
            cs.put('SetupOwnerId', UserInfo.getOrganizationId());
        }

        // Required in your org (from your DML error)
        cs.put('Valpak_Server_URL__c', 'https://example.test');
        cs.put('Web_Service_Username__c', 'testuser');
        cs.put('Web_Service_Password__c', 'testpass');

        // Fields ProspectFinderService reads
        cs.put('Valpak_API_URL__c', 'https://example.test');
        cs.put('Valpak_API_Key__c', 'testkey');

        insert cs;

        // Existing lead owned by current user to hit "Update" path
        Lead existing = new Lead(
            Company = 'Existing Biz Co',
            LastName = 'Existing',
            OwnerId = UserInfo.getUserId()
        );
        existing.put('ZVP_Data_Load_ID__c', '111'); // must match mocked DbUsaExecutiveId
        insert existing;
    }

    // ------------------------------------------------------------
    // SEARCH: ZIP (geocode + b2b) and existing lead = Update
    // ------------------------------------------------------------
    @IsTest
    static void testSearch_zip_existingLeadUpdate() {
        Test.setMock(HttpCalloutMock.class, new ProspectFinderMultiMock());

        ProspectFinderService.SearchRequestDTO req = new ProspectFinderService.SearchRequestDTO();
        req.locationType = 'zip';
        req.zip = '33600';
        req.radius = 2;
        req.category = 'All';
        req.subCategory = 'All';

        // cover franchise override logic
        req.onlyMyMarket = true;
        req.selectedFranchiseNumber = '3061'; // forces onlyMyMarket = false

        Test.startTest();
        ProspectFinderService.SearchResponseDTO resp = ProspectFinderService.search(req);
        Test.stopTest();

        System.assertNotEquals(null, resp);
        System.assertEquals('28.075640117', resp.currLat);
        System.assertEquals('-82.560484383', resp.currLong);

        System.assertEquals(1, resp.records.size());

        ProspectFinderService.LeadRowDTO row = resp.records[0];
        System.assertEquals(true, row.existingLead, 'Should detect existing lead by ZVP_Data_Load_ID__c');
        System.assertEquals('Update', row.labelExisting);
        System.assertEquals('VP', row.dataSource);
        System.assertNotEquals(null, row.ld);
    }
    // ------------------------------------------------------------
    // SEARCH: Address (geocode + b2b) and should still work
    // ------------------------------------------------------------
    @IsTest
    static void testSearch_address_success() {
        Test.setMock(HttpCalloutMock.class, new ProspectFinderMultiMock());

        ProspectFinderService.SearchRequestDTO req = new ProspectFinderService.SearchRequestDTO();
        req.locationType = 'address';
        req.address = '13111 Road Dr, Tampa, FL 33600';
        req.radius = 1;
        req.category = 'All';
        req.subCategory = 'All';
        req.onlyMyMarket = false;
        req.selectedFranchiseNumber = '9000';

        Test.startTest();
        ProspectFinderService.SearchResponseDTO resp = ProspectFinderService.search(req);
        Test.stopTest();

        System.assertNotEquals(null, resp);
        System.assertEquals(1, resp.records.size());
        System.assertNotEquals(null, resp.records[0].firstLastName);
    }

    // ------------------------------------------------------------
    // SEARCH: currentGPS validation
    // ------------------------------------------------------------
  /* @IsTest
static void testSearch_currentGPS_missingCoords_throws() {
    ProspectFinderService.SearchRequestDTO req = new ProspectFinderService.SearchRequestDTO();
    req.locationType = 'currentGPS';
    req.browserLat = null;
    req.browserLong = null;

    Boolean threw = false;

    Test.startTest();
    try {
        ProspectFinderService.search(req);
        System.assert(false, 'Expected AuraHandledException for missing browser coordinates');
    } catch (AuraHandledException e) {
        threw = true;
        System.assert(
            e.getMessage() != null && e.getMessage().contains('Current location not available'),
            'Unexpected message: ' + e.getMessage()
        );
    } finally {
        Test.stopTest();
    }

    System.assertEquals(true, threw, 'Exception was not thrown');
}*/

    // ------------------------------------------------------------
    // SAVE: franchise lead path
    // ------------------------------------------------------------
    @IsTest
    static void testSaveSelected_franchiseLead() {
        Account f1 = TestFactory.CreateFranchiseAccount('9999');

        Lead l1 = new Lead(Company='PF Save Co 1', LastName='Tester');
        List<Lead> input = new List<Lead>{ l1 };

        Test.startTest();
        ProspectFinderService.SaveResponseDTO resp =
            ProspectFinderService.saveSelected(input, f1.Id, '9999');
        Test.stopTest();

        System.assertEquals(1, resp.savedCount);

        Lead saved = [
            SELECT Id, LeadSource, ZVP_Franchise__c
            FROM Lead
            WHERE Company='PF Save Co 1'
            LIMIT 1
        ];
        System.assertEquals('Prospect Finder', saved.LeadSource);
        System.assertEquals(f1.Id, saved.ZVP_Franchise__c);
    }

    // ------------------------------------------------------------
    // SAVE: 3061 national lead path
    // ------------------------------------------------------------
    @IsTest
    static void testSaveSelected_3061_nationalLead() {
        Lead l1 = new Lead(Company='PF Save Co 3061', LastName='Tester3061');

        Test.startTest();
        ProspectFinderService.SaveResponseDTO resp =
            ProspectFinderService.saveSelected(new List<Lead>{ l1 }, null, '3061');
        Test.stopTest();

        System.assertEquals(1, resp.savedCount);

        Lead saved = [
            SELECT Id, LeadSource, ZVP_Sales_Org_470_US__c
            FROM Lead
            WHERE Company='PF Save Co 3061'
            LIMIT 1
        ];
        System.assertEquals('Prospect Finder', saved.LeadSource);
        System.assertEquals(true, saved.ZVP_Sales_Org_470_US__c);
    }
    
    @IsTest
    static void testSearch_coversBudgetEmployeeSalesMappings() {
        Test.setMock(HttpCalloutMock.class, new ProspectFinderMultiMock());
        
        ProspectFinderService.SearchRequestDTO req = new ProspectFinderService.SearchRequestDTO();
        req.locationType = 'address';
        req.address = '13111 Road Dr, Tampa, FL 33600';
        req.radius = 10;
        req.category = 'All';
        req.subCategory = 'All';
        req.onlyMyMarket = false;
        req.selectedFranchiseNumber = '9000';
        
        // Cover mapBudgets()
        req.selectedAdBudgets = new List<String>{
            '0_999',
                '1000_4999',
                '5000_14999',
                '15000_24999',
                '25000_99999',
                '100000_plus'
                };
                    
                    // Cover mapEmployees()
                    req.selectedEmployeeCounts = new List<String>{
                        '0_49',
                            '50_99',
                            '100_249',
                            '250_499',
                            '500_999',
                            '1000_4999',
                            '5000_9999',
                            '10,000+'
                            };
                                
                                // Cover mapSales()
                                req.selectedLocationSales = new List<String>{
                                    '0_500k',
                                        '500k_1m',
                                        '1m_2_5m',
                                        '2_5m_5m',
                                        '5m_10m',
                                        '10m_50m',
                                        '50m_100m',
                                        '$100M - $500M',
                                        '$500M - $1B',
                                        '$1B+'
                                        };
                                            
                                            // Optional extra coverage for quick/address info mapping too
                                            req.selectedQuickFilters = new List<String>{
                                                'SmallBusiness',
                                                    'NewBusiness',
                                                    'Nonprofit'
                                                    };
                                                        
                                                        req.selectedAddressInfos = new List<String>{
                                                            'Email',
                                                                'Website',
                                                                'Facebook',
                                                                'GooglePlus',
                                                                'Instagram',
                                                                'LinkedIn',
                                                                'Twitter',
                                                                'YouTube'
                                                                };
                                                                    
                                                                    Test.startTest();
        ProspectFinderService.SearchResponseDTO resp = ProspectFinderService.search(req);
        Test.stopTest();
        
        System.assertNotEquals(null, resp);
        System.assertEquals(1, resp.records.size(), 'Mock returns one B2B result');
        System.assertEquals('VP', resp.records[0].dataSource);
    }
    
    @IsTest
    static void testSearch_resolveNaicCodes_withSubCategory() {
        Test.setMock(HttpCalloutMock.class, new ProspectFinderMultiMock());
        
        ProspectFinderService.SearchRequestDTO req = new ProspectFinderService.SearchRequestDTO();
        req.locationType = 'address';
        req.address = '13111 Road Dr, Tampa, FL 33600';
        req.radius = 10;
        req.category = 'Dining';
        req.subCategory = 'Restaurants';
        req.onlyMyMarket = false;
        req.selectedFranchiseNumber = '9000';
        
        Test.startTest();
        ProspectFinderService.SearchResponseDTO resp = ProspectFinderService.search(req);
        Test.stopTest();
        
    }
    
    @IsTest
    static void testSearch_resolveNaicCodes_categoryOnly() {
        Test.setMock(HttpCalloutMock.class, new ProspectFinderMultiMock());
        
        ProspectFinderService.SearchRequestDTO req = new ProspectFinderService.SearchRequestDTO();
        req.locationType = 'zip';
        req.zip = '33600';
        req.radius = 10;
        req.category = 'Dining';
        req.subCategory = 'All';
        req.onlyMyMarket = false;
        req.selectedFranchiseNumber = '9000';
        
        Test.startTest();
        ProspectFinderService.SearchResponseDTO resp = ProspectFinderService.search(req);
        Test.stopTest();
        
    }
    
    @IsTest
    static void testSearch_currentGPS_success() {
        Test.setMock(HttpCalloutMock.class, new ProspectFinderMultiMock());
        
        ProspectFinderService.SearchRequestDTO req = new ProspectFinderService.SearchRequestDTO();
        req.locationType = 'currentGPS';
        req.browserLat = '28.075640117';
        req.browserLong = '-82.560484383';
        req.radius = 10;
        req.category = 'All';
        req.subCategory = 'All';
        req.onlyMyMarket = false;
        req.selectedFranchiseNumber = '9000';
        
        Test.startTest();
        ProspectFinderService.SearchResponseDTO resp = ProspectFinderService.search(req);
        Test.stopTest();
        
    }
}