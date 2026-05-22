/**
 * Created by austinturner on 5/25/18.
 * - Clear QL Fields
 * - Create Sales Staff Header/Detail records for each QL
 * - Set End Date on Asset Products
 * - Set Previous Sales List Price
 * - Prevent QL Line Delete
 * - create Sales Line Headers if needed for Non Renewal
 * - Post Amendment Process
 * - Maintain Dist Junction Object
 * - Post Renewal Process
 * - Assign Dist Date to QL (Check Values aginest dist)
 * - Remove Dist for 0 Qty Lines
 * - Sync Dist Ver Quntities for Bulk and Supplements
 * - Commission Calc for Estimated Sales
 * - Delete SLH/Dist and Comp Calc for Deleted QL
 * - Delete Lines Update SLH->Ver Bulk and Supp Qty
 */
public class QuoteLineTriggerHandler_v2 extends TriggerHandler {

    public static Boolean SaveFromDistribution;
    public static Boolean SaveFromSalesAttributes;

    public static Map<String, List<Object>> HeaderCloneIdToDistCloneResults;

    public static Map<Id, Decimal> prevSales = new Map<Id, Decimal>();

    public static Boolean maintain_dist_junctionObject_ql_hasRun = false;
    public static Boolean create_Default_locs_ql_hasRun = false;
////---------------------------------------------------------------------------------------------/////////////
    //constructors
    public QuoteLineTriggerHandler_v2() {        
        System.debug('QuoteLineTriggerHandler Constructor');

    }
    
    //overrides
////---------------------------------------------------------------------------------------------/////////////
    protected override void beforeInsert(){
        System.debug('QuoteLineTriggerHandler beforeInsert() Start' + Trigger.new);

        ClearQuoteLineValues(Trigger.new);

        CPQ_CommissionMgtHelper.createStaffSalesHeader(Trigger.new);

        SetEndDateOnAssetProducts(Trigger.new);

        Set_Previous_Sale_List_Price(Trigger.new);

        includeMarkUpDownFlag(Trigger.new);

        System.debug('QuoteLineTriggerHandler beforeInsert() End' + Trigger.new);
 
    }
//------------------ before delete---------------------------------------------//
    protected override void beforedelete() {
       System.debug('QuoteLineTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
       prevent_QuoteLine_Delete(trigger.old);
    }


////---------------------------------------------------------------------------------------------/////////////
    protected override void afterInsert() {
        System.debug('QuoteLineTriggerHandler afterInsert()'+Trigger.New);
        // -----------------------------Post Amendment Process ---------------------------//
        // POST Amendment Process for All Asset Lines , so it will Call Once at the Last Level Inserted
        // CPQ Inserts Parresnts First and Then Children and Then Last Asset Lines. - 3 Inserts for Renew and Amendment
        Set<Id> amendedQuoteIds = new  Set<Id>();
        for ( SObject so: Trigger.New) {
            SBQQ__QuoteLine__c ql = (SBQQ__QuoteLine__c) so;
            if ( ql.SBQQ__UpgradedAsset__c <> null || ql.SBQQ__UpgradedSubscription__c <> null ) 
                amendedQuoteIds.add(ql.SBQQ__Quote__c) ; 
        }

        if(amendedQuoteIds.size() > 0) {
        if ( Util.isAsyncProcess()){
            PostAmendtmentProcess_now(amendedQuoteIds) ;
        }
        else {
            PostAmendtmentProcess(amendedQuoteIds) ;
        }

        }   // Amendment Qts

        //call tax
        Map<Id,SBQQ__QuoteLine__c> oldLines = new Map<Id,SBQQ__QuoteLine__c>();
        checkQuoteLineTax((List<SBQQ__QuoteLine__c>)Trigger.New, oldLines);

        //set quote CCO flag
        manageQuoteCCOFlag((List<SBQQ__QuoteLine__c>)Trigger.New, null);

        // -----------------------------Post Renewal Process ---------------------------//
        Set<Id> renewedQuoteIds = new  Set<Id>();
        for ( SObject so: Trigger.New) {
            SBQQ__QuoteLine__c ql = (SBQQ__QuoteLine__c) so;
            if ( ql.SBQQ__RenewedAsset__c <> null || ql.SBQQ__RenewedSubscription__c <> null ) 
                renewedQuoteIds.add(ql.SBQQ__Quote__c) ; 
        }
 
        if(renewedQuoteIds.size() > 0) {
        if ( Util.isAsyncProcess()){
            PostRenewedProcess_Now( renewedQuoteIds);
            }
        else {
            PostRenewedProcess( renewedQuoteIds);

            }
        }   // Renew Qts
        else {
    // -----------------------------Maintain Dist Junction Object Data for Non-Renewal----------------//
            // Post Renewal will Call After New Dist
        maintain_dist_junctionObject_ql(Trigger.newMap);

        }

// Create SLH Up on Create Quote Lines         
        Create_SLH_For_Bundle(Trigger.New, Trigger.newMap);

        // -----------------------------Add Account Location, If None Fond----------------//
        if ( create_Default_locs_ql_hasRun == false){   // Only Run Once
            AutocreateDefaultLoc(Trigger.New);
        }   // Acct Locations Run

  
    }
////---------------------------------------------------------------------------------------------/////////////
    protected override void beforeUpdate(){   
        System.debug('QuoteLineTriggerHandler beforeUpdate() Start' + Trigger.New);

        // --------------------------Set Ad/Data  Request Lookup baseded on Case Number Entry-------//
        //SetAdRequestLookup(Trigger.New,Trigger.newMap, Trigger.oldMap);
        SetDataRequestLookup(Trigger.New,Trigger.newMap, Trigger.oldMap);

        // --------------------------Validate and Clear Source Bundle---------------//

        // --------------------------Dates on Assets Products---------------------//
        SetEndDateOnAssetProducts(Trigger.new);
        // -----------------------------Check Data  ---------------------------//
        CheckValuesAgainstDistribution(Trigger.newMap, Trigger.oldMap);
        CheckValuesAgainstSalesAttributes(Trigger.newMap, Trigger.oldMap);

        // --------------------------Stamp variant on QL---------------------//
        SetExpectedVariant(Trigger.new, Trigger.newMap);
       // // --------------------------Need SLH is flase for Desoto Bundle---------------------//
       

        includeMarkUpDownFlag(Trigger.new);

    }
////---------------------------------------------------------------------------------------------/////////////
    protected override void afterUpdate(){   
        System.debug('QuoteLineTriggerHandler afterUpdate()');

                // -----------------------------Remove Dist for 0 Qty Lines-----------------//
        removeDistforZeroQuantityLines(Trigger.New,Trigger.newMap, Trigger.oldMap);

        

        // -----------------------------Calc Commissions ---------------------------//
        // Call Commission Calculations for QL Update
            Set<Id> sshids = CPQ_Utils.getIdSetFromList(Trigger.New, 'ZVP_Staff_Sales_Header__c');
            if ( sshids.size() > 0) {
                if ( Util.isAsyncProcess()) {
                    CommissionCalculator.CalculateCommissions( sshIds, 'Estimate','QuoteLine',null);
                }
                else {
                    ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'Estimate','QuoteLine',null));
                    System.debug('jobID'+jobID);
                }
        }
        
        // -----------------------------Update Bulk/Supp to Dist Ver------------------//
       // sync_bulk_Supplements_to_DistVersion(Trigger.New,'Update');

       //queue tax for qty and price changes
       checkQuoteLineTax((List<SBQQ__QuoteLine__c>)Trigger.New, (Map<Id, SBQQ__QuoteLine__c>)Trigger.OldMap);

       // Get Desoto Deatils and Save in SLH
       CollectDesotoInfo(Trigger.new, Trigger.oldMap);

       //set quote CCO flag
        manageQuoteCCOFlag((List<SBQQ__QuoteLine__c>)Trigger.New, (Map<Id, SBQQ__QuoteLine__c>)Trigger.OldMap);

    }
////---------------------------------------------------------------------------------------------/////////////
    protected override void afterDelete() {
        System.debug('QuoteLineTriggerHandler afterDelete()');

        List<SBQQ__QuoteLine__c> quoteLines = (List<SBQQ__QuoteLine__c>) Trigger.old;

        Set<Id> deletedQuoteLineIds = CPQ_Utils.getIdSetFromList(quoteLines, 'Id');
        Set<Id> salesLineHeaderIdsToDelete = CPQ_Utils.getIdSetFromList(quoteLines, 'ZVP_Sales_Line_Header__c');
        Set<Id> staffSalesHeaderIdsToDelete = CPQ_Utils.getIdSetFromList(quoteLines, 'ZVP_Staff_Sales_Header__c');

        // -----------------------------Update Amendment Replace to Decommission------------------//
        updateDistributionVersionPendingDelete(quoteLines);
        
        // ----------------------------Delete SLH, SSH for QL------------------//
        if ( Util.isAsyncProcess()) {
            QuoteLineDeleteActions_QueueableCall.processDeleteQl(deletedQuoteLineIds, salesLineHeaderIdsToDelete, staffSalesHeaderIdsToDelete);
        }
        else {
            ID jobID = System.enqueueJob(new QuoteLineDeleteActions_QueueableCall(deletedQuoteLineIds,
                                                                    salesLineHeaderIdsToDelete,
                                                                    staffSalesHeaderIdsToDelete));
            System.debug('QL Del jobID'+jobID);
        }
        


        // -----------------------------Update Bulk/Supp to Dist Ver------------------//
        sync_bulk_Supplements_to_DistVersion(Trigger.old, 'Delete');

        manageQuoteCCOFlag((List<SBQQ__QuoteLine__c>) Trigger.old, null);

    }
////---------------------------------------------------------------------------------------------/////////////
    private void SetEndDateOnAssetProducts(List<SBQQ__QuoteLine__c> quoteLines){
        Set<Id> productIds = CPQ_Utils.getIdSetFromList(quoteLines, 'SBQQ__Product__c');
        /*
        Map<Id, Product2> products = new Map<Id, Product2>([SELECT Id, ProductCode, SBQQ__SubscriptionPricing__c
        FROM Product2
        WHERE Id IN :productIds]);
        */
        for(SBQQ__QuoteLine__c quoteLine : quoteLines){
            Product2 product = Util.getProductbyId(quoteLine.SBQQ__Product__c); // products.get(quoteLine.SBQQ__Product__c);
 
            // If its an asset (exclude revised lines - want to keep original end date)
            if(product.SBQQ__SubscriptionPricing__c  == null && quoteLine.SBQQ__UpgradedAsset__c == null){
                quoteLine.SBQQ__EndDate__c = quoteLine.SBQQ__StartDate__c;
            }
        }
    }

////---------------------------------------------------------------------------------------------/////////////
    private void Set_Previous_Sale_List_Price(List<SBQQ__QuoteLine__c> quoteLines){
        set<id> exclContracts = new Set<Id>();
        Set<Id> QtIds = CPQ_Utils.getIdSetFromList(quoteLines, 'SBQQ__Quote__c');

        List<SBQQ__Quote__c> lstQts = [SELECT Id, Name, SBQQ__Account__c, SBQQ__MasterContract__c
                                            FROM SBQQ__Quote__c
                                            WHERE Id IN :QtIds];

        Map<Id, SBQQ__Quote__c> qts = new Map<Id, SBQQ__Quote__c>(lstQts);
       // if ( prevSales.isEmpty() ) {


        Set<Id> ActIds = CPQ_Utils.getIdSetFromList(lstQts, 'SBQQ__Account__c');
        Set<Id> prodIds =  CPQ_Utils.getIdSetFromList(quoteLines, 'SBQQ__Product__c');
            system.debug('Find Previous Sale Prices......' + ActIds);

        // Exclude Master Contract, so Amendments will Not Use the Contract you are Amending
       // exclContracts =  CPQ_Utils.getIdSetFromList(lstQts, 'SBQQ__MasterContract__c');
       // system.debug('exclContracts' + exclContracts);
/*
        // Read Last 12 Months Subscritions for the Client
        for( SBQQ__Subscription__c  sb: [select Id, Name,SBQQ__Account__c , SBQQ__Product__r.ProductCode,
                                    SBQQ__Quantity__c, SBQQ__SubscriptionStartDate__c,
                                    SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c
                                from SBQQ__Subscription__c
                                where  SBQQ__Account__c in :ActIds
                                and SBQQ__StartDate__c >= LAST_N_MONTHS:12
                                and SBQQ__Contract__r.ZVP_Exclude_from_Sale_Increase__c = false
                                and SBQQ__Contract__c NOT in :exclContracts
                                and SBQQ__Contract__r.SBQQ__Quote__r.ZVP_External_Id__c = null
                                and SBQQ__Quantity__c > 0
                                order by SBQQ__StartDate__c desc, CreatedDate desc  ]){
            String key = sb.SBQQ__Account__c + '-' + sb.SBQQ__Product__r.ProductCode;
            if ( prevSales.get(key) <> null) Continue; // Already Fran+Prod Code has an Entry
            prevSales.put(key, sb.SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c);
        }
        // Read Last 12 Months Assets for the Client
        for( Asset  ast: [select Id, Name, ZVP_Contract__r.AccountId, Product2.ProductCode,
                                    Quantity,  SBQQ__QuoteLine__r.SBQQ__StartDate__c,
                                    SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c
                                from Asset
                                where  ZVP_Contract__r.AccountId in :ActIds
                                and SBQQ__QuoteLine__r.SBQQ__StartDate__c >= LAST_N_MONTHS:12
                                and ZVP_Contract__r.ZVP_Exclude_from_Sale_Increase__c = false
                                and ZVP_Contract__c NOT in :exclContracts
                                and ZVP_Contract__r.SBQQ__Quote__r.ZVP_External_Id__c = null
                                and Quantity > 0
                                order by SBQQ__QuoteLine__r.SBQQ__StartDate__c desc, CreatedDate desc]){
            String key = ast.ZVP_Contract__r.AccountId + '-' + ast.Product2.ProductCode;
            if ( prevSales.get(key) <> null) Continue; // Already Fran+Prod Code has an Entry
            prevSales.put(key, ast.SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c);
        }
            */

            AggregateResult[] results = [
            SELECT 
                Product2Id productId,
                MAX(SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c) maxPrice
            FROM Asset
            WHERE 
                ZVP_Contract__r.AccountId in :ActIds AND
                Product2Id in :prodIds AND
               // SBQQ__QuoteLine__r.SBQQ__StartDate__c >= LAST_N_MONTHS:12 AND
               // ZVP_Contract__c NOT in :exclContracts AND
                ZVP_Contract__r.ZVP_Exclude_from_Sale_Increase__c = false AND
                ZVP_Contract__r.SBQQ__Quote__r.ZVP_External_Id__c = null AND
                Quantity > 0
            GROUP BY Product2Id
        ];

        for (AggregateResult ar : results) {
            Id code = (Id) ar.get('productId');
            Decimal price = (Decimal) ar.get('maxPrice');
            prevSales.put(code, price);
        }

        AggregateResult[] resultsSub = [
            SELECT 
                SBQQ__Product__c productId,
                MAX(SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c) maxPrice
            FROM SBQQ__Subscription__c
            WHERE 
                SBQQ__Account__c  in :ActIds AND
                SBQQ__Product__c in :prodIds AND 
                //SBQQ__StartDate__c >= LAST_N_MONTHS:12 AND
                SBQQ__Contract__r.ZVP_Exclude_from_Sale_Increase__c = false AND
                SBQQ__Contract__r.SBQQ__Quote__r.ZVP_External_Id__c = null AND
                SBQQ__Quantity__c > 0
            GROUP BY SBQQ__Product__c
        ];

        for (AggregateResult ar : resultsSub) {
            Id code = (Id) ar.get('productId');
            Decimal price = (Decimal) ar.get('maxPrice');
            prevSales.put(code, price);
        }

       // }   // Prev Sales

        system.debug('prevSales:' + prevSales);
        // For Each Quote Line find the Prev Sales List Prices and Assign, if any
        for(SBQQ__QuoteLine__c ql : quoteLines){
            //Id key = ql.SBQQ__Product__c;
            if ( prevSales.get(ql.SBQQ__Product__c) <> null) {
                ql.ZVP_Previous_Sale_List_Price__c = prevSales.get(ql.SBQQ__Product__c);
            }

        }
    }



