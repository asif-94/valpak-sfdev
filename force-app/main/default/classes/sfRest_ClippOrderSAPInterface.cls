@RestResource(urlMapping='/ClippOrderSAPInterface/*')
global with sharing class sfRest_ClippOrderSAPInterface {

    @HttpPost
    global static List<OrderProductData> getOrderProducts(Id ContractId, Id OrderProductSummaryId){

        List<OrderProductData> lstOpData = new List<OrderProductData>();
        Set<Id> slhIds = new Set<Id>();
        Set<Id> parentCaseIds = new Set<Id>();
        String rootQLNum1 = [select Id, Name, ZVP_Root_QL_Number_1__c
                                        from ZVP_Order_Product_Summary__c 
                                        where id = :OrderProductSummaryId]?.ZVP_Root_QL_Number_1__c;
        Set<String> rootQlNums = New Set<String>();
        rootQlNums.add(rootQLNum1);

        System.debug(rootQlNums);

        List<ZVP_Order_Product_Summary__c> lstOps = [select id, isdeleted, name, currencyisocode,
            createddate, createdbyid, lastmodifieddate,LastModifiedBy.Name, lastmodifiedbyid, systemmodstamp, 
            zvp_account__c, zvp_contract__c,
            zvp_quantity__c, zvp_product_code__c,
            ZVP_Root_QL_Number_1__c, zvp_start_date__c, zvp_end_date__c, 
            zvp_total_price__c, zvp_franchise_name__c,  
            zvp_atf_status__c, ZVP_Ad_Request__c,
            zvp_sales_line_header__c,ZVP_Sales_Line_Header__r.Name,
            ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c,
            ZVP_Sales_Line_Header__r.ZVP_Short_Name__c,
            ZVP_Sales_Line_Header__r.ZVP_Issue_Code__c,
            ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c,
            zvp_origin_order_product__c, zvp_pre_payment_completed__c, 
            ZVP_Canceled_Bundles__c, 
            ZVP_Latest_Order_Product__r.Product2.ProductCode, 
            ZVP_Latest_Order_Product__r.Product2.ZVP_Clip_External_ID__c ,
            ZVP_Latest_Order_Product__r.Product2.ZVP_External_ID__c, 
            ZVP_Contract__r.ContractNumber, ZVP_Contract__r.StartDate, ZVP_Contract__r.EndDate,
            ZVP_Account__r.Name, 
            ZVP_Account__r.ZVP_Legacy_Acct_ID__c,ZVP_Account__r.ZVP_Legacy_Acct_ID2__c, 
            ZVP_Account__r.Type, ZVP_Account__r.ZVP_Account_Status__c,
            ZVP_Account__r.BillingStreet,  ZVP_Account__r.BillingCity, ZVP_Account__r.BillingState, ZVP_Account__r.BillingPostalCode, ZVP_Account__r.BillingCountry, 
            ZVP_Account__r.blng__BillToContact__c, ZVP_Account__r.blng__BillToContact__r.FirstName,ZVP_Account__r.blng__BillToContact__r.LastName, 
            ZVP_Account__r.blng__BillToContact__r.Phone, ZVP_Account__r.blng__BillToContact__r.Email, 
            ZVP_Account__r.Phone, ZVP_Account__r.Website, ZVP_Account__r.ZVP_External_Id__c,
            ZVP_Account__r.ZVP_NAIC__r.NAIC__c,
            ZVP_Account__r.ZVP_NAIC__r.Name,
            ZVP_Account__r.ZVP_NAIC__r.ZVP_Category_Brand__c,
            ZVP_Account__r.ZVP_VIC_Category1__c, ZVP_Account__r.ZVP_VIC_Category2__c, ZVP_Account__r.ZVP_VIC_Category3__c,
            ZVP_Account__r.ZVP_Franchise__c,
            ZVP_Account__r.ZVP_Franchise__r.AccountNumber  ,
            ZVP_Contract__r.Owner.Name,ZVP_Contract__r.Owner.Phone,ZVP_Contract__r.Owner.Email,
            ZVP_Contract__r.OwnerId , ZVP_Contract__r.Owner.ZVP_Legacy_Employee_ID__c,
            ZVP_Latest_Order_Product__r.Product2.Family,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.ZVP_Legacy_Employee_ID__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive, 
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Phone ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Email ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c,
            
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Phone,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Email,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Name ,
            ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c , ZVP_Latest_Order_Product__r.ZVP_Page_Preference__c,
            ZVP_Latest_Order_Product__r.ZVP_Page_Position_Preference__c, 
            ZVP_Latest_Order_Product__r.ZVP_Page_Side_Preference__c, 
            ZVP_Latest_Order_Product__r.ZVP_PageNum_Preference__c , 
            ZVP_Latest_Order_Product__r.ZVP_Pagination_Notes__c,
            ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c, ZVP_Total_Price_with_tax__c,
            ZVP_Latest_Order_Product__r.ZVP_Piece_Height_in_Inches__c,
            ZVP_Latest_Order_Product__r.ZVP_Piece_Weight_in_OZs__c,
            ZVP_Latest_Order_Product__r.ZVP_Piece_Width_in_Inches__c,
            ZVP_Latest_Order_Product__r.ZVP_Customer_Order_Number__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Internal_Notes__c ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Source__c

        from ZVP_Order_Product_Summary__c 
        where ZVP_Contract__c = :ContractId 
                and ZVP_Root_QL_Number_1__c in :rootQlNums
                and  ( ZVP_Latest_Order_Product__r.Product2.Family = 'Clipper Print' or ZVP_Product_Code__c = 'CL-CC' )
                and ( Not ZVP_Product_Code__c in ( 'CL-ONPAGE', 'CL-OFFPAGE' , 'CL-LDPP' , 'CL-LDP_Postage') )
            order by Name ];


            // Read Additional Details
            for (ZVP_Order_Product_Summary__c ops: lstOps ){
                slhIds.add(ops.zvp_sales_line_header__c);
                if ( ops.ZVP_Ad_Request__c != null)
                    parentCaseIds.add(ops.ZVP_Ad_Request__c);
            }
            List<ZVP_Order_Location__c> cclocs = [select id, Name, ZVP_Sales_Line_Header__c, ZVP_Location__r.Name, ZVP_Location__r.Description, 
                            ZVP_Location__r.VisitorAddress.Street,   ZVP_Location__r.VisitorAddress.City, ZVP_Location__r.VisitorAddress.State, 
                            ZVP_Location__r.VisitorAddress.PostalCode, ZVP_Location__r.VisitorAddress.Country, 
                            ZVP_Location__r.VisitorAddress.Latitude, ZVP_Location__r.VisitorAddress.Longitude, ZVP_Location__r.VisitorAddress.AddressType,    
                            ZVP_Location__r.LocationType, ZVP_Location__r.ZVP_Hours__c, ZVP_Location__r.ZVP_Phone__c, ZVP_Location__r.ZVP_Website__c
                            from ZVP_Order_Location__c 
                            where ZVP_Sales_Line_Header__c in :slhIds 
                                        Limit 1];
            List<Case> adReqCases = [select Id, CaseNumber, Subject,  Status , ZVP_Earliest_Service_Date__c,
                         ZVP_External_Graphic_ID__c , ParentId
                          from Case where ParentId in :parentCaseIds];
            for (ZVP_Order_Product_Summary__c ops: lstOps ){
                OrderProductData opsd = new OrderProductData(ops);
                // For Client Copy Find the Location and Send Location Info
                if (ops.ZVP_Product_Code__c == 'CL-CC' && cclocs.size() > 0) {
                    //lstOpData.add(opsd);
                    fill_shiptoData(opsd, cclocs[0] );
                }

                // Fill Desoto Ad Req Case Details 
                if (ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c <> null ){
                    for (Case adReqCase: adReqCases){
                        if (adReqCase.ParentId == ops.ZVP_Ad_Request__c){
                            fill_desotoAdReqCase(opsd, adReqCase);
                        }
                    }   // Ad Req Cases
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
        
        public String AccountName;
        public String AccountExtId;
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
         
        public String ATFStatus ;
        public String Promotion;
        
        
         
        public Decimal Quantity ;
        public String ProductFamily;
        public String ProductCode ;
        public String ProductExtId;
        public String ClippProductCode ;
        public Boolean PrePaymentCompleted ;
        public Decimal RetailAmount ;
        public String transCurrency ;
        public String LastModifiedBy ;
        public Datetime LastModifiedTime ;
        
        public String SalesRepPhone ;
        public String SalesRepEmail ;
        public String SalesRepName ;
        public String salesrepId ;     // User ID
       
        public Integer CanceledBundles;
        public String Preference_Notes;

        public String Internal_Notes;
        
        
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
        public String Pagination_Notes { get; set; }


        global String StaffId ;         // VPO Staff ID
         
        global Decimal DesotoNumber;
        global String DesotoName;
        global String IssueCode;
        global String AdNumber;
        global Id CaseId;
        global String CaseStatus;
        global string CaseNumber;



        global OrderProductData( ZVP_Order_Product_Summary__c ops ){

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
            
            AccountId = ops.ZVP_Account__c;
            AccountExtId = ops.ZVP_Account__r.ZVP_External_Id__c;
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
            NAICDesc = ops.ZVP_Account__r.ZVP_NAIC__r.Name;
            Category1 = ops.ZVP_Account__r.ZVP_VIC_Category1__c;
            Category2 = ops.ZVP_Account__r.ZVP_VIC_Category2__c;
            Category3 = ops.ZVP_Account__r.ZVP_VIC_Category3__c;
            CategoryBrand = ops.ZVP_Account__r.ZVP_NAIC__r.ZVP_Category_Brand__c;
            
             
            ATFStatus = ops.zvp_atf_status__c;
            
            
            Quantity = ops.ZVP_Quantity__c;
            ProductFamily = ops.ZVP_Latest_Order_Product__r.Product2.Family;
            ProductCode = ops.ZVP_Product_Code__c;
            ProductExtId = ops.ZVP_Latest_Order_Product__r.Product2.ZVP_External_ID__c;
            ClippProductCode = ops.ZVP_Latest_Order_Product__r.Product2.ZVP_Clip_External_ID__c;
            PrePaymentCompleted = ops.zvp_pre_payment_completed__c;
            //RetailAmount = ops.ZVP_Total_Price_with_tax__c;  // Not Need Retail Amount in SAP 
            transCurrency = ops.currencyisocode;
            LastModifiedBy = ops.LastModifiedBy.Name;
            LastModifiedTime = ops.lastmodifieddate;
            SLHID = ops.ZVP_Sales_Line_Header__c;
            SLHName = ops.ZVP_Sales_Line_Header__r.Name;
            if ( ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c != null ) {
                DesotoNumber = ops.ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c;
                DesotoName = ops.ZVP_Sales_Line_Header__r.ZVP_Short_Name__c;
                IssueCode = ops.ZVP_Sales_Line_Header__r.ZVP_Issue_Code__c;
                Quantity = ops.ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c;
            }
            CanceledBundles = (Integer) ( (ops.ZVP_Canceled_Bundles__c == null) ? 0: ops.ZVP_Canceled_Bundles__c );
            
            // When Sales Rep Inactive Use Contract Owner as Rep
            if ( ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive == true){
                SalesRepName = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name;
                SalesRepPhone = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Phone;
                SalesRepEmail = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Email;
                salesrepId = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c;
                 
                StaffId = '';
                Map<Id,ZVP_UserStaff__c> userStf = Util.getUserStaff(ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c, ops.ZVP_Account__r.ZVP_Franchise__c);
                if ( userStf.size() > 0)
                    StaffId =  userStf.Values()[0].Name;

            }
            else {  
                SalesRepName = ops.ZVP_Contract__r.Owner.Name;
                SalesRepPhone = ops.ZVP_Contract__r.Owner.Phone;
                SalesRepEmail = ops.ZVP_Contract__r.Owner.Email;
                salesrepId = ops.ZVP_Contract__r.OwnerId;
                 
                 StaffId = '';
                Map<Id,ZVP_UserStaff__c> userStf = Util.getUserStaff(ops.ZVP_Contract__r.OwnerId, ops.ZVP_Account__r.ZVP_Franchise__c);
                if ( userStf.size() > 0)
                    StaffId =  userStf.Values()[0].Name;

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
            Pagination_Notes = ops.ZVP_Latest_Order_Product__r.ZVP_Pagination_Notes__c;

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
                AdNumber = ops.ZVP_Latest_Order_Product__r.ZVP_Customer_Order_Number__c;
                Preference_Notes +=  ' CSI Info:'+
                                ' Ht: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Height_in_Inches__c +
                                ' Wt: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Weight_in_OZs__c +
                                ' W: ' + ops.ZVP_Latest_Order_Product__r.ZVP_Piece_Width_in_Inches__c;
            }              
            promotion = ops.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c;
            
            Internal_Notes = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Internal_Notes__c;
            Internal_Notes = (Internal_Notes == null) ? null : Internal_Notes.replaceAll('[^a-zA-Z0-9 ]', '').replaceAll('\\s+', ' ').trim();
            
            // Repalce OPS Num If any for the Source
           
            if ( ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Source__c != null ){
                REPLACEOPSNUM = [select id,   name 
                            from ZVP_Order_Product_Summary__c 
                        where ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__c = :ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Source__c]?.Name;
            }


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
    
    public static void   fill_desotoAdReqCase(OrderProductData opsd, Case adReqCase){
        opsd.CaseId = adReqCase.Id;
        opsd.CaseNumber = adReqCase.CaseNumber;
        opsd.CaseStatus = adReqCase.Status;
        if ( adReqCase.ZVP_External_Graphic_ID__c != null ){
            opsd.AdNumber = adReqCase.ZVP_External_Graphic_ID__c ;
        }
        else {
            opsd.AdNumber = adReqCase.CaseNumber;
        }

    }
}