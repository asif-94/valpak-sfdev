// Simple Quote LWC Controller
public with sharing class SimpleQuoteController {
    /*
 implements  Queueable {
private Id QuoteId;
private String action;
private Set<String> distTyp;
//---------------------------------------------------------------------------------------------------------------------//   

    // Constructor to pass parameters
    public SimpleQuoteController(Id QuoteId, String action, Set<String> distTyp) {
        this.QuoteId = QuoteId;
        this.action = action;
        this.distTyp = distTyp;

    }

    // Execute method required by Queueable
    public void execute(QueueableContext context) {
        if (distTyp.size() > 0 ) {
        SBQQ.TriggerControl.disable();
        // Delete QLs that has No Dist ( so  Loc/Outbound w/o dist lines will be deleted)
        Delete [Select Id from SBQQ__QuoteLine__c 
            where SBQQ__Quote__c = :QuoteId
            and ZVP_Distribution_Type__c in :distTyp
            and (NOT SBQQ__ProductCode__c like 'CL-%' ) ];
        }
    }
        */
//---------------------------------------------------------------------------------------------------------------------//    
    @AuraEnabled(cacheable=true)  
    public static SimpleQuoteDefaults getDefaults(Id recordId  ) {
        SimpleQuoteDefaults def = New SimpleQuoteDefaults();
        system.debug('recordId:' + recordId);
        Id accountId;
        Id OpportunityId;
        String sObjectType = recordId.getSObjectType().getDescribe().getName();
        if ( sObjectType == 'Opportunity'){
            OpportunityId = recordId;
            accountId = [select id,Name, AccountId from Opportunity where id = :OpportunityId]?.AccountId;
        }
        else{
            accountId = recordId;
            List<Opportunity> lstOpt = [select Id, Name from Opportunity where AccountId = :accountId and IsClosed = false and SBQQ__PrimaryQuote__c = null order by CreatedDate ];
            if ( lstOpt.size() > 1){
                String err_message = 'You have multiple Open Opportunities for this Account.' +
                                ' Please go to the Opportunity to create your quote.' + '\n' + 
                                ' Open Opportunities List: ';
                                for ( Opportunity op: lstOpt){
                                    err_message +=  ' [' + op.Name +']' ;
                                }

                 Util.raiseError(err_message, 'Aura');
            }
        }
          
        Set<String> pgs = new Set<String>();

        if(accountId == null) return def;

            def.account = [SELECT Id, Name,Type, ZVP_Record_Type_Name__c, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber,
                ZVP_Franchise__r.ZVP_Account_Control__c, 
                ZVP_Franchise__r.ZVP_Quote_Price_Book__c, ZVP_Franchise__r.ZVP_Quote_Price_Book__r.Name 
                FROM Account 
                WHERE Id = :accountId];
            if (  def.account.ZVP_Record_Type_Name__c != 'ZVP_Franchise_Business_Account') {
                Util.raiseError('Account Type is Franchise, please change the Account Type to Other or Contact support if this is in error', 'Aura');
            }
            if (  def.account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c == null ) {
                Util.raiseError('Account->Market did not have have Price Book, So you can\'t Create Quotes. ', 'Aura');
            }
            Set<Id> prodIds = new Set<Id>();
            def.CCOAllowed = false;
            for ( PricebookEntry pbe : [select  Product2Id, ProductCode 
                from PricebookEntry 
            where Pricebook2Id = :def.account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c 
                and CurrencyIsoCode   = 'USD' 
                and IsActive = true 
                and ZVP_Product_End_Date__c = null
                and Product2.IsActive = true ] ){
                    prodIds.add(pbe.Product2Id);
                    if ( pbe.productCode == 'CL-CCODEAL'){
                        def.CCOAllowed = true;
                    }
            }

            for (SBQQ__ProductOption__c opt: [select Id, Name,SBQQ__ConfiguredSKU__r.Name, SBQQ__ConfiguredSKU__r.ZVP_Versioning__c,
                SBQQ__OptionalSKU__r.ZVP_Product_Group2__c, 
                SBQQ__Feature__r.Name,   SBQQ__ProductCode__c, SBQQ__OptionalSKU__r.ZVP_Versioning__c,
                SBQQ__OptionalSKU__r.Name, SBQQ__OptionalSKU__r.ProductCode, SBQQ__OptionalSKU__c  ,SBQQ__OptionalSKU__r.ZVP_Promos_Allowed__c  ,
                SBQQ__OptionalSKU__r.ZVP_Brands_Allowed__c    
                from SBQQ__ProductOption__c 
            where  SBQQ__ConfiguredSKU__c in :prodIds
            and  SBQQ__OptionalSKU__c in :prodIds
            and ( ( ZVP_Distribution_Type__c = 'Outbound' and SBQQ__OptionalSKU__r.ZVP_is_Clipper__c = true ) or  
                    ( SBQQ__OptionalSKU__r.ZVP_Line_Needs_Sales_Line_Header__c = true and SBQQ__OptionalSKU__r.Family = 'valpak Print'  ) or
                    ( SBQQ__ProductCode__c like '%P44%' and ZVP_Distribution_Type__c = 'Local' and SBQQ__ConfiguredSKU__r.ZVP_Line_Needs_Sales_Line_Header__c = true   ) )
            and  ( not SBQQ__ProductCode__c like 'C2P%' )
            and  ( not SBQQ__ProductCode__c like '3F%' )
            and  ( not SBQQ__ProductCode__c like '6F%' )
            and  ( not SBQQ__ProductCode__c like 'SI%' )
            order by SBQQ__OptionalSKU__r.ZVP_Product_Group2__c,SBQQ__OptionalSKU__r.SBQQ__SortOrder__c, SBQQ__Feature__r.Name, SBQQ__ProductCode__c ]){
                    if ( def.account.ZVP_Franchise__r.AccountNumber != '3072' &&  opt.SBQQ__ProductCode__c.contains('CL-CSI') ) continue;  // skip Non-NS Clipp CSI

                    //if (opt.SBQQ__ProductCode__c.contains('C2P') || opt.SBQQ__ProductCode__c.contains('3F') || 
                    //    opt.SBQQ__ProductCode__c.contains('6F') || opt.SBQQ__OptionalSKU__r.Name.contains('Supplied')) continue;    // Skip them 
                    opt.SBQQ__OptionalSKU__r.ProductCode = opt.SBQQ__OptionalSKU__r.ProductCode.replace('_Local','');   // Remove _Local in Code
                    if ( opt.SBQQ__Feature__c == null){
                        opt.SBQQ__OptionalSKU__r.Name = opt.SBQQ__ConfiguredSKU__r.Name;
                    }

                    opt.SBQQ__OptionalSKU__r.Name = opt.SBQQ__OptionalSKU__r.Name.replace('Local', opt.SBQQ__OptionalSKU__r.ProductCode);   // Replace Local Name w/ Prod Code
                    opt.SBQQ__OptionalSKU__r.Name = opt.SBQQ__OptionalSKU__r.Name.replace('Oversized Card, 2-Sided', 'Oversized');   // Replace Long Name 
                    if ( def.CCOAllowed == false )
                        opt.SBQQ__OptionalSKU__r.ZVP_Promos_Allowed__c = opt.SBQQ__OptionalSKU__r.ZVP_Promos_Allowed__c.replace('CCO','');
                    
                    def.products.add(opt);
                }

                
                

            for ( SBQQ__ProductOption__c opt: def.products){

                if ( opt.SBQQ__OptionalSKU__r.ZVP_Product_Group2__c != null) {
                    if ( opt.SBQQ__OptionalSKU__r.ZVP_Product_Group2__c.contains('Valpak') )
                        pgs.add(opt.SBQQ__OptionalSKU__r.ZVP_Product_Group2__c );
                    else 
                        pgs.add(opt.SBQQ__OptionalSKU__r.ZVP_Product_Group2__c + '-' + 
                                  ( ( opt.SBQQ__Feature__c == null) ? 'Other' : opt.SBQQ__Feature__r.Name) );
                }
            }
            for ( String s: pgs) {
              //  if ( s.contains('Circular') ||  s.contains('Supplied Insert') 
              //      ||  s.contains('3 Panel') ||  s.contains('6 Panel')  ) continue;
                def.productGroups.add(s);
            }
            def.productGroups.add('I will Choose Later');

        
        return def;
    }
//---------------------------------------------------------------------------------------------------------------------//
    @AuraEnabled(cacheable=true)
    public static SimpleQuoteMailingJobs getMailingJobs(String productGroup, Id productOptId) {
        SimpleQuoteMailingJobs mailJobsData = new SimpleQuoteMailingJobs();
        Set<Id> franNTAs = New Set<Id>();
        List<SBQQ__ProductOption__c> lstProdOpt  = [select Id, SBQQ__ConfiguredSKU__r.ProductCode, Name,SBQQ__ConfiguredSKU__r.Name, 
                    SBQQ__OptionalSKU__r.ZVP_Product_Group2__c, SBQQ__Feature__r.Name, SBQQ__OptionalSKU__r.ZVP_Brands_Allowed__c, 
                    SBQQ__OptionalSKU__r.ZVP_Promos_Allowed__c, SBQQ__OptionalSKU__r.Family, 
                        SBQQ__ProductCode__c,SBQQ__OptionalSKU__r.Name, SBQQ__OptionalSKU__r.ZVP_Deadline_Type__c, SBQQ__OptionalSKU__c      
                    from SBQQ__ProductOption__c 
                where id = :productOptId];
        SBQQ__ProductOption__c opt = lstProdOpt[0];
        string savewrpStsChk = '%XXXX%';
        Set<String> brandsSet = new Set<String>();
        Boolean selectSubNTAs = false;
        if (opt.SBQQ__OptionalSKU__r.Family == 'Clipper Print'){
            List<String> brands = opt.SBQQ__OptionalSKU__r.ZVP_Brands_Allowed__c?.split(',');
            if ( brands == null )   return null;
            for (String b: brands) {
                brandsSet.add(b.trim());
            }
            switch on opt.SBQQ__ProductCode__c {
                when 'CL-WFC' {
                    savewrpStsChk = '%1%';
                }
                when 'CL-WP02' {
                    savewrpStsChk = '%2%';
                }
                when 'CL-WP03' {
                    savewrpStsChk = '%3%';
                }
                when 'CL-WTPS' {
                    savewrpStsChk = '%2%';
                }
                when 'CL-WBC' {
                    savewrpStsChk = '%4%';
                }
                when else {
                    
                }
            }
            // Off Pages/LDPP Select Sub-NTAs 
            if (opt.SBQQ__ConfiguredSKU__r.ProductCode == 'CL-OFFPAGE' || opt.SBQQ__ConfiguredSKU__r.ProductCode == 'CL-LDPP')
                selectSubNTAs = true;       
        }
        else {
            brandsSet.add('Valpak Blue Envelope [00]');
        }
        system.debug('brandsSet:' + brandsSet);
        List<ZVP_Job__c> lstJobs = new List<ZVP_Job__c>();
        // Find the Future Jobs for the Brands first and Find Details
        Set<Id> jobIds = CPQ_Utils.getIdSetFromList([Select Id  from ZVP_Job__c where ZVP_MailDate__c > TODAY and ZVP_Brand__c in :brandsSet], 'Id')   ;

        for ( ZVP_Job__c j: [SELECT Id, Name,ZVP_MailDate__c,  ZVP_Mail_Date_Formatted__c,ZVP_Brand__c,
        ZVP_Franchise__c, ZVP_Franchise_ID__c,  ZVP_Job_Franchise_Display_Name__c,
        ZVP_MP_YEAR__c, ZVP_MP_MONTH__c, ZVP_MP_CYCLE__c, ZVP_Sig_LOFDT__c, ZVP_PlusOne_LOF__c, ZVP_Sig_ATPDT__c,
        ZVP_Nsig_ATPDT__c, ZVP_PlusOne_ATP__c
        ,
        ( select Id, Name, ZVP_NTA__c, ZVP_NTA_Desc__c, ZVP_NTA_Qty__c, toLabel(ZVP_JOBNTA_Status__c), ZVP_Job_NTA_Info_Display__c,
            ZVP_Legacy_Issue__c, ZVP_FranchiseNTA_Lookup__r.ZVP_Legacy_Id__c, ZVP_FranchiseNTA_Lookup__c, ZVP_FranchiseNTA_Lookup__r.Name,
             ZVP_is_Sub_NTA__c, ZVP_Job__r.ZVP_Brand__c 
            from Job_NTAs__r where ZVP_Delete_Flag__c = false 
                and ( ( ZVP_Job__r.ZVP_Brand__c = 'Save [16]' and  ZVP_Wrap_Available_Status__c like :savewrpStsChk ) or ( ZVP_Job__r.ZVP_Brand__c != 'Save [16]' ) )
                and ZVP_is_Sub_NTA__c = :selectSubNTAs 
                and ZVP_FranchiseNTA_Lookup__c != null 
                order by Name ) 
        from ZVP_Job__c 
            where id in :jobIds
            and ZVP_MailDate__c > TODAY 
            and ZVP_Brand__c in :brandsSet
            and ZVP_Delete_Flag__c = false
            order by ZVP_Job_Franchise_Display_Name__c, ZVP_MailDate__c ]){
                
             
                Datetime deadlineTime;
                

                //if ( j.Job_NTAs__r == null  ) continue;       // No NTAs 
                Integer count=0;
                for ( ZVP_JobNTA__c jn: j.Job_NTAs__r){
                    franNTAs.add(jn.ZVP_FranchiseNTA_Lookup__c);
                    count++;
               }
                if ( count == 0 ) continue;

                // Check Deadline Time If No Late Amendment Permission Allowed
                if ( !FeatureManagement.checkPermission('ZVP_Allow_Late_Amendments') ){

                    if ( j.ZVP_Brand__c == 'Save [16]' ) {  
                        deadlineTime = j.ZVP_PlusOne_LOF__c; }      
                    else if ( opt.SBQQ__OptionalSKU__r.ZVP_Deadline_Type__c == 'OffPage'  ) {
                        deadlineTime = j.ZVP_PlusOne_LOF__c; }
                    else if ( opt.SBQQ__OptionalSKU__r.ZVP_Deadline_Type__c == 'OnPage'   ) {
                            deadlineTime = j.ZVP_Sig_LOFDT__c; }
                    else if ( opt.SBQQ__OptionalSKU__r.ZVP_Deadline_Type__c == 'Signature'   ) {
                                deadlineTime = j.ZVP_Sig_ATPDT__c; }
                    else if ( opt.SBQQ__OptionalSKU__r.ZVP_Deadline_Type__c == 'Non-Signature'   ) {
                                    deadlineTime = j.ZVP_Nsig_ATPDT__c; }
                    else if ( opt.SBQQ__OptionalSKU__r.ZVP_Deadline_Type__c == 'PlusOne'   ) {
                                        deadlineTime = j.ZVP_PlusOne_ATP__c; }
                    else {
                        deadlineTime = j.ZVP_Sig_ATPDT__c; }
                
                    if ( deadlineTime != null && deadlineTime < system.now() ) continue;    // No Deadline or Deadline Passed skip Job 
                }
                

                lstJobs.add(j);

                
            }
            mailJobsData.jobs = lstJobs;

            AggregateResult[] groupedResults   = [SELECT ZVP_ZIP_Code__c zip , ZVP_FranchiseNTA__r.Name frNTA,  Count(Id) countrecs
                        FROM ZVP_Franchise_NTA_Route__c
                        WHERE ZVP_FranchiseNTA__c in :franNTAs 
                        GROUP BY ZVP_ZIP_Code__c, ZVP_FranchiseNTA__r.Name];
                    for (AggregateResult ar : groupedResults)  {
                        //System.debug('zip' + ar.get('zip'));
                        //System.debug('frNTA' + ar.get('frNTA'));
                        mailJobsData.ntarouts.add(ar.get('zip') + ':' + ar.get('frNTA') );
                    }

            return mailJobsData; 
    }
//---------------------------------------------------------------------------------------------------------------------//
    @AuraEnabled
    public static Datetime createQuoteBundle(Id recordId, Id accountId, String productGroup, Id productOptId, SBQQ__Quote__c quote, Integer frequency,
                            Boolean CCOAllowed, Decimal CCODealPrice, Decimal CCODealValue , Integer counter, Integer bundleNumber) {

        system.debug('recordId:' + recordId);
        system.debug('accountId:' + accountId);
        system.debug('productGroup:' + productGroup);
        system.debug('productOptId:' + productOptId);
        system.debug('quote:' + quote);
        system.debug('bundleNumber:' + bundleNumber);
        system.debug('counter:'+ counter);

        Id quoteId;
        Datetime currentTime = system.now();
        if ( quote == null && counter > 1)  return currentTime;     // Second Time Save, so Don't create another Quote

        if ( quote != null){    // Use Current Quote
            quoteId = quote.Id;
        }

        if ( accountId == null || productGroup == null ) return null;
       // if ( productGroup == 'I will Choose Later'){    // Create QT in SYNC Mode
       //     createQuoteandBundleNow(accountId, productGroup, productOptId, quoteId, frequency, CCOAllowed, CCODealPrice, CCODealValue);
       // }
       // else {   // Create Quote in FUTURE Mode (ASYNC)
            createQuoteandBundleFuture(recordId,accountId, productGroup, productOptId, quoteId, frequency, CCOAllowed, CCODealPrice, CCODealValue, bundleNumber);
       // }
        
        return currentTime;
    }
//---------------------------------------------------------------------------------------------------------------------//    
    @future
    public static void createQuoteandBundleFuture(Id recordId, Id accountId, String productGroup, Id productOptId , Id quoteId, Integer frequency,
                                        Boolean CCOAllowed, Decimal CCODealPrice, Decimal CCODealValue , Integer bundleNumber ) {
        createQuoteandBundleNow(recordId, accountId, productGroup, productOptId, quoteId, frequency, CCOAllowed, CCODealPrice, CCODealValue, bundleNumber);
    }
    public static void createQuoteandBundleNow(Id recordId, Id accountId, String productGroup, Id productOptId , Id quoteId, Integer frequency,
                                            Boolean CCOAllowed, Decimal CCODealPrice, Decimal CCODealValue , Integer bundleNumber ) {

        system.debug('recordId:' + recordId);
        system.debug('bundleNumber:' + bundleNumber);
        Id OpportunityId;

        String sObjectType = recordId.getSObjectType().getDescribe().getName();
        if ( sObjectType == 'Opportunity'){
            OpportunityId = recordId;       // Use this Oppt For New Quote
        }

        // Create Quote Header First, if Quote Id Did not Pass
        if ( quoteId == null){    // Created New Quote
        try {
            SBQQ__Quote__c quote = CreateOpptandQuote(accountId,frequency, OpportunityId, true);   // Create and Save Quote First
            quoteId = quote.Id;
            system.debug('quoteId:' + quoteId);
        } catch (Exception e) {
            Util.sendMail(UserInfo.getUserEmail(), 'Simple Quote Creation Failed', e.getMessage()) ;
        }
        }
        // User did not choose Product , so Only QT Header
        if ( productGroup == 'I will Choose Later') return;   // Only Quote Header

        if ( quoteId == null){
               Util.sendMail(UserInfo.getUserEmail(), 'Create Quick Quote Failed', 'Please create quote header first.') ;
                return;
        }
        // Now Add Bundle for the Product Option as Choosen Pproduct
        Id headerProductId;
        String headerProductCode ;
        Id lineProductId;
        String lineProductCode;
		//CPQ_ApiDataModels.QuoteModel quoteModel;
        Integer Line_number = 0;
        
        SBQQ__Quote__c Quote = [ select id, Name, SBQQ__PriceBook__c, CurrencyIsoCode ,ZVP_Run_Calculator_Now__c,
                    SBQQ__Account__r.ZVP_Franchise__c, ZVP_Account_Name__c,
                    SBQQ__Account__r.ZVP_Franchise__r.AccountNumber,
                    ZVP_Is_New_Client_for_Artwork__c, ZVP_Franchise_Status__c
                    from SBQQ__Quote__c
                        where id = :quoteId];
        for ( SBQQ__ProductOption__c opt: [ SELECT Id , Name,SBQQ__ConfiguredSKU__c, SBQQ__ConfiguredSKU__r.Name , SBQQ__ConfiguredSKU__r.ProductCode,
            SBQQ__OptionalSKU__c,  SBQQ__OptionalSKU__r.Name, SBQQ__OptionalSKU__r.ProductCode  
                    from SBQQ__ProductOption__c 
                    where Id = :productOptId]) {
                headerProductId = opt.SBQQ__ConfiguredSKU__c;
                headerProductCode = opt.SBQQ__ConfiguredSKU__r.ProductCode; 
                if ( opt.SBQQ__OptionalSKU__r.ProductCode.contains('_Local')){  // For Local Options Select Parent Product as Selection
                    lineProductId = opt.SBQQ__ConfiguredSKU__c;
                    lineProductCode = opt.SBQQ__ConfiguredSKU__r.ProductCode; 
                }
                else {
                    lineProductId = opt.SBQQ__OptionalSKU__c;
                    lineProductCode = opt.SBQQ__OptionalSKU__r.ProductCode; 
                }
                 
                                                   
            }
            
  

        // Read All Required Products and Product Options
        map<ID, Product2> mapProduct2 = new map<ID,Product2> ((List<Product2>) CPQ_Utils.queryAllSObjectFields('Product2', '', 'where IsActive = true'));


        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('SBQQ__ProductOption__c') +
                ' ,SBQQ__ConfiguredSKU__r.Name,SBQQ__ConfiguredSKU__r.ProductCode, SBQQ__OptionalSKU__r.Name, SBQQ__OptionalSKU__r.ProductCode' +
                ' ,SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c, SBQQ__OptionalSKU__r.Family ' +
                ' FROM  SBQQ__ProductOption__c ' + ' where SBQQ__ConfiguredSKU__r.IsActive = true ' +
                'order by SBQQ__ConfiguredSKU__c, SBQQ__Number__c ';

        List<SBQQ__ProductOption__c> prodOptions =  Database.query(soql);

        Map<String, List<SObject>> mapProdOpt = CPQ_Utils.getMapWithListFromSObjectListPropAny(prodOptions,'SBQQ__ConfiguredSKU__c');

        // Find All Price Book Entries
        Map<Id,PricebookEntry> pbeMap = new Map<Id,PricebookEntry>();
        for ( PricebookEntry pe: [select  id, Name, Product2Id
                            from PricebookEntry 
                            where Pricebook2Id = :Quote.SBQQ__PriceBook__c
                            and CurrencyIsoCode   = 'USD' 
                            and IsActive = true 
                            and Product2.IsActive = true ]){
            pbeMap.put(pe.Product2Id, pe);
        }

        // Find Max QL Number, because there may be one Bundle already Exists

        for ( SBQQ__QuoteLine__c ql: [select Id, Name, SBQQ__Number__c from SBQQ__QuoteLine__c  
                                    where SBQQ__Quote__c = :quoteId
                                            order by SBQQ__Number__c desc Limit 1 ])    {
                Line_number = (Integer) ql.SBQQ__Number__c;
        }
        Line_number++;  // Start with Next QL Number

        // Start Fill Up L1-L3 Quote Lines as per User Input Requests
        List<SBQQ__QuoteLine__c> L1quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L2quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L3quoteLines = new LIst<SBQQ__QuoteLine__c>();

        
        // Add Level 1 Line (This Could be Wrapper or Print Product)
        system.debug('headerProduct :' + mapProduct2.get(headerProductId));
        SBQQ__QuoteLine__c ql1 = get_newql(Quote, mapProduct2.get(headerProductId));
        ql1.SBQQ__PricebookEntryId__c = pbeMap.get(ql1.SBQQ__Product__c).Id;
        Long currentTimeMillis = System.currentTimeMillis();
        String cloneId1 = Quote.Id + '-' + currentTimeMillis + '-' + Line_number;
        ql1.ZVP_ParentCloneId__c = cloneId1;
        ql1.SBQQ__Number__c = Line_number++;
        L1quoteLines.add(ql1);

        // Add Level 2 Lines (This Could be Print Product or Loc/Outbound Options)
        Id level2_productId;
        List<SBQQ__ProductOption__c> lstProdOpt = (LIst<SBQQ__ProductOption__c>) mapProdOpt.get(headerProductId);
        for ( SBQQ__ProductOption__c opt: lstProdOpt ) {

            system.debug('L1 Opt Sku :' + mapProduct2.get(opt.SBQQ__OptionalSKU__c));
            if ( pbeMap.get(opt.SBQQ__OptionalSKU__c) == null)  continue;  // Not Valid Price Book Entry 
            SBQQ__QuoteLine__c ql2 = get_newql(Quote, mapProduct2.get(opt.SBQQ__OptionalSKU__c));
            ql2.SBQQ__PricebookEntryId__c = pbeMap.get(ql2.SBQQ__Product__c).Id;
            // If Wrapper and Print Product Pre-selected then set to Not Selected so Program will Select Required
            if ( headerProductCode.contains('Wrapper_') && opt.SBQQ__OptionalSKU__r.Family.contains('Print') && opt.SBQQ__Selected__c ){
                opt.SBQQ__Selected__c = false;
            }
            // Use Opt Quatity if Default Option Selected
            if ( opt.SBQQ__Selected__c)
                ql2.SBQQ__Quantity__c = opt.SBQQ__Quantity__c;
            else
                ql2.SBQQ__Quantity__c = 0;

            if ( headerProductCode.contains('Wrapper_')){
                if (opt.SBQQ__OptionalSKU__r.ProductCode == lineProductCode  ) {
                    // L2 Print Product
                    level2_productId = opt.SBQQ__OptionalSKU__c;
                    ql2.SBQQ__Quantity__c = 1;
                }
            }		// Wraper
            else {
                // Non Wrapper Lines All
                system.debug('Not Wrapper Line:' + opt.SBQQ__OptionalSKU__r.ProductCode );
                if (opt.SBQQ__OptionalSKU__r.ProductCode == lineProductCode  || opt.SBQQ__ConfiguredSKU__r.ProductCode == lineProductCode ) {
                    if ( opt.ZVP_Distribution_Type__c == 'Local' )
                        ql2.SBQQ__Quantity__c = 1;
                    if ( opt.ZVP_Distribution_Type__c == 'Outbound' )
                        ql2.SBQQ__Quantity__c = 1;
                }
                // Add CCO If Deal Price is > 0
                if ( CCOAllowed && CCODealPrice > 0 && opt.SBQQ__OptionalSKU__r.ProductCode == 'CL-CCODEAL'){
                    ql2.SBQQ__Quantity__c = 1;
                    ql2.ZVP_CCO_Deal_Price__c = CCODealPrice;
                    ql2.ZVP_CCO_Deal_Value__c = CCODealValue;
                    ql2.ZVP_CCO_Deal_Options__c = 'Custom';
                }
            }
            if ( ql2.SBQQ__Quantity__c == 0) Continue; // Only Qty > 0 Lines
            ql2.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);

            String cloneId2 = Quote.Id + '-' + currentTimeMillis + '-' + Line_number;
            ql2.ZVP_ParentCloneId__c = cloneId2;
            ql2.SBQQ__Number__c = Line_number++;
            ql2 = set_option_value(ql2, opt);       // Set all Option Values
            ql2.SBQQ__OptionLevel__c = 1;
            
            
            L2quoteLines.add(ql2);

            // Now Add Level 3 Optons for Print Product
            if ( level2_productId <> null &&  headerProductCode.contains('Wrapper_') ){
                List<SBQQ__ProductOption__c> lstProdOpt2 = (LIst<SBQQ__ProductOption__c>) mapProdOpt.get(level2_productId);
                for ( SBQQ__ProductOption__c opt2: lstProdOpt2 ) {
                    system.debug('L2 Opt Sku :' + mapProduct2.get(opt2.SBQQ__OptionalSKU__c));
                    if ( pbeMap.get(opt2.SBQQ__OptionalSKU__c) == null ) continue;       // No Price Book Entry 
                    SBQQ__QuoteLine__c ql3 = get_newql(Quote, mapProduct2.get(opt2.SBQQ__OptionalSKU__c));
                    ql3.SBQQ__PricebookEntryId__c = pbeMap.get(ql3.SBQQ__Product__c).Id;
                    ql3.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId2);
                    // Use Opt Quatity if Default Option Selected
                    if ( opt2.SBQQ__Selected__c)
                        ql3.SBQQ__Quantity__c = opt2.SBQQ__Quantity__c;
                    else
                        ql3.SBQQ__Quantity__c = 0;

                    if ( opt2.ZVP_Distribution_Type__c == 'Local'  )
                        ql3.SBQQ__Quantity__c = 1;
                    if ( opt2.ZVP_Distribution_Type__c == 'Outbound'  )
                        ql3.SBQQ__Quantity__c = 1;
                    
                    // Add CCO If Deal Price is > 0
                    if ( CCOAllowed && CCODealPrice > 0 && opt2.SBQQ__OptionalSKU__r.ProductCode == 'CL-CCODEAL'){
                        ql3.SBQQ__Quantity__c = 1;
                        ql3.ZVP_CCO_Deal_Price__c = CCODealPrice;
                        ql3.ZVP_CCO_Deal_Value__c = CCODealValue;
                        ql3.ZVP_CCO_Deal_Options__c = 'Custom';
                    }

                    String cloneId3 = Quote.Id + '-' + currentTimeMillis + '-' + Line_number;
                    ql3.ZVP_ParentCloneId__c = cloneId3;
                    ql3.SBQQ__Number__c = Line_number++;
                    ql3 = set_option_value(ql3, opt2);  // Set all Option Values

                    ql3.SBQQ__OptionLevel__c = 2;

                    level2_productId = null;		// So it will Not Process for Other Products
                    if ( ql3.SBQQ__Quantity__c == 0)Continue; // Only Qty > 0 Lines
                    L3quoteLines.add(ql3);
                }  // Lev 3 Opt
            }	// Lev 2 Prod Lines

        }	// Options
        for (SBQQ__QuoteLine__c ql: L2quoteLines){
            system.debug('Line:' + ql.SBQQ__Number__c + ql.ZVP_ParentCloneId__c + ql.SBQQ__RequiredBy__r);
        }

        //  Add Default ArtWork Initiation Fee for O&O , New Account for 1st Bundle
        if ( Quote.ZVP_Franchise_Status__c == 'Owned & Operated' &&  
            Quote.ZVP_Is_New_Client_for_Artwork__c == true && 
            Quote.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber != '3072' && 
            bundleNumber == 1){
            Id Artwork_Initiation_FeeId = [select id from Product2 where ProductCode = 'Artwork_Initiation_Fee' Limit 1]?.Id;
            if ( Artwork_Initiation_FeeId != null && pbeMap.get(Artwork_Initiation_FeeId) != null ){    // Artwork Fee is Active PBE
                system.debug('Art Work Product :' + mapProduct2.get(Artwork_Initiation_FeeId));
                SBQQ__QuoteLine__c ql0 = get_newql(Quote, mapProduct2.get(Artwork_Initiation_FeeId));
                ql0.SBQQ__PricebookEntryId__c = pbeMap.get(ql1.SBQQ__Product__c).Id;
                Long currentTimeMillis0 = System.currentTimeMillis();
                String cloneId0 = Quote.Id + '-' + currentTimeMillis0 + '-' + Line_number;
                ql0.ZVP_ParentCloneId__c = cloneId0;
                ql0.SBQQ__Number__c = Line_number++;
                L1quoteLines.add(ql0);
            }
        }

        try {
            /*
            List<SBQQ__QuoteLine__c> AllquoteLines = new LIst<SBQQ__QuoteLine__c>();
            AllquoteLines.addAll(L1quoteLines);
            AllquoteLines.addAll(L2quoteLines);
            AllquoteLines.addAll(L3quoteLines);
            insert AllquoteLines;
            */
            SBQQ.TriggerControl.disable();
            Insert L1quoteLines;
            Insert L2quoteLines;
            Insert L3quoteLines;
            SBQQ.TriggerControl.enable();

            // Calc Quote Now
            Quote.ZVP_Run_Calculator_Now__c = !Quote.ZVP_Run_Calculator_Now__c;
            Quote.ZVP_Source_App__c = 'Quick Quote';
            update Quote;

        } catch (Exception e) {
            System.debug(e.getMessage());
            Util.sendMail(UserInfo.getUserEmail(), 'Quote Bundle Creation Failed:' + Quote.Name, e.getMessage());
        }
        

        /*            
        quoteModel = CPQ_ApiWrapper.getQuoteModel(quoteId);
        
		//try{

            CPQ_ApiDataModels.QuoteModel updatedQuoteModel;
            List<CPQ_ApiDataModels.ProductModel> lstproductData = new List<CPQ_ApiDataModels.ProductModel>();

            CPQ_ApiDataModels.ProductModel productData = CPQ_ApiWrapper.loadProduct(bundleProductId, qt.SBQQ__PriceBook__c, qt.CurrencyIsoCode);



            productData.configuration.configured = true;
            productData.configuration.configurationEntered = true;
    
            SBQQ__ProductOption__c productOption = new SBQQ__ProductOption__c();
            for ( CPQ_ApiDataModels.OptionModel opt: productData.options ) {
                system.debug('Option Prod Code:' + opt.record.SBQQ__ProductCode__c);
                system.debug('Option Bundle Code:' + opt.record.SBQQ__ConfiguredSKU__r.ProductCode);
                
				// For Clipper Bundle add the Main Print Product Selected.
				// For Valpak Bundles there is already Selected CP44/2FP44 as Default on Bundle
               // if ( opt.record.SBQQ__ProductCode__c.contains('Outbound') && 
                //    ( opt.record.SBQQ__ConfiguredSKU__r.ProductCode == productCode  ||  opt.record.SBQQ__ProductCode__c == productCode ) ){
                //if ( productCode.startswith('CL-') && opt.record.SBQQ__ProductCode__c == productCode ) {
                if (  opt.record.SBQQ__ProductCode__c == productCode  && opt.record.SBQQ__Selected__c == false ) {
                    productOption = opt.record;
                    system.debug('New Option Add:' + productOption);

                    CPQ_ApiDataModels.ConfigurationModel config = new CPQ_ApiDataModels.ConfigurationModel();
                    config.configuredProductId = productOption.SBQQ__OptionalSKU__c;
                    config.optionId = productOption.Id;
                    config.optionData = productOption;
                    config.configurationData = new SBQQ__ProductOption__c();
//config.inheritedConfigurationData = productOption.record.Id; // should not need
                    config.optionConfigurations = new List<CPQ_ApiDataModels.ConfigurationModel>();
                    config.configured = true;
                    config.configurationEntered = true;
                    config.changedByProductActions = false;
                    config.isDynamicOption = false;
                    config.isUpgrade = false;
                    config.disabledOptionIds = null;
                    config.hiddenOptionIds = null;
//config.listPrice = productOption.record.Id; // NEED TO GET FROM product2? or is it set automatically?
                    config.priceEditable = false;
                    config.validationMessages = new List<String>();

// Update product options so these fields flow to the quote line (does not save to product option catalog rec)
                    config.optionData.SBQQ__Selected__c = true;
//config.optionData.Media_Partner__c = mediaPartnerId; // should be same for all lines in bundle
                    config.optionData.SBQQ__Quantity__c = 1;

                    productData.configuration.optionConfigurations.add(config);

                } // productCode LIne
                
            } // Options
        
            Boolean skipCalculate = true;

        
            
        lstproductData.add(productData);
            CPQ_ApiWrapper.debug = true;
            CPQ_ApiDataModels.ProductAddContext productAddPayload = new CPQ_ApiDataModels.ProductAddContext(skipCalculate, quoteModel, lstproductData);

            updatedQuoteModel = CPQ_ApiWrapper.addProductsToQuote(productAddPayload);
            

			for(CPQ_ApiDataModels.QuoteLineModel currentLineItem : updatedQuoteModel.lineItems){
                currentLineItem.record.SBQQ__StartDate__c = system.today().addDays(10);        // Set Date for All Lines in Bundle
				currentLineItem.record.SBQQ__Quantity__c = 1;
            }

        
            //CPQ_ApiWrapper.debug = true;
            CPQ_ApiDataModels.QuoteModel savedQuoteModel ;
            savedQuoteModel = CPQ_ApiWrapper.calculateAndSaveQuote(updatedQuoteModel);

        //} catch(Exception e){
            //System.debug(e.getMessage());

        //}
        */
        
    }
