public with sharing class bkjob_PricingAppQuote  implements Database.Batchable<Sobject>, Database.AllowsCallouts {

    public String cartdata;
    public Id quoteId;
    public String action;

    // Constructor
    public bkjob_PricingAppQuote(String cartdata, Id quoteId, String action) {
        this.cartdata = cartdata;
        this.quoteId = quoteId;
        this.action = action;
    }

    // Start Method (Single Scope Execution)
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id , Name   FROM SBQQ__Quote__c WHERE Id = :quoteId
        ]);
    }

    // Execute Method
    public void execute(Database.BatchableContext bc, List<SBQQ__Quote__c> lstQuotes) {

        System.debug('Executing Batch bkjob_PricingAppQuote: ' + quoteId + ' with Cart Data: ' + cartdata);
        System.debug('Action: ' + action);
//----------------------------------------------------------------------------------------------//        
        // Just Calculate 
        if ( action.contains('FinishQuote' )){
            SBQQ__Quote__c quote = [ SELECT Id,Name, ZVP_Run_Calculator_Now__c, ZVP_Post_Process_Progress__c, ZVP_Price_Calculation_Runs__c
            FROM SBQQ__Quote__c
            WHERE Id = :quoteId
            LIMIT 1
            ];
            quote.ZVP_Run_Calculator_Now__c = !quote.ZVP_Run_Calculator_Now__c;
          
            if ( action == 'FinishQuote3' ){
                quote.ZVP_Post_Process_Progress__c = false;
                quote.ZVP_Internal_Notes__c = null; // Clear Cart Data from Internal Notes after Process is Done
                //  Sending Email moved to RTAS Quote Follow-up Actions - Send Email to Nofity User when Post Process is Done                               
            }

            update quote;

            return;
        }   // FinishQuote End
            
        //----------------------------------------------------------------------------------------------//
        // For Create/Update Quote Lines and Bundles, Deserialize Cart Data and Create Quote Lines and Bundles as per the Cart Data
        if ( action == 'CreateBundles' ){
        List<PricingAppController.productCart> cartItems =
            (List<PricingAppController.productCart>) JSON.deserialize(cartdata, List<PricingAppController.productCart>.class);

            create_QuoteBundles(cartItems, quoteId, action);
        }


    }   // Execute End


//----------------------------------------------------------------------------------------------//
    // Finish Method (Replaces @future)
    public void finish(Database.BatchableContext bc) {

        if ( action == 'FinishQuote3' ) return; // No Finish Steps after 3rd Calc

        SBQQ__Quote__c quote = [SELECT Id,Name, ZVP_Run_Calculator_Now__c, ZVP_Post_Process_Progress__c, ZVP_Price_Calculation_Runs__c
                FROM SBQQ__Quote__c WHERE Id = :quoteId    LIMIT 1    ];

        if ( action == 'CreateBundles' ){
 
         List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, SBQQ__Product__r.Family, SBQQ__Quantity__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :quoteId];

        try {
            if ( quoteLines.size() > 0){
              //  update quoteLines;     // 2nd Update

                Util.wait(5000);  
                    // This Call is make Quote Calculator run Async and Upgdate Progress Done 
                Database.executeBatch(new bkjob_PricingAppQuote(null, quote.Id, 'FinishQuote1'), 1);
                

            }
            else {
                Util.sendMail(UserInfo.getUserEmail(), 'Pricing App Quote has No Lines: ' + Quote.Name, 
                                            'Please open Case with Support.');
            }
            } catch (Exception e) {
                System.debug(e.getMessage());
                Util.sendMail(UserInfo.getUserEmail(), 'Pricing App Quote Save/Calculate Failed: ' + Quote.Name, e.getMessage());
            }
        

        }   // Create Bundles Finish End

        if ( action == 'FinishQuote1'){  // Run Calc 2 Times 
            Util.wait(5000);   // Wait for 5 seconds 
            Database.executeBatch(new bkjob_PricingAppQuote(null, quote.Id, 'FinishQuote2'), 1);
        }
        if ( action == 'FinishQuote2'){  // Run Calc 3 Times 
            Util.wait(5000);   // Wait for 5 seconds 
            Database.executeBatch(new bkjob_PricingAppQuote(null, quote.Id, 'FinishQuote3'), 1);
        }
    }   // Finish End
