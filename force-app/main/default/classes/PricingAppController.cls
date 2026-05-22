public without sharing class PricingAppController {
// This class provides methods to retrieve standard rate cards for pricing tool
// Calculates rates for products based on  rate cards  for a Frquency and Quantity
// Calculate Gross and net totals for products in the cart  
//------------------------------------------------------------------------------------------------//    
     @AuraEnabled  (cacheable=true)
    public static List<rateCard> getStandardRateCards(){
        Map<String, rateCard> rateCardMap = new Map<String, rateCard>();
        Map<String, ZVP_Rate_Card__c> rateCardPostage = new Map<String, ZVP_Rate_Card__c>();
        //Map<String,SObject> productMap = new Map<String,Sobject>();

            // First Find All Postge Rate Cards
        for ( ZVP_Rate_Card__c rc : [SELECT Id, Name, ZVP_Product_Code__c,ZVP_Product__r.ZVP_External_ID__c,  
            ZVP_Product__r.Family, ZVP_Product__r.ZVP_Auto_Renew__c ,
            ZVP_Start_Date__c, ZVP_End_Date__c,ZVP_From_Quantity__c, ZVP_To_Quantity__c, 
            ZVP_Discount_Promo__c, ZVP_From_Frequency__c, ZVP_To_Frequency__c, 
            ZVP_Rate__c,ZVP_Percentage_Rate__c, ZVP_Rate_Per_Qty__c
            FROM ZVP_Rate_Card__c where ZVP_Rate_Card_Franchise_Num__c = 'OWNED'
            and ZVP_Product__r.IsActive = true
            and ZVP_End_Date__c > TODAY 
            and ZVP_From_Frequency__c = 1
            and ZVP_Discount_Promo__c = 'Standard' 
            and ZVP_Sales_Campaign__c = null 
            and ZVP_Product_Code__c like '%Postage%'
            order by ZVP_Product_Code__c , ZVP_From_Quantity__c ]) {
        String productKey = rc.ZVP_Product_Code__c;
        productKey = productKey.replace('SOLO_Postage_','');
        productKey = productKey.replace('_Postage','');
        rateCardPostage.put(productKey, rc);
        
        }
       // productMap = CPQ_Utils.getMapByProp([select id, Name,ProductCode, ZVP_Pricing_App_Category__c  
       //                                  from Product2 where IsActive = true], 'ProductCode' );

         List<ZVP_Rate_Card__c> rateCardsAll = [SELECT Id, Name, ZVP_Product_Code__c,ZVP_Product__r.ZVP_External_ID__c,  
                        ZVP_Product__r.Family,ZVP_Product__r.ZVP_Product_Group2__c,ZVP_Product__r.Name, 
                        ZVP_Product__r.ZVP_Quantity_Increments__c, ZVP_Product__r.ZVP_Auto_Renew__c ,
                        ZVP_Product__r.ZVP_Promos_Allowed__c , ZVP_Product__r.ZVP_is_Clipper__c ,
                        ZVP_Start_Date__c, ZVP_End_Date__c,ZVP_From_Quantity__c, ZVP_To_Quantity__c, 
                        ZVP_Discount_Promo__c, ZVP_From_Frequency__c, ZVP_To_Frequency__c, 
                        ZVP_Rate__c,ZVP_Percentage_Rate__c, ZVP_Rate_Per_Qty__c
                        FROM ZVP_Rate_Card__c where ZVP_Rate_Card_Franchise_Num__c = 'OWNED'
                        and ZVP_Product__r.IsActive = true
                        and ZVP_End_Date__c > TODAY 
                        and ZVP_From_Frequency__c = 1
                        and ZVP_Discount_Promo__c = 'Standard' 
                        and ZVP_Sales_Campaign__c = null 
                        and ( NOT ZVP_Product_Code__c  like '%_BLK' )
                        and ( NOT ZVP_Product_Code__c  like '%_EXT' )
                        order by ZVP_Product__r.SBQQ__SortOrder__c, ZVP_Product_Code__c , ZVP_From_Quantity__c ];

        Map<String,List<Sobject>> rateCardMapByProduct = CPQ_Utils.getMapWithListFromSObjectListPropAny(rateCardsAll, 'ZVP_Product_Code__c');
           
    
        Integer index = 0;
        // Find All Products allowed in Pricing App and Map with Rate Cards
        List<Product2> selectorProducts = [SELECT Id, Name, ProductCode , Family, ZVP_Pricing_App_Category__c,
                            ZVP_Versioning__c, ZVP_is_Desoto_Scenario_Req__c,
                            ZVP_Auto_Renew__c, ZVP_Promos_Allowed__c, ZVP_is_Clipper__c
                          FROM Product2 where ZVP_Pricing_App_Category__c != null
                            and IsActive = true
                            order by SBQQ__SortOrder__c, ProductCode ];
        // Local Product2 lookup map — avoids Util.getProductbyCode() which triggers
        // a heavy "all fields" SOQL on first call within the transaction.
        Map<String, Product2> prodByCode = new Map<String, Product2>();
        for (Product2 p : selectorProducts) {
            prodByCode.put(p.ProductCode, p);
        }
        // Pre-load Product2 records only referenced as rate-card lookup targets (e.g. CP44 remap)
        for (Product2 p : [SELECT Id, Name, ProductCode, Family,
                                  ZVP_Versioning__c, ZVP_is_Desoto_Scenario_Req__c,
                                  ZVP_Auto_Renew__c, ZVP_Promos_Allowed__c, ZVP_is_Clipper__c
                           FROM Product2
                           WHERE ProductCode = 'CP44' AND IsActive = true LIMIT 1]) {
            if (!prodByCode.containsKey(p.ProductCode)) {
                prodByCode.put(p.ProductCode, p);
            }
        }
        for (Product2 prod : selectorProducts) {
            String productKey = prod.ProductCode;
            // Some Products have different Rate Card Lookup Key vs Product Code, so get the Lookup Key for Rate Card
            String rateCardLookupProduct = getRateCardLookupProdCode(prod); 
             
            if ( rateCardMapByProduct.get(rateCardLookupProduct) == null ) {
                system.debug('No Rate Card Found for Product Lookup Key:' + rateCardLookupProduct);
                continue;
            }
              
            for ( SObject rc :  rateCardMapByProduct.get(rateCardLookupProduct) ){
            
                ZVP_Rate_Card__c rateCardRecord = (ZVP_Rate_Card__c) rc;
               
                
                if (rateCardMap.get(prod.ProductCode) != null) break; // Collect only the first rate card for each product

                    rateCard rateCardData = new rateCard();
                    rateCardData.productCode = Prod.ProductCode;
                    rateCardData.productName = Prod.Name;
                    rateCardData.pricingAppCategory = Prod.ZVP_Pricing_App_Category__c;
                    
                    rateCardData.qtyIncrements = rateCardRecord.ZVP_Product__r.ZVP_Quantity_Increments__c;
                    rateCardData.key = prod.Id;
                    rateCardData.rate = ( rateCardRecord.ZVP_Rate__c == null ) ? 0 : rateCardRecord.ZVP_Rate__c;
                    rateCardData.initialQty = 1;
                    rateCardData.pricingAppUnit = '/pc';
                    // Find the Postage rate card
                    String postagelookup = productKey;
                    if ( productKey.contains('LDP') ){
                        postagelookup = 'CL-LDP';
                    }
                    ZVP_Rate_Card__c postageRC = rateCardPostage.get(postagelookup);
                    switch on rateCardRecord.ZVP_Product__r.Family {
                        when  'Valpak Print' {      // per 10000
                            if ( rateCardRecord.ZVP_From_Quantity__c < 10000 ) Continue; // Skip lower quantities for BlueEnv
                            if ( postageRC != null && postageRC.ZVP_Rate__c != null ) {
                                rateCardData.rate += postageRC.ZVP_Rate__c;
                            }
                             rateCardData.initialQty = 10000;
                             rateCardData.rate = rateCardData.rate * 1;
                             rateCardData.pricingAppUnit = '/10,000';
                             rateCardData.AllowDistribution = true;
                             
                        }
                        when  'Clipper Print' {      // per 50,000
                            if ( postageRC != null && postageRC.ZVP_Rate__c != null ) {
                                rateCardData.rate += postageRC.ZVP_Rate__c;
                            }
                            if ( rateCardRecord.ZVP_Product__r.ZVP_Product_Group2__c == 'Clipp OffPage' ||
                                 rateCardRecord.ZVP_Product__r.ZVP_Product_Group2__c == 'Clipp LDP' ) {
                                if ( rateCardRecord.ZVP_From_Quantity__c < 5000 ) Continue; // Skip lower quantities for OffPage
                                rateCardData.initialQty = 5000;
                                rateCardData.rate = rateCardData.rate * 5;
                                rateCardData.pricingAppUnit = '/5,000';
                            }
                            else {
                                if ( rateCardRecord.ZVP_From_Quantity__c < 50000 ) Continue; // Skip lower quantities for On-Page
                                rateCardData.initialQty = 50000;
                                rateCardData.rate = rateCardData.rate * 50;
                                rateCardData.pricingAppUnit = '/50,000';
                            }
                            if ( prod.ZVP_is_Desoto_Scenario_Req__c != True ){
                                 rateCardData.AllowDistribution = true;
                            }
                            

                            
                        }
                        when  'Solo' {
                            List<String> parts = productKey.split('_');
                            String subKey = parts.isEmpty() ? '' : parts[parts.size() - 1];

                            postageRC = rateCardPostage.get(subKey);
                            if ( postageRC != null && postageRC.ZVP_Rate__c != null ) {
                                rateCardData.rate += postageRC.ZVP_Rate__c;
                            }
                            rateCardData.initialQty = 1000;
                            rateCardData.rate = rateCardData.rate * rateCardData.initialQty;
                            rateCardData.pricingAppUnit = '/1,000';
                            
                            
                        }
                        
                        when else {
                            If ( productKey == 'CL-SMARTDISP' ) {
                            rateCardData.initialQty = 50000;
                            rateCardData.rate = rateCardData.rate * rateCardData.initialQty / 1000;
                            rateCardData.pricingAppUnit = '/50,000';
                            }   
                        }
                    }
                    
                    rateCardData.rate = rateCardData.rate.setScale(2, RoundingMode.HALF_UP); 
                    String lookupProdCode = rateCardData.productCode;
                    if ( rateCardData.productCode == 'Wrapper_Bundle_Single_Panel_Dig' ){
                        lookupProdCode = 'CP44';
                    }

                    Product2 lookupProd = prodByCode.get(lookupProdCode);
                    rateCardData.AllowVersions = lookupProd.ZVP_Versioning__c ;
                    if (lookupProd.Family == 'Clipper Print'){
                        rateCardData.AllowVersions = true;      // All Clip Print are Version allowed
                    }
                    rateCardData.AllowAutoRenew = lookupProd.ZVP_Auto_Renew__c;
                    rateCardData.AllowCCO = lookupProd.ZVP_Promos_Allowed__c.contains('CCO');
                    rateCardData.isClipper = lookupProd.ZVP_is_Clipper__c;
                    rateCardData.isDesoto = lookupProd.ZVP_is_Desoto_Scenario_Req__c;
                    
                    rateCardData.index = index++;
                    rateCardMap.put(prod.ProductCode, rateCardData);
  

            }   // Rate Card Loop
        }   // Price Estimator Product Loop

        return rateCardMap.values();
    }
//------------------------------------------------------------------------------------------------// 
 @AuraEnabled  (cacheable=true)
    public static List<productCart> calculateRatesforCart(List<productCart> cartItems, String Action, String CartName, Id recordId){
         Map<String, ZVP_Rate_Card__c> rateCardAdditonal = new Map<String, ZVP_Rate_Card__c>();
       
        Map<String, List<ZVP_Rate_Card__c>> rateCardMap = new Map<String, List<ZVP_Rate_Card__c>>();
        Set<String> productCodes = new Set<String>();
        Set<String> crossSellProductCodes = new Set<String>();

        for (Product2 p : [SELECT ProductCode FROM Product2 WHERE ZVP_Campaigns_Allowed__c LIKE '%Cross-Sell%']) {
             crossSellProductCodes.add(p.ProductCode);
        }

        system.debug('cartItems:' + cartItems) ;
        system.debug('Action:' + Action)  ;
        system.debug('CartName:' + CartName)  ;
        system.debug('recordId:' + recordId)  ;
        // Calculate Total Number of Print Lines
        Decimal totalPrintLines = 0;
        for ( productCart pc : cartItems){
            productCodes.add(getRateCardLookupProdCode(Util.getProductbyCode(pc.productCode)));
            
            if ( Util.getProductbyCode(pc.productCode).Family.contains('Print') ){
                totalPrintLines += pc.numberofMailings;
               // productCodes.add(pc.productCode + '_Local');
            }
            
        }   // Cart Items

        if ( totalPrintLines == 0 ){
            totalPrintLines = 1;   // Minimum Frequency of 1 if no Print 
        }
         system.debug('totalPrintLines:' + totalPrintLines);
         system.debug('productCodes:' + productCodes);
        // First Find All Postge Rate Cards + Surcharge , P&H
        for ( ZVP_Rate_Card__c rc : [SELECT Id, Name, ZVP_Product_Code__c,ZVP_Product__r.ZVP_External_ID__c,  
            ZVP_Product__r.Family,ZVP_Sales_Campaign_Formula__c,
            ZVP_Start_Date__c, ZVP_End_Date__c,ZVP_From_Quantity__c, ZVP_To_Quantity__c, 
            ZVP_Discount_Promo__c, ZVP_From_Frequency__c, ZVP_To_Frequency__c, 
            ZVP_Rate__c,ZVP_Percentage_Rate__c, ZVP_Rate_Per_Qty__c
            FROM ZVP_Rate_Card__c where ZVP_Rate_Card_Franchise_Num__c = 'OWNED'
            and ZVP_Product__r.IsActive = true
            and ZVP_End_Date__c > TODAY 
            and ZVP_From_Frequency__c <= :totalPrintLines
            and ZVP_To_Frequency__c >= :totalPrintLines
            and ( ZVP_Product_Code__c like '%Postage%' or ZVP_Product_Code__c in ('CL-Processing_Handling_Fee', 'Processing_Handling_Fee','Surcharge') )
            order by ZVP_Product_Code__c , ZVP_From_Quantity__c ]) {
            String productKey = rc.ZVP_Product_Code__c;
            productKey = productKey.replace('SOLO_Postage_','');
            productKey = productKey.replace('_Postage','');
            String keyForMap = productKey + '-' + rc.ZVP_Discount_Promo__c + '-' + rc.ZVP_Sales_Campaign_Formula__c;
            if ( rc.ZVP_Product_Code__c.contains('Postage') ){
                keyForMap = productKey;   // Postage only by Product Code
            }
            rateCardAdditonal.put(keyForMap, rc);
           // system.debug('keyForMap:' + keyForMap + '- ' + rc.id);
        
        }

       // get All Rate Cards for the Products with Frequency Calculated
       List<ZVP_Rate_Card__c> rateCardsAll = [SELECT Id, Name, ZVP_Product_Code__c,ZVP_Product__r.ZVP_External_ID__c,  
                        ZVP_Product__r.Family, ZVP_Product__r.ZVP_Non_Promotional_Price__c , ZVP_Product__r.ZVP_is_Clipper__c ,
                        ZVP_Start_Date__c, ZVP_End_Date__c,ZVP_From_Quantity__c, ZVP_To_Quantity__c, 
                        ZVP_Discount_Promo__c, ZVP_From_Frequency__c, ZVP_To_Frequency__c, 
                        ZVP_Rate__c,ZVP_Percentage_Rate__c, ZVP_Rate_Per_Qty__c,
                        ZVP_Sales_Campaign_Formula__c 
                        FROM ZVP_Rate_Card__c 
                        where ZVP_Rate_Card_Franchise_Num__c = 'OWNED'
                        and ZVP_Product__r.IsActive = true
                        and ZVP_End_Date__c > TODAY 
                        and ZVP_From_Frequency__c <= :totalPrintLines
                        and ZVP_To_Frequency__c >= :totalPrintLines
                        and ZVP_Product_Code__c in :productCodes
                        order by ZVP_Product_Code__c , ZVP_From_Quantity__c ];

        // Map Rate Cards by Product Code
        for ( ZVP_Rate_Card__c rc : rateCardsAll){
            String productKey = rc.ZVP_Product_Code__c;
            productKey = productKey.replace('_Local','');
            productKey = productKey.replace('_Outbound','');
            
            if ( !rateCardMap.containsKey(productKey)){
                rateCardMap.put(productKey, new List<ZVP_Rate_Card__c>());
            }
            rateCardMap.get(productKey).add(rc);
        }   
        // Now Calculate Rates for each Product in the Cart
        for ( productCart productItem : cartItems){
            // Find the Rate Card for the Product based on Promo , Frequency , Quantity and Campaign
            String RateCardlookupProductCode = getRateCardLookupProdCode(Util.getProductbyCode(productItem.productCode));
            RateCardlookupProductCode = RateCardlookupProductCode.replace('_Local',''); 
            List<ZVP_Rate_Card__c> ratecards = rateCardMap.get( RateCardlookupProductCode );
            if ( ratecards == null ){
                productItem.errorMessage = 'Rate Card Not Found for Product ' + productItem.productCode;
                continue;
            }
            If ( productItem.productCode == 'CL-SMARTDISP' ) {   // Look up Rate Card per 1000 based for Advnatage Connect
                                productItem.quantity = productItem.quantity / 1000;
                } 

            for ( ZVP_Rate_Card__c rc : ratecards ){
                    String productKey = rc.ZVP_Product_Code__c;
                    productKey = productKey.replace('_Local','');
                    productKey = productKey.replace('_Outbound','');
                // Lookup Rate Card for the Product based on Non-Promo FLag or Clipper Flag    
                String RateCardLookupPromo = productItem.promotion ;
                if ( rc.ZVP_Product__r.ZVP_is_Clipper__c == true || rc.ZVP_Product__r.ZVP_Non_Promotional_Price__c == true ) {
                    RateCardLookupPromo = 'Standard';
                }
                 String CampaignLookup = productItem.campaign; 
                 //if ( ( productItem.campaign == 'Neighborly' || productItem.campaign == 'Authority Brands' ) &&
                 if ( ( productItem.campaign == 'Neighborly' || productItem.campaign == 'Authority Brands') &&
                        ( productKey.startsWith('CP44') || productKey.startsWith('2FP44')  || productKey == 'Artwork_Initiation_Fee') ) {
                    CampaignLookup = 'Neighborly'; //  Use Neighborly Campaign Rates for CP44 and 2FP44
                    RateCardLookupPromo = 'Standard';   // All Neighborly Products are Standard Promo
                }   
                else if ( productItem.campaign == 'Cross-Sell' && crossSellProductCodes.contains(productKey) ) {

                  CampaignLookup = 'Cross-Sell'; // Blue Envelope & Magazine Cross-Sell

                }
   
                else {
                    CampaignLookup =  'NONE';
                }
                // Check for Matching Rate Card Product Code , Promo , Date Range , Quantity Range , Campaign
                if ( //productItem.productCode == productKey &&
                    RateCardLookupPromo == rc.ZVP_Discount_Promo__c &&
                    productItem.startDate >= rc.ZVP_Start_Date__c && productItem.startDate <= rc.ZVP_End_Date__c &&
                    productItem.quantity >= rc.ZVP_From_Quantity__c && productItem.quantity <= rc.ZVP_To_Quantity__c &&
                    rc.ZVP_Sales_Campaign_Formula__c.contains(CampaignLookup) 
                    ){
                    // Found Matching Rate Card
                    Decimal SurchargeRate = 0;
                    Decimal PHRate = 0;
                    // Find the Postage rate card
                    String postagelookup = productKey;
                    if ( productKey.contains('LDP') ){
                        postagelookup = 'CL-LDP';
                    }
                    ZVP_Rate_Card__c postageRC = rateCardAdditonal.get(postagelookup);
                    productItem.postagerate = 0;
                    productItem.rate = rc.ZVP_Rate__c;
                    String SurchargeKey = 'Surcharge-' + RateCardLookupPromo + '-' + CampaignLookup;
                    
                    
                    switch on rc.ZVP_Product__r.Family {
                        when  'Valpak Print' {      // per 1000
                            if ( postageRC != null && postageRC.ZVP_Rate__c != null ) {
                                productItem.postagerate = postageRC.ZVP_Rate__c;
                            }
                            if ( productKey != 'DAP44-C' && rateCardAdditonal.get(SurchargeKey) != null ){
                                SurchargeRate = rateCardAdditonal.get(SurchargeKey).ZVP_Rate__c;
                            }
                            String PHKey = 'Processing_Handling_Fee-' + 'Standard' + '-' + CampaignLookup;
                            system.debug('PHKey:' + PHKey);
                            PHRate = ( rateCardAdditonal.get(PHKey)  != null ) ? rateCardAdditonal.get(PHKey).ZVP_Rate__c : 0;
                        }
                        when  'Clipper Print' {      // per 1000
                            if ( postageRC != null && postageRC.ZVP_Rate__c != null ) {
                                productItem.postagerate = postageRC.ZVP_Rate__c;
                            }
                            String PHKey = 'CL-Processing_Handling_Fee-' + 'Standard' + '-' + CampaignLookup;
                            system.debug('Clipp PHKey:' + PHKey);
                            PHRate = ( rateCardAdditonal.get(PHKey)  != null ) ? rateCardAdditonal.get(PHKey).ZVP_Rate__c : 0;
                        }
                        when  'Solo' {
                            List<String> parts = productKey.split('_');
                            String subKey = parts.isEmpty() ? '' : parts[parts.size() - 1];

                            postageRC = rateCardAdditonal.get(subKey);
                            if ( postageRC != null && postageRC.ZVP_Rate__c != null ) {
                                productItem.postagerate = postageRC.ZVP_Rate__c;
                            }
                            productItem.rate = productItem.rate * 1000;
                            
                        }

                        when else {
                            
                        }
                    }   // Prod Key
                    if ( rc.ZVP_Rate_Per_Qty__c == null || rc.ZVP_Rate__c == null )    {   // Null Rate
                        productItem.errorMessage = 'Invalid Rate Card with null Rate value for Product ' + productItem.productCode;
                        system.debug('Invalid Rate Card:' + rc.Id + ' for Product ' + productItem.productCode);
                        continue;
                    }
                    productItem.postageAmount = ( productItem.quantity / rc.ZVP_Rate_Per_Qty__c ) *  productItem.postagerate   * productItem.numberofMailings;
                    productItem.grossTotal = ( productItem.quantity / rc.ZVP_Rate_Per_Qty__c ) *  productItem.rate   * productItem.numberofMailings;
                    productItem.discountAmount = ( productItem.grossTotal * productItem.discountPer ) / 100;
                    productItem.netTotal = ( productItem.grossTotal - productItem.discountAmount )  + productItem.postageAmount;    // Net Total includes Postage
                    productItem.netTotal = productItem.netTotal.setScale(2, RoundingMode.HALF_UP); 
                    // Add Surcharge and P&H if applicable
                    productItem.surcharge =  (productItem.netTotal / productItem.numberofMailings) * SurchargeRate / 100;   // Surcharge as % of Net Total
                    productItem.surcharge = productItem.surcharge.setScale(2, RoundingMode.HALF_UP); 
                    productItem.surcharge = productItem.surcharge * productItem.numberofMailings;

                    productItem.processAndHandling =  PHRate * productItem.numberofMailings;   // 1 P&H per line per Mailing
                }   // Rate Card Match
            }   // For all Cart Items
            
        }
        return cartItems; 

    }

//------------------------------------------------------------------------------------------------// 
    @AuraEnabled  (cacheable=true)
    public static  List<productCart> performCartValidation(List<productCart> cartItems, Id recordId){
        // Perform any necessary validation for the cart items based on the Client Account Record Id
        // For example, check if the products in the cart are allowed for the client's account type or if there are any restrictions based on the recordId
        Boolean isArtWorkFoundinCart = false;
        Boolean isArtWorkRequired = false;

        Account acct = [SELECT Id , Name, ZVP_Franchise__r.ZVP_Quote_Price_Book__c, 
                                ZVP_Franchise__r.ZVP_Quote_Price_Book__r.Name,
                                ZVP_Franchise_s_Status__c,ZVP_Is_New_Client_for_Artwork__c,
                                ZVP_Franchise__r.AccountNumber
                         FROM Account WHERE Id = :recordId LIMIT 1];
        List<PricebookEntry> pbes = [select Id,Name, Product2.Name, ProductCode , Pricebook2.Name 
            from PricebookEntry 
            where Pricebook2Id = :acct.ZVP_Franchise__r.ZVP_Quote_Price_Book__c
                and IsActive = true
                and ZVP_Product_End_Date__c = null  ];
            Set<String> validProductCodes = new Set<String>();
        for ( PricebookEntry pbe : pbes){
            validProductCodes.add(pbe.ProductCode);
        }
        // Artwork Req Check for New Clients with Owned & Operated Franchise Status except for Franchise 3072
        if ( acct.ZVP_Franchise_s_Status__c == 'Owned & Operated' &&  
                    acct.ZVP_Is_New_Client_for_Artwork__c == true && 
                    acct.ZVP_Franchise__r.AccountNumber != '3072'  ){
                        isArtWorkRequired = true;
                    }

        for ( productCart pc : cartItems){
             // Check if product is in the valid product codes list
            if ( !validProductCodes.contains(pc.productCode) ){
                pc.errorMessage = 'Product ' + pc.productCode + ' is not allowed for this client.';
            }
            // Art Work Validation if Added
            if ( pc.productCode.contains('Artwork_Initiation_Fee') ){
                isArtWorkFoundinCart = true;
                if ( isArtWorkRequired == false ){   // If Artwork Initiation Fee is added for clients who are not new clients with Owned & Operated Franchise Status, show an error message
                    pc.errorMessage = 'Campaign Set Up Fee can only be added for new clients. Please remove from cart or choose a different account.';
                }
            }
            
        }

        // Artwork Validation misssing Check 
        if ( isArtWorkFoundinCart == false && isArtWorkRequired == true ){ 
            // If no Artwork Initiation Fee is in the cart, but the client is a new client with Owned & Operated Franchise Status, show an error message
                    productCart error = new productCart();
                    error.productCode = 'Artwork_Initiation_Fee';
                    error.errorMessage = 'Campaign Set Up Fee is required for new clients. Please add to cart or choose a different account.';
                    cartItems.add(error);
        }   // Artowkr Missed 
         

        return cartItems;
    }
//------------------------------------------------------------------------------------------------//    
    public class rateCard {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public String productCode { get; set; }
        @AuraEnabled public String productName  { get; set; }
        @AuraEnabled public Decimal rate  { get; set; }
        @AuraEnabled public Decimal initialQty  { get; set; }
        @AuraEnabled public Decimal qtyIncrements  { get; set; }
        @AuraEnabled public String pricingAppCategory  { get; set; }
        @AuraEnabled public String pricingAppUnit  { get; set; }
        @AuraEnabled public Boolean AllowDistribution  { get; set; }
        @AuraEnabled public Boolean AllowVersions  { get; set; }
        @AuraEnabled public Boolean AllowAutoRenew  { get; set; }
        @AuraEnabled public Boolean AllowCCO { get; set; }
        @AuraEnabled public Boolean isClipper  { get; set; }
        @AuraEnabled public Boolean isDesoto  { get; set; }

        public rateCard() {
            this.rate = 0;
            this.initialQty = 1;
            this.qtyIncrements = 1;
        }

    }

    public class productCart {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public String productCode { get; set; }
        @AuraEnabled public Decimal quantity  { get; set; }
        @AuraEnabled public Decimal numberofMailings  { get; set; }
        @AuraEnabled public Decimal discountPer  { get; set; }
        @AuraEnabled public Date startDate  { get; set; }
        @AuraEnabled public String promotion  { get; set; }
        @AuraEnabled public String campaign  { get; set; }
        @AuraEnabled public Integer desotoScenarioNumber  { get; set; }
        @AuraEnabled public Decimal CCODealPrice  { get; set; }
        @AuraEnabled public Decimal CCODealValue  { get; set; }

        @AuraEnabled public List<distverJobNTA> distribution { get; set; }
         
        // Output Fields
        @AuraEnabled public Decimal rate  { get; set; }
        @AuraEnabled public Decimal postagerate  { get; set; }
        @AuraEnabled public Decimal postageAmount  { get; set; }
        @AuraEnabled public Decimal grossTotal  { get; set; }
        @AuraEnabled public Decimal discountAmount  { get; set; }
        @AuraEnabled public Decimal netTotal  { get; set; }
        @AuraEnabled public Decimal surcharge  { get; set; }
        @AuraEnabled public Decimal processAndHandling  { get; set; }

        @AuraEnabled public String errorMessage  { get; set; }

        public productCart() {
            this.distribution = new List<distverJobNTA>();
        }

    }
    public class distverJobNTA {
        @AuraEnabled public String Version { get; set; }
        @AuraEnabled public String jobNTAName  { get; set; }
    }
     
    //------------------------------------------------------------------------------------------------// 
    //API to get Accounts to Select - No Search Parameter Return Top 10 Else Pattern Search by Client Name, Contact Name, Ext Id	
    @AuraEnabled  //(cacheable=true) //if cache searchkey stays null even though pass value/ returns old data
    public static List<Account> getAccounts(String searchkey){
        system.debug('passed search key: ' + searchkey);
        List<Account> accounts = new List<Account>();
        Set<Id> ids = new Set<Id>();

        if ( String.isBlank(searchkey) ){
            system.debug('get most recent accounts');
            for ( RecentlyViewed rv : [select Id, Name, IsActive, FirstName,LastViewedDate,  Type from RecentlyViewed  where Type = 'Account'   ]){
                                ids.add(rv.id);
                }

            accounts = [select Id, Name,Type, Owner.Name, blng__BillToContact__r.Name, ZVP_External_ID__c, ZVP_Franchise__r.Name, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber, ZVP_Franchise__r.ZVP_Franchise_Display_Name__c//,
                  //  ( select Id, Name, Email, Phone, ZVP_Billing_Contact__c from Contacts )
                    from Account 
                    where ZVP_Record_Type_Name__c = 'ZVP_Franchise_Business_Account'
                            AND ZVP_Franchise__r.Name <> null
                            AND ZVP_Is_Blocked__c = false
                            AND Id IN :ids
                            ORDER BY LastModifiedDate desc LIMIT 20 ];

        }else{
            // SOSL hits the full-text index. LIKE '%x%' cannot use indexes
            // because of the leading wildcard, so it forced a full table scan
            // on every keystroke.
            String trimmed = searchkey.trim();
            if (trimmed.length() < 2) {
                // SOSL requires terms of at least 2 chars; bail rather than throw.
                return accounts;
            }
            String[] reserved = new String[]{
                '\\', '+', '-', '&', '|', '!', '(', ')', '{', '}', '[', ']',
                '^', '"', '~', '*', '?', ':'
            };
            String sanitized = trimmed;
            for (String r : reserved) {
                sanitized = sanitized.replace(r, '\\' + r);
            }
            // Trailing * → "starts with" prefix match per token, which is what
            // users typing into a search box expect.
            String searchTerm = sanitized + '*';
            system.debug('SOSL searchTerm: ' + searchTerm);

            List<List<SObject>> hits = [
                FIND :searchTerm IN ALL FIELDS
                RETURNING Account(
                    Id, Name, Type, Owner.Name, blng__BillToContact__r.Name,
                    ZVP_External_ID__c, ZVP_Franchise__c,
                    ZVP_Franchise__r.Name, ZVP_Franchise__r.AccountNumber,
                    ZVP_Franchise__r.ZVP_Franchise_Display_Name__c
                    WHERE ZVP_Record_Type_Name__c = 'ZVP_Franchise_Business_Account'
                      AND ZVP_Franchise__r.Name <> null
                      AND ZVP_Is_Blocked__c = false
                    ORDER BY LastModifiedDate DESC
                    LIMIT 200
                )
            ];
            accounts = (List<Account>) hits[0];
    }
    system.debug('account list size: ' + accounts.size());
    return accounts;
    }   // getAccounts
 
//------------------------------------------------------------------------------------------------//
    @AuraEnabled
    public static List<marketJobs> getMarketsJobNTAs(String ProductCode, Id franchiseId ) {
        system.debug('ProductCode: ' + ProductCode);
        system.debug('franchiseId: ' + franchiseId);
       

        Set<String> brands = New Set<String>();
        Boolean isClipper = false;
        Boolean isSubNTAsDist = false;
        List<marketJobs> result = new List<marketJobs>();
        Set<Id> franchiseAccountIds = new Set<Id>();
        Date End_date;

        Product2 prod = Util.getProductbyCode(ProductCode);
        system.debug('prod: ' + prod);
    
         
        isClipper = prod.ZVP_is_Clipper__c;      
            
        if ( prod.ZVP_brands_Allowed__c != null ){
            for ( String s: prod.ZVP_brands_Allowed__c.split(',') )
                brands.add(s.trim());
        }
        isSubNTAsDist = (prod.ZVP_Product_Group2__c.contains('OffPage') || 
                                prod.ZVP_Product_Group2__c.contains('LDP') )?true:false;
                    
           
        if ( franchiseId != null ){
            franchiseAccountIds.add(franchiseId);
            End_date = System.today().addDays( 13 * 30) ;    // Next 13 Months Jobs for Market
        }
        else {
            End_date = System.today().addDays( 3 * 30) ;    // Next 3 Months Jobs for All Markets if No Market Selected   
        }
        System.debug('franchiseAccountIds: ' + franchiseAccountIds);
       
        
            
        List<ZVP_Job__c> jobs = new List<ZVP_Job__c>();
        String soql1 = 'SELECT Id, Name, CreatedDate, LastModifiedDate, ZVP_InhomeDt1__c, ' + 
                    'ZVP_Job_Franchise_Display_Name__c, ZVP_InsDeadline_DT__c,  ' + 
                    'ZVP_Distribution_Allowed__c , ZVP_is_Clipper_Magazine__c, ' + 
                    ' ZVP_Franchise__c, ' + 
                    'ZVP_MailDate__c,  ZVP_Franchise__r.Id,  ' + 
                    'ZVP_MP_YEAR__c, ZVP_MP_MONTH__c, ZVP_MP_CYCLE__c,' +
                    'ZVP_Sig_LOFDT__c, ZVP_PlusOne_LOF__c, ZVP_Sig_ATPDT__c,ZVP_Nsig_ATPDT__c, ZVP_PlusOne_ATP__c,' +
                    'ZVP_Brand__c, ' +
                    'ZVP_Franchise__r.Name, ZVP_Franchise__r.ZVP_Account_Status__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Appointment_Method__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Assigned_NTA__c, ' + 
                    'ZVP_Franchise__r.ZVP_External_ID__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Franchise_ID__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Franchise_ID__pc,  ' + 
                    'ZVP_Franchise__r.AccountNumber,  ' + 
                    'ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ' + 
                    ' ( SELECT Id, Name, ZVP_Delete_Flag__c, ZVP_Job_Franchise_Display_Name__c, ' + 
                    '    ZVP_Job__c, ZVP_NTA_Desc__c, ZVP_NTA_Qty__c, ZVP_NTA__c,  ' + 
                    '    ZVP_Wrap_Available_Status__c,  ZVP_Legacy_Issue__c,ZVP_Job_NTA_Info_Display__c , ' + 
                    '    ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c  , ' + 
                    '    ZVP_FranchiseNTA_Lookup__r.ZVP_LIST_VENDOR__c, ZVP_FranchiseNTA_Lookup__r.ZVP_Procure_Vendor__c, ZVP_FranchiseNTA_Lookup__r.ZVP_PrimaryZip__c ' + 
                    '   FROM Job_NTAs__r ' + 
                    '   where ZVP_Delete_Flag__c = false  ';
            if ( isSubNTAsDist )    // Only Sub-NTAs
                soql1 += 'and ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c = \'Sub-NTA [7]\'';
            else    // only Non-Sub NTAs
                soql1 += ' and ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c != \'Sub-NTA [7]\'';

            soql1 += '   ORDER BY ZVP_NTA__c )  ' + 
            'FROM ZVP_Job__c  ' + 
            'WHERE  ZVP_MailDate__c >= TODAY and ZVP_MailDate__c <= :End_date   ' + 
            'and ZVP_NumberofNTAs__c > 0 ' +
            'and ZVP_delete_Flag__c = false ' ;

            if ( franchiseAccountIds.size() > 0 )
                soql1 += ' and ZVP_Franchise__c in :franchiseAccountIds   ' ;

            if ( isClipper){
                soql1 += ' and  ZVP_Brand__c in :brands   ' +
                         ' and ZVP_is_Clipper_Magazine__c = true  ' ;
            }
            else {  // Valpak Print
                soql1 += ' and ZVP_is_Clipper_Magazine__c = false  ' ;
            }
                

            soql1 += ' ORDER BY ZVP_MailDate__c ' ;
            

        system.debug('getJobNTAsForMarket SOQL:' + soql1);

        jobs = Database.query(soql1);

        Map<Id, marketJobs> marketMap = new Map<Id, marketJobs>();
        integer resultsindex = 0;
        Set<Id> acctIds = new Set<Id>();
        for ( ZVP_Job__c j : jobs ){
            acctIds.add(j.ZVP_Franchise__c);
        }
        Map<Id, Account> acctMap = new Map<Id, Account>( [ select Id, Name, ZVP_Franchise_Display_Name__c, ZVP_External_ID__c
                                                        from Account where Id in :acctIds ] );
        for ( ZVP_Job__c j : jobs ){

            if ( j.Job_NTAs__r == null || j.Job_NTAs__r.size() == 0 ) continue; // Skip Jobs with No NTAs
             DateTime deadlineTime;
           
            // Check Deadline Time If No Late Amendment Permission Allowed
            if ( !FeatureManagement.checkPermission('ZVP_Allow_Late_Amendments') ){

                if ( j.ZVP_Brand__c == 'Save [16]' ) {  
                    deadlineTime = j.ZVP_PlusOne_LOF__c; }      
                else if ( prod.ZVP_Deadline_Type__c == 'OffPage'  ) {
                    deadlineTime = j.ZVP_PlusOne_LOF__c; }
                else if ( prod.ZVP_Deadline_Type__c == 'OnPage'   ) {
                    deadlineTime = j.ZVP_Sig_LOFDT__c; }
                else if ( prod.ZVP_Deadline_Type__c == 'Signature'   ) {
                    deadlineTime = j.ZVP_Sig_LOFDT__c; }
                else if ( prod.ZVP_Deadline_Type__c == 'Non-Signature'   ) {
                    deadlineTime = j.ZVP_NSig_LOFDT__c; }
                else if ( prod.ZVP_Deadline_Type__c == 'PlusOne'   ) {
                    deadlineTime = j.ZVP_PlusOne_LOF__c; }
                else {
                    deadlineTime = j.ZVP_Sig_LOFDT__c; 
                }
            
                if ( deadlineTime != null && deadlineTime < system.now() ) continue;    // No Deadline or Deadline Passed skip Job 
            }

            // Collect the Jobs and NTAs for Each Mailing Market 
            marketJobs mj; 
            if ( !marketMap.containsKey(j.ZVP_Franchise__c) ){
                mj = new marketJobs();
                mj.index = resultsindex++;
                mj.franchiseId = j.ZVP_Franchise__c;
                mj.market = acctMap.get(j.ZVP_Franchise__c);
                marketMap.put(j.ZVP_Franchise__c, mj);
            }
            else {
                mj = marketMap.get(j.ZVP_Franchise__c);
            }
            mj.jobs.add(j);
        }

        for ( Id mkId : marketMap.keySet() ){
            result.add( marketMap.get(mkId) );
        }
        return result;

    }
//------------------------------------------------------------------------------------------------//    
    public class marketJobs {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public Id franchiseId { get; set; }
        @AuraEnabled public Account market { get; set; }
        @AuraEnabled public List<ZVP_Job__c> jobs { get; set; }

        marketJobs(){
                jobs = new List<ZVP_Job__c>();
        }

    }
//------------------------------------------------------------------------------------------------//

    @AuraEnabled 
    public static  String createQuote(List<productCart> cartItems, Id accountId){
        String retMessage = '';
        Id quoteId ;
        Date earliestStartDate ; 
        // Create Quote and Quote Lines based on the Cart Items and return Quote Id
        Account acct = [SELECT Id , Name, ZVP_Franchise__r.ZVP_Quote_Price_Book__c, ZVP_Franchise__r.ZVP_Quote_Price_Book__r.Name
                         FROM Account WHERE Id = :accountId LIMIT 1];
        try {

             SBQQ__Quote__c quote =  SimpleQuoteController.CreateOpptandQuote(acct.Id, 1, null, false); // Don't Save Yet
              

            // Fill in Quote Header Details for Pricing Estimator
             quote.ZVP_Source_App__c = 'Pricing Estimator';
             quote.ZVP_Post_Process_Progress__c = true;   // Set Post Process Progress to True to Indicate Quote Lines Creation in Progress
             quote.ZVP_Internal_Notes__c = JSON.serialize(cartItems);   // Temp to See the Cart Data 
             // Find Sales Campaign from First Line and assign to Quote 
             if ( cartItems.size() > 0 ){

                String CampaignLookup = cartItems[0].campaign; 
                earliestStartDate = cartItems[0].startDate; 
                if ( CampaignLookup != null && CampaignLookup != 'None' ){
                    CampaignLookup = '%' + CampaignLookup + '%';
                    quote.ZVP_Sales_Campaign__c = [SELECT Id, Name, ZVP_Sales_Campaign__c, ZVP_Sales_Campaign__r.Name 
                                    from ZVP_Rate_Card__c 
                                    where ZVP_Sales_Campaign__c != null 
                                    and ZVP_End_Date__c >= TODAY 
                                    and ZVP_Sales_Campaign__r.Name like :CampaignLookup  
                                    limit 1]?.ZVP_Sales_Campaign__c;  
                }
               
                //for ( productCart pc : cartItems){
                //    earliestStartDate = ( pc.startDate < earliestStartDate ) ? pc.startDate : earliestStartDate;
                //}
                    
             }
             quote.SBQQ__StartDate__c = earliestStartDate;
             insert quote;      // Now Insert Quote to get Quote Id for Quote Lines Creation

             quoteId = quote.Id;
             quote = [select id, Name from SBQQ__Quote__c where Id = :quoteId];

             retMessage = quote.Name + ' Quote Created Successfully with Id: ' + quote.Id ;
        }
        catch (Exception e) {
          //  throw new AuraHandledException(e.getMessage());
          retMessage = 'Error Creating Quote: ' + e.getMessage();
        }
        
        system.debug(retMessage);

        // Call Batch Job so Avoid CPQ Queuable Limits and to Process in Batches if Cart Items are Large
        Database.executeBatch(new bkjob_PricingAppQuote(JSON.serialize(cartItems), quoteId, 'CreateBundles'), 1);
         
        return retMessage;
    }
    
//------------------------------------------------------------------------------------------------// 
/*
    @future (callout=true)
    public static void createQuoteLinesAsync(String cartdata, Id quoteId){
        // Future Method to Create Quote Lines for the Cart Items
        List<productCart> cartItems = (List<productCart>) JSON.deserialize(cartdata, List<productCart>.class);

        SBQQ__Quote__c quote = [select id, Name, SBQQ__Account__c, SBQQ__Account__r.ZVP_Franchise__c, 
                            SBQQ__Account__r.ZVP_Franchise__r.ZVP_Quote_Price_Book__c 
                            from SBQQ__Quote__c where Id = :quoteId];

        List<PricebookEntry> pbes = [select Id,Name, Product2.Name, ProductCode , Pricebook2.Name 
            from PricebookEntry where Pricebook2Id = :quote.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Quote_Price_Book__c
                and IsActive = true
                and ZVP_Product_End_Date__c = null  ];
            Set<String> validProductCodes = new Set<String>();
        
       // Implement Logic to Create Quote Lines for Each Cart Item and Associate with the Quote Id


    }
*/
//------------------------------------------------------------------------------------------------//

public Static String getRateCardLookupProdCode(Product2 prod ){
    String lookupCode = prod.ProductCode;
    if ( prod.ProductCode == 'Wrapper_Bundle_Single_Panel_Dig' ){
                lookupCode = 'CP44';
    }
    else if ( prod.ProductCode == 'Wrapper_Bundle_Multi_Panel_Flyer_Dig' ){
        lookupCode = '2FP44';
    } 

    if ( prod.family.contains('Valpak Print') ){
        lookupCode = lookupCode + '_Local';
    }
    return lookupCode;
    }   // End getRateCardLookupProdCode

}