//---------------------------------------------------------------------------------------------------------------------//  

   public static SBQQ__Quote__c CreateOpptandQuote(Id accountId, integer frequency, Id OpportunityId, Boolean saveQuote) {


        Account account = [
        SELECT Id, Name, OwnerId, ZVP_Franchise__c, ZVP_VIC_Category1__c,
                ZVP_VIC_Category2__c, ZVP_Franchise_s_Status__c,
                ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                ZVP_Block_Reason__c, Owner.IsActive, Owner.Name
        FROM Account
        WHERE Id = :accountId];
        // Find the New/Existing Business for this Account
        String opptType ;
        Date last13Months = Date.today().addMonths(-13);
        List<Opportunity> opps = [
                SELECT Id, CloseDate, StageName
                FROM Opportunity
                WHERE AccountId = :account.Id
            	AND CloseDate >= :last13Months
                and ZVP_Opportunity_External_ID__c = null
            	AND StageName in ('Closed Won', 'Contract Signed')
                LIMIT 1];
        
        if (opps.size() > 0){
            opptType = 'Existing Business';
        }else{
            opptType =  'New Business';
        }

    // If QQ from Oppt Record then Use that Oppt, If Not Find the Open Oppt w/Not Closed. If No Oppt Found then Create a New Oppt 
    Opportunity CreatedOpp;

    List<Opportunity> lstOpt = new List<Opportunity>();
    if ( OpportunityId !=  null ){
        lstOpt = [select Id, Name from Opportunity where Id = :OpportunityId and IsClosed = false and SBQQ__PrimaryQuote__c = null Limit 1];
    }
    else {
        lstOpt = [select Id, Name from Opportunity where AccountId = :account.Id and IsClosed = false and SBQQ__PrimaryQuote__c = null Limit 1];
    }
    
    if ( lstOpt.size() > 0){
        CreatedOpp = lstOpt[0];
        CreatedOpp.Pricebook2Id = account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c;
        CreatedOpp.RecordTypeId = CPQ_Constants.cpqWorkingOppRecordTypeId;
        update CreatedOpp;
    }
    else {

    System.debug(LoggingLevel.WARN, 'Creating new opp');
    CreatedOpp = new Opportunity();
    CreatedOpp.Name = account.Name + ' - Quick Quote';
    CreatedOpp.AccountId = account.Id;
    CreatedOpp.CloseDate = Date.today().addMonths(1);
    CreatedOpp.Description = 'Created via Quick Quote';
    CreatedOpp.Pricebook2Id = account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c;
    CreatedOpp.StageName = 'Planning';
    CreatedOpp.Type = opptType;
    CreatedOpp.RecordTypeId = CPQ_Constants.cpqWorkingOppRecordTypeId;

    System.debug('Created Opp being inserted: ' + CreatedOpp);

    insert CreatedOpp;
    }

    if ( CreatedOpp.id == null ){
       System.debug('Error Creating Oppt') ;
       return null;
    }

    // New Prepare Quote Header and Create the Record and Return
    SBQQ__Quote__c quote = new SBQQ__Quote__c();
    quote.SBQQ__Account__c = account.Id;

    quote.SBQQ__ContractingMethod__c = 'Single Contract';
    //quote.SBQQ__ExpirationDate__c = opp.CloseDate;
    // This is Required to Read from Valpak Custom Setting , so that API Quote Create Can Default the Value Required
    quote.SBQQ__ExpirationDate__c = Date.today().addDays( (Integer ) Valpak__c.getInstance().ZVP_CPQ_Quote_Expire_Days__c );
    quote.SBQQ__Opportunity2__c = CreatedOpp.Id;
    quote.SBQQ__PriceBook__c = account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c;
    quote.SBQQ__PricebookId__c = account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c;
    quote.SBQQ__Primary__c = true;

    quote.SBQQ__StartDate__c = Date.today() + 12;
    // Assign Next Local Job Date as Start Date, if Any
    Date NextLocMailDate = [select Id, ZVP_MailDate__c
                                    from ZVP_Job__c 
                                    where ZVP_Franchise__c = :account.ZVP_Franchise__c
                                    and ZVP_MailDate__c >= :quote.SBQQ__StartDate__c
                                    order by ZVP_MailDate__c
                                limit 1 ]?.ZVP_MailDate__c;
    if ( NextLocMailDate != null)   // Only Assign Next Local Date If Found
        quote.SBQQ__StartDate__c = NextLocMailDate;   

    quote.SBQQ__Status__c = 'Draft';
    quote.SBQQ__SubscriptionTerm__c = Valpak__c.getInstance().ZVP_CPQ_Default_Sub_Term__c;
    quote.SBQQ__Type__c = 'Quote';
    quote.ZVP_Frequency__c = frequency;

    if ( saveQuote ){   
    insert quote;
    }
    return quote;

   }