////---------------------------------------------------------------------------------------------/////////////
    private void ClearQuoteLineValues(List<SBQQ__QuoteLine__c> beforeInsertQuoteLines) {
        
        //get discount promotion active picklist values
        Schema.DescribeFieldResult fieldDetail = SBQQ__QuoteLine__c.ZVP_Discount_Promotion__c.getDescribe();
        List<Schema.PicklistEntry> values = fieldDetail.getPicklistValues();
        List<string> activeEntries = new List<string>();
        for (Schema.PicklistEntry v : values) {
            if (v.isActive()) {
                activeEntries.add(v.getLabel());
            }
        }
        
        for(SBQQ__QuoteLine__c quoteLine: beforeInsertQuoteLines) {

            if(quoteLine.ZVP_Quote_Line_Type__c == 'Amendment'){

                System.debug('Clearing out values on amendment quote line');
                
                quoteLine.SBQQ__EndDate__c = null;
                quoteLine.ZVP_ParentCloneId__c = null;
                
            }
            else if ( quoteLine.SBQQ__RenewedAsset__c <> null || quoteLine.SBQQ__RenewedSubscription__c <> null){
                quoteLine.ZVP_Sales_Promo__c = null;
                quoteLine.ZVP_List_Request__c = null;
                quoteLine.ZVP_Data_Request_Case_Num_Entry__c = null;
                quoteLine.ZVP_Ad_Request__c = null;
                quoteLine.ZVP_Ad_Request_Case_Num_Entry__c = null;
                
            }else{
                /*
                if(quoteLine.SBQQ__Source__c != null) {
                    // Cloned line from standard clone button on QLE (NOT CLONE TO FREQUENCY)
                    System.debug('Clearing out values on standard clone quote line');
                    quoteLine.ZVP_Sales_Promo__c = null;     
                    quoteLine.ZVP_Print_Dist_Qty__c = 0;
                    quoteLine.ZVP_Sales_Line_Header__c = null;
                    quoteLine.ZVP_Staff_Sales_Header__c = null;
                    quoteLine.ZVP_List_Request__c = null;
                    quoteLine.ZVP_Ad_Request__c = null;
                    quoteLine.ZVP_In_Blue_Envelope__c = null;
                    quoteLine.ZVP_Campaign_Type__c = null;
                }
                */
            }

            //includes amendments and renewals
            if(!activeEntries.contains(quoteLine.ZVP_Discount_Promotion__c)) quoteLine.ZVP_Discount_Promotion__c = 'Standard';

        }   // All QL
    }   // End of Routine

    
////---------------------------------------------------------------------------------------------/////////////
private void sync_bulk_Supplements_to_DistVersion(List<SBQQ__QuoteLine__c> lstNew, String action){
    List<ZVP_Distribution_Version__c> verUpd = new List<ZVP_Distribution_Version__c>();
    // Update QL Qty to SLH->Dist Version , if Only one Version. Note: Non Version Produicts also has 1 Dist Version Record
   // Read SLH Ids for Bulk or Supp Prod Lines, If any
    Set<Id> slhIds = new Set<Id> ();
    for ( SBQQ__QuoteLine__c ql: lstNew ) {
        if ( ql.ZVP_Parent_Sales_Line_Header__c <> null && 
            ( ql.ZVP_Distribution_Type__c == 'Bulk' || ql.ZVP_Distribution_Type__c == 'Supplements' ) ) {
            slhIds.add(ql.ZVP_Parent_Sales_Line_Header__c);
        }
    }
   if ( slhIds.size() == 0) return;     // No SLH

    // Read Distribution Version for All Sales Line Header

    Map<Id, ZVP_Sales_Line_Header__c> mapSlh = new  Map<Id, ZVP_Sales_Line_Header__c>( [ select Id, Name, ZVP_Local_Distribution_Qty__c, 
                                                ZVP_Outbound_Distribution_Qty__c, ZVP_Local_Dist_Start_Date__c, ZVP_Outbound_Dist_Start_Date__c, 
                                                        ( select Id, Name, ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Supplements_Quantity__c, 
                                                                ZVP_Bulk_Quantity__c from  Distribution_Versions__r )
                                                from ZVP_Sales_Line_Header__c 
                                                where Id in :slhIds ]);
    Map<Id, ZVP_Distribution_Version__c> mapVer = new  Map<Id, ZVP_Distribution_Version__c> ( [select Id, Name, 
                                                ZVP_Bulk_Quantity__c , ZVP_Pending_Bulk_Quantity__c,
                                                ZVP_Supplements_Quantity__c, ZVP_Pending_Supplements_Quantity__c, 
                                                ZVP_Sales_Line_Header__c
                                            from ZVP_Distribution_Version__c
                                            where ZVP_Sales_Line_Header__c in :slhIds ]);
    if ( mapVer.size() == 0)    return;

    system.debug('sync_bulk_Supplements_to_DistVersion: ver' + mapVer);


    for ( SBQQ__QuoteLine__c ql: lstNew ) {

        if ( ql.ZVP_Distribution_Type__c == 'Bulk' || ql.ZVP_Distribution_Type__c == 'Supplements'  ) { 
            if ( ql.ZVP_Parent_Sales_Line_Header__c == null)    continue;   // No Parent SLH
            if ( mapSlh.get(ql.ZVP_Parent_Sales_Line_Header__c) == null) continue;  
            if ( mapSlh.get(ql.ZVP_Parent_Sales_Line_Header__c).Distribution_Versions__r.size() <> 1) continue; // Not a Single Version.
            id distVerId = mapSlh.get(ql.ZVP_Parent_Sales_Line_Header__c).Distribution_Versions__r[0].id;

            ZVP_Distribution_Version__c dv = mapVer.get(distVerId); // Read Dist Version
            if ( action == 'Update'){
                if ( ql.ZVP_Distribution_Type__c == 'Bulk' ) {
                    dv.ZVP_Bulk_Quantity__c = ql.ZVP_Print_Quantity__c;
                    dv.ZVP_Pending_Bulk_Quantity__c = ql.ZVP_Print_Quantity__c;
                }
                if ( ql.ZVP_Distribution_Type__c == 'Supplements' ) {
                    dv.ZVP_Supplements_Quantity__c = ql.ZVP_Print_Quantity__c;
                    dv.ZVP_Pending_Supplements_Quantity__c = ql.ZVP_Print_Quantity__c;
                }
            }
            else {  // Delete
                if ( ql.ZVP_Distribution_Type__c == 'Bulk' ) {
                    dv.ZVP_Bulk_Quantity__c = 0;
                    dv.ZVP_Pending_Bulk_Quantity__c = 0;
                }
                if ( ql.ZVP_Distribution_Type__c == 'Supplements' ) {
                    dv.ZVP_Supplements_Quantity__c = 0;
                    dv.ZVP_Pending_Supplements_Quantity__c = 0;
                }
            }
            


            mapVer.put(distVerId,dv);       // Update Back to Map
                

            
        }   // Bulk/Supp
    }   // QL
    update mapVer.values();     // Update Dist Version Data

}
 
////---------------------------------------------------------------------------------------------/////////////
    private void removeDistforZeroQuantityLines(List<SBQQ__QuoteLine__c> lstNew,Map<Id, SObject> newMap, Map<Id, SObject> oldMap){
    // Check if QL Quantiy is 0 and Remove Distribution and Set QL Print Dist Qty to 0

        //List<ZVP_Job_NTA_Selection__c> distUpd = new List<ZVP_Job_NTA_Selection__c>();
        //List<ZVP_Job_NTA_Selection__c> distDel = new List<ZVP_Job_NTA_Selection__c>();
        List<ZVP_Distribution_Version__c> verUpd = new List<ZVP_Distribution_Version__c>();



        List<SObject> lstQls0 =  CPQ_Utils.findRecsWithChangedValues(lstNew, oldMap, 'SBQQ__Quantity__c', 0);
        system.debug('lstQls0:' + lstQls0);
        if (lstQls0.size() == 0 ) return;

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(lstQls0, 'ZVP_Sales_Line_Header__c');
        Set<Id> deletedqlIds = CPQ_Utils.getIdSetFromList(lstQls0, 'Id');
        Set<Id> QtIds = CPQ_Utils.getIdSetFromList(lstQls0, 'SBQQ__Quote__c');
        if ( slhIds.size() == 0)    return;

        System.debug('SLH in 0 Qty Lines:' +  slhIds);
       // Remove SLH that is Used in Other QLs , so Skip to Delete DVs
        for ( SBQQ__QuoteLine__c ql: [ select Id, Name, SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c ,
                                        ZVP_Sales_Line_Header__c
                                        from SBQQ__QuoteLine__c 
                                        where SBQQ__Quote__c in :QtIds
                                        and ZVP_Sales_Line_Header__c in :slhIds ]){
        if ( deletedqlIds.contains(ql.id) || 
            deletedqlIds.contains(ql.SBQQ__RequiredBy__c) ||
            deletedqlIds.contains(ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c)    )  
                Continue;       // Line, Parent, Grand Parent is in Deleted List
        slhIds.remove(ql.ZVP_Sales_Line_Header__c); // Not Used in Other Bundles
        }
        System.debug('SLH in 0 Qty Not Used:' +  slhIds);
        if ( slhIds.size() == 0)    return;

        for ( ZVP_Distribution_Version__c  ver : [select Id, Name, ZVP_Bulk_Quantity__c ,
                                                ZVP_Sales_Line_Header__c, ZVP_Pending_Delete__c
                                            from ZVP_Distribution_Version__c
                                            where ZVP_Sales_Line_Header__c in :slhIds ] ){
            ver.ZVP_Pending_Delete__c = true;
            verUpd.add(ver);
            }

        System.debug('SLH in 0 Qty Ver Upds:' +  verUpd);
        update verUpd;  // Set to Pending Delete to all Versions
        
        /*
        List<ZVP_Job_NTA_Selection__c> dist = [Select id , name, ZVP_Pending_Delete__c,ZVP_Distribution_Type__c,
                ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c   from ZVP_Job_NTA_Selection__c
        where  ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c  in :slhIds] ;

        List<ZVP_Distribution_Version__c> ver = [select Id, Name, ZVP_Bulk_Quantity__c ,ZVP_Pending_Bulk_Quantity__c,
                                                ZVP_Sales_Line_Header__c
                                            from ZVP_Distribution_Version__c
                                            where ZVP_Sales_Line_Header__c in :slhIds ];
        // Set Print Dist Qty to 0 and Remove Dist
        for ( SObject s: lstQls0) {
            SBQQ__QuoteLine__c ql = (SBQQ__QuoteLine__c) s;
            ql.ZVP_Print_Dist_Qty__c = 0;

            if (ql.ZVP_Distribution_Type__c == 'Local' || ql.ZVP_Distribution_Type__c == 'Outbound' ) {
                // Set Pending Delete or Delete Line as Quote Type

               // SBQQ__Quote__c qt = mapQt.get(ql.SBQQ__Quote__c);
                for (ZVP_Job_NTA_Selection__c d : dist) {
                    if ( d.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c <> ql.ZVP_Parent_Sales_Line_Header__c)
                        continue;
                    if ( d.ZVP_Distribution_Type__c <> ql.ZVP_Distribution_Type__c)
                        continue;

                    if (  ql.ZVP_Quote_Line_Type__c == 'New' || ql.ZVP_Quote_Line_Type__c == 'Renewal' ) {
                        distDel.add(d);
                    } else {
                        d.ZVP_Pending_Delete__c = true;
                        distUpd.add(d);
                    }
                }   // For Dist
            }
        }   // For Qls



        if ( distUpd.size() > 0)
            Update distUpd;   // Update Dist Lines
        if ( distDel.size() > 0)
            delete distDel;   // Delete Dist Lines
        if (verUpd.size() > 0)  // Bulk Updates
            update verUpd;
            */

    }
    
 
    ////---------------------------------------------------------------------------------------------/////////////
    private void CheckValuesAgainstSalesAttributes(Map<Id, SObject> newMap, Map<Id, SObject> oldMap){
        System.debug('CheckValuesAgainstSalesAttributes(): ');

        
        Set<Id> newIds = newMap.keySet();
        // if save is not from Sales Attribute screen, evaluate lines for Sales Promo overrides   
        if(SaveFromSalesAttributes == null || !SaveFromSalesAttributes){

            for(Id newId : newIds){
                SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c)oldMap.get(newId);
                SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c)newMap.get(newId);

                // Set Promo Back to Old Value
                newLine.ZVP_Sales_Promo__c = oldLine.ZVP_Sales_Promo__c;
                
            }
        }
    }

     ////---------------------------------------------------------------------------------------------/////////////
/*     
    private void SetAdRequestLookup(List<SBQQ__QuoteLine__c> qtLines, Map<Id, SObject> newMap, Map<Id, SObject> oldMap){
        System.debug('SetAdRequestLookup(): ');

        Set<Id> newIds = newMap.keySet();

        //Map<Id, SBQQ__Quote__c> mapQts = New Map<Id, SBQQ__Quote__c>();
        Set<Id> acctIds = new Set<Id>();

        for(Id newId : newIds){
            SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c)oldMap.get(newId);
            SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c)newMap.get(newId);
            if ( oldLine.ZVP_Ad_Request_Case_Num_Entry__c == newLine.ZVP_Ad_Request_Case_Num_Entry__c) continue;
            if ( newLine.ZVP_Ad_Request_Case_Num_Entry__c == null ) {
                newLine.ZVP_Ad_Request__c = null;
                continue;
            }
            acctIds.add(newLine.ZVP_Account_Id__c );
        }
        if ( acctIds.size() == 0) Return;

        Map<String,Case> mapAdReqs = new Map<String,Case>();
        for ( Case c: [Select Id, CaseNumber, AccountId from Case where AccountId in :acctIds 
                        and ZVP_Record_Type__c = 'AD Request Parent']){
            mapAdReqs.put((String) c.CaseNumber, c);
        }
                            
            for(Id newId : newIds){
                SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c)oldMap.get(newId);
                SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c)newMap.get(newId);
                if ( oldLine.ZVP_Ad_Request_Case_Num_Entry__c == newLine.ZVP_Ad_Request_Case_Num_Entry__c) continue;
                if ( newLine.ZVP_Ad_Request_Case_Num_Entry__c == null ) {
                    newLine.ZVP_Ad_Request__c = null;
                    continue;
                }
                String formatedCaseNum = ('00000' + newLine.ZVP_Ad_Request_Case_Num_Entry__c ).right(8);
                //List<Case> lstCase = [Select Id, CaseNumber, AccountId from Case where CaseNumber = :formatedCaseNum 
                //            and ZVP_Record_Type__c  = 'AD Request'];
                case adReqCase = mapAdReqs.get(formatedCaseNum);
                if (adReqCase == null){
                    newLine.adderror('Invalid Ad Request Parent Case or Case is NOT belongs to Quote\'s Account. Assign Correct Ad Request Parent Case.:' + newLine.ZVP_Ad_Request_Case_Num_Entry__c);
                    continue;
                }

                if ( adReqCase.AccountId != newLine.ZVP_Account_Id__c){
                    newLine.adderror(newLine.ZVP_Ad_Request_Case_Num_Entry__c + ' Case is NOT belongs to Quote\'s Account. Assign Correct Ad Request Parent Case.');
                    continue;
                }
                

                newLine.ZVP_Ad_Request_Case_Num_Entry__c = adReqCase.CaseNumber;
                newLine.ZVP_Ad_Request__c = adReqCase.Id;
            }
            
    }
*/
    
     ////---------------------------------------------------------------------------------------------/////////////
    private void SetDataRequestLookup(List<SBQQ__QuoteLine__c> qtLines, Map<Id, SObject> newMap, Map<Id, SObject> oldMap){
        System.debug('SetDataRequestLookup(): ');

        Set<Id> newIds = newMap.keySet();

        //Map<Id, SBQQ__Quote__c> mapQts = New Map<Id, SBQQ__Quote__c>();
        Set<Id> acctIds = new Set<Id>();
        for(Id newId : newIds){
            SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c)oldMap.get(newId);
            SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c)newMap.get(newId);
            if ( oldLine.ZVP_Data_Request_Case_Num_Entry__c == newLine.ZVP_Data_Request_Case_Num_Entry__c) continue;
            if ( newLine.ZVP_Data_Request_Case_Num_Entry__c == null ) {
                newLine.ZVP_List_Request__c = null;
                continue;
            }
            acctIds.add(newLine.ZVP_Account_Id__c);
        }
        if ( acctIds.size() == 0)   return;

        Map<String,ZVP_List_Request__c> mapDataReqs = new Map<String,ZVP_List_Request__c>();
        for ( ZVP_List_Request__c lr: [select Id, Name, ZVP_Franchise_Name__c, toLabel(ZVP_List_Request_Status__c), RecordType.Name, toLabel(ZVP_List_Type__c), ZVP_LDS_Contact_Assigned_to_List_Request__r.Name, ZVP_Date_Created__c, ZVP_Order_Placed__c, CreatedDate, ZVP_Subject__c
                        from ZVP_List_Request__c where ZVP_Account__c in :acctIds]){
            mapDataReqs.put(lr.Name, lr);
        }
                            
            for(Id newId : newIds){
                SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c)oldMap.get(newId);
                SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c)newMap.get(newId);
                if ( oldLine.ZVP_Data_Request_Case_Num_Entry__c == newLine.ZVP_Data_Request_Case_Num_Entry__c) continue;
                if ( newLine.ZVP_Data_Request_Case_Num_Entry__c == null ) {
                    newLine.ZVP_List_Request__c = null;
                    continue;
                }
                String formatedDr = newLine.ZVP_Data_Request_Case_Num_Entry__c;
                formatedDr = formatedDr.replace('DR', '');      // Just Find Number
                formatedDr = 'DR' + ('00000' + formatedDr ).right(8);
            
                ZVP_List_Request__c dataReq = mapDataReqs.get(formatedDr);
                if (dataReq == null){
                    newLine.adderror('Invalid Data Request or DR is NOT belongs to Quote\'s Account. Assign Correct Data Request :' + newLine.ZVP_Data_Request_Case_Num_Entry__c);
                    continue;
                }

                

                newLine.ZVP_Data_Request_Case_Num_Entry__c = dataReq.Name;
                newLine.ZVP_List_Request__c = dataReq.Id;
            }
            
    }
