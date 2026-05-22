/* Increase Postal Rate by Amendment a Contract and Decommision Lines + Copy new Lines */
public without sharing class bkgjob_Contract_PostalRate_Increase implements Database.batchable<SObject>, Database.AllowsCallouts , Database.Stateful {

    Set<Id> ContIds = new Set<ID>();
    String fromContract = '';
    String toContract = '';
    public String currentStep;
    public String query;

    public String query0 = 'select Id, ContractNumber, Account.ZVP_Franchise__r.AccountNumber from Contract where ZVP_Postal_Increase_Process__c = \'Start\' and  ContractNumber >= :fromContract and ContractNumber  <= :toContract and  ZVP_Automation_Opt_Out__c = false' ;
    public String query1 = 'select Id, ContractNumber, Account.ZVP_Franchise__r.AccountNumber from Contract where ZVP_Postal_Increase_Process__c = \'Amended\' and ContractNumber >= :fromContract and ContractNumber  <= :toContract and  ZVP_Automation_Opt_Out__c = false ' ;
    public String query2 = 'select Id, ContractNumber, Account.ZVP_Franchise__r.AccountNumber from Contract where ZVP_Postal_Increase_Process__c = \'Decommissioned\' and  ContractNumber >= :fromContract and ContractNumber  <= :toContract and  ZVP_Automation_Opt_Out__c = false  ' ; 
    public String query3 = 'select Id, ContractNumber, Account.ZVP_Franchise__r.AccountNumber from Contract where ZVP_Postal_Increase_Process__c = \'Approved\' and ContractNumber >= :fromContract and ContractNumber  <= :toContract and  ZVP_Automation_Opt_Out__c = false  ' ;
    public static Date rate_increase_st_date =  Date.newInstance(2025, 07, 14); // ****Use this Date to Validate and Apply New Rates ************* 
  
    public Static Map<String, Decimal> productRates = new Map<String, Decimal>{
        'CL-2PS' => 1.00,
        'CL-2PSDIG' => 1.00,
        'CL-2PSSP' => 1.00,
        'CL-BCOVER' => 2.00,
        'CL-BCOVERDIG' => 2.00,
        'CL-BCOVERSP' => 2.00,
        'CL-BF' => 4.50,
        'CL-CI8P' => 7.00,
        'CL-CSIMM' => 5.70,
        'CL-CWC' => 9.80,
        'CL-EIP' => 8.30,
        'CL-FCOVER' => 2.00,
        'CL-FCOVERDIG' => 2.00,
        'CL-FCOVERSP' => 2.00,
        'CL-FP' => 0.70,
        'CL-FPDIG' => 0.70,
        'CL-FPSP' => 0.70,
        'CL-HHP' => 0.50,
        'CL-HHPDIG' => 0.50,
        'CL-HHPSP' => 0.50,
        'CL-HS' => 3.10,
        'CL-ICI8P' => 7.70,
        'CL-IEIP' => 8.20,
        'CL-IJIP' => 5.50,
        'CL-ILI2P' => 5.50,
        'CL-INDIG' => 4.70,
        'CL-IVEIP' => 5.90,
        'CL-IVEM' => 9.30,
        'CL-JIP' => 6.00,
        'CL-LI2P' => 4.60,
        'CL-MS' => 4.20,
        'CL-PP' => 6.90,
        'CL-TOAP' => 0.35,
        'CL-TOAPDIG' => 0.35,
        'CL-TOAPSP' => 0.35,
        'CL-VEIP' => 5.70,
        'CL-VEM' => 9.10,
        'CL-VS' => 3.70,
        'CL-WBC' => 0.90,
        'CL-WFC' => 0.90,
        'CL-WP02' => 0.60,
        'CL-WP03' => 0.60,
        'CL-WTPS' => 1.00,
        '2FP40_Local' => 16.00,
        '2FP40_Outbound' => 16.00,
        '2FP44_Local' => 16.00,
        '2FP44_Outbound' => 16.00,
        '3FP44_Local' => 27.50,
        '3FP44_Outbound' => 27.50,
        'C2P40_Local' => 16.00,
        'C2P40_Outbound' => 16.00,
        'C2P44_Local' => 16.00,
        'C2P44_Outbound' => 16.00,
        'CP40_Local' => 10.50,
        'CP40_Outbound' => 10.50,
        'CP44_Local' => 10.50,
        'CP44_Outbound' => 10.50,
        'OCB44-C_Local' => 20.00,
        'OCB44-C_Outbound' => 20.00,
        'OCB44-L_Local' => 20.00,
        'OCB44-L_Outbound' => 20.00,
        'CL-LDP_Postage' => 120.00,
        'SOLO_Postage_Saturated' => 0.249,
        'SOLO_Postage_LifeEvent' => 0.42,
        'SOLO_Postage_Targeted' => 0.42,
        'DAP44-C_Postage' => 1200.00,
        'DAP44-L_Postage' => 1200.00
    };
 
	
    public Static Map<String, Decimal> NeighborlyRates = new Map<String, Decimal>{
        
        '2FP40_Local' => 13.00,
        '2FP40_Outbound' => 13.00,
        '2FP44_Local' => 13.00,
        '2FP44_Outbound' => 13.00,
        
        'CP40_Local' => 11.00,
        'CP40_Outbound' => 11.00,
        'CP44_Local' => 11.00,
        'CP44_Outbound' => 11.00
        
    };
 
	
	

    
    public Static  Set<String> ExcludeMarkets = New Set<String>();

////---------------------------------------------------------------------------------------------/////////////

    public bkgjob_Contract_PostalRate_Increase(String Step, String fromContract, String toContract) {

        ExcludeMarkets.add('3072');     // Exlcude Clipper of National Sales

        this.currentStep = Step;
        this.fromContract = fromContract;
        this.toContract = toContract;
        switch on Step {
        when 'Start' {		 
            this.query = query0;
        }	
        when 'PostAmend'
            {		 
                this.query = query1;
            }	
        when 'Approval'
            {		 
                this.query = query2;
            }
        when 'ClientAgreed'
            {		 
                this.query = query3;
            }	
        when else {		  // default block, optional
        
        }

        }
    }
////---------------------------------------------------------------------------------------------/////////////

    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }

////---------------------------------------------------------------------------------------------/////////////

    public void execute(Database.BatchableContext BC, List<Contract> lstCont) {
        Set<Id> CIds = CPQ_Utils.getIdSetFromList(lstCont, 'Id');

        if ( this.currentStep == 'Start') {
            Contract_PostalRate_Increase_Start(CIds);
        }
        if ( this.currentStep == 'PostAmend') {
          
           Contract_PostalRate_Increase_PostAmend(CIds, rate_increase_st_date);
         
        }
        if ( this.currentStep == 'Approval') {
            Contract_PostalRate_Increase_Approval(CIds);
        }
        if ( this.currentStep == 'ClientAgreed') {
            Contract_PostalRate_Increase_ClientAgreed(CIds);
        }
        
        
    }
////---------------------------------------------------------------------------------------------/////////////

    public static void Contract_PostalRate_Increase_Start(Set<Id> CIds) {
        List<Contract> contracts = [ select Id, ContractNumber, Account.ZVP_Franchise__r.AccountNumber , ZVP_Postal_Increase_Process__c    
            from Contract where Id in :CIds];
        for ( Contract cont: contracts){
            if ( ExcludeMarkets.contains( cont.Account.ZVP_Franchise__r.AccountNumber) ) {
                continue;   // Exclude this Market Contract 
            }
            try {
                CPQ_ApiDataModels.QuoteModel  q1 = CPQ_ApiWrapper.ContractAmender(cont.id);
            system.debug('QM:' + q1);
            if ( q1.record <> null) {
                cont.ZVP_Postal_Increase_Process__c  = 'Amended';
            }
            }catch(Exception e) {
                System.debug('Amend - An exception occurred: ' + e.getMessage());
            } finally {
                }
            
            //Util.sendMail(UserInfo.getUserEmail(), 'Contract PostalRate Increase', 
            //            JSON.serialize(q1));
        }
        if ( contracts.size() > 0) {
            update contracts;   // Update new Flag
        }
        
    }
////---------------------------------------------------------------------------------------------/////////////

    public static void Contract_PostalRate_Increase_Approval(Set<Id> CIds) {
        List<Contract> contracts = [ select Id, Name, ZVP_Postal_Increase_Process__c    
            from Contract where Id in :CIds];
        for ( Contract cont: contracts){
            Id ContId = cont.id;

            List<SBQQ__Quote__c> quotes = [select Id, Name, ZVP_Approval_Required__c, OwnerId, SBQQ__Account__r.OwnerId,
                                SBQQ__Status__c, RecordTypeId, ZVP_Run_Calculator_Now__c 
                                    from SBQQ__Quote__c 
                                        where SBQQ__MasterContract__c = :ContId
                                            and SBQQ__Type__c = 'Amendment'
                                            and SBQQ__Status__c = 'Draft'];

            if ( quotes.size() == 0 ) continue;

            try {
                for ( SBQQ__Quote__c qt: quotes){
                    qt.OwnerId = qt.SBQQ__Account__r.OwnerId;
                    qt.ZVP_Approval_Required__c = false;
                    qt.SBQQ__Status__c = 'Approved';
                    qt.RecordTypeId = Util.getRecordType('ZVP_Franchise_CPQ_Locked_Quote');
                    qt.ZVP_Run_Calculator_Now__c = !qt.ZVP_Run_Calculator_Now__c;
                }
                update quotes;

                
            }catch(Exception e) {
                System.debug('Approved - An exception occurred: ' + e.getMessage());
            } finally {
                cont.ZVP_Postal_Increase_Process__c  = 'Approved';
            }
            

        }
        if ( contracts.size() > 0) {
            update contracts;   // Update new Flag
        }
        
    }

////---------------------------------------------------------------------------------------------/////////////
    
    public static void Contract_PostalRate_Increase_ClientAgreed(Set<Id> CIds) {
        List<Contract> contracts = [ select Id, Name, ZVP_Postal_Increase_Process__c    
            from Contract where Id in :CIds];
        for ( Contract cont: contracts){
            Id ContId = cont.id;

            List<SBQQ__Quote__c> quotes = [select Id,Name, ZVP_Client_Agreed_without_e_Signature__c,  ZVP_Signature_Status__c,
                                            SBQQ__Status__c, RecordTypeId
                                    from SBQQ__Quote__c 
                                        where SBQQ__MasterContract__c = :ContId
                                            and SBQQ__Type__c = 'Amendment'
                                            and SBQQ__Status__c = 'Approved'];

            if ( quotes.size() == 0 ) continue;

            try {
                for ( SBQQ__Quote__c qt: quotes){
                    qt.SBQQ__Status__c = 'Accepted';
                    qt.ZVP_Client_Agreed_without_e_Signature__c = true;
                    qt.ZVP_Signature_Status__c = 'Client Agreed';
                }
                update quotes;

                
            }catch(Exception e) {
                System.debug('Client Agreed - An exception occurred: ' + e.getMessage());
            } finally {
                cont.ZVP_Postal_Increase_Process__c  = 'Client Agreed';
            }
            

        }
        if ( contracts.size() > 0) {
            update contracts;   // Update new Flag
        }
        
    }
////---------------------------------------------------------------------------------------------/////////////

    public void finish(Database.BatchableContext BC) {
        
        System.debug('Finished processing');
        
    }
////---------------------------------------------------------------------------------------------/////////////

