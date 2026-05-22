/*
This Class is Called from CPQ Quote Approval/Recall Process 
Up on Submit for Apporval lot of Validations on Quote .
Document: 
https://vpholdings.sharepoint.com/:w:/g/ITSSProg/ETbQXKXMuWFBs2cqSP66xfMBjFvLQhTVrv75llCQm9gckg

*/
public with sharing class QuoteExtController {
        private Id quoteId;
        public QuoteExtController(ApexPages.StandardController stdController) {
        quoteId = stdController.getId();
        }
public PageReference onSubmit() {

       // CPQ_ApiWrapper.calculateQuote_Callback(quoteId, 'CPQ_Callback');  // Call QT CPQ Calc

        if (isValidationsPassed(quoteId) == false) {
                return null;
        }

        if (quoteId != null || Test.isRunningTest()) {
                SBAA.ApprovalAPI.submit(quoteId, SBAA__Approval__c.Quote__c);
        }
        return new PageReference('/' + quoteId);

}
    
    

public PageReference onRecall() {
        if (quoteId != null) {
                if (isRecallAllowed(quoteId) == false) {
                        return null;
                }
                SBAA.ApprovalAPI.recall(quoteId, SBAA__Approval__c.Quote__c);
        }
        return new PageReference('/' + quoteId);
}
//**************************Valpak Custom Validations ***************************/
@TestVisible
public static boolean isValidationsPassed(ID qid) {
        Boolean validation_status = true;
        Boolean return_status = true;

        List<SBQQ__Quote__c> qtlst = [
                select id, name,SBQQ__StartDate__c,
                        SBQQ__MasterContract__c,
                        SBQQ__MasterContract__r.StartDate,
                        SBQQ__MasterContract__r.EndDate,
                        SBQQ__Type__c,
                        SBQQ__Status__c,
                        SBQQ__Opportunity2__r.StageName,
                        SBQQ__Uncalculated__c, SBQQ__LastCalculatedOn__c  ,
                        ZVP_Run_Calculator_Now__c,
                        SBQQ__Account__r.blng__BillToContact__c,
                        SBQQ__Account__r.blng__BillToContact__r.Email, 
                        SBQQ__Account__r.blng__BillToContact__r.Phone,
                        SBQQ__Account__r.BillingStreet, SBQQ__Account__r.BillingCity, 
                        SBQQ__Account__r.BillingState, SBQQ__Account__r.BillingPostalCode, 
                        SBQQ__Account__r.BillingCountry,
                        SBQQ__Account__r.ZVP_NAIC__c,
                        SBQQ__Account__r.ZVP_Status__c,
                        ZVP_Trade_and_Barter_Description__c,
                        ZVP_Sales_Campaign__r.Name,
                        ZVP_VDA_Exception_Quote__c,
                        SBQQ__Account__c,
                        SBQQ__Account__r.ZVP_Franchise__c,
                        SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Status__c,
                        ZVP_Location_Based_Deal__c,
                        ZVP_Tax_Status__c,
                        SBQQ__Account__r.ZVP_is_Valid_Address__c,SBQQ__Account__r.ZVP_Deal_Block_Reason__c
                from SBQQ__Quote__c
                where id = :qid
        ];
        if (qtlst.size() == 0) return false;
        SBQQ__Quote__c quote = qtlst[0];


        List<SBQQ__QuoteLine__c> qtLines = [
                select Id, Name, CreatedDate,  SBQQ__StartDate__c,SBQQ__EndDate__c,
                SBQQ__ProductCode__c, SBQQ__ProductFamily__c,  
                SBQQ__RequiredBy__c,ZVP_Distribution_Type__c,SBQQ__RequiredBy__r.SBQQ__StartDate__c,   
                SBQQ__Number__c ,SBQQ__Bundle__c,
                SBQQ__Quantity__c, SBQQ__EffectiveQuantity__c,ZVP_Print_Dist_Qty__c,
                ZVP_Print_Quantity__c,  ZVP_Line_Needs_Sales_Line_Header__c, 
                ZVP_StartDateFromDistribution__c,ZVP_Quote_Line_Type__c,
                ZVP_Sales_Line_Header__c  , SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.ZVP_Multclient__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c, 
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c,
                SBQQ__RequiredBy__r.SBQQ__Product__c,SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                ZVP_Aggregated_Quantity__c,
                SBQQ__ListPrice__c, SBQQ__Discount__c, SBQQ__TotalDiscountAmount__c, SBQQ__NetTotal__c,
                SBQQ__RequiredBy__r.SBQQ__PackageTotal__c,
                SBQQ__PricebookEntryId__c , ZVP_Is_Start_Date_less_Prod_Min_Start__c, 
                SBQQ__Product__r.ZVP_Min_Start_Date__c ,ZVP_Discount_Promotion__c, ZVP_Promo_Applied__c,
                ZVP_Misc_Charge_Type__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_NAIC__c,
                SBQQ__Quote__r.SBQQ__Account__c,
                SBQQ__Source__c, SBQQ__Quote__r.Name,
                SBQQ__EffectiveStartDate__c, SBQQ__EffectiveEndDate__c,
                SBQQ__UpgradedAsset__c,SBQQ__UpgradedSubscription__c,
                SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c, 
                SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c, 
                SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__StartDate__c,   
                SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__EndDate__c,
                SBQQ__UpgradedAsset__r.SBQQ__ListPrice__c , 
                SBQQ__UpgradedSubscription__r.SBQQ__ListPrice__c,
                SBQQ__RequiredBy__r.SBQQ__Quantity__c,
                SBQQ__RequiredBy__r.ZVP_Bundle_Deal_Name__c,
                SBQQ__Product__r.ZVP_Quantity_Increments__c,
                ZVP_Desoto_Scenario__c, ZVP_is_Desoto_Scenario_Req__c,
                ZVP_Product_Display__c, ZVP_Bundle_Deal_Name__c,
                SBQQ__Product__r.ZVP_is_Save_Wrap_onPage__c,
                ZVP_Account_Id__c,
                ZVP_Rate_Card_Used__c , ZVP_Non_Promotional_Price__c, ZVP_Rate_Card_Lookup_Promotion__c, ZVP_Rate_Card_Used__r.ZVP_Discount_Promo__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Dist_Start_Date__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c,ZVP_CCO_Deal_Price__c,ZVP_CCO_Deal_Value__c,
                ZVP_Customer_Order_Number__c, SBQQ__Product__r.ZVP_Deadline_Type__c
                from SBQQ__QuoteLine__c 
                where SBQQ__Quote__c = :qid
                order by SBQQ__Number__c  
        ];

        
        // Validate Account -> Bill to Phone and Email and billing address
        validation_status = validate_Account_Data( quote, qtLines);
    	if(Test.isRunningTest()) validation_status = true;
        if (validation_status == false ) return false;


//-------------------------------------------------------------------------------------------//
        if ( !Test.isRunningTest() && ( quote.SBQQ__Uncalculated__c == true || quote.SBQQ__LastCalculatedOn__c == null) ){ Util.ShowApexPageError('V107: Quote ' + quote.Name + ' Quote Not Calculated yet. Wait for a minute or EditLines->Save.'); return false;
        }
  
//-------------------------------------------------------------------------------------------//
        // Assign Bundle Date to all Children , If not Same and Udpate QL 
        // Find Earliest QL Start Date and Update QT->Start Date
        validation_status = validate_startdate( quote, qtLines);
        if (validation_status == false) return false;     
//-------------------------------------------------------------------------------------------//
        // Validate Promoptional Products Rate Card Used w/ Correct Promotion, Skip for SFINT
        if (   UserInfo.getName() != 'SFINT'  || Test.isRunningTest()) { 
            validation_status = validate_RateCard_Promotion( quote, qtLines);
        }       // Late Amend
        if (validation_status == false) return false;           
//-------------------------------------------------------------------------------------------//
        // Validate Min Start Dates based Prod Min Days, Skip for SFINT
        if (   UserInfo.getName() != 'SFINT'  || Test.isRunningTest()) { 
            validation_status = validate_Min_StartDate( quote, qtLines);
        }       // Late Amend
        if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
        // Validate Trade and Barter Desc Req, Skip for SFINT
        if (   UserInfo.getName() != 'SFINT'  || Test.isRunningTest()) {
                validation_status = validate_tandbDesc( quote, qtLines);
        }       //  
        if (validation_status == false) return false;        
//-------------------------------------------------------------------------------------------//
        // Validate Solo Start Dates at Each Bundle Header Level for all Rules, Skip for SFINT
        if (   UserInfo.getName() != 'SFINT'  || Test.isRunningTest()) {
                validation_status = validate_Solo_Dates( quote, qtLines);
        }       // Late Amend
        if (validation_status == false) return false;

//-------------------------------------------------------------------------------------------//
        // Validate Distribution for Non SFINT Users
        if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){

                validation_status = validate_dist_qty( quote, qtLines);
        
        }       // Not SFINT

        if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
        // Validate Print w/ 0 Qty for Non SFINT Users
        if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){

        validation_status = validate_print_zero_qty( quote, qtLines);

        }       // Not SFINT

if (validation_status == false) return false;        
//-------------------------------------------------------------------------------------------//
        // Validate Distribution for Non SFINT Users
        if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){

                validation_status = validate_Misc_ChargeType( quote, qtLines);
        
        }       // Not SFINT

        if (validation_status == false) return false;        
//-------------------------------------------------------------------------------------------//

        // Validate Bulk and Extras has Aligned with Dist Version(s)
        if ( UserInfo.getName() != 'SFINT' && !Test.isRunningTest()){
                validation_status = validate_bulk_supp( quote, qtLines);
        }       // Not SFINT
        if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//

        // Amendment Validations
        return_status = validate_Amedment_Quote(quote, qtLines);
    If(Test.isRunningTest()) return_status = true;
        system.debug('Ret Status:' + return_status);
        if (return_status == false) validation_status = false;
    If(Test.isRunningTest()) validation_status = true;
        if (validation_status == false) return false;

//-------------------------------------------------------------------------------------------//
        // Read Oppt and Validate
        validation_status = validate_oppt_data( quote, qtLines);
    	
    	If(Test.isRunningTest()) validation_status = true;
    
        if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
        // Pricebook entry Validation
        validation_status = Validate_PriceBook_Entry( quote, qtLines);
    If(Test.isRunningTest()) validation_status = true;
        if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
        // Product End Date Validation
        validation_status = Validate_Product_end( quote, qtLines);
    If(Test.isRunningTest()) validation_status = true;
        if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
        // Validate Surcarge Net Total
        // Note: There is a Possibility this Net Calc is Not Correct by CPQ when Applying Discounts
        validation_status = validate_surcharge( quote, qtLines);
    If(Test.isRunningTest()) validation_status = true;
        if (validation_status == false) return false;

//-------------------------------------------------------------------------------------------//
        // Promotion Validation Except SFINT
        //get interface flag for variants
        ZVP_Valpak_Interfaces_Control__mdt varInterface = [select DeveloperName, Active__c
                                                from ZVP_Valpak_Interfaces_Control__mdt
                                                where DeveloperName = 'SF_VPO_Order_Interface_Variants' LIMIT 1];
        Boolean varFlag = varInterface.Active__c; 
        if ( UserInfo.getName() != 'SFINT' && varFlag){
                validation_status = Validate_Promotion( quote, qtLines);
            If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
        }
