public with sharing class ZVP_QuoteLine_SalesAttributesController {
    Id qlid ;
    public SBQQ__QuoteLine__c currql{get;set;}
    public SBQQ__QuoteLine__c bundleql{get;set;}
    public SBQQ__QuoteLine__c bluePrnql{get;set;}
    public String selslsPromo{get;set;}
    public List<selectOption> SalesPromoOptions {get;set;}
    public Integer NumOfSalesPromos{get;set;}
    public PageReference returnPage;
    public String vpoVariant{get;set;}
    public String expectedVariant{get;set;}
    public Boolean overrideVariant{get;set;}
    public String startDateFormatted{get;set;}
    public Boolean isLoading{get;set;}
    public String titleText{get;set;}
    public String subTitleText{get;set;}



    public ZVP_QuoteLine_SalesAttributesController() {
        isLoading = true;
        NumOfSalesPromos = 0;
        titleText = 'Sales Attributes';
        subTitleText = '';

        if (ApexPages.currentPage().getParameters().get('Id') <> 'null' ) {
            qlid = ApexPages.currentPage().getParameters().get('Id');

            Map<string,string> URLParameters = ApexPages.currentPage().getParameters();
            system.debug('URLParameters:' + URLParameters);

            currql = [select Id, Name, SBQQ__Number__c,  SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__Quantity__c,  ZVP_Quote_Line_Type__c, SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c  from SBQQ__QuoteLine__c
                                where id = :qlid limit 1];
            
            Set<Id> bundleids = New Set<Id>();                    
            bundleids.add(currql.id);
            if ( currql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c != null)
                bundleids.add(currql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c);
            if ( currql.SBQQ__RequiredBy__c != null)
            bundleids.add(currql.SBQQ__RequiredBy__c);
                
            List<SBQQ__QuoteLine__c> lstQl = [select Id, Name, SBQQ__Number__c, SBQQ__Quote__c, SBQQ__ProductCode__c,SBQQ__ProductFamily__c,
                    SBQQ__Product__c, SBQQ__Product__r.Name, SBQQ__Product__r.ProductCode, ZVP_Sales_Promo__c,
                    SBQQ__StartDate__c, SBQQ__Quantity__c,  ZVP_Quote_Line_Type__c,ZVP_Discount_Promotion__c ,
                    SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c,
                    SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Status__c , SBQQ__Quote__r.SBQQ__Account__c, 
                    SBQQ__Quote__r.SBQQ__Account__r.ZVP_VIC_Category1__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_VIC_Category2__c, 
                    SBQQ__Quote__r.SBQQ__Account__r.ZVP_NAIC__c , ZVP_Sales_Line_Header__c, ZVP_Override_Variant__c , SBQQ__Quote__r.Name
                    from SBQQ__QuoteLine__c 
                    where ( id in :bundleids or SBQQ__RequiredBy__c in :bundleids ) 
                    and SBQQ__ProductFamily__c in ( 'Valpak Print', 'Clipper Print', 'Clipper Digital' )
                    and SBQQ__Product__r.SBQQ__SubscriptionPricing__c <> null       // Subscription Product
                    and ZVP_Distribution_Type__c = null   // Exclude Loc/Out/Blk/Supp
                    and (Not SBQQ__ProductCode__c like 'Wrapper%' )
                    limit 1];

            if ( lstQl.size() > 0) {

                bluePrnql = lstQl[0];
                system.debug('bluePrnql: ' + bluePrnql);
                Date startDate = bluePrnql.SBQQ__StartDate__c;
                startDateFormatted = startDate.month() + '/' + startDate.day() + '/' + startDate.year();
                titleText = 'Sales Attributes - Bundle Line # ' + bluePrnql.SBQQ__Number__c;
                subtitleText = bluePrnql.SBQQ__Quote__r.Name + ' • ' +  bluePrnql.SBQQ__Product__r.ProductCode + ' • ' + startDateFormatted;
                
                selslsPromo = bluePrnql.ZVP_Sales_Promo__c;     // Set What already have to screen

                overrideVariant = bluePrnql.ZVP_Override_Variant__c; //get current flag
                expectedVariant = VariantCalculator.getVariant('Quote Line', bluePrnql.Id, null);
                system.debug('expectedVariant: ' + expectedVariant);
                //get sales line header vpo orders
                Id SLHId = bluePrnql.ZVP_Sales_Line_Header__c;
                if(SLHId <> NULL){
                    list<Order__c> vpoOrder = new list<Order__c>([select Id, ZVP_Mailing_Program__c
                        from Order__c 
                        where ZVP_Sales_Line_Header__c = :SLHId 
                        and ZVP_Order_Class__c != 'VI' ]);
                    
                    if(vpoOrder.size()>0) vpoVariant = vpoOrder[0].ZVP_Mailing_Program__c;
                    system.debug('vpoVariant: ' + vpoVariant);
                }

                
                
            } else {
            // ApexPages.addmessage(new ApexPages.message(ApexPages.severity.INFO,'No Print Quote Line Found'));
    
            }

        }

        isLoading = false;
    }
 public PageReference save() {
        system.debug('NumOfSalesPromos: ' + NumOfSalesPromos);
        system.debug('selslsPromo: ' + selslsPromo);
        system.debug('vpoVariant: ' + vpoVariant);
        system.debug('overrideVariant: ' + overrideVariant);

        try{
            QuoteLineTriggerHandler.SaveFromSalesAttributes = true;

            //only update if option was available
            if(NumOfSalesPromos>0) bluePrnql.ZVP_Sales_Promo__c = selslsPromo;
            if(vpoVariant <> NULL) bluePrnql.ZVP_Override_Variant__c = overrideVariant;

            update bluePrnql;
            
            ApexPages.addMessage(new ApexPages.Message(ApexPages.severity.Info, 'Sales Attribute Update Success.'));

        } 
        catch(DmlException  ex){
        
            ApexPages.addMessage(new ApexPages.Message(ApexPages.severity.ERROR, 'Save Failed.' + ex.getMessage()));
        }
        QuoteLineTriggerHandler.SaveFromSalesAttributes = false;
        return null;        
        //return new PageReference('/apex/sbqq__sb?id=' + bluePrnql.SBQQ__Quote__c + '#quote/le?qId=' + bluePrnql.SBQQ__Quote__c);

       //return returnPage;
    }

    public boolean getShowSaveButton(){
        Boolean showSaveButton = false;
        if(NumOfSalesPromos>0 || (bluePrnql.SBQQ__Quantity__c > 0 && vpoVariant <> NULL)) showSaveButton = true;
        return showSaveButton;
    }
    
	public List<selectOption> getslsPromo() {
        SalesPromoOptions = new List<selectOption>();
        if ( bluePrnql == null) return SalesPromoOptions;

        Map<String,ZVP_Sales_Attributes_Setup__c> mapsattr = new  Map<String,ZVP_Sales_Attributes_Setup__c> ();
        // Collect all Includes and the Exclude to remove
        for(ZVP_Sales_Attributes_Setup__c sas : [select Id, Name, ZVP_Attribute_Key__c,  ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Include_Exclude__c,
                ZVP_Franchise_Status__c, ZVP_Franchise__c, ZVP_Category__c, ZVP_NAIC__c, 
                ZVP_Account__c, ZVP_Product__c, ZVP_Discount_Promotion__c , ZVP_Option_Value__c   
                from ZVP_Sales_Attributes_Setup__c 
                where ZVP_Attribute_Key__c = 'Sales Promo'  
                and ZVP_Start_Date__c <= :bluePrnql.SBQQ__StartDate__c 
                and ZVP_End_Date__c >= :bluePrnql.SBQQ__StartDate__c 
                and ZVP_Option_Value__c <> null 
                order by ZVP_Include_Exclude__c ] ) {
            system.debug('sas:' + sas)   ; 
            // Franchise Status    
            if ( sas.ZVP_Franchise_Status__c <> null && sas.ZVP_Franchise_Status__c <> bluePrnql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Status__c)
                continue;
            // Franchise
            if ( sas.ZVP_Franchise__c <> null && sas.ZVP_Franchise__c <> bluePrnql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c)
                continue;
            // Category 1
            if ( sas.ZVP_Category__c <> null && sas.ZVP_Category__c <> bluePrnql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_VIC_Category1__c)
                continue;
            // NAIC
            if ( sas.ZVP_NAIC__c <> null && sas.ZVP_NAIC__c <> bluePrnql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_NAIC__c)
                continue;
            // Business Account (Client/Prospect)
            if ( sas.ZVP_Account__c <> null && sas.ZVP_Account__c <> bluePrnql.SBQQ__Quote__r.SBQQ__Account__c)
                continue;
            // Product
            if ( sas.ZVP_Product__c <> null && sas.ZVP_Product__c <> bluePrnql.SBQQ__Product__c)
                continue;

            // Discount Promo 
            if ( sas.ZVP_Discount_Promotion__c <> null && sas.ZVP_Discount_Promotion__c <> bluePrnql.ZVP_Discount_Promotion__c)
            continue;


            if ( sas.ZVP_Include_Exclude__c == 'I'){
                    mapsattr.put(sas.ZVP_Option_Value__c, sas);
            }
            else {      // Exclude come after Include lines, so can able to remove 
                    mapsattr.remove(sas.ZVP_Option_Value__c);
            }
            system.debug('mapsattr:' + mapsattr);
        }
        // Now add all Possible Value to Select Options to Choose by User
        if ( !mapsattr.isEmpty() ){
            for ( ZVP_Sales_Attributes_Setup__c sas: mapsattr.values()){
                SalesPromoOptions.add(new selectOption(sas.ZVP_Option_Value__c,sas.ZVP_Option_Value__c));
            }
        }

        NumOfSalesPromos = SalesPromoOptions.size();
		return SalesPromoOptions;
    }

    
}