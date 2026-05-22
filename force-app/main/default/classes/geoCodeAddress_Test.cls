@IsTest
private class geoCodeAddress_Test {

    // =========================================================
    // MOCK: SUCCESS MULTI-RESULT RESPONSE
    // =========================================================
    private class GeocodeMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {

            System.assertEquals('POST', req.getMethod());
            System.assert(req.getEndpoint().contains('/AddressStandardizationAPI/GeocodeAddress'));
            System.assertEquals('application/json', req.getHeader('Content-Type'));
            System.assert(String.isNotBlank(req.getBody()));

            String mockJson =
            '{' +
            '  "spatialReference": {' +
            '    "wkid": 4326,' +
            '    "latestWkid": 4326' +
            '  },' +
            '  "locations": [' +
            '    {' +
            '      "address": "13111 Road Dr, Tampa, Florida, 33600",' +
            '      "location": {' +
            '        "x": -82.560484383,' +
            '        "y": 28.075640117' +
            '      },' +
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
            '    },' +
            '    {' +
            '      "address": "1600 Amphitheatre Parkway, Mountain View, California, 94043",' +
            '      "location": {' +
            '        "x": -122.084,' +
            '        "y": 37.4219983333333' +
            '      },' +
            '      "score": 100,' +
            '      "attributes": {' +
            '        "ResultID": 2,' +
            '        "OBJECTID": 2,' +
            '        "Score": 100,' +
            '        "Match_addr": "1600 Amphitheatre Parkway, Mountain View, California, 94043",' +
            '        "Addr_type": "StreetAddress",' +
            '        "StAddr": "1600 Amphitheatre Parkway",' +
            '        "City": "Mountain View",' +
            '        "Region": "California",' +
            '        "Postal": "94043",' +
            '        "Country": "USA"' +
            '      }' +
            '    }' +
            '  ]' +
            '}';

            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(mockJson);
            return res;
        }
    }

private class ReverseGeocodeMock implements HttpCalloutMock {