public static void Contract_PostalRate_Increase_PostAmend(Set<Id> CIds, date rate_increase_st_date) {
        
    Set<Id> slhIds = new Set<Id>();
    Set<Id> bundleIds = new Set<Id>();
   
    Map<Id, Product2> mapProd = new Map<Id, Product2 > ( 
                                    (List<Product2>) 
                                    CPQ_Utils.queryAllSObjectFields('Product2', '', 'WHERE IsActive = true') ) ;

    Map<Id, SBQQ__ProductOption__c> mapProdOpt = new Map<Id, SBQQ__ProductOption__c > ( 
                                (List<SBQQ__ProductOption__c>) 
                                Database.query('select Id, Name, SBQQ__ProductFamily__c, SBQQ__ProductCode__c,  ZVP_Distribution_Type__c   from SBQQ__ProductOption__c ')) ;
        //system.debug(mapProdOpt)   ;    
  
    List<Contract> contracts = [ select Id, Name,ContractNumber, Account.ZVP_Franchise__r.ZVP_Franchise_Status__c, 
                                        Account.ZVP_Advertiser_Group__c,
                                        ZVP_Postal_Increase_Process__c    
                from Contract 
                where Id in :CIds];

        if ( contracts.size() == 0) return;

        List<SBQQ__QuoteLine__c> ClonedFirstLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedSecondLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedThirdLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> DecommLines = new List<SBQQ__QuoteLine__c>();

        List<SBQQ__Quote__c> quotes = new List<SBQQ__Quote__c> ();

        Map<Id,String> CloneIdMap = new Map<Id,String>();
        Id QuoteId;
        String ParentcloneId;
        List<SBQQ__QuoteLine__c> quotelines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> sourcelines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> PRIsourcelines = new List<SBQQ__QuoteLine__c>();

        for ( Contract cont: contracts){

            Id ContId = cont.id;
            List<SBQQ__QuoteLine__c> QuoteLinesAll = [Select  Id, SBQQ__Number__c , SBQQ__Quote__c
                                                    from SBQQ__QuoteLine__c
                                                    where SBQQ__Quote__r.SBQQ__MasterContract__c = :ContId
                                                    and SBQQ__Quote__r.SBQQ__Type__c = 'Amendment'
                                                    and SBQQ__Quote__r.SBQQ__Status__c = 'Draft'
                                                    and SBQQ__Quote__r.ZVP_Post_Process_Progress__c = false 
                                                    order by SBQQ__Number__c desc 
                                                    ];

            if ( QuoteLinesAll.size() == 0 )    continue;

            Decimal NextLineNumber = (QuoteLinesAll[0].SBQQ__Number__c + 1);
            QuoteId = QuoteLinesAll[0].SBQQ__Quote__c;

            quotes = [select id, Name, OwnerId   , SBQQ__Account__r.OwnerId , ZVP_Sales_Campaign__r.Name
                                        from SBQQ__Quote__c where id = :QuoteId];

            // Read Quote Lines for Quote that are NOT Inprogress Post Process
            quotelines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c', 
                                                                    ' ,SBQQ__Quote__r.SBQQ__MasterContract__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c ' + 
                                                                    ' , SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Used__c ' +
                                                                    ' ,SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Used__r.ZVP_Start_Date__c' +
                                                                    ' , SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name ',
                                                    'WHERE SBQQ__Quote__c = \'' + QuoteId + '\'' + ' and SBQQ__Quote__r.ZVP_Post_Process_Progress__c = false ' +
                                                    ' ORDER BY SBQQ__Number__c');
            System.debug('quotelines' + JSON.serialize(quotelines));
            Long currentTimeMillis = System.currentTimeMillis();
            Boolean copy_bundle_lines = false;
            Boolean rateIncrease_products = false;
            // Now Collect ALl CCO Bundle Ids to Exlcude from the Process
            Set<Id> CCOBundleIds = New Set<Id>();
             for (SBQQ__QuoteLine__c ql: quotelines ) {
                if ( ql.ZVP_Discount_Promotion__c == 'CCO') {
                    CCOBundleIds.add(ql.id);
                    if ( ql.SBQQ__RequiredBy__c != null ) {
                        CCOBundleIds.add(ql.SBQQ__RequiredBy__c);       // Include Parent Line to Cover Wrap Products Bundles
                    }   

                }
                if ( ql.SBQQ__RequiredBy__c != null  && CCOBundleIds.contains(ql.SBQQ__RequiredBy__c) ){    // Parent of any Line is Part of CCO
                   CCOBundleIds.add(ql.id);     // This is to Include Dig/CT of Digital Wrapper
                }
             }

            // for Each Parent Bundle After Specified Date Clone to New Copy w/Keep Same Dates and Set the Old line to Zero
            for (SBQQ__QuoteLine__c ql: quotelines ) {
                if ( ql.SBQQ__Quote__r.SBQQ__MasterContract__c <> cont.id) continue;

                //if ( ql.ZVP_Discount_Promotion__c == 'CCO') continue;   // Skip CCO Bundles
                if ( CCOBundleIds.contains(ql.Id))  continue;       // skip part of CCO Bundle

                if ( ql.SBQQ__RequiredBy__c == null) {  // Source Top Bundle Line 
                    copy_bundle_lines = false;
                    

                    
                    if ( ql.SBQQ__EffectiveStartDate__c >=  rate_increase_st_date &&         // Start After 7/14
                        ( ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Used__c == null ||
                            ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Used__r.ZVP_Start_Date__c < rate_increase_st_date ) && // Old Rate Card
                        ( ql.SBQQ__ProductFamily__c == 'Valpak Print' || ql.SBQQ__ProductFamily__c == 'Clipper Print'  || ql.SBQQ__ProductFamily__c == 'Solo' ) ) {
                            copy_bundle_lines = true;          // Copy to Rate Increase for all Bundle Lines
                        }
                }   // Bundle Top Line

                if (  copy_bundle_lines == false)  continue;       // Not Not Required to Rate Increase
                
                // Shuld be Product from PRI List and Rate Card Should be Before or Postage Rate is Diffirent 
                 Decimal rateIncrease = productRates.get(ql.SBQQ__ProductCode__c);
                if ( rateIncrease <> null &&               // PRI Product 
                    ql.SBQQ__EffectiveStartDate__c >=  rate_increase_st_date &&
                    ( ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Used__c == null ||
                            ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Used__r.ZVP_Start_Date__c < rate_increase_st_date ||
                            ( ql.SBQQ__ProductCode__c.contains('Postage') && ql.SBQQ__ListPrice__c != rateIncrease ) )
                    ) {
                    rateIncrease_products = true;
                    bundleIds.add(ql.SBQQ__RequiredBy__c);      // Bundle has to Increase Rate
                    bundleIds.add(ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c);  // Grand Parent to Cover Lev 3
                }
                sourcelines.add(ql);
                if ( ql.ZVP_Sales_Line_Header__c <> null)
                    slhIds.add(ql.ZVP_Sales_Line_Header__c);

            }   // Quote Lines

            // Now Filter only Bundle Lines that Need Rate Increase
            for ( SBQQ__QuoteLine__c ql1: sourcelines){

                if ( bundleIds.contains(ql1.Id) || bundleIds.contains(ql1.SBQQ__RequiredBy__c) ) {
                   PRIsourcelines.add(ql1);
                   system.debug('PRI Source Line Number:' + ql1.SBQQ__Number__c);
                }
            }

                if ( PRIsourcelines.size() == 0)   return ;
                if ( rateIncrease_products == false )  return; // No Rate Increase Products

                // Now Create New Bundles and Decommission Source Bundles
                List<List<Sobject>> newResults = ZVP_QuoteLines_Update_Controller.create_newBundles(PRIsourcelines, true);
                ClonedFirstLines = (List<SBQQ__QuoteLine__c>) newResults[0];
                ClonedSecondLines = (List<SBQQ__QuoteLine__c>) newResults[1];
                ClonedThirdLines = (List<SBQQ__QuoteLine__c>) newResults[2];
                DecommLines = (List<SBQQ__QuoteLine__c>) newResults[3];

                for (SBQQ__QuoteLine__c ql1:ClonedFirstLines ){
                    
                    calculate_New_Rate(ql1, cont, mapProd.get(ql1.SBQQ__Product__c ), mapProdOpt.get(ql1.SBQQ__ProductOption__c), quotes[0]);
                    //ql1.ZVP_Include_Markup_Down_Commissions__c = false;
                }
                for (SBQQ__QuoteLine__c ql2:ClonedSecondLines ){
                    calculate_New_Rate(ql2, cont, mapProd.get(ql2.SBQQ__Product__c ), mapProdOpt.get(ql2.SBQQ__ProductOption__c), quotes[0]);
                    //ql2.ZVP_Include_Markup_Down_Commissions__c = false;
                }
                for (SBQQ__QuoteLine__c ql3:ClonedThirdLines ){
                    calculate_New_Rate(ql3, cont, mapProd.get(ql3.SBQQ__Product__c ), mapProdOpt.get(ql3.SBQQ__ProductOption__c), quotes[0]);
                    //ql3.ZVP_Include_Markup_Down_Commissions__c = false;
                }

            cont.ZVP_Postal_Increase_Process__c  = 'Decommissioned';
        }   // For Contratcs

        // now Insert New Lines and Update Decommission Lines
        Savepoint sp = Database.setSavepoint();

        try {
            // Disable CPQ triggers to prevent calculator service failures
            SBQQ.TriggerControl.disable();
            //for (SBQQ__QuoteLine__c qldecomm:DecommLines ){
                //qldecomm.ZVP_Include_Markup_Down_Commissions__c = false;
            //}

 
            System.debug('Inserting Quote Lines 1' + ClonedFirstLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedFirstLines, true), 'Quote Lines 1');
            System.debug('Inserting Quote Lines 2' + ClonedSecondLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedSecondLines, true), 'Quote Lines 2');
            System.debug('Inserting Quote Lines 3' + ClonedThirdLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedThirdLines, true), 'Quote Lines 3');

            System.debug('Updating Quote Lines Decommission' + DecommLines);
            CPQ_Utils.CheckSaveResults(Database.update(DecommLines, true), 'Quote Lines Decommission');


            // Maintain Dist Junction for New QLs
             Set<Id> jnsIds = CPQ_Utils.getIdSetFromList([Select Id, Name, ZVP_Distribution_Version__c
                                                         from ZVP_Job_NTA_Selection__c where ZVP_Sales_Line_Header__c in :slhIds], 'Id');
            JobNtaSelectionTriggerHelper.maintain_dist_junctionObject_now(jnsIds);
            SBQQ.TriggerControl.enable();

            if ( contracts.size() > 0) {
                update contracts;   // Update new Flag
            }
            /* Skip Calc of Quote Here 
            // Run QT Calc Now to Show Updated Lines w/ Price Edits
            SBQQ__Quote__c quote = [ select id, Name, ZVP_Run_Calculator_Now__c
                                    from SBQQ__Quote__c where id = :QuoteId];
            quote.ZVP_Run_Calculator_Now__c = !quote.ZVP_Run_Calculator_Now__c;
            update quote;
            */
        } catch (exception e) {
            Database.rollback(sp);
            SBQQ.TriggerControl.enable();
            System.debug('Decommissioned - An exception occurred: ' + e.getMessage());
            throw e;
        } finally {

        }

    }   // Post Amendment 