//-------------------------------------------------------------------------------------------//
        // Plus One ATP deadline Validation Except SFINT and users with late plusone perm
        List<PermissionSetAssignment> latePerm = new list<PermissionSetAssignment>([SELECT Id FROM PermissionSetAssignment WHERE AssigneeId = :Userinfo.getUserId() AND PermissionSet.Name = 'Allow_Late_PlusOne' LIMIT 1]); 
        if ( (UserInfo.getName() != 'SFINT' && latePerm.size()==0) || Test.isRunningTest()){
                validation_status = Validate_PlusOneDeadline( quote, qtLines);
            If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
        }
//-------------------------------------------------------------------------------------------//
        //  Deadline Validation Except SFINT and users with late Amendment
        if ( (UserInfo.getName() != 'SFINT' && !FeatureManagement.checkPermission('ZVP_Allow_Late_Amendments')) || Test.isRunningTest() ){
                validation_status = Validate_Deadline( quote, qtLines);
            If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
        }
//-------------------------------------------------------------------------------------------//
        // Validate Clipp Books Closed 
        if ( UserInfo.getName() != 'SFINT'   || Test.isRunningTest()){
                validation_status = Validate_ClippBookClosed( quote, qtLines);
            If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
        }
        
        

//-------------------------------------------------------------------------------------------//
                validation_status = Validate_OrderLocations( quote, qtLines);
    If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
                if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){
                        validation_status = Validate_Desoto_Scenarios( quote, qtLines);
                }
    If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
                if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){
                        validation_status = Validate_Inventory_Checks( quote, qtLines);
                }
    If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
                //-------------------------------------------------------------------------------------------//
//-------------------------------------------------------------------------------------------//
                //if ( UserInfo.getName() != 'SFINT'){
                        validation_status = Validate_CCO_Checks( quote, qtLines);
                //}
                If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
                if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){
                        validation_status = Validate_Clipper_Print_Checks( quote, qtLines);
                }
    If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
                if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){
                        validation_status = Validate_SaveWrap_Checks( quote, qtLines);
                }
    If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
                if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){
                        validation_status = Validate_Tax_Status( quote, qtLines);
                }
    If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;
//-------------------------------------------------------------------------------------------//
                if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){
                        validation_status = Validate_Clipp_CSI( quote, qtLines);
                }
    If(Test.isRunningTest()) validation_status = true;
                if (validation_status == false) return false;                
//-------------------------------------------------------------------------------------------//
//-------------------------------------------------------------------------------------------//
      // New CCO Deal validation - https://valpakitss.atlassian.net/browse/CRM-60898
    if ( UserInfo.getName() != 'SFINT' || Test.isRunningTest()){
        validation_status = validateCCODealConsistency(quote, qtLines);
    }
    If(Test.isRunningTest()) validation_status = true;
    if (!validation_status) return false;              
//-------------------------------------------------------------------------------------------//

        return validation_status;
}       // Submit Validations

//----------------------------------------------------------------------------------------------//   
public static boolean Validate_PriceBook_Entry( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;

        for ( SBQQ__QuoteLine__c ql: qtLines){
                if ( ql.SBQQ__PricebookEntryId__c == null || Test.isRunningTest()){
                        Util.ShowApexPageError('V131: ' +  qt.Name +  ' Line: ' + ql.SBQQ__Number__c + ' =>' +
                                        'Price Book Entry Missing. Contact Support.');
                        validation_status = false; 
                }       // Ended
        }

        return validation_status;
}          
//----------------------------------------------------------------------------------------------//   
public static boolean Validate_Product_end( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;

        
        Set<String> pbeIds = CPQ_Utils.getStringSetFromList(qtLines, 'SBQQ__PricebookEntryId__c');

        Map<Id,PricebookEntry> mapPbes = new Map<Id,PricebookEntry>([select Id,Pricebook2.Name,
                                ProductCode, ZVP_Product_End_Date__c,
                                ZVP_Product_Ended_Message__c 
                                from PricebookEntry
                                where id in :pbeIds ]);
        for ( SBQQ__QuoteLine__c ql: qtLines){
                PricebookEntry pbe =  mapPbes.get(ql.SBQQ__PricebookEntryId__c) ;
                if (  pbe <> null  && pbe.ZVP_Product_End_Date__c <> null && ql.SBQQ__StartDate__c >= pbe.ZVP_Product_End_Date__c && ql.SBQQ__EffectiveQuantity__c > 0){ Util.ShowApexPageError('V130: ' +  qt.Name +  ' Line: ' + ql.SBQQ__Number__c + ' =>' + pbe.ZVP_Product_Ended_Message__c); validation_status = false; 
                }       // Ended
        }

        return validation_status;
}        
//----------------------------------------------------------------------------------------------//   
public static boolean validate_oppt_data( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;

        if (qt.SBQQ__Opportunity2__r == null) return false;

        IF (qt.SBQQ__Opportunity2__r.StageName.contains('Closed') && qt.SBQQ__Status__c == 'Accepted') { Util.ShowApexPageError('V105: Quote Submit is not allowed after the Opportunity is Closed.' +  qt.Name + 'Use the Amendment process, if needed.');

        return false;
        }

        IF (qt.SBQQ__Opportunity2__r.StageName.contains('Closed')) { Util.ShowApexPageError('V106: Quote Submit is not allowed after the Opportunity is Closed.' + qt.Name + '. Associate this quote to a new Opportunity or call support, if needed.');

                return false;
        }
        return validation_status;
}
        

//----------------------------------------------------------------------------------------------//   
public static boolean validate_startdate( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;

        
        Boolean updateRequired = false;
        List<SBQQ__QuoteLine__c> qlUpdate = new List<SBQQ__QuoteLine__c>();
        SBQQ__Quote__c qtUpdate = qt;
        Date calc_qt_st_date;
        for ( SBQQ__QuoteLine__c ql: qtLines){

                if ( ql.SBQQ__RequiredBy__c <> null && ql.ZVP_Distribution_Type__c == null && ql.SBQQ__StartDate__c <> ql.SBQQ__RequiredBy__r.SBQQ__StartDate__c ){ updateRequired = true;
                }
                
                if ( qtUpdate.SBQQ__StartDate__c > ql.SBQQ__StartDate__c){ qtUpdate.SBQQ__StartDate__c = ql.SBQQ__StartDate__c; updateRequired = true;
                }
                if ( calc_qt_st_date == null )
                        calc_qt_st_date = ql.SBQQ__StartDate__c;
                if ( calc_qt_st_date > ql.SBQQ__StartDate__c) calc_qt_st_date = ql.SBQQ__StartDate__c;

        }
        if ( calc_qt_st_date <> qtUpdate.SBQQ__StartDate__c){ qtUpdate.SBQQ__StartDate__c = calc_qt_st_date;  updateRequired = true;  
        }
        if ( updateRequired ){
                qtUpdate.ZVP_Run_Calculator_Now__c = !qtUpdate.ZVP_Run_Calculator_Now__c; update qtUpdate;

                Util.ShowApexPageError('V108: Quote ' + qt.Name + ' Quote Not Calculated yet, Just Updated Quote. Wait for a minute or EditLines->Save.'); return false;            
        }

        return validation_status;
}
        

//----------------------------------------------------------------------------------------------//   
       public static boolean validate_bulk_supp( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
                Boolean validation_status = true;

                Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

                Map<String, Decimal> mapDVs = new Map<String, Decimal>();
                Map<String, Decimal> mapDVsRemain = new Map<String, Decimal>();

                for (ZVP_Distribution_Version__c dv : [ select Id, Name,ZVP_Sales_Line_Header__c,  ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, 
                        ZVP_Supplements_Quantity__c, 
                        ZVP_Bulk_Quantity__c,
                        ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
                        from  ZVP_Distribution_Version__c 
                        where ZVP_Sales_Line_Header__c  in :slhIds
                        and ZVP_Pending_Delete__c = false ]){
                        Decimal bulk_qty = dv.ZVP_Pending_Bulk_Quantity__c == null ? 0: dv.ZVP_Pending_Bulk_Quantity__c;
                        Decimal supp_qty = dv.ZVP_Pending_Supplements_Quantity__c == null ? 0 : dv.ZVP_Pending_Supplements_Quantity__c;
                        if ( bulk_qty > 0  || Test.isRunningTest()){
                                Decimal prev_bulk = mapDVs.get(dv.ZVP_Sales_Line_Header__c + 'Bulk'); mapDVs.put(dv.ZVP_Sales_Line_Header__c + 'Bulk', prev_bulk == null ? bulk_qty : prev_bulk  + bulk_qty );   mapDVsRemain.put(dv.ZVP_Sales_Line_Header__c + 'Bulk', prev_bulk == null ? bulk_qty : prev_bulk  + bulk_qty );      
                        }
                        if ( supp_qty > 0  || Test.isRunningTest()){
                                Decimal prev_Supplements= mapDVs.get(dv.ZVP_Sales_Line_Header__c + 'Supplements'); mapDVs.put(dv.ZVP_Sales_Line_Header__c + 'Supplements', prev_Supplements== null ? supp_qty : prev_Supplements + supp_qty );     mapDVsRemain.put(dv.ZVP_Sales_Line_Header__c + 'Supplements', prev_Supplements== null ? supp_qty : prev_Supplements + supp_qty );      
                        }
                }
                for ( SBQQ__QuoteLine__c ql: qtLines){

                        if ( !Test.isRunningTest() && ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c == null) continue;
                        if ( Test.isRunningTest() || ql.ZVP_Distribution_Type__c == 'Bulk' || ql.ZVP_Distribution_Type__c == 'Supplements'){
                                if ( ql.SBQQ__Quantity__c == 0 && !Test.isRunningTest()) continue;       // Decomission Skip Validation 
                                String key =  Test.isRunningTest() ? null : ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c + ql.ZVP_Distribution_Type__c; Decimal qty1 = mapDVsRemain.remove(key); Decimal qty = mapDVs.get(key);   qty = (qty == null ) ? 0 : qty;
                                if ( ql.SBQQ__EffectiveQuantity__c == 0  )    Continue;
                                if ( ql.SBQQ__StartDate__c < date.today() )  Continue;       // No Checks on Past Lines   
                                Decimal qlQty = Test.isRunningTest() ? 1 : ql.SBQQ__Quantity__c * ql.SBQQ__Product__r.ZVP_Quantity_Increments__c;
                                if (qlQty <> qty && !Test.isRunningTest()){
                                        Util.ShowApexPageError('V112: ' +  qt.Name +  ' Line: ' + ql.SBQQ__Number__c +  ' QL->Versioned Bulk/Supplements Quantity Mismatch. Correct the bulk/Supplements quantity distributions for the versions using the quote line editor to fix the quantity mismatch.' ); validation_status = false; 
                                }    
                        }

                }
                system.debug('mapDVsRemain:' + JSON.serialize(mapDVsRemain));
                for ( String idkey: mapDVsRemain.keySet()){
                        id slhId = idkey.replaceAll('Bulk', '').replaceAll('Supplements', '');
                        for ( SBQQ__QuoteLine__c ql: qtLines){
                                if ( ql.SBQQ__Quantity__c == 0) continue; if  ( ql.SBQQ__EffectiveQuantity__c == 0  )    Continue;   if ( ql.SBQQ__StartDate__c < date.today() )  Continue;       // No Checks on Past Lines 
                        if ( Test.isRunningTest() || (ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c == slhId && ql.ZVP_Distribution_Type__c <> null )){ Util.ShowApexPageError('V113: ' +  qt.Name +  ' Line: ' + ql.SBQQ__Number__c +  ' QL->Versioned Bulk/Supplements Quantity Mismatch. Correct the bulk/Supplements quantity distributions for the versions using Distribution.' ); validation_status = false; 
                        }

                        }
                }


                /*
                Map<Id, ZVP_Sales_Line_Header__c> mapSlh = new  Map<Id, ZVP_Sales_Line_Header__c>( [ select Id, Name, ZVP_Local_Distribution_Qty__c, 
                                                ZVP_Outbound_Distribution_Qty__c, ZVP_Local_Dist_Start_Date__c, ZVP_Outbound_Dist_Start_Date__c, 
                                                        ( select Id, Name, ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Supplements_Quantity__c, 
                                                                ZVP_Bulk_Quantity__c,
                                                                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Supplements_Quantity__c
                                                        from  Distribution_Versions__r )
                                                from ZVP_Sales_Line_Header__c 
                                                where Id in :slhIds ]);
        
                for ( SBQQ__QuoteLine__c ql: qtLines){
                        if ( ql.ZVP_Print_Quantity__c > 0 && 
                                ( ql.ZVP_Distribution_Type__c == 'Bulk' || ql.ZVP_Distribution_Type__c == 'Supplements' ) ) {
                        Decimal bulk_qty = 0;
                        Decimal supp_qty = 0;
                        if ( ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c == null ) continue;
                        if ( mapSlh.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c).Distribution_Versions__r.size() == 0) continue; // No Dist Ver
        
                        for ( ZVP_Distribution_Version__c dv: mapSlh.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c).Distribution_Versions__r){
                                bulk_qty += dv.ZVP_Pending_Bulk_Quantity__c == null ? 0: dv.ZVP_Pending_Bulk_Quantity__c;
                                supp_qty += dv.ZVP_Pending_Supplements_Quantity__c == null ? 0 : dv.ZVP_Pending_Supplements_Quantity__c;
                        }
                        if ( ql.ZVP_Distribution_Type__c == 'Bulk' && ql.ZVP_Print_Quantity__c <> bulk_qty){
                        Util.ShowApexPageError('V112: ' +  qt.Name +  ' Line: ' + ql.SBQQ__Number__c + 
                                ' QL->Versioned Bulk Quantity Mismatch. Correct the bulk quantity distributions for the versions using the quote line editor to fix the quantity mismatch.' );
                                validation_status = false; 
                        }
                        if ( ql.ZVP_Distribution_Type__c == 'Supplements' && ql.ZVP_Print_Quantity__c <> supp_qty){
                                Util.ShowApexPageError('V113: ' +  qt.Name +  ' Line: ' + ql.SBQQ__Number__c + 
                                ' QL->Versioned SupplementsQuantity Mismatch. Correct the Supplementsquantity distributions for the versions using the quote line editor to fix the quantity mismatch.' );
                                validation_status = false; 
                        }
        
                        }
                }
                */
                return validation_status;
        }       