    public HTTPResponse respond(HTTPRequest req) {

        System.assertEquals('POST', req.getMethod());

        // Optional: verify correct endpoint path
        System.assert(
            req.getEndpoint().contains('/ent/listdata/v1/AddressStandardizationAPI/ReverseGeocodeAddress'),
            'Wrong endpoint called: ' + req.getEndpoint()
        );

        // Optional: verify request body contains locations
        System.assert(
            req.getBody() != null && req.getBody().contains('"locations"'),
            'Request body does not contain locations: ' + req.getBody()
        );

        // Mock response (same structure as Geocode)
        String mockBody =
        '{' +
        '  "spatialReference": { "wkid": 4326, "latestWkid": 4326 },' +
        '  "locations": [' +
        '    {' +
        '      "address": "3360 Scott Blvd, Santa Clara, California, 95054",' +
        '      "location": { "x": -121.98348791766411, "y": 37.380358952828331 },' +
        '      "score": 100.0,' +
        '      "attributes": {' +
        '        "ResultID": 1,' +
        '        "OBJECTID": 1,' +
        '        "Score": 100.0,' +
        '        "Match_addr": "3360 Scott Blvd, Santa Clara, California, 95054",' +
        '        "Addr_type": "StreetAddress",' +
        '        "StAddr": "3360 Scott Blvd",' +
        '        "City": "Santa Clara",' +
        '        "Region": "California",' +
        '        "Postal": "95054",' +
        '        "Country": "USA"' +
        '      }' +
        '    }' +
        '  ]' +
        '}';

        HttpResponse res = new HttpResponse();
        res.setHeader('Content-Type', 'application/json');
        res.setStatusCode(200);
        res.setBody(mockBody);

        return res;
    }
}


    // =========================================================
    // MOCK: ERROR RESPONSE
    // =========================================================
    private class GeocodeMockError implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody('{"error":"Bad Request"}');
            return res;
        }
    }

    // =========================================================
    // TEST SETUP DATA (created once)
    // =========================================================
    @TestSetup
    static void setupData() {
        List<Account> accts = new List<Account>();

       
        Account fran = TestFactory.CreateFranchiseAccount('9999');

        Account clnt1 = new Account();
        clnt1.ZVP_Franchise__c = fran.Id;
        clnt1.type = 'Prospect';
        clnt1.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
        clnt1.Name = 'Test 1111';
        clnt1.BillingStreet = '13111 Road Dr';
        clnt1.BillingCity = 'Tampa';
        clnt1.BillingState = 'FL';
        clnt1.BillingPostalCode = '33600';
        clnt1.BillingCountry = 'USA';
        clnt1.ZVP_Email__c = 'atest11@yaya.com';
        clnt1.Phone = '8008881111';
        clnt1.ZVP_Valpak_Org_ID__c = 1111;
       // insert clnt1;
        accts.add(clnt1);

        Account clnt2 = new Account();
        clnt2.ZVP_Franchise__c = fran.Id;
        clnt2.type = 'Prospect';
        clnt2.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
        clnt2.Name = 'Test 22222';
        clnt2.BillingStreet = '1600 Amphitheatre Parkway';
        clnt2.BillingCity = 'Mountain View';
        clnt2.BillingState = 'CA';
        clnt2.BillingPostalCode = '94043';
        clnt2.BillingCountry = 'USA';
        clnt2.ZVP_Email__c = 'btest22@yaya.com';
        clnt2.Phone = '80088822222';
        clnt2.ZVP_Valpak_Org_ID__c = 2222;
       // insert clnt2;
        accts.add(clnt2);
        insert accts;
    }

    // =========================================================
    // HELPER: BUILD REQUEST LIST FROM SETUP ACCOUNTS
    // =========================================================
    private static List<geoCodeAddress.AddressRequest> buildRequestFromAccounts() {

        List<Account> accts = [
            SELECT Id, BillingStreet, BillingCity, BillingState, BillingPostalCode, BillingCountry
            FROM Account
            
            ORDER BY Name
        ];

        List<geoCodeAddress.AddressRequest> reqList = new List<geoCodeAddress.AddressRequest>();

        for (Account a : accts) {
            geoCodeAddress.AddressRequest r = new geoCodeAddress.AddressRequest();
            r.Address = a.BillingStreet;
            r.City = a.BillingCity;
            r.Region = a.BillingState;
            r.Postal = a.BillingPostalCode;
            r.Country = a.BillingCountry;
            reqList.add(r);
        }

        return reqList;
    }

    // =========================================================
    // TEST: SUCCESS MULTIPLE RESULTS
    // =========================================================
    @IsTest
    static void testGeocode_MultipleResults_Success() {

        Test.setMock(HttpCalloutMock.class, new GeocodeMock());

        List<geoCodeAddress.AddressRequest> addressList = buildRequestFromAccounts();

        Test.startTest();
        geoCodeAddress.GeocodeResponse result = geoCodeAddress.geocode(addressList);
        Test.stopTest();

         geoCodeAddress.FirstGeocodeResult firstLoc = geoCodeAddress.getFirstLocationDetails(result);
            system.debug('firstLoc: ' + firstLoc);

        System.assertNotEquals(null, result);
        System.assertNotEquals(null, result.locations);
        System.assertEquals(2, result.locations.size());

        // Validate first result
        geoCodeAddress.LocationResult r1 = result.locations[0];
        System.assertEquals('13111 Road Dr, Tampa, Florida, 33600', r1.address);
        System.assertEquals(100, r1.score);
        System.assertEquals(-82.560484383, r1.location.x);
        System.assertEquals(28.075640117, r1.location.y);
        System.assertEquals('PointAddress', r1.attributes.Addr_type);

        // Validate second result
        geoCodeAddress.LocationResult r2 = result.locations[1];
        System.assertEquals('1600 Amphitheatre Parkway, Mountain View, California, 94043', r2.address);
        System.assertEquals(100, r2.score);
        System.assertEquals(-122.084, r2.location.x);
        System.assertEquals(37.4219983333333, r2.location.y);
        System.assertEquals('StreetAddress', r2.attributes.Addr_type);
    }

    // =========================================================
    // TEST: EMPTY INPUT
    // =========================================================
    @IsTest
    static void testGeocode_EmptyInput_ReturnsNull() {

        Test.setMock(HttpCalloutMock.class, new GeocodeMock());

        Test.startTest();
        geoCodeAddress.GeocodeResponse result =
            geoCodeAddress.geocode(new List<geoCodeAddress.AddressRequest>());
        Test.stopTest();

        System.assertEquals(null, result);
    }

    // =========================================================
    // TEST: ERROR RESPONSE THROWS EXCEPTION
    // =========================================================
    @IsTest
    static void testGeocode_Error_ThrowsException() {

        Test.setMock(HttpCalloutMock.class, new GeocodeMockError());

        List<geoCodeAddress.AddressRequest> addressList = buildRequestFromAccounts();

        Boolean threw = false;

        Test.startTest();
        try {
            geoCodeAddress.geocode(addressList);
        } catch (Exception e) {
            threw = true;
            System.assert(e.getMessage().contains('GeocodeAddress failed'));
        }
        Test.stopTest();

        System.assertEquals(true, threw);
    }

    // =========================================================
    // TEST: SUCCESS SINGLE RESULT
    // =========================================================
    @IsTest
    static void testGeocode_geocodeSingle() {
        
        Test.setMock(HttpCalloutMock.class, new GeocodeMock());

        List<geoCodeAddress.AddressRequest> addressList = buildRequestFromAccounts();

        Test.startTest();
        geoCodeAddress.GeocodeResponse result = geoCodeAddress.geocodeSingle(
            addressList[0].Address,
            addressList[0].City,
            addressList[0].Region,
            addressList[0].Postal,
            addressList[0].Country
        );
        Test.stopTest();

         geoCodeAddress.FirstGeocodeResult firstLoc = geoCodeAddress.getFirstLocationDetails(result);
            system.debug('Single Address Result: ' + firstLoc);

        System.assertNotEquals(null, result);
        System.assertNotEquals(null, result.locations);
         
    }

    @isTest
    static void testGeocode_reverseGeocodeSingle() {
        Test.setMock(HttpCalloutMock.class, new ReverseGeocodeMock());
                
        Test.startTest();
        geoCodeAddress.GeocodeResponse resp =
            geoCodeAddress.reverseGeocodeSingle(-121.9834879, 37.3803589);

        geoCodeAddress.FirstGeocodeResult r = geoCodeAddress.getFirstLocationDetails(resp);
        test.stopTest();

         system.debug('Reverse Geocode Single Address Result: ' + r);
    }

}