//--------------------------------------------------------------------------------//
    public static void create_QuoteBundles(
        List<PricingAppController.productCart> cartItems,
        Id quoteId,
        String action
    ) {

          system.debug('Create Quote Bundles for Quote: ' + quoteId + ' Action: ' + action);

             
        List<SBQQ__QuoteLine__c> L0quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L1quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L2quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L3quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert = new List<ZVP_Sales_Line_Header__c>();
        List<ZVP_Distribution_Version__c> distVersionsToInsert = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Job_NTA_Selection__c> jobNTASelectionToInsert = new List<ZVP_Job_NTA_Selection__c>();

        // Id headerProductId;
        String headerProductCode ;
        Id lineProductId;
        String lineProductCode;
        Integer Line_number = 0;

        // Query quote
        SBQQ__Quote__c quote = [
            select id, Name, SBQQ__PriceBook__c, CurrencyIsoCode ,ZVP_Run_Calculator_Now__c,
                    SBQQ__Account__r.ZVP_Franchise__c, ZVP_Account_Name__c,
                    SBQQ__Account__r.ZVP_Franchise__r.AccountNumber,
                    ZVP_Is_New_Client_for_Artwork__c, ZVP_Franchise_Status__c
                    from SBQQ__Quote__c
            WHERE Id = :quoteId
            LIMIT 1
        ];
        Line_number = (Integer) [select  SBQQ__Number__c  from SBQQ__QuoteLine__c where SBQQ__Quote__c = :quoteId 
                            order by SBQQ__Number__c   desc limit 1]?.SBQQ__Number__c;  // Get Max Line Number and Start from Next Number for New Lines  
        if (Line_number == null) Line_number = 0;
        
        // Find All Dist Job NTAs and read Job NTA Master Data & Product Codes
        Set<String> jnNames = new Set<String>();
        Set<String> prodCodes = New Set<String>();
        for (PricingAppController.productCart item : cartItems) {
            prodCodes.add(item.productCode);
            for ( PricingAppController.distverJobNTA distData : item.distribution){
                    jnNames.add(distData.JobNTAName);
                }
        }   // Cart Items Loop

        // Read All Active Product Options with Configured SKU Details to Avoid SOQL in Loops
        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('SBQQ__ProductOption__c') +
                ' ,SBQQ__ConfiguredSKU__r.Name,SBQQ__ConfiguredSKU__r.ProductCode, SBQQ__OptionalSKU__r.Name, SBQQ__OptionalSKU__r.ProductCode' +
                ' ,SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c, SBQQ__OptionalSKU__r.Family ' +
                ' ,SBQQ__OptionalSKU__r.ZVP_is_Desoto_Scenario_Req__c' + 
                ' ,SBQQ__ConfiguredSKU__r.ZVP_Line_Needs_Sales_Line_Header__c' +
                ' FROM  SBQQ__ProductOption__c ' + 
                ' where SBQQ__ConfiguredSKU__r.IsActive = true ' +
                'order by SBQQ__ConfiguredSKU__c, SBQQ__Number__c ';

        List<SBQQ__ProductOption__c> prodOptions =  Database.query(soql);

        Map<String,String> mapProductOptions = getProductOptions( prodOptions, prodCodes);
        
        Map<String, List<SObject>> mapProdOpt = CPQ_Utils.getMapWithListFromSObjectListPropAny(prodOptions,'SBQQ__ConfiguredSKU__c');

        // Read Price Book Entries for the Quote Price Book to Avoid SOQL in Loops

         Map<Id,PricebookEntry> pbeMap = new Map<Id,PricebookEntry>();
        for ( PricebookEntry pe: [select  id, Name, Product2Id
                            from PricebookEntry 
                            where Pricebook2Id = :Quote.SBQQ__PriceBook__c
                            and CurrencyIsoCode   = 'USD' 
                            and IsActive = true 
                            and Product2.IsActive = true ]){
            pbeMap.put(pe.Product2Id, pe);
        }
        

        Map<String, ZVP_JobNTA__c> jobNTAmap = new Map<String, ZVP_JobNTA__c>();
        if ( jnNames.size() > 0){
            for ( ZVP_JobNTA__c jn: [select Id, Name, ZVP_Job__r.Name, ZVP_NTA__c , 
                                ZVP_Job__r.ZVP_Franchise__r.AccountNumber  ,
                                ZVP_Job__r.ZVP_Franchise__c,
                                ZVP_Franchise_NTA__c, ZVP_Job__r.ZVP_MailDate__c,
                                ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                                ZVP_NTA_Qty__c,
                                ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c 
                            from ZVP_JobNTA__c  
                            where Name IN :jnNames]){
                jobNTAmap.put(jn.Name, jn);
                jobNTAmap.put(jn.Id, jn);   // Keep both Id, Name Maps
            }
        }

        decimal bundleNumber = 0;
        // Prepare Data for Each Cart Item and Create Quote Lines (Bundle) 
        // Create Quote Line Bundle Product based oon the Product in Cart and Options based on the Selected Options in Cart
        // For Clipper Print Family - Find the Bundle Product based on the Selected Option in Cart and Create Bundle Quote Line with that Product and Add other Options as Child Quote Lines
        // For Valpak Print, Digital or Other Products - Just use the Product in Cart as Bundle Product and Add all Options as Child Quote Lines
        // For Prodcuts that Need SLH - Create SLH and Link to Bundle Quote Line and Add Dist Version and Job NTA Selections as Needed for Local/Outbound Options
        // For SLH and Dist Version Creation - First Collect all Data for the Cart and Create SLH and Dist Version Records and then Link to Quote Lines to Avoid Recursive Trigger Issues and Multiple Trigger Executions
        // Insert Quote Lines in the End to Avoid Trigger Execution and Calculator Issues and Run Calculator Once at the End of All Bundle Creation
        Line_number++;  // Start with 1 of Next QL 
        for (PricingAppController.productCart item : cartItems) {

           
            date earliestStartDate;
            date latestEndDate;
            date earliestLocStartDate;
            date earliestOutboundStartDate;
            Decimal localLinePrintQty = 0;
            Decimal outboundLinePrintQty = 0;
            Integer optionalLevel=0;
            Product2 cartItemProduct = util.getProductbyCode(item.productCode);
            
            if ( cartItemProduct == null) continue;  // Product Not Found

            String currentTimeMillis = String.valueOf(System.currentTimeMillis()).left(13);
            //String cloneId0;
            
            String cartItemProdOpts = mapProductOptions.get(item.productCode);  
            system.debug('cartItemProdOpts:' + cartItemProdOpts);
            List<String> cartItemProdOptsList = cartItemProdOpts != null ? cartItemProdOpts.split(',') : new List<String>();
            Set<String> cartItemProdOptsSet = cartItemProdOpts != null  ? new Set<String>(cartItemProdOpts.split(',')) : new Set<String>();

            headerProductCode = cartItemProdOptsList[0];    // First Product is Top Level Product for Bundle 
            Product2 headerProduct = util.getProductbyCode(headerProductCode);
            // Add Level 1 Line (This Could be Wrapper or Print Product)
            system.debug('Header Product for Bundle:' + headerProductCode);
            If (pbeMap.get(headerProduct.Id) == null) continue;  // No Price Book Entry for this Product, Skip
            SBQQ__QuoteLine__c ql1 = SimpleQuoteController.get_newql(Quote, headerProduct);
            ql1.SBQQ__PricebookEntryId__c = pbeMap.get(ql1.SBQQ__Product__c).Id;
           
           
            
            ql1.SBQQ__StartDate__c = item.startDate != null ? item.startDate : Date.today();
            ql1.SBQQ__Quantity__c = 1;      //item.quantity;
            ql1.ZVP_Discount_Promotion__c = item.promotion;
            if ( headerProduct.Family.contains('Digital') ){
                ql1.SBQQ__Discount__c = (item.discountPer == null) ? null : item.discountPer;
            }

            ql1.SBQQ__OptionLevel__c = optionalLevel == 0 ? null : optionalLevel; 
            

            String cloneId1 = Quote.Name + '-' +currentTimeMillis + '-' + Line_number;
            ql1.ZVP_ParentCloneId__c = cloneId1;
            ql1.SBQQ__Number__c = Line_number++;
            List<ZVP_Job_NTA_Selection__c> jobNTASelectionforBundle = new List<ZVP_Job_NTA_Selection__c>();
            // Add SLH if Needed at Bundle Level & Create Distribution Version and Job NTA Selections  
            if ( headerProduct.ZVP_Line_Needs_Sales_Line_Header__c  == true && headerProduct.Family.contains('Print') == true){
                List<object> returnResults = SLHCreationAndLinking(quote, ql1, item, jobNTAmap, 
                            salesLineHeadersToInsert, distVersionsToInsert, jobNTASelectionforBundle);
                localLinePrintQty = (Decimal)returnResults[0];
                outboundLinePrintQty = (Decimal)returnResults[1];
                earliestStartDate = (Date)returnResults[2];
                earliestLocStartDate = (Date)returnResults[3];
                earliestOutboundStartDate = (Date)returnResults[4];
                latestEndDate = (Date)returnResults[5];

               
                ql1.SBQQ__Quantity__c = ( localLinePrintQty + outboundLinePrintQty ) / headerProduct.ZVP_Quantity_Increments__c; 
               
                }   // Need SLH

            
            
            L1quoteLines.add(ql1);

            // Add Level 2 Lines (This Could be Print Product or Loc/Outbound Options)
             
            List<SBQQ__ProductOption__c> lstProdOpt = (LIst<SBQQ__ProductOption__c>) mapProdOpt.get(headerProduct.Id);
            If ( lstProdOpt == null ) Continue; // No Options for this Product

            for ( SBQQ__ProductOption__c optChild: lstProdOpt ) {

                if (cartItemProdOptsSet.contains(optChild.SBQQ__OptionalSKU__r.ProductCode) == false) continue;  // Only Create Quote Line for Options Selected in Cart    
                System.debug('Add Option: ' + optChild.SBQQ__OptionalSKU__r.ProductCode);
                if ( pbeMap.get(optChild.SBQQ__OptionalSKU__c) == null)  continue;  // Not Valid Price Book Entry 
                Product2 optChildProduct = Util.getProductById(optChild.SBQQ__OptionalSKU__c);
                optionalLevel = 1;
                SBQQ__QuoteLine__c ql2 = SimpleQuoteController.get_newql(Quote, optChildProduct);
                ql2.SBQQ__PricebookEntryId__c = pbeMap.get(ql2.SBQQ__Product__c).Id;
                 
                ql2.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = ql1.ZVP_ParentCloneId__c);  // Link to Bundle Line for SLH Requirement and Dist Version Creation

                String cloneId2 = Quote.Name + '-' + currentTimeMillis + '-' + Line_number;
                ql2.ZVP_ParentCloneId__c = cloneId2;
                ql2.SBQQ__Number__c = Line_number++;
                ql2 = simpleQuoteController.set_option_value(ql2, optChild);       // Set all Option Values
                ql2.ZVP_Discount_Promotion__c = item.promotion;
                ql2.SBQQ__OptionLevel__c = optionalLevel == 0 ? null : optionalLevel; 
                
                // 2nd Level SLH possible for Wraper Bundles
                if ( optChildProduct.ZVP_Line_Needs_Sales_Line_Header__c  == true && optChildProduct.Family.contains('Print') == true){
                    List<object> returnResults = SLHCreationAndLinking(quote, ql2, item, jobNTAmap, 
                    salesLineHeadersToInsert, distVersionsToInsert, jobNTASelectionforBundle);
                    localLinePrintQty = (Decimal)returnResults[0];
                    outboundLinePrintQty = (Decimal)returnResults[1];
                    earliestStartDate = (Date)returnResults[2];
                    earliestLocStartDate = (Date)returnResults[3];
                    earliestOutboundStartDate = (Date)returnResults[4];
                    latestEndDate = (Date)returnResults[5];

                    if ( optChildProduct.ZVP_Quantity_Increments__c > 0 ) {
                        ql2.SBQQ__Quantity__c = ( localLinePrintQty + outboundLinePrintQty ) / optChildProduct.ZVP_Quantity_Increments__c; 
                    }
                }   // Need SLH
                 
               if ( optChildProduct.ZVP_is_Desoto_Scenario_Req__c == true && item.desotoScenarioNumber != null ){
                    ql2.ZVP_Desoto_Scenario__c = item.desotoScenarioNumber;
                }

                if ( cartItemProduct.Family.contains('Digital') && ql2.SBQQ__Product__c == cartItemProduct.Id ){
                    ql2.SBQQ__Discount__c = (item.discountPer == null) ? null : item.discountPer;
                }

                if ( optChild.ZVP_Distribution_Type__c == 'Local' && localLinePrintQty == 0) Continue;  // Skip Local Option if Local Print Qty is 0
                if ( optChild.ZVP_Distribution_Type__c == 'Outbound' && outboundLinePrintQty == 0) Continue;  // Skip Outbound Option if Outbound Print Qty is 0

                if ( optChild.ZVP_Distribution_Type__c == 'Local' && localLinePrintQty > 0 ){
                    ql2.SBQQ__Quantity__c = localLinePrintQty ;
                    if ( optChild.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c > 0 ) {
                        ql2.SBQQ__Quantity__c = localLinePrintQty / optChild.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c;
                    }
                    ql2.ZVP_Print_Dist_Qty__c = localLinePrintQty;
                    ql2.SBQQ__Discount__c = (item.discountPer == null) ? null : item.discountPer;
                    ql2.ZVP_StartDateFromDistribution__c = earliestLocStartDate != null ? earliestLocStartDate : earliestStartDate;  // Set Start Date from Dist Version if SLH Created
                    ql2.ZVP_EndDateFromDistribution__c = latestEndDate ;
                }
                else if ( optChild.ZVP_Distribution_Type__c == 'Outbound' && outboundLinePrintQty > 0 ){
                     
                    ql2.SBQQ__Quantity__c = outboundLinePrintQty ;
                    if ( optChild.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c > 0 ) {
                        ql2.SBQQ__Quantity__c = outboundLinePrintQty / optChild.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c;
                    }
                    ql2.ZVP_Print_Dist_Qty__c = outboundLinePrintQty;
                    ql2.SBQQ__Discount__c = (item.discountPer == null) ? null : item.discountPer;
                    ql2.ZVP_StartDateFromDistribution__c = earliestOutboundStartDate != null ? earliestOutboundStartDate : earliestStartDate;  // Set Start Date from Dist Version if SLH Created
                    ql2.ZVP_EndDateFromDistribution__c = latestEndDate ;
                }
                else if ( optChild.SBQQ__OptionalSKU__r.ProductCode == 'CL-SMARTDISP') {
                     ql2.SBQQ__Quantity__c =  item.quantity / 1000;
                }
                else {
                    ql2.SBQQ__Quantity__c = 1; // Default 1
                } 
                if ( ql2.SBQQ__Quantity__c == 0)    Continue; // Skip if Quantity is 0 after Increments Calculation

                // Update the Product in Job NTA selection for this Option if it is Local/Outbound Option
                if ( optChild.ZVP_Distribution_Type__c == 'Local' || optChild.ZVP_Distribution_Type__c == 'Outbound' ){
                    for ( ZVP_Job_NTA_Selection__c jnSel : jobNTASelectionforBundle){
                        ZVP_JobNTA__c jn = jobNTAmap.get(jnSel.ZVP_JobNTA__r.Name);
                        if (jn.ZVP_Job__r.ZVP_Franchise__c == quote.SBQQ__Account__r.ZVP_Franchise__c &&
                                optChild.ZVP_Distribution_Type__c == 'Local' ){
                            jnSel.ZVP_Product__c = ql2.SBQQ__Product__c;
                        }
                        else if (jn.ZVP_Job__r.ZVP_Franchise__c != quote.SBQQ__Account__r.ZVP_Franchise__c &&
                                optChild.ZVP_Distribution_Type__c == 'Outbound' ){
                            jnSel.ZVP_Product__c = ql2.SBQQ__Product__c;
                        }
                    }   // JNS for this Bundle
                }   // Loc/Outbound Option

                L2quoteLines.add(ql2);

                // Add Level 3 Options If Exists
            List<SBQQ__ProductOption__c> lstProdOpt2 = (LIst<SBQQ__ProductOption__c>) mapProdOpt.get(optChildProduct.Id);
            If ( lstProdOpt2 == null ) Continue; // No Options for this Product

            for ( SBQQ__ProductOption__c optChild2: lstProdOpt2 ) {

                if (cartItemProdOptsSet.contains(optChild2.SBQQ__OptionalSKU__r.ProductCode) == false) continue;  // Only Create Quote Line for Options Selected in Cart    
                System.debug('Add Option: ' + optChild2.SBQQ__OptionalSKU__r.ProductCode);
                if ( pbeMap.get(optChild2.SBQQ__OptionalSKU__c) == null)  continue;  // Not Valid Price Book Entry 
                Product2 optChildProduct2 = Util.getProductById(optChild2.SBQQ__OptionalSKU__c);
                optionalLevel = 2;
                SBQQ__QuoteLine__c ql3 = SimpleQuoteController.get_newql(Quote, optChildProduct2);
                ql3.SBQQ__PricebookEntryId__c = pbeMap.get(ql3.SBQQ__Product__c).Id;
                 
                ql3.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = ql2.ZVP_ParentCloneId__c);  // Link to Bundle Line for SLH Requirement and Dist Version Creation

                String cloneId3 = Quote.Name + '-' + currentTimeMillis + '-' + Line_number;
                ql3.ZVP_ParentCloneId__c = cloneId3;
                ql3.SBQQ__Number__c = Line_number++;
                ql3 = simpleQuoteController.set_option_value(ql3, optChild2);       // Set all Option Values

                ql3.SBQQ__OptionLevel__c = optionalLevel == 0 ? null : optionalLevel; 

                if ( optChild2.ZVP_Distribution_Type__c == 'Local' && localLinePrintQty == 0) Continue;  // Skip Local Option if Local Print Qty is 0
                if ( optChild2.ZVP_Distribution_Type__c == 'Outbound' && outboundLinePrintQty == 0) Continue;  // Skip Outbound Option if Outbound Print Qty is 0
 

                if ( optChild2.ZVP_Distribution_Type__c == 'Local' && localLinePrintQty > 0 ){
                    ql3.SBQQ__Quantity__c = localLinePrintQty ;
                    if ( optChild2.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c > 0 ) {
                        ql3.SBQQ__Quantity__c = localLinePrintQty / optChild2.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c;
                    }
                    ql3.ZVP_Print_Dist_Qty__c = localLinePrintQty;
                    ql3.SBQQ__Discount__c = (item.discountPer == null) ? null : item.discountPer;
                    ql3.ZVP_StartDateFromDistribution__c = earliestLocStartDate != null ? earliestLocStartDate : earliestStartDate;  // Set Start Date from Dist Version if SLH Created
                    ql3.ZVP_EndDateFromDistribution__c = latestEndDate ;
                }
                else if ( optChild2.ZVP_Distribution_Type__c == 'Outbound' && outboundLinePrintQty > 0 ){
                     
                    ql3.SBQQ__Quantity__c = outboundLinePrintQty ;
                    if ( optChild2.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c > 0 ) {
                        ql3.SBQQ__Quantity__c = outboundLinePrintQty / optChild2.SBQQ__OptionalSKU__r.ZVP_Quantity_Increments__c;
                    }
                    ql3.ZVP_Print_Dist_Qty__c = outboundLinePrintQty;
                    ql3.SBQQ__Discount__c = (item.discountPer == null) ? null : item.discountPer;
                    ql3.ZVP_StartDateFromDistribution__c = earliestOutboundStartDate != null ? earliestOutboundStartDate : earliestStartDate;  // Set Start Date from Dist Version if SLH Created
                    ql3.ZVP_EndDateFromDistribution__c = latestEndDate ;
                }
                else{
                     ql3.SBQQ__Quantity__c = 1; // Default 1
                }
                 if ( ql3.SBQQ__Quantity__c == 0) continue;
                 
                L3quoteLines.add(ql3);

                }       // Option 2 Loop
                   
            }	// Child Options

            // Add job NTA Selections for this Bundle to All  
            if ( jobNTASelectionforBundle.size() > 0){
                jobNTASelectionToInsert.addAll(jobNTASelectionforBundle);
            }

            ql1.ZVP_StartDateFromDistribution__c = earliestStartDate;   // Set Root Level  
        }   // Cart Items loop

        try {
            QuoteLineTriggerHandler.SaveFromDistribution = true;  // To Keep the Calc Dates 
            SBQQ.TriggerControl.disable();

            System.debug('Inserting Sales Line Headers' + salesLineHeadersToInsert);
            CPQ_Utils.CheckSaveResults(Database.insert(salesLineHeadersToInsert, true), 'Sales Line Headers');

            System.debug('Inserting Distribution Versions' + distVersionsToInsert);
            CPQ_Utils.CheckSaveResults(Database.insert(distVersionsToInsert, true), 'Distribution Versions');
           // System.debug('Inserted Distribution Versions:' + [select Id, Name, ZVP_Sales_Line_Header__c, ZVP_VersionCloneId__c from ZVP_Distribution_Version__c ]); 
             
            System.debug('Inserting Job NTA Selections' + jobNTASelectionToInsert);
            CPQ_Utils.CheckSaveResults(Database.insert(jobNTASelectionToInsert, true), 'Job NTA Selections');
 
           // System.debug('Inserting L0 Quote Lines' + L0quoteLines.size());
           // CPQ_Utils.CheckSaveResults(Database.insert(L0quoteLines, true), 'L0 Quote Lines');
           

            System.debug('Inserting L1 Quote Lines' + L1quoteLines.size());
            CPQ_Utils.CheckSaveResults(Database.insert(L1quoteLines, true), 'L1 Quote Lines');

 
            System.debug('Inserting L2 Quote Lines' + L2quoteLines.size());
            CPQ_Utils.CheckSaveResults(Database.insert(L2quoteLines, true), 'L2 Quote Lines');

 
            System.debug('Inserting L3 Quote Lines' + L3quoteLines.size());
            CPQ_Utils.CheckSaveResults(Database.insert(L3quoteLines, true), 'L3 Quote Lines');



            SBQQ.TriggerControl.enable();
 
            // Now Resave the Line so Calculator Runs and Dates are Set Properly and Lines are Linked Correctly
            List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, SBQQ__Product__r.Family, SBQQ__Quantity__c
                FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :quoteId];

             // Update Quote Lines 
            if ( quoteLines.size() > 0){
                update quoteLines;  // 1st Update

            }   
 
           // CPQ_ApiWrapper.calculateQuote(quoteId); // Use API to Avoid Too many future calls: 1

        } catch (Exception e) {
            System.debug(e.getMessage());
            Util.sendMail(UserInfo.getUserEmail(), 'Pricing App Quote Bundle(s) Creation Failed: ' + Quote.Name, e.getMessage());
        }
        

    }

    Public Static List<object> SLHCreationAndLinking(SBQQ__Quote__c quote, SBQQ__QuoteLine__c quoteLine, PricingAppController.productCart item, Map<String, ZVP_JobNTA__c> jobNTAmap,
        List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert, List<ZVP_Distribution_Version__c> distVersionsToInsert, List<ZVP_Job_NTA_Selection__c> jobNTASelectionforBundle){
            List<object> returnResults;
            date earliestStartDate;
            date latestEndDate ;
            date earliestLocStartDate;
            date earliestOutboundStartDate;
            Decimal localLinePrintQty = 0;
            Decimal outboundLinePrintQty = 0;

            Date startDate = quoteLine.SBQQ__StartDate__c != null ? quoteLine.SBQQ__StartDate__c : Date.today();
            Datetime dt = datetime.newInstance(startDate.year(), startDate.month(),startDate.day());                
            string slhType; // Blank for Dist SLH
                

                salesLineHeadersToInsert.add(new ZVP_Sales_Line_Header__c(
                    ZVP_Franchise__c = quote.SBQQ__Account__r.ZVP_Franchise__c,
                    ZVP_Short_Name__c = quote.ZVP_Account_Name__c + ' - ' + dt.format('MMMMM') + ' - ' + dt.format('YYYY'),
                    ZVP_HeaderCloneId__c = quoteLine.ZVP_ParentCloneId__c,
                    ZVP_Type__c = slhType
                ));
                
                // Collect All Dist Versions and Create Dist Version  first and then Add Job NTAs 
                Set<String> distVersionSet = new Set<String>();
                for ( PricingAppController.distverJobNTA distData : item.distribution){
                    if ( distData.Version == null ) distData.Version = 'V1';    // Default 
                    distVersionSet.add(distData.Version);
                }
                system.debug('distVersionSet:' + distVersionSet);
                Integer nextdvIndex = 1;
                for ( String dvName: distVersionSet){
                     String dvCloneId2 = quoteLine.ZVP_ParentCloneId__c  + '-' + nextdvIndex++;
                    distVersionsToInsert.add(new ZVP_Distribution_Version__c(
                        ZVP_Sales_Line_Header__r = new ZVP_Sales_Line_Header__c(ZVP_HeaderCloneId__c = quoteLine.ZVP_ParentCloneId__c),
                        ZVP_Pending_Short_Name__c = dvName,
                        ZVP_Pending_Add__c = true ,
                        ZVP_VersionCloneId__c = dvCloneId2
                    ));
                    // Add Job NTA Selections for this Dist Version, Later Product Code will be assigned in JNS
                    for ( PricingAppController.distverJobNTA distData : item.distribution){
                        if ( distData.Version == dvName && jobNTAmap.containsKey(distData.JobNTAName)){
                            ZVP_JobNTA__c jn = jobNTAmap.get(distData.JobNTAName);
                            jobNTASelectionforBundle.add(new ZVP_Job_NTA_Selection__c(
                                ZVP_Distribution_Version__r = new ZVP_Distribution_Version__c(ZVP_VersionCloneId__c = dvCloneId2),
                                ZVP_JobNTA__r = new ZVP_JobNTA__c(Name = distData.JobNTAName),
                                ZVP_Pending_Add__c = true
                            ));
                            if ( jn.ZVP_Job__r.ZVP_MailDate__c < earliestStartDate || earliestStartDate == null ){
                                    earliestStartDate = jn.ZVP_Job__r.ZVP_MailDate__c;
                            }
                            if ( jn.ZVP_Job__r.ZVP_MailDate__c > latestEndDate || latestEndDate == null ){
                                latestEndDate = jn.ZVP_Job__r.ZVP_MailDate__c;
                            }
                             if ( jn.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == true){
                                outboundLinePrintQty += jn.ZVP_NTA_Qty__c;
                            }
                            else if ( jn.ZVP_Job__r.ZVP_Franchise__c == quote.SBQQ__Account__r.ZVP_Franchise__c ){
                                localLinePrintQty += jn.ZVP_NTA_Qty__c;
                                 if ( jn.ZVP_Job__r.ZVP_MailDate__c < earliestLocStartDate || earliestLocStartDate == null ){
                                    earliestLocStartDate = jn.ZVP_Job__r.ZVP_MailDate__c;
                                }
                            } 
                            else {
                                outboundLinePrintQty += jn.ZVP_NTA_Qty__c;
                                if ( jn.ZVP_Job__r.ZVP_MailDate__c < earliestOutboundStartDate || earliestOutboundStartDate == null ){
                                    earliestOutboundStartDate = jn.ZVP_Job__r.ZVP_MailDate__c;
                                }
                            }
                        }   // Matching Job NTA for Dist Version
                        
                    }   // Job NTA Loop
                }   // for loop Dist Versions
                // No Dist User Cart Quatity as Default Qty 
                Decimal totalPrintQty = localLinePrintQty + outboundLinePrintQty;
                if ( totalPrintQty == 0 ){
                    if ( item.productCode.contains('CL-') ){  
                        outboundLinePrintQty = item.quantity;  // For Clipper Print if no Print Qty from Job NTAs then use Cart Qty to avoid 0 Qty SLH and Quote Line 
                    }
                    else {  // For Non Clipper Print if no Print Qty from Job NTAs then use Cart Qty to avoid 0 Qty SLH and Quote Line
                        localLinePrintQty = item.quantity;
                    }
                }   // No Print Qty from Job NTAs
                
                quoteLine.ZVP_Print_Dist_Qty__c = localLinePrintQty + outboundLinePrintQty;
                quoteLine.ZVP_StartDateFromDistribution__c = earliestStartDate;
                quoteLine.ZVP_Sales_Line_Header__r = new ZVP_Sales_Line_Header__c(ZVP_HeaderCloneId__c = quoteLine.ZVP_ParentCloneId__c);
            
                returnResults = new List<object>{localLinePrintQty, outboundLinePrintQty, earliestStartDate, earliestLocStartDate, earliestOutboundStartDate, latestEndDate};
                return returnResults;
            }   // End SLHCreationAndLinking
