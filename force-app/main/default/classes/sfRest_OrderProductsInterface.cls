// This is Interface to Send to SAP For Solo Order Products Summary
// Developer : Adi K
@RestResource(urlMapping='/OrderProductsInterface/*')
global with sharing class sfRest_OrderProductsInterface {

    @HttpPost
    global static List<OrderProductData> getOrderProducts(Id ContractId, Id OrderProductSummaryId, String productFamily){

        List<OrderProductData> lstOpData = new List<OrderProductData>();
        String rootQLNums = [select Id, Name, ZVP_Root_QL_Number_1__c
                                        from ZVP_Order_Product_Summary__c 
                                        where id = :OrderProductSummaryId]?.ZVP_Root_QL_Number_1__c;
        if ( productFamily == null ) productFamily = 'Solo';
        List<ZVP_Order_Product_Summary__c> lstOps = [select id, isdeleted, name, currencyisocode,
            createddate, createdbyid, lastmodifieddate,LastModifiedBy.Name, lastmodifiedbyid, systemmodstamp, 
            zvp_account__c, zvp_contract__c,
            zvp_quantity__c, zvp_product_code__c,
            ZVP_Root_QL_Number_1__c, zvp_start_date__c, zvp_end_date__c, 
            zvp_total_price__c, zvp_franchise_name__c, zvp_graphic_order_status__c, zvp_list_order_status__c,
            zvp_atf_status__c, zvp_sales_line_header__c, ZVP_Assigned_To__c,
            zvp_origin_order_product__c, zvp_pre_payment_completed__c, 
            ZVP_Canceled_Bundles__c, 
            ZVP_Origin_Order_Product__r.Product2.ProductCode, 
            ZVP_Origin_Order_Product__r.Product2.ZVP_External_ID__c, 
            ZVP_Contract__r.ContractNumber, ZVP_Contract__r.StartDate, ZVP_Contract__r.EndDate,
            ZVP_Account__r.Name, ZVP_Account__r.ZVP_External_ID__c, ZVP_Account__r.Type, ZVP_Account__r.ZVP_Valpak_Org_ID__c, 
            ZVP_Account__r.ZVP_NAIC__r.NAIC__c,
            ZVP_Account__r.ZVP_Franchise__c,
            ZVP_Account__r.ZVP_Franchise__r.AccountNumber  ,
            zvp_list_request__c, ZVP_List_Request__r.Name, 
            ZVP_List_Request__r.ZVP_List_Request_Status__c,
            ZVP_List_Request__r.ZVP_Contract_Length__c, ZVP_List_Request__r.ZVP_Total_Billing_Cost__c,
            zvp_ad_request__c, ZVP_Ad_Request__r.CaseNumber,
           // zvp_ad_request_status__c,
            ZVP_Ad_Request__r.Status,
            ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c,
            ZVP_Origin_Order_Product__r.Product2.Family,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.IsActive, 
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name ,
            ZVP_Origin_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__c ,
            ZVP_Contract__r.Owner.Name,
            ZVP_Contract__r.OwnerId 
        from ZVP_Order_Product_Summary__c 
        where ZVP_Contract__c = :ContractId 
                and ZVP_Origin_Order_Product__r.Product2.Family = :productFamily 
            order by ZVP_Contract__c , ZVP_Root_QL_Number_1__c ];

            for (ZVP_Order_Product_Summary__c ops: lstOps ){
                if ( rootQLNums <> null && ops.ZVP_Root_QL_Number_1__c <> rootQLNums) Continue;   // Not Same Bundle

                OrderProductData opsd = new OrderProductData(ops);
                lstOpData.add(opsd);
            }
        system.debug('lstOpData:' + lstOpData);    
        return lstOpData;
    }

    global class OrderProductData{
        public String Contract;
        public Date Contract_st_Date;
        public Date Contract_end_Date;
        public String OPSNumber;
        public Date st_Date;
        public Date end_Date;
        public String RootQLNumber;
        public String Franchise;
        public Id AccountId;
        public String AccountNumber;
        public String AccountName;
        public String AccountType;
        public Integer AccountOrgId;
        public String NAICCode;
        public Id ListRequestId;
        public String ListRequestNumber;
        public String ListRequestStatus;
        public String ListRequestPrimaryZip;
        public Id AdRequestId;
        public String AdRequestNumber;
        public String AdRequestStatus;
        public String GraphicExtID ;
        public String ATFStatus ;
        public String ListOrderStatus ;
        public String GraphicOrderStatus;
        public Decimal Quantity ;
        public String ProductFamily;
        public String ProductCode ;
        public String ProductCodeExt ;
        public Boolean PrePaymentCompleted ;
        public Decimal RetailAmount ;
        public String transCurrency ;
        public String LastModifiedBy ;
        public Datetime LastModifiedTime ;
        public String Coordinator ;
        public String SalesRepName ;
        public String StaffId ;         // VPO Staff ID
        public String ContractLength;
        public Integer CanceledBundles;
        public Decimal TotalBillingCost;
 
        public OrderProductData( ZVP_Order_Product_Summary__c ops ){

            Contract = ops.ZVP_Contract__r.ContractNumber;
            Contract_st_Date = ops.ZVP_Contract__r.StartDate;
            Contract_end_Date = ops.ZVP_Contract__r.EndDate;
            OPSNumber = ops.Name;
            st_Date = ops.zvp_start_date__c;
            end_Date = ops.zvp_end_date__c;
            RootQLNumber = ops.ZVP_Root_QL_Number_1__c;
            Franchise = ops.ZVP_Account__r.ZVP_Franchise__r.AccountNumber;
            AccountId = ops.zvp_account__c;
            AccountName = ops.ZVP_Account__r.Name;
            AccountNumber = ops.ZVP_Account__r.ZVP_External_ID__c	;
            AccountType = ops.ZVP_Account__r.Type;
            AccountOrgId = (Integer) ops.ZVP_Account__r.ZVP_Valpak_Org_ID__c;
            NAICCode = ops.ZVP_Account__r.ZVP_NAIC__r.NAIC__c;
            ListRequestId = Ops.zvp_list_request__c ;
            ListRequestNumber = ops.ZVP_List_Request__r.Name;
            ListRequestStatus = ops.ZVP_List_Request__r.ZVP_List_Request_Status__c;
            ListRequestPrimaryZip = '0';
            AdRequestId = ops.zvp_ad_request__c;
            AdRequestNumber = ops.ZVP_Ad_Request__r.CaseNumber;
            AdRequestStatus = ops.ZVP_Ad_Request__r.Status;
            GraphicExtID = ops.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            ATFStatus = ops.zvp_atf_status__c;
            ListOrderStatus = ops.zvp_list_order_status__c;
            GraphicOrderStatus = ops.zvp_graphic_order_status__c;
            Quantity = ops.ZVP_Quantity__c;
            ProductFamily = ops.ZVP_Origin_Order_Product__r.Product2.Family;
            ProductCode = ops.ZVP_Product_Code__c;
            ProductCodeExt = ops.ZVP_Origin_Order_Product__r.Product2.ZVP_External_ID__c;
            PrePaymentCompleted = ops.zvp_pre_payment_completed__c;
            RetailAmount = ops.zvp_total_price__c;
            transCurrency = ops.currencyisocode;
            LastModifiedBy = ops.LastModifiedBy.Name;
            LastModifiedTime = ops.lastmodifieddate;
            Coordinator = ops.ZVP_Assigned_To__c;
            ContractLength = ops.ZVP_List_Request__r.ZVP_Contract_Length__c; 
            CanceledBundles = (Integer) ( (ops.ZVP_Canceled_Bundles__c == null) ? 0: ops.ZVP_Canceled_Bundles__c );
            TotalBillingCost =  (ops.ZVP_List_Request__r.ZVP_Total_Billing_Cost__c == null) ? 0: ops.ZVP_List_Request__r.ZVP_Total_Billing_Cost__c ;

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

        }

    }
}