//---------------------------------------------------------------------------------------------------------------------//  

    @AuraEnabled    //(cacheable=true)
    public static SBQQ__Quote__c addDistribution(Id accountId, String productGroup, List<Object> jobNTASel, Datetime startDateTime, Integer bundleNumber) {
        system.debug('Account ID: '+accountId);
        system.debug('Job/NTASel:'+jobNTASel);
        system.debug('startDateTime:'+startDateTime);
        system.debug('bundleNumber:' + bundleNumber);

        SBQQ__Quote__c Qt;
        Id QuoteId;
        Integer loopCount = 0;
        do{
            loopCount++;
            system.debug('loopCount:' + loopCount);
        List<SBQQ__Quote__c> lstQt = [SELECT Id, Name,CreatedDate,  SBQQ__Status__c FROM SBQQ__Quote__c 
                where SBQQ__Account__c = :accountId
                and SBQQ__Status__c = 'Draft' 
                and CreatedDate > :startDateTime  
                order by Name desc];
        system.debug('QT Bundle Lines Size:'+lstQt.size());
        system.debug('Quote Bundle Lines:'+lstQt);

        if ( lstQt.size() > 0){
            Qt = lstQt[0];
            QuoteId = Qt.Id;
            break;
        }       
            Util.wait(5000);       // Wait 5 Seconds
        } while (loopCount <= 3);

        // When Quote is  Created , then Proceed to Create Upload Dist as Future Call
         
            if (  productGroup != 'I will Choose Later' && jobNTASel != null && QuoteId != null ){
                String payload = JSON.serialize(jobNTASel);
                loadDistributionFuture(accountId, QuoteId, payload, bundleNumber  );
            }

        return Qt;

    }   // add Dist