////---------------------------------------------------------------------------------------------/////////////
    private void CheckValuesAgainstDistribution(Map<Id, SObject> newMap, Map<Id, SObject> oldMap){
        System.debug('SaveFromDistribution(): ');
        //System.debug('newMap: ' + JSON.serialize(newMap));
        //System.debug('oldMap: ' + JSON.serialize(oldMap));
        
        Set<Id> newIds = newMap.keySet();
        // if save is not from distribution screen, evaluate lines for date overrides   
        if(SaveFromDistribution == null || !SaveFromDistribution){

            for(Id newId : newIds){
                SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c)oldMap.get(newId);
                SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c)newMap.get(newId);
                
                // Set print dist quantity
                newLine.ZVP_Print_Dist_Qty__c = oldLine.ZVP_Print_Dist_Qty__c;
                
                // If dates from distribution are not null, override the start/end dates to the previous dates from distribution
                if(oldLine.ZVP_StartDateFromDistribution__c != null){    
                    newLine.SBQQ__StartDate__c = oldLine.ZVP_StartDateFromDistribution__c;
                }
                
                if(oldLine.ZVP_EndDateFromDistribution__c != null){
                    newLine.SBQQ__EndDate__c = oldLine.ZVP_EndDateFromDistribution__c;
                }               
                
                // set the new date from distribution from the previous date from distribution
                newLine.ZVP_StartDateFromDistribution__c = oldLine.ZVP_StartDateFromDistribution__c;
                newLine.ZVP_EndDateFromDistribution__c = oldLine.ZVP_EndDateFromDistribution__c;

                if ( newLine.SBQQ__Quantity__c == 0){   // New Qty Seto to Zero
                    newLine.ZVP_Print_Dist_Qty__c = 0;
                    newLine.ZVP_StartDateFromDistribution__c = null;
                    newLine.ZVP_EndDateFromDistribution__c = null;
                }
                
            }
        }
        else {  // Save from Dist
            for(Id newId : newIds){
                SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c)oldMap.get(newId);
                SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c)newMap.get(newId);
                newLine.ZVP_Dist_Review_Required__c = false;
                // Update Dist Qty to QLE Line Qty for Loc/Outbound If Disty Qty > 0 to Align Dist with QLE
                if ( newLine.ZVP_Print_Dist_Qty__c > 0 && 
                    ( newLine.ZVP_Distribution_Type__c == 'Local' || newLine.ZVP_Distribution_Type__c == 'Outbound' ) &&
                    newLine.SBQQ__EffectiveQuantity__c != 0) {
                    newLine.SBQQ__Quantity__c = newLine.ZVP_Print_Dist_Qty__c / newLine.ZVP_Quantity_Increments__c ;
                }
                /*
                // For Clipper Outbounds For Non-Amendment Lines Replace Qty with Dist Qty
                
                if ( newLine.SBQQ__ProductCode__c.startsWith('CL-') && 
                    newLine.ZVP_Distribution_Type__c == 'Outbound' &&
                    newLine.SBQQ__EffectiveQuantity__c != 0) {
                    newLine.SBQQ__Quantity__c = newLine.ZVP_Print_Dist_Qty__c / newLine.ZVP_Quantity_Increments__c ;
                }
                    */
            }
        }
            
    }
////---------------------------------------------------------------------------------------------/////////////
private static void Create_SLH_For_Bundle(List<SBQQ__QuoteLine__c> qtLines, Map<Id, SObject> newMap){
    Set<Id> qlIds = New Set<ID>();
    
    // Prepare QL Ids for Bundles that are Desoto or SLH Needed
    for ( SBQQ__QuoteLine__c ql: qtLines){
        if ( ql.ZVP_is_Desoto_Scenario_Req__c == true  && ql.SBQQ__RequiredBy__c != null ){
                qlIds.add(ql.SBQQ__RequiredBy__c);      // Desoto Parent Quote Line Bundle
        }
        if ( ql.SBQQ__ProductFamily__c.contains('Print') && ql.ZVP_Line_Needs_Sales_Line_Header__c  == true && ql.ZVP_Sales_Line_Header__c == null){
            qlIds.add(ql.id);                           // Dist Print Quote Line Bundle
        }
    }
    system.debug('Create SLH Bundles:' + qlIds);
    if ( qlIds.size() == 0)   return; // No SLH Bundles
 /*   
    if ( !Test.isRunningTest() ) {
        createSLH_now( qlIds);  // Non Test Run Immediately
        }
    else {
        createSLH( qlIds);      // Run Test class as Future to Reduce SOQL Limits
        }
     */   
    createSLH_now( qlIds);
    }

@future
public static void createSLH(Set<Id> qlIds) {
    createSLH_now( qlIds);
}
   
public static void createSLH_now(Set<Id> qlIds) {
     
   // Read QL with Required did not Have SLH and either Desoto or Need SLH
    List<SBQQ__QuoteLine__c> lstqlUpdates = [ select Id, name, ZVP_is_Desoto_Scenario_Req__c, ZVP_Line_Needs_Sales_Line_Header__c  ,
                                SBQQ__StartDate__c ,SBQQ__EffectiveStartDate__c,
                        ZVP_Franchise_Id__c,ZVP_Account_Name__c,
                        ZVP_Sales_Line_Header__c
                    from SBQQ__QuoteLine__c 
                        where id in :qlIds
                        and ZVP_Sales_Line_Header__c  = Null];

    system.debug('SLH Bundles Update:' + lstqlUpdates);
    if ( lstqlUpdates.size() == 0) Return;  // No Bundles w/o SLH



    List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert = new List<ZVP_Sales_Line_Header__c>(); 

    for(SBQQ__QuoteLine__c quoteLine : lstqlUpdates) {

                Date startDate = quoteLine.SBQQ__EffectiveStartDate__c;
                Datetime dt = datetime.newInstance(startDate.year(), startDate.month(),startDate.day());                
                string slhType;
               // if ( quoteLine.ZVP_is_Desoto_Scenario_Req__c == true) slhType = 'Desoto';

                salesLineHeadersToInsert.add(new ZVP_Sales_Line_Header__c(
                    ZVP_Franchise__c = quoteLine.ZVP_Franchise_Id__c,
                    ZVP_Short_Name__c = quoteLine.ZVP_Account_Name__c + ' - ' + dt.format('MMMMM') + ' - ' + dt.format('YYYY'),
                    ZVP_Type__c = slhType
                ));
            }
        if(salesLineHeadersToInsert.size() > 0) {
            insert salesLineHeadersToInsert;
            for(Integer i = 0; i < lstqlUpdates.size(); i++) {
                lstqlUpdates[i].ZVP_Sales_Line_Header__c = salesLineHeadersToInsert[i].Id;
            }
            update lstqlUpdates;    // Update SLH 
        }       // New SLH

}

    
////---------------------------------------------------------------------------------------------/////////////
    private void maintain_dist_junctionObject_ql(Map<Id, SObject> newMap){
//
        // This methos will Find all NTA Selection and QL Combinations and Insert to Dist JCT Object
        // This Data is Replacation but this Junction will help to run reports and Quick SOQL

     //   if ( maintain_dist_junctionObject_ql_hasRun == true ) return;  // Already Ran
     //   maintain_dist_junctionObject_ql_hasRun = true;

        List<ZVP_Distribution_QL_Junction__c> lstdistJct = new List<ZVP_Distribution_QL_Junction__c>();
        Map<Id,SBQQ__QuoteLine__c> mapSLHQL = new Map<Id,SBQQ__QuoteLine__c>();
        Set<Id> slhIds = new Set<Id>();

        for(Id newId : newMap.keySet()) {
           // SBQQ__QuoteLine__c oldLine = (SBQQ__QuoteLine__c) oldMap.get(newId);
            SBQQ__QuoteLine__c newLine = (SBQQ__QuoteLine__c) newMap.get(newId);
            // Skip Digtal, Not Change, Change to Blank
            if ( newLine.SBQQ__ProductFamily__c.contains('Digital') ||
               //  oldLine.ZVP_Sales_Line_Header__c == newLine.ZVP_Sales_Line_Header__c ||
                 newLine.ZVP_Sales_Line_Header__c == null )
                continue;       // Not Valid Line to Process

                slhIds.add(newLine.ZVP_Sales_Line_Header__c);
                mapSLHQL.put(newLine.ZVP_Sales_Line_Header__c, newLine);
            }   // For all QL
        system.debug('mapSLHQL:' + mapSLHQL );
        if ( slhIds.size() == 0) return;          // No SLH Updates

        List<ZVP_Job_NTA_Selection__c> NtaSelections = [select id, name, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
                                    from ZVP_Job_NTA_Selection__c
                                where  ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c in :slhIds];
        for (ZVP_Job_NTA_Selection__c ntasel : NtaSelections){
            SBQQ__QuoteLine__c ql = mapSLHQL.get(ntasel.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c);
            if ( ql == null ) continue;
            ZVP_Distribution_QL_Junction__c dj = new ZVP_Distribution_QL_Junction__c();
            dj.ZVP_Job_NTA_Selection__c = ntasel.id;
            dj.ZVP_Quote_Line__c = ql.id;
            lstdistJct.add(dj);
            system.debug('Tgr QL Name:' + ql.name);
        }

        if ( lstdistJct.size() > 0 )
            insert lstdistJct;

        }       // Maintain Dist Jct QL


////---------------------------------------------------------------------------------------------/////////////

////---------------------------------------------------------------------------------------------/////////////
/*
    private void OverrideDateAndSLHUpdates(){
        List<SBQQ__QuoteLine__c> renewedQuoteLines = CPQ_Utils.findRecsWithMatchingValue(Trigger.new, 'ZVP_Quote_Line_Type__c', 'Renewal');
        for(SBQQ__QuoteLine__c newQl : renewedQuoteLines){
            SBQQ__QuoteLine__c oldQl = (SBQQ__QuoteLine__c)Trigger.oldMap.get(newQl.Id);
            newQl.SBQQ__StartDate__c = oldQl.SBQQ__StartDate__c;
            newQl.ZVP_Sales_Line_Header__c = oldQl.ZVP_Sales_Line_Header__c;
        }
    }
*/


//------------------------------------------------------------------------------------------------------------//
    public static void prevent_QuoteLine_Delete(List<SBQQ__QuoteLine__c> lstOld){
        // Raise an Error When Deleting Quote Line of Accepted Quote
        Set<Id> qIds = CPQ_Utils.getIdSetFromList(lstOld,'SBQQ__Quote__c');
        Map<Id,SBQQ__Quote__c> MmapQt = new Map<Id,SBQQ__Quote__c> ( [Select  Id, Name, SBQQ__Status__c from
                SBQQ__Quote__c where Id in :qIds ]);

        for (SBQQ__QuoteLine__c delQl : lstOld) {
            if ( MmapQt.get(delQl.SBQQ__Quote__c).SBQQ__Status__c == 'Accepted' ){
                delQl.adderror( 'Not allowed to Delete Quote Lines of an Accepted Quote.');
            }
        }
    }

////---------------------------------------------------------------------------------------------/////////////
/*
    @future
    public static void delete_QL_AssetswithoutParents(Set<Id> qlIds ) {
        List<SBQQ__QuoteLine__c> delQls = [Select Id , Name from SBQQ__QuoteLine__c
                                        where id in :qlIds
                                        and  SBQQ__Quote__r.SBQQ__Type__c = 'Amendment'];
        if ( delQls.size() > 0){
            system.debug('Amendment QL Assets without Parents' + delQls);
            delete delQls;
        }


    }
*/



////---------------------------------------------------------------------------------------------/////////////
public static void AutocreateDefaultLoc(List<SBQQ__QuoteLine__c> lstQL) {
    Set<Id> acctIds = new Set<Id>();
    Set<Id> acctstoProcess = new Set<Id>();

    if ( create_Default_locs_ql_hasRun == true) return; // Skip Already Ran
    acctIds = CPQ_Utils.getIdSetFromList(lstQL, 'ZVP_Account_Id__c');

    /*
    // Find any Clipper Budle Top Lines exists
    for ( SObject so: lstQL) {
        SBQQ__QuoteLine__c ql = (SBQQ__QuoteLine__c) so;
        if ( ql.SBQQ__RequiredBy__c == null && ql.SBQQ__ProductCode__c.contains('CL-')){ // Any Clipper Sale
        
            acctIds.add(ql.ZVP_Account_Id__c);
        }
    }   // QLs
       */
    // Check if any Associated Locations for the Account , If No Locations the Create new
    if ( acctIds.size() > 0){
        for ( Account a: [select Id, Name , ( select id from  AssociatedLocations ) from Account
                        where id in :acctIds
                        and ZVP_Franchise_s_Status__c = 'Owned & Operated'] ){
            if ( a.AssociatedLocations.size() == 0){
                acctstoProcess.add(a.id);
            }
        }
    }
    if ( acctstoProcess.size() > 0 ){
        create_Default_locs_ql_hasRun = true;       // Set as Run
        if ( Util.isAsyncProcess()){
            createDefaultLoc_now( acctstoProcess);
            }
        else {
            createDefaultLoc( acctstoProcess);
            }
    }
    
}

@future 
public static void createDefaultLoc(Set<Id> acctIds) {

        createDefaultLoc_now(acctIds) ;
}
public static void createDefaultLoc_now(Set<Id> acctIds) {
    // Create a Default Location for these Accounts

     system.debug('createDefaultLoc_now:' + acctIds);

     //create locations
        list<Schema.Location> locLst = new list<Schema.Location>();
        list<Schema.Address> addList = new list<Schema.Address>();
        list<AssociatedLocation> asLocLst = new list<AssociatedLocation>();
        List<Account> lstActs = new List<Account>();
        List<Account> lstActsUpd = new List<Account>();
        List<Account> lstActsAll = [Select Id, Name,OwnerId, BillingStreet, BillingCity, BillingState,  BillingPostalCode, BillingCountry ,
                ZVP_is_Valid_Address__c ,
                ShippingStreet, ShippingCity, ShippingState,  ShippingPostalCode, ShippingCountry 
                //, ZVP_Number_of_Clipper_Quotes__c 
                , ( select id from  AssociatedLocations ) 
            from Account where id in :acctIds
            and ZVP_Franchise_s_Status__c = 'Owned & Operated'];
        for ( Account a: lstActsAll){
            if ( a.AssociatedLocations.size() > 0 ) Continue;   // Skip Already have Locations
            String Street = ( a.ShippingStreet == null ) ?  a.BillingStreet : a.ShippingStreet;
            String country = ( a.ShippingCountry == null ) ?  a.BillingCountry : a.ShippingCountry;
            if ( Street == null)    Continue;           // Skip if no Billing/Shipping Address
            if ( country != 'US' )  continue;           // Skip for Non-US Address 
            if ( a.ZVP_is_Valid_Address__c  == false )   continue;       // Skip for Invalid Address
            lstActs.add(a);
            
           // if ( a.ZVP_Number_of_Clipper_Quotes__c == null || a.ZVP_Number_of_Clipper_Quotes__c == 0 ) {
           //     a.ZVP_Number_of_Clipper_Quotes__c = 1;      // Set 1st Clipper QT Count
           //     lstActsUpd.add(a);
           // }
                
            }
        if ( lstActs.size() == 0)   return;     // No Accts to Process
        
       // if ( lstActsUpd.size() > 0 ) update lstActsUpd;

        // Create a Location for Each Account
        for ( Account a: lstActs){

            Schema.Location loc = new Schema.Location();
            Loc.OwnerId = a.OwnerId;
            loc.Name = a.Name + '-Loc';
            loc.LocationType = 'Store';
            loc.ZVP_Status__c = 'Active';
            loc.ZVP_Auto_Create__c = true;      //  Location Created Automatically 
            locLst.add(loc);

        }
        insert locLst;  // Insert Locations first
         system.debug('Locations Inserted:' + locLst);
        // Create Address and Assign to Location
        Integer k = 0;
        for ( Account a: lstActs){
            Schema.Address ads = new Schema.Address();
            ads.LocationType = 'Store';
            ads.Street = ( a.ShippingStreet == null ) ?  a.BillingStreet : a.ShippingStreet;
            ads.City = ( a.ShippingCity == null ) ?  a.BillingCity : a.ShippingCity;
            ads.State = ( a.ShippingState == null ) ?  a.BillingState : a.ShippingState;
            // Zip/Postal keep only first 5 numeric digits - CP -10/1 - 335.24. Interface error related to State field not in correct format
            String sourcePostalCode = (a.ShippingPostalCode == null) ? a.BillingPostalCode : a.ShippingPostalCode;
            if (sourcePostalCode != null) {
                //  first 5 digits and remove non numreric
                String numericZip = sourcePostalCode.replaceAll('[^0-9]', '');
                String truncatedZip = (numericZip.length() > 5) ? numericZip.substring(0, 5) : numericZip;
                ads.PostalCode = truncatedZip;
            }
            ads.Country = ( a.ShippingCountry == null ) ?  a.BillingCountry : a.ShippingCountry;
            ads.ParentId = locLst[k].Id;    // Link to Loc
            addList.add(ads);
            k++;
        }

        
        insert addList;     // Insert Address
        system.debug('Addresses Inserted:' + addList);

        // Now Update the Link to Address and Insert Associated Locations 
        integer j = 0;
        for ( Account a: lstActs){
            locLst[j].VisitorAddressId = addList[j].Id; // Link to Address

            AssociatedLocation asLoc = new AssociatedLocation();
            asLoc.ParentRecordId = a.Id;
            asLoc.LocationId = locLst[j].Id;
            asLocLst.add(asLoc);

            j++;
        }
        insert asLocLst;    // Link Acct->Location
        system.debug('Associated Locations Inserted:' + asLocLst);

        update locLst;  // Link Loc -> Address
        system.debug('Locations Updated:' + locLst);
        

}   // Add Default Locations

