@RestResource(urlMapping='/VPOAutoOrderInterface/*')
global with sharing class sfRest_VPOAuto_OrderInterface {
// SF->VPO Automation Interface API Extract Called from Mule Based on Out Queue Records
// For Amendment/Dist Changes SF will Pass VPO Order(s) linked to SLH/DV
// Added to Test Version CHanghes 

    public sfRest_VPOAuto_OrderInterface() {

    }

    @HttpPOst
    global static sfIntfwrapper getSFOrderData(Id ContractId, 
                            String SLHId,
                            String ActionType){

        sfIntfwrapper sfintfData = new sfIntfwrapper();
        slhData sh = new slhData();
        Set<Id> OrdIds = new Set<Id>();
        Set<Id> OpIds = new Set<Id>();
        Set<Id> sshIds = new Set<Id>();
        Set<Id> acctIds = new Set<Id>();
        Map<Id, Order__c> mapVpoVh = new Map<Id, Order__c>();
        Map<Id, Order__c> mapVpoVi = new Map<Id, Order__c>();
//--------------------------------------------------------------------------------------//        
        // First Read all Parent Ids for Order Item for Contract/Bundle
        for ( OrderItem oi: [select Id , OrderItemNumber, ZVP_Sales_Line_Header__c, 
            SBQQ__RequiredBy__c  , ZVP_Product_Code__c ,
            Order.ZVP_Contract__r.AccountId,
            SBQQ__RevisedOrderProduct__r.SBQQ__RequiredBy__c,
            ZVP_Staff_Sales_Header__c, ZVP_Staff_Sales_Header__r.Name
        from OrderItem 
        where Order.ZVP_Contract__c = :ContractId 
            and ( ZVP_Sales_Line_Header__c = :SLHId or 
                    SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c = :SLHId or 
                    SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c = :SLHId )	]){
            acctIds.add(oi.Order.ZVP_Contract__r.AccountId);
            if ( SLHId != null ) {   // Related Print/Bundles
                OpIds.add(oi.id);
            if ( oi.SBQQ__RequiredBy__c <> null)
                OpIds.add(oi.SBQQ__RequiredBy__c);
            }
            else {  // Only Stand alone Products
                if ( oi.SBQQ__RequiredBy__c == null && 
                    oi.SBQQ__RevisedOrderProduct__r.SBQQ__RequiredBy__c == null && 
                    ! oi.ZVP_Product_Code__c.contains('Wrapper') ) {
                    OpIds.add(oi.id);
                }
            }
        }

        // Skip If No Order Products
        if ( OpIds.size() == 0) return null;
//--------------------------------------------------------------------------------------//
        // Find the VPO Orders Related to Account/SLH if any
        for ( Order__c vo: [select Id, Name,ZVP_Account__c, ZVP_Sales_Line_Header__c, ZVP_Distribution_Version__c, 
                ZVP_Order_Class__c,  ZVP_Version_Description__c, ZVP_Order_Qty__c, 
                ZVP_Earliest_Delivery_Date__c, ZVP_Multi_Client_Order__c, ZVP_Product__c, 
                ZVP_Mailing_Program__c, ZVP_Graphic_Order__c
            from Order__c 
            where ZVP_Account__c in :acctIds
            and ZVP_Sales_Line_Header__c <> null
            and  ZVP_Sales_Line_Header__c = :SLHId]){
                if (vo.ZVP_Order_Class__c != 'VI' && vo.ZVP_Sales_Line_Header__c != null) // SLH Level
                    mapVpoVh.put(vo.ZVP_Sales_Line_Header__c, vo);
                if (vo.ZVP_Order_Class__c == 'VI' && vo.ZVP_Distribution_Version__c != null ) // DV Level
                    mapVpoVi.put(vo.ZVP_Distribution_Version__c, vo);                    
            }



//--------------------------------------------------------------------------------------//
        // Now Prepare the All Order Products and Dist Data
        List<OrderItem> lstOPs = New List<OrderItem>();
        for ( OrderItem op: [select Order.ZVP_Contract__c, Order.ZVP_Contract__r.ContractNumber , Order.ZVP_Contract__r.StartDate, Order.ZVP_Contract__r.EndDate, Order.ZVP_Contract__r.ContractTerm, Order.ZVP_Contract__r.OwnerId, 
        Order.ZVP_Contract__r.Owner.Name, Order.ZVP_Contract__r.Owner.VPO_All_Staff_Ids__c  , Order.ZVP_Contract__r.AccountId, 
        Order.ZVP_Contract__r.Account.ZVP_External_ID__c, Order.ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c,
        Order.ZVP_Contract__r.Account.Name, Order.ZVP_Contract__r.Account.OwnerId, 
        Order.ZVP_Contract__r.Account.Owner.Name, Order.ZVP_Contract__r.Account.ZVP_Valpak_Org_ID__c, 
        Order.ZVP_Contract__r.Account.ZVP_Franchise__c,
        Order.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber ,
        Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c, Order.ZVP_Sales_Campaign__r.Name,
        ZVP_Sales_Line_Header__c, ZVP_Sales_Line_Header__r.Name, ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c, ZVP_Sales_Line_Header__r.ZVP_Local_Dist_Start_Date__c, ZVP_Sales_Line_Header__r.ZVP_Local_Dist_End_Date__c, 
        ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c, ZVP_Sales_Line_Header__r.ZVP_Outbound_Dist_Start_Date__c, ZVP_Sales_Line_Header__r.ZVP_Outbound_Dist_End_Date__c, ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c ,
        OrderId, Order.OrderNumber,  Order.ZVP_Internal_Notes__c, Order.ZVP_Client_Agreed_without_e_Signature__c, 
        id, OrderItemNumber, SBQQ__RevisedOrderProduct__c, SBQQ__RequiredBy__c, ServiceDate, EndDate, 
        ZVP_Product_Code__c,Product2.Family, Product2.ZVP_Product_Type__c, Product2Id,
        Quantity, UnitPrice, TotalPrice,SBQQ__TaxAmount__c,
        ZVP_Discount_Promotion__c,SBQQ__QuoteLine__r.ZVP_Sales_Promo__c,
        ZVP_Imprinting__c, ZVP_Print_and_Hold__c, ZVP_Selective_Targeting__c, 
        ZVP_Versioning__c, ZVP_Call_Tracking_Type__c, ZVP_Optimization_Service__c, ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c ,  
        ZVP_Staff_Sales_Header__c, ZVP_Staff_Sales_Header__r.Name,
        SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c, SBQQ__QuoteLine__r.ZVP_Override_Variant__c ,
        SBQQ__QuoteLine__r.ZVP_Expected_Variant__c, SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Expected_Variant__c
        from OrderItem 
        where Order.ZVP_Contract__c = :ContractId
        and (NOT ZVP_Product_Code__c like '%Wrapper%' )       // Exclude Wrapper
        and ( SBQQ__RequiredBy__c in :OpIds or id in :OpIds or
                SBQQ__RevisedOrderProduct__r.SBQQ__RequiredBy__c in :OpIds) 
        order by OrderItemNumber ] ){

                    lstOPs.add(op);
                    if ( op.ZVP_Staff_Sales_Header__c <> null){
                        sshIds.add(op.ZVP_Staff_Sales_Header__c) ;
                    }
        }

        System.debug(sshIds);

//--------------------------------------------------------------------------------------//
        //get flag if SF should calculate variants  
        ZVP_Valpak_Interfaces_Control__mdt varInterface = [select DeveloperName, Active__c
                                                      from ZVP_Valpak_Interfaces_Control__mdt
                                                      where DeveloperName = 'SF_VPO_Order_Interface_Variants' LIMIT 1];
        Boolean varFlag = varInterface.Active__c;                                    

//--------------------------------------------------------------------------------------//
        Map<String, List<SObject>> mapssd = new Map<String, List<SObject>>();
        List<ZVP_Staff_Sales_Detail__c> lstssd = [select Id, Name,ZVP_Staff_Sales_Header__c,  ZVP_UserStaff__c, 
                                ZVP_UserStaff__r.Name, ZVP_User_Staff_Name__c, ZVP_Percentage_Responsible__c, 
                                ZVP_Override_Commission__c, ZVP_Start_Date__c, ZVP_End_Date__c
                                    from ZVP_Staff_Sales_Detail__c 
                                    where ZVP_Staff_Sales_Header__c in :sshIds ];
        mapssd = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstssd, 'ZVP_Staff_Sales_Header__c' );
//--------------------------------------------------------------------------------------//       
        for ( OrderItem op: lstOPs ){

        // Fill SLH and Parent Details from SLH Line or first Line 
        if ( op.ZVP_Sales_Line_Header__c != null || sh.ContractId == null ){
            sh.SalesLineHeaderId = op.ZVP_Sales_Line_Header__c;
            sh.ActionType = ActionType.replaceall(' ','');  
            if ( SLHId <> null )
                sh.SalesLineHeaderName = op.ZVP_Sales_Line_Header__r.Name;
            else 
                sh.SalesLineHeaderName = 'NONE';
            sh.LocalQty = op.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c;
            sh.LocalDistStartDate = op.ZVP_Sales_Line_Header__r.ZVP_Local_Dist_Start_Date__c;
            sh.LocalDistEndDate = op.ZVP_Sales_Line_Header__r.ZVP_Local_Dist_End_Date__c;
            sh.OutboundQty = op.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c;
            sh.OutboundDistStartDate = op.ZVP_Sales_Line_Header__r.ZVP_Outbound_Dist_Start_Date__c;
            sh.OutboundDistEndDate = op.ZVP_Sales_Line_Header__r.ZVP_Outbound_Dist_End_Date__c;
            sh.MultiClientFlag = op.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c;

            sh.ContractId = op.Order.ZVP_Contract__c;
            sh.ContractNumber = op.Order.ZVP_Contract__r.ContractNumber;
            sh.ContractStartDate = op.Order.ZVP_Contract__r.StartDate;
            sh.ContractEndDate = op.Order.ZVP_Contract__r.EndDate;
            sh.ContractTerm =   op.Order.ZVP_Contract__r.ContractTerm; 
            sh.ContractOwnerId = op.Order.ZVP_Contract__r.OwnerId;
            sh.ContractOwnerName = op.Order.ZVP_Contract__r.Owner.Name;
            Map<Id,ZVP_UserStaff__c> userStf = Util.getUserStaff(op.Order.ZVP_Contract__r.OwnerId, op.Order.ZVP_Contract__r.Account.ZVP_Franchise__c);
            if ( userStf.size() > 0)        // Contract Owner Staff 
                sh.ContractOwnerStaffNumber =  userStf.Values()[0].Name;

            sh.AccountId = op.Order.ZVP_Contract__r.AccountId;
            sh.AccountExternalId = op.Order.ZVP_Contract__r.Account.ZVP_External_ID__c;
            sh.AccountName = op.Order.ZVP_Contract__r.Account.Name;
            sh.AccountOwnerId = op.Order.ZVP_Contract__r.Account.OwnerId;
            sh.AccountOwnerName = op.Order.ZVP_Contract__r.Account.Owner.Name;
            Map<Id,ZVP_UserStaff__c> userStfAcct = Util.getUserStaff(op.Order.ZVP_Contract__r.Account.OwnerId, op.Order.ZVP_Contract__r.Account.ZVP_Franchise__c);
            if ( userStfAcct.size() > 0)    // Account Owner Staff
                sh.AccountOwnerStaffNumber =  userStfAcct.Values()[0].Name;
            if ( sh.AccountOwnerStaffNumber == null)
                sh.AccountOwnerStaffNumber = op.Order.ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c;
            sh.AccountOrgId = op.Order.ZVP_Contract__r.Account.ZVP_Valpak_Org_ID__c;
            sh.FranchiseNumber = op.order.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber;
            // Fill Related VPO Order Details for SLH - VH Order
           // sh.VPOOrderNumber = '';
           // sh.Mailing_Program = '';
           // sh.VPOProduct = '';
            Order__c vh = mapVpoVh.get(sh.SalesLineHeaderId);
            if ( vh <> null){
                sh.VPOOrderNumber = vh.ZVP_Graphic_Order__c;
                sh.VPOProduct = vh.ZVP_Product__c;
                sh.MailingProgram = vh.ZVP_Mailing_Program__c;     
            }
            
            //SF set variant
            if(varFlag) {
               // string sfVariant = VariantCalculator.getVariant('Order Product', op.Id);
                string sfVariant;
                if(op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Expected_Variant__c<>null){ //ql needs to be first in case only adding a line
                    sfVariant = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Expected_Variant__c;
                }else {
                    sfVariant = op.SBQQ__QuoteLine__r.ZVP_Expected_Variant__c;
                }

                if(sfVariant==null && sh.MailingProgram==null){
                    sh.MailingProgram = '';
                } else if(sfVariant!=null){
                    if(sh.MailingProgram == null || op.SBQQ__QuoteLine__r.ZVP_Override_Variant__c ) {
                        sh.MailingProgram = sfVariant;
                    } else if(sh.MailingProgram.contains('[1]') && (sfVariant == 'Mid Volume [O]' || sfVariant == '1 Panel/2 Panel HV [Q]')){
                        sh.MailingProgram = sfVariant;
                    } else if(sh.MailingProgram.contains('[O]') && (sfVariant.contains('[1]') || sfVariant == '1 Panel/2 Panel HV [Q]')){
                        sh.MailingProgram = sfVariant;
                    } else if(sh.MailingProgram.contains('[Q]') && (sfVariant.contains('[1]') || sfVariant == 'Mid Volume [O]')){
                        sh.MailingProgram = sfVariant;
                    }
                }
            }
            
    
        }   // SLH

        SForder ord = new SForder();
            if ( !OrdIds.contains( op.OrderId)){
                OrdIds.add(op.OrderId);

                ord.OrderId = op.OrderId;
                ord.OrderNumber = op.Order.OrderNumber;
                ord.InternalNotes = op.Order.ZVP_Internal_Notes__c;
                ord.ClientAgreedWoSignature = op.Order.ZVP_Client_Agreed_without_e_Signature__c;
                sh.orders.add(ord);              
            }
            else {  // Find Order from List
                for (SForder o: sh.orders ) {
                    if ( o.OrderId == op.OrderId)
                        ord = o;
                }
            }

            List<Sobject> ssds = mapssd.get(op.ZVP_Staff_Sales_Header__c);

            orderLine ol = new orderLine(op, ssds, varFlag);
            
            //overwrite ol discount promotion if variant is standard and retail promo is not. can prob remove once VPO logic updated
            if(sh.MailingProgram <> NULL && sh.MailingProgram.contains('Standard') && ol.DiscountPromotion <> 'Standard' && varFlag) ol.DiscountPromotion = 'Standard';
            
            ord.orderLines.add(ol);

        }   // OP

        // Now Get Dist
        for ( ZVP_Distribution_Version__c dv: [select  Id, Name,ZVP_Short_Name__c,  
            ZVP_Bulk_Quantity__c, ZVP_Supplements_Quantity__c, ZVP_Ad_Request__r.CaseNumber,
                ( select Id, Name, ZVP_JobNTA__r.Name, ZVP_JobNTA__r.ZVP_Job__r.Name, 
                ZVP_JobNTA__r.ZVP_NTA__c,  ZVP_Mail_Date__c, ZVP_Distribution_Type__c, 
                ZVP_Double_Insert__c,
                ZVP_Mailer__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber,    
                ZVP_Pending_Add__c, ZVP_Pending_Delete__c from Job_NTA_Selections__r ) 
            from ZVP_Distribution_Version__c 
            where ZVP_Sales_Line_Header__c = :SLHId]){
                Version ver = new Version(dv, mapVpoVi.get(dv.id));
                sh.Versions.add( ver);
            }
        sfintfData.slh = sh;
        return sfintfData;
    }