////---------------------------------------------------------------------------------------------/////////////

    public static void calculate_New_Rate(SBQQ__QuoteLine__c ql, contract cont , Product2 prod, SBQQ__ProductOption__c popt, SBQQ__Quote__c qt){ 
        
            List<String> advtGroups = new List<String>{ 'AIRE SERV', 
                                                    'DRYER VENT WIZARD', 
                                                    'FIVE STAR PAINTING', 
                                                    'GLASS DOCTOR', 
                                                    'HOUSEMASTER', 
                                                    'MOLLY MAID', 
                                                    'MOSQUITO JOE', 
                                                    'MR APPLIANCE', 
                                                    'MR ELECTRIC', 
                                                    'MR HANDYMAN', 
                                                    'MR ROOTER',  
                                                    'SHELF GENIE',  
                                                    'PRECISION GARAGE DOOR SERVICE', 
                                                    'PORTLAND GLASS', 
                                                    'RAINBOW INTERNATIONAL', 
                                                    'REAL PROPERTY MANAGEMENT', 
                                                    'THE GROUNDS GUY', 
                                                    'WINDOW GENIE', 
                                                    'JUNK KING', 
                                                    'LAWN PRIDE', 
                                                    'HOUSE MASTER', 
                                                    'PROTECT PAINTERS'  };
           // system.debug('Calc New Rate:' + ql.SBQQ__Number__c + ' - ' + prod.ProductCode + ' - ' + cont.ContractNumber);
            if ( ql.SBQQ__ListPrice__c == 0)    return; // Sold Free so No Increase

            if ( productRates.get(prod.ProductCode) == null ) return; // No Rate Increase Product

            Decimal rateIncrease = productRates.get(prod.ProductCode);
            system.debug('Rate Increase for ' + prod.ProductCode + ' is ' + rateIncrease);
            if ( qt.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program' ||
                        advtGroups.contains(cont.Account.ZVP_Advertiser_Group__c) ){
                system.debug('Neighborly Sale');
                if ( NeighborlyRates.get(prod.ProductCode) != null ){
                rateIncrease = NeighborlyRates.get(prod.ProductCode);   // Get Neighborly Rate
                system.debug('Nbrly Rate Increase for ' + prod.ProductCode + ' is ' + rateIncrease);
                }
            }
            
            
            if ( prod.ProductCode.contains('Postage')){
                ql.SBQQ__ListPrice__c =  rateIncrease;         // Apply New Rate
            }
            else {
                ql.SBQQ__ListPrice__c +=  rateIncrease;         // Add New Rate
            }
            
            system.debug(cont.ContractNumber + ' QL: ' + ql.SBQQ__Number__c + ' New Rate  for ' + prod.ProductCode + ' is ' + ql.SBQQ__ListPrice__c );
            ql.ZVP_Rate_Increase__c = true;      // Keep the Record as Rate Increased from Auto Process
            //ql.SBQQ__ListPrice__c = ql.SBQQ__ListPrice__c.setscale(2, RoundingMode.HALF_UP);   // Rounded Up to 2 Deci
            
            /*
            // Rate Increase for Lines only Print and Loc/Outbound in the New Bundle + Postage
            if ( prod.Family  == 'Valpak Print' && 
                    !prod.ProductCode.contains('G-ONPAK') && 
                    !prod.ProductCode.contains('DAP44') ){
                
                if (( popt?.ZVP_Distribution_Type__c == 'Local' || popt?.ZVP_Distribution_Type__c == 'Outbound') ){
                  //  ql.SBQQ__ListPrice__c += ql.SBQQ__ListPrice__c * 1.05 ;     // Blue Print 
                    
    
                ql.ZVP_Rate_Increase__c = true;      // Keep the Record as Rate Increased from Auto Process

                
                // Neighborly Campaign or Advt Group is in given List 
                if ( ql.SBQQ__ListPrice__c != 0){
                    if ( ql.SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program' ||
                        advtGroups.contains(cont.Account.ZVP_Advertiser_Group__c) ){
                        //if ( ql.SBQQ__ProductCode__c.StartsWith('C')){
                        if ( prod.ProductCode.StartsWith('C')){
                            ql.SBQQ__ListPrice__c = 21.30 * 10 ;      // for Neighborly 10 /M
                        }
                        else {
                            ql.SBQQ__ListPrice__c = 25.90  *  10 ;      // for Neighborly 10 /M
                        } 
                    }
                    else {
                            ql.SBQQ__ListPrice__c = ql.SBQQ__ListPrice__c + 5.00 ;  // for Others .05 * 10 = 5.00$
                    }
                }   // List Price
                }   // Loc / Outbound
            }   // VP Print
            */
                /*
                //qlnew.SBQQ__ListPrice__c = qlnew.SBQQ__ListPrice__c.setscale(2, RoundingMode.HALF_UP);   // Rounded Up to 2 Deci
                
                if ( prod.ProductCode.contains('DAP44')) {
                    if ( prod.ProductCode.contains ('_Postage')){
                        ql.SBQQ__ListPrice__c = ql.SBQQ__ListPrice__c + 50 ;         // PlusOne Postage 
                    }
                    else {
                        if (( popt?.ZVP_Distribution_Type__c == 'Local' || popt?.ZVP_Distribution_Type__c == 'Outbound') ){
                            ql.SBQQ__ListPrice__c = ql.SBQQ__ListPrice__c + 50 ;     // PlusOne 
                        }
                            
                    }
                }
                */

           

            /*
            if ( prod.Family  == 'Solo' ){
                if ( prod.ProductCode.contains ('_Postage')){
                    ql.SBQQ__ListPrice__c = ql.SBQQ__ListPrice__c + 5 ;         // Solo Postage 
                } 
                if ( prod.ProductCode.contains ('Postcard')){
                    ql.SBQQ__ListPrice__c = ql.SBQQ__ListPrice__c + 5 ;         // Solo Postcard 
                }
                ql.ZVP_Rate_Increase__c = true;      // Keep the Record as Rate Increased from Auto Process
            }
            */
        }