////---------------------------------------------------------------------------------------------/////////////
@future 
public static void PostAmendtmentProcess(Set<Id> amendedQuoteIds) {

    if ( !Test.isRunningTest()) // Not Test Class
        Util.wait(30000);    // Wait 30 Secs before read, So Update Of QL Data Finish by Amendment so you get Required by Values

    PostAmendtmentProcess_now(amendedQuoteIds) ;
}
public static void PostAmendtmentProcess_now(Set<Id> amendedQuoteIds) {
// Post Amendment Proces will Update the Dist Qty , Dist Dates from Same SLH/Dist Data
// This Step will Clear Post Process Flag , so Quote will NOT in lock mode

    List<SBQQ__Quote__c> amendQuotes = [ select id, Name, ZVP_Post_Process_Progress__c,
                                            ZVP_Run_Calculator_Now__c,SBQQ__Status__c,
                                            SBQQ__PriceBook__c,
                                            SBQQ__Account__r.ZVP_Franchise__c,
                                            ZVP_Sales_Campaign__c
                            from SBQQ__Quote__c
                            where id in :amendedQuoteIds];
    
    List<SBQQ__QuoteLine__c> surchargeQuoteLines = New List<SBQQ__QuoteLine__c> ();
    // Amendment Process will Copy the Values from Previous SLH to QL  
    List<SBQQ__QuoteLine__c> amendedQuoteLines = [
        SELECT Id, Name, SBQQ__Number__c, ZVP_Distribution_Type__c,SBQQ__ProductCode__c, SBQQ__ProductFamily__c,
        ZVP_Sales_Line_Header__c, SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
        ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c,
        ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c,
        ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c, 
        ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,SBQQ__RequiredBy__r.SBQQ__StartDate__c,
        SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c, SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c,
        SBQQ__UpgradedSubscription__r.SBQQ__QuoteLine__r.ZVP_Bundle_Deal_Name__c,
        SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__StartDate__c,   SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__EndDate__c,
        SBQQ__UpgradedSubscription__c, SBQQ__RequiredBy__r.SBQQ__UpgradedSubscription__c,
        SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__UpgradedSubscription__c,
        SBQQ__UpgradedAsset__c  , SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c,
        SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c, 
        SBQQ__UpgradedAsset__r.SBQQ__RequiredBySubscription__c ,
        ZVP_Franchise_Id__c, ZVP_Account_Name__c, 
        ZVP_Line_Needs_Sales_Line_Header__c ,
        SBQQ__UpgradedAsset__r.SBQQ__ListPrice__c, 
        SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c,
        SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__r.ZVP_Sales_Campaign__c,
        SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__r.ZVP_Location_Based_Deal__c, 
        SBQQ__UpgradedSubscription__r.SBQQ__OriginalQuoteLine__r.ZVP_Include_Markup_Down_Commissions__c,
        SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Include_Markup_Down_Commissions__c,
        ZVP_Discount_Promotion__c
        FROM SBQQ__QuoteLine__c
        WHERE SBQQ__Quote__c IN :amendedQuoteIds
    ];

    
    
    System.debug('amendedQuoteLines: ' + amendedQuoteLines);
    Map<Id,String> LatestDealNames = New Map<Id,String>(); 
    String Previous_TandBDesc;
    Id Previous_SalesCampaign;
    Boolean Previous_Location_Based_Deal = true;
    for ( SBQQ__QuoteLine__c quoteLine:amendedQuoteLines ) {
        // Collect Deal Names From Latest QL of Amended Assets
        if (quoteLine.SBQQ__UpgradedAsset__c <> null ){
            
            Previous_Location_Based_Deal = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__r.ZVP_Location_Based_Deal__c;
            Previous_SalesCampaign = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__r.ZVP_Sales_Campaign__c;
            LatestDealNames.put(quoteLine.SBQQ__UpgradedAsset__r.SBQQ__RequiredBySubscription__c, quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c );
            if (quoteLine.SBQQ__ProductCode__c == 'TradeBarter' )
                Previous_TandBDesc = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c;
        if ( quoteLine.SBQQ__RequiredBy__c <> null){    // Parent Subscription Get the Same Deal Name
                LatestDealNames.put(quoteLine.SBQQ__RequiredBy__r.SBQQ__UpgradedSubscription__c, quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c );
            }
        if ( quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null){    // Parent Subscription Get the Same Deal Name
                LatestDealNames.put(quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__UpgradedSubscription__c, quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c );
            }        
        }   // Asset
    }   // QL

    for(SBQQ__QuoteLine__c quoteLine : amendedQuoteLines) {
        try {
            // Local / Outbound
            if(quoteLine.ZVP_Distribution_Type__c == 'Local') {
                quoteLine.ZVP_Print_Dist_Qty__c = quoteLine.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c;

            } if(quoteLine.ZVP_Distribution_Type__c == 'Outbound') {
                quoteLine.ZVP_Print_Dist_Qty__c = quoteLine.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c;

            }
            else if(quoteLine.ZVP_Sales_Line_Header__c != null && quoteLine.SBQQ__ProductFamily__c.contains('Print')) {

                    quoteLine.ZVP_Print_Dist_Qty__c = quoteLine.ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c;
            }

            // Assign Start Dates and include mark up/down from Previous Sub/Asset
            if (quoteLine.SBQQ__UpgradedSubscription__c <> null){
                quoteLine.SBQQ__StartDate__c = quoteLine.SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c;
                quoteLine.SBQQ__EndDate__c = quoteLine.SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c;
                quoteLine.ZVP_Bundle_Deal_Name__c = quoteLine.SBQQ__UpgradedSubscription__r.SBQQ__QuoteLine__r.ZVP_Bundle_Deal_Name__c;
                quoteLine.ZVP_Include_Markup_Down_Commissions__c = quoteLine.SBQQ__UpgradedSubscription__r.SBQQ__OriginalQuoteLine__r.ZVP_Include_Markup_Down_Commissions__c;
            }
            else {
                quoteLine.SBQQ__StartDate__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__StartDate__c;
                quoteLine.SBQQ__EndDate__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.SBQQ__EndDate__c;
                quoteLine.ZVP_Include_Markup_Down_Commissions__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Include_Markup_Down_Commissions__c;
            }
    // Copy List Price for Amendment Lines (Plus One Postage) from Original Asset Line
    // This is Temporary Fix till SF Solve the Issue
    // Commented becuase we Open This Product is Editable
    /*
            if ( quoteLine.SBQQ__ProductCode__c == 'DAP44-C_Postage'){
                quoteLine.SBQQ__ListPrice__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__ListPrice__c;
            }
       */     

        } catch(Exception ex) {
            System.debug('Error setting print dist quantity - defaulting to 0:' + ex);
            quoteLine.ZVP_Print_Dist_Qty__c = 0;
        }

        if ( quoteLine.SBQQ__RequiredBy__c == null){        // Only Parent Line Copy Deal Name
            quoteLine.ZVP_Bundle_Deal_Name__c = LatestDealNames.get(quoteLine.SBQQ__UpgradedSubscription__c);
        }

        
    }   // QL

    
    SBQQ__Quote__c quote = amendQuotes[0];

    


    
    System.debug('amendedQuoteLines: ' + amendedQuoteLines);

    QuoteLineTriggerHandler.SaveFromDistribution = true;
    SBQQ.TriggerControl.disable();
        if ( surchargeQuoteLines.size() > 0) insert surchargeQuoteLines;
        update amendedQuoteLines;
        
    SBQQ.TriggerControl.enable();
    QuoteLineTriggerHandler.SaveFromDistribution = false;

    // Add Surcharge Lines, if Missing 
    List<SBQQ__QuoteLine__c> lstQuoteLines = [
        SELECT Id, Name, SBQQ__Number__c, ZVP_Distribution_Type__c,SBQQ__ProductCode__c, SBQQ__ProductFamily__c,
        ZVP_Sales_Line_Header__c, SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
        ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c,
        ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c,
        ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c, ZVP_Rate_Card_Franchise_Num__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c,
        SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c, 
        ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,SBQQ__RequiredBy__r.SBQQ__StartDate__c,
      //  SBQQ__UpgradedSubscription__r.SBQQ__StartDate__c, SBQQ__UpgradedSubscription__r.SBQQ__EndDate__c,
      //  SBQQ__UpgradedAsset__r.ZVP_Latest_QL_Start_Date__c, SBQQ__UpgradedAsset__r.ZVP_Latest_QL_End_Date__c,
        SBQQ__UpgradedAsset__r.SBQQ__ListPrice__c, 
        SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c
        FROM SBQQ__QuoteLine__c
        WHERE SBQQ__Quote__c IN :amendedQuoteIds
    ];

    // Add Surcharge Lines if Not Exists
    //surchargeQuoteLines = add_surcharge(quote, lstQuoteLines );
    surchargeQuoteLines = add_missProdCode(quote, lstQuoteLines, 'Surcharge' );
    if ( surchargeQuoteLines.size() > 0){
        SBQQ.TriggerControl.disable();
            insert surchargeQuoteLines;
        SBQQ.TriggerControl.enable();
    } 




    // Set the Post Process flag Off so the Quote can be Usable by User
        for ( SBQQ__Quote__c qt: amendQuotes){
            qt.ZVP_Post_Process_Progress__c = false;
            qt.ZVP_Run_Calculator_Now__c = true;
            qt.ZVP_Location_Based_Deal__c = Previous_Location_Based_Deal;
            if ( Previous_TandBDesc <> null)    // Assign Trade and Barter Desc from Previous Latest QT
                qt.ZVP_Trade_and_Barter_Description__c = Previous_TandBDesc;
            if ( Previous_SalesCampaign <> null)    // Assign Sales Campaign from Previous Latest QT
                qt.ZVP_Sales_Campaign__c = Previous_SalesCampaign;
                
    }  // QT
    update amendQuotes;

}