//--------------------------------------------------------------------------------------//

    global class sfIntfwrapper {
        SLHData SLH {get;set;}
    }
    global class SLHData {
        global String SalesLineHeaderId {get;set;}
        global String SalesLineHeaderName { get; set; }
        global String ActionType {get; set;}
        global Decimal LocalQty { get; set; }
        global Date LocalDistStartDate { get; set; }
        global Date LocalDistEndDate { get; set; }
        global Decimal OutboundQty { get; set; }
        global Date OutboundDistStartDate { get; set; }
        global Date OutboundDistEndDate { get; set; }
        global Boolean MultiClientFlag { get; set; }

        global String ContractId { get; set; }
        global String ContractNumber { get; set; }
        global Date ContractStartDate { get; set; }
        global Date ContractEndDate { get; set; }
        global Decimal ContractTerm { get; set; }
        global String ContractOwnerId { get; set; }
        global String ContractOwnerName { get; set; }
        global String ContractOwnerStaffNumber { get; set; }
        global String AccountId { get; set; }
        global String AccountExternalId { get; set; }
        global String AccountName { get; set; }
        global String AccountOwnerId { get; set; }
        global String AccountOwnerName { get; set; }
        global String AccountOwnerStaffNumber { get; set; }
        global Decimal AccountOrgId { get; set; }
        global String FranchiseNumber { get; set; }
        global String VPOOrderNumber { get; set; }
        global String MailingProgram { get; set; }
        global String VPOProduct { get; set; }
        
        global List<SForder> orders { get; set; }
        global List<Version> Versions { get; set; }

        SLHData(){
            orders = new List<SForder> ();
            Versions = new List<Version>();
        }
    }       // Launch Order
    global class SForder{
        global String OrderId   { get; set; }
        global String OrderNumber	{ get; set; }
        global String InternalNotes	{ get; set; }
        global Boolean ClientAgreedWoSignature	{ get; set; }
        global List<orderLine> orderLines { get; set; }
        SForder(){
            orderLines = new List<orderLine>();
        }
    }
    global class orderLine{
        global String OrderItemId	{ get; set; }
        global String OrderItemNumber	{ get; set; }
        global String RevisedOrderItemId	{ get; set; }
        global String ParentOrderItemId	{ get; set; }
        global Date StartDate { get; set; }
        global Date EndDate { get; set; }
        global String ProductCode { get; set; }
        global String ProductType {get; set;}
        global Decimal Quantity { get; set; }
        global Decimal UnitPrice { get; set; }
        global Decimal TotalPrice { get; set; }
        global Decimal TaxAmount {get; set;}
        global String DiscountPromotion { get; set; }
        global String SalesPromo { get; set; }
        global Boolean Imprinting { get; set; }
        global Boolean PrintandHold { get; set; }
        global Boolean SelectiveTargeting { get; set; }
        global Boolean Versioning { get; set; }
        global String CallTrackingType { get; set; }
        global Boolean OptimizationService { get; set; }
        global String MiscChargeType { get; set; }
        global String MiscChargeOtherType { get; set; }
        global String TradeBarterDescription  { get; set; }
        global List<SalesRep> SalesReps { get; set; }
        orderLine(){
            SalesReps = new List<SalesRep>();
        }
        orderLine(OrderItem op, List<Sobject> ssds, Boolean variantFlag ){
            SalesReps = new List<SalesRep>();
            OrderItemId = op.id;
            OrderItemNumber = op.OrderItemNumber;
            RevisedOrderItemId = op.SBQQ__RevisedOrderProduct__c;
            StartDate = op.ServiceDate;
            EndDate = op.EndDate;
            ProductCode = op.ZVP_Product_Code__c;
            //ProductType = 'Other';
            ProductType =  fill_prodType(op.Product2.ZVP_Product_Type__c);
            /*
            if ( op.Product2.Family == 'Valpak Print'){
                ProductType = 'Print';
            }
            else if ( op.Product2.Family == 'Valpak Digital'){
                if ( ProductCode == 'Digital_Package') 
                    ProductType = 'DigitalPackage';
                else if ( ProductCode == 'Call_Tracking') 
                    ProductType = 'CallTracking';
                else 
                    ProductType = 'Other';
                }
            else if ( op.ZVP_Product_Code__c == 'Surcharge'){
                ProductType = 'Miscellaneous';
                }
            */

            Quantity = op.Quantity;
            UnitPrice = op.UnitPrice;
            TotalPrice = op.TotalPrice;
            TaxAmount = op.SBQQ__TaxAmount__c;

            SalesPromo = op.SBQQ__QuoteLine__r.ZVP_Sales_Promo__c;
            Imprinting = op.ZVP_Imprinting__c;
            PrintandHold = op.ZVP_Print_and_Hold__c;
            SelectiveTargeting = op.ZVP_Selective_Targeting__c;
            Versioning = op.ZVP_Versioning__c;
            CallTrackingType = op.ZVP_Call_Tracking_Type__c;
            OptimizationService = op.ZVP_Optimization_Service__c;
            MiscChargeType = op.ZVP_Misc_Charge_Type__c;
            MiscChargeOtherType = op.ZVP_Misc_Charge_Other_Type__c;

            if(op.ZVP_Discount_Promotion__c == 'Business Booster'){
                DiscountPromotion = 'Business_Booster';
            } else if(op.ZVP_Discount_Promotion__c == 'Charity'){
                DiscountPromotion = 'Charity';
            } else if(op.ZVP_Discount_Promotion__c == 'Dining'){
                DiscountPromotion = 'Dining';
            } else if(op.ZVP_Discount_Promotion__c == 'Entertainment/Retail'){
                DiscountPromotion = 'Entertainment_Retail';
            } else if(op.ZVP_Discount_Promotion__c == 'Frequency Incentive'){
                DiscountPromotion = 'Frequency_Incentive';
            } else if(op.ZVP_Discount_Promotion__c == 'Reactivation'){
                DiscountPromotion = 'Reactivation';
            } else if(op.ZVP_Discount_Promotion__c == 'Seasonal'){
                DiscountPromotion = 'Seasonal';
            } else if(op.ZVP_Discount_Promotion__c == 'Business Builder'){
                DiscountPromotion = 'Business_Builder';
            } else if(op.ZVP_Discount_Promotion__c == 'Standard'){
                DiscountPromotion = 'Standard';
            } else if(op.ZVP_Discount_Promotion__c == 'Special Client Agreement'){
                DiscountPromotion = 'Standard';
            }else if(op.ZVP_Discount_Promotion__c == 'Valpak Piece'){
                DiscountPromotion = 'Standard'	;
            }else {
               // Throw new InvalidTypeException('Promo discount type not recognized: ' + op.ZVP_Discount_Promotion__c);                
            }

            if ( ProductCode == 'TradeBarter')   {
                TradeBarterDescription = op.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c;
            } 

            
            // For O&O send Promo as Standard if variant flag false
            if (op.Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c == 'Owned & Operated' && variantFlag==FALSE){
                DiscountPromotion = 'Standard';
            }
            


            // Now Add Sales Reps Data for Each OP, If any
            SalesRep sr = new SalesRep();    
            if ( ssds <> null){
            for ( SObject s: ssds){
                ZVP_Staff_Sales_Detail__c  ssd = (ZVP_Staff_Sales_Detail__c) s;
                SalesRep srep = new SalesRep();
                srep.SalesStaffKey = ssd.Name;       // ex. SSD-001223
                srep.SalesRepStaffNumber = ssd.ZVP_UserStaff__r.Name;       // ex. 32610025
                srep.SalesRepStaffName = ssd.ZVP_User_Staff_Name__c;    
                srep.SalesRepResponsiblePer = ssd.ZVP_Percentage_Responsible__c;
                srep.Start_date = ssd.ZVP_Start_Date__c;
                srep.End_date = ssd.ZVP_End_Date__c;
                SalesReps.add(srep);
            }
            }   // SSD
            
        }   // OP Init
    }   // Order Line

    global class SalesRep{
        global String SalesStaffKey { get; set; }
        global String SalesRepStaffNumber { get; set; }
        global String SalesRepStaffName { get; set; }
        global Decimal SalesRepResponsiblePer { get; set; }
        global Date Start_date { get; set; }
        global Date End_date { get; set; }
        
    }
    global class Version{
        global String VersionId { get; set; }
        global String VersionName { get; set; }
        global String ShortName { get; set; }
        global String AdRequestCaseNumber { get; set; }
        global Decimal BulkQty { get; set; }
        global Decimal SupplementsQty { get; set; }
        global String VPOOrderNumber { get; set; }
        global String MailingProgram { get; set; }
        global String VPOProduct { get; set; }

        global List<Distribution> Distributions { get; set; }
        Version ( ZVP_Distribution_Version__c dv, Order__c vi){
            VersionId = dv.id;
            VersionName = dv.Name;
            ShortName = dv.ZVP_Short_Name__c;
            AdRequestCaseNumber = dv.ZVP_Ad_Request__r.CaseNumber;
            BulkQty = dv.ZVP_Bulk_Quantity__c;
            SupplementsQty = dv.ZVP_Supplements_Quantity__c;
           // VPOOrderNumber = '';
           // Mailing_Program = '';
           // VPOProduct = '';
            if ( vi <> null){
                VPOOrderNumber = vi.ZVP_Graphic_Order__c;
                MailingProgram = vi.ZVP_Mailing_Program__c;
                VPOProduct = vi.ZVP_Product__c;
            }


            Distributions = new List<Distribution>();
            for (ZVP_Job_NTA_Selection__c jns: dv.Job_NTA_Selections__r  ){
                Distribution dist = new Distribution();
                dist.JobNumber = jns.ZVP_JobNTA__r.ZVP_Job__r.Name;
                dist.NTA = jns.ZVP_JobNTA__r.ZVP_NTA__c;
                dist.Distribution_Type = jns.ZVP_Distribution_Type__c;
                dist.DoubleInsert = jns.ZVP_Double_Insert__c;
                dist.MailingFranchiseNumber = jns.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber;
                Distributions.add( dist);
            }

        }
    }
    global class Distribution{
        global String JobNumber { get; set; }
        global String NTA { get; set; }
        global String Distribution_Type{ get; set; }
        global Boolean DoubleInsert { get; set; }
        global String MailingFranchiseNumber { get; set; }

    }
    public static String fill_prodType(string prodtype){

        return (prodtype == null) ? 'Other' : prodtype.split('\\[')[0];
    }


//--------------------------------------------------------------------------------------//    
}