//---------------------------------------------------------------------------------------------------------------------//    
    @future
    public static void loadDistributionFuture(Id accountId,Id QuoteId, String payload, Integer bundleNumber  ) {
        
        system.debug('accountId:'+accountId);
        system.debug('QuoteId:'+QuoteId);
        system.debug('Payload:'+payload);
        system.debug('bundleNumber:' + bundleNumber);

        SBQQ__Quote__c qt;
        if ( QuoteId == null){
            List<SBQQ__Quote__c> lstQt = [SELECT Id, Name,CreatedDate,  SBQQ__Status__c , SBQQ__Account__r.ZVP_Franchise__c
                FROM SBQQ__Quote__c 
                where SBQQ__Account__c = :accountId
                and SBQQ__Status__c = 'Draft' 
                and CreatedDate >= TODAY 
                order by Name desc];
        
        if ( lstQt.size() > 0){
           
            QuoteId = lstQt[0].Id;
        }  
        }
        qt = [SELECT Id, Name,CreatedDate, SBQQ__StartDate__c, SBQQ__Status__c , SBQQ__Account__r.ZVP_Franchise__c
                FROM SBQQ__Quote__c where Id = :QuoteId];
        //qt.SBQQ__StartDate__c.addDays(90);  // Start w/ Add 90 Days, later Earliest Calculated

        system.debug('Quote Name:' + qt.Name);

        List<Object> jobNTASel = (List<Object>)JSON.deserializeUntyped(payload);
        Map<String,List<ZVP_JobNTA__c>> mapVerJobNTAs = New Map<String,List<ZVP_JobNTA__c>>();
        Set<Id> jnIds = New Set<Id>();
        // Iterate through the jobNTASel list to get the Name field from each object
   // List<String> jobNames = new List<String>();
    for (Object jobNTA : jobNTASel) {
        map<String,Object> m = (map<String,Object>) jobNTA;
        String jnVerName = (String) m.get('Version');
        String jnName = (String) m.get('Name');
        Id jnId = (Id) m.get('Id');
        jnIds.add(jnId);
    }
    // Find What dist Types did not Exists
    Set<String> distTyp = New Set<String>();
    distTyp.add('Local');
    distTyp.add('Outbound');

    Map<String,SObject> mapJobNTA = CPQ_Utils.getMapByProp(
                    [select Id, Name, ZVP_Job__r.Name, ZVP_NTA__c , 
                        ZVP_Job__r.ZVP_Franchise__r.AccountNumber  ,
                        ZVP_Job__r.ZVP_Franchise__c,
                        ZVP_Franchise_NTA__c, ZVP_Job__r.ZVP_MailDate__c,
                        ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                        ZVP_NTA_Qty__c,
                        ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c 
                    from ZVP_JobNTA__c 
                    where Id in: jnIds],'Id'   );

        for (Object jobNTA : jobNTASel) {
            map<String,Object> m = (map<String,Object>) jobNTA;
            String jnVerName = (String) m.get('Version');
            jnVerName = '1-' + jnVerName;       // Add Bundle Version Combination 
            Id jnId = (Id) m.get('Id');
            List<ZVP_JobNTA__c> lstJn = New List<ZVP_JobNTA__c>();
            if ( mapVerJobNTAs.get(jnVerName) == null ) {
                mapVerJobNTAs.put(jnVerName, New List<ZVP_JobNTA__c>());
            }
            lstJn = mapVerJobNTAs.get(jnVerName);
            ZVP_JobNTA__c jn = (ZVP_JobNTA__c) mapJobNTA.get(jnId);
            //if ( jn.ZVP_Job__r.ZVP_MailDate__c < qt.SBQQ__StartDate__c ){   // EMD
            //    qt.SBQQ__StartDate__c = jn.ZVP_Job__r.ZVP_MailDate__c;
            //}

            lstJn.add(jn);
            // Remove Dist Type Found, so that Left over DIst Not Found Lines Can be Removed Before Load Dist
            if ( jn.ZVP_Job__r.ZVP_Franchise__c  == qt.SBQQ__Account__r.ZVP_Franchise__c)    // Local Found
                distTyp.remove('Local');
            else 
                distTyp.remove('Outbound');

            mapVerJobNTAs.put(jnVerName, lstJn );
        }
        system.debug('mapVerJobNTAs: '+mapVerJobNTAs);
        system.debug('distTyp:' + distTyp);
        
        
        
        // Find the Latest Bundle and Add Distribution 

        List<SBQQ__QuoteLine__c> lstQl = [select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c, 
            SBQQ__StartDate__c,SBQQ__ProductFamily__c,  ZVP_Sales_Line_Header__c , 
            SBQQ__ListPrice__c, SBQQ__Quantity__c  
            from SBQQ__QuoteLine__c where SBQQ__Quote__c = :QuoteId
            and ZVP_Line_Needs_Sales_Line_Header__c = true 
            and SBQQ__ProductFamily__c like '%Print' 
            order  by Name Desc];
        system.debug('Bundle Quote Lines Size:'+lstQl.size());
        system.debug('Bundle Quote Lines:'+lstQl);

        if ( lstQl.size() > 0){  // Find the Bundle 
            Set<Id> qlIds = new Set<ID>();
            // Delete QL That did not have Dist, so Loc/Outbound will not keep when no Dist
            qlIds.add(lstQl[0].Id); // Latest Bundle
        if ( distTyp.size() > 0 ) {
            SBQQ.TriggerControl.disable();
                Delete [Select Id from SBQQ__QuoteLine__c 
                    where SBQQ__Quote__c = :QuoteId
                    and SBQQ__RequiredBy__c in :qlIds   // Only Latest Bundle Line
                and ZVP_Distribution_Type__c in :distTyp
                and (NOT SBQQ__ProductCode__c like 'CL-%' )  ];
            SBQQ.TriggerControl.enable();
        }
        system.debug('Bundle Quote Line Id:'+lstQl[0].Id);

        try {
            bkjobLoadDistFromFile.loadDistributionNow(QuoteId, lstQl[0], mapVerJobNTAs , false );
        } catch (Exception e) {
            Util.sendMail(UserInfo.getUserEmail(), 'Quick Quote Distribution Failed : ' + qt.Name, e.getMessage()) ;
        }
        
             /*
            // Delete QLs that has Print Dist Qty is 0 ( so  Loc/Outbound w/o dist lines will be deleted)
            if ( lstQl[0].SBQQ__ProductFamily__c == 'Valpak Print'){
                System.enqueueJob(new SimpleQuoteController(QuoteId, 'DeleteUnUsedLines', distTyp), 1);
            }
                */
                             
        }
    }   // Load Dist 

     
    public static SBQQ__QuoteLine__c get_newql(SBQQ__Quote__c Quote, Product2 product){
        SBQQ__QuoteLine__c ql =  new SBQQ__QuoteLine__c(SBQQ__Quote__c = quote.Id,
                SBQQ__Product__c = product.id,
                SBQQ__BillingFrequency__c = product.SBQQ__BillingFrequency__c,
                SBQQ__BillingType__c = product.SBQQ__BillingType__c,
                SBQQ__Bundle__c = false,
                SBQQ__ChargeType__c = product.SBQQ__ChargeType__c,
                SBQQ__PricingMethod__c = product.SBQQ__PricingMethod__c,
                SBQQ__SubscriptionBase__c = product.SBQQ__SubscriptionBase__c,
                SBQQ__SubscriptionPricing__c = product.SBQQ__SubscriptionPricing__c,
                SBQQ__PriceEditable__c = product.SBQQ__PriceEditable__c,
                ZVP_Versioning__c = product.ZVP_Versioning__c,
                ZVP_Line_Needs_Sales_Line_Header__c = product.ZVP_Line_Needs_Sales_Line_Header__c  );
        return ql;
    }
    public  static SBQQ__QuoteLine__c set_option_value( SBQQ__QuoteLine__c ql, SBQQ__ProductOption__c opt){
        ql.SBQQ__ProductOption__c = opt.id;
        ql.SBQQ__OptionType__c = opt.SBQQ__Type__c;
        ql.ZVP_Distribution_Type__c = opt.ZVP_Distribution_Type__c;
        ql.ZVP_Aggregate_Quantity__c = opt.ZVP_Aggregate_Quantity__c;
        ql.SBQQ__DynamicOptionId__c = opt.SBQQ__Feature__c;
        ql.ZVP_Quantity_Increments__c = opt.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c;
        // For Required Option Assign Default Bundle/Original Qty Knowledge Article Number: 000351802
        if ( opt.SBQQ__Required__c == true ) ql.SBQQ__BundledQuantity__c = opt.SBQQ__Quantity__c;
        return  ql;
    }
    //---------------------------------------------------------------------------------------------------------------------//
    public class SimpleQuoteMailingJobs {

        @AuraEnabled
        public List<ZVP_Job__c> jobs;
        @AuraEnabled
        public List<String> ntarouts; // map zip to NTAs
        

        SimpleQuoteMailingJobs(){

             
            jobs = new List<ZVP_Job__c>();
            ntarouts = new List<String>();
            
        }
    }

//---------------------------------------------------------------------------------------------------------------------//
    public class SimpleQuoteDefaults {
        @AuraEnabled
        public Account account;
        @AuraEnabled
        public List<SBQQ__ProductOption__c> products;
        @AuraEnabled
        public List<String> productGroups;
        @AuraEnabled
        public Boolean CCOAllowed;
        
       // @AuraEnabled
       // public Datetime startDateTime;
        

        SimpleQuoteDefaults(){

            account = new Account();
            products = new List<SBQQ__ProductOption__c>();
            productGroups = new List<String>();
            system.debug('Apex System.now():' + System.now());
            //startDateTime = System.now();
        }
    }
//---------------------------------------------------------------------------------------------------------------------//
}