Public static List<SBQQ__QuoteLine__c> add_missProdCode( SBQQ__Quote__c quote, List<SBQQ__QuoteLine__c> lstQl, String missProdCode){
    // Now for Each Parent Id for Missing missProdCode Add missProdCode Line
    Set<Id> LocObParentIds = new Set<Id>();
    Map<Id,SBQQ__QuoteLine__c> mapQL = new Map<Id,SBQQ__QuoteLine__c>();
    List<SBQQ__QuoteLine__c> missProdQuoteLines = New List<SBQQ__QuoteLine__c> ();
    Map<Id,List<SBQQ__QuoteLine__c>> mapChildLines = new Map<Id,List<SBQQ__QuoteLine__c>>();

    if ( quote.SBQQ__Status__c == 'Accepted') return missProdQuoteLines;    // Skip on Accepted Quotes

    //Id FranId = quote.SBQQ__Account__r.ZVP_Franchise__c;
    string franNum = lstQl[0].ZVP_Rate_Card_Franchise_Num__c;

    

    // Find Max Line Number for Each Parent
    Map<Id,Decimal> mapMaxQLNum = new Map<Id,Decimal>();
    AggregateResult[] results = [select   SBQQ__RequiredBy__c ReqById, 
        max(SBQQ__Number__c) MaxNumber
        from SBQQ__QuoteLine__c
        where SBQQ__Quote__c = :quote.id
        and SBQQ__RequiredBy__c <> null
        group by SBQQ__RequiredBy__c];
        for (AggregateResult result : results) {
            Id ReqById = (Id) result.get('ReqById');
            Decimal MaxNumber = (Decimal) result.get('MaxNumber');
            mapMaxQLNum.put(ReqById,MaxNumber);
        }

// First Find the Parent IDs for Loc/Outbound
    Date missProdStartDate = date.newInstance(2022, 1, 12); //only auto add missProd in amendments and renewals this date and forward
    for(SBQQ__QuoteLine__c quoteLine : lstQl) {
            mapQL.put(quoteLine.id, quoteLine);
            List<SBQQ__QuoteLine__c> qlSubLines = New List<SBQQ__QuoteLine__c>();
            if ( mapChildLines.get(quoteLine.SBQQ__RequiredBy__c) != null){
                qlSubLines = mapChildLines.get(quoteLine.SBQQ__RequiredBy__c);
            }
            // Local / Outbound
            
            if(quoteLine.ZVP_Distribution_Type__c == 'Local' && missProdStartDate <= quoteLine.SBQQ__RequiredBy__r.SBQQ__StartDate__c ) {
                LocObParentIds.add(quoteLine.SBQQ__RequiredBy__c);
                qlSubLines.add(quoteLine);
                mapChildLines.put(quoteLine.SBQQ__RequiredBy__c,qlSubLines );
            } if(quoteLine.ZVP_Distribution_Type__c == 'Outbound' && missProdStartDate <= quoteLine.SBQQ__RequiredBy__r.SBQQ__StartDate__c) {
                LocObParentIds.add(quoteLine.SBQQ__RequiredBy__c);
                qlSubLines.add(quoteLine);
                mapChildLines.put(quoteLine.SBQQ__RequiredBy__c,qlSubLines );
            }

            
        }
//Remove Parent Id from Set If missProd Product Exists in a Bundle
    
    for(SBQQ__QuoteLine__c quoteLine : lstQl) {
        if(quoteLine.SBQQ__ProductCode__c == missProdCode) {
        LocObParentIds.remove(quoteLine.SBQQ__RequiredBy__c);
    }
    } // QL

    if ( LocObParentIds.size() == 0 ) return missProdQuoteLines;   // No missProds to add

   // Map<String,List<Sobject>> mapSubLines = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstQl, 'SBQQ__RequiredBy__c' );

    Id PrbId = quote.SBQQ__PriceBook__c;
    List<PricebookEntry> lstPbe = [select Id, Pricebook2Id, IsActive , ProductCode, UnitPrice      
            from PricebookEntry 
            where ProductCode    = :missProdCode 
            and IsActive = true 
            and CurrencyIsoCode = 'USD' 
            and Pricebook2Id = :PrbId];
    if ( lstPbe.size() == 0 ) return missProdQuoteLines;       // NO Price Book Enties
    Id PriceBookEntryId = lstPbe[0].Id;
    Map<String,SBQQ__ProductOption__c> mapOpts = New Map<String,SBQQ__ProductOption__c>();

            for ( SBQQ__ProductOption__c opt :  [select Id , SBQQ__ConfiguredSKU__r.ProductCode , 
                SBQQ__Type__c, ZVP_Distribution_Type__c, ZVP_Aggregate_Quantity__c, SBQQ__Feature__c, 
                SBQQ__OptionalSKU__c, SBQQ__OptionalSKU__r.ZVP_Non_Promotional_Price__c,
                SBQQ__OptionalSKU__r.SBQQ__BillingFrequency__c, SBQQ__OptionalSKU__r.SBQQ__BillingType__c, 
                SBQQ__OptionalSKU__r.SBQQ__ChargeType__c , SBQQ__OptionalSKU__r.SBQQ__PricingMethod__c, 
                SBQQ__OptionalSKU__r.SBQQ__SubscriptionBase__c, SBQQ__OptionalSKU__r.SBQQ__SubscriptionPricing__c , 
                SBQQ__OptionalSKU__r.SBQQ__PriceEditable__c, SBQQ__OptionalSKU__r.ZVP_Line_Needs_Sales_Line_Header__c 
                from SBQQ__ProductOption__c 
                where SBQQ__OptionalSKU__r.ProductCode = :missProdCode] ) {
                mapOpts.put(opt.SBQQ__ConfiguredSKU__r.ProductCode, opt);
            }

    // Get the Rate from Rate Card for the Franchise and Product
    Decimal missProd_rate = 0;
    List<ZVP_Rate_Card__c> rateCards = [select Id, Name, ZVP_Percentage_Rate__c, ZVP_End_Date__c  , ZVP_Rate__c 
                                from ZVP_Rate_Card__c 
                                where ZVP_Rate_Card_Franchise_Num__c = :FranNum
                                and ZVP_Product_Code__c = :missProdCode 
                                and ZVP_Sales_Campaign__c = null 
                                and ZVP_End_Date__c   > TODAY limit 1 ];
    if ( rateCards.size() > 0 && rateCards[0].ZVP_Percentage_Rate__c != null  ) missProd_rate = rateCards[0].ZVP_Percentage_Rate__c;

    if ( rateCards.size() > 0 &&  missProd_rate == null )  missProd_rate = rateCards[0].ZVP_Rate__c; // Use Price Book Rate, if No Rate % 

    for ( Id pid: LocObParentIds){
            SBQQ__QuoteLine__c parent = mapQL.get(pid) ;
            system.debug('parent:' + parent);
            SBQQ__ProductOption__c missOpt =  mapOpts.get(parent.SBQQ__ProductCode__c);
            if ( missOpt == null)  Continue;   // No missProd Option

            // Calculate the List Price Qty Total for New Lines based on What was Net Sold
            List<SBQQ__QuoteLine__c> qlSubLines = mapChildLines.get(pid);
            Decimal CalcLitsPrice = 0;
            Decimal NetTotal = 0;
            Decimal QtyTotal = 0;
            //Decimal BundledQuantity = null;
            if ( missProdCode == 'Surcharge'){ 
                //BundledQuantity = 1;
                for ( Sobject subLine : qlSubLines){
                    SBQQ__QuoteLine__c subQl = (SBQQ__QuoteLine__c) subLine;
                    QtyTotal += subql.SBQQ__Quantity__c;
                    NetTotal += ( subql.SBQQ__ListPrice__c * subql.SBQQ__Quantity__c ) - subql.SBQQ__TotalDiscountAmount__c ;
                }
                if ( QtyTotal <> 0 )
                    CalcLitsPrice = ( NetTotal * missProd_rate / 100 ) / QtyTotal;
            }
            else {
                QtyTotal = 1;
                CalcLitsPrice = missProd_rate;
            }
            CalcLitsPrice = CalcLitsPrice.setscale(2, RoundingMode.HALF_UP);
            SBQQ__QuoteLine__c ql =  new SBQQ__QuoteLine__c(SBQQ__Quote__c = quote.Id,
                SBQQ__Product__c = missOpt.SBQQ__OptionalSKU__c,
                SBQQ__RequiredBy__c = parent.id,      // Parent Bundle
                SBQQ__Number__c = mapMaxQLNum.get(parent?.id)  ,  // Last Line After Parent
                SBQQ__Quantity__c = QtyTotal,
                SBQQ__BundledQuantity__c = null,   // Req Opt so Original Qty set 1 KNW# 000351802
                SBQQ__ListPrice__c = CalcLitsPrice,
                SBQQ__OptionLevel__c = ( parent.SBQQ__OptionLevel__c == null) ? 1 : parent.SBQQ__OptionLevel__c + 1,     // One Below  
                SBQQ__BillingFrequency__c = missOpt.SBQQ__OptionalSKU__r.SBQQ__BillingFrequency__c,
                SBQQ__BillingType__c = missOpt.SBQQ__OptionalSKU__r.SBQQ__BillingType__c,
                SBQQ__Bundle__c = false,
                SBQQ__ChargeType__c = missOpt.SBQQ__OptionalSKU__r.SBQQ__ChargeType__c,
                SBQQ__PricingMethod__c = missOpt.SBQQ__OptionalSKU__r.SBQQ__PricingMethod__c,
                SBQQ__SubscriptionBase__c = missOpt.SBQQ__OptionalSKU__r.SBQQ__SubscriptionBase__c,
                SBQQ__SubscriptionPricing__c = missOpt.SBQQ__OptionalSKU__r.SBQQ__SubscriptionPricing__c,
                SBQQ__PriceEditable__c = missOpt.SBQQ__OptionalSKU__r.SBQQ__PriceEditable__c,
                ZVP_Line_Needs_Sales_Line_Header__c = missOpt.SBQQ__OptionalSKU__r.ZVP_Line_Needs_Sales_Line_Header__c ,
                SBQQ__ProductOption__c = missOpt.id,
                SBQQ__OptionType__c = missOpt.SBQQ__Type__c,
                ZVP_Distribution_Type__c = missOpt.ZVP_Distribution_Type__c,
                ZVP_Aggregate_Quantity__c = missOpt.ZVP_Aggregate_Quantity__c,
                SBQQ__DynamicOptionId__c = missOpt.SBQQ__Feature__c ,
                SBQQ__PricebookEntryId__c = PriceBookEntryId,
                ZVP_Non_Promotional_Price__c = missOpt.SBQQ__OptionalSKU__r.ZVP_Non_Promotional_Price__c
                );
                missProdQuoteLines.add(ql);      // Add New missProd Line
        }   // Each Parent Line

    return missProdQuoteLines;
}
/*
Public static List<SBQQ__QuoteLine__c> add_surcharge( SBQQ__Quote__c quote, List<SBQQ__QuoteLine__c> lstQl){
    // Now for Each Parent Id for Missing Surcharge Add Surcharge Line
    Set<Id> LocObParentIds = new Set<Id>();
    Map<Id,SBQQ__QuoteLine__c> mapQL = new Map<Id,SBQQ__QuoteLine__c>();
    List<SBQQ__QuoteLine__c> surchargeQuoteLines = New List<SBQQ__QuoteLine__c> ();
    Map<Id,List<SBQQ__QuoteLine__c>> mapChildLines = new Map<Id,List<SBQQ__QuoteLine__c>>();

    if ( quote.SBQQ__Status__c == 'Accepted') return surchargeQuoteLines;    // Skip on Accepted Quotes

    Id FranId = quote.SBQQ__Account__r.ZVP_Franchise__c;
    Decimal Surcharge_rate = [select Id, Name, ZVP_Percentage_Rate__c, ZVP_End_Date__c   
                                from ZVP_Rate_Card__c 
                                where ZVP_Franchise_Account__c = :FranId
                                and ZVP_Product_Code__c = 'Surcharge' 
                                and ZVP_End_Date__c   > TODAY limit 1 ]?.ZVP_Percentage_Rate__c;


// First Find the Parent IDs for Loc/Outbound
    Date surchargeStartDate = date.newInstance(2022, 1, 12); //only auto add surcharge in amendments and renewals this date and forward
    for(SBQQ__QuoteLine__c quoteLine : lstQl) {
            mapQL.put(quoteLine.id, quoteLine);
            List<SBQQ__QuoteLine__c> qlSubLines = New List<SBQQ__QuoteLine__c>();
            if ( mapChildLines.get(quoteLine.SBQQ__RequiredBy__c) != null){
                qlSubLines = mapChildLines.get(quoteLine.SBQQ__RequiredBy__c);
            }
            // Local / Outbound
            
            if(quoteLine.ZVP_Distribution_Type__c == 'Local' && surchargeStartDate <= quoteLine.SBQQ__RequiredBy__r.SBQQ__StartDate__c ) {
                LocObParentIds.add(quoteLine.SBQQ__RequiredBy__c);
                qlSubLines.add(quoteLine);
                mapChildLines.put(quoteLine.SBQQ__RequiredBy__c,qlSubLines );
            } if(quoteLine.ZVP_Distribution_Type__c == 'Outbound' && surchargeStartDate <= quoteLine.SBQQ__RequiredBy__r.SBQQ__StartDate__c) {
                LocObParentIds.add(quoteLine.SBQQ__RequiredBy__c);
                qlSubLines.add(quoteLine);
                mapChildLines.put(quoteLine.SBQQ__RequiredBy__c,qlSubLines );
            }
           
 
            
        }
//Remove Parent Id from Set If Surcharge Product Exists in a Bundle
    
    for(SBQQ__QuoteLine__c quoteLine : lstQl) {
        if(quoteLine.SBQQ__ProductCode__c == 'Surcharge') {
        LocObParentIds.remove(quoteLine.SBQQ__RequiredBy__c);
    }
    } // QL

    if ( LocObParentIds.size() == 0 ) return surchargeQuoteLines;   // No Surcharges to add

   // Map<String,List<Sobject>> mapSubLines = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstQl, 'SBQQ__RequiredBy__c' );

    Id PrbId = quote.SBQQ__PriceBook__c;
    List<PricebookEntry> lstPbe = [select Id, Pricebook2Id, IsActive , ProductCode    
            from PricebookEntry 
            where ProductCode    = 'Surcharge' 
            and IsActive = true 
            and CurrencyIsoCode = 'USD' 
            and Pricebook2Id = :PrbId];
    Map<String,SBQQ__ProductOption__c> mapOpts = New Map<String,SBQQ__ProductOption__c>();

            for ( SBQQ__ProductOption__c opt :  [select Id , SBQQ__ConfiguredSKU__r.ProductCode , 
                SBQQ__Type__c, ZVP_Distribution_Type__c, ZVP_Aggregate_Quantity__c, SBQQ__Feature__c, 
                SBQQ__OptionalSKU__c, 
                SBQQ__OptionalSKU__r.SBQQ__BillingFrequency__c, SBQQ__OptionalSKU__r.SBQQ__BillingType__c, 
                SBQQ__OptionalSKU__r.SBQQ__ChargeType__c , SBQQ__OptionalSKU__r.SBQQ__PricingMethod__c, 
                SBQQ__OptionalSKU__r.SBQQ__SubscriptionBase__c, SBQQ__OptionalSKU__r.SBQQ__SubscriptionPricing__c , 
                SBQQ__OptionalSKU__r.SBQQ__PriceEditable__c, SBQQ__OptionalSKU__r.ZVP_Line_Needs_Sales_Line_Header__c 
                from SBQQ__ProductOption__c 
                where SBQQ__OptionalSKU__r.ProductCode = 'Surcharge'] ) {
                mapOpts.put(opt.SBQQ__ConfiguredSKU__r.ProductCode, opt);
            }


    if ( lstPbe.size() == 0 ) return surchargeQuoteLines;       // NO Price Book Enties
    Id PriceBookEntryId = lstPbe[0].Id;
    for ( Id pid: LocObParentIds){
            SBQQ__QuoteLine__c parent = mapQL.get(pid) ;
            system.debug('parent:' + parent);
            SBQQ__ProductOption__c SurChOpt =  mapOpts.get(parent.SBQQ__ProductCode__c);
            if ( SurChOpt == null)  Continue;   // No Surcharge Option

            // Calculate the List Price Qty Total for New Lines based on What was Net Sold
            List<SBQQ__QuoteLine__c> qlSubLines = mapChildLines.get(pid);
            Decimal CalcLitsPrice = 0;
            Decimal NetTotal = 0;
            Decimal QtyTotal = 0;
            for ( Sobject subLine : qlSubLines){
                SBQQ__QuoteLine__c subQl = (SBQQ__QuoteLine__c) subLine;
                QtyTotal += subql.SBQQ__Quantity__c;
                NetTotal += ( subql.SBQQ__ListPrice__c * subql.SBQQ__Quantity__c ) - subql.SBQQ__TotalDiscountAmount__c ;
            }
            if ( QtyTotal <> 0 )
                CalcLitsPrice = ( NetTotal * Surcharge_rate / 100 ) / QtyTotal;
            CalcLitsPrice = CalcLitsPrice.setscale(2, RoundingMode.HALF_UP);
            SBQQ__QuoteLine__c ql =  new SBQQ__QuoteLine__c(SBQQ__Quote__c = quote.Id,
                SBQQ__Product__c = SurChOpt.SBQQ__OptionalSKU__c,
                SBQQ__RequiredBy__c = parent.id,      // Parent Bundle
                SBQQ__Number__c = parent?.SBQQ__Number__c + 1 ,  // 1 Line After Parent
                SBQQ__Quantity__c = QtyTotal,
                SBQQ__BundledQuantity__c = 1,       // Req Opt so Original Qty set 1 KNW# 000351802
                SBQQ__ListPrice__c = CalcLitsPrice,
                SBQQ__OptionLevel__c = ( parent.SBQQ__OptionLevel__c == null) ? 1 : parent.SBQQ__OptionLevel__c + 1,     // One Below  
                SBQQ__BillingFrequency__c = SurChOpt.SBQQ__OptionalSKU__r.SBQQ__BillingFrequency__c,
                SBQQ__BillingType__c = SurChOpt.SBQQ__OptionalSKU__r.SBQQ__BillingType__c,
                SBQQ__Bundle__c = false,
                SBQQ__ChargeType__c = SurChOpt.SBQQ__OptionalSKU__r.SBQQ__ChargeType__c,
                SBQQ__PricingMethod__c = SurChOpt.SBQQ__OptionalSKU__r.SBQQ__PricingMethod__c,
                SBQQ__SubscriptionBase__c = SurChOpt.SBQQ__OptionalSKU__r.SBQQ__SubscriptionBase__c,
                SBQQ__SubscriptionPricing__c = SurChOpt.SBQQ__OptionalSKU__r.SBQQ__SubscriptionPricing__c,
                SBQQ__PriceEditable__c = SurChOpt.SBQQ__OptionalSKU__r.SBQQ__PriceEditable__c,
                ZVP_Line_Needs_Sales_Line_Header__c = SurChOpt.SBQQ__OptionalSKU__r.ZVP_Line_Needs_Sales_Line_Header__c ,
                SBQQ__ProductOption__c = SurChOpt.id,
                SBQQ__OptionType__c = SurChOpt.SBQQ__Type__c,
                ZVP_Distribution_Type__c = SurChOpt.ZVP_Distribution_Type__c,
                ZVP_Aggregate_Quantity__c = SurChOpt.ZVP_Aggregate_Quantity__c,
                SBQQ__DynamicOptionId__c = SurChOpt.SBQQ__Feature__c ,
                SBQQ__PricebookEntryId__c = PriceBookEntryId
                );
                surchargeQuoteLines.add(ql);      // Add New Surcharge Line
        }   // Each Parent Line

    return surchargeQuoteLines;
}
*/

///-----------------------------POST Renewal--------------------------------/////////////
@future
Public static void PostRenewedProcess(Set<Id> renewedQuoteIds){
    if ( !Test.isRunningTest()) // Not Test Class
        Util.wait(30000);    // Wait 30 Secs before read, So Update Of QL Data Finish by Renewal so you get Required by Values

    PostRenewedProcess_Now(renewedQuoteIds);
}