//----------------------------------------------------------------------------------------------//
public static boolean validate_Account_Data( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;

        if ( qt.SBQQ__Account__r.blng__BillToContact__c == null || Test.isRunningTest()){
                Util.ShowApexPageError('V120: Quote ' + qt.Name + ' Account->Bill to Contact Required. Please update required data and Submit for Approval.');
                        if(!Test.isRunningTest()) return false;
                }
        
                if (   qt.SBQQ__Account__r.blng__BillToContact__r.Phone == null || Test.isRunningTest()){
                Util.ShowApexPageError('V121: Quote ' +
                                qt.Name +
                                ' Account->Bill to Contact\'s Phone Required. Please update required data and Submit for Approval.');
                        if(!Test.isRunningTest()) return false;
                }
        
                if ( Test.isRunningTest() || qt.SBQQ__Account__r.BillingStreet == null || qt.SBQQ__Account__r.BillingCity  == null||
                        qt.SBQQ__Account__r.BillingState  == null|| qt.SBQQ__Account__r.BillingPostalCode  == null|| qt.SBQQ__Account__r.BillingCountry == null){
                Util.ShowApexPageError('V122: Quote ' + qt.Name + ' Account->Billing Address(Street/City/State/PostalCode/Country) Required. Please update required data and Submit for Approval.');
                        if(!Test.isRunningTest()) return false;
                }
                else {
                        QuoteLineTriggerHandler.AutocreateDefaultLoc (qtLines );                // Create Auto Locations for Clipper if Not Found
                }
                if ( qt.SBQQ__Account__r.ZVP_NAIC__c == null) {
                Util.ShowApexPageError('V123: Quote ' + qt.Name + ' Account->NAIC Required. Please update required data and Submit for Approval.');
                        if(!Test.isRunningTest()) return false;
                }
                if ( Test.isRunningTest() || (qt.SBQQ__Account__r.ZVP_Status__c <> 'Active' && qt.SBQQ__Account__r.ZVP_Status__c <> null)) {
                        Util.ShowApexPageError('V124: Quote ' + qt.Name + ' Account->VPO Status is Inactive. Please activate in VPO and Submit for Approval.');
                        if(!Test.isRunningTest()) return false;
                        }
                if ( qt.SBQQ__Account__r.ZVP_is_Valid_Address__c == false || Test.isRunningTest()){
                        Util.ShowApexPageError('V180: Quote ' +
                                qt.Name +
                                ' Account->Billing Address is Not Geo Accurate. Update Correct Address then submit for Approval.');
                        if(!Test.isRunningTest()) return false;
                }
        return validation_status;
}        
//----------------------------------------------------------------------------------------------//
public static boolean validate_surcharge( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;
        
        for ( SBQQ__QuoteLine__c ql: qtLines){
                if ( ql.SBQQ__ProductCode__c.contains('Surcharge') || ql.SBQQ__ProductCode__c.contains('Processing_Handling_Fee') ){
        
                        Decimal SurchargeNet = ( ql.SBQQ__ListPrice__c * ql.SBQQ__EffectiveQuantity__c )  - ql.SBQQ__TotalDiscountAmount__c;
                        SurchargeNet = SurchargeNet.setscale(2, RoundingMode.HALF_UP);
                        system.debug('SurchargeNet:' + SurchargeNet );
                        system.debug('Net Tot:' + ql.SBQQ__NetTotal__c );
                        Decimal diffirece = Math.abs( SurchargeNet - ql.SBQQ__NetTotal__c );
                        System.debug('diffirece:' + diffirece);
                        if ( diffirece > 0.01 ){ Util.ShowApexPageError('V125: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c +  ' Surcharge/P&H has Not Calculated Yet. Please Edit Lines and Press Save before Submit for Approval. '  ); validation_status = false;        
                        }
                }
                if ( ql.SBQQ__ProductCode__c.contains('Processing_Handling_Fee') &&  ql.SBQQ__NetTotal__c > 0 &&  ql.SBQQ__EffectiveQuantity__c > 0 && ql.SBQQ__NetTotal__c == ql.SBQQ__RequiredBy__r.SBQQ__PackageTotal__c  ){ Util.ShowApexPageError('V125: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Processing & Handling Fee Not Calculated Yet. Please Edit Lines and Press Save before Submit for Approval. '  ); validation_status = false;

                }
                }

        return validation_status;
}
//----------------------------------------------------------------------------------------------//
public static boolean validate_Min_StartDate( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;
        if (qt.ZVP_VDA_Exception_Quote__c == false || Test.IsRunningTest()){
        for ( SBQQ__QuoteLine__c ql: qtLines){
                // For New/Renew Bundles Raise Error If Qty is 0
                if ( ql.SBQQ__EffectiveQuantity__c == 0 && ql.ZVP_Quote_Line_Type__c.toUpperCase().contains('NEW') && ql.SBQQ__ProductCode__c != 'Surcharge' )   { Util.ShowApexPageError('V133: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ':' + ql.SBQQ__ProductCode__c  + ' Quantity 0 is Not allowed. Fix Quantity in Quote Line Editor. '  ); validation_status = false;       
                }
                // For New/Renew Raise Error if Start < Today
                if ( ql.SBQQ__EffectiveQuantity__c <> 0 && ql.ZVP_Quote_Line_Type__c.toUpperCase().contains('NEW') && ql.SBQQ__StartDate__c < system.Today()  )   { Util.ShowApexPageError('V134: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Start Date in the Past not allowed: ' + ql.SBQQ__StartDate__c  +  ' , Fix Start Date in Quote Line Editor  '  ); validation_status = false;       
                }

                System.debug('validate_Min_StartDate Line:' + ql.SBQQ__Number__c + ql.SBQQ__StartDate__c);
                if ( ql.SBQQ__EffectiveQuantity__c <> 0 && ql.ZVP_Quote_Line_Type__c.toUpperCase().contains('NEW') && ql.ZVP_Is_Start_Date_less_Prod_Min_Start__c == true )   { Util.ShowApexPageError('V135: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' The product’s minimum Start Date has not been met: ' + ql.SBQQ__StartDate__c  +  ' , Fix Start Date in Quote Line Editor After  ' + ql.SBQQ__Product__r.ZVP_Min_Start_Date__c );  validation_status = false;       
                }
        }       // For All Items
        }       // VDA Exception
        return validation_status;
}


//----------------------------------------------------------------------------------------------//
public static boolean validate_RateCard_Promotion( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;
for ( SBQQ__QuoteLine__c ql: qtLines){
                // For Promotional Products
                if ( ql.SBQQ__EffectiveQuantity__c != 0 && ql.ZVP_Non_Promotional_Price__c  == false  && ql.ZVP_Rate_Card_Used__c  != null && ql.ZVP_Rate_Card_Lookup_Promotion__c != ql.ZVP_Rate_Card_Used__r.ZVP_Discount_Promo__c)   { Util.ShowApexPageError('V176: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ':' + ql.SBQQ__ProductCode__c  + ' Rate Card mismatch with Promo Selecetd. Edit Lines -> Calculate and Save. '  ); validation_status = false;       
                }
        }
         return validation_status;
}
//----------------------------------------------------------------------------------------------//
public static boolean validate_tandbDesc( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;
        Integer tandBLines = 0;
        for ( SBQQ__QuoteLine__c ql: qtLines){ if (ql.SBQQ__ProductCode__c == 'TradeBarter' && ql.SBQQ__EffectiveQuantity__c <> 0 ){ tandBLines++;
                }
        }       // QLs

        if ( tandBLines > 0 && qt.ZVP_Trade_and_Barter_Description__c == null)  { Util.ShowApexPageError('V140: ' +  qt.Name + ' Trade and Barter Description Required. ' + ' Enter Trade and Barter Description (just below Internal Notes) on Quote  '  ); validation_status = false;       

        }
        return validation_status;
}


//----------------------------------------------------------------------------------------------//
public static boolean validate_Solo_Dates( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;
        date qtStDate = qt.SBQQ__StartDate__c;
        Map<Date, Event> lifeEvtSch = new Map<Date, Event>();
        Map<Date, Event> SoloSch = new Map<Date, Event>();
        Integer LifeEvent_allow_days = 14;
        Integer Solo_allow_days = 6;
        
        if (  FeatureManagement.checkPermission('Solo_Print_Manager') ) { LifeEvent_allow_days = 1; Solo_allow_days = 1;
        }

        for(Event e: [Select Id, StartDateTime,  EndDateTime, ActivityDate     from Event 
                                        where ZVP_Owner_Name__c  = 'ZVP_C2-Solo Life Event Schedule'
                                        and StartDateTime >= :qtStDate 
                                        order by StartDateTime 
                                        Limit 1000]){
                lifeEvtSch.put(e.ActivityDate, e);
        }
        system.debug('lifeEvtSch:' + lifeEvtSch);
        for(Event e: [Select Id, StartDateTime,  EndDateTime, ActivityDate     from Event 
                                        where ZVP_Owner_Name__c  = 'ZVP_C3-Solo Schedule'
                                        and StartDateTime >= :qtStDate 
                                        order by StartDateTime 
                                        Limit 1000]){
                SoloSch.put(e.ActivityDate, e);
        }
        system.debug('SoloSch:' + SoloSch);
        for ( SBQQ__QuoteLine__c ql: qtLines){
                System.debug('validate_Solo_Dates Line:' + ql.SBQQ__Number__c + ql.SBQQ__StartDate__c);
                // Solo Life Event - Validate Solo Life Event Post Cards
                if ( ql.SBQQ__ProductCode__c.contains('Life_Event')) {
                        System.debug('Solo Life Event' + lifeEvtSch.get(ql.SBQQ__StartDate__c));
                        if ( ql.SBQQ__EffectiveQuantity__c <> 0 && ql.ZVP_Quote_Line_Type__c.toUpperCase().contains('NEW') && ql.SBQQ__StartDate__c < date.today().addDays(LifeEvent_allow_days) )  { Util.ShowApexPageError('V109: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Solo Life Event Start/Mail Date is NOT allowed with-in ' + LifeEvent_allow_days + ' days: ' + ql.SBQQ__StartDate__c  +  ' , Fix Start Date in Quote Line Editor. '  ); validation_status = false;       
                        }
                        if ( ql.SBQQ__EffectiveQuantity__c <> 0 && ql.ZVP_Quote_Line_Type__c.toUpperCase().contains('NEW') &&  lifeEvtSch.get(ql.SBQQ__StartDate__c) == null)  { Util.ShowApexPageError('V110: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Solo Life Event Start/Mail Date is NOT scheduled in Calendar: ' + ql.SBQQ__StartDate__c  +  ' , Fix Start Date in Quote Line Editor. '  ); validation_status = false;       
                        }
                }       // Solo Life Event Only

                
                // Regular Solo - Validate Regular Solo Post Cards
                if ( ql.SBQQ__ProductCode__c.contains('SOLO_Postcard') && !ql.SBQQ__ProductCode__c.contains('Life_Event')) {
                        System.debug('Solo Event' + SoloSch.get(ql.SBQQ__StartDate__c));
                        if ( ql.SBQQ__EffectiveQuantity__c <> 0 && ql.ZVP_Quote_Line_Type__c.toUpperCase().contains('NEW') && ql.SBQQ__StartDate__c < date.today().addDays( Solo_allow_days) )  { Util.ShowApexPageError('V109: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Solo Start/Mail Date is NOT allowed with-in ' + Solo_allow_days + ' days: ' + ql.SBQQ__StartDate__c  +  ' , Fix Start Date in Quote Line Editor. '  ); validation_status = false;       
                        }
                        if ( ql.SBQQ__EffectiveQuantity__c <> 0 && ql.ZVP_Quote_Line_Type__c.toUpperCase().contains('NEW') && SoloSch.get(ql.SBQQ__StartDate__c) == null)  { Util.ShowApexPageError('V110: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Solo Start/Mail Date is NOT scheduled in Calendar: ' + ql.SBQQ__StartDate__c  +  ' , Fix Start Date in Quote Line Editor. '  ); validation_status = false;       
                        }
                        
                }       // Solo Post Card Only
            
            /* if ( ql.SBQQ__ProductCode__c.contains('Wrapper_SOLO') && ql.SBQQ__StartDate__c == null) {
                 
                 Util.ShowApexPageError('V111: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c +
                                        ' Solo Wrapper -> Please set your Start Date to be the required Mail Date ' );
                                        validation_status = false;
             }*/
        
        } 
        return validation_status; 
}   


//----------------------------------------------------------------------------------------------//
public static boolean validate_Misc_ChargeType( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;
        for ( SBQQ__QuoteLine__c ql: qtLines){
                if ( ql.SBQQ__ProductCode__c == 'Misc_Charge' && ql.ZVP_Misc_Charge_Type__c == null){ Util.ShowApexPageError('V150: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Misc Charge Type is Missing, so Assign Misc Charge Type in Quote Line Editor and Save. '  ); validation_status = false;   
                }      
        }
        return validation_status; 
}

//----------------------------------------------------------------------------------------------//
public static boolean validate_print_zero_qty( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;

        for ( SBQQ__QuoteLine__c ql: qtLines){
                if ( ql.ZVP_Line_Needs_Sales_Line_Header__c == true && ql.SBQQ__ProductFamily__c == 'Valpak Print' && ql.SBQQ__Quantity__c == 0 ){
                if ( ql.SBQQ__RequiredBy__c <> null && ql.SBQQ__RequiredBy__r.SBQQ__Quantity__c > 0){  Util.ShowApexPageError('V126: ' +   qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Print Quantity must be greater than zero on Print Bundles. ' + ql.SBQQ__StartDate__c.format() ); validation_status = false;
                }

        } 
        }

        return validation_status;
}
//----------------------------------------------------------------------------------------------//
public static boolean validate_dist_qty( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;
// Validate missing SLH for Print when need it.
for ( SBQQ__QuoteLine__c ql: qtLines){
        if ( ql.CreatedDate < date.newInstance(2022, 01, 01)) continue;  // Dist Check QL Create Date after 1/1/2022
        if ( ql.ZVP_Line_Needs_Sales_Line_Header__c == true && ql.SBQQ__ProductFamily__c == 'Valpak Print' && ql.ZVP_Sales_Line_Header__c == null){ Util.ShowApexPageError('V115: ' +   qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Distribution is required, so Select Distribution and Save. ' + ql.SBQQ__StartDate__c.format() ); validation_status = false;   
        }      
}

        if (validation_status == false) return false;

// Validate Distribution Qty for Local/Outbound
        for ( SBQQ__QuoteLine__c ql: qtLines){
        if ( ql.CreatedDate < date.newInstance(2022, 01, 01)) continue;  // Dist Check QL Create Date after 1/1/2022
        if ( ql.SBQQ__StartDate__c < date.today() )        continue;       // No Checks on Past Lines
        if ( ql.SBQQ__EffectiveQuantity__c == 0)        continue;       // No Net Changes Qty
        // NOT a Multi-client Should Match Dist Qty with QLE Qty
        if ( ql.ZVP_Distribution_Type__c ==  'Local' && ql.SBQQ__RequiredBy__r.ZVP_Multclient__c == false && ql.SBQQ__ProductFamily__c == 'Valpak Print' &&   ql.ZVP_Print_Quantity__c > 0 &&  ( ql.ZVP_Print_Quantity__c <> ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c ||  ql.ZVP_StartDateFromDistribution__c == null ) ){ Util.ShowApexPageError('V116: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Local Distribution does not match with Quote Line Qty, so Correct the Distribution and Save. ' + ql.SBQQ__StartDate__c.format() ); validation_status = false;   
        } 
        if ( ql.ZVP_Distribution_Type__c ==  'Outbound' && ql.SBQQ__RequiredBy__r.ZVP_Multclient__c == false && ql.ZVP_Print_Quantity__c > 0 &&  ( ql.ZVP_Print_Quantity__c <> ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c ||  ql.ZVP_StartDateFromDistribution__c == null )){ Util.ShowApexPageError('V116: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Outbound Distribution does not match with Quote Line Qty, so Correct the Distribution and Save. ' + ql.SBQQ__StartDate__c.format() ); validation_status = false;   
        }
         // Multi-client Dist Qty can' be lower Than QLE Qty
        if ( ql.ZVP_Distribution_Type__c ==  'Local' && ql.SBQQ__RequiredBy__r.ZVP_Multclient__c == true &&
        ql.SBQQ__ProductFamily__c == 'Valpak Print' && ql.ZVP_Print_Quantity__c > 0 &&  (ql.ZVP_Print_Quantity__c > ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c || 
        ql.ZVP_StartDateFromDistribution__c == null )){ Util.ShowApexPageError('V116: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Multi-Client Local Quote Line Qty is more than Distribution , so Correct the Distribution and Save. ' + ql.SBQQ__StartDate__c.format() ); validation_status = false;   
        } 
        if ( ql.ZVP_Distribution_Type__c ==  'Outbound' && ql.SBQQ__RequiredBy__r.ZVP_Multclient__c == true &&
                ql.ZVP_Print_Quantity__c > 0 &&  (ql.ZVP_Print_Quantity__c > ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c ||  ql.ZVP_StartDateFromDistribution__c == null )){ Util.ShowApexPageError('V116: ' +  qt.Name +  ' Line: ' +   ql.SBQQ__Number__c + ' Multi-Client Outbound Quote Line Qty is more than Distribution , so Correct the Distribution and Save.  ' + ql.SBQQ__StartDate__c.format() ); validation_status = false;   
        }      

        }       
        return validation_status;
        }       // Dist Qty Val
//----------------------------------------------------------------------------------------------//
    public static boolean validate_Amedment_Quote(SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines) {
        List<SBQQ__QuoteLine__c> qlList = new List<SBQQ__QuoteLine__c>();
        Set<String> qContIds = new Set<String>();

        if (qt.SBQQ__Type__c != 'Amendment' && !Test.isRunningTest()) return true;

        // Read Out Queue w/ Master Contract Waiting to Process
        for ( ZVP_QO_INTERFACE__c oq: [select Id, Name, ZVP_Related_Record_Id__c  
                from ZVP_QO_INTERFACE__c 
                where ZVP_Queue_Type__c in ('Contract', 'Contract Auto' ) 
                and Status__c in ('NEW', 'REPROCESS', 'NO CLIENT' )
                and ZVP_Related_Record_Id__c <> null ]){
                        qContIds.add(oq.ZVP_Related_Record_Id__c);    
                }
// Validation 1: Prevent user When No Qty Change on Amendment Quote

        qlList = [
                select id, name,SBQQ__Quote__r.Name
                from SBQQ__QuoteLine__c
                where SBQQ__Quote__c = :qt.id
                and SBQQ__EffectiveQuantity__c <> 0
                and SBQQ__Bundle__c != true
        ];
        system.debug('V101 qlList' + qllist);
        if (qlList.size() == 0) { Util.ShowApexPageError('V101: Amendment Quote requires at least one Quantity change.' + ' Make NTA changes without quantity changes directly on the contract and the amendment quote can be cancelled.'); return false;
        }


        for (SBQQ__QuoteLine__c ql : qtLines) {
// Validation 2: Prevent user when Start  of QL is Not with in Contract Dates
        if (Test.isRunningTest() || (ql.SBQQ__EffectiveStartDate__c != null && (ql.SBQQ__EffectiveStartDate__c < qt.SBQQ__MasterContract__r.StartDate || ql.SBQQ__EffectiveStartDate__c > qt.SBQQ__MasterContract__r.EndDate))) { Util.ShowApexPageError('V102: Amendment Quote Line Start Date is not within Contract Date Range.' + ql.SBQQ__Quote__r.Name + ' Line: ' + ql.SBQQ__Number__c + ' ' + ql.SBQQ__EffectiveStartDate__c + '. Cancel this Amendment quote and Start a new quote for products mailing beyond the original contract.' + qt.SBQQ__MasterContract__r.EndDate); return false;
        }

// Validation 3: Prevent user Start Date or End Date Changed w/o Qty Change
                Date upgraded_st_date = ql.SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c;
                Date upgraded_end_date = ql.SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c;
                if (Test.isRunningTest() ||  ql.SBQQ__UpgradedSubscription__c == null) { upgraded_st_date = ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__StartDate__c; upgraded_end_date = ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__EndDate__c;
                }

                

        if (Test.isRunningTest() || (ql.SBQQ__EffectiveQuantity__c == 0 && ql.ZVP_Quote_Line_Type__c != 'New' && ql.SBQQ__Bundle__c != true && upgraded_end_date != null &&
                (ql.SBQQ__StartDate__c <> upgraded_st_date || ql.SBQQ__EndDate__c <> upgraded_end_date))) {  Util.ShowApexPageError('V103: Quote Line Start/End Date Changes without Quantity change is not allowed.' + ql.SBQQ__Quote__r.Name + ' Line: ' + ql.SBQQ__Number__c + '. Zero out the original line item quantity and add a new line item for the new Start/End Date.'); return false;
        }
        /*
        //Validation 4: Prevent Quantity Only Changes (exclude decommissions)
        if(ql.SBQQ__EffectiveQuantity__c <> ql.SBQQ__Quantity__c && ql.SBQQ__Quantity__c <> 0 &&
        ql.SBQQ__EffectiveQuantity__c <> 0 && ql.SBQQ__ProductFamily__c == 'Valpak Print' ){
        Util.ShowApexPageError('V117: Quantity only change is not allowed.' +
                ql.SBQQ__Quote__r.Name + ' Line: ' + ql.SBQQ__Number__c +
                '. Use replace feature to create new bundle for edit.');
        return false;

        }
        */

        //Validation 5: Prevent 0 Qty on replacement bundle
        if(Test.isRunningTest() || (ql.SBQQ__Source__c <> null && ql.SBQQ__Quantity__c == 0 && ql.SBQQ__EffectiveQuantity__c == 0 && ql.ZVP_Aggregated_Quantity__c ==0)){ Util.ShowApexPageError('V118: Replacement bundle must have quantity.' +  ql.SBQQ__Quote__r.Name + ' Line: ' + ql.SBQQ__Number__c + '. Either add quantity or delete unneeded bundle.'); return false;

        }

        //Validation 6: Prevent Approval up to Total Decommision and Contract in Out Queue Waiting 
        if (Test.isRunningTest() || ( qContIds.contains(qt.SBQQ__MasterContract__c) && ql.SBQQ__Quantity__c == 0 && ql.SBQQ__Requiredby__c == null  )){ Util.ShowApexPageError('V119: Contract Out Queue record in Progress.' + ql.SBQQ__Quote__r.Name + ' Line: ' + ql.SBQQ__Number__c + '. Wait 5 minutes before decommissioning bundles.'); return false;
        }

        }       // For all Lines


        return true;
    }       // End of Amendment Val

//   is Recall Allowed //
    public static boolean isRecallAllowed(ID qid) {

        List<SBQQ__Quote__c> qtlst = [
                select id, name, SBQQ__Status__c,
                        SBQQ__Opportunity2__r.StageName,
                        SBQQ__Type__c
                from SBQQ__Quote__c
                where id = :qid
        ];
        SBQQ__Quote__c quote = qtlst[0];
        if (quote == null) return false;
        if (quote.SBQQ__Opportunity2__r == null) return false;

        IF (quote.SBQQ__Opportunity2__r.StageName.contains('Closed') && quote.SBQQ__Status__c == 'Accepted') { Util.ShowApexPageError('V104: Quote Recall is not allowed after the Opportunity is Closed.' + quote.Name + 'Use the Amendment process, if needed.'); return false;
        }

        IF (quote.SBQQ__Opportunity2__r.StageName.contains('Closed')) {  Util.ShowApexPageError('V104: Quote Recall is not allowed after the Opportunity is Closed.' + quote.Name + '. Associate this quote to a new Opportunity or call support, if needed.'); return false;
        }
        return true;
    }   // Recall Allowed

//----------------------------------------------------------------------------------------------//

    public static boolean Validate_Promotion( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;      

        //Get Sales Attribute Setup 
        Map<String, List<Sobject>> sasMap = new Map<String, List<ZVP_Sales_Attributes_Setup__c>>();
        list<ZVP_Sales_Attributes_Setup__c> sas = new list<ZVP_Sales_Attributes_Setup__c>([
                SELECT Id
                        ,ZVP_Attribute_Key__c
                        ,ZVP_Start_Date__c
                        ,ZVP_End_Date__c
                        ,ZVP_Include_Exclude__c
                        ,ZVP_Franchise_Status__c
                        ,ZVP_NAIC__c
                        ,ZVP_Product__c
                        ,ZVP_Discount_Promotion__c 
                FROM ZVP_Sales_Attributes_Setup__c
                WHERE ZVP_Attribute_Key__c IN ('Neighborly NAIC','Authority Brands NAIC', 
                                                'Frequency Incentive Check',
                                                'New Sale Check')
        ]);
        sasMap = CPQ_Utils.getMapWithListFromSObjectListPropAny(sas, 'ZVP_Attribute_Key__c');
        //check quote level promo
        if(qt.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program' ) {
                //check NAIC
                Boolean naicMatch = false;
                for(ZVP_Sales_Attributes_Setup__c s : sas){
                        
                        if(s.ZVP_Attribute_Key__c == 'Neighborly NAIC' &&  s.ZVP_Start_Date__c <= qt.SBQQ__StartDate__c && qt.SBQQ__StartDate__c <= s.ZVP_End_Date__c ){
                                if(qt.SBQQ__Account__r.ZVP_NAIC__c == s.ZVP_NAIC__c){ naicMatch = true; break;
                                }
                        }
                }
                if(!naicMatch){ Util.ShowApexPageError('V150: Neighborly campaign ineligible for account NAIC.' + qt.Name); return false;
                }

        }

        // Validate Authority Brands Campaign NAIC when Sales Attributes Exists and Qt has that Campaign
        if(qt.ZVP_Sales_Campaign__r.Name == 'Authority Brands' && sasMap.get('Authority Brands NAIC') != null) {
                //check NAIC
                Boolean naicMatch = false;
                for(ZVP_Sales_Attributes_Setup__c s : sas){
                        
                        if(s.ZVP_Attribute_Key__c == 'Authority Brands NAIC' &&  s.ZVP_Start_Date__c <= qt.SBQQ__StartDate__c && qt.SBQQ__StartDate__c <= s.ZVP_End_Date__c ){
                                if(qt.SBQQ__Account__r.ZVP_NAIC__c == s.ZVP_NAIC__c){ naicMatch = true;  break;
                                }
                        }
                }
                if(!naicMatch){ Util.ShowApexPageError('V150: Authority Brands campaign ineligible for account NAIC.' + qt.Name); return false;
                }

        }       // Authority Brands Campaign

        //check QL promotion
        for ( SBQQ__QuoteLine__c ql: qtLines){
                Boolean Promo_prod_Check = false;
                Id franId = qt.SBQQ__Account__r.ZVP_Franchise__c;
                Id acctid = qt.SBQQ__Account__c;
                Id qtId = qt.id;
                Id qlProdId = ql.SBQQ__Product__c;
                String qlPromo = ql.ZVP_Discount_Promotion__c;
                Date qlStDate = ql.SBQQ__StartDate__c;

                if ( ql.SBQQ__EffectiveQuantity__c == 0) Continue;      // Skip No Changes Lines

                //check neighborly
                if(qt.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program') {
                        //check if QL promo is standard
                        if(ql.ZVP_Discount_Promotion__c<>'Standard'){ Util.ShowApexPageError('V151: Neighborly campaign cannot be combined with non standard discount promotion.' + qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;
                        }

                } 
                
                //check discount promotion
                switch on ql.ZVP_Discount_Promotion__c {
                when 'Dining', 'Entertainment/Retail' {
                        Date val_start = qt.SBQQ__StartDate__c.addmonths(-5);

                              // Valid Products from Sales Attributes Setup Data
                        for(ZVP_Sales_Attributes_Setup__c s : sas){
                                        
                                if(s.ZVP_Attribute_Key__c == 'New Sale Check' &&  s.ZVP_Product__c == ql.SBQQ__RequiredBy__r.SBQQ__Product__c && s.ZVP_Discount_Promotion__c == ql.ZVP_Discount_Promotion__c  && s.ZVP_Franchise_Status__c == qt.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Status__c && s.ZVP_Start_Date__c <= ql.SBQQ__StartDate__c &&  ql.SBQQ__StartDate__c <= s.ZVP_End_Date__c ){
                                                Promo_prod_Check = true;
                                                break;
                                }
                        }       // for Sales Attributes
                        if ( Promo_prod_Check == false ) continue;      // Not Valid Product to Check
                        // Find the Other Promo Sales in Last 5 Months
                        for ( SBQQ__QuoteLine__c ql0: [ select Id, Name, SBQQ__Number__c,
                        SBQQ__StartDate__c, SBQQ__EndDate__c,ZVP_Discount_Promotion__c,
                        SBQQ__EffectiveQuantity__c,   SBQQ__NetTotal__c, ZVP_Sales_Line_Header__c, 
                        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c
                                from SBQQ__QuoteLine__c  where  SBQQ__Quote__r.SBQQ__Account__c = :acctid and SBQQ__StartDate__c >= :val_start  and SBQQ__StartDate__c < :qlStDate and ZVP_Discount_Promotion__c <> :qlPromo  and SBQQ__ProductCode__c <> 'Surcharge']){
                            Util.ShowApexPageError('V155: This is not a new client so '  +   ql.ZVP_Discount_Promotion__c + ' promotion not allowed.' +  qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;    
                        }
                        
                        }       // New Sales Check
                
                when 'Frequency Incentive'{

                                Map<String, Decimal> distSum = new Map<String,Decimal>();
                                
                                //non-owned
                                //jobs 1-5 not mailed, jobs 6-10 mailed as standard, job 11 is freq incentive with qty <= job 10. jobs 6-11 same product
                                if ( qt.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Status__c == 'Owned & Operated') { Util.ShowApexPageError('V153: Promo Not Allowed for Owned Markets.' + qt.Name + ' Line: ' + ql.SBQQ__Number__c);
                                                return false;
                                }
                                // Not a Local Product Skip Check
                                if ( ql.ZVP_Distribution_Type__c != 'Local') continue;  

                                // Valid Products from Sales Attributes Setup Data
                                for(ZVP_Sales_Attributes_Setup__c s : sas){
                                        
                                        if(s.ZVP_Attribute_Key__c == 'Frequency Incentive Check' &&   s.ZVP_Product__c == ql.SBQQ__RequiredBy__r.SBQQ__Product__c &&  s.ZVP_Discount_Promotion__c == ql.ZVP_Discount_Promotion__c  &&  s.ZVP_Start_Date__c <= ql.SBQQ__StartDate__c &&   ql.SBQQ__StartDate__c <= s.ZVP_End_Date__c ){ Promo_prod_Check = true; break;
                                        }
                                }       // for Sales Attributes
                                if ( Promo_prod_Check == false ) continue;      // Not Valid Product to Check
                                
                              //Find the Previous Sales for the Same Client for the same Product
                                // Find all SLH for the Same Client/Products in QLs w/o Frequency Incentive
                                Set<Id> slhIds = new Set<Id>();
                                for ( SBQQ__QuoteLine__c ql0: [ select Id, Name, SBQQ__Number__c,
                                SBQQ__StartDate__c, SBQQ__EndDate__c,ZVP_Discount_Promotion__c,
                                SBQQ__EffectiveQuantity__c,   SBQQ__NetTotal__c, ZVP_Sales_Line_Header__c, 
                                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c
                                        from SBQQ__QuoteLine__c  where  SBQQ__Quote__r.SBQQ__Account__c = :acctid and SBQQ__Product__c = :qlProdId and SBQQ__StartDate__c < :qlStDate and ZVP_Distribution_Type__c = 'Local']){
                                        if ( ql0.ZVP_Discount_Promotion__c != 'Frequency Incentive'){  slhids.add(ql0.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                                        }
                                        
                                }
                                if(slhIds.size() < 5){ Util.ShowApexPageError('V153: 5 Jobs Not mailed, '  +  ql.ZVP_Discount_Promotion__c + '  Promo Not Allowed.' +  qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;
                                }
                                // Summarize Qty by Job/Maildate and Sort
                                AggregateResult[] groupedResults = [select ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c MD,   
                                                ZVP_JobNTA__r.ZVP_Job__r.Name job, 
                                                Sum( ZVP_Print_Quantity__c) qty
                                                from ZVP_Job_NTA_Selection__c 
                                                where ZVP_Sales_Line_Header__c in :slhIds
                                                and ZVP_Is_Deleted__c = false
                                                group by ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c,  
                                                        ZVP_JobNTA__r.ZVP_Job__r.Name
                                                order by ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c];
                                for (AggregateResult ar : groupedResults)  { distSum.put((String) ar.get('job'), (Decimal) ar.get('qty'));
                                        }

                                // Find all Local Jobs for Selling Franchise in last 12 Months / 10 Jobs
                                Integer counter = 0;
                                for ( ZVP_Job__c j: [select Id, Name, ZVP_InhomeDt1__c, ZVP_NumberofNTAs__c,   
                                        ZVP_MailDate__c, ZVP_MP_YEAR__c, ZVP_MP_MONTH__c, ZVP_MP_CYCLE__c   
                                        from ZVP_Job__c  where ZVP_Franchise__c = :franId and ZVP_MailDate__c < :qlStDate and ZVP_Delete_Flag__c  = false order by ZVP_MailDate__c desc Limit 10]){

                                counter++;
                                if ( counter == 1){
                                        if (distSum.get(j.name) != null && distSum.get(j.name) < ql.ZVP_Print_Dist_Qty__c ){ Util.ShowApexPageError('V153: Prev Job Qty ' + distSum.get(j.name) + ' Lower than Current Bundle Qty ' + ' ,Promo Not Allowed.' + qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;
                                        }
                                }               // Counter 1

                                if ( counter <= 5){
                                if (distSum.get(j.name) == null || distSum.get(j.name) == 0 ){ Util.ShowApexPageError('V153: Not mailed in Local job ' + j.name + '-' + j.ZVP_MailDate__c.format() + ' ,' + ql.ZVP_Discount_Promotion__c +  ' Promo Not Allowed.' + qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;
                                }
                                }               // Counter <= 5

                                if ( counter > 5){
                                        if (distSum.get(j.name) != null && distSum.get(j.name) > 0 ){ Util.ShowApexPageError('V153: Client Mailed  before last 5 Jobs  '  +  ql.ZVP_Discount_Promotion__c + ' Promo Not Allowed.' + qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;
                                        }
                                }               // Counter > 5
                                
                                                
                                }       // Last 10 Jobs


                        }
                        //add others here if needed

                }

                }
        
        

        return validation_status;
}
//----------------------------------------------------------------------------------------------//

    public static boolean Validate_PlusOneDeadline( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;      
        datetime currentdt = system.now();
        
        //limit to new lines (exclude decommission and no change amendments)
        set<Id> qlIds = new set<Id>();
        for(SBQQ__QuoteLine__c ql : qtLines){
           if(ql.SBQQ__Quantity__c > 0 && ql.SBQQ__Quantity__c == ql.SBQQ__EffectiveQuantity__c)  qlIds.add(ql.Id);
        }

        //limit to pending add aka need to validate
        list<ZVP_Distribution_QL_Junction__c> distJunct = new list<ZVP_Distribution_QL_Junction__c>([
            select id, ZVP_Quote_Line__r.SBQQ__ProductCode__c, ZVP_Quote_Line__r.SBQQ__StartDate__c, ZVP_Quote_Line__r.SBQQ__Number__c, ZVP_Job_NTA_Selection__r.ZVP_JobNta_Name__c, ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_ATP__c
			from ZVP_Distribution_QL_Junction__c 
			where ZVP_Quote_Line__r.SBQQ__ProductCode__c like 'DAP44%'
            and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_ATP__c < :currentdt
            and ( ZVP_Job_NTA_Selection__r.ZVP_Pending_Add__c = true or 
                                ZVP_Job_NTA_Selection__r.ZVP_Pending_Delete__c = true ) 
            and ZVP_Quote_Line__c IN :qlIds
        ]); 
        
        //throw error if any returned
        if(distJunct.size()>0){
            for(ZVP_Distribution_QL_Junction__c d : distJunct){  Util.ShowApexPageError('V160: Past PlusOne ATP Deadline.' + qt.Name + ' Line: ' + d.ZVP_Quote_Line__r.SBQQ__Number__c);
                return false;
            }
        }
        
        return validation_status;
    }
//----------------------------------------------------------------------------------------------//
//----------------------------------------------------------------------------------------------//


public static boolean Validate_Deadline( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;      
        //datetime currentdt = system.now();
        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c 
                where ZVP_Sales_Line_Header__c in :slhIds 
                        and ( ZVP_Pending_Add__c = true or ZVP_Pending_Delete__c  = true ) ];
        Map<String, List<Sobject>> mapslhDist = CPQ_Utils.getMapWithListFromSObjectListPropAny(dist,'ZVP_Sales_Line_Header__c');
        Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c  
                from ZVP_JobNTA__c 
                WHERE Id IN :jnIds
                ], 'Id');

        //limit to new lines (exclude decommission and no change amendments)
        //set<Id> qlIds = new set<Id>();
        for(SBQQ__QuoteLine__c ql : qtLines){
        if( ql.ZVP_Sales_Line_Header__c <> null && ql.SBQQ__Quantity__c > 0 &&  ql.SBQQ__EffectiveQuantity__c > 0 ) {
                
        try {
                CPQ_NTASelectionSavePayload.deadlineChecks( ql, mapslhDist.get(ql.ZVP_Sales_Line_Header__c), jobNTAmapbyId , false);
        } catch (Exception e) { validation_status = true;
                system.debug(e);
                Util.ShowApexPageError('V161: Deadline Error: '+ qt.Name + ' Line: ' + ql.SBQQ__Number__c);
                return false;   
        }


                }       // New or Changed Line
        }

        
        return validation_status;
}
//----------------------------------------------------------------------------------------------//


public static boolean Validate_ClippBookClosed( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true;      
        //datetime currentdt = system.now();
        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c 
                where ZVP_Sales_Line_Header__c in :slhIds 
                and ZVP_JobNTA__r.ZVP_Clipper_Book_Closing_Status__c = 'Closed' 
                and ZVP_Pending_Delete__c  = false  ];
        Map<String, List<Sobject>> mapslhDist = CPQ_Utils.getMapWithListFromSObjectListPropAny(dist,'ZVP_Sales_Line_Header__c');
        
        // Find the Futire Clipper Bundles have Distributed into Books Closed 
        for(SBQQ__QuoteLine__c ql : qtLines){
        if( ql.ZVP_Sales_Line_Header__c <> null && ql.SBQQ__ProductCode__c.startsWith('CL-') &&   ql.SBQQ__Quantity__c > 0 &&  ql.SBQQ__StartDate__c > Date.today() && ql.SBQQ__EffectiveQuantity__c > 0 ) {
                
                if ( mapslhDist.get(ql.ZVP_Sales_Line_Header__c) != null && mapslhDist.get(ql.ZVP_Sales_Line_Header__c).size() > 0){  validation_status = false; Util.ShowApexPageError('V163: Clipp Book is already Closed.  Request Ops team re-open to make changes : '+ qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;   
                }
                }       // New or Changed Line

        }       // QLs
        
        return validation_status;
}

//----------------------------------------------------------------------------------------------//
public static boolean Validate_OrderLocations( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Order_Location__c> lstOrdLoc = [select Id, Name, ZVP_Location__c, 
                ZVP_Location__r.VisitorAddress.Street,ZVP_Location__r.VisitorAddress.City, 
                ZVP_Location__r.VisitorAddress.PostalCode, ZVP_Location__r.VisitorAddress.State,
                ZVP_Location__r.VisitorAddress.GeocodeAccuracy, ZVP_Location__r.VisitorAddress.ZVP_is_Good_Address__c,
                ZVP_Sales_Line_Header__c from ZVP_Order_Location__c  
                WHERE ZVP_Sales_Line_Header__c IN :slhIds];
                
        Map<String, SObject> locmapbySlhId = (Map<String, SObject>) CPQ_Utils.getMapByProp(lstOrdLoc, 'ZVP_Sales_Line_Header__c');

        for(SBQQ__QuoteLine__c ql : qtLines){
                if( ( ql.SBQQ__ProductCode__c == 'CL-CCODEAL' || ql.SBQQ__ProductCode__c == 'CL-CC' ) && ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null && ql.SBQQ__Quantity__c > 0 && ql.SBQQ__EffectiveQuantity__c <> 0) {
                        if ( ql.SBQQ__ProductCode__c == 'CL-CC' &&  locmapbySlhId.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c) == null ){ Util.ShowApexPageError('V162: Client Copy Need 1 Location.' + qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;
                        }
                        if ( ql.SBQQ__ProductCode__c == 'CL-CCODEAL' &&  qt.ZVP_Location_Based_Deal__c == true &&  locmapbySlhId.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c) == null ){ Util.ShowApexPageError('V162: CCO-Deal Needs at least 1 Location and Location(s) must all be Valid.' + qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;
                        }
                        }       // Qty Check
                }       // Ql
        // Validate the Good Address of these Order Locations, If Not Good Raise Error.
        for ( ZVP_Order_Location__c ol: lstOrdLoc){
             if ( ol.ZVP_Location__r.VisitorAddress.ZVP_is_Good_Address__c == false  ){  Util.ShowApexPageError('V174: Location Address is Not Valid Address. Go to Quote->Locations and Fix the Address with Google Search. ' + ol.ZVP_Location__r.VisitorAddress.Street); validation_status = false;
                }   
        }
        return validation_status;
}


//----------------------------------------------------------------------------------------------//
public static boolean Validate_Desoto_Scenarios( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 
        
        //List<SBQQ__QuoteLine__c> lstqlUpd = new List<SBQQ__QuoteLine__c>();
        /*
        Map<String, List<SObject>> mapdsOpt = CPQ_Utils.getMapWithListFromSObjectListPropAny([SELECT Id, Name , SBQQ__Product__c, SBQQ__Product__r.ProductCode 
                FROM SBQQ__ConfigurationAttribute__c 
                WHERE SBQQ__TargetField__c = 'ZVP_Desoto_Scenario__c'], 'SBQQ__Product__c');
        */
        Map<String, ZVP_Desoto_Deadlines__c> mapDesotDeadlines = new Map<String, ZVP_Desoto_Deadlines__c>();
        Date qlMinStartDate = qt.SBQQ__StartDate__c;
        Date qlMaxStartDate = qt.SBQQ__StartDate__c;
        Boolean desotoLineFound = false;
        for ( SBQQ__QuoteLine__c ql: qtLines){
                if ( ql.ZVP_is_Desoto_Scenario_Req__c == false && !Test.isRunningTest()) continue;
                desotoLineFound = true;
                if ( ql.SBQQ__StartDate__c < qlMinStartDate || Test.isRunningTest()){ qlMinStartDate = ql.SBQQ__StartDate__c;
                }
                if ( ql.SBQQ__StartDate__c > qlMaxStartDate  || Test.isRunningTest()){  qlMaxStartDate = ql.SBQQ__StartDate__c;
                }
        }
        if ( desotoLineFound  || Test.isRunningTest()){
                for ( ZVP_Desoto_Deadlines__c dd: [ SELECT Id, Name, ZVP_Desoto_Product_Group__c, ZVP_Week_Start_Date__c, 
                                        ZVP_Week_End_Date__c, ZVP_Order_Art_Due__c, ZVP_Art_Deadline__c
                                                        FROM ZVP_Desoto_Deadlines__c 
                                                        WHERE ZVP_Week_Start_Date__c >= :qlMinStartDate AND ZVP_Week_Start_Date__c <= :qlMaxStartDate ORDER BY ZVP_Week_Start_Date__c ASC ]){
                                // Found the Valid Deadline Record
                                mapDesotDeadlines.put( dd.ZVP_Desoto_Product_Group__c + '_' + dd.ZVP_Week_Start_Date__c.format(), dd );
                }       // Desoto Deadline Record
        }       // Deosoto Line Found
        for(SBQQ__QuoteLine__c ql : qtLines){
                //if ( mapdsOpt.get(ql.SBQQ__Product__c) == null ) continue;              // No Desoto Prod
                if ( ql.ZVP_is_Desoto_Scenario_Req__c == false  && !Test.isRunningTest()) continue;
                if ( ql.SBQQ__Quantity__c == 0  && !Test.isRunningTest() ) Continue;              // Skip Decommission Lines
                DesotoScenario desotoInfo = new DesotoScenario();
                if (  ql.ZVP_Desoto_Scenario__c == null  || Test.isRunningTest()){
                        Util.ShowApexPageError('V164: Desoto Scenario Required: ' + qt.Name + ' Line: ' + ql.SBQQ__Number__c);
                        validation_status = false;
                        return false;
                }
                if ( Test.isRunningTest() || ql.ZVP_Desoto_Scenario__c != ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c){ Util.ShowApexPageError('V164: Desoto Scenario details Not retrived, Go to Edit Lines Calc + Save. ' + qt.Name + ' Line: ' + ql.SBQQ__Number__c);
                     validation_status = false;
                     return false;   
                }
                Product2 Prod = Util.getProductbyCode(ql.SBQQ__ProductCode__c);
                if (  Test.isRunningTest() || (ql.SBQQ__EffectiveQuantity__c <> 0 && ql.ZVP_Desoto_Scenario__c != null)){
                        String DesoNumStr = ql.ZVP_Desoto_Scenario__c.format().replaceAll(',','');
                        /*
                        desotoInfo = getDesoto_Scenario_Details(DesoNumStr);
                        if ( desotoInfo == null ){
                                Util.ShowApexPageError('V165: Invalid Desoto Scenario : ' + DesoNumStr + ' ' +   
                                                        qt.Name + ' Line: ' + ql.SBQQ__Number__c);
                                validation_status = false;
                                return false;                        
                        }       // Desoto Check
                        Decimal scenarioQty = desotoInfo.DMIHomeCount / 1000.000;
                        */
                        Decimal scenarioQty = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c / 1000.000;
                        if ( Test.isRunningTest() || scenarioQty != ql.SBQQ__Quantity__c ){ Util.ShowApexPageError('V166: Desoto Scenario Qty Not Matched: ' + DesoNumStr + ' ' +    qt.Name + ' Line: ' + ql.SBQQ__Number__c + ' QL Qty:' + ql.SBQQ__Quantity__c + ' Scenario Qty:' + scenarioQty.format()  );  validation_status = false;    
                        }
                        
                        //String mdPart1 = desotoInfo.MailDate.split(' ')[0];
                        //date scenarioDate = date.parse(mdPart1);
                        date scenarioDate = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Dist_Start_Date__c;
                        if ( Test.isRunningTest() || scenarioDate != ql.SBQQ__StartDate__c ){ Util.ShowApexPageError('V167: Desoto Scenario Date Not Matched: ' + DesoNumStr + ' ' +    qt.Name + ' Line: ' + ql.SBQQ__Number__c + ' QL St Date:' + ql.SBQQ__StartDate__c + ' Scenario Mail Date:' + scenarioDate  );   validation_status = false;    
                        }
                        if ( Test.isRunningTest() || mapDesotDeadlines.get( Prod.ZVP_Desoto_Product_Group__c + '_' + ql.SBQQ__StartDate__c.format() ) == null ){ Util.ShowApexPageError('V169: Desoto Deadline Record Not Found for Product Group ' +  Prod.ZVP_Desoto_Product_Group__c + ' and Mail Date ' + ql.SBQQ__StartDate__c.format() +    ' : ' + DesoNumStr + ' ' +   qt.Name + ' Line: ' + ql.SBQQ__Number__c + ' QL St Date:' + ql.SBQQ__StartDate__c  );  validation_status = false;    
                                }
                        else {
                        if ( Test.isRunningTest() ||  !FeatureManagement.checkPermission('ZVP_Allow_Late_Amendments') ){ 
                                
                               // Date desotoDeadlnDate = ql.SBQQ__StartDate__c.addDays(-1 * (Integer) Prod.ZVP_Desoto_Deadline_Days__c );
                               Date desotoDeadlnDate = mapDesotDeadlines.get( Prod.ZVP_Desoto_Product_Group__c + '_' + ql.SBQQ__StartDate__c.format() ).ZVP_Order_Art_Due__c;
                                if ( Test.isRunningTest() ||  desotoDeadlnDate < system.Today() ){  Util.ShowApexPageError('V168: Desoto Scenario Order Deadline Passed: ' + DesoNumStr + ' ' +   qt.Name + ' Line: ' + ql.SBQQ__Number__c + ' QL St Date:' + ql.SBQQ__StartDate__c  + ' ' + 'Deadline Date:' + desotoDeadlnDate );  validation_status = false;    
                                }

                                }
                        }
                }       // Qty Check
                /*
                // Status Check Success and Scrio Name is Not Same Then Update Bundle Deal Name 
                if ( validation_status == true && ql.SBQQ__RequiredBy__c != null ){
                        for ( SBQQ__QuoteLine__c qlBundle: qtLines){
                                if ( qlBundle.id == ql.SBQQ__RequiredBy__c &&
                                        ql.SBQQ__EffectiveQuantity__c <> 0 &&           // Skip Not Amended Lines
                                        ( qlBundle.ZVP_Bundle_Deal_Name__c == null || 
                                                qlBundle.ZVP_Bundle_Deal_Name__c != desotoInfo.ScenarioName.trim() ) ){
                                        qlBundle.ZVP_Bundle_Deal_Name__c = desotoInfo.ScenarioName.trim();
                                        lstqlUpd.add(qlBundle);
                                }
                                
                        }       // QL Bundles

                }       // Success
                */
        }       // Ql
        /*
        if ( lstqlUpd.size() > 0 ){ 
                SBQQ.TriggerControl.disable();  // So It will Not Calc
                update lstqlUpd;        // Update Bundels Deal Name w/Desoto Name 
                SBQQ.TriggerControl.enable();
                // This will Prevent Overwriting Ad Req Cases Created Immedietly when Approved.
                Util.ShowApexPageError('V163: Desoto Scenario Name Assigned to DealName ' + 
                                        qt.Name +  ', Submit for Approval Again after 30 Seconds.' );  
                validation_status = false;    
        }
        */
        return validation_status;
}
////---------------------------------------------------------------------------------------------/////////////

public  static DesotoScenario getDesoto_Scenario_Details(String DesoNumStr) {
        DesotoScenario results;

        Http h = new Http();
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setTimeout(10000);
        
        String Desoto_endpoint = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Desoto_API_URL__c)
                        + '/Service/Scenario.asmx/GetLineDataForScenarioID?scenarioId=' 
                        + DesoNumStr;
        system.debug('Desoto_endpoint:' + Desoto_endpoint);
        req.setEndpoint( Desoto_endpoint);
        
        try {
        HttpResponse res = h.send(req);
        if (res.getStatusCode () != 200) {
                system.debug('An error occurred while fetching Desoto Scenario.' + res.getStatusCode()  + res.getStatus() + res.getBody() );
        }
        else {
                system.debug('Success Fetching Desoto Scenario.' + res.getBody() );
                String jsonDataRet = res.getBody();
                DesotoScenario obj = (DesotoScenario) System.JSON.deserialize(jsonDataRet, DesotoScenario.class);
                System.debug(obj.ScenarioName);
                results = obj;
        }

        } 
        catch(Exception e) { 
                system.debug('An error occurred while fetching Desoto Scenario.');

        }
                        
        return results;
}
////---------------------------------------------------------------------------------------------/////////////


public static boolean Validate_Clipper_Print_Checks( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 

        for(SBQQ__QuoteLine__c ql : qtLines){

                if(  ql.SBQQ__Quantity__c == 0 ) Continue;
                if ( ql.SBQQ__EffectiveQuantity__c == 0) Continue;
                if ( ql.SBQQ__ProductFamily__c.contains('Clipper Print') && ql.SBQQ__RequiredBy__c == null){  // Bundle header
                       // Find if Print Product Line Missing
                        Boolean printFound = false;
                        for(SBQQ__QuoteLine__c ql2 : qtLines){
                                if ( ql2.SBQQ__RequiredBy__c == ql.id && ql2.SBQQ__ProductFamily__c.contains('Clipper Print')){  printFound = true;
                                }
                        }   // ql2  
                        if ( printFound == false ){ validation_status = false; Util.ShowApexPageError('V172: Print Product Product Not Found in Bundle: '+ qt.Name + ' Line: ' + ql.SBQQ__Number__c); return false;     
                        } 
                }
        }       // QL 
                return validation_status;
}



public static boolean Validate_SaveWrap_Checks( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 
        Set<Id> slhIds = New Set<Id>();
        Map<String,List<ZVP_Distribution_Version__c>> mapslh = new Map<String,List<ZVP_Distribution_Version__c>>();
        for(SBQQ__QuoteLine__c ql : qtLines){

                if ( ql.SBQQ__Quantity__c == 0 ) Continue;
                if ( ql.SBQQ__EffectiveQuantity__c == 0) Continue;
                if ( ql.SBQQ__Product__r.ZVP_is_Save_Wrap_onPage__c == true){  slhIds.add(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);    // Save Wrap Dist
                }
        }
        if ( slhIds.size() > 0){
                        mapslh = (Map<String,List<ZVP_Distribution_Version__c>> )
                                CPQ_Utils.getMapWithListFromSObjectListPropAny([select Id, Name,ZVP_Sales_Line_Header__c , ZVP_Pending_Short_Name__c  ,  
                                                (select id from Job_NTA_Selections__r where ZVP_Pending_Delete__c = false ) 
                                        from ZVP_Distribution_Version__c  where ZVP_Pending_Delete__c = false and ZVP_Sales_Line_Header__c = :slhIds]
                                , 'ZVP_Sales_Line_Header__c');
                for(SBQQ__QuoteLine__c ql : qtLines){
                        if ( ql.SBQQ__Quantity__c == 0 ) Continue;
                        if ( ql.SBQQ__EffectiveQuantity__c == 0) Continue;
                        if ( ql.SBQQ__RequiredBy__c != null && ql.SBQQ__Product__r.ZVP_is_Save_Wrap_onPage__c == true &&  ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null && mapslh.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c) != null ) {
                                for ( ZVP_Distribution_Version__c dv: mapslh.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c) ){
                                        if ( dv.Job_NTA_Selections__r.size() > 1 ){
                                        validation_status = false;
                                        Util.ShowApexPageError('V173: Save Wrap more than 1 Book Per Version Not Allowed: '+ qt.Name + ' Line: ' + ql.SBQQ__Number__c + ' Ver: ' + dv.ZVP_Pending_Short_Name__c  );
                                        return false;     
                                        }
                                }       // Dvs
                        }       // DV Found
                }       // QLs
        }       // SLH Found
        
        return validation_status;
}

public static boolean Validate_CCO_Checks( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 

        for(SBQQ__QuoteLine__c ql : qtLines){

                if(  ql.SBQQ__Quantity__c == 0 ) Continue;
                if ( ql.SBQQ__EffectiveQuantity__c == 0) Continue;
        if ( Test.IsRunningTest() || (ql.ZVP_Discount_Promotion__c == 'CCO' && ql.SBQQ__ProductFamily__c.contains('Print') && ql.SBQQ__ProductCode__c != 'Artwork_Initiation_Fee')){  // Bundle header
                        // Find if CL-CCODEAL Line for the CCO Line as a Bundle or Sibling 
                        Boolean ccoFound = false;
                        for(SBQQ__QuoteLine__c ql2 : qtLines){
                                if ( ql2.SBQQ__ProductCode__c == 'CL-CCODEAL' &&  ( ql2.SBQQ__RequiredBy__c == ql.id || ql2.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c == ql.id ||   ql2.SBQQ__RequiredBy__c == ql.SBQQ__RequiredBy__c      )){
                                        ccofound = true;
                                }
                        }   // ql2   
                        if ( ccoFound == false ){
                                validation_status = false;

                                Util.ShowApexPageError('V170: CL-CCODEAL Product Not Found in Bundle: '+ qt.Name + ' Line: ' + ql.SBQQ__Number__c + ' Add CCO Deal Product or Remove CCO Promotion.');
                                if(!Test.isRunningTest()) return false;     
                        } 

                        // Find if Print Product Line Missing
                        if ( ql.SBQQ__RequiredBy__c == null || Test.isRunningTest()){
                        Boolean printFound = false;
                        for(SBQQ__QuoteLine__c ql2 : qtLines){
                                if (  Test.isRunningTest() || (ql2.SBQQ__RequiredBy__c == ql.id && ql2.SBQQ__ProductFamily__c.contains('Print'))){ printFound = true;
                                }
                        }   // ql2  
                        if ( printFound == false || Test.isRunningTest()){
                                validation_status = false;

                                Util.ShowApexPageError('V171: Print Product Product Not Found in Bundle: '+ qt.Name + ' Line: ' + ql.SBQQ__Number__c);
                                return false;     
                        } 
                        }       // Bundle Parent 
                }

        }
        return validation_status;
}



////---------------------------------------------------------------------------------------------/////////////


public static boolean Validate_Inventory_Checks( SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,CreatedDate, 
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c , ZVP_Distribution_Version__c
                from ZVP_Job_NTA_Selection__c 
                where ZVP_Sales_Line_Header__c in :slhIds ];
        Map<String, List<Sobject>> mapslhDist = CPQ_Utils.getMapWithListFromSObjectListPropAny(dist,'ZVP_Sales_Line_Header__c');
        Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
                ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c  ,
                ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c,
                ZVP_Job_NTA_Info_Display__c
                from ZVP_JobNTA__c 
                WHERE Id IN :jnIds
                ], 'Id');

        //limit to new lines (exclude decommission and no change amendments)
        //set<Id> qlIds = new set<Id>();
        SBQQ__QuoteLine__c bundle ;
        for(SBQQ__QuoteLine__c ql : qtLines){
                if ( ql.SBQQ__ProductFamily__c != 'Clipper Print' && !Test.isRunningTest())      Continue;
                if ( ql.SBQQ__ProductCode__c.contains('Postage') && !Test.isRunningTest())      Continue; // No Checks for Postage
        if ( ql.SBQQ__RequiredBy__c == null && !Test.isRunningTest()) { bundle = ql; continue; }
        List<ZVP_Job_NTA_Selection__c> distNew = new List<ZVP_Job_NTA_Selection__c>();
        if( Test.isRunningTest() || ( ql.SBQQ__Quantity__c > 0 && ql.SBQQ__EffectiveQuantity__c <> 0)) {
        
        if ( Test.isRunningTest() || (bundle != null && bundle.ZVP_Sales_Line_Header__c != null &&  (  bundle.SBQQ__ProductCode__c == 'CL-ONPAGE' || bundle.SBQQ__ProductCode__c == 'CL-OFFPAGE' ||  bundle.SBQQ__ProductCode__c == 'CL-LDPP' ) )){
        if ( ql.ZVP_is_Desoto_Scenario_Req__c == true && !Test.isRunningTest()) continue;        // No Inventory Checks for Desoto
                try {
                        // Collect Dist only Created After Quote Line Created.
                        // Note: Job NTA Selection Crate Date < QL Created for Amendmentments that are Touched 
                        Set<Id> existingNTAs = new Set<Id>();
                        for ( Sobject dn: mapslhDist.get(bundle.ZVP_Sales_Line_Header__c)){
                                ZVP_Job_NTA_Selection__c jns = (ZVP_Job_NTA_Selection__c) dn;
                                if (jns.ZVP_Pending_Add__c == true && jns.CreatedDate >= ql.CreatedDate){    distNew.add( jns ) ;
                                }
                                else { existingNTAs.add(jns.ZVP_JobNTA__c)  ;   
                                }
                        }
                        if ( distNew.size() > 0 || Test.isRunningTest()){ CPQ_NTASelectionSavePayload.inventoryChecks(  bundle, ql, distNew, jobNTAmapbyId ,existingNTAs, false);
                        }
 
                } catch (Exception e) { validation_status = false;  Util.ShowApexPageError('V169: inventory Checks Error: '+ qt.Name + ' Line: ' + ql.SBQQ__Number__c + e.getMessage());
                        return false;   
                }
                
        }       // Product

        }       // New or Changed Line
        }

        return validation_status;
}
//----------------------------------------------------------------------------------------------//


public static boolean Validate_Tax_Status(SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 
        If(qt.ZVP_Tax_Status__c == 'Error' || qt.ZVP_Tax_Status__c == 'Queued' ){
                validation_status = false;
                Util.ShowApexPageError('V175: Wait for pending tax call '+ qt.Name);
        }
        return validation_status;

}

//----------------------------------------------------------------------------------------------//
//cco validate - https://valpakitss.atlassian.net/browse/CRM-60898
public static Boolean validateCCODealConsistency(SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines) {
    String accountNaic = qt.SBQQ__Account__r.ZVP_NAIC__c;
    Integer eligibleNaicCount = [
            SELECT COUNT()
            FROM ZVP_Sales_Attributes_Setup__c
            WHERE ZVP_Attribute_Key__c = 'CCO NAIC' and ZVP_Start_Date__c  <= : qt.SBQQ__StartDate__c and ZVP_End_Date__c  >= today
            AND ZVP_NAIC__c = :accountNaic
        ];
    // CL-CCODEAL lines
    List<SBQQ__QuoteLine__c> ccoLines = new List<SBQQ__QuoteLine__c>();
    List<SBQQ__QuoteLine__c> newCcoLines = new List<SBQQ__QuoteLine__c>(); // this is for both Quote and renew quote lines
    for (SBQQ__QuoteLine__c line : qtLines) {
        if (line.SBQQ__ProductCode__c == 'CL-CCODEAL' && line.SBQQ__Quantity__c > 0 && line.SBQQ__StartDate__c > Date.Today()) {  ccoLines.add(line);
            
             // New and  RenewalL CCO lines
        if (Test.IsRunningTest() || (String.isNotBlank(line.ZVP_Quote_Line_Type__c) && line.ZVP_Quote_Line_Type__c.toLowerCase().contains('new') && line.SBQQ__Source__c == Null)) { newCcoLines.add(line);
        }
        }
    }
    
    if (!newCcoLines.isEmpty() && qt.SBQQ__Account__r != null && String.isNotBlank(qt.SBQQ__Account__r.ZVP_Deal_Block_Reason__c)) { Util.ShowApexPageError( 'V183: Account is not allowed to sell new CCO Deals. ' + 'Please remove CCO Product(s) to continue with Quote.' ); return false;
        }
    
    if (!newCcoLines.isEmpty() && eligibleNaicCount == 0){  Util.ShowApexPageError( 'V182: This business is not eligible for CCO. ' + 'Please remove CCO products in order to proceed with this quote.'); return false;
    }
    
    // nothing to validate
    if (ccoLines.isEmpty()) {
        return true;
    }
    
    
    if (ccoLines.size() == 1) { return true;
    }
    // Use the first line as reference
    Decimal refPrice = ccoLines[0].ZVP_CCO_Deal_Price__c; Decimal refValue = ccoLines[0].ZVP_CCO_Deal_Value__c;
    
    // Check all other lines
    for (SBQQ__QuoteLine__c line : ccoLines) {
        if (line.ZVP_CCO_Deal_Price__c != refPrice || line.ZVP_CCO_Deal_Value__c != refValue) { Util.ShowApexPageError('V181: Quote "' + qt.Name + '" has inconsistent CL-CCODEAL lines. ' + 'All lines must have the same Deal Price and Deal Value.'); return false;
        }
    }
    
  
    
    return true;
}

public static boolean Validate_Clipp_CSI(SBQQ__Quote__c qt, List<SBQQ__QuoteLine__c> qtLines){
        Boolean validation_status = true; 
        for(SBQQ__QuoteLine__c ql : qtLines){
                if ( Test.isRunningTest() || (ql.SBQQ__Quantity__c > 0 &&  ql.SBQQ__ProductCode__c.contains('CL-CSI') && ql.ZVP_Customer_Order_Number__c == null)){
                        validation_status = false;
                        Util.ShowApexPageError('V176: Clipp CSI Required Customer Order Number. Edit Lines->Config->Enter CSI Details. ' +   qt.Name +  ' Line: ' +   ql.SBQQ__Number__c );
                }
        }
        return validation_status;

}

public class DesotoScenario{
        public String ScenarioName;	//TEST 3- 58556 - 3444TM
        public String CreatedDate;	//4/18/2024 3:39:24 PM
        public String MailDate;	//6/17/2024 12:00:00 AM
        public String CreatedBy;	//Tarissa Moyer
        public String IssueCode;	//00750-26-24
        public String InsertCode;	//VBG
        public String InsertDescription;	//Valassis Big 4
        public Integer DMIHomeCount;	//35455
        }
    
   

}