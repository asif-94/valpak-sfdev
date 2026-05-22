// This is Interface to Send to Local Flavor For CCO and Loc Flavor Digital Orders Products 
// Developer : Adi K
@RestResource(urlMapping='/localflavororderinterface/*')
global with sharing class sfRest_localflavor_order_interface {

    @HttpPost
    global static List<OrderProductData> getOrderProducts(Id ContractId, Id OrderProductSummaryId, String action){

        List<OrderProductData> lstOpData = new List<OrderProductData>();
        //map<Id, List<AssociatedLocation>> mapActLocations = New map<Id, List<AssociatedLocation>>();
        String rootQLNums = [select Id, Name, ZVP_Root_QL_Number_1__c
                                        from ZVP_Order_Product_Summary__c 
                                        where id = :OrderProductSummaryId]?.ZVP_Root_QL_Number_1__c;
        
        List<ZVP_Order_Product_Summary__c> lstOps = [select id, isdeleted, name, currencyisocode,
            createddate, createdbyid, lastmodifieddate,LastModifiedBy.Name, lastmodifiedbyid, systemmodstamp, 
            ZVP_Clipp_Batch_Id__c, 
            zvp_contract__c, ZVP_Contract__r.ZVP_Clipp_Offer_Id__c,
            zvp_quantity__c, zvp_product_code__c,
            ZVP_Root_QL_Number_1__c, zvp_start_date__c, zvp_end_date__c, 
            zvp_total_price__c, zvp_franchise_name__c,  zvp_list_order_status__c,
            zvp_atf_status__c, zvp_sales_line_header__c,
            ZVP_Latest_Order_Product__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
            zvp_origin_order_product__c, zvp_pre_payment_completed__c, 
            ZVP_Canceled_Bundles__c, 
            ZVP_Origin_Order_Product__r.Product2.ProductCode, 
            ZVP_Origin_Order_Product__r.Product2.ZVP_External_ID__c, 
            ZVP_Contract__r.ContractNumber, ZVP_Contract__r.StartDate, ZVP_Contract__r.EndDate,
            ZVP_Account__c,
            ZVP_Account__r.Name, ZVP_Account__r.ZVP_Legacy_Acct_ID__c, 
            ZVP_Account__r.ZVP_Clipp_Business_Id__c,
            ZVP_Account__r.ZVP_Business_Write_Up__c,
            ZVP_Account__r.Type, 
            ZVP_Account__r.BillingStreet,  ZVP_Account__r.BillingCity, ZVP_Account__r.BillingState, ZVP_Account__r.BillingPostalCode, ZVP_Account__r.BillingCountry, 
            ZVP_Account__r.Phone, ZVP_Account__r.Website, 
            ZVP_Account__r.ZVP_NAIC__r.NAIC__c,
            ZVP_Account__r.ZVP_NAIC__r.Name,
            ZVP_Account__r.ZVP_NAIC__r.ZVP_Category_Brand__c,
            ZVP_Account__r.ZVP_VIC_Category1__c, ZVP_Account__r.ZVP_VIC_Category2__c, ZVP_Account__r.ZVP_VIC_Category3__c,
            ZVP_Account__r.ZVP_Franchise__c,
            ZVP_Account__r.ZVP_Franchise__r.AccountNumber  ,
            ZVP_Account__r.ZVP_Franchise__r.Name,
            
            ZVP_Origin_Order_Product__r.Product2.Family,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive, 
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c ,
            ZVP_Contract__r.Owner.Name,
            ZVP_Contract__r.OwnerId ,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Phone,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Email,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Name,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Location_Based_Deal__c, 
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Options__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Price__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Value__c
        from ZVP_Order_Product_Summary__c 
        where ZVP_Contract__c = :ContractId 
        and id = :OrderProductSummaryId 
        and ZVP_Product_Code__c in ('CL-CCODEAL', 'CL-LOCFLAVOR' ) 
            order by ZVP_Contract__c , ZVP_Root_QL_Number_1__c ];
            Set<Id> actIds = New Set<Id>();
            Set<Id> slhIds = new Set<Id>();
            for (ZVP_Order_Product_Summary__c ops: lstOps ){
                actIds.add(ops.zvp_account__c);
                slhIds.add(ops.ZVP_Sales_Line_Header__c);
                slhIds.add(ops.ZVP_Latest_Order_Product__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
            }
            List<ZVP_Order_Location__c> ordlocs = [select id, Name, ZVP_Sales_Line_Header__c, ZVP_Location__r.Name, ZVP_Location__r.Description, 
                            ZVP_Location__r.VisitorAddress.Street,   ZVP_Location__r.VisitorAddress.City, ZVP_Location__r.VisitorAddress.State, 
                            ZVP_Location__r.VisitorAddress.PostalCode, ZVP_Location__r.VisitorAddress.Country, 
                            ZVP_Location__r.VisitorAddress.Latitude, ZVP_Location__r.VisitorAddress.Longitude, ZVP_Location__r.VisitorAddress.AddressType,
                            ZVP_Location__r.VisitorAddress.Description,    
                            ZVP_Location__r.LocationType, ZVP_Location__r.ZVP_Hours__c, ZVP_Location__r.ZVP_Phone__c, ZVP_Location__r.ZVP_Website__c, 
                            ZVP_Location__r.ZVP_Clipp_Business_Location_Id__c
                            from ZVP_Order_Location__c 
                            where ZVP_Sales_Line_Header__c in :slhIds];
            /*
            for ( AssociatedLocation oloc : [SELECT Id,ParentRecordId,  LocationId, Location.Name, Location.LocationType,
                    Location.VisitorAddress.Street, Location.VisitorAddress.City,Location.VisitorAddress.PostalCode,
                    Location.VisitorAddress.State,Location.VisitorAddress.Country,
                    Location.VisitorAddress.Latitude,Location.VisitorAddress.Longitude, 
                    Location.VisitorAddress.AddressType,  
                    Location.VisitorAddress.Description,
                    Location.ZVP_Phone__c, Location.ZVP_Website__c, Location.ZVP_Hours__c
                FROM AssociatedLocation WHERE ParentRecordId in :actIds ]){

                    if ( !mapActLocations.containsKey(oloc.ParentRecordId)){
                        mapActLocations.put(oloc.ParentRecordId, New List<AssociatedLocation>());
                    }

                    mapActLocations.get(oloc.ParentRecordId).add(oloc);
            }   // For all Locs
            system.debug('mapActLocations: ' + mapActLocations);
            */


            for (ZVP_Order_Product_Summary__c ops: lstOps ){
                if ( rootQLNums <> null && ops.ZVP_Root_QL_Number_1__c <> rootQLNums) Continue;   // Not Same Bundle

                OrderProductData opsd = new OrderProductData(ops);
                // Add Location for the Account
                //List<AssociatedLocation> locs = mapActLocations.get(ops.zvp_account__c);
                if ( ordlocs <> null){
                    for ( ZVP_Order_Location__c ordloc: ordlocs){
                        Location loc = New Location(ordloc);
                        opsd.Locations.add(loc);
                    }
                }
                lstOpData.add(opsd);
            }
        system.debug('lstOpData:' + lstOpData);    
        return lstOpData;
    }

    global class OrderProductData{
        
        public String ContractNum;
        public Id ContractId;
        public String ClipperOfferId;
        public String ClipperBatchId;
        public Date Contract_st_Date;
        public Date Contract_end_Date;
        public String OPSNumber;
        Public Id OPSId;
        public Date ops_st_Date;
        public Date ops_end_Date;
        public String RootQLNumber;
        public String Franchise;
        public String FranchiseName;
        public Id AccountId;
        public String ESPCustomerNum;
        public Decimal Clipp_Business_Id;
        public String Business_WriteUp;
        public String AccountName;
        public String AccountType;
        public String Phone;
        public String WebSite;
        public String BillingStreet;
        public String BillingCity;
        public String BillingState;
        public String BillingPostalCode;
        public String BillingCountry;
        public String NAICCode;
        public String NAICDesc;
        public String Category1;
        public String Category2;
        public String Category3;
        public String CategoryBrand;
        public String CCO_Deal_Option;
        public Decimal CCO_Deal_Price;
        public Decimal CCO_Deal_Value;
        /*
        public Id DataRequestId;
        public String DataRequestNumber;
        public String DataRequestStatus;
        public String DealWriteUp;
        public String CertInstructions;
        public Decimal ValidForDays;
        public String ValueDesc;
        public Decimal DealValue;
        public String BusinessHighlights;
        public Decimal MaxGiftQtyPerConsumer;
        public Decimal MaxQtyPerConsumer;
        public String Disclaimer;
        */
        public String ATFStatus ;
 //       public String GraphicOrderStatus;
        public Integer Quantity ;
        public String ProductFamily;
        public String ProductCode ;
        public String ProductCodeExt ;
        public Boolean PrePaymentCompleted ;
        public String LastModifiedBy ;
        public Datetime LastModifiedTime ;
        public String Coordinator ;
        public String SalesRepName ;
        public String StaffId ;         // VPO Staff ID
        public String Staff_LegacyId ;         // Clipp Staff ID
        public List<Location> Locations { get; set; }

        public String PrimaryContPhone { get; set; }
        public String PrimaryContEmail { get; set; }
        public String PrimaryContName { get; set; }
        public Boolean LocationBasedDeal { get; set; }

        public OrderProductData( ZVP_Order_Product_Summary__c ops ){

            Locations = new List<Location>();       // Blank List
            ContractNum = ops.ZVP_Contract__r.ContractNumber;
            ContractId = ops.ZVP_Contract__r.Id;
            ClipperOfferId = ops.ZVP_Contract__r.ZVP_Clipp_Offer_Id__c;
            ClipperBatchId = ops.ZVP_Clipp_Batch_Id__c;
            Contract_st_Date = ops.ZVP_Contract__r.StartDate;
            Contract_end_Date = ops.ZVP_Contract__r.EndDate;
            OPSNumber = ops.Name;
            OPSId = ops.Id;
            ops_st_Date = ops.zvp_start_date__c;
            ops_end_Date = ops.zvp_end_date__c;
            RootQLNumber = ops.ZVP_Root_QL_Number_1__c;
            Franchise = ops.ZVP_Account__r.ZVP_Franchise__r.AccountNumber;
            FranchiseName = ops.ZVP_Account__r.ZVP_Franchise__r.Name;
            AccountId = ops.zvp_account__c;
            AccountName = ops.ZVP_Account__r.Name;
            ESPCustomerNum = ops.ZVP_Account__r.ZVP_Legacy_Acct_ID__c;
            Clipp_Business_Id = ops.ZVP_Account__r.ZVP_Clipp_Business_Id__c;
            Business_WriteUp = ops.ZVP_Account__r.ZVP_Business_Write_Up__c;
            AccountType = ops.ZVP_Account__r.Type;
            Phone = ops.ZVP_Account__r.Phone;
            WebSite = ops.ZVP_Account__r.WebSite;
            BillingStreet = ops.ZVP_Account__r.BillingStreet;
            BillingCity = ops.ZVP_Account__r.BillingCity;
            BillingState = ops.ZVP_Account__r.BillingState;
            BillingPostalCode = ops.ZVP_Account__r.BillingPostalCode;
            BillingCountry = ops.ZVP_Account__r.BillingCountry;

            NAICCode = ops.ZVP_Account__r.ZVP_NAIC__r.NAIC__c;
            NAICDesc = ops.ZVP_Account__r.ZVP_NAIC__r.Name;
            Category1 = ops.ZVP_Account__r.ZVP_VIC_Category1__c;
            Category2 = ops.ZVP_Account__r.ZVP_VIC_Category2__c;
            Category3 = ops.ZVP_Account__r.ZVP_VIC_Category3__c;
            CategoryBrand = ops.ZVP_Account__r.ZVP_NAIC__r.ZVP_Category_Brand__c;
            /*
            DataRequestId = Ops.zvp_list_request__c ;
            DataRequestNumber = ops.ZVP_List_Request__r.Name;
            DataRequestStatus = ops.ZVP_List_Request__r.ZVP_List_Request_Status__c;
            DealWriteUp = ops.ZVP_List_Request__r.ZVP_Deal_Write_Up__c; 
            CertInstructions = ops.ZVP_List_Request__r.ZVP_Certificate_Instructions__c; 
            ValidForDays = (ops.ZVP_List_Request__c == null)? 60: ops.ZVP_List_Request__r.ZVP_Valid_For_Days__c;
            ValueDesc = ops.ZVP_List_Request__r.ZVP_Value_Description__c;
            DealValue = ops.ZVP_List_Request__r.ZVP_Deal_Value__c;
            
            BusinessHighlights = ops.ZVP_List_Request__r.ZVP_Business_Highlights__c; 
            MaxGiftQtyPerConsumer = ops.ZVP_List_Request__r.ZVP_Max_Gift_Qty_Per_Consumer__c;
            MaxQtyPerConsumer = ops.ZVP_List_Request__r.ZVP_Max_Qty_Per_Consumer__c;
            Disclaimer = ops.ZVP_List_Request__r.ZVP_Disclaimer__c;
*/
            CCO_Deal_Option = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Options__c;
            CCO_Deal_Price = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Price__c;
            CCO_Deal_Value = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_CCO_Deal_Value__c;

            ATFStatus = ops.zvp_atf_status__c;
            
           // GraphicOrderStatus = ops.zvp_graphic_order_status__c;
            Quantity = (Integer) ops.ZVP_Quantity__c;
            ProductFamily = ops.ZVP_Origin_Order_Product__r.Product2.Family;
            ProductCode = ops.ZVP_Product_Code__c;
            ProductCodeExt = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_External_ID__c;
            PrePaymentCompleted = ops.zvp_pre_payment_completed__c;
            
            LastModifiedBy = ops.LastModifiedBy.Name;
            LastModifiedTime = ops.lastmodifieddate;
            Coordinator = ops.LastModifiedBy.Name;
 
            // When Sales Rep Inactive Use Contract Owner as Rep
            if ( ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive == true){
                SalesRepName = ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name;
                StaffId = '';
                Map<Id,ZVP_UserStaff__c> userStf = Util.getUserStaff(ops.ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c, ops.ZVP_Account__r.ZVP_Franchise__c);
                if ( userStf.size() > 0)
                    StaffId =  userStf.Values()[0].Name;
            }
            else {  
                SalesRepName = ops.ZVP_Contract__r.Owner.Name;
                StaffId = '';
                Map<Id,ZVP_UserStaff__c> userStf = Util.getUserStaff(ops.ZVP_Contract__r.OwnerId, ops.ZVP_Account__r.ZVP_Franchise__c);
                if ( userStf.size() > 0)
                    StaffId =  userStf.Values()[0].Name;
            }

            // Primary Contact
            PrimaryContPhone = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Phone;
            PrimaryContEmail = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Email;
            PrimaryContName = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__PrimaryContact__r.Name;
        
            LocationBasedDeal = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Location_Based_Deal__c;
        }

    }
    global class Location{
        public String LocationId { get; set; }
        public String LocationName { get; set; }
        public String Type { get; set; }
        public String city { get; set; }
        public String country { get; set; }
        public Decimal latitude { get; set; }
        public Decimal Longitude { get; set; }
        public String postalCode { get; set; }
        public String state { get; set; }
        public String street { get; set; }
        public String AddressType { get; set; }
        public String Description { get; set; }
        public String Phone { get; set; }
        public String Website { get; set; }
        public String Hours { get; set; }
        public Decimal Clipp_Location_Id { get; set; }
    Location( ZVP_Order_Location__c oloc){
        LocationId = oloc.ZVP_Location__r.Id;
        LocationName = oloc.ZVP_Location__r.Name;
        Type = oloc.ZVP_Location__r.LocationType;
        city = oloc.ZVP_Location__r.VisitorAddress.city; 
        state = oloc.ZVP_Location__r.VisitorAddress.state; 
        street = oloc.ZVP_Location__r.VisitorAddress.street; 
        postalCode = oloc.ZVP_Location__r.VisitorAddress.postalCode; 
        latitude = oloc.ZVP_Location__r.VisitorAddress.latitude; 
        longitude = oloc.ZVP_Location__r.VisitorAddress.longitude; 
        country = oloc.ZVP_Location__r.VisitorAddress.country; 
        AddressType = oloc.ZVP_Location__r.VisitorAddress.AddressType;
        Description = oloc.ZVP_Location__r.VisitorAddress.Description;
        Phone = oloc.ZVP_Location__r.ZVP_Phone__c;
        Website = oloc.ZVP_Location__r.ZVP_Website__c;
        Hours = oloc.ZVP_Location__r.ZVP_Hours__c;
        Clipp_Location_Id = oloc.ZVP_Location__r.ZVP_Clipp_Business_Location_Id__c;

        }
    }
}