Public static void PostRenewedProcess_Now(Set<Id> renewedQuoteIds){
// Post Renewal Proces will Clear soem QL Feilds
// Update the  QL Start Dates based Relative Date from the New Start Date
// This Step will Clear Post Process Flag , so Quote will NOT in lock mode
    List<SBQQ__QuoteLine__c> surchargeQuoteLines = New List<SBQQ__QuoteLine__c> ();
    List<SBQQ__QuoteLine__c> nonRenewableQuoteLines = New List<SBQQ__QuoteLine__c> ();
    

    List<SBQQ__Quote__c> renewedQuotes = [ select id, Name, ZVP_Post_Process_Progress__c,
                                            ZVP_Run_Calculator_Now__c,SBQQ__Status__c,
                                            SBQQ__PriceBook__c,ZVP_Auto_Renew__c,
                                            SBQQ__Account__r.ZVP_Franchise__c
                            from SBQQ__Quote__c
                            where id in :renewedQuoteIds];

    if (renewedQuotes.isEmpty()) return;   // Nothing to process — quote not found

    List<SBQQ__QuoteLine__c> renewedQuoteLines = [
        SELECT Id,SBQQ__Number__c, Name, ZVP_Distribution_Type__c,SBQQ__ProductCode__c,
            SBQQ__ProductFamily__c, ZVP_Sales_Line_Header__c,
            SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,SBQQ__EffectiveStartDate__c,
            SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
            SBQQ__RequiredBy__r.SBQQ__StartDate__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c,
            ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,
            SBQQ__RenewedSubscription__c, SBQQ__RequiredBy__r.SBQQ__RenewedSubscription__c,
            SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RenewedSubscription__c,
            SBQQ__RenewedAsset__c  , SBQQ__RenewedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c,
            SBQQ__RenewedAsset__r.SBQQ__RequiredBySubscription__c ,
            SBQQ__RenewedAsset__r.SBQQ__ListPrice__c, 
            SBQQ__RenewedAsset__r.SBQQ__Discount__c,
            ZVP_Franchise_Id__c, ZVP_Account_Name__c, 
            ZVP_Line_Needs_Sales_Line_Header__c ,
            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c,
            SBQQ__Product__r.SBQQ__SubscriptionType__c , SBQQ__Product__r.SBQQ__ChargeType__c, 
            SBQQ__Product__r.SBQQ__SubscriptionPricing__c,
            SBQQ__Quote__r.ZVP_Auto_Renew__c
        FROM SBQQ__QuoteLine__c
        WHERE SBQQ__Quote__c IN :renewedQuoteIds
        order by SBQQ__Number__c
    ];

    
    Map<Id,String> LatestDealNames = New Map<Id,String>(); 

    // Clear Newly Created Renewal Lines Fields
    for ( SBQQ__QuoteLine__c quoteLine:renewedQuoteLines ) {

        // Delete Non-Scubscrition Lines That are Non-Renewable (One-Time Subscription Type)
        // As Per Salesforce Subscription Type Renewal is only work for Subscriptions,
        // Keep Subscription Together will not remove Assets up on Renewal, so this Code required
        if (quoteLine.SBQQ__Product__r.SBQQ__SubscriptionType__c == 'One-Time' &&
            quoteLine.SBQQ__Product__r.SBQQ__ChargeType__c == 'One-Time' &&
            quoteLine.SBQQ__Product__r.SBQQ__SubscriptionPricing__c == null){
            nonRenewableQuoteLines.add(quoteLine);
            continue;   // No Further Actions
        }

        System.debug('Clearing out values on renewal quote line');
        quoteLine.ZVP_Sales_Promo__c = null;    // Reset Null for Renewal
        quoteLine.SBQQ__EndDate__c = null;
        quoteLine.ZVP_ParentCloneId__c = null;
        quoteLine.ZVP_Print_Dist_Qty__c = 0;
        quoteLine.ZVP_List_Request__c = null;
        quoteLine.ZVP_Data_Request_Case_Num_Entry__c = null;
        quoteLine.ZVP_Ad_Request__c = null;
        quoteLine.ZVP_Ad_Request_Case_Num_Entry__c = null;
        quoteLine.ZVP_In_Blue_Envelope__c = null;
        quoteLine.ZVP_Campaign_Type__c = null;
        quoteLine.ZVP_StartDateFromDistribution__c = null;
        quoteLine.ZVP_EndDateFromDistribution__c = null;
        quoteLine.ZVP_Desoto_Scenario__c = null;


    // Set the Prior Quantity Zero so Renewal Quote is Consider as Net New Sale. 
    // So that it will create new Sub/Assets with Renewal Quantity        
        quoteLine.SBQQ__PriorQuantity__c = null;  
        //clear out discounts on renewal for surcharge lines
        If(quoteLine.SBQQ__ProductCode__c == 'Surcharge'){
            quoteLine.SBQQ__Discount__c = null;
            quoteLine.SBQQ__AdditionalDiscountAmount__c = null;
        }
        // For Auto Renewal Quote Lines Bring List Price and Discount for Surcharge/P&H 
        If( quoteLine.SBQQ__Quote__r.ZVP_Auto_Renew__c == true && quoteLine.SBQQ__ProductCode__c != null && 
            ( quoteLine.SBQQ__ProductCode__c == 'Surcharge' || quoteLine.SBQQ__ProductCode__c.contains('Processing_Handling_Fee') ) ) {
            quoteLine.SBQQ__ListPrice__c = quoteLine.SBQQ__RenewedAsset__r.SBQQ__ListPrice__c;
            quoteLine.SBQQ__Discount__c = quoteLine.SBQQ__RenewedAsset__r.SBQQ__Discount__c;
        }
        // Collect Deal Names From Latest QL of Renewaled Assets
        if (quoteLine.SBQQ__RenewedAsset__c <> null ){
            LatestDealNames.put(quoteLine.SBQQ__RenewedAsset__r.SBQQ__RequiredBySubscription__c, quoteLine.SBQQ__RenewedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c );
        if ( quoteLine.SBQQ__RequiredBy__c <> null){    // Parent Subscription Get the Same Deal Name
                LatestDealNames.put(quoteLine.SBQQ__RequiredBy__r.SBQQ__RenewedSubscription__c, quoteLine.SBQQ__RenewedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c );
            }
        if ( quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null){    // Parent Subscription Get the Same Deal Name
                LatestDealNames.put(quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RenewedSubscription__c, quoteLine.SBQQ__RenewedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c );
            }        
        }

    }   // QL

    
    // Copy Newaly Created Renewal Lines Fields
    for ( SBQQ__QuoteLine__c quoteLine:renewedQuoteLines ) {
        System.debug('Copy values on renewal quote line');
        if ( quoteLine.SBQQ__RequiredBy__c == null){        // Only Parent Line Copy Deal Name
            quoteLine.ZVP_Bundle_Deal_Name__c = LatestDealNames.get(quoteLine.SBQQ__RenewedSubscription__c);
        }
    }   // QL 

// This will Set the New QL Start Dates
    Boolean copy_distflag = SetDatesOnRenewedLines(renewedQuoteLines);

// Distribution Copy based on choice when User Click Renewal with Ditribution 
// or Renewal without Distribution    
    if ( copy_distflag ) {   // Only Copy Dist when User Choose Rnew w/Dist
        CopyForwardDistributionOnRenewal(renewedQuoteLines);
    }else {
      //  createNewSLHforQL(renewedQuoteLines);
    }

   SBQQ__Quote__c quote = renewedQuotes[0];




    if ( renewedQuoteLines.size() > 0) {
        QuoteLineTriggerHandler.SaveFromDistribution = true;        // So Dates will NOT be Overwritten
        SBQQ.TriggerControl.disable();
            update renewedQuoteLines;
            if ( nonRenewableQuoteLines.size() > 0 )        // Delete Non-Renewal Product QT Lines
                delete nonRenewableQuoteLines;

            Create_SLH_For_Bundle(renewedQuoteLines, null)   ;    // Create New SLH if Req
        SBQQ.TriggerControl.enable();
        QuoteLineTriggerHandler.SaveFromDistribution = false;
    }

    List<SBQQ__QuoteLine__c> lstQuoteLines = [
        SELECT Id,SBQQ__Number__c, Name, ZVP_Distribution_Type__c,SBQQ__ProductCode__c,
            SBQQ__ProductFamily__c, ZVP_Sales_Line_Header__c,
            SBQQ__RequiredBy__c,SBQQ__OptionLevel__c,
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,SBQQ__EffectiveStartDate__c,
            SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
            SBQQ__RequiredBy__r.SBQQ__StartDate__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c,
            ZVP_Print_Dist_Qty__c,SBQQ__StartDate__c, SBQQ__EndDate__c,
            SBQQ__RenewedSubscription__c, SBQQ__RenewedAsset__c  , ZVP_Franchise_Id__c, ZVP_Account_Name__c, 
            ZVP_Line_Needs_Sales_Line_Header__c , ZVP_Rate_Card_Franchise_Num__c,
            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__TotalDiscountAmount__c
        FROM SBQQ__QuoteLine__c
        WHERE SBQQ__Quote__c IN :renewedQuoteIds
        order by SBQQ__Number__c
    ];

// Add Surcharge Lines if Not Exists
    //surchargeQuoteLines = add_surcharge(quote, lstQuoteLines );
    surchargeQuoteLines = add_missProdCode(quote, lstQuoteLines, 'Surcharge' );
    if ( surchargeQuoteLines.size() > 0){
        SBQQ.TriggerControl.disable();
            insert surchargeQuoteLines;
        SBQQ.TriggerControl.enable();
    } 

    // Add Processing and Handling Fee Lines if Not Exists
    List<SBQQ__QuoteLine__c> ProcessHandlingFeeQuoteLines = add_missProdCode(quote, lstQuoteLines, 'Processing_Handling_Fee' );
    if ( ProcessHandlingFeeQuoteLines.size() > 0){
        SBQQ.TriggerControl.disable();
            insert ProcessHandlingFeeQuoteLines;
        SBQQ.TriggerControl.enable();
    } 

    // Add Clipp Processing and Handling Fee Lines if Not Exists
    List<SBQQ__QuoteLine__c> ClippProcessHandlingFeeQuoteLines = add_missProdCode(quote, lstQuoteLines, 'CL-Processing_Handling_Fee' );
    if ( ClippProcessHandlingFeeQuoteLines.size() > 0){
        SBQQ.TriggerControl.disable();
            insert ClippProcessHandlingFeeQuoteLines;
        SBQQ.TriggerControl.enable();
    } 

 // Set the Post Process flag Off so the Quote can be Usable by User
    for ( SBQQ__Quote__c qt: renewedQuotes){
        qt.ZVP_Post_Process_Progress__c = false;
        qt.ZVP_Run_Calculator_Now__c = true;
        
    }
    update renewedQuotes;

}   // Post Renewal
////---------------------------------------------------------------------------------------------/////////////
public static Boolean SetDatesOnRenewedLines(List<SBQQ__QuoteLine__c> renewedQuoteLines){
    Boolean copy_distflag = false;
    Set<Id> renewalSubIds = new Set<Id>();
    Set<Id> renewalAssetIds = new Set<Id>();
    Map<Id, SBQQ__QuoteLine__c> qlMap = New Map<Id, SBQQ__QuoteLine__c>();
 
    // Collect all Renewal Subs, Assets
    for (SBQQ__QuoteLine__c quoteLine : renewedQuoteLines){
        qlMap.put(quoteLine.id, quoteLine); // Add to Map
        if(quoteLine.SBQQ__RenewedSubscription__c != null){
            renewalSubIds.add(quoteLine.SBQQ__RenewedSubscription__c);
        }else if(quoteLine.SBQQ__RenewedAsset__c != null){ 
            renewalAssetIds.add(quoteLine.SBQQ__RenewedAsset__c);
        }
    }

    Integer num_mailings = 0;
    List<SBQQ__Subscription__c> renewalSubs = [SELECT Id, SBQQ__StartDate__c,SBQQ__SubscriptionStartDate__c,
                                                        SBQQ__Contract__r.SBQQ__RenewalTerm__c,
                                                        SBQQ__Contract__c,  SBQQ__Contract__r.ZVP_Renewal_Option__c,
                                                        SBQQ__Contract__r.StartDate, SBQQ__Contract__r.EndDate,
                                                        SBQQ__RequiredById__c, SBQQ__Product__r.Family 
                                    FROM SBQQ__Subscription__c
                                    WHERE Id IN :renewalSubIds];
    List<Asset> renewalAssetss = [select Id, Name,  CreatedDate, ZVP_Start_Date__c, Quantity, Price, ZVP_Quote__c,
                                        SBQQ__Number__c, SBQQ__RequiredBySubscription__c
                                        from Asset WHERE Id IN :renewalAssetIds
                                order by ZVP_Start_Date__c ];

    if ( renewalSubs.size() == 0)   return copy_distflag ;      // No Subs 

    if ( renewalSubs[0].SBQQ__Contract__r.ZVP_Renewal_Option__c == 'Renew with Distribution'){
        copy_distflag = true;
        }
    // Find the New Start Date based on Earliest Date after Last Subs from Contract
    Date new_St_Date =  renewalSubs[0].SBQQ__Contract__r.StartDate;
    for ( SBQQ__Subscription__c s: renewalSubs ) {
        if ( s.SBQQ__StartDate__c > new_st_date)
            new_st_date = s.SBQQ__StartDate__c;
    }
    for ( Asset a: renewalAssetss ) {
        if ( a.ZVP_Start_Date__c > new_st_date)
            new_st_date = a.ZVP_Start_Date__c;
    }
    new_St_Date = new_St_Date.addDays(1);   // Start Day after Last Sub St Date

    // Keep New Start Date is atleast 10 Days from Today
    if ( new_St_Date < system.today().adddays(10) )
        new_St_Date = system.today().addDays(10);   

    system.debug('new_St_Date:' + new_St_Date);

    // Calculate Start Date for Parent Lines based on Product Family
    for (SBQQ__QuoteLine__c quoteLine : renewedQuoteLines){  

        if ( quoteLine.SBQQ__RequiredBy__c != null  )   Continue;   // Not Parent Line
        if ( quoteLine.SBQQ__RenewedSubscription__c == null) continue;      // Subscription Products  

        // Find the # of Days Gap from Original Contract St Date to Sub Start Date and Use the Same Gap for New QL
        List<SBQQ__Subscription__c> subs = CPQ_Utils.GetSObjectById(renewalSubs, quoteLine.SBQQ__RenewedSubscription__c);
        Integer SubGap  = subs[0].SBQQ__Contract__r.StartDate.daysBetween(subs[0].SBQQ__StartDate__c);
        system.debug('SubGap:' + SubGap);
        Date startDate = new_St_Date.addDays(SubGap);
        system.debug('startDate:' + startDate);
        quoteLine.SBQQ__StartDate__c = startDate;

        qlMap.put(quoteLine.id, quoteLine);     // Update to QL Map for Later Use

    }   // QL Lines for Parent Bundles

    // Set Next Possible Solo Cal Date for Solo Post Cards
    for (SBQQ__QuoteLine__c quoteLine : renewedQuoteLines){     
        if ( quoteLine.SBQQ__ProductCode__c.contains('SOLO_Postcard') ) {
        // Life Event vs Reg Solo Use Diffirent Calendar
        date stdate = qlMap.get( quoteLine.SBQQ__RequiredBy__c).SBQQ__StartDate__c; // Parent St Date Found in Prev Step
        String Cal_name = '';
        if ( quoteLine.SBQQ__ProductCode__c.contains ('Life_Event') ) { 
            Cal_name = 'ZVP_C2-Solo Life Event Schedule';
        }
        else {  // Reg Solo
            Cal_name = 'ZVP_C3-Solo Schedule';
        }
        Datetime event_stDatetime = [Select Id, StartDateTime,  EndDateTime  from Event 
                                        where ZVP_Owner_Name__c  = :Cal_name
                                        and StartDateTime >= :stdate 
                                        order by StartDateTime 
                                        Limit 1]?.StartDateTime;
            system.debug('event_stDatetime:' + event_stDatetime);
           // event_stDatetime = event_stDatetime.addHours(12);

            quoteLine.SBQQ__StartDate__c = event_stDatetime.dateGMT(); 
            qlMap.put(quoteLine.id, quoteLine); // Update to QL Map for Later Use
            if ( quoteLine.SBQQ__RequiredBy__c <> null){
                SBQQ__QuoteLine__c parentLine = qlMap.get( quoteLine.SBQQ__RequiredBy__c);
                parentLine.SBQQ__StartDate__c = event_stDatetime.dateGMT(); // Assign to Parent Line St Date
                qlMap.put(parentLine.id, parentLine);
            }
                
            //system.debug('event st Date:' + eventdate);
            system.debug('Parent st Date:' + quoteLine.SBQQ__RequiredBy__r.SBQQ__StartDate__c);
    }   // Solo Post Card
    }   // Qls


    // Set Dates to Childern of Bundles from Parent Lines What Determined in Previous Steps
    for (SBQQ__QuoteLine__c quoteLine : renewedQuoteLines){ 

        if ( renewalSubs[0].SBQQ__Contract__r.ZVP_Renewal_Option__c <> 'Renew with Distribution'){
            quoteLine.ZVP_Sales_Line_Header__c = null; // Clear Old Dist Link
        }

        if ( quoteLine.SBQQ__RequiredBy__c == null  )   Continue;   // Parent Line

        if ( quoteLine.SBQQ__RequiredBy__c <> null  ) // 1st Level
            quoteLine.SBQQ__StartDate__c = qlMap.get( quoteLine.SBQQ__RequiredBy__c).SBQQ__StartDate__c;

        if ( quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null  ) // 2nd Level
            quoteLine.SBQQ__StartDate__c = qlMap.get( quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c).SBQQ__StartDate__c;
            
    }


    return copy_distflag;
}   // Set Dates

////---------------------------------------------------------------------------------------------/////////////
public static void createNewSLHforQL(List<SBQQ__QuoteLine__c> renewedQuoteLines){
  // Create SLH for the Required Lines of Print Products 
    List<SBQQ__QuoteLine__c> quoteLineSLHMatch = new List<SBQQ__QuoteLine__c>(); 
    List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert = new List<ZVP_Sales_Line_Header__c>(); 

    for(SBQQ__QuoteLine__c quoteLine : renewedQuoteLines) {
            if ( quoteLine.ZVP_Line_Needs_Sales_Line_Header__c == true && quoteLine.ZVP_Sales_Line_Header__c == null &&
                    quoteLine.SBQQ__ProductFamily__c.contains('Print')) {

                Date startDate = quoteLine.SBQQ__EffectiveStartDate__c;
                Datetime dt = datetime.newInstance(startDate.year(), startDate.month(),startDate.day());                

                salesLineHeadersToInsert.add(new ZVP_Sales_Line_Header__c(
                    ZVP_Franchise__c = quoteLine.ZVP_Franchise_Id__c,
                    ZVP_Short_Name__c = quoteLine.ZVP_Account_Name__c + ' - ' + dt.format('MMMMM') + ' - ' + dt.format('YYYY')
                ));

                // This ensures the index of the QL will be the same as the index for salesLineHeadersToInsert
                quoteLineSLHMatch.add(quoteLine);
            }
        }
        if(salesLineHeadersToInsert.size() > 0) {
            insert salesLineHeadersToInsert;
            for(Integer i = 0; i < quoteLineSLHMatch.size(); i++) {
                quoteLineSLHMatch[i].ZVP_Sales_Line_Header__c = salesLineHeadersToInsert[i].Id;
            }
        }       // New SLH
        system.debug('quoteLineSLHMatch:' + quoteLineSLHMatch);
}

