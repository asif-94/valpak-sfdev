public with sharing class ProspectFinderService {
    // ==========================================================
    public class SearchRequestDTO {
        @AuraEnabled public String selectedFranchiseId { get; set; }
        @AuraEnabled public String selectedFranchiseNumber { get; set; }

        @AuraEnabled public String category { get; set; }
        @AuraEnabled public String subCategory { get; set; }

        @AuraEnabled public String locationType { get; set; }
        @AuraEnabled public String address { get; set; }
        @AuraEnabled public Decimal radius { get; set; }
        @AuraEnabled public String zip { get; set; }

        @AuraEnabled public Boolean onlyMyMarket { get; set; }

        @AuraEnabled public Boolean showAdvanced { get; set; }
        @AuraEnabled public String businessKeyword { get; set; }
        @AuraEnabled public String fromYear { get; set; }
        @AuraEnabled public String toYear { get; set; }

        @AuraEnabled public List<String> selectedAddressInfos { get; set; }
        @AuraEnabled public List<String> selectedAdBudgets { get; set; }
        @AuraEnabled public List<String> selectedLocationSales { get; set; }
        @AuraEnabled public List<String> selectedEmployeeCounts { get; set; }
        @AuraEnabled public List<String> selectedQuickFilters { get; set; }

        @AuraEnabled public String browserLat { get; set; }
        @AuraEnabled public String browserLong { get; set; }
    }

    public class LeadRowDTO {
        @AuraEnabled public Lead ld;
        @AuraEnabled public Boolean existingLead;
        @AuraEnabled public String labelExisting; // Add New / Update
        @AuraEnabled public String dataSource;    // 'VP'
        @AuraEnabled public String address1;
        @AuraEnabled public String firstLastName;
    }

    public class SearchResponseDTO {
        @AuraEnabled public String currLat;
        @AuraEnabled public String currLong;
        @AuraEnabled public List<LeadRowDTO> records;
        @AuraEnabled public List<String> messages; // simple, show toast in UI
    }

    public class SaveResponseDTO {
        @AuraEnabled public Integer savedCount;
        @AuraEnabled public Boolean hasDuplicates;

        @AuraEnabled public List<Lead> duplicateLeads;
        @AuraEnabled public List<Account> duplicateAccounts;
        @AuraEnabled public List<Contact> duplicateContacts;

        @AuraEnabled public List<String> messages;
    }

    // ==========================================================
    // SEARCH entrypoint
    // ==========================================================
    @AuraEnabled
    public static SearchResponseDTO search(SearchRequestDTO req) {
        System.debug('REQ locationType=' + req.locationType + ' zip=' + req.zip + ' address=' + req.address);
        if (req == null) throw new AuraHandledException('Missing search request.');

        SearchResponseDTO out = new SearchResponseDTO();
        out.records = new List<LeadRowDTO>();
        out.messages = new List<String>();

        // Basic validation (you already validate in LWC; this is server safety)
        Decimal radius = (req.radius == null ? 10 : req.radius);
        radius = Math.max(1, Math.min(25, radius));

        // VF behavior: zip-mode defaults radius to 10
        if (req.locationType == 'zip' && (req.radius == null || req.radius == 0)) radius = 10;

        // Determine geocode input
        Decimal lat;
        Decimal lng;

        // No selection -> use browser geo
        if (req.locationType == 'currentGPS') {
            if (String.isBlank(req.browserLat) || String.isBlank(req.browserLong)) {
                throw new AuraHandledException('Current location not available. Please allow location access or choose Address/Zip.');
            }
            lat = Decimal.valueOf(req.browserLat);
            lng = Decimal.valueOf(req.browserLong);

            out.currLat = String.valueOf(lat);
            out.currLong = String.valueOf(lng);
        }
        // Address/zip selected -> geocode (NOW uses NEW integration class geoCodeAddress)
        else {
            String geoInput;

            if (req.locationType == 'zip') {
                if (String.isBlank(req.zip)) throw new AuraHandledException('Zip is required.');
                geoInput = req.zip;
            } else if (req.locationType == 'address') {
                if (String.isBlank(req.address)) throw new AuraHandledException('Address is required.');
                geoInput = req.address;
            } else {
                throw new AuraHandledException('Invalid locationType: ' + req.locationType);
            }

            GeoDTO geo = geocode(geoInput); // <-- calls NEW integration (geoCodeAddress)
            out.currLat = geo.lat;
            out.currLong = geo.lng;

            lat = Decimal.valueOf(out.currLat);
            lng = Decimal.valueOf(out.currLong);
        }

        // VF behavior: franchise 3061 or 3929 => skip market filter
        Boolean onlyMyMarket = (req.onlyMyMarket == true);
        if (req.selectedFranchiseNumber == '3061' || req.selectedFranchiseNumber == '3929') {
            onlyMyMarket = false;
        }

        // Call Valpak B2B service and map to Leads
        List<Lead> leads = fetchValpakB2B(req, lat, lng, radius, onlyMyMarket);

        for (Lead l : leads) {
            LeadRowDTO row = new LeadRowDTO();
            row.ld = l;
            row.existingLead = (l.Id != null);
            row.labelExisting = row.existingLead ? 'Update' : 'Add New';
            row.dataSource = 'VP';
            row.address1 = String.join(
                new List<String>{
                    String.valueOf(l.City),
                    String.valueOf(l.State) + '-' + String.valueOf(l.PostalCode) + ' ' + String.valueOf(l.Country)
                },
                ','
            );
            row.firstLastName = (String.valueOf(l.FirstName) + ' ' + String.valueOf(l.LastName)).trim();
            out.records.add(row);
        }

        if (out.records.isEmpty()) {
            out.messages.add('Total number of prospects found: 0. Increase radius or minimize filters.');
        } else if (out.records.size() >= getMaxResults()) {
            out.messages.add('Displaying the first ' + getMaxResults() + ' prospects. Please refine your search.');
        }

        return out;
    }

    // ==========================================================
    // SAVE entrypoint (duplicate-rule logic like VF)
    // ==========================================================
    @AuraEnabled
    public static SaveResponseDTO saveSelected(List<Lead> selectedLeads, String selectedFranchiseId, String selectedFranchiseNumber) {
        SaveResponseDTO out = new SaveResponseDTO();
        out.messages = new List<String>();
        out.duplicateLeads = new List<Lead>();
        out.duplicateAccounts = new List<Account>();
        out.duplicateContacts = new List<Contact>();

        if (selectedLeads == null || selectedLeads.isEmpty()) return out;

        // Apply VF defaults
        for (Lead l : selectedLeads) {
            l.LeadSource = 'Prospect Finder';

            if (selectedFranchiseNumber == '3061') {
                l.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Lead');
                l.ZVP_Sales_Org_470_US__c = true;
            } else {
                l.ZVP_Franchise__c = selectedFranchiseId;
                l.RecordTypeId = Util.getRecordType('ZVP_Franchise_Lead');
            }
            if (String.isBlank(l.LastName)) l.LastName = 'Unknown';
        }

        Integer saved = 0;
        List<SObject> dupes = new List<SObject>();

        List<Database.UpsertResult> results = Database.upsert(selectedLeads, false);

        for (Database.UpsertResult r : results) {
            if (r.isSuccess()) {
                saved++;
                continue;
            }
            for (Database.Error err : r.getErrors()) {
                if (err instanceof Database.DuplicateError) {
                    Database.DuplicateError de = (Database.DuplicateError)err;
                    Datacloud.DuplicateResult dr = de.getDuplicateResult();
                    for (Datacloud.MatchResult mr : dr.getMatchResults()) {
                        for (Datacloud.MatchRecord mrec : mr.getMatchRecords()) {
                            dupes.add(mrec.getRecord());
                        }
                    }
                } else {
                    out.messages.add(err.getMessage());
                }
            }
        }

        // --------------------------------------
        // Clean duplicate Lead query for UI
        // --------------------------------------
        Set<Id> dupLeadIds = new Set<Id>();

        for (SObject s : dupes) {
            Id rid = (Id)s.get('Id');
            if (rid != null && rid.getSObjectType() == Lead.SObjectType) {
                dupLeadIds.add(rid);
            }
        }

        if (!dupLeadIds.isEmpty()) {
            out.duplicateLeads = [
                SELECT Id, Company, Owner.Name, LastModifiedDate
                FROM Lead
                WHERE Id IN :dupLeadIds
            ];
        }

        out.savedCount = saved;
        out.hasDuplicates = !dupLeadIds.isEmpty();

        if (out.hasDuplicates) out.messages.add('Duplicate records found and not added: ' + dupes.size());
        if (saved > 0) out.messages.add('Leads successfully added/updated: ' + saved);

        return out;
    }

    // ==========================================================
    // Internal helpers
    // ==========================================================
    private static Integer getMaxResults() {
        // mimic VF MaxResults = 500
        return 500;
    }

    private class GeoDTO {
        public String lat;
        public String lng;
    }

    // ==========================================================
    // GEOCODE (UPDATED)
    // ==========================================================
    private static GeoDTO geocode(String addressOrZip) {
        // ----------------------------
        // NEW INTEGRATION USED HERE
        // This replaces the old MapQuest logic.
        // Calls: geoCodeAddress.geocode(...) using Named Credential "Valpak_API"
        // Endpoint: /ent/listdata/v1/AddressStandardizationAPI/GeocodeAddress
        // ----------------------------
        if (String.isBlank(addressOrZip)) {
            throw new AuraHandledException('Geocode input is blank (address/zip missing).');
        }

        String input = addressOrZip.trim();

        // Build request for new integration
        geoCodeAddress.AddressRequest a = new geoCodeAddress.AddressRequest();
        a.Country = 'US';

        // If zip-only, send Postal. Otherwise send full string as Address.
        if (isLikelyZip(input)) {
            a.Postal = normalizeZip(input);
        } else {
            a.Address = input;
        }

        geoCodeAddress.GeocodeResponse resp;
        try {
            resp = geoCodeAddress.geocode(new List<geoCodeAddress.AddressRequest>{ a });
        } catch (Exception e) {
            // LWC-friendly message
            throw new AuraHandledException('Geocode failed: ' + e.getMessage());
        }

        geoCodeAddress.FirstGeocodeResult first = geoCodeAddress.getFirstLocationDetails(resp);
        if (first == null || first.latitude == null || first.longitude == null) {
            throw new AuraHandledException('Unable to find location for: ' + addressOrZip);
        }

        GeoDTO g = new GeoDTO();
        g.lat = String.valueOf(first.latitude);   // y = latitude
        g.lng = String.valueOf(first.longitude);  // x = longitude
        return g;
    }

    // Helper: detect zip input like "03054" or "03054-1234"
    private static Boolean isLikelyZip(String s) {
        if (String.isBlank(s)) return false;
        return Pattern.matches('^\\d{5}(-\\d{4})?$', s.trim());
    }

    // Helper: strip weird characters, keep digits and hyphen
    private static String normalizeZip(String s) {
        if (String.isBlank(s)) return null;
        return s.trim().replaceAll('[^0-9\\-]', '');
    }

    // ==========================================================
    // Valpak B2B Callout + Mapping (unchanged)
    // ==========================================================
    private static List<Lead> fetchValpakB2B(
        SearchRequestDTO req,
        Decimal lat,
        Decimal lng,
        Decimal radius,
        Boolean onlyMyMarket
    ) {
        ProspectFinder_Controller.B2BDataSearchRequestContract b2bin =
            new ProspectFinder_Controller.B2BDataSearchRequestContract();

        b2bin.Radius = radius;
        b2bin.Latitude = lat;
        b2bin.Longitude = lng;
        b2bin.CategoryKeyword = req.businessKeyword;
        b2bin.RecordLimit = getMaxResults();

        // Years
        b2bin.LowerBoundaryYearEstablished =
            String.isEmpty(req.fromYear) ? null : Integer.valueOf(req.fromYear);
        b2bin.UpperBoundaryYearEstablished =
            String.isEmpty(req.toYear) ? null : Integer.valueOf(req.toYear);

        // Quick filters -> VF booleans
        Set<String> quick = new Set<String>(req.selectedQuickFilters == null ? new List<String>() : req.selectedQuickFilters);
        b2bin.IsSmallBusiness = quick.contains('SmallBusiness') ? true : null;
        b2bin.IsNewBusiness   = quick.contains('NewBusiness') ? true : null;
        b2bin.IsNonProfit     = quick.contains('Nonprofit') ? true : null;

        // Category/SubCategory -> NAIC codes
        if (req.category == 'All') {
            b2bin.Category = 0;
        } else {
            b2bin.NaicCodes = resolveNaicCodes(req.category, req.subCategory);
        }

        // Address info filters
        if (req.selectedAddressInfos != null) {
            for (String s : req.selectedAddressInfos) {
                if (s == 'Email') b2bin.ContainsEmail = true;
                else if (s == 'Website') b2bin.ContainsWebsiteUrl = true;
                else if (s == 'Facebook') b2bin.ContainsFacebookUrl = true;
                else if (s == 'GooglePlus') b2bin.ContainsGooglePlusUrl = true;
                else if (s == 'Instagram') b2bin.ContainsInstagramUrl = true;
                else if (s == 'LinkedIn') b2bin.ContainsLinkedinUrl = true;
                else if (s == 'Twitter') b2bin.ContainsTwitterUrl = true;
                else if (s == 'YouTube') b2bin.ContainsYoutubeUrl = true;
            }
        }

        // Budgets / Sales / Emp
        b2bin.RangeAdBudget = mapBudgets(req.selectedAdBudgets);
        b2bin.RangeLocationSales = mapSales(req.selectedLocationSales);
        b2bin.RangeEmployeeCount = mapEmployees(req.selectedEmployeeCounts);

        // Callout
        HttpRequest calloutReq = new HttpRequest();
        calloutReq.setMethod('POST');
        calloutReq.setTimeout(90000);

        String apiUrl = (String)Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c);
        calloutReq.setEndpoint(apiUrl + '/ent/listdata/v1/b2bdata/search');
        calloutReq.setHeader('Content-Type', 'application/json');

        String authKey = (String)Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_Key__c);
        calloutReq.setHeader('Authorization', 'Bearer ' + authKey);

        calloutReq.setBody(JSON.serialize(b2bin));

        Http h = new Http();
        HttpResponse res;
        try {
            res = h.send(calloutReq);
        } catch (Exception e) {
            throw new AuraHandledException('Error calling Valpak service: ' + e.getMessage());
        }

        if (res.getStatus() != 'OK') {
            return new List<Lead>();
        }

        List<ProspectFinder_Controller.B2BDataBusinessContract> b2bl =
            (List<ProspectFinder_Controller.B2BDataBusinessContract>)JSON.deserialize(
                res.getBody(),
                List<ProspectFinder_Controller.B2BDataBusinessContract>.class
            );

        // Existing Leads map
        Set<String> loadIds = new Set<String>();
        for (ProspectFinder_Controller.B2BDataBusinessContract c : b2bl) {
            loadIds.add(String.valueOf(c.DbUsaExecutiveId));
        }

        Map<String, Lead> existingByLoad = new Map<String, Lead>();
        for (Lead l : [
            SELECT Id, IsConverted, ZVP_Data_Load_ID__c
            FROM Lead
            WHERE ZVP_Data_Load_ID__c IN :loadIds
              AND ZVP_Data_Load_ID__c != ''
              AND OwnerId = :UserInfo.getUserId()
        ]) {
            existingByLoad.put(l.ZVP_Data_Load_ID__c, l);
        }

        // Franchise zip filter (only if onlyMyMarket = true)
        Set<String> franZips = new Set<String>();
        if (onlyMyMarket && String.isNotBlank(req.selectedFranchiseNumber)) {
            for (ZVP_Franchise_NTA_Route__c fnc : [
                SELECT ZVP_ZIP_Code__c
                FROM ZVP_Franchise_NTA_Route__c
                WHERE ZVP_FranchiseNTA__r.ZVP_Franchise_s_Number__c = :req.selectedFranchiseNumber
                  AND ZVP_FranchiseNTA__r.ZVP_Active__c = true
                  AND ZVP_Carrier_Count__c > 0
            ]) {
                franZips.add(fnc.ZVP_ZIP_Code__c);
            }
        }

        List<Lead> out = new List<Lead>();
        Set<Id> includedExisting = new Set<Id>();

        for (ProspectFinder_Controller.B2BDataBusinessContract c : b2bl) {
            String loadId = String.valueOf(c.DbUsaExecutiveId);

            Lead l = existingByLoad.containsKey(loadId) ? existingByLoad.get(loadId) : new Lead();
            if (l.IsConverted) continue;

            if (l.Id != null) {
                if (includedExisting.contains(l.Id)) continue;
                includedExisting.add(l.Id);
            }

            // Map fields
            l.Company = c.BusinessName;
            l.ZVP_Credit_Score__c = c.BusinessCreditScore;
            l.ZVP_Potential_Advertising_Budget__c = c.BusinessAdvertisingExpenseDesc;

            l.FirstName = c.ContactFirstName;
            l.LastName = String.isBlank(c.ContactLastName) ? c.ContactFirstName : c.ContactLastName;

            l.ZVP_Gender__c = c.ContactGender;
            l.Title = c.ContactTitle;
            l.Phone = c.ContactPhoneNumber;
            l.Fax = c.ContactFax;

            l.Street = Util.cleanupString(c.PhysicalAddress);
            l.City   = Util.cleanupString(c.PhysicalCity);
            l.State  = Util.cleanupString(c.PhysicalState);
            l.Country = 'US';

            String zipcode = c.PhysicalZip5;
            if (String.isNotBlank(c.PhysicalZip4)) zipcode += '-' + c.PhysicalZip4;
            l.PostalCode = Util.cleanupString(zipcode);

            // zip filter (LWC zip search)
            if (!String.isBlank(req.zip) && l.PostalCode != null) {
                if (!l.PostalCode.contains(req.zip)) continue;
            }

            // only my market filter
            if (onlyMyMarket && !franZips.isEmpty()) {
                String zip5 = Util.cleanupString(c.PhysicalZip5);
                if (!franZips.contains(zip5)) continue;
            }

            l.Email = Util.cleanupString(c.ContactEmail);
            l.Website = Util.cleanupString(c.UrlWebsite);
            l.ZVP_URL_facebook__c = Util.cleanupString(c.UrlFacebook);
            l.ZVP_URL_google_Plus__c = Util.cleanupString(c.UrlGooglePlus);
            l.ZVP_URL_instagram__c = Util.cleanupString(c.UrlInstagram);
            l.ZVP_URL_linkedIN__c = Util.cleanupString(c.UrlLinkedIn);
            l.ZVP_URL_twitter__c = Util.cleanupString(c.UrlTwitter);
            l.ZVP_URL_youtube__c = Util.cleanupString(c.UrlYoutube);

            l.ZVP_Business_Status_Description__c = Util.cleanupString(c.BusinessTypeDescription);
            l.ZVP_Leads_Franchise_Description__c = Util.cleanupString(c.FranchiseDescription);
            l.ZVP_Year_Established__c = Util.cleanupString(c.YearEstablished);

            if (Util.cleanupString(c.ProductionDate) != null) {
                l.ZVP_Production_Date__c = Date.valueOf(Util.cleanupString(c.ProductionDate));
            }

            l.ZVP_Flag_for_Deletion__c = c.Obsolete;
            l.ZVP_Data_Load_ID__c = loadId;

            l.Location__Latitude__s = c.PhysicalLatitude;
            l.Location__Longitude__s = c.PhysicalLongitude;

            l.ZVP_Location_Employee_Description__c = c.LocationEmployeeDesc;
            l.ZVP_Location_Sales_Description__c = c.LocationSalesDesc;
            l.ZVP_Non_Profit_Indicator__c = c.IsNonProfit;
            l.ZVP_Small_Business_Indicator__c = c.LocationIsSmallBusiness;
            l.ZVP_Home_Based_Indicator__c = c.LocationIsHomeBased;

            l.ZVP_Prospect_Finder_Source__c = 'Valpak';

            ZVP_NAIC__c n = Util.getNaicbyExtId(c.NAIC01Code);
            if (n != null) {
                l.ZVP_NAIC__c = n.Id;
                l.ZVP_VIC_Category1__c = n.ZVP_Category1__c;
                l.ZVP_VIC_Category2__c = n.ZVP_Category2__c;
            }

            out.add(l);
            if (out.size() >= getMaxResults()) break;
        }

        return out;
    }

    private static List<String> resolveNaicCodes(String category, String subCategory) {
        String soql = 'SELECT NAIC__c FROM ZVP_NAIC__c WHERE ZVP_Category1_ID__c < 10 AND ZVP_Category1_Name__c = :category';
        if (!String.isBlank(subCategory) && subCategory != 'All') {
            soql += ' AND ZVP_Category2_Name__c = :subCategory';
        }

        List<ZVP_NAIC__c> rows = Database.query(soql);
        List<String> codes = new List<String>();
        for (ZVP_NAIC__c r : rows) {
            if (r.NAIC__c != null && r.NAIC__c.length() == 6 && r.NAIC__c.isNumeric()) {
                codes.add(r.NAIC__c);
            }
        }
        return codes;
    }

    // ---- Map your LWC values -> VF enums ----
    private static List<ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract> mapBudgets(List<String> vals) {
        List<ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract> out =
            new List<ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract>();
        if (vals == null) return out;

        for (String v : vals) {
            if (v == '0_999') out.add(ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract.A_UpTo999);
            else if (v == '1000_4999') out.add(ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract.B_1000To4999);
            else if (v == '5000_14999') out.add(ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract.C_5000To14999);
            else if (v == '15000_24999') out.add(ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract.D_15000To24999);
            else if (v == '25000_99999') out.add(ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract.E_25000To99999);
            else if (v == '100000_plus') out.add(ProspectFinder_Controller.B2BDataSearchAdBudgetRangeContract.F_100000Plus);
        }
        return out;
    }

    private static List<ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract> mapEmployees(List<String> vals) {
        List<ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract> out =
            new List<ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract>();
        if (vals == null) return out;

        for (String v : vals) {
            if (v == '0_49') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.ABCD_UpTo49);
            else if (v == '50_99') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.E_50To99);
            else if (v == '100_249') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.F_100To249);
            else if (v == '250_499') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.G_250To499);
            else if (v == '500_999') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.H_500To999);
            else if (v == '1000_4999') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.I_1000To4999);
            else if (v == '5000_9999') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.J_5000To9999);
            else if (v == '10,000+') out.add(ProspectFinder_Controller.B2BDataSearchEmployeeCountRangeContract.K_10000Plus);
        }
        return out;
    }

    private static List<ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract> mapSales(List<String> vals) {
        List<ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract> out =
            new List<ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract>();
        if (vals == null) return out;

        for (String v : vals) {
            if (v == '0_500k') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.A_UpTo500k);
            else if (v == '500k_1m') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.B_500kTo1m);
            else if (v == '1m_2_5m') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.C_1mTo25m);
            else if (v == '2_5m_5m') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.D_25mTo5m);
            else if (v == '5m_10m') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.E_5mTo10m);
            else if (v == '10m_50m') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.F_10mTo50m);
            else if (v == '50m_100m') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.G_50mTo100m);
            else if (v == '$100M - $500M') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.H_100mTo500m);
            else if (v == '$500M - $1B') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.I_500mTo1b);
            else if (v == '$1B+') out.add(ProspectFinder_Controller.B2BDataSearchLocationSalesRangeContract.J_1bPlus);
        }
        return out;
    }
}