////---------------------------------------------------------------------------------------------/////////////
    
/*
    public static void Contract_PostalRate_Reversal_PostAmend(Set<Id> CIds,  date rate_increase_st_date) {
        

        List<String> blackListFields = new List<String>();
        blackListFields.add('SBQQ__Quote__c');
        blackListFields.add('SBQQ__RequiredBy__c');
        blackListFields.add('SBQQ__EffectiveStartDate__c');
        blackListFields.add('SBQQ__UpgradedQuantity__c');
        blackListFields.add('SBQQ__UpgradedSubscription__c');
        blackListFields.add('SBQQ__UpgradedAsset__c');
        blackListFields.add('SBQQ__Renewal__c');
        blackListFields.add('SBQQ__RenewedSubscription__c');
        blackListFields.add('SBQQ__RenewedAsset__c');
        blackListFields.add('ZVP_Quote_Start_Date__c');
        blackListFields.add('SBQQ__PriorQuantity__c');
        blackListFields.add('SBQQ__Existing__c');

        List<String> advtGroups = new List<String>{ 'AIRE SERV',
                                                'DRYER VENT WIZARD',
                                                'FIVE STAR PAINTING',
                                                'GLASS DOCTOR',
                                                'HOUSEMASTER',
                                                'MOLLY MAID',
                                                'MOSQUITO JOE',
                                                'MR APPLIANCE',
                                                'MR ELECTRIC',
                                                'MR HANDYMAN',
                                                'MR ROOTER',
                                                'PORTLAND GLASS',
                                                'RAINBOW INTERNATIONAL',
                                                'REAL PROPERTY MANAGEMENT',
                                                'THE GROUNDS GUY',
                                                'WINDOW GENIE' };


        Set<Id> oldSLHIds = new Set<Id>();
        List<ZVP_Sales_Line_Header__c> SeedSalesLineHeaders = new List<ZVP_Sales_Line_Header__c>();
        List<ZVP_Distribution_Version__c> SeedDistributionVersions = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Job_NTA_Selection__c> SeedJobNTASelections = new List<ZVP_Job_NTA_Selection__c>();

        List<ZVP_Sales_Line_Header__c> ClonedSalesLineHeaders = new List<ZVP_Sales_Line_Header__c>();
        List<ZVP_Distribution_Version__c> ClonedDistributionVersions = new List<ZVP_Distribution_Version__c>();
        Map<String, ZVP_Sales_Line_Header__c> ClonedHeaderIdToClonedHeaderMap = new Map<String, ZVP_Sales_Line_Header__c>();
        Map<String, List<ZVP_Distribution_Version__c>> ClonedHeaderIdToClonedVersionsMap = new Map<String, List<ZVP_Distribution_Version__c>>();
        List<ZVP_Job_NTA_Selection__c> updateJobNTASelections = new List<ZVP_Job_NTA_Selection__c>();

        List<Contract> contracts = [ select Id, Name, Account.ZVP_Franchise__r.ZVP_Franchise_Status__c, 
                                        Account.ZVP_Advertiser_Group__c, ZVP_Postal_Increase_Process__c    
            from Contract where Id in :CIds];


        List<SBQQ__QuoteLine__c> ClonedFirstLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedSecondLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedThirdLines = new List<SBQQ__QuoteLine__c>();

        List<SBQQ__Quote__c> quotes = new List<SBQQ__Quote__c> ();

        Map<Id,String> CloneIdMap = new Map<Id,String>();
        Id QuoteId;
        String ParentcloneId;
        List<SBQQ__QuoteLine__c> quotelines = new List<SBQQ__QuoteLine__c>();
        for ( Contract cont: contracts){
            Id ContId = cont.id;
            List<SBQQ__QuoteLine__c> QuoteLinesAll = [Select  Id, SBQQ__Number__c, SBQQ__Quote__c,
                                                    SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                                                    SBQQ__ListPrice__c, ZVP_Distribution_Type__c
                                                    from SBQQ__QuoteLine__c
                                                    where SBQQ__Quote__r.SBQQ__MasterContract__c = :ContId
                                                    and SBQQ__Quote__r.SBQQ__Type__c = 'Amendment'
                                                    and SBQQ__Quote__r.SBQQ__Status__c = 'Draft'
                                                    and SBQQ__Quote__r.ZVP_Post_Process_Progress__c = false 
                                                    order by SBQQ__Number__c desc 
                                                    ];

            if ( QuoteLinesAll.size() == 0 )    continue;

            // Collect Free Bundle Ids for 10/18$ Lines

            Set<Id> FreeBundleIds = new Set<ID>();
            for (SBQQ__QuoteLine__c ql: QuoteLinesAll){
            if ( ( ql.ZVP_Distribution_Type__c == 'Local' || ql.ZVP_Distribution_Type__c == 'Outbound') &&
                ( ql.SBQQ__ListPrice__c == 10 || ql.SBQQ__ListPrice__c == 18 ) ) {
                    FreeBundleIds.add(ql.SBQQ__RequiredBy__c);
                    if ( ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null)
                        FreeBundleIds.add(ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c);
                }
            }

            Decimal NextLineNumber = (QuoteLinesAll[0].SBQQ__Number__c + 1);
            QuoteId = QuoteLinesAll[0].SBQQ__Quote__c;

            quotes = [select id, Name, OwnerId   , SBQQ__Account__r.OwnerId , ZVP_Sales_Campaign__r.Name
                                        from SBQQ__Quote__c where id = :QuoteId];

            // Read Quote Lines for Quote that are NOT Inprogress Post Process
            quotelines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c', 
                                                                    ' ,SBQQ__Quote__r.SBQQ__MasterContract__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c ' + 
                                                                    ' , SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name ',

                                                    'WHERE SBQQ__Quote__c = \'' + QuoteId + '\'' + ' and SBQQ__Quote__r.ZVP_Post_Process_Progress__c = false ' +
                                                    ' ORDER BY SBQQ__Number__c');
            System.debug('quotelines' + JSON.serialize(quotelines));
            Long currentTimeMillis = System.currentTimeMillis();
            Boolean copy_bundle_lines = false;
            // for Each Parent Bundle After Specified Date Clone to New Copy w/Keep Same Dates and Set the Old line to Zero
            for (SBQQ__QuoteLine__c ql: quotelines ) {
                if ( ql.SBQQ__Quote__r.SBQQ__MasterContract__c <> cont.id) continue;


                if ( ql.SBQQ__RequiredBy__c == null) {  // Source Top Bundle Line VP Print (Not PlusOne) 
                    copy_bundle_lines = false;
                    if ( ql.SBQQ__EffectiveStartDate__c >=  rate_increase_st_date &&
                    ql.SBQQ__ProductFamily__c == 'Valpak Print' && 
                    !ql.SBQQ__ProductCode__c.contains('DAP44') && 
                    !ql.SBQQ__ProductCode__c.contains('G-ONPAK')) {
                        if ( FreeBundleIds.contains(ql.id)) { // Free Bundle
                            copy_bundle_lines = true;          // Copy to Rate Increase for all Bundle Lines
                        }
                        }
                }

                if (  copy_bundle_lines == false)  continue;       // Not Not Required to Rate Increase

                
                SBQQ__QuoteLine__c qlnew = new SBQQ__QuoteLine__c(SBQQ__Quote__c = ql.SBQQ__Quote__c);
                qlnew = (SBQQ__QuoteLine__c) CPQ_Utils.clone(ql, qlnew, 
                                        CPQ_Utils.getAllFieldsExceptBlacklist('SBQQ__QuoteLine__c', blackListFields, true));

                qlnew.SBQQ__UpgradedQuantity__c = null;
                qlnew.SBQQ__UpgradedSubscription__c = null;
                qlnew.SBQQ__UpgradedAsset__c = null;
                qlnew.SBQQ__PriorQuantity__c = null;

                qlnew.SBQQ__RequiredBy__r = null;

                String cloneId1 = QuoteId + '-' + currentTimeMillis + '-' + NextLineNumber;
                qlnew.ZVP_ParentCloneId__c = cloneId1;
                CloneIdMap.put(ql.id, cloneId1);        // Keep Clone Id Map
                system.debug('Line Clone Id: ' + NextLineNumber + ':' + cloneId1);

                qlnew.SBQQ__Number__c = NextLineNumber;
                // Rate Increase for Lines only Print and Loc/Outbound in the New Bundle
                if ( ql.SBQQ__ProductFamily__c == 'Valpak Print' && 
                    !ql.SBQQ__ProductCode__c.contains('DAP44') && 
                    !ql.SBQQ__ProductCode__c.contains('G-ONPAK') && 
                    ( ql.ZVP_Distribution_Type__c == 'Local' || ql.ZVP_Distribution_Type__c == 'Outbound') ){
                        // Neighborly Campaign or Advt Group is in given List 
                        if ( ql.SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program' ||
                            advtGroups.contains(cont.Account.ZVP_Advertiser_Group__c) ){

                            qlnew.SBQQ__ListPrice__c = 0  ;      // Back to Free
                        }
                        else {
                            qlnew.SBQQ__ListPrice__c = 0 ;      // Back to Free
                        }

                        //qlnew.SBQQ__ListPrice__c = qlnew.SBQQ__ListPrice__c.setscale(2, RoundingMode.HALF_UP);   // Rounded Up to 2 Deci
                        qlnew.ZVP_Rate_Increase__c = true;      // Keep the Record as Rate Increased from Auto Process
                }


                if ( ql.SBQQ__RequiredBy__c == null) {  // Source Top Bundle Line

                    ClonedFirstLines.add(qlnew);
                }
                else {
                    // Assign Parent Line
                    system.debug('Parent Clone Id: ' + ql.SBQQ__Number__c + ':' + CloneIdMap.get(ql.SBQQ__RequiredBy__c));
                    qlnew.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = CloneIdMap.get(ql.SBQQ__RequiredBy__c));

                    if ( ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null) {
                        ClonedThirdLines.add(qlnew); 
                    }
                    else {
                        ClonedSecondLines.add(qlnew);
                    }
                }
                
                NextLineNumber++;

                ql.SBQQ__Quantity__c = 0;           // Decommission Original Quote Line
                //ql.ZVP_Sales_Line_Header__c = null;     // Unlink the SLH so it will Not Delete Job/NTA Dist
                if ( ql.ZVP_Sales_Line_Header__c <> null)
                    oldSLHIds.add(ql.ZVP_Sales_Line_Header__c);

            }   // For QL

            // Create New SLH, Ver and Update Job NTA Selections
            if ( oldSLHIds.size() > 0 ){
                List<Object> results = CloneDistributionHandler.QueryCurrentDistribution(oldSLHIds);
                SeedSalesLineHeaders = (List<ZVP_Sales_Line_Header__c>) results[0];
                SeedDistributionVersions = (List<ZVP_Distribution_Version__c>) results[1];
                SeedJobNTASelections = (List<ZVP_Job_NTA_Selection__c>) results[2];
                Integer Counter = 0;
                for ( ZVP_Sales_Line_Header__c seedHeader:SeedSalesLineHeaders ){
                    Counter++;
                    ZVP_Sales_Line_Header__c clonedHeader = new ZVP_Sales_Line_Header__c();

                    clonedHeader = (ZVP_Sales_Line_Header__c)CPQ_Utils.clone(seedHeader, clonedHeader,
                        CPQ_Utils.getAllFieldsExceptBlacklist('ZVP_Sales_Line_Header__c', 
                        'LastModifiedDate,CreatedDate,CreatedBy'.split(','), true) );


                    String cloneId1 = seedHeader.Id + '-' + currentTimeMillis + '-' + Counter;
                    clonedHeader.ZVP_HeaderCloneId__c = cloneId1;
        
                    ClonedSalesLineHeaders.add(clonedHeader);
                    ClonedHeaderIdToClonedHeaderMap.put(cloneId1, clonedHeader);
                    ClonedHeaderIdToClonedVersionsMap.put(cloneId1, new List<ZVP_Distribution_Version__c>());
        
                    for(ZVP_Distribution_Version__c seedVersion : SeedDistributionVersions){
                        if ( seedVersion.ZVP_Sales_Line_Header__c <> seedHeader.id) Continue;       // Not Same SLH

                        Counter++;
                        ZVP_Distribution_Version__c clonedVersion = new ZVP_Distribution_Version__c();

                        clonedVersion = (ZVP_Distribution_Version__c)CPQ_Utils.clone(seedVersion, clonedVersion, 
                            CPQ_Utils.getAllFieldsExceptBlacklist('ZVP_Distribution_Version__c', 
                            'LastModifiedDate,CreatedDate,CreatedBy'.split(','), true));
        
                        String cloneId2 = seedVersion.Id + '-' + currentTimeMillis + '-' + Counter;
                        clonedVersion.ZVP_VersionCloneId__c = cloneId2;

        
                        ClonedDistributionVersions.add(clonedVersion);
                        ClonedHeaderIdToClonedVersionsMap.get(cloneId1).add(clonedVersion);
                    }   // Ver
            }   // Seed Slh

            SBQQ.TriggerControl.disable();

            System.debug('Inserting Sales Line Headers' + ClonedSalesLineHeaders);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedSalesLineHeaders, true), 'Sales Line Headers');
            Map<Id, Id> oldNewSLH = new Map<Id,Id>();
            Map<Id, Id> oldNewVer = new Map<Id,Id>();
            // Now Assign New SLH Id to New Versions
            for (String headerCloneId : clonedHeaderIdToClonedVersionsMap.keySet()) {

                List<ZVP_Distribution_Version__c> versions = clonedHeaderIdToClonedVersionsMap.get(headerCloneId);
                for (ZVP_Distribution_Version__c version : versions) {
                    oldNewSLH.put(version.ZVP_Sales_Line_Header__c, clonedHeaderIdToClonedHeaderMap.get(headerCloneId).Id);  // Old->New
                    version.ZVP_Sales_Line_Header__c = clonedHeaderIdToClonedHeaderMap.get(headerCloneId).Id;
                }
            }
            System.debug('oldNewSLH:' + oldNewSLH);
            System.debug('Inserting Distribution Versions' + ClonedDistributionVersions);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedDistributionVersions, true), 'Distribution Versions');
            // Prepare Map for Old Ver Id -> New Ver Id
            for ( ZVP_Distribution_Version__c ver: ClonedDistributionVersions){
                id oldid = ver.ZVP_VersionCloneId__c.split('-')[0]; // First Field of Cloned Key as Seed Ver Id
                oldNewVer.put(oldid, ver.id);
            }
            System.debug('oldNewVer:' + oldNewVer);
            // Now Map Job NTA Selection in New Ver Id, so Dist Will move to New SLH/Ver
            for ( ZVP_Job_NTA_Selection__c jnsel:SeedJobNTASelections ){
                jnsel.ZVP_Distribution_Version__c = oldNewVer.get(jnsel.ZVP_Distribution_Version__c);
                jnsel.ZVP_Upsert_Id__c = jnsel.ZVP_Distribution_Version__c + '-' + jnsel.ZVP_JobNTA__c;  // Ver+NTA Ids
                updateJobNTASelections.add(jnsel);
            }
            if ( updateJobNTASelections.size() > 0){
                update updateJobNTASelections;      // Update Job NTA Sel with New Ver
            }

    

                // Last Assign New SLH Id for Each Old SLH Id
            for ( SBQQ__QuoteLine__c qln:ClonedFirstLines ){
                if ( qln.ZVP_Sales_Line_Header__c <> null) {
                    qln.ZVP_Sales_Line_Header__c = oldNewSLH.get(qln.ZVP_Sales_Line_Header__c);
                }
            }
            for ( SBQQ__QuoteLine__c qln:ClonedSecondLines ){
                if ( qln.ZVP_Sales_Line_Header__c <> null) {
                    qln.ZVP_Sales_Line_Header__c = oldNewSLH.get(qln.ZVP_Sales_Line_Header__c);
                }
            }
            for ( SBQQ__QuoteLine__c qln:ClonedThirdLines ){
                if ( qln.ZVP_Sales_Line_Header__c <> null) {
                    qln.ZVP_Sales_Line_Header__c = oldNewSLH.get(qln.ZVP_Sales_Line_Header__c);
                }
            }
            
            }   // Old SLH


            // Assign Quote Account Owner
           // for ( SBQQ__Quote__c q: quotes){
           //     q.ownerId = q.SBQQ__Account__r.OwnerId;
           // }
            cont.ZVP_Postal_Increase_Process__c  = 'Decommissioned';
        }   // For Contratcs

        Savepoint sp = Database.setSavepoint();

        try {
            // Disable CPQ triggers to prevent calculator service failures
            SBQQ.TriggerControl.disable();

            update quotelines;
            
            System.debug('Inserting Quote Lines 1' + ClonedFirstLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedFirstLines, true), 'Quote Lines 1');
            System.debug('Inserting Quote Lines 2' + ClonedSecondLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedSecondLines, true), 'Quote Lines 2');
            System.debug('Inserting Quote Lines 3' + ClonedThirdLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedThirdLines, true), 'Quote Lines 3');
            

        } catch (exception e) {
            Database.rollback(sp);
            SBQQ.TriggerControl.enable();
            System.debug('Decommissioned - An exception occurred: ' + e.getMessage());
            throw e;
        } finally {
            // Turn CPQ triggers back on
           // SBQQ.TriggerControl.enable();
            if ( contracts.size() > 0) {
                update contracts;   // Update new Flag
            }
            // update quotes;  // Update Quotes to Recalc.

        }

    
        

    }
*/

/*
	//Step 1: Load the Contracts in Data loader with 'Start' for the Contracts required Postal Increase


	// Step 2: Take All Contracts w/ Start Flag and Run one by one
	Database.executeBatch(new bkgjob_Contract_PostalRate_Increase('Start', '00093253', '00093253'), 1);	


	// Step 3: Take All Contracts w/ Amednded Flag and Run one by one
	Database.executeBatch(new bkgjob_Contract_PostalRate_Increase('PostAmend', '00093253', '00093253'), 1);	

    // Note: Recalc All Quotes by Toggelling Run Calc Now at Quote Level

	// Step 4:Take All Contracts w/ Decomissioned Flag and Run one by one
	Database.executeBatch(new bkgjob_Contract_PostalRate_Increase('Approval', '00093253', '00093253'), 1);	

	// Step 5:Take All Contracts w/ Approved Flag and Run one by one
	Database.executeBatch(new bkgjob_Contract_PostalRate_Increase('ClientAgreed', '00093253', '00093253'), 1);	
*/

}