//--------------------------------------------------------------------------------//
/*
    public static void finishQuoteUpdateAndCalc(Id quoteId){

        SBQQ__Quote__c quote = [
            SELECT Id,Name 
            FROM SBQQ__Quote__c
            WHERE Id = :quoteId
            LIMIT 1
        ];

         List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, SBQQ__Product__r.Family, SBQQ__StartDate__c, SBQQ__Quantity__c, ZVP_Print_Dist_Qty__c,
                ZVP_Line_Needs_Sales_Line_Header__c, 
                ZVP_Sales_Line_Header__r.ZVP_Dist_Start_Date__c, 
                ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c, 
                ZVP_Distribution_Type__c, 
                ZVP_StartDateFromDistribution__c, ZVP_EndDateFromDistribution__c, 
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c, 
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c, 
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Distribution_Qty__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Dist_Start_Date__c, 
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Dist_End_Date__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :quoteId];

        try {
        if ( quoteLines.size() > 0){
           
            QuoteLineTriggerHandler.SaveFromDistribution = true;  // To Keep the Calc Dates 
             update quoteLines;     // 2nd Update

             
                  // This Call is make Quote Calculator run Async and Upgdate Progress Done 
            Database.executeBatch(new bkjob_PricingAppQuote(null, quote.Id, 'FinishQuote1'), 1);
            
            

        }
        else {
            Util.sendMail(UserInfo.getUserEmail(), 'Pricing App Quote has No Lines: ' + Quote.Name, 
                                        'Please open Case with Support.');
        }
        } catch (Exception e) {
            System.debug(e.getMessage());
            Util.sendMail(UserInfo.getUserEmail(), 'Pricing App Quote Save/Calculate Failed: ' + Quote.Name, e.getMessage());
        }
        
    }   // End of Finish Method
 */

    public static Map<String,String> getProductOptions(  List<SBQQ__ProductOption__c> prodOptions, Set<String> prodCodes){
        
        Map<String,String> mapProductOptions = new Map<String,String>();
 
        Map<String, List<SObject>> mapProdOpt = CPQ_Utils.getMapWithListFromSObjectListPropAny(prodOptions,'SBQQ__ConfiguredSKU__r.ProductCode');

       
        for ( Product2 prod : [ select Id, Name, ProductCode, Family from Product2 
                    where ProductCode IN :prodCodes
                    //and ZVP_Pricing_App_Category__c != null 
                    and isActive = true ] ){
            String ProductHierarchy = '';
             String requiredProduct = prod.ProductCode;
            String keyStr = prod.ProductCode;
             if ( prod.Family.contains('Clipp')  ) {
                for ( SBQQ__ProductOption__c opt: prodOptions){
                    if ( opt.SBQQ__OptionalSKU__r.ProductCode == requiredProduct ){
                            keyStr = opt.SBQQ__ConfiguredSKU__r.ProductCode; 
                            break;
                    }
                }
            }

            List<SBQQ__ProductOption__c> optList = (List<SBQQ__ProductOption__c>) mapProdOpt.get(keyStr);
            if ( optList == null ){
                    mapProductOptions.put(prod.ProductCode, prod.ProductCode);  // No Options for this Product
                    continue;
            } 
            ProductHierarchy += keyStr;
            system.debug('Product Level 0: ' + keyStr + ' has ' + optList.size() + ' options.');
            for ( SBQQ__ProductOption__c opt : optList ){
                // Either Selected or Outbound to be considered as part of hierarchy
                if (!( opt.SBQQ__Selected__c == true || 
                        (opt.SBQQ__OptionalSKU__r.Family == 'Valpak Print' && (opt.ZVP_Distribution_Type__c == 'Outbound' || opt.ZVP_Distribution_Type__c == 'Local' ) ) ||
                        ( opt.SBQQ__OptionalSKU__r.Family.startsWith('Clipper')  && opt.SBQQ__OptionalSKU__r.ProductCode == requiredProduct ))) 
                        continue;
                 
               // system.debug(' Option: ' + opt.SBQQ__OptionalSKU__r.ProductCode );
                string keyStr2 = opt.SBQQ__OptionalSKU__r.ProductCode;
                ProductHierarchy += ',' + keyStr2;
                List<SBQQ__ProductOption__c> optList2 = (List<SBQQ__ProductOption__c>) mapProdOpt.get(keyStr2);  
                if ( optList2 == null ) continue;
            //system.debug('Product Level 1: ' + keyStr2 + ' has ' + optList2.size() + ' options.');
            for ( SBQQ__ProductOption__c opt2 : optList2 ){
                // Level 3 Add Default Selected or Outbound Options to Hierarchy
               if (!( opt2.SBQQ__Selected__c == true || opt2.ZVP_Distribution_Type__c == 'Outbound' || opt2.ZVP_Distribution_Type__c == 'Local' )) continue;
                 
               String keyStr3 = opt2.SBQQ__OptionalSKU__r.ProductCode;
                ProductHierarchy += ',' + keyStr3;
               // system.debug(' Option: ' + Keystr3);
            }// Opt2 Loop
             }// Opt Loop
             
             mapProductOptions.put(prod.ProductCode, ProductHierarchy);
             system.debug(Prod.ProductCode + ' Product Hierarchy: ' + ProductHierarchy);
              
            } // Main Loop
      
            return mapProductOptions;
    }   // End of getProductOptions
//--------------------------------------------------------------------------------//
}   // End of Class