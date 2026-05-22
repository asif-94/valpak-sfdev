@isTest 
private class ProspectFinder_Controller_Test {
    
    @TestSetup
    static void setup() {      
        ZVP_NAIC__c code1 = new ZVP_NAIC__c(NAIC__c = '100000', ZVP_Category1__c = 'cat1 [1]', ZVP_Category1_ID__c = 1, ZVP_Category2__c = 'subcat1 [1]', Name='test1');
        ZVP_NAIC__c code2 = new ZVP_NAIC__c(NAIC__c = '200000', ZVP_Category1__c = 'cat2 [2]', ZVP_Category1_ID__c = 2, ZVP_Category2__c = 'subcat2 [2]', Name='test2');
        ZVP_NAIC__c code3 = new ZVP_NAIC__c(NAIC__c = '300000', ZVP_Category1__c = 'cat3 [3]', ZVP_Category1_ID__c = 3, ZVP_Category2__c = 'subcat3 [3]', Name='test3');
        insert(new List<ZVP_NAIC__c> {code1, code2, code3});       
        
        
        Account fran = TestFactory.CreateFranchiseAccount('9000');
        TestFactory.CreateFranchiseUserStaff(fran, '1234', true);
    }

  
    
    static testMethod void myUnitTest3() {
        
        Test.startTest(); 
        //Use the PageReference Apex class to instantiate a page  
        PageReference pageRef = Page.ProspectFinder;  
        
        //In this case, the Visualforce page named 'ProspectFinder' is the starting point of this test method.   
        Test.setCurrentPage(pageRef); 
        
        //Instantiate and construct the controller class.     
        
        ProspectFinder_Controller pfcontr = new ProspectFinder_Controller(); 
        
        //  ProspectFindCurrentLoc pfloc = new ProspectFindCurrentLoc();
        pfcontr.currLong = '-82.75643529999999';
        pfcontr.currLat = '27.876300399999998';
        pfcontr.SearchRadius = 2;
        pfcontr.SelectedCategory = 'All';
        pfcontr.showMyMarketdata = false;
        pfcontr.searchZipCode = '';

        //pfcontr.getCurrentGeoLocation();
        
        StaticResourceCalloutMock mock2 = new StaticResourceCalloutMock();
        mock2.setStaticResource('PF_SearchBusinessTestResponse');
        mock2.setStatusCode(200);
        mock2.setHeader('Content-Type', 'application/json');    
        Test.setMock(HttpCalloutMock.class, mock2);
        
        //pfcontr.findLeads();
        
        
        for(ProspectFinder_Controller.leadwrapper lw : pfcontr.getLlist())
            lw.selected = true;
        
        pfcontr.getSelected();
        
        List<Lead> ll = pfcontr.GetSelectedLeads();
        
        pfcontr.addSelectedLeads();
        
        Test.stopTest();
        
    }  // Test 3
    
  
    static testMethod void myUnitTest5() {
        // Single franchise For a User
        
        
        
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
  
        
        ZVP_UserStaff__c us = new ZVP_UserStaff__c ();
        us.ZVP_User__c = userinfo.getUserId();
        us.ZVP_Account__c = f1.id;
        us.Name = '99990001';
        us.ZVP_Primary_ID__c = 'Y';
        insert us;
        
        Lead l1 = new Lead();
        l1.Company = 'PF Test Business 1';
        l1.LastName = 'Test1';
        l1.City = 'Largo';
        l1.State = 'FL';
        l1.PostalCode = '33773';
        l1.Country = 'United States';
        l1.Phone = '9198991000';
        l1.ZVP_Franchise__c = f1.Id;    
        
        
        //Use the PageReference Apex class to instantiate a page  
        PageReference pageRef = Page.ProspectFinder;  
        
        //In this case, the Visualforce page named 'ProspectFinder' is the starting point of this test method.   
        Test.setCurrentPage(pageRef); 
        
         
        //Instantiate and construct the controller class.     
        
        ProspectFinder_Controller pfcontr = new ProspectFinder_Controller(); 
        
        pfcontr.PreviousPage();
        pfcontr.NextPage();
        Boolean b = pfcontr.NextPageDisabled;

        // pfcontr.MapQuest_URI_BASE = 'http://www.mapquestapi.com/geocoding/v1/' ;
        // pfcontr.MapQuest_API_key = 'Fmjtd|luur29a72h%2C7l%3Do5-90z55r' ;
        //  pfcontr.ProspectFind_URI_BASE = 'http://vpdev.valpak.com/pub/vp/prospects/';
        pfcontr.currLong = '-82.75643529999999';
        pfcontr.currLat = '27.876300399999998';
        pfcontr.SearchRadius = 1;
        
        pfcontr.SelectedCategory = 'All';
        string s1 = pfcontr.SelectedCategory;
       
        
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('PF_GetLocationTestResponse');
        mock.setStatusCode(200);
        mock.setHeader('Content-Type', 'application/json'); 
        Test.setMock(HttpCalloutMock.class, mock);
        
        //ProspectFinder_Controller.valpakGooglePlacesResponse pf = new ProspectFinder_Controller.valpakGooglePlacesResponse();
        ProspectFinder_Controller.BusinessListingVOline pfl = new ProspectFinder_Controller.BusinessListingVOline();
        
        
        
        pfcontr.searchAddress = pfcontr.getSearchAddress();
        if (pfcontr.searchAddress == null )
            pfcontr.searchAddress = '8575 Largo Lakes Boulevard, Largo, FL 33773, USA';
        
                
        MultiStaticResourceCalloutMock multimock = new MultiStaticResourceCalloutMock();
        
        string url1 = pfcontr.MapQuest_URI_BASE + 'reverse?key=' + pfcontr.MapQuest_API_Key + 
            '&location=' + pfcontr.currLat + ',' + pfcontr.currLong + '&outFormat=JSON';
        multimock.setStaticResource(url1, 'PF_GetLocationTestResponse');
        string url2 = pfcontr.MapQuest_URI_BASE + 'address?key=' + pfcontr.MapQuest_API_Key + 
            '&location=' + EncodingUtil.urlEncode(pfcontr.searchAddress,'UTF-8') + '&outFormat=JSON';
        multimock.setStaticResource(url2, 'PF_GetAddressTestResponse');
        
        //string url3 = pfcontr.ProspectFind_URI_BASE + + '?latitude=' + pfcontr.currLat + '&longitude=' + pfcontr.currLong +
        //                     '&radius=' + pfcontr.SearchRadius + '&type='  + s1;     
        //multimock.setStaticResource(url3 , 'PF_SearchBusinessTestResponse');
        multimock.setStatusCode(200);
        multimock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, multimock); 
        
        
        string url3 = ((String) Valpak__c.getOrgDefaults().get(Valpak__c.Valpak_API_URL__c)) + '/ent/listdata/v1/b2bdata/search'; 
        System.debug(url3);
        multimock.setStaticResource(url3 , 'PF_B2BSearchTestResponse');
        multimock.setStatusCode(200);
        multimock.setStatus('OK');
        multimock.setHeader('Content-Type', 'application/json');
        
        Test.setMock(HttpCalloutMock.class, multimock); 
        
        Test.startTest(); 
        pfcontr.getCurrentGeoLocation();
        pfcontr.getCurrentLatiLong(pfcontr.searchAddress);
        
        
        
        List<SelectOption> options = pfcontr.getAddressInfos();
        for(SelectOption option : options){
        	pfcontr.SelectedAddressInfos.add(option.getValue());            
        }
        
        options = pfcontr.getAdBudgets();
        for(SelectOption option : options){
        	pfcontr.SelectedAdBudgets.add(option.getValue());            
        }
        
        options = pfcontr.getLocationSales();
        for(SelectOption option : options){    
        	pfcontr.SelectedLocationSales.add(option.getValue());         
        }
        
        options = pfcontr.getEmployeeCounts();
        for(SelectOption option : options){
        	pfcontr.SelectedEmployeeCounts.add(option.getValue());           
        }
                
        pfcontr.findLeads();
        
        
        
        
        
        
        for(ProspectFinder_Controller.leadwrapper lw : pfcontr.leadList)
            lw.selected = true;
        
        pfcontr.getSelected();
        
        List<Lead> ll = pfcontr.GetSelectedLeads();
        
        pfcontr.addSelectedLeads();
        
        boolean sf1 = ProspectFinder_Controller.isS1();
        
        pfcontr.getDuplicateRecords();
        pfcontr.getDuplicateLeads();
        pfcontr.getDuplicateAccounts();
        pfcontr.getDuplicateContacts();
        pfcontr.hideFranSel();
        pfcontr.getLlist();
        pfcontr.AdvancedSearch_Show();
        pfcontr.AdvancedSearch_Hide();
        String s2 = pfcontr.KeywordSearch;
        String s3 = pfcontr.msgText;
        SelectOption[] so = pfcontr.FranchiseSelOptions;
        Integer testI = pfcontr.TotalLeadListPages;
        List<SelectOption> testSO = pfcontr.SubCategoryOptions;
        testSO = pfcontr.getBusinessSizes();
        testSO = pfcontr.getBusinessMaturities();
        testSO = pfcontr.getOrganizationStatuses();
            
        Test.stopTest();
        
        
    }  // Test 5         
    
   
    
}  // Test Class