////---------------------------------------------------------------------------------------------/////////////
public static void CopyForwardDistributionOnRenewal(List<SBQQ__QuoteLine__c> renewedQuoteLines){
// For Renewal of Contract Copy the Distribution from Previous SLH to New SLH and Assign the Job/NTA
// based on Next Job from the New Start Date
    Map<Id, List<SBQQ__QuoteLine__c>> headersToQuoteLinesMap = new Map<Id, List<SBQQ__QuoteLine__c>>();
    Map<Id, List<SBQQ__QuoteLine__c>> parentToChildLinesMap = new Map<Id, List<SBQQ__QuoteLine__c>>();
    Set<Id> renewedSubscriptionIds = new Set<Id>();
    set<Id> oldSlhIds = new Set<Id>();
    Map<Date, List<ID>> slhByDate = new Map<Date, List<ID>>();  // So We can Find the Sequence of Months
    Map<Id, Integer> mapSLHbyJobIndex = New Map<Id, Integer>();

    // New Start Date way Future and Find Earliest Start Date
    Date new_St_Date =  date.today().adddays(999);   

    system.debug('Copy Start renewedQuoteLines:' + JSON.serialize(renewedQuoteLines));

    // First Collect All Old SLH , Old Sub , Parent->Child QL Map , SLH by Start Date
    for(SBQQ__QuoteLine__c renewedQuoteLine : renewedQuoteLines){

    if(renewedQuoteLine.ZVP_Sales_Line_Header__c != null){
        List<SBQQ__QuoteLine__c> quoteLines = headersToQuoteLinesMap.remove(renewedQuoteLine.ZVP_Sales_Line_Header__c);
        if(quoteLines == null){
            quoteLines = new List<SBQQ__QuoteLine__c>();
        }
        quoteLines.add(renewedQuoteLine);
        headersToQuoteLinesMap.put(renewedQuoteLine.ZVP_Sales_Line_Header__c, quoteLines);
        oldSlhIds.add(renewedQuoteLine.ZVP_Sales_Line_Header__c);

        if ( renewedQuoteLine.SBQQ__ProductFamily__c.contains('Print')) {
            // Collect Map of by Date with SLHs so For Each Same Date multiple SLH will Use Same Job in Future
            List<Id> slhIds = slhByDate.remove(renewedQuoteLine.SBQQ__StartDate__c);
            if(slhIds == null){
                slhIds = new List<Id>();
            }
            slhIds.add(renewedQuoteLine.ZVP_Sales_Line_Header__c);
            slhByDate.put(renewedQuoteLine.SBQQ__StartDate__c, slhIds);

            system.debug('Dates:' + renewedQuoteLine.SBQQ__ProductFamily__c + renewedQuoteLine.SBQQ__StartDate__c + new_st_date );

    // Find Earliest Start Date for Print Lines 
            if ( renewedQuoteLine.SBQQ__StartDate__c < new_st_date){
                    new_st_date = renewedQuoteLine.SBQQ__StartDate__c;
            }
            
        }   // VP Print

    }   // slh 

    if(renewedQuoteLine.SBQQ__RenewedSubscription__c != null){
        renewedSubscriptionIds.add(renewedQuoteLine.SBQQ__RenewedSubscription__c);
    }

    if(renewedQuoteLine.SBQQ__RequiredBy__c != null){
        List<SBQQ__QuoteLine__c> childLines = parentToChildLinesMap.remove(renewedQuoteLine.SBQQ__RequiredBy__c );

        if(childLines == null){
            childLines = new List<SBQQ__QuoteLine__c>();
        }

        childLines.add(renewedQuoteLine);
        parentToChildLinesMap.put(renewedQuoteLine.SBQQ__RequiredBy__c, childLines);
    }
    

    }   // for All QL to Collect Info

    system.debug('new_st_date:' + new_st_date);
    if(headersToQuoteLinesMap.keySet().isEmpty()) return   ;    // No SLH

    // Prepare Relative job Index for Each Old SLH Id , so that can be used to find the Future Job
    // First Find all Dates and Sort them by Date and Give same Index for all SLH by Date
    system.debug('slhByDate:' + slhByDate);
    Integer jobindex = 0;
    List<date> dts = new List<date>();
    dts.addall(slhByDate.keySet());
    dts.sort();
    for (Date d: dts ){
        system.debug('Date Index:' + d + jobindex);
        List<Id> slhids = slhByDate.get(d);
        for ( Id slhid: slhids ){
            mapSLHbyJobIndex.put(slhid, jobindex);
        }
        jobindex++;
    }
    system.debug('mapSLHbyJobIndex:' + mapSLHbyJobIndex);

    // Read the Old Distribution Data from Old SLH Ids (SLH, Version, JobNTA Selection)
    List<Object> currentDistResults = CloneDistributionHandler.QueryCurrentDistribution(headersToQuoteLinesMap.keySet());
    List<ZVP_Sales_Line_Header__c> headerResults = (List<ZVP_Sales_Line_Header__c>) currentDistResults[0];
    List<ZVP_Distribution_Version__c> versionResults = (List<ZVP_Distribution_Version__c>) currentDistResults[1];
    List<ZVP_Job_NTA_Selection__c> distResults = (List<ZVP_Job_NTA_Selection__c>) currentDistResults[2];

    
    List<ZVP_Sales_Line_Header__c> clonedHeaders = new List<ZVP_Sales_Line_Header__c>();
    List<ZVP_Distribution_Version__c> clonedVersions = new List<ZVP_Distribution_Version__c>();
    List<ZVP_Job_NTA_Selection__c> clonedNTASelections = new List<ZVP_Job_NTA_Selection__c>();
    Map<String, ZVP_Sales_Line_Header__c> cloneIdToSLHMap = new Map<String, ZVP_Sales_Line_Header__c>();
    Map<String, List<ZVP_Distribution_Version__c>> cloneIdToClonedVersionsMap = new Map<String, List<ZVP_Distribution_Version__c>>();
    Map<String, List<SBQQ__QuoteLine__c>> cloneIdToRenewedLines = new Map<String, List<SBQQ__QuoteLine__c>>();
    Map<Id,String> mapSLHOldtoNew = New Map<Id,String>();

    if (!distResults.isEmpty()) {

    // Read Contract Info from Previous Sub Line and Collect Seller Fran and All Mailing Franchises Number (4 Dig#)
        SBQQ__Subscription__c renewalSubscription = [
                SELECT Id, SBQQ__Contract__r.SBQQ__RenewalTerm__c,
                        SBQQ__Contract__r.StartDate,
                        SBQQ__Contract__r.Account.ZVP_Franchise__r.AccountNumber
                FROM SBQQ__Subscription__c
                WHERE Id IN :renewedSubscriptionIds
                LIMIT 1
        ];
        Set<String> NTAs = new Set<String>();
        Set<String> Brands = new Set<String>();
        Set<String> franchiseIds = new Set<String>{
                renewalSubscription.SBQQ__Contract__r.Account.ZVP_Franchise__r.AccountNumber
        };  // Seller 

        for (ZVP_Job_NTA_Selection__c selectedNTA : distResults) {
            franchiseIds.add(selectedNTA.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber);  // Each Mailer
            NTAs.add(selectedNTA.ZVP_JobNTA__r.ZVP_NTA__c);
            Brands.add(selectedNTA.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c);
        }

        // Find Number of Bundles on the Quote
        Integer Number_of_bundles = 0;  
        for ( SBQQ__QuoteLine__c ql: renewedQuoteLines){
            if ( ql.SBQQ__RequiredBy__c == null )
            Number_of_bundles++;
        }

        // Get the Future Jobs for all required Franchises start from Earliest Start Date Determined above
        List<Object> projectionsResults = CloneDistributionHandler.GetFutureJobsWithNTAs(franchiseIds,'', new_St_Date, 
                                                                                NTAs,Brands, CloneQuoteLineWithRelatedController.excludeJobIds,
                                                                                Number_of_bundles );

        CloneQuoteLineWithRelatedController.franjobMaster =  ( Map<String,List<ZVP_Job__c>> ) projectionsResults[6];
        CloneQuoteLineWithRelatedController.FutureJobs = (Map<String, ZVP_Job__c>) projectionsResults[0];
        CloneQuoteLineWithRelatedController.JobToNtaToJobNtaMap = (Map<Id, Map<String, ZVP_JobNTA__c>>) projectionsResults[1];

        // for Each SLH Clone Dist to New Jobs based on New Job Index (n-th Job for the Franchise)
        for (ZVP_Sales_Line_Header__c seedHeader : headerResults) {
            List<ZVP_Job_NTA_Selection__c> seedJobNTASelections = new List<ZVP_Job_NTA_Selection__c>();
            for(ZVP_Job_NTA_Selection__c distResult : distResults){
                if(distResult.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c == seedHeader.Id){
                    seedJobNTASelections.add(distResult);
                }

            }

            jobIndex = mapSLHbyJobIndex.get(seedHeader.id);

            List<object> cloneDistResults = CloneDistributionHandler.CloneDistributionRecords(
                    seedHeader,
                    (List<ZVP_Distribution_Version__c>) CPQ_Utils.findRecsWithMatchingValue(versionResults, 'ZVP_Sales_Line_Header__c', seedHeader.Id),
                    seedJobNTASelections, 
                    clonedHeaders, 
                    clonedVersions, 
                    clonedNTASelections, 
                    (Map<String, ZVP_Job__c>) projectionsResults[0],
                    (Map<Id, Map<String, ZVP_JobNTA__c>>) projectionsResults[1], 
                    jobIndex,
                    cloneIdToSLHMap, 
                    cloneIdToClonedVersionsMap);

            System.debug('cloneDistResults: ' + JSON.serialize(cloneDistResults));

                // This is To Keep Link Between Old SLH Id to New SLH Header Internal String (By this time we did not save SLH Data)
            if (cloneDistResults != null)   
                mapSLHOldtoNew.put(seedHeader.Id, ((ZVP_Sales_Line_Header__c) cloneDistResults[0]).ZVP_HeaderCloneId__c);

        }       // For Each SLH

        // Insert the SLH, Version and Job NTA in this Order and will get new Ids
        System.debug('Inserting Sales Line Headers: ' + JSON.serialize(clonedHeaders));
        CPQ_Utils.CheckSaveResults(Database.insert(clonedHeaders, true), 'Sales Line Headers');
        
        CloneDistributionHandler.UpdateDistributionRelationships(cloneIdToSLHMap, cloneIdToClonedVersionsMap);
        System.debug('Inserting Distribution Versions: ' + JSON.serialize(clonedVersions));
        CPQ_Utils.CheckSaveResults(Database.insert(clonedVersions, true), 'Distribution Versions');

        System.debug('Inserting Job NTA Selections: ' + JSON.serialize(clonedNTASelections));
        CPQ_Utils.CheckSaveResults(Database.insert(clonedNTASelections, true), 'Job NTA Selections');
    }   // Old Dist Results

    

       // Read New SLH Ids with All Summary Data . All Summaries are Calculated Upon Insert Dist, so we can use it here
        Set<Id> newIds = CPQ_Utils.getIdSetFromList(clonedHeaders, 'Id');
        Map<String, ZVP_Sales_Line_Header__c> newSLHmap = new Map<String, ZVP_Sales_Line_Header__c>();
        Map<Id,Date> mapWrapDates = new Map<Id,Date>();
        for( ZVP_Sales_Line_Header__c sh: [SELECT Id, Name, 
                        ZVP_Local_Distribution_Qty__c, ZVP_Local_Dist_Start_Date__c, ZVP_Local_Dist_End_Date__c, 
                        ZVP_Outbound_Distribution_Qty__c, ZVP_Outbound_Dist_Start_Date__c, ZVP_Outbound_Dist_End_Date__c, 
                        ZVP_Distribution_Qty__c, ZVP_Dist_Start_Date__c, ZVP_Dist_End_Date__c  , ZVP_HeaderCloneId__c 
                        from ZVP_Sales_Line_Header__c 
                        where id in : newIds ]){
                            newSLHmap.put(sh.ZVP_HeaderCloneId__c, sh);
                        }
        system.debug('newSLHmap' + newSLHmap);
        // For Each QL now Find the Correct SLH and Update the Qty, Date Fields
        for( SBQQ__QuoteLine__c quoteLine: renewedQuoteLines){

            String newCloneId;
            ZVP_Sales_Line_Header__c newSh;
            try {
            if(mapSLHOldtoNew.size() > 0 && quoteLine.ZVP_Distribution_Type__c == 'Local') {
                newCloneId = mapSLHOldtoNew.get(quoteLine.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                newSh = newSLHmap.get(newCloneId);      // New SLH Record
                if ( newSh != null) {
                    quoteLine.ZVP_Print_Dist_Qty__c = newSh.ZVP_Local_Distribution_Qty__c;
                    quoteLine.SBQQ__StartDate__c = newSh.ZVP_Local_Dist_Start_Date__c;
                    quoteLine.ZVP_StartDateFromDistribution__c = newSh.ZVP_Local_Dist_Start_Date__c;
                    quoteLine.SBQQ__EndDate__c = newSh.ZVP_Local_Dist_End_Date__c;
                    quoteLine.ZVP_EndDateFromDistribution__c = newSh.ZVP_Local_Dist_End_Date__c;
                }
                    
            } if(mapSLHOldtoNew.size() > 0 && quoteLine.ZVP_Distribution_Type__c == 'Outbound') {
                newCloneId = mapSLHOldtoNew.get(quoteLine.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                newSh = newSLHmap.get(newCloneId);      // New SLH Record
                if ( newSh != null) {
                    quoteLine.ZVP_Print_Dist_Qty__c = newSh.ZVP_Outbound_Distribution_Qty__c;
                    quoteLine.SBQQ__StartDate__c = newSh.ZVP_Outbound_Dist_Start_Date__c;
                    quoteLine.ZVP_StartDateFromDistribution__c = newSh.ZVP_Outbound_Dist_Start_Date__c;
                    quoteLine.SBQQ__EndDate__c = newSh.ZVP_Outbound_Dist_End_Date__c;
                    quoteLine.ZVP_EndDateFromDistribution__c = newSh.ZVP_Outbound_Dist_End_Date__c;
                }
            }
            else if(mapSLHOldtoNew.size() > 0 && quoteLine.ZVP_Sales_Line_Header__c != null &&
                quoteLine.SBQQ__ProductFamily__c.contains('Print')) {
                newCloneId = mapSLHOldtoNew.get(quoteLine.ZVP_Sales_Line_Header__c);
                newSh = newSLHmap.get(newCloneId);      // New SLH Record
                if ( newSh != null) {
                quoteLine.ZVP_Print_Dist_Qty__c = newSh.ZVP_Distribution_Qty__c;
                quoteLine.SBQQ__StartDate__c = newSh.ZVP_Dist_Start_Date__c;
                quoteLine.ZVP_StartDateFromDistribution__c = newSh.ZVP_Dist_Start_Date__c;
                quoteLine.ZVP_Sales_Line_Header__c = newSh.id;      // Link QL to New SLH
                if ( quoteLine.SBQQ__RequiredBy__c <> null) {   // There is Parent Wraper, so We have to Assign Start Date
                    mapWrapDates.put(quoteLine.SBQQ__RequiredBy__c, quoteLine.SBQQ__StartDate__c );
                    }
                }
            }
            // Clear Digital Line SLH
            if ( quoteLine.ZVP_Sales_Line_Header__c != null && !quoteLine.SBQQ__ProductFamily__c.contains('Print') ) {
                quoteLine.ZVP_Sales_Line_Header__c = null;      // Reset to Null if Non Print
            }
            /*
            // When No Dist Found For Entire QT or For any Bundle then Clear Old SLH 
            if ( mapSLHOldtoNew.size() == 0 || 
                ( mapSLHOldtoNew.size() > 0 && quoteLine.ZVP_Sales_Line_Header__c != null && 
                        mapSLHOldtoNew.containsKey(quoteLine.ZVP_Sales_Line_Header__c) == false )){
                    quoteLine.ZVP_Sales_Line_Header__c = null;      // Reset to Null if No New Dist Found
            }
            */
            } catch(Exception ex) {
                System.debug(LoggingLevel.WARN, 'There was an error setting the ZVP_Print_Dist_Qty__c for the bundle - defaulting to 0');
                quoteLine.ZVP_Print_Dist_Qty__c = 0;
            }

        }   // Each QL

        // For All Parent Wrapper Lines Assign Start Date as Earliest Date
        for( SBQQ__QuoteLine__c quoteLine: renewedQuoteLines){
            if ( mapWrapDates.get(quoteLine.id) <> null) {
                quoteLine.SBQQ__StartDate__c = mapWrapDates.get(quoteLine.id);
            }
        }   // Each QL

        // For Each QL Clear OLD SLH Id if Not assigned new One
        for( SBQQ__QuoteLine__c quoteLine: renewedQuoteLines){
            if ( quoteLine.ZVP_Sales_Line_Header__c <> null && 
                oldSlhIds.contains( quoteLine.ZVP_Sales_Line_Header__c) ){
                quoteLine.ZVP_Sales_Line_Header__c = null;
            }
        }
    

    }   // End of Copy Dist

////---------------------------------------------------------------------------------------------/////////////
/*
public static Integer get_calcRenewalTerm(Date stDate, Decimal curr_term ){
    Integer Renewal_Term = 0;
    Date firstDate =  stDate;
    Date secondDate = System.today();
    Integer monthsBetween = firstDate.monthsBetween(secondDate);
    if ( firstDate.day() < secondDate.day()) monthsBetween++;
    System.debug('monthsBetween:' + monthsBetween) ;
    if ( monthsBetween > curr_term)
        Renewal_Term = monthsBetween;
    else
            Renewal_Term = (Integer) curr_term;

    // If New Start Date is within 5 Days then Add 1 Extra Term to push to month After
    Date newStDate = stDate.addMonths(Renewal_Term);
    if ( newStDate <= system.today().addDays(5) )
        Renewal_Term++;

    return Renewal_Term;
}   // Cont Term Calc 
*/

////---------------------------------------------------------------------------------------------/////////////
    private void updateDistributionVersionPendingDelete(List<SBQQ__QuoteLine__c> quoteLines){
        system.debug('updateDistributionVersionPendingDelete');
        set<Id> qlIds = CPQ_Utils.getIdSetFromList(quoteLines, 'Id');
        list<SBQQ__QuoteLine__c> replacedQL = new list<SBQQ__QuoteLine__c>([
            SELECT Id, ZVP_Sales_Line_Header__c
            FROM SBQQ__QuoteLine__c
            WHERE Id IN :qlIds 
            AND ZVP_Sales_Line_Header__c <> NULL
            AND SBQQ__Source__c <> NULL  
            AND SBQQ__Quote__r.SBQQ__Type__c = 'Amendment'
            AND SBQQ__Source__r.SBQQ__NetTotal__c = 0
            AND SBQQ__Source__r.SBQQ__Quantity__c = 0
            ALL ROWS
        ]);

        for(SBQQ__QuoteLine__c ql : replacedQL){
            system.debug('ql id: ' + ql.Id);
        }
        
        if(replacedQL.size()>0){
            set<Id> slhId = CPQ_Utils.getIdSetFromList(replacedQL, 'ZVP_Sales_Line_Header__c');
            list<ZVP_Distribution_Version__c> dvList = new list<ZVP_Distribution_Version__c>([
                SELECT Id, ZVP_Pending_Delete__c
                FROM ZVP_Distribution_Version__c 
                WHERE ZVP_Sales_Line_Header__c IN :slhId
                AND ZVP_Pending_Delete__c = FALSE
            ]);

            if(dvList.size()>0){
                
                for(ZVP_Distribution_Version__c dv : dvList){
                    dv.ZVP_Pending_Delete__c = TRUE;
                    system.debug('dv id: ' + dv.Id);
                }
    
                update dvList;
            }

        }

        

    }

    private void setExpectedVariant(List<SBQQ__QuoteLine__c> qtLines, Map<Id,SObject> qtLinesMap){
        system.debug('setExpectedVariant called');
        string expvar;

        set<Id> qlIds = new Set<Id>();

        for ( SBQQ__QuoteLine__c ql: qtLines){
            if(ql.ZVP_Sales_Line_Header__c<>null && ql.SBQQ__ProductFamily__c=='Valpak Print'){
                qlIds.add(ql.id);
            }
        }
        if ( qlIds.size() == 0 ) return;    // No QL Lines to Process

        //get ql fields needed
        list<SBQQ__QuoteLine__c> qtLineList = new list<SBQQ__QuoteLine__c>([
            SELECT Id
            ,SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name
            ,SBQQ__Quote__r.SBQQ__StartDate__c
            ,SBQQ__Quantity__c
            ,ZVP_Imprinting__c
            ,SBQQ__Product__c
            ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c
            ,ZVP_Discount_Promotion__c
            ,ZVP_Sales_Line_Header__c
            ,SBQQ__ProductFamily__c
            ,ZVP_Expected_Variant__c
            FROM SBQQ__QuoteLine__c 
            WHERE Id IN :qlIds
        ]);         


        for(SBQQ__QuoteLine__c ql : qtLineList){
            //variants map to ql level that SLH sits 
            //system.debug('slh: ' + ql.ZVP_Sales_Line_Header__c);
            //system.debug('product family: ' + ql.SBQQ__ProductFamily__c);
            if(ql.ZVP_Sales_Line_Header__c<>null && ql.SBQQ__ProductFamily__c=='Valpak Print'){
                expvar = VariantCalculator.getVariant('Quote Line', null, ql);
                system.debug('expected variant: ' + expvar );
                if(ql.ZVP_Expected_Variant__c <> expvar){ 
                    ((SBQQ__QuoteLine__c)qtLinesMap.get(ql.Id)).ZVP_Expected_Variant__c = expvar;
                }
            }   // VPPrint and SLH
        }   // QL
      
    }   // Set Variant


    public void checkQuoteLineTax(List<SBQQ__QuoteLine__c> qtLines, Map<Id, SBQQ__QuoteLine__c> mapOldQtLines){

        Set<Id> candidateIds = new Set<Id>();

        for(SBQQ__QuoteLine__c newQl : qtLines){
            SBQQ__QuoteLine__c oldQl = mapOldQtLines.get(newQl.Id);

            if(oldQl == null || 
            newQl.SBQQ__Quantity__c != oldQl.SBQQ__Quantity__c || 
            newQl.SBQQ__NetTotal__c != oldQl.SBQQ__NetTotal__c){
                candidateIds.add(newQl.Id);
            }
        }

        if(candidateIds.isEmpty()) return;

        List<SBQQ__QuoteLine__c> quotelines = [
            SELECT Id, SBQQ__Quote__c
            FROM SBQQ__QuoteLine__c  
            WHERE Id IN :candidateIds
            AND SBQQ__NetTotal__c != 0
            AND SBQQ__EffectiveQuantity__c != 0
            AND ZVP_Discount_Promotion__c != 'CCO'
            AND SBQQ__Quote__r.ZVP_External_Id__c = null
            AND SBQQ__Quote__r.SBQQ__Status__c = 'Draft'
            AND SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c != null
            AND SBQQ__Product__r.blng__TaxRule__r.Name = 'Sovos Taxable Rule'
        ];

        Set<Id> queueQtIds = new Set<Id>();

        for(SBQQ__QuoteLine__c ql : quotelines){
            queueQtIds.add(ql.SBQQ__Quote__c);
        }

        if(!queueQtIds.isEmpty()){
            queueQuoteTax(queueQtIds);
        }

        /*
        set<Id> qlIds = CPQ_Utils.getIdSetFromList(qtLines, 'Id');
        set<Id> queueQtIds = new set<Id>();
        //get quote lines that would be eligible for sovos tax and determine if need to run tax
        List<SBQQ__QuoteLine__c> quotelines = new List<SBQQ__QuoteLine__c>([    SELECT Id, SBQQ__Quote__c, SBQQ__Product__r.blng__TaxRule__r.Name, SBQQ__Quantity__c, SBQQ__EffectiveQuantity__c, SBQQ__NetTotal__c, ZVP_Discount_Promotion__c
                                                                                FROM SBQQ__QuoteLine__c  
                                                                                WHERE SBQQ__Product__r.blng__TaxRule__r.Name = 'Sovos Taxable Rule' 
                                                                                and SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c <> null
                                                                                and ZVP_Discount_Promotion__c <> 'CCO'
                                                                                and SBQQ__NetTotal__c <> 0
                                                                                and SBQQ__EffectiveQuantity__c <> 0
                                                                                and SBQQ__Quote__r.ZVP_External_Id__c = null
                                                                                and SBQQ__Quote__r.SBQQ__Status__c = 'Draft'
                                                                                and id in :qlIds]);

        
        if(quotelines.size()>0){
            for(SBQQ__QuoteLine__c ql : quotelines){
                //update
                if(mapOldQtLines.containsKey(ql.Id)){
                    SBQQ__QuoteLine__c oldQl = mapOldQtLines.get(ql.Id);
                    //check for qty or price change
                    if(ql.SBQQ__Quantity__c <> oldQl.SBQQ__Quantity__c || ql.SBQQ__NetTotal__c <> oldQl.SBQQ__NetTotal__c){
                        queueQtIds.add(ql.SBQQ__Quote__c);
                    }
                } 
                //new line
                else{
                    queueQtIds.add(ql.SBQQ__Quote__c);
                }
            }

            
            if(queueQtIds.size()>0) queueQuoteTax(queueQtIds);

        }
*/
    }



    public void queueQuoteTax(set<Id> quoteIds){
        list<SBQQ__Quote__c> qtList = new list<SBQQ__Quote__c>([ SELECT Id, ZVP_Tax_Status__c
                                    FROM SBQQ__Quote__c
                                    WHERE Id IN :quoteIds
                                    AND ZVP_Tax_Status__c <> 'Queued' 
                                    AND ZVP_External_Id__c = null ]);

        if(qtList.size() > 0) {
            //queue tax
            for(SBQQ__Quote__c q : qtList){
                q.ZVP_Tax_Status__c = 'Queued';
            }

            update qtList;
        }

    }


    public void includeMarkUpDownFlag(List<SBQQ__QuoteLine__c> qtLines){

        for(SBQQ__QuoteLine__c ql : qtLines){
            //copy amendment upgraded ql value on insert - post amendment code handles

            //copy replace source ql value - replace code handles

            //false if CCO 
            if(ql.ZVP_Discount_Promotion__c == 'CCO' && ql.ZVP_Include_Markup_Down_Commissions__c == true){
                ql.ZVP_Include_Markup_Down_Commissions__c = false;
            }
        }
    }



 
    public static void CollectDesotoInfo(List<SBQQ__QuoteLine__c> qtLines, Map<Id,SObject> qtLinesMap){
        system.debug('CollectDesotoInfo called');
        
        
        Set<Id> qlIdNeedSlh = new Set<Id>();
        Set<Id> qlIdNeedDesotoData = new Set<Id>();
        for ( SBQQ__QuoteLine__c qlb: qtLines){
            if ( qlb.ZVP_is_Desoto_Scenario_Req__c == true && 
                qlb.SBQQ__RequiredBy__c != null && 
                qlb.ZVP_Desoto_Scenario__c != null){
                
                    qlIdNeedDesotoData.add(qlb.id);
            
            } // Desoto
            
        }   // QL
      

       if ( qlIdNeedDesotoData.size() == 0 ) return;
       
        if ( Util.isAsyncProcess()){
            DesotoInfoProcess_now( qlIdNeedDesotoData);
            }
        else {
            DesotoInfoProcess( qlIdNeedDesotoData);
            }
    }   // Desoto Collect Info

    
    @Future(callout=true)
    public static void DesotoInfoProcess(Set<Id> qlIds) {
        DesotoInfoProcess_now( qlIds);
    }
    public static void DesotoInfoProcess_now(Set<Id> qlIds) {
        system.debug('Desoto Call out Start here...');
    List<ZVP_Sales_Line_Header__c> slhUpdates = new List<ZVP_Sales_Line_Header__c>();
    Map<String, ZVP_Desoto_Deadlines__c> desotoDeadlineMap = new Map<String, ZVP_Desoto_Deadlines__c>();
        // Find the Quote Lines that have Parent SLH and are Desoto
        List<SBQQ__QuoteLine__c> lstqlUpdates = New List<SBQQ__QuoteLine__c>();
    List<SBQQ__QuoteLine__c> qls = [ select Id, name, ZVP_is_Desoto_Scenario_Req__c, 
                                ZVP_Desoto_Scenario__c,
                                SBQQ__Product__r.ZVP_Desoto_Product_Group__c,
                                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c 
                    from SBQQ__QuoteLine__c 
                        where id in :qlIds
                        and ZVP_Desoto_Scenario__c != null 
                        and ZVP_is_Desoto_Scenario_Req__c = true 
                        and SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c  != Null];
    if ( qls.size() == 0) Return;  // No Bundles Found
    

    Set<Id> slhIds = new Set<Id>();
    for ( SBQQ__QuoteLine__c ql: qls){
        if ( ql.ZVP_Desoto_Scenario__c == ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Desoto_Scenario__c) Continue;
        slhIds.add(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
        lstqlUpdates.add(ql);
    }
    if ( slhIds.size() == 0) Return;

    Map<Id, ZVP_Sales_Line_Header__c> mapSLH = new Map<Id, ZVP_Sales_Line_Header__c>([select Id, name, ZVP_Desoto_Scenario__c
                                                        from ZVP_Sales_Line_Header__c 
                                                        where id in :slhIds]);
        
     

    try {
            
      for( SBQQ__QuoteLine__c ql: lstqlUpdates){
          if ( mapSLH.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c) != null &&
                mapSLH.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c).ZVP_Desoto_Scenario__c == ql.ZVP_Desoto_Scenario__c)
           Continue;        // SLH Scenario Info Already Exists

        // Now Call Desoto API and Update to SLH
        String DesoNumStr = ql.ZVP_Desoto_Scenario__c.format().replaceAll(',','');
        QuoteExtController.DesotoScenario desotoInfo = QuoteExtController.getDesoto_Scenario_Details(DesoNumStr);
        if ( desotoInfo != null ){
            ZVP_Sales_Line_Header__c slh = mapSLH.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
            String dsDtTimestr = desotoInfo.MailDate;   // Comes as 1/1/2025 10:10:00 A.M
            slh.ZVP_Desoto_Scenario__c = ql.ZVP_Desoto_Scenario__c;
            slh.ZVP_Type__c = 'Desoto';
            slh.ZVP_Short_Name__c = desotoInfo.ScenarioName.trim().left(125);
            slh.ZVP_Outbound_Dist_Start_Date__c = util.string_to_Date(  dsDtTimestr.split(' ')[0] ); // First Value before Space
            slh.ZVP_Outbound_Dist_End_Date__c = slh.ZVP_Outbound_Dist_Start_Date__c;
            slh.ZVP_Issue_Code__c = desotoInfo.IssueCode;
            slh.ZVP_Insert_Code__c = desotoInfo.InsertCode;
            slh.ZVP_Outbound_Distribution_Qty__c = desotoInfo.DMIHomeCount;
          
            slhUpdates.add(slh);
        }
      } // QLs
// loop through the slh updates and collect the desto date from that slh not the ql start date
// Collect SLH-based week start dates & product groups
        Set<Date> slhWeekStarts = new Set<Date>();
        Set<String> productGroups = new Set<String>();
        
        for (ZVP_Sales_Line_Header__c slh : slhUpdates) {
            if (slh.ZVP_Outbound_Dist_Start_Date__c != null) {
                // This date IS the week start date
                system.debug('Dist Start Date...'+slh.ZVP_Outbound_Dist_Start_Date__c);
                slhWeekStarts.add(slh.ZVP_Outbound_Dist_Start_Date__c);
            }
        }
        
        // Product groups still come from Quote Lines
        for (SBQQ__QuoteLine__c ql : lstqlUpdates) {
            if (ql.SBQQ__Product__r.ZVP_Desoto_Product_Group__c != null) {
                productGroups.add(ql.SBQQ__Product__r.ZVP_Desoto_Product_Group__c);
            }
        }
        system.debug('Product Group...'+productGroups);
        // find all desto deadlines for those dates
        for (ZVP_Desoto_Deadlines__c d : [
            SELECT ZVP_Desoto_Product_Group__c,
            ZVP_Week_Start_Date__c,
            ZVP_Order_Art_Due__c,
            ZVP_Art_Deadline__c
            FROM ZVP_Desoto_Deadlines__c
            WHERE ZVP_Week_Start_Date__c IN :slhWeekStarts
            AND ZVP_Desoto_Product_Group__c IN :productGroups
        ]) {
            String key = d.ZVP_Desoto_Product_Group__c + '_' + d.ZVP_Week_Start_Date__c;
            desotoDeadlineMap.put(key, d);
        }
        // loop through each slh update and find rexpective deadline product group and week start date combination
        // and assign the ne fields
        
        for (ZVP_Sales_Line_Header__c slh : slhUpdates) {
            
            Date weekStart = slh.ZVP_Outbound_Dist_Start_Date__c;
            if (weekStart == null) continue;
            
            for (SBQQ__QuoteLine__c ql : lstqlUpdates) {
                if (ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != slh.Id) continue;
                
                String productGroup = ql.SBQQ__Product__r.ZVP_Desoto_Product_Group__c;
                if (productGroup == null) continue;
                
                String key = productGroup + '_' + weekStart;
                
                if (desotoDeadlineMap.containsKey(key)) {
                    ZVP_Desoto_Deadlines__c d = desotoDeadlineMap.get(key);
                    
                    if (d.ZVP_Order_Art_Due__c != null) {
                        slh.ZVP_Earliest_Order_Deadline__c =
                            Datetime.newInstance(
                                d.ZVP_Order_Art_Due__c.year(),
                                d.ZVP_Order_Art_Due__c.month(),
                                d.ZVP_Order_Art_Due__c.day(),
                                14, 0, 0
                            );
                    }
                    
                    if (d.ZVP_Art_Deadline__c != null) {
                        slh.ZVP_Earliest_Approved_Prf_Deadline__c =
                            Datetime.newInstance(
                                d.ZVP_Art_Deadline__c.year(),
                                d.ZVP_Art_Deadline__c.month(),
                                d.ZVP_Art_Deadline__c.day(),
                                14, 0, 0
                            );
                    }
                }
            }
        }

        if ( slhUpdates.size() > 0) 
            update slhUpdates;

        // Delete any Dist if Exists. Users may shift from Dist Product to Desoto Product
        Delete [ Select Id from ZVP_Distribution_Version__c where ZVP_Sales_Line_Header__c in :slhIds];     
    } 
    catch (Exception e) {
            System.debug('Desoto API Error:' + e.getMessage());
            Util.sendMail(UserInfo.getUserEmail(), 'Desoto API Error', e.getMessage() );
        }

    }   // Desoto API
    

    public static void manageQuoteCCOFlag(List<SBQQ__QuoteLine__c> qtLines, Map<Id, SBQQ__QuoteLine__c> mapOldQtLines){
        set<Id> qtIds = new Set<Id>();
        //check all quotes lines in quote if line is CCO or was CCO and now removed from CCO
        for(SBQQ__QuoteLine__c ql : qtLines){
            SBQQ__QuoteLine__c oldQl = null;
            if(mapOldQtLines != null ) {
                oldQl = mapOldQtLines.get(ql.Id);
            }
            //is CCO
            if(ql.ZVP_Discount_Promotion__c == 'CCO'){
             //   system.debug('CCO line found: ' + ql.Id);
                qtIds.add(ql.SBQQ__Quote__c);
            }
            //promo changed from CCO
            else if(ql.ZVP_Discount_Promotion__c != 'CCO' && oldQl != null && oldQl.ZVP_Discount_Promotion__c == 'CCO'){
              //  system.debug('discount promo changed');
                qtIds.add(ql.SBQQ__Quote__c);
            }
        }

        if(qtIds.size()>0){
            List<SBQQ__Quote__c> qtList = new List<SBQQ__Quote__c>([
                SELECT Id, ZVP_Contains_CCO__c, (SELECT Id FROM SBQQ__LineItems__r WHERE ZVP_Discount_Promotion__c = 'CCO')
                FROM SBQQ__Quote__c
                WHERE Id IN :qtIds
            ]);

            list<SBQQ__Quote__c> qtToUpdate = new List<SBQQ__Quote__c>();
            for(SBQQ__Quote__c qt : qtList){
                boolean containsCCO = qt.SBQQ__LineItems__r.size() > 0;
               // system.debug('Quote Id: ' + qt.Id + ' contains CCO: ' + containsCCO);
                if(qt.ZVP_Contains_CCO__c != containsCCO){
                 //   System.debug('Updating Quote Id: ' + qt.Id + ' orig ZVP_Contains_CCO__c: ' + qt.ZVP_Contains_CCO__c);
                    qt.ZVP_Contains_CCO__c = containsCCO;
                    qtToUpdate.add(qt);
                }
            }

            if(qtToUpdate.size()>0){
             //   system.debug('Updating Quotes with new ZVP_Contains_CCO__c value');
                update qtToUpdate;
            }
        }
    }
 
}