@RestResource(urlMapping='/ESPOrderInterface/*')
global with sharing class sfRest_ESP_order_interface {
// SF->ESP Automation Interface API Extract Called from Mule Based on Out Queue Records

    @HttpPost
    global static List<OrderProductData> getOrderProducts(Id ContractId, Id OrderProductSummaryId, String action){

        List<OrderProductData> lstOpData = new List<OrderProductData>();
        Set<Id> slhIds = new Set<Id>();
        String rootQLNums = [select Id, Name, ZVP_Root_QL_Number_1__c
                                        from ZVP_Order_Product_Summary__c 
                                        where id = :OrderProductSummaryId]?.ZVP_Root_QL_Number_1__c;

        List<ZVP_Order_Product_Summary__c> lstOps = [select id, isdeleted, name, currencyisocode,
            createddate, createdbyid, lastmodifieddate,LastModifiedBy.Name, lastmodifiedbyid, systemmodstamp, 
            zvp_contract__c,
            zvp_quantity__c, zvp_product_code__c,
            ZVP_Root_QL_Number_1__c, zvp_start_date__c, zvp_end_date__c, 
            zvp_total_price__c, zvp_franchise_name__c, zvp_graphic_order_status__c, 
            ZVP_Assigned_To__c, zvp_atf_status__c, ZVP_Sales_Line_Header__c,
            ZVP_Sales_Line_Header__r.Name,
            zvp_origin_order_product__c, zvp_pre_payment_completed__c, 
            ZVP_Canceled_Bundles__c, 
            ZVP_Origin_Order_Product__r.Product2.ProductCode,
            ZVP_Origin_Order_Product__r.Product2.ZVP_Clip_External_ID__c ,
            ZVP_Origin_Order_Product__r.Product2.ZVP_External_ID__c, 
            ZVP_Contract__r.ContractNumber, ZVP_Contract__r.StartDate, ZVP_Contract__r.EndDate,
            ZVP_Account__c,
            ZVP_Account__r.Name, 
            ZVP_Account__r.ZVP_Legacy_Acct_ID__c,ZVP_Account__r.ZVP_Legacy_Acct_ID2__c, 
            ZVP_Account__r.Type, ZVP_Account__r.ZVP_Account_Status__c,
            ZVP_Account__r.BillingStreet,  ZVP_Account__r.BillingCity, ZVP_Account__r.BillingState, ZVP_Account__r.BillingPostalCode, ZVP_Account__r.BillingCountry, 
            ZVP_Account__r.blng__BillToContact__c, ZVP_Account__r.blng__BillToContact__r.FirstName,ZVP_Account__r.blng__BillToContact__r.LastName, 
            ZVP_Account__r.blng__BillToContact__r.Phone, ZVP_Account__r.blng__BillToContact__r.Email, 
            ZVP_Account__r.Phone, ZVP_Account__r.Website, 
            ZVP_Account__r.ZVP_NAIC__r.NAIC__c,
            ZVP_Account__r.ZVP_NAIC__r.ZVP_Valassis_Account_Number__c,
            ZVP_Account__r.ZVP_NAIC__r.Name,
            ZVP_Account__r.ZVP_NAIC__r.ZVP_Category_Brand__c,
            ZVP_Account__r.ZVP_VIC_Category1__c, ZVP_Account__r.ZVP_VIC_Category2__c, ZVP_Account__r.ZVP_VIC_Category3__c,
            ZVP_Account__r.ZVP_Franchise__c,
            ZVP_Account__r.ZVP_Franchise__r.AccountNumber  ,
            zvp_ad_request__c, ZVP_Ad_Request__r.CaseNumber,
            ZVP_Ad_Request__r.Status,
            ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c,
            ZVP_Origin_Order_Product__r.Product2.Family,
            ZVP_Origin_Order_Product__r.Product2.ZVP_is_Save_Wrap_onPage__c,
            ZVP_Origin_Order_Product__r.Product2.ZVP_Save_Wrap_Page_Nums__c,
            ZVP_Origin_Order_Product__r.Product2.ZVP_Save_Wrap_Page_Position__c ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.ZVP_Legacy_Employee_ID__c,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive, 
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Phone ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Email ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c,
            ZVP_Contract__r.Owner.Name,ZVP_Contract__r.Owner.Phone,ZVP_Contract__r.Owner.Email,
            ZVP_Contract__r.OwnerId , ZVP_Contract__r.Owner.ZVP_Legacy_Employee_ID__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Phone,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Email,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Name ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c,
            ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c , 
            ZVP_Latest_Order_Product__r.ZVP_Sales_Line_Header__c,
            ZVP_Latest_Order_Product__r.ZVP_Page_Preference__c,
            ZVP_Latest_Order_Product__r.ZVP_Page_Position_Preference__c, 
            ZVP_Latest_Order_Product__r.ZVP_Page_Side_Preference__c, 
            ZVP_Latest_Order_Product__r.ZVP_PageNum_Preference__c , 
            ZVP_Latest_Order_Product__r.ZVP_Pagination_Notes__c,
            ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c, ZVP_Total_Price_with_tax__c,
            ZVP_Latest_Order_Product__r.ZVP_Piece_Height_in_Inches__c,
            ZVP_Latest_Order_Product__r.ZVP_Piece_Weight_in_OZs__c,
            ZVP_Latest_Order_Product__r.ZVP_Piece_Width_in_Inches__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Internal_Notes__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c 
            from ZVP_Order_Product_Summary__c 
        where ZVP_Contract__c = :ContractId 
                and ZVP_Origin_Order_Product__r.Product2.Family in ( 'Clipper Print', 'Other' )
                and ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__c <> null 
                and ( NOT ZVP_Product_Code__c in ('CL-MISC', 'CL-LDP_Postage', 'Artwork_Initiation_Fee', 'CL-Processing_Handling_Fee') )
            order by ZVP_Contract__c , ZVP_Root_QL_Number_1__c, Name ];

            // Read the Distribution for Bundle
            for (ZVP_Order_Product_Summary__c ops: lstOps ){
                if ( rootQLNums <> null && ops.ZVP_Root_QL_Number_1__c <> rootQLNums) Continue;   // Not Same Bundle
                slhIds.add(ops.zvp_sales_line_header__c);
            }
            List<ZVP_Order_Location__c> cclocs = [select id, Name, ZVP_Sales_Line_Header__c, ZVP_Location__r.Name, ZVP_Location__r.Description, 
                            ZVP_Location__r.VisitorAddress.Street,   ZVP_Location__r.VisitorAddress.City, ZVP_Location__r.VisitorAddress.State, 
                            ZVP_Location__r.VisitorAddress.PostalCode, ZVP_Location__r.VisitorAddress.Country, 
                            ZVP_Location__r.VisitorAddress.Latitude, ZVP_Location__r.VisitorAddress.Longitude, ZVP_Location__r.VisitorAddress.AddressType,    
                            ZVP_Location__r.LocationType, ZVP_Location__r.ZVP_Hours__c, ZVP_Location__r.ZVP_Phone__c, ZVP_Location__r.ZVP_Website__c
                            from ZVP_Order_Location__c 
                            where ZVP_Sales_Line_Header__c in :slhIds 
                                        Limit 1];
            // Get Dist Data and Collect by Issue Code
            list<ZVP_Job_NTA_Selection__c> lstDist = [select Id,Name, ZVP_NTA_Desc__c, ZVP_JobNTA__r.Name,
                        ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c , 
                        ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c,    
                        ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, ZVP_JobNTA__r.ZVP_Projected_Quantity__c, 
                        ZVP_JobNTA__r.ZVP_Legacy_Issue__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c,
                        ZVP_Sales_Line_Header__c,
                        ZVP_Distribution_Version__r.ZVP_Short_Name__c,
                        ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber,
                        ZVP_Distribution_Version__r.ZVP_Ad_Request__c, 
                        ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status,
                        ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c ,
                        ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Client_Name_on_Artwork__c,
                        ZVP_Prior_Ad_Request__c, ZVP_Prior_Ad_Request__r.CaseNumber
                from ZVP_Job_NTA_Selection__c  
                    where ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true
                    and ZVP_Sales_Line_Header__c in :slhIds
                    and ZVP_Sales_Line_Header__c <> null 
                    and ZVP_Is_Deleted__c = false
                    and ZVP_Pending_Add__c = false
                    and ZVP_Pending_Delete__c = false];
            Map<String, List<ZVP_Job_NTA_Selection__c>> mapDist = New Map<String, List<ZVP_Job_NTA_Selection__c>>();
            for ( ZVP_Job_NTA_Selection__c jns: lstDist){

                String dkey = jns.ZVP_JobNTA__r.ZVP_Legacy_Issue__c + '-' + jns.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber;
                //if ( jns.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c == 'Sub-NTA [7]')
                //    dkey = jns.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
                if ( mapDist.get(dkey) == null){
                    mapDist.put(dkey,New List<ZVP_Job_NTA_Selection__c>());
                }
                list<ZVP_Job_NTA_Selection__c> lstdstByKey = mapDist.get(dkey);
                lstdstByKey.add(jns);
                mapDist.put(dkey, lstdstByKey);

            }
            for (ZVP_Order_Product_Summary__c ops: lstOps ){
                if ( rootQLNums <> null && ops.ZVP_Root_QL_Number_1__c <> rootQLNums) Continue;   // Not Same Bundle

                OrderProductData opsd = new OrderProductData(ops);
                opsd.SLHID = ops.ZVP_Sales_Line_Header__c;
                opsd.SLHName = ops.ZVP_Sales_Line_Header__r.Name;
                if ( ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c <> null) {
                        opsd.SLHName = 'DSS-' + ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c;
                }
                // Assign Replace OPS Number for the Same SLH if any for Canceled Orders
                if ( ops.zvp_atf_status__c == 'Canceled'){
                
                for ( ZVP_Order_Product_Summary__c opsFuture:  [SELECT Id, Name , 
                                        ZVP_Start_Date__c,ZVP_Sales_Line_Header__c,ZVP_Sales_Line_Header__r.Name, 
                                        ZVP_ATF_Status__c, ZVP_Contract__r.ContractNumber ,
                                        ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c
                                        FROM ZVP_Order_Product_Summary__c
                                    WHERE ZVP_Contract__c = :ContractId
                                        and Name > :ops.Name 
                                        and ZVP_Product_Code__c = :ops.ZVP_Product_Code__c  ] ){

                        // For Desoto has any Desoto Scinario Matched
                        if ( ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c <> null && 
                                ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c == opsFuture.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ) {
                            opsd.REPLACEOPSNUM = opsFuture.Name;
                            break;
                        }
                        // For Non-Desoto has any SLH Macthed 
                        if ( ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c == null && 
                                ops.ZVP_Sales_Line_Header__c == opsFuture.ZVP_Sales_Line_Header__c ) {
                            opsd.REPLACEOPSNUM = opsFuture.Name;
                            break;
                        }
                }   // Repl OPS
                }   // Can

                if ( ops.zvp_atf_status__c != 'Canceled'){  // For Cancelled Ads Don't Need Issues
                
                    for ( String key: mapDist.keySet() ){
                        list<ZVP_Job_NTA_Selection__c> lstdstByKey = (list<ZVP_Job_NTA_Selection__c>) mapDist.get(key);
                        if ( lstdstByKey == null) continue;
                        issuedata issue = New issuedata(lstdstByKey);
                        opsd.issues.add(issue);
                        // for Save Wrap get the Client Name on Artwork from Ad Request and Send  to Valassis
                        if ( ops.ZVP_Origin_Order_Product__r.Product2.ZVP_is_Save_Wrap_onPage__c == true){
                        for ( ZVP_Job_NTA_Selection__c jns: lstdstByKey ){
                            if ( jns.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Client_Name_on_Artwork__c != null){
                                opsd.AdvertiserName = jns.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Client_Name_on_Artwork__c;
                                break;
                            }
                        }
                        }      // Save Wrap
                    }
                
                    
                // For Desoto Add Single Issue with Desoto Scinario #
                if ( ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c <> null) {
                    
                    issuedata issueDesoto = New issuedata();
                    issueDesoto.JobNTASelectionId = ops.Id;     // Pass One Qnique Id
                    issueDesoto.scenarioId = ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c;
                    issueDesoto.MailDate = ops.zvp_start_date__c;
                    // Find Child Record Ad Req for the Parent at QL Level
                    List<Case> DesotoAdReqs = [Select Id, CaseNumber, Status, ZVP_External_Graphic_ID__c 
                                    from Case 
                                    where ParentId = :ops.zvp_ad_request__c
                                        limit 1];
                    if ( DesotoAdReqs.size() > 0  ) {

                        issueDesoto.AdRequestId = DesotoAdReqs[0].Id;
                        issueDesoto.AdRequestNumber = DesotoAdReqs[0].CaseNumber;
                        issueDesoto.AdRequestStatus = DesotoAdReqs[0].Status;
                        issueDesoto.GraphicExtID = DesotoAdReqs[0].ZVP_External_Graphic_ID__c;
                    }                   
                    opsd.issues.add(issueDesoto);
                }
                }   // Non Cancel

                // For Client Copy Find the Location and Send Location Info
                if (ops.ZVP_Product_Code__c == 'CL-CC' && cclocs.size() > 0) {
                    //lstOpData.add(opsd);
                    fill_shiptoData(opsd, cclocs[0] );
                }
                
                lstOpData.add(opsd);
            }
        system.debug('lstOpData:' + lstOpData);    
        return lstOpData;
    }

    global class OrderProductData{
        public Id ContractId;
        public String Contract;
        public Date Contract_st_Date;
        public Date Contract_end_Date;
        public Id OPSId;
        public String OPSNumber;
        public Date st_Date;
        public Date end_Date;
        public String RootQLNumber;
        public String Franchise;
        public Id AccountId;
        public String ESPCustomerNum;
        public String ESPCustomerId;
        public String AccountName;
        public String AccountType;
        public String AccountStatus;
        public String Phone;
        public String WebSite;
        public String BillingStreet;
        public String BillingCity;
        public String BillingState;
        public String BillingPostalCode;
        public String BillingCountry;
        public Id BillToContactId;
        public String BillToContactFirstName;
        public String BillToContactLastName;
        public String BillToContactPhone;
        public String BillToContactEmail;
        public String NAICCode;
        public String NAICDesc;
        public String Category1;
        public String Category2;
        public String Category3;
        public String CategoryBrand;
        public String ValassisAccountNumber;
        public Id AdRequestId;
        public String AdRequestNumber;
        public String AdRequestStatus;
        public String GraphicExtID ;
        public String ATFStatus ;
        public String Promotion;
        public String ccoOpsNum;
        public Id ccoOpsID;
        
        public String GraphicOrderStatus;
        public Decimal Quantity ;
        public String ProductFamily;
        public String ProductCode ;
        public String ClippProductCode ;
        public Boolean PrePaymentCompleted ;
        public Decimal RetailAmount ;
        public String transCurrency ;
        public String LastModifiedBy ;
        public Datetime LastModifiedTime ;
        public String Coordinator ;
        public String SalesRepPhone ;
        public String SalesRepEmail ;
        public String SalesRepName ;
        public String salesrepId ;     // User ID
        public String ESPEmployeeId;    
        public Integer CanceledBundles;
        public String Preference_Notes;
        public String Internal_Notes;
        
        public String AdvertiserName;
        public String ValassisContractNumber;
        public String PagePosition;
        public String PageNum;
        public List<issuedata> Issues { get; set; }
        // Ship To Loc Info for Client Copy 
        public String ShipLocType { get; set; }
        public String Shiptocity { get; set; }
        public String Shiptocountry { get; set; }
        public Decimal Shiptolatitude { get; set; }
        public Decimal ShiptoLongitude { get; set; }
        public String ShiptopostalCode { get; set; }
        public String Shiptostate { get; set; }
        public String Shiptostreet { get; set; }
        public String ShiptoAddressType { get; set; }
        public String ShiptoDescription { get; set; }
        public String ShiptoPhone { get; set; }
        public String ShiptoWebsite { get; set; }
        public String ShiptoHours { get; set; }

        public String PrimaryContId { get; set; }
        public String PrimaryContPhone { get; set; }
        public String PrimaryContEmail { get; set; }
        public String PrimaryContName { get; set; }

        public String LegacyOrderNum { get; set; }
        public String SLHName {get; set;}
        public String REPLACEOPSNUM{get; set;} 
        public Id SLHID {get; set;}

        public Decimal Piece_Height_in_Inches { get; set; }
        public Decimal Piece_Weight_in_OZs { get; set; }
        public Decimal Piece_Width_in_Inches { get; set; }
        
        public String Page_Preference { get; set; }
        public String Page_Position_Preference { get; set; }
        public String Page_Side_Preference { get; set; }
        public Decimal PageNum_Preference { get; set; }

        public OrderProductData( ZVP_Order_Product_Summary__c ops ){

            Issues = new List<issuedata>(); 
            ContractId = ops.ZVP_Contract__r.Id;        
            Contract = ops.ZVP_Contract__r.ContractNumber;
            Contract_st_Date = ops.ZVP_Contract__r.StartDate;
            Contract_end_Date = ops.ZVP_Contract__r.EndDate;
            OPSNumber = ops.Name;
            OPSId = ops.Id;
            st_Date = ops.zvp_start_date__c;
            end_Date = ops.zvp_end_date__c;
            RootQLNumber = ops.ZVP_Root_QL_Number_1__c;
            Franchise = ops.ZVP_Account__r.ZVP_Franchise__r.AccountNumber;
            AccountId = ops.zvp_account__c;
            AccountName = ops.ZVP_Account__r.Name;
            ESPCustomerNum = ops.ZVP_Account__r.ZVP_Legacy_Acct_ID__c	;
            ESPCustomerId = ops.ZVP_Account__r.ZVP_Legacy_Acct_ID2__c	;
            AccountId = ops.ZVP_Account__c;
            AccountType = ops.ZVP_Account__r.Type;
            AccountStatus = ops.ZVP_Account__r.ZVP_Account_Status__c;
            Phone = ops.ZVP_Account__r.Phone;
            WebSite = ops.ZVP_Account__r.WebSite;
            BillingStreet = ops.ZVP_Account__r.BillingStreet;
            BillingCity = ops.ZVP_Account__r.BillingCity;
            BillingState = ops.ZVP_Account__r.BillingState;
            BillingPostalCode = ops.ZVP_Account__r.BillingPostalCode;
            BillingCountry = ops.ZVP_Account__r.BillingCountry;
            BillToContactId = ops.ZVP_Account__r.blng__BillToContact__c;
            if (ops.ZVP_Account__r.blng__BillToContact__r.FirstName != null )
                BillToContactFirstName = ops.ZVP_Account__r.blng__BillToContact__r.FirstName;
            else 
                BillToContactFirstName = ops.ZVP_Account__r.blng__BillToContact__r.LastName;

            BillToContactLastName = ops.ZVP_Account__r.blng__BillToContact__r.LastName;
            BillToContactPhone = ops.ZVP_Account__r.blng__BillToContact__r.Phone;
            BillToContactEmail = ops.ZVP_Account__r.blng__BillToContact__r.Email;
            NAICCode = ops.ZVP_Account__r.ZVP_NAIC__r.NAIC__c;
            ValassisAccountNumber = ops.ZVP_Account__r.ZVP_NAIC__r.ZVP_Valassis_Account_Number__c;
            NAICDesc = ops.ZVP_Account__r.ZVP_NAIC__r.Name;
            Category1 = ops.ZVP_Account__r.ZVP_VIC_Category1__c;
            Category2 = ops.ZVP_Account__r.ZVP_VIC_Category2__c;
            Category3 = ops.ZVP_Account__r.ZVP_VIC_Category3__c;
            CategoryBrand = ops.ZVP_Account__r.ZVP_NAIC__r.ZVP_Category_Brand__c;
            AdRequestId = ops.zvp_ad_request__c;
            AdRequestNumber = ops.ZVP_Ad_Request__r.CaseNumber;
            AdRequestStatus = ops.ZVP_Ad_Request__r.Status;
            GraphicExtID = ops.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            ATFStatus = ops.zvp_atf_status__c;
            
            AdvertiserName = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c;
            if ( AdvertiserName == null) AdvertiserName = AccountName;

            if ( ops.ZVP_Origin_Order_Product__r.Product2.ZVP_is_Save_Wrap_onPage__c){
                ValassisContractNumber = [SELECT Id, Name, ZVP_Setup_Key__c, ZVP_Value__c 
                                    FROM ZVP_Custom_Setup_Parameters__c 
                                    WHERE ZVP_Setup_Key__c = 'Valassis Save Wrap Agreement'
                                    order by LastModifiedDate desc
                                    limit 1]?.ZVP_Value__c;
                PagePosition = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_Save_Wrap_Page_Position__c ;
                PageNum = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_Save_Wrap_Page_Nums__c;
            }
            

            GraphicOrderStatus = ops.zvp_graphic_order_status__c;
            Quantity = ops.ZVP_Quantity__c;
            ProductFamily = ops.ZVP_Origin_Order_Product__r.Product2.Family;
            ProductCode = ops.ZVP_Product_Code__c;
            ClippProductCode = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_Clip_External_ID__c;
            PrePaymentCompleted = ops.zvp_pre_payment_completed__c;
            RetailAmount = ops.ZVP_Total_Price_with_tax__c;
            transCurrency = ops.currencyisocode;
            LastModifiedBy = ops.LastModifiedBy.Name;
            LastModifiedTime = ops.lastmodifieddate;
            Coordinator = ops.ZVP_Assigned_To__c;
            LegacyOrderNum = ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c;
            if ( LegacyOrderNum <> null && LegacyOrderNum.contains('-'))
                LegacyOrderNum = LegacyOrderNum.split('-')[1];  // CustNum-OrdNum Send OrdNum
            CanceledBundles = (Integer) ( (ops.ZVP_Canceled_Bundles__c == null) ? 0: ops.ZVP_Canceled_Bundles__c );
            
            // When Sales Rep Inactive Use Contract Owner as Rep
            if ( ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive == true){
                SalesRepName = ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name;
                SalesRepPhone = ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Phone;
                SalesRepEmail = ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Email;
                salesrepId = ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c;
                ESPEmployeeId = ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.ZVP_Legacy_Employee_ID__c ; 

            }
            else {  
                SalesRepName = ops.ZVP_Contract__r.Owner.Name;
                SalesRepPhone = ops.ZVP_Contract__r.Owner.Phone;
                SalesRepEmail = ops.ZVP_Contract__r.Owner.Email;
                salesrepId = ops.ZVP_Contract__r.OwnerId;
                ESPEmployeeId = ops.ZVP_Contract__r.Owner.ZVP_Legacy_Employee_ID__c;

            }
            // Primary Contact
            if ( ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__c != null ){
            PrimaryContId = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__c;
            PrimaryContPhone = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Phone;
            PrimaryContEmail = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Email;
            PrimaryContName = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Name;
            }

            // Prepare Preference_Notes
            Piece_Height_in_Inches = ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Height_in_Inches__c;
            Piece_Weight_in_OZs = ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Weight_in_OZs__c;
            Piece_Width_in_Inches = ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Width_in_Inches__c;
            Page_Preference = ops.ZVP_Latest_Order_Product__r.ZVP_Page_Preference__c;
            Page_Position_Preference = ops.ZVP_Latest_Order_Product__r.ZVP_Page_Position_Preference__c;
            Page_Side_Preference = ops.ZVP_Latest_Order_Product__r.ZVP_Page_Side_Preference__c ; 
            PageNum_Preference = ops.ZVP_Latest_Order_Product__r.ZVP_PageNum_Preference__c;


            Preference_Notes = '';
            if ( ops.ZVP_Latest_Order_Product__r.ZVP_Page_Preference__c <> null)
                Preference_Notes += ' Page: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Page_Preference__c;
            if ( ops.ZVP_Latest_Order_Product__r.ZVP_Page_Position_Preference__c <> null)
                Preference_Notes += ' Position:' + ops.ZVP_Latest_Order_Product__r.ZVP_Page_Position_Preference__c;
            if ( ops.ZVP_Latest_Order_Product__r.ZVP_Page_Side_Preference__c <> null)
                Preference_Notes += ' Side:' + ops.ZVP_Latest_Order_Product__r.ZVP_Page_Side_Preference__c ; 
            if ( ops.ZVP_Latest_Order_Product__r.ZVP_PageNum_Preference__c <> null)
                Preference_Notes += ' Page#: ' + ops.ZVP_Latest_Order_Product__r.ZVP_PageNum_Preference__c;
            if ( ops.ZVP_Latest_Order_Product__r.ZVP_Pagination_Notes__c <> null )
                Preference_Notes += ' Pagination Notes: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Pagination_Notes__c;

            if (ProductCode.contains('CSI'))    {
                Preference_Notes +=  ' CSI Info:'+
                                ' Ht: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Height_in_Inches__c +
                                ' Wt: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Weight_in_OZs__c +
                                ' W: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Width_in_Inches__c;
            }              
            promotion = ops.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c;
            Internal_Notes = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Internal_Notes__c;
            if ( promotion == 'CCO'){
                List<ZVP_Order_Product_Summary__c> ccoDealOps = [select Id, Name, ZVP_Start_Date__c, ZVP_Product_Code__c,
                    ZVP_Quantity__c, ZVP_End_Date__c ,
                    ZVP_Latest_Order_Product__r.ZVP_CCO_Deal_Price__c, ZVP_Latest_Order_Product__r.ZVP_CCO_Deal_Value__c
                from ZVP_Order_Product_Summary__c 
                where ZVP_Contract__c = :ContractId
                and ZVP_Root_QL_Number_1__c = :ops.ZVP_Root_QL_Number_1__c
                and ZVP_Product_Code__c = 'CL-CCODEAL'];
                if ( ccoDealOps.size() > 0){
                    ccoOpsNum = ccoDealOps[0].Name;
                    ccoOpsId = ccoDealOps[0].Id;

                    Internal_Notes += 'CCO Deal Price:' + ccoDealOps[0].ZVP_Latest_Order_Product__r.ZVP_CCO_Deal_Price__c +
                                    ' CCO Deal Value:' + ccoDealOps[0].ZVP_Latest_Order_Product__r.ZVP_CCO_Deal_Value__c +
                                    ' Notes: ' + Internal_Notes;

                }
                if ( Internal_Notes != null )
                    Internal_Notes = Internal_Notes.replaceAll('null', '');
            }   // CCO

        }

    }
    public static void  fill_shiptoData(OrderProductData opsd,  ZVP_Order_Location__c ccloc){
        opsd.ShipLocType = ccloc.ZVP_Location__r.LocationType;
        opsd.Shiptocity = ccloc.ZVP_Location__r.VisitorAddress.City;
        opsd.Shiptocountry = ccloc.ZVP_Location__r.VisitorAddress.Country;
        opsd.Shiptolatitude = ccloc.ZVP_Location__r.VisitorAddress.Latitude;
        opsd.ShiptoLongitude = ccloc.ZVP_Location__r.VisitorAddress.Longitude;
        opsd.ShiptopostalCode = ccloc.ZVP_Location__r.VisitorAddress.PostalCode;
        opsd.Shiptostate = ccloc.ZVP_Location__r.VisitorAddress.State;
        opsd.Shiptostreet = ccloc.ZVP_Location__r.VisitorAddress.Street;
        opsd.ShiptoAddressType = ccloc.ZVP_Location__r.VisitorAddress.AddressType;
        opsd.ShiptoDescription = ccloc.ZVP_Location__r.Description;
        opsd.ShiptoPhone = ccloc.ZVP_Location__r.ZVP_Phone__c;
        opsd.ShiptoWebsite = ccloc.ZVP_Location__r.ZVP_Website__c;
        opsd.ShiptoHours = ccloc.ZVP_Location__r.ZVP_Hours__c;
    }
    global class issuedata{
        public String JobNTASelectionId { get; set; }
        public String IssueCode { get; set; }
        public String JobNTA { get; set; }
        public String Brand { get; set; }
        public Decimal MailingQty { get; set; }
        public Date MailDate { get; set; }
        public String WrapGeoProfileId { get; set; }
        public Decimal scenarioId { get; set; }
        public Id AdRequestId { get; set; } 
        public String AdRequestNumber { get; set; }
        public String AdRequestStatus { get; set; }
        public String GraphicExtID { get; set; }
        public String Version_ShrotName { get; set; }
        public String Prior_adRequestNum { get; set; }
        public String NTADesc { get; set; } 
        issuedata(){}
        @TestVisible
        issuedata( list<ZVP_Job_NTA_Selection__c> lstDst){

            MailingQty = 0;
            JobNTA = '';
            for( ZVP_Job_NTA_Selection__c d:lstDst){

            JobNTASelectionId = d.id;
            IssueCode = d.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            List<String> jnstr = d.ZVP_JobNTA__r.Name.split('-');
            String jobnum = jnstr[0];
            String nta = jnstr[1];
            if ( JobNTA.contains(jobnum)){
                JobNTA += nta + ',';      //Just Add NTA
            }
            else {
                JobNTA += d.ZVP_JobNTA__r.Name + ',';   // Add Job NTA
            }
                
            Brand = d.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c;
            NTADesc = d.ZVP_NTA_Desc__c;
            MailingQty += d.ZVP_JobNTA__r.ZVP_Projected_Quantity__c;
            MailDate = d.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c;
            WrapGeoProfileId = d.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c;
            AdRequestNumber = d.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber;
            AdRequestId = d.ZVP_Distribution_Version__r.ZVP_Ad_Request__c; 
            AdRequestStatus = d.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status;
            Version_ShrotName = d.ZVP_Distribution_Version__r.ZVP_Short_Name__c;
            if ( d.ZVP_Prior_Ad_Request__c != null){
                Prior_adRequestNum = d.ZVP_Prior_Ad_Request__r.CaseNumber;
            }
            
            
            }
        }
    }
}