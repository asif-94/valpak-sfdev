public without sharing class ProspectFinder_Controller {
    
    //------------------------------------------------------------------------------
    /*                          Class Document
1. This is Prospect Finder Controler Class with all Variables and methods
This Class Uses the http REST Request to Valpak Service to find the Current Location and Businesses   
This class support to Save the Leads in Salesforce   
*/
    
    /*                          Class History
SP71 - Develop New Class For Prospect Finder
SP91 - Add code to Show Franchise Selection Screen when User has Multiple Franchises
in User Staff Table
Sp95 - Dupe Alerts Checking and Display Summary of Dupes and Allow to Save Non Dupes
Change the URL to App Manager w/ Secured key and URL w/o Pipe Symbole    
sp96 - Added Yellow Pages Functionality to Search Businesses and Update Leads   
SP112 - Cross Object Duplicates Detect and List on VF Page to Show to user with Leads, Accounts and Contacts Matched
*/
    
    //------------------------------------------------------------------------------
    
    public String currLong { get; set; }
    
    public String currLat { get; set; }
    
    public List<leadwrapper> LeadList {get; set;}
    
    public Integer CurrentLeadListPage {get; set;}
    public Integer TotalLeadListPages {
        get{
            return LeadList.size() / PageSize + ( Math.mod(LeadList.size(), PageSize) > 0 ? 1 : 0 );
        }
    }
    public Integer PageSize = 100;
    public Integer MaxResults = 500;
    
    public void PreviousPage(){
        CurrentLeadListPage--;
    }

    public Boolean NextPageDisabled {
        get{            
             return !(LeadList.size() - (PageSize * CurrentLeadListPage) > 0);
        }
    }
    
    public void NextPage(){
        CurrentLeadListPage++;
    }
    
    public List<Leadwrapper> getLlist() {
        List<Leadwrapper> results = new List<Leadwrapper>();
        
        Integer index = (PageSize * (CurrentLeadListPage - 1));               
        for(Integer count = 0; count < PageSize && index < LeadList.size(); index++){
            results.add(LeadList[index]);
            count++;
        }
        
        Boolean allSelected = true;
        for(Leadwrapper result : results){
            allSelected = allSelected && result.Selected;
        }
        SelectAll = allSelected;
        
        return results;
    }
    
    public Boolean SelectAll {get;set;}
    List<lead> selectedLeads = new List<lead> ();
    
    public String searchAddress { get; set; }
    public Decimal searchRadius { get; set; }
    public String searchZipCode { get; set; }
    public Boolean showMyMarketdata { get; set; }

    //public Date LeadSel{ get; set; }
        
    //public List<ZVP_NAIC__c> AllRealNaicCodes;  
    public List<ZVP_NAIC__c> SelectedNaicCodes;    
    public String SelectedCategory {get; set{
        SelectedCategory = value;
        SelectedSubCategory = 'All';
    }} 
    
    public String SelectedSubCategory {get; set{
        SelectedSubCategory = value;
        if(SelectedSubCategory == 'All'){
            SelectedNaicCodes = CategoryToNaic.get(SelectedCategory);
            /*for(ZVP_NAIC__c code : AllRealNaicCodes){
                if(SelectedCategory == 'All' || SelectedCategory == code.ZVP_Category1_Name__c){
                    SelectedNaicCodes.add(code);
                }
            }*/
        }else{
            SelectedNaicCodes = SubCategoryToNaic.get(SelectedSubCategory);  
            /*for(ZVP_NAIC__c code : AllRealNaicCodes){
                if(SelectedSubCategory == code.ZVP_Category2_Name__c){
                    SelectedNaicCodes.add(code);
                }
            }*/
        }
    }} 
    
    public List<SelectOption> CategoryOptions { get; set; }    
    public List<SelectOption> SubCategoryOptions { 
    	get{
            if(SelectedCategory == 'All'){
                return new List<SelectOption> { new SelectOption('All', 'All') };
            }
            
            return CategoryToSubCategoryOptions.get(SelectedCategory);
    	}
    }
    
    public Map<String, List<ZVP_NAIC__c>> CategoryToNaic;
    public Map<String, List<ZVP_NAIC__c>> SubCategoryToNaic;
    public Map<String, List<SelectOption>> CategoryToSubCategoryOptions;
        
    public Boolean ShowAdvancedSearch { get; set; }
    public pagereference AdvancedSearch_Show(){
        ShowAdvancedSearch = true;
        return null;
    }
    public pagereference AdvancedSearch_Hide(){
        ShowAdvancedSearch = false;        
        KeywordSearch = null;        
        YearEstablishedLowerBoundary = null;
        YearEstablishedUpperBoundary = null; 
        SelectedAddressInfos = new List<String>();
        SelectedAdBudgets = new List<String>();
        SelectedLocationSales = new List<String>();
		SelectedEmployeeCounts = new List<String>();
        return null;
    }
       
    //Public Boolean NewBusiness { get; set; }
    //Public Boolean NonProfit { get; set; }
    //Public Boolean SmallBusiness { get; set; }
    
    public List<String> SelectedAddressInfos { get; set;}
    
    public List<SelectOption> getAddressInfos() {
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption('ContainsEmail', 'Email'));
        options.add(new SelectOption('ContainsWebsiteUrl','Website'));
        options.add(new SelectOption('ContainsFacebookUrl','Facebook'));
        options.add(new SelectOption('ContainsGooglePlusUrl','Google+'));
        options.add(new SelectOption('ContainsInstagramUrl','Instagram'));
        options.add(new SelectOption('ContainsLinkedinUrl','LinkedIn'));
        options.add(new SelectOption('ContainsTwitterUrl','Twitter'));
        options.add(new SelectOption('ContainsYoutubeUrl','YouTube'));
        return options;
    }
    
    public List<String> SelectedAdBudgets { get; set;}
    
    public List<SelectOption> getAdBudgets() {
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption('A_UpTo999', '$0 - $999'));
        options.add(new SelectOption('B_1000To4999','$1,000 - $4,999'));
        options.add(new SelectOption('C_5000To14999','$5,000 - $14,999'));
        options.add(new SelectOption('D_15000To24999','$15,000 - $24,999'));
        options.add(new SelectOption('E_25000To99999','$25,000 - $99,999'));
        options.add(new SelectOption('F_100000Plus','$100,000+'));
        return options;
    }
    
    
    public List<String> SelectedLocationSales { get; set;}
    
    public List<SelectOption> getLocationSales() {
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption('A_UpTo500k', 'Up to $500k'));
        options.add(new SelectOption('B_500kTo1m','$500k - $1M'));
        options.add(new SelectOption('C_1mTo25m','$1M - $2.5M'));
        options.add(new SelectOption('D_25mTo5m','$2.5M - $5M'));        
        options.add(new SelectOption('E_5mTo10m', '$5M - $10M'));
        options.add(new SelectOption('F_10mTo50m','$10M - $50M'));
        options.add(new SelectOption('G_50mTo100m','$50M - $100M'));
        options.add(new SelectOption('H_100mTo500m','$100M - $500M'));
        options.add(new SelectOption('I_500mTo1b','$500M - $1B'));        
        options.add(new SelectOption('J_1bPlus','$1B+'));
        return options;
    } 
    
    public List<String> SelectedEmployeeCounts { get; set;}
    
    public List<SelectOption> getEmployeeCounts() {
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption('ABCD_UpTo49', 'Up to 49'));
        options.add(new SelectOption('E_50To99','50 - 99'));
        options.add(new SelectOption('F_100To249','100 - 249'));
        options.add(new SelectOption('G_250To499','250 - 499'));        
        options.add(new SelectOption('H_500To999', '500 - 999'));
        options.add(new SelectOption('I_1000To4999','1,000 - 4,999'));
        options.add(new SelectOption('J_5000To9999','5,000 - 9,999'));       
        options.add(new SelectOption('K_10000Plus','10,000+'));
        return options;
    }
    
    public String SelectedBusinessSize {get; set;}
    
    public List<SelectOption> getBusinessSizes() {
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption('All', 'Both'));
        options.add(new SelectOption('Small','Small'));
        options.add(new SelectOption('Large','Large'));
        return options;
    }
    
    public string SelectedBusinessMaturity {get; set;}
    
    public List<SelectOption> getBusinessMaturities() {
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption('All', 'Both'));
        options.add(new SelectOption('New','New'));
        options.add(new SelectOption('Established','Established'));
        return options;
    }
    
    public string SelectedOrganizationStatus {get; set;}
    
    public List<SelectOption> getOrganizationStatuses() {
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption('All', 'Both'));
        options.add(new SelectOption('Non Profit','Non Profit'));
        options.add(new SelectOption('For Profit','For Profit'));
        return options;
    }
       
    public String KeywordSearch { get; set; }
    
    public List<SelectOption> YearEstablishedOptions { get;set; }
    public String YearEstablishedLowerBoundary { get;set; }
    public String YearEstablishedUpperBoundary { get;set; }
    
    public SelectOption[] AddressTypesOptions { get; set; }
    
   
    public String msgText { get; set; }
    public boolean displayFranSel { get; set; }
    public SelectOption[] FranchiseSelOptions { get; set; }
    
    public String SelectFranchise { get; set; }
    public String SelectFranchiseNum { get; set; }
    
    // Add the URL Address to Remote Site Settings and get that from Custom Settings
    // public String ProspectFind_URI_BASE { get; set; }
    public String MapQuest_URI_BASE { get; set; }
    public String MapQuest_API_key { get; set; }
    // public String YeallowPages_API_Key { get; set; }
    // Type Selection Options Set and Get  
    // public String source = '1';
    public void hideFranSel() {
        displayFranSel = false;
        SelectFranchiseNum = [select AccountNumber from Account where Id = :SelectFranchise Limit 1]?.AccountNumber;

    }
        
    
    // Initialize a list to hold any duplicate records 
    private List<sObject> duplicateRecords;
    // Define variable that’s true if there are duplicate records 
    public boolean hasDuplicateResult { get; set; }
    
    Integer Leads_saved = 0;
    
    //------------------------------------------------------------------------------
    
    // Defualt Initialize Class method - Constructor
    public ProspectFinder_Controller() {
        
        LeadList = new List<leadwrapper>();
        CurrentLeadListPage = 1; 
        
        // this.ProspectFind_URI_BASE = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Prospect_Finder_URI__c);
        // this.ProspectFind_URI_BASE = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c) + '/pub/org/businesslistings/google';
        this.MapQuest_URI_BASE = (String) Valpak__c.getOrgDefaults().get(Valpak__c.MapQuest_URI_base__c);
        this.MapQuest_API_key = (String) Valpak__c.getOrgDefaults().get(Valpak__c.MapQuest_API_Key__c);
        // this.YeallowPages_API_Key = (String) Valpak__c.getOrgDefaults().get(Valpak__c.YeallowPages_API_Key__c);
        this.searchRadius = 1.0; // miles
        this.showMyMarketdata = true;
        this.searchZipCode = '';
        // this.SelectedType = 'restaurant%7Cbakery%7Cbar%7Ccafe%7Cfood%7Cmeal_delivery%7Cmeal_takeaway%7Cdining%7Cbeverage';
        // system.debug(this.ProspectFind_URI_BASE);
        system.debug(this.MapQuest_URI_BASE);
        system.debug(this.MapQuest_API_key);
        system.debug(this.searchRadius);
        
        this.AddressTypesOptions = new SelectOption[] { };
            /*
        this.AddressTypesOptions.add(new SelectOption('All', 'All'));
        this.AddressTypesOptions.add(new SelectOption('car_dealer%7Ccar_rental%7Ccar_repair%7Ccar_wash', 'Auto / Transportation'));
        this.AddressTypesOptions.add(new SelectOption('car_repair', 'Auto Maintenance'));
        this.AddressTypesOptions.add(new SelectOption('bakery', 'Bakery'));
        this.AddressTypesOptions.add(new SelectOption('beauty_salon', 'Beauty Salon'));
        this.AddressTypesOptions.add(new SelectOption('bowling_alley', 'Bowling Alley'));
        this.AddressTypesOptions.add(new SelectOption('car_dealer', 'Car Dealer'));
        this.AddressTypesOptions.add(new SelectOption('car_rental', 'Car Rental'));
        this.AddressTypesOptions.add(new SelectOption('car_wash', 'Car Wash'));
        this.AddressTypesOptions.add(new SelectOption('convenience_store', 'Convenience Store'));
        this.AddressTypesOptions.add(new SelectOption('restaurant%7Cbakery%7Cbar%7Ccafe%7Cfood%7Cmeal_delivery%7Cmeal_takeaway', 'Dining / Food / Beverage'));
        this.AddressTypesOptions.add(new SelectOption('aquarium%7Cbowling_alley%7Cgym%7Clodging%7Cmovie_rental%7Cmovie_theater%7Crv_park', 'Entertainment / Recreation / Leisure'));
        this.AddressTypesOptions.add(new SelectOption('food', 'Food'));
        
        this.AddressTypesOptions.add(new SelectOption('accounting%7Cfinance%7Clawyer%7Creal_estate_agency%7Cbeauty_salon%7Cinsurance_agency%7Claundry%7Cmoving_company%7Cparking%7Cschool%7Cstorage%7Ctravel_agency%7Cuniversity', 'General Services'));
        this.AddressTypesOptions.add(new SelectOption('gym', 'Gym'));
        this.AddressTypesOptions.add(new SelectOption('electrician%7Cgeneral_contractor%7Clocksmith%7Cpainter%7Cplumber%7Croofing_contractor%7Chardware_store%7Chome_goods_store', 'Home / Garden'));
        this.AddressTypesOptions.add(new SelectOption('dentist%7Cdoctor%7Chealth%7Chospital%7Cpharmacy%7Cphysiotherapist%7Cspa%7Cveterinary_care', 'Medical'));
        this.AddressTypesOptions.add(new SelectOption('movie_theater', 'Movie Theater'));
        
        this.AddressTypesOptions.add(new SelectOption('plumber', 'Plumber'));
        this.AddressTypesOptions.add(new SelectOption('restaurant', 'Restaurant'));
        this.AddressTypesOptions.add(new SelectOption('bicycle_store%7Cbook_store%7Cclothing_store%7Cconvenience_store%7Cdepartment_store%7Celectronics_store%7Cflorist%7Cfurniture_store%7Cgas_station%7Cgrocery_or_supermarket%7Chair_care%7Cjewelry_store%7Cpet_store%7Cshoe_store%7Cshopping_mall%7Cstore', 'Retail'));
        
        this.AddressTypesOptions.add(new SelectOption('veterinary_care', 'Veterinary Care'));
        this.AddressTypesOptions.add(new SelectOption('Other', 'Other'));
        
        
        this.AddressTypesOptions.add(new SelectOption('All', 'All'));
        this.AddressTypesOptions.add(new SelectOption('car_dealer%7Ccar_rental%7Ccar_repair%7Ccar_wash%7Cauto%7Ctransportation', 'Auto / Transportation'));
        SelectOption defaultOption = new SelectOption('restaurant%7Cbakery%7Cbar%7Ccafe%7Cfood%7Cmeal_delivery%7Cmeal_takeaway%7Cdining%7Cbeverage', 'Dining / Food / Beverage');
        this.AddressTypesOptions.add(defaultOption);
        this.AddressTypesOptions.add(new SelectOption('aquarium%7Cbowling_alley%7Clodging%7Cmovie_rental%7Cmovie_theater%7Crv_park%7Centertainment', 'Entertainment / Recreation / Leisure'));
        this.AddressTypesOptions.add(new SelectOption('accounting%7Cfinance%7Clawyer%7Creal_estate_agency%7Cbeauty_salon%7Cinsurance_agency%7Claundry%7Cmoving_company%7Cparking%7Cschool%7Cstorage%7Ctravel_agency%7Cuniversity', 'General Services'));
        this.AddressTypesOptions.add(new SelectOption('beauty_salon%7Cgym%7Chair_care%7Cspa%7Cphysiotherapist', 'Health / Beauty / Fitness'));
        this.AddressTypesOptions.add(new SelectOption('electrician%7Cgeneral_contractor%7Clocksmith%7Cpainter%7Cplumber%7Croofing_contractor%7Chardware_store%7Chome_goods_store%7Cgarden', 'Home / Garden'));
        this.AddressTypesOptions.add(new SelectOption('dentist%7Cdoctor%7Chealth%7Chospital%7Cpharmacy%7Cphysiotherapist%7Cspa%7Cveterinary_care%7Cmedical', 'Medical'));
        this.AddressTypesOptions.add(new SelectOption('Other', 'Other'));
        this.AddressTypesOptions.add(new SelectOption('bicycle_store%7Cbook_store%7Cclothing_store%7Cconvenience_store%7Cdepartment_store%7Celectronics_store%7Cflorist%7Cfurniture_store%7Cgas_station%7Cgrocery_or_supermarket%7Chair_care%7Cjewelry_store%7Cpet_store%7Cshoe_store%7Cshopping_mall%7Cstore%7Cretail', 'Retail'));
        
        
        this.SelectedType = defaultOption.getValue();
        */
        duplicateRecords = new List<Sobject>();
        call_select_franchise(); // Call Select Franchise to choose Franchise
        
        YearEstablishedLowerBoundary = null;
        YearEstablishedUpperBoundary = null;
        SelectedAddressInfos = new List<String>();
        SelectedAdBudgets = new List<String>();
        SelectedLocationSales = new List<String>();
		SelectedEmployeeCounts = new List<String>();
        SelectedNaicCodes = new List<ZVP_NAIC__c>();
        SelectedBusinessSize = 'All';
        SelectedBusinessMaturity = 'All';
        SelectedOrganizationStatus = 'All';
        SetupYearEstablishedOptions();
        SetupCategoryOptions();
        //AllRealNaicCodes = new List<ZVP_NAIC__c>();
        
    } // Constructor
    //------------------------------------------------------------------------------
    
    private void SetupYearEstablishedOptions(){
        YearEstablishedOptions = new List<SelectOption>();
        YearEstablishedOptions.add(new SelectOption('', ''));
        for(Integer i = System.Today().year(); i >= 1600; i--){
            YearEstablishedOptions.add(new SelectOption(String.valueOf(i), String.valueOf(i)));
        }
    }
    
    private void SetupCategoryOptions(){  
        // Query NAIC data, use order by for loop optimization
        List<ZVP_NAIC__c> allNaicCodes = [SELECT Id, Name, NAIC__c, ZVP_Category1_Name__c, ZVP_Category2_Name__c
                                          FROM ZVP_NAIC__c
                                          WHERE ZVP_Category1_ID__c < 10
                                          ORDER BY ZVP_Category1_ID__c, ZVP_Category2_Name__c];
        // Initialize class values
        CategoryOptions = new List<SelectOption>();           
        CategoryToNaic = new Map<String, List<ZVP_NAIC__c>>();
        SubCategoryToNaic = new Map<String, List<ZVP_NAIC__c>>();
        CategoryToSubCategoryOptions = new Map<String, List<SelectOption>>();
        
        // Temp values
        String currentCat1 = 'All';
        String currentCat2 = 'All';
        List<ZVP_NAIC__c> currentCat1Codes = new List<ZVP_NAIC__c>();        
        List<ZVP_NAIC__c> currentCat2Codes = new List<ZVP_NAIC__c>();
        //AllRealNaicCodes = new List<ZVP_NAIC__c>();
        List<SelectOption> category1Options = new List<SelectOption> { new SelectOption(currentCat1, currentCat1) };
        List<SelectOption> currentCat2Options = new List<SelectOption> { new SelectOption(currentCat2, currentCat2) };        
            
        // For each NAIC code
        for(ZVP_NAIC__c code : allNaicCodes){
            // Only use 'REAL' NAIC codes
            if(code.NAIC__c.length() == 6 && code.NAIC__c.isNumeric()){
                // Check if the last cat2 is the same as this code. If not, add old to list
                if(currentCat2 != code.ZVP_Category2_Name__c){
                    SubCategoryToNaic.put(currentCat2, currentCat2Codes);
                    currentCat2 = code.ZVP_Category2_Name__c;
                    currentCat2Codes = new List<ZVP_NAIC__c>(); 
                    // Check if the last cat1 is the same as this code. If not, add old to list
                    if(currentCat1 != code.ZVP_Category1_Name__c){
                        CategoryToNaic.put(currentCat1, currentCat1Codes);
                        CategoryToSubCategoryOptions.put(currentCat1, currentCat2Options);
                        currentCat1 = code.ZVP_Category1_Name__c;
                        currentCat1Codes = new List<ZVP_NAIC__c>(); 
                        category1Options.add(new SelectOption(currentCat1, currentCat1));
                        currentCat2Options = new List<SelectOption> { new SelectOption('All', 'All') };
                    }      
                    
                    currentCat2Options.add(new SelectOption(currentCat2, currentCat2));        
                }
                
                currentCat1Codes.add(code);
                currentCat2Codes.add(code);
                //AllRealNaicCodes.add(code);
        	}
        }
        // Add last category mappings        
        CategoryToSubCategoryOptions.put(currentCat1, currentCat2Options);
        CategoryToNaic.put(currentCat1, currentCat1Codes);
        SubCategoryToNaic.put(currentCat2, currentCat2Codes);
            
        List<String> cat2s = new List<String>();
        for(String s : CategoryToSubCategoryOptions.keySet()){
            for(SelectOption sos : CategoryToSubCategoryOptions.get(s)){
                /*for(SelectOption so : sos){
                    cat2s.add(so.getValue());
                }*/
                cat2s.add(sos.getValue());
            }
        }
        
        System.debug('CategoryToSubCategoryOptions.values(): ' + JSON.serialize(cat2s));
        
        // Set default value to Dining
        CategoryOptions = category1Options;
        SelectedCategory = category1Options[2].getValue();        
    }
    
    public void call_select_franchise() {
        
        string tmpstrIds = '';
        // If user is Not in User Staff Table (Not Associated to Any Franchise ) raise Error
        List<ZVP_UserStaff__c> lst_UserStaff = [Select z.ZVP_User__c, z.ZVP_Account__c,
                                                z.ZVP_Account__r.AccountNumber, z.ZVP_Account__r.Name,
                                                z.Name
                                                From ZVP_UserStaff__c z
                                                where z.ZVP_User__c = :userinfo.getUserId()
                                                and z.ZVP_Account__r.Type = 'Franchise'
                                                and z.ZVP_Active__c = true
                                               // and z.ZVP_Account__r.AccountNumber != '3061'
                                                and z.Name != '' order by Name];
        if (lst_UserStaff.size() == 0) {
            apexpages.Message msgText = new Apexpages.Message(ApexPages.Severity.Error,
                                                            'Your User Account is Not Associated with any franchise. ' +
                                                            ' You are not allowed to Add Leads.');
            apexpages.addmessage(msgText);
            return;
        }
        
        // Assign Franchise, if User in one Franchise in User Staff     
        if (lst_UserStaff.size() == 1) {
            SelectFranchise = lst_UserStaff[0].ZVP_Account__c; // Assign 1 Franchise Found
            SelectFranchiseNum = lst_UserStaff[0].ZVP_Account__r.AccountNumber;
            
            return;
        }
        // If User Exists in Multiple Franchises then Open Franchise Selection Page          
        if (lst_UserStaff.size() > 1) { // More than 1 Franchise and Franchise Not Selected
            if (SelectFranchise == null) { // Franchise Selection has No Value
                displayFranSel = true;
                
                this.FranchiseSelOptions = new SelectOption[] { };
                    for (ZVP_UserStaff__c us : lst_UserStaff) {
                        if (tmpstrIds.contains(us.ZVP_Account__c)) continue; // Already in Select Options
                        this.FranchiseSelOptions.add(new SelectOption(
                            us.ZVP_Account__c,
                            us.ZVP_Account__r.AccountNumber + ' - ' + us.ZVP_Account__r.Name));
                        tmpstrIds = tmpstrIds + us.ZVP_Account__c;
                    }
            } // Fran Sel Null
        } // >1 Franchise Statff
        
        
        
    }
    
    
    // Return duplicate records to the Visualforce page for display 
    public List<sObject> getDuplicateRecords() {
        return this.duplicateRecords;
    }
    public List<Lead> getDuplicateLeads() {
        List<Lead> llst = New List<Lead> ();
        for (sobject s : duplicateRecords) {
            if (s.id.getSobjectType() == Schema.Lead.SObjectType)
                llst.add((Lead) s);
        }
        return llst;
    }
    
    public List<Account> getDuplicateAccounts() {
        List<Account> alst = New List<Account> ();
        for (sobject s : duplicateRecords) {
            if (s.id.getSobjectType() == Schema.Account.SObjectType)
                alst.add((Account) s);
        }
        return alst;
    }
    public List<Contact> getDuplicateContacts() {
        List<Contact> clst = New List<Contact> ();
        for (sobject s : duplicateRecords) {
            if (s.id.getSobjectType() == Schema.Contact.SObjectType)
                clst.add((Contact) s);
        }
        return clst;
    }
    
    
    // get Field Values from Class into VF Page
    public String getSearchAddress() {
        return searchAddress;
    }
    public String getsearchZipCode() {
        return searchZipCode;
    }
    //------------------------------------------------------------------------------
    
    // Call Current Location Address from the VF Page
    public PageReference getCurrentGeoLocation() {
        //searchAddress = 'your Address';
        searchAddress = getCurrentLocation();
        return null;
    }
    
    // Get the Current Location based on Longiture and Latitiude Values From Java http Request    
    public String getCurrentLocation() {
        
        string cAddr;
        
        if (currLat == null || currLat == '') {
            apexpages.Message msgText = new Apexpages.Message(ApexPages.Severity.Error,
                                                              'Unable to find GPS location, check Location Services settings or contact Support Center.');
            apexpages.addmessage(msgText);
            return null;
        }
        
        String url;
        url = this.MapQuest_URI_BASE + 'reverse?key=' + this.MapQuest_API_Key +
            '&location=' + currLat + ',' + currLong + '&outFormat=JSON';
        system.debug('URL:' + url);
        //String jsonData = getMapQuestResponse(url);
        HttpResponse res = getMapQuestResponse(url);
        if (res == null) return null;
        String jsonData = res.getBody();
        system.debug('jsonData:' + jsonData);
        Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(jsonData);
        List<Object> results = (List<Object>) m.get('results');
        Map<String, Object> locations = (Map<String, Object>) results[0];
        List<Object> Locs = (List<Object>) locations.get('locations');
        Map<String, Object> LocAddr = (Map<String, Object>) Locs[0];
        //system.debug('Loc Addr Map:' + LocAddr); 
        //
        String City;
        String State;
        String Country;
        
        String street = Util.strFind((String) LocAddr.get('street'));
        String adminArea1 = Util.strFind((String) LocAddr.get('adminArea1'));
        String adminArea1Type = Util.strFind((String) LocAddr.get('adminArea1Type'));
        String adminArea2 = Util.strFind((String) LocAddr.get('adminArea2'));
        String adminArea2Type = Util.strFind((String) LocAddr.get('adminArea2Type'));
        String adminArea3 = Util.strFind((String) LocAddr.get('adminArea3'));
        String adminArea3Type = Util.strFind((String) LocAddr.get('adminArea3Type'));
        String adminArea4 = Util.strFind((String) LocAddr.get('adminArea4'));
        String adminArea4Type = Util.strFind((String) LocAddr.get('adminArea4Type'));
        String adminArea5 = Util.strFind((String) LocAddr.get('adminArea5'));
        String adminArea5Type = Util.strFind((String) LocAddr.get('adminArea5Type'));
        String adminArea6 = Util.strFind((String) LocAddr.get('adminArea6'));
        String adminArea6Type = Util.strFind((String) LocAddr.get('adminArea6Type'));
        String postalCode = Util.strFind((String) LocAddr.get('postalCode'));
        if (adminArea5Type == 'City') City = adminArea5;
        if (adminArea4Type == 'City') City = adminArea4;
        if (adminArea3Type == 'State') State = adminArea3;
        if (adminArea4Type == 'State') State = adminArea4;
        if (adminArea1Type == 'Country') Country = adminArea1;
        
        cAddr = street + ',' + city + ',' + State + ',' + postalCode + ',' + Country;
        return cAddr;
        
    } // End of get Current Location Class
    
    
    //------------------------------------------------------------------------------
    
    
    // Define Lead Wrapper Class with Other Info to hold along with Lead    
    public class leadwrapper
    {
        
        public Lead ld { get; set; }
        public Boolean selected { get; set; }
        public Boolean existing_lead { get; set; }
        public string address1 { get; set; }
        public string firstlastname { get; set; }
        public string dataSource { get; set; }
        public string labelExisting { get; set; }
        
        public leadwrapper(Lead l)
        {
            ld = l;
            address1 = l.city + ',' + l.state + '-' + l.PostalCode + ' ' + l.country;
            firstlastname = l.firstname + ' ' + l.lastname ;
            selected = false;
            if (l.id != null){
                existing_lead = true;
                labelExisting = 'Update';                
            }else{
                existing_lead = false;
                labelExisting = 'Add New';                
            }
        }
    } // Lead Wrapper
    
    //------------------------------------------------------------------------------
    
    /*public void findYellowPagesBusiness() {

        String urlEndpoint;
        String yp_selectType;
        
        String yp_authorization_Key = (String) Valpak__c.getOrgDefaults().get(Valpak__c.YeallowPages_API_Key__c);
        
        yp_selectType = SelectedType.replace('%7C', ',');
        yp_selectType = yp_selectType.replace('_', '');
        System.debug('yp selection Type: ' + yp_selectType);
        if (yp_selectType.contains('All')) yp_selectType = 'restaurant,Medical,GeneralServices';
        if (yp_selectType.contains('restaurant')) yp_selectType = 'restaurant';
        if (yp_selectType.contains('movie_theater')) yp_selectType = 'movie';
        if (yp_selectType.contains('aquarium')) yp_selectType = 'recreation';
        if (yp_selectType.contains('finance')) yp_selectType = 'school,accounting,parking';
        if (yp_selectType.contains('dentist')) yp_selectType = 'Medical';
        if (yp_selectType.contains('store')) yp_selectType = 'Retail';
        if (yp_selectType.contains('painter')) yp_selectType = 'Home,Garden';
        if (yp_selectType.contains('car_dealer')) yp_selectType = 'Auto,wash,rental';
        if (yp_selectType.contains('repair')) yp_selectType = 'Auto,repair,maintenance';
        if (yp_selectType == 'Other')
        yp_selectType = seltypeOther;
        if (yp_selectType == '') yp_selectType = 'Other';
        
        urlEndpoint = 'http://pubapi.yp.com/search-api/search/devapi/search?searchloc=' + currLat + ':' + currLong +
        '&term=' + yp_selectType +
        '&format=json&sort=distance' +
        '&radius=' + SearchRadius +
        '&listingcount=40' +
        '&key=' + YeallowPages_API_Key;
        //'&listingcount=40&key=s66j1nx8x2';
        system.debug(urlEndpoint);
        String jsonData = getRestResponse(urlEndpoint);
        system.debug('YP Response:' + jsonData);
        if (jsonData == null) return;
        YellowPages_API_Class ypobj;
        try {
        ypobj = YellowPages_API_Class.parse(jsonData);
        }
        catch(Exception e) {
        }
        
        system.debug('YP Object:' + ypobj);
        if (ypobj == null) return;
        system.debug('YP SearchResult:' + ypobj.searchResult);
        system.debug('YP SearchListings:' + ypobj.searchResult.SearchListings);
        
        system.debug('YP SearchListing:' + ypobj.searchResult.SearchListings.SearchListing[0]);
        
        
        
        for (YellowPages_API_Class.SearchListing sl : ypobj.searchResult.SearchListings.SearchListing) {
        system.debug('YP Search List:' + sl);
        Lead l = new lead();
        
        // Find Lead from System with the same Key, if Found then Update the Existing Lead instead of creating New Lead            
        string temp_loadid = string.valueof(sl.listingId);
        List<Lead> leadfound = [SELECT Id, Name, isConverted FROM Lead WHERE ZVP_Data_Load_ID__c = :temp_loadid
        and Ownerid = :userinfo.getUserId()
        Limit 1];
        if (!leadfound.isEmpty()) l = leadfound[0];
        if (l.isConverted) continue; // Ignore Already Converted Leads
        l.company = sl.businessName;
        l.LastName = '';
        l.phone = sl.phone;
        l.street = sl.street;
        l.city = sl.city;
        l.state = sl.state;
        l.country = 'US';
        l.postalcode = string.valueof(sl.zip);
        if ( l.postalcode.length() == 4)
        l.postalcode = '0' + l.postalcode;
        
        l.ZVP_Data_Load_ID__c = string.valueof(sl.listingId);
        l.location__latitude__s = Decimal.valueOf(sl.latitude);
        l.location__longitude__s = Decimal.valueOf(sl.longitude);
        l.ZVP_Prospect_Finder_Source__c = 'Yellow Pages';
        
        
        // Get the YP Address Details for Each Listing and get Email/Web
        
        urlEndpoint = 'http://pubapi.yp.com/search-api/search/devapi/details?listingid=' + sl.listingId +
        '&format=json' +
        '&key=' + YeallowPages_API_Key;
        system.debug(urlEndpoint);
        String jsonData2 = getRestResponse(urlEndpoint);
        system.debug('YPAddress Response:' + jsonData2);
        if (Util.isBlank(jsonData2)) return;
        Map<String, Object> m1 = (Map<String, Object>) JSON.deserializeUntyped(jsonData2);
        system.debug('YP M1:' + m1);
        Map<String, Object> m2 = (Map<String, Object>) m1.get('listingsDetailsResult');
        system.debug('YP M2:' + m2);
        Map<String, Object> m3 = (Map<String, Object>) m2.get('listingsDetails');
        system.debug('YP M3:' + m3);
        List<Object> m3ld = (List<Object>) m3.get('listingDetail');
        for (Object o : m3ld) {
        Map<String, Object> p = (Map<String, Object>) o;
        System.debug('YP M3 LD:' + p);
        // Get Email/Web Site or Extra Emails/Extra Web Sites                                                   
        l.Email = (string) p.get('email');
        
        Map<String, Object> extEmailmap;
        if (l.Email != null && p.get('extraEmails') != '') {
        extEmailmap = (Map<String, Object>) p.get('extraEmails');
        System.debug('YP Ext Email map:' + extEmailmap);
        List<Object> extEl = (List<Object>) extEmailmap.get('extraEmail');
        System.debug('YP Ext Email lst:' + extEl);
        l.Email = (String) extEl[0];
        }
        
        l.Website = (string) p.get('websiteURL');
        
        Map<String, Object> extWebmap;
        if (l.Website != null && p.get('extraWebsiteURLs') != '') {
        extWebmap = (Map<String, Object>) p.get('extraWebsiteURLs');
        System.debug('YP Ext Web map:' + extWebmap);
        List<Object> extwl = (List<Object>) extWebmap.get('extraWebsiteURL');
        System.debug('YP Ext Web lst:' + extwl);
        l.Website = (String) extwl[0];
        }
        if (l.Website != '')
        l.Website = EncodingUtil.urlDecode(
        l.Website.substring(l.Website.indexOf('dest=') + 5),
        'UTF-8');
        
        }
        
        leadwrapper lgp = new leadwrapper(l);
        lgp.dataSource = 'YP';
        leadList.add(lgp);
        
        
        } // For all Search List 
        
        
        
        
    } // YP Businesses */
    
    //------------------------------------------------------------------------------
    /*public void findGooglePlacesBusiness() {
        string gp_SelectedType;
        
        gp_SelectedType = SelectedType;
        if (SelectedType == 'Other')
        gp_SelectedType = seltypeOther;
        
        String urlEndpoint;
        urlEndpoint = ProspectFind_URI_BASE + '?latitude=' + currLat + '&longitude=' + currLong +
        '&radius=' + SearchRadius + '&type=' + gp_SelectedType;
        system.debug(urlEndpoint);
        String jsonData = getJSONResponse(urlEndpoint);
        system.debug('Valpak Json Response:' + jsonData);
        if (jsonData == null) return;
        
        valpakGooglePlacesResponse pf = (valpakGooglePlacesResponse) JSON.deserialize(jsonData, ProspectFinder_Controller.valpakGooglePlacesResponse.class);
        //system.debug(pf);
        if (pf.BusinessListingVOs != null) {
        for (BusinessListingVOline lline : pf.BusinessListingVOs) {
        
        if (lline.phoneNumber == '' &&
        (lline.addressLine1 == '' || lline.addressLine1 == 'null'))
        continue;
        
        Lead l = new lead();
        // Find Lead from System with the same Key, if Found then Update the Existing Lead instead of creating New Lead            
        List<Lead> leadfound = [SELECT Id, Name, isConverted FROM Lead WHERE ZVP_Data_Load_ID__c = :lline.googlePlaceId
        and Ownerid = :userinfo.getUserId()
        Limit 1];
        if (!leadfound.isEmpty()) l = leadfound[0];
        if (l.isConverted) continue; // Ignore Already Converted Leads
        
        l.company = lline.businessName;
        
        l.firstname = lline.firstName;
        l.lastname = lline.lastName;
        if (l.lastname == '') l.lastname = l.firstname;
        l.phone = lline.phoneNumber;
        l.street = Util.cleanupString(lline.addressLine1 + ' ' + lline.addressLine2);
        l.city = Util.cleanupString(lline.city);
        l.state = Util.cleanupString(lline.state);
        l.country = Util.cleanupString(lline.country);
        l.email = Util.cleanupString(lline.emailAddress);
        l.website = Util.cleanupString(lline.website);
        l.postalcode = Util.cleanupString(lline.postalCode);
        l.ZVP_Data_Load_ID__c = lline.googlePlaceId;
        l.location__latitude__s = Decimal.valueOf(lline.latitude);
        l.location__longitude__s = Decimal.valueOf(lline.longitude);
        l.ZVP_Prospect_Finder_Source__c = 'Google Places';
        
        leadwrapper lgp = new leadwrapper(l);
        lgp.dataSource = 'GP';
        leadList.add(lgp);
        
        } // Lead Lines
        } // Return Object from Service has Results
        
    }*/
    //------------------------------------------------------------------------------
    // Valpak Pool B2B Business API
    public void findValpakB2BBusinesses(){
        
        String jsonDataRet;
        string vp_selectType;
        
        Http h = new Http();
        HttpRequest req = GetValpakB2BRequest();
        
        try {
            HttpResponse res = h.send(req);
            System.debug('Ret Status:' + res.getStatus() );
            if (res.getStatus() != 'OK') {
                return ;
            }
            jsonDataRet = res.getBody();
            System.debug('Return Json Data' + jsonDataRet);
            if ( jsonDataRet == null ) return;
        } 
        catch(Exception e) {             
            System.debug('Error calling service: ' + e.getMessage());
            return ; 
        }
        set<string> dlset = new set<string>();
        map<string,Lead> leadfound = new map<String,Lead>();
        //Set<String> DbUsaExecutiveIds = new Set<String>();
        Set<Id> leadsUpdIds = New Set<Id>();

        list<B2BDataBusinessContract> b2bl = (List<B2BDataBusinessContract>) JSON.deserialize(jsonDataRet, List<ProspectFinder_Controller.B2BDataBusinessContract>.class);
        
        // Find Lead from System with the same Key, if Found then Update the Existing Lead instead of creating New Lead            
        for ( B2BDataBusinessContract lline: b2bl){
            dlset.add(string.valueof(lline.DbUsaExecutiveId));
        }
        for ( Lead l: [SELECT Id, Name, isConverted, ZVP_Data_Load_ID__c FROM Lead WHERE ZVP_Data_Load_ID__c in :dlset
                        and ZVP_Data_Load_ID__c <> ''
                        and Ownerid = :userinfo.getUserId()] ) {
                            leadfound.put(l.ZVP_Data_Load_ID__c, l);
                        }
        // Find the Zip Codes Mailing for the Market
        Set<String> franZips = new Set<String>();
        for ( ZVP_Franchise_NTA_Route__c fnc: [select Name, ZVP_FranchiseNTA__r.Name, ZVP_ZIP_Code__c, ZVP_Carrier_Count__c,    ZVP_FranchiseNTA__r.ZVP_State__c  
            from ZVP_Franchise_NTA_Route__c 
            where ZVP_FranchiseNTA__r.ZVP_Franchise_s_Number__c = :SelectFranchiseNum
            and ZVP_FranchiseNTA__r.ZVP_Active__c = true 
            and ZVP_Carrier_Count__c > 0 ]) {
                franZips.add(fnc.ZVP_ZIP_Code__c);
        }

        for ( B2BDataBusinessContract lline: b2bl){

            string strloadid = string.valueof(lline.DbUsaExecutiveId);
            
            


            Lead l = new lead();
            
            
            if (leadfound.get(strloadid) != null) 
                l = leadfound.get(strloadid);
            if (l.isConverted) continue; // If converted Lead exists, start with that instead of a new Lead
            
            // Same Lead Id Already Exists in the List Skip it, so Duplicates not Insert/Update
            if ( l.id <> null){
                if (leadsUpdIds.contains(l.id) == true) {
                    continue;
                }
                leadsUpdIds.add(l.id);
            }

            

            l.company = lline.BusinessName;
            l.ZVP_Credit_Score__c = lline.BusinessCreditScore;
            l.ZVP_Potential_Advertising_Budget__c = lline.BusinessAdvertisingExpenseDesc;
            l.firstname = lline.ContactFirstName;
            l.lastname = lline.ContactLastName;
            if (l.lastname == '') l.lastname = l.firstname;
            l.zvp_gender__c = lline.ContactGender;
            l.Title = lline.ContactTitle;
            l.phone = lline.ContactPhoneNumber;
            l.Fax = lline.ContactFax;
            l.street = Util.cleanupString(lline.PhysicalAddress );
            l.city = Util.cleanupString(lline.PhysicalCity);
            l.state = Util.cleanupString(lline.PhysicalState);
            l.country = 'US';
            
            String zipcode = lline.PhysicalZip5; 
            if(string.isNotEmpty(lline.PhysicalZip4)) zipcode += '-' + lline.PhysicalZip4;
            l.postalcode = Util.cleanupString(zipcode);

            if ( searchZipCode != '' && l.postalcode <> null){  // Filter to Single Zip Entered
                if ( ! l.postalcode.contains(searchZipCode))  Continue; // Skip Zip Code Not Match
            }
            String zip5 = Util.cleanupString(lline.PhysicalZip5);
            if ( showMyMarketdata == true && franZips.size() > 0){
                if ( !franZips.contains(zip5)) Continue;    // Skip If not Franchise Carrier Zip
            }
            l.email = Util.cleanupString(lline.ContactEmail);
            l.website = Util.cleanupString(lline.UrlWebsite);
            l.ZVP_URL_facebook__c  = Util.cleanupString(lline.UrlFacebook);
            l.ZVP_URL_google_Plus__c = Util.cleanupString(lline.UrlGooglePlus);
            l.ZVP_URL_instagram__c = Util.cleanupString(lline.UrlInstagram);
            l.ZVP_URL_linkedIN__c = Util.cleanupString(lline.UrlLinkedIn);
            l.ZVP_URL_twitter__c = Util.cleanupString(lline.UrlTwitter);
            l.ZVP_URL_youtube__c = Util.cleanupString(lline.UrlYoutube);
            l.ZVP_Business_Status_Description__c = Util.cleanupString(lline.BusinessTypeDescription);
            l.ZVP_Leads_Franchise_Description__c = Util.cleanupString(lline.FranchiseDescription);
            l.ZVP_Year_Established__c = Util.cleanupString(lline.YearEstablished);
            //system.debug('Prod Date:' + lline.ProductionDate);
            if ( Util.cleanupString(lline.ProductionDate) <> null)
                l.ZVP_Production_Date__c = date.Valueof(Util.cleanupString(lline.ProductionDate));
            l.ZVP_Flag_for_Deletion__c = lline.Obsolete;
            l.ZVP_Data_Load_ID__c = strloadid;
            l.location__latitude__s = lline.PhysicalLatitude;
            l.location__longitude__s = lline.PhysicalLongitude;
            l.ZVP_Location_Employee_Description__c = lline.LocationEmployeeDesc;
            l.ZVP_Location_Sales_Description__c = lline.LocationSalesDesc;
            l.ZVP_Non_Profit_Indicator__c = lline.IsNonProfit;
            l.ZVP_Small_Business_Indicator__c = lline.LocationIsSmallBusiness;
            l.ZVP_Home_Based_Indicator__c = lline.LocationIsHomeBased;
            l.ZVP_Prospect_Finder_Source__c = 'Valpak';
            
            
            ZVP_NAIC__c n = util.getNaicbyExtId(lline.NAIC01Code);
            if ( n != null ) {
                l.ZVP_NAIC__c = n.id;
                l.ZVP_VIC_Category1__c = n.ZVP_Category1__c;
                l.ZVP_VIC_Category2__c = n.ZVP_Category2__c;
            }
            
            leadwrapper lgp = new leadwrapper(l);
            lgp.dataSource = 'VP';
            leadList.add(lgp);         
        }          // For all B2b Leads            
        return;
        
    }  // B2B Service
    
    private HttpRequest GetValpakB2BRequest(){
        
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setTimeout(90000);       // 90 Sec
        String valpak_api_url = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c);
        req.setEndpoint( valpak_api_url + '/ent/listdata/v1/b2bdata/search');
        req.setHeader('Content-Type', 'application/json');
        system.debug('Valpak Pool End Point:' + req.getEndpoint() );
        
        B2BDataSearchRequestContract b2bin = new B2BDataSearchRequestContract();
        b2bin.Radius = SearchRadius;
        b2bin.Latitude = Decimal.valueOf(currLat);
        b2bin.Longitude = Decimal.valueOf(currLong);      
        b2bin.CategoryKeyword = KeywordSearch;
        b2bin.LowerBoundaryYearEstablished = String.isEmpty(YearEstablishedLowerBoundary) ? null : Integer.valueOf(YearEstablishedLowerBoundary);
        b2bin.UpperBoundaryYearEstablished = String.isEmpty(YearEstablishedUpperBoundary) ? null : Integer.valueOf(YearEstablishedUpperBoundary);
        b2bin.IsNewBusiness = SelectedBusinessMaturity == 'All' ? null : (SelectedBusinessMaturity == 'New');
        b2bin.IsNonProfit = SelectedOrganizationStatus == 'All' ? null : (SelectedOrganizationStatus == 'Non Profit');
        b2bin.IsSmallBusiness = SelectedBusinessSize == 'All' ? null : (SelectedBusinessSize == 'Small'); 
        b2bin.RecordLimit = MaxResults;
        
        if(SelectedCategory == 'All'){
            b2bin.Category = 0;
        } else{
            b2bin.NaicCodes = new List<String>();
            for(ZVP_NAIC__c code : SelectedNaicCodes){
                b2bin.NaicCodes.add(code.NAIC__c);
            }

        }           
        
        /*vp_selectType = SelectedType.replace('%7C', ',');
        vp_selectType = vp_selectType.replace('_', '');
        System.debug('Valpak Pool selection Type: ' + vp_selectType);
        if (vp_selectType.contains('All')) b2bin.Category = 0;
        if (vp_selectType.contains('auto')) b2bin.Category = 1;
        if (vp_selectType.contains('dining')) b2bin.Category = 2;
        if (vp_selectType.contains('entertainment')) b2bin.Category = 3;
        if (vp_selectType.contains('accounting')) b2bin.Category = 4;       // General Services
        if (vp_selectType.contains('gym')) b2bin.Category = 5;				// Health / Beauty / Fitness
        if (vp_selectType.contains('garden')) b2bin.Category = 6;
        if (vp_selectType.contains('medical')) b2bin.Category = 7;
        if (vp_selectType.contains('Other')) b2bin.Category = 8;
        if (vp_selectType.contains('retail')) b2bin.Category = 9;*/
        
        for(String selected : SelectedAddressInfos){
            switch on selected{
                when 'ContainsEmail'{
                    b2bin.ContainsEmail = true;
                }
                when 'ContainsWebsiteUrl'{
                    b2bin.ContainsWebsiteUrl = true;
                }
                when 'ContainsFacebookUrl'{
                    b2bin.ContainsFacebookUrl = true;
                }
                when 'ContainsGooglePlusUrl'{
                    b2bin.ContainsGooglePlusUrl = true;
                }
                when 'ContainsInstagramUrl'{
                    b2bin.ContainsInstagramUrl = true;
                }
                when 'ContainsLinkedinUrl'{
                    b2bin.ContainsLinkedinUrl = true;
                }
                when 'ContainsTwitterUrl'{
                    b2bin.ContainsTwitterUrl = true;
                }
                when 'ContainsYoutubeUrl'{
                    b2bin.ContainsYoutubeUrl = true;
                }
                when else{
                    throw new InvalidTypeException('Address type not recognized: ' + selected);
                }
            }
        }
        
        b2bin.RangeAdBudget = new List<B2BDataSearchAdBudgetRangeContract>();
        for(String selected : SelectedAdBudgets){
            switch on selected{
                when 'A_UpTo999'{
                    b2bin.RangeAdBudget.add(B2BDataSearchAdBudgetRangeContract.A_UpTo999);
                }
                when 'B_1000To4999'{
                    b2bin.RangeAdBudget.add(B2BDataSearchAdBudgetRangeContract.B_1000To4999);
                }
                when 'C_5000To14999'{
                    b2bin.RangeAdBudget.add(B2BDataSearchAdBudgetRangeContract.C_5000To14999);
                }
                when 'D_15000To24999'{
                    b2bin.RangeAdBudget.add(B2BDataSearchAdBudgetRangeContract.D_15000To24999);
                }
                when 'E_25000To99999'{
                    b2bin.RangeAdBudget.add(B2BDataSearchAdBudgetRangeContract.E_25000To99999);
                }
                when 'F_100000Plus'{
                    b2bin.RangeAdBudget.add(B2BDataSearchAdBudgetRangeContract.F_100000Plus);
                }
                when else{
                    throw new InvalidTypeException('Advertising budget range not recognized: ' + selected);
                }
            }
        }   
        
        b2bin.RangeEmployeeCount = new List<B2BDataSearchEmployeeCountRangeContract>();
        for(String selected : SelectedEmployeeCounts){
            switch on selected{
                when 'ABCD_UpTo49'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.ABCD_UpTo49);
                }
                when 'E_50To99'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.E_50To99);
                }
                when 'F_100To249'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.F_100To249);
                }
                when 'G_250To499'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.G_250To499);
                }
                when 'H_500To999'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.H_500To999);
                }
                when 'I_1000To4999'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.I_1000To4999);
                }
                when 'J_5000To9999'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.J_5000To9999);
                }
                when 'K_10000Plus'{
                    b2bin.RangeEmployeeCount.add(B2BDataSearchEmployeeCountRangeContract.K_10000Plus);
                }
                when else{
                    throw new InvalidTypeException('Employee count range not recognized: ' + selected);
                }
            }
        } 
        
        b2bin.RangeLocationSales = new List<B2BDataSearchLocationSalesRangeContract>();
        for(String selected : SelectedLocationSales){
            switch on selected{
                when 'A_UpTo500k'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.A_UpTo500k);
                }
                when 'B_500kTo1m'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.B_500kTo1m);
                }
                when 'C_1mTo25m'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.C_1mTo25m);
                }
                when 'D_25mTo5m'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.D_25mTo5m);
                }
                when 'E_5mTo10m'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.E_5mTo10m);
                }
                when 'F_10mTo50m'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.F_10mTo50m);
                }
                when 'G_50mTo100m'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.G_50mTo100m);
                }
                when 'H_100mTo500m'{
                     b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.H_100mTo500m);
                }
                when 'I_500mTo1b'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.I_500mTo1b);
                }
                when 'J_1bPlus'{
                    b2bin.RangeLocationSales.add(B2BDataSearchLocationSalesRangeContract.J_1bPlus);
                }
                when else{
                    throw new InvalidTypeException('Location sales range not recognized: ' + selected);
                }
            }
        } 
        
        String sbody = JSON.serialize(b2bin); 
        system.debug('Valpak Pool Request Input:' + sbody);
        req.setBody( sbody);
        
        String authorizationKey = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_Key__c);
        req.setHeader('Authorization', 'Bearer ' + authorizationKey);
        
        return req;
    }    
    
    //------------------------------------------------------------------------------
    // Find the Leads from the REST http Request by passing Address, Radius , Type and show the Return Results    
    public PageReference findLeads() {
        this.hasDuplicateResult = false; // Hide Duplicates from Previous
        leadList.clear(); // Clear Lead List before new call
        selectedLeads.clear();
        CurrentLeadListPage = 1;
        SelectAll = false;
        
        if (searchAddress == ''){
            if ( searchZipCode == ''){
                // No Address/Zip Call Current Location
                    searchAddress = getCurrentLocation();
            }
            else{
                getCurrentLatiLong(searchZipCode);
                SearchRadius = 10;      // Default to 10 for Zip Code 
            }
            
        }
        else{
            getCurrentLatiLong(searchAddress);        	
        }
        
        if (searchAddress == '' && searchZipCode == '' ) return null;
        
        if ( SelectFranchiseNum == '3061' || SelectFranchiseNum == '3929'){
            showMyMarketdata = false;       // No NTAs so Skip Filter
        }

        // Set Radius to 1.0 when selected all Types
        //if (SelectedType == 'All' && SearchRadius > 1) SearchRadius = decimal.valueof('1.0'); 
        
        // Set Max Radius to 5 Miles
        if (SearchRadius > 25) SearchRadius = 25; 
        
        this.findValpakB2BBusinesses();
        /*if ( source == '1') {
            this.findValpakB2BBusinesses();    // call Valpak Pool Service
        }                
        else if ( source == '2') {
            this.findGooglePlacesBusiness();  // Call Google Places API to Get Leads
        }
        else if ( source == '3') {              
            this.findYellowPagesBusiness(); // Call Yellow Pages API to get Leads
        }*/
        
        if (leadList.size() == 0) {
            apexpages.Message msgText = new Apexpages.Message(ApexPages.Severity.Info,
                                'Total number of prospects found: ' + leadList.size() + '. Increase radius or minimize filters.');
            apexpages.addmessage(msgText); 
        }else if(leadList.size() == MaxResults){
            apexpages.Message msgText = new Apexpages.Message(ApexPages.Severity.Info,
                            'Displaying the first ' + MaxResults + ' prospects. Please refine your search.');
            apexpages.addmessage(msgText); 
        }
        
        return null;
    } // Find Leads
    //------------------------------------------------------------------------------
    
    // Call Http and Return the Result JSON Back to Caller
    /*public String getJSONResponse(String url) {
        String jsonDataRet;
        
        Http h = new Http();
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setTimeout(10000);
        req.setEndpoint(url);
        /*
        String username = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Web_Service_Username__c);
        String password = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Web_Service_Password__c);
        
        Blob headerValue = Blob.valueOf(username + ':' + password);
        String authorizationHeader = 'BASIC ' +
        EncodingUtil.base64Encode(headerValue);
        req.setHeader('Authorization', authorizationHeader);
        */
        /*String authorizationKey = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_Key__c);
        req.setHeader('Authorization', 'Bearer ' + authorizationKey);
        
        try {
            HttpResponse res = h.send(req);
            if (res.getStatus() != 'OK') {
                apexpages.Message msgText = new Apexpages.Message(ApexPages.Severity.Error,
                                                                  'Unable to Connect to Valpak Server or Invalid Address. Try again after sometime or contact Support Center.');
                apexpages.addmessage(msgText);
                return jsonDataRet;
            }
            jsonDataRet = res.getBody();
            return jsonDataRet;
        } catch(Exception e) { ApexPages.addMessages(e); return jsonDataRet; }
        
    } // Return Json String*/
    
    // Call Http and Return the Result JSon Doc Back to Caller
    public HttpResponse getMapQuestResponse(String url) {
        
        HttpResponse res;
        Http h = new Http();
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setTimeout(10000);
        req.setEndpoint(url);
        try {
            res = h.send(req);
            system.debug('Mapquest Response:' + res);
            if (res.getStatusCode() == 400) {
                apexpages.Message msgText = new Apexpages.Message(ApexPages.Severity.Error,
                                                                  'Unable to find GPS location, check Location Services settings or contact Support Center.');
                apexpages.addmessage(msgText);
                res = null;
                return res;
            }
            return res;
        } catch(Exception e) { 
            system.debug('Mapquest Response Error:' + e.getMessage());
            ApexPages.addMessages(e); 
            return res; 
        }
        
    } // Return Json String
    
    /*public String getRestResponse(String url) {
        String jsonDataRet;
        
        Http h = new Http();
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setTimeout(10000);
        req.setEndpoint(url);
        
        try {
            HttpResponse res = h.send(req);
            if (res.getStatus() != 'OK') {
                apexpages.Message msgText = new Apexpages.Message(ApexPages.Severity.Error,
                                                                  'Unable to Connect to  Http Server or Invalid Address. Try again after sometime or contact Support Center.');
                apexpages.addmessage(msgText);
                return jsonDataRet;
            }
            jsonDataRet = res.getBody();
            return jsonDataRet;
        } catch(Exception e) { ApexPages.addMessages(e); return jsonDataRet; }
        
    } // Return REST Json String*/
    
    
    
    //------------------------------------------------------------------------------
    
    // Define http Response Structure class 
    /*public class valpakGooglePlacesResponse {
        //public String status;
        public BusinessListingVOline[] BusinessListingVOs;
    }*/
    
    // Define Http Response Result Structure with all Attributes
    public class BusinessListingVOline {
        
        public String googlePlaceId;
        public String firstName;
        public String lastName;
        public String businessName;
        public String phoneNumber;
        public String singleLineAddress;
        public String addressLine1;
        public String addressLine2;
        public String city;
        public String state;
        public String country;
        public String latitude;
        public String longitude;
        public String emailAddress;
        public String website;
        public String postalCode;
        
        
    }
    
    public class B2BDataSearchRequestContract
    {
        public Integer Category = 0;
        public string CategoryKeyword;
        public Boolean ContainsEmail;
        public Boolean ContainsWebsiteUrl;
        public Boolean ContainsFacebookUrl;
        public Boolean ContainsGooglePlusUrl;
        public Boolean ContainsInstagramUrl;
        public Boolean ContainsLinkedinUrl;
        public Boolean ContainsTwitterUrl;
        public Boolean ContainsYoutubeUrl;
        public Boolean IsNewBusiness;
        public Boolean IsSmallBusiness;
        public Boolean IsNonProfit;
        public decimal Latitude = 0;
        public decimal Longitude = 0;
        public List<string> NaicCodes;
        public decimal Radius = 1;
        public Integer RecordLimit = 1000;       
        public List<B2BDataSearchAdBudgetRangeContract> RangeAdBudget;
        public List<B2BDataSearchEmployeeCountRangeContract> RangeEmployeeCount;
        public List<B2BDataSearchLocationSalesRangeContract> RangeLocationSales;         
        public Integer LowerBoundaryYearEstablished = null;
        public Integer UpperBoundaryYearEstablished = null;
    }
    
    public enum B2BDataSearchAdBudgetRangeContract{
        A_UpTo999,
        B_1000To4999,
        C_5000To14999,
        D_15000To24999,
        E_25000To99999,
        F_100000Plus
    }
    
    public enum B2BDataSearchEmployeeCountRangeContract
    {
        ABCD_UpTo49,
        E_50To99,
        F_100To249,
        G_250To499,
        H_500To999,
        I_1000To4999,
        J_5000To9999,
        K_10000Plus
    }
    
    public enum B2BDataSearchLocationSalesRangeContract
    {
        A_UpTo500k,
        B_500kTo1m,
        C_1mTo25m,
        D_25mTo5m,
        E_5mTo10m,
        F_10mTo50m,
        G_50mTo100m,
        H_100mTo500m,
        I_500mTo1b,
        J_1bPlus
    }
    
    public class B2BDataBusinessContract
    {
        public string BusinessAdvertisingExpenseDesc;
        public integer BusinessCreditScore;
        public string BusinessTypeDescription;
        public string BusinessName;
        public string ContactEmail;
        public string ContactFax;
        public string ContactFullName;
        public string ContactFirstName;
        public string ContactGender;
        public string ContactLastName;
        public string ContactMiddleInitial;
        public string ContactPhoneNumber;
        public string ContactTitle;
        public long DbUsaExecutiveId;
        public string FranchiseDescription;
        public boolean IsNewBusiness;
        public boolean IsNonProfit;
        public DateTime LastModifiedDateTime;
        public DateTime LoadDateTime;
        public string LocationEmployeeDesc;
        public boolean LocationIsSmallBusiness;
        public boolean LocationIsHomeBased;
        public string LocationSalesDesc;
        public string NAIC01Code;
        public Boolean Obsolete;
        public string PhysicalAddress;
        public string PhysicalCarrierRoute;
        public string PhysicalCountyDescription;
        public string PhysicalCity;
        public decimal PhysicalDistanceMi;
        public decimal PhysicalLatitude;
        public decimal PhysicalLongitude;
        public string PhysicalState;
        public string PhysicalTimeZone;
        public string PhysicalZip5;
        public string PhysicalZip4;
        public string ProductionDate;
        public string UrlWebsite;
        public string UrlFacebook;
        public string UrlGooglePlus;
        public string UrlInstagram;
        public string UrlLinkedIn;
        public string UrlTwitter;
        public string UrlYoutube;
        public string YearEstablished;
    }
    
    
    //------------------------------------------------------------------------------
    
    // Get selected Leads that are Check box selected      
    public PageReference getSelected() {
        selectedLeads.clear();
        for (leadwrapper ldwrapper : leadList)
            if (ldwrapper.selected == true)
            selectedLeads.add(ldwrapper.ld);
        return null;
        
    } // get Selected
    
    public List<Lead> GetSelectedLeads()
    {
        if (selectedLeads.size() > 0)
            return selectedLeads;
        else
            return null;
    }
    
    //------------------------------------------------------------------------------
    
    // Update/Insert Selected Leads to Salesforce 
    public PageReference addSelectedLeads() {
        displayFranSel = false;
        
        apexpages.Message msgText;
        
        getSelected(); // Collect all the Selected Leads
        if (selectedLeads.size() == 0) return null;
        
        
        // Initialize empty list of potential duplicate records 
        this.duplicateRecords = new List<sObject> ();
        this.hasDuplicateResult = false;
        Leads_saved = 0;
    

        // Assign Default Values for Lead, if any

        for (lead l : selectedLeads) {
            l.leadsource = 'Prospect Finder';
            system.debug('Franchise Selected:' + SelectFranchise + 'Num:' + SelectFranchiseNum);
            if ( SelectFranchiseNum == '3061' ){
                l.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Lead');
                l.ZVP_Sales_Org_470_US__c = true;
            }
            else {
                l.ZVP_Franchise__c = SelectFranchise; // Assign Selected Franchise, if any
                l.RecordTypeId = Util.getRecordType('ZVP_Franchise_Lead');
            }
            
            if (l.lastname == '') l.lastname = 'Unknown';
        }
        
        
        try {
            
            
            this.duplicateRecords = new List<sObject> ();
            List<Database.UpsertResult> saveResults = Database.upsert(selectedLeads, false);
            
            for (Database.UpsertResult saveResult : saveResults) {
                if (!saveResult.isSuccess()) {
                    for (Database.Error error : saveResult.getErrors()) {
                        // If there are duplicates, an error occurs
                        // Process only duplicates and not other errors 
                        //   (e.g., validation errors)
                        if (error instanceof Database.DuplicateError) {
                            // Handle the duplicate error by first casting it as a 
                            //   DuplicateError class
                            // This lets you use methods of that class 
                            //  (e.g., getDuplicateResult())
                            Database.DuplicateError duplicateError =
                                (Database.DuplicateError) error;
                            Datacloud.DuplicateResult duplicateResult =
                                duplicateError.getDuplicateResult();
                            
                            // Display duplicate error message as defined in the duplicate rule
                            //           ApexPages.Message errorMessage = new ApexPages.Message(
                            //                   ApexPages.Severity.ERROR, 'Duplicate Error: ' + 
                            //                   duplicateResult.getErrorMessage());
                            //           ApexPages.addMessage(errorMessage);
                            
                            // Get duplicate records
                            
                            
                            // Return only match results of matching rules that 
                            //  find duplicate records
                            Datacloud.MatchResult[] matchResults =
                                duplicateResult.getMatchResults();
                            
                            // Just grab first match result (which contains the 
                            //   duplicate record found and other match info)
                            //Datacloud.MatchResult matchResult = matchResults[0];
                            for (Datacloud.MatchResult matchResult : matchResults) {
                                
                                Datacloud.MatchRecord[] matchRecords = matchResult.getMatchRecords();
                                
                                // Add matched record to the duplicate records variable
                                for (Datacloud.MatchRecord matchRecord : matchRecords) {
                                    System.debug('MatchRecord: ' + matchRecord.getRecord());
                                    this.duplicateRecords.add(matchRecord.getRecord());
                                } // Match Records
                            } // Match Results
                            this.hasDuplicateResult = !this.duplicateRecords.isEmpty();
                        } // Duplicate Error
                        else {
                            
                            
                            msgText = new Apexpages.Message(ApexPages.Severity.Error, error.getMessage());
                            apexpages.addmessage(msgText);
                            
                        } // Other Error 
                    } // Some Upsert Error
                    
                } // Lead Success
                else { Leads_saved++; }
                
            } // For all Leads Upsert Results
            
            
            // Remove the Leads Selected From the List         
            List<leadwrapper> leadsLeft = new List<leadwrapper> ();
            for (leadwrapper ldwrapper : leadList)
                if (ldwrapper.selected != true) leadsLeft.add(ldwrapper);
            leadList = leadsLeft; // Now Assign Back the Leds Left with main list 
            
            
            
            if (this.hasDuplicateResult) {
                apexpages.Message msgText2 = new Apexpages.Message(ApexPages.Severity.Error, 'Total Number of Duplicate Leads Found and Not Added: ' + duplicateRecords.size());
                apexpages.addmessage(msgText2);
            }
            
            
            if (Leads_saved > 0) {
                if (isS1())
                    msgText = new Apexpages.Message(ApexPages.Severity.Info,'Total Number of Leads Sucessfully Added or Updated: ' + Leads_saved + '<a href="javascript: sforce.one.navigateToURL(\'/00Q\');">Go to Leads</a>');
                else
                    msgText = new Apexpages.Message(ApexPages.Severity.Info, 'Total Number of Leads Sucessfully Added or Updated: ' + Leads_saved + '<a href="/00Q">Go to Leads</a>');
                
                apexpages.addmessage(msgText);
                
            }
            
        } catch(DmlException e) {
            ApexPages.addMessages(e);
            System.debug(e.getMessage());
        }
        
        return null;
    } // End of Add Leads
    //------------------------------------------------------------------------------
    
    // Find the Latitude and Longitude of Address entered
    public void getCurrentLatiLong(string cAddr) {
        String url = MapQuest_URI_BASE + 'address?key=' + MapQuest_API_Key + '&location=' + EncodingUtil.urlEncode(cAddr,'UTF-8') + '&outFormat=JSON';
        system.debug('MapQuest request: ' + url);
        
        HttpResponse res = getMapQuestResponse(url);
        if (res == null) return;
        
        String jsonData = res.getBody();
        system.debug('MapQuest response: ' + jsonData);
        Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(jsonData);
        List<Object> results = (List<Object>) m.get('results');
        Map<String, Object> locations = (Map<String, Object>) results[0];
        List<Object> Locs = (List<Object>) locations.get('locations');
        Map<String, Object> LocAddr = (Map<String, Object>) Locs[0];
        Map<String, Object> LoclatLng = (Map<String, Object>) LocAddr.get('displayLatLng');
        
        
        Decimal lat = (Decimal) LoclatLng.get('lat');
        Decimal lng = (Decimal) LoclatLng.get('lng');
        currLat = util.strFind(lat.toPlainString());
        currLong = util.strFind(lng.toPlainString());
        
        
    } // Current Lat/Long
    
    public static Boolean isS1() {
        
        String retUrl = ApexPages.currentPage().getParameters().get('retURL');
        
        return String.isNotBlank(ApexPages.currentPage().getParameters().get('sfdcIFrameHost')) ||
            String.isNotBlank(ApexPages.currentPage().getParameters().get('sfdcIFrameOrigin')) ||
            ApexPages.currentPage().getParameters().get('isdtp') == 'p1' ||
            (String.isNotBlank(retUrl) && retURL.contains('projectone'));
        
    }
    
    
    
     /*
    public List<SelectOption> getsourcesoptions() { 
        List<SelectOption> options = new List<SelectOption>();  
        options.add(new SelectOption('1','Valpak'));  
        options.add(new SelectOption('2','Google Places'));  
        options.add(new SelectOption('3','Yellow Pages')); return options;  
        
    } 
    
   
    public String getsource() { 
        return source; 
    } 
    
    public void setsource(String source) {
        this.source = source; 
    } 
    
    public PageReference actionsourceOptChange() {
        this.source = source;
        if(source != '1' && source != '3'){
            seltypeOther = '';
        }
        // leadList.clear();
        // selectedLeads.clear();
        return null;
    }*/
    
    public class InvalidTypeException extends Exception{}
        
} // End of Control Class



//------------------------------------------------------------------------------