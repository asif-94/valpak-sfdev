public class RolledUpLineColumnContentController {
    
    public string ChangedBackgroundColor { get{return '#ffa0a0';} }
    public string UnChangedBackgroundColor { get{return 'transparent';} }

    public Id QuoteId;
    public Boolean IsAmendment {get;set;}
    public Boolean ShowLineItemDetails {get;set;}
    public Boolean ShowTax {get; set;}
    public Boolean isAutoRenew {get; set;}
    public Boolean hasCcoDeal {get; set;} // for ccodeal text on doc
    public Date minQlStartDate {get{
        Date minDate = Date.newInstance(3000,1,1);
        for(SBQQ__QuoteLine__c ql : QuoteLines){
            if(ql.SBQQ__StartDate__c != null && ql.SBQQ__StartDate__c < minDate){
                minDate = ql.SBQQ__StartDate__c;
            }
        }
        if(minDate == Date.newInstance(3000,1,1)){
            return null;
        }else{
            return minDate;
        }
    }}
    public Date maxQlEndDate {get{
        Date maxDate = Date.newInstance(1900,1,1);
        for(SBQQ__QuoteLine__c ql : QuoteLines){
            if(ql.SBQQ__EndDate__c != null && ql.SBQQ__EndDate__c > maxDate){
                maxDate = ql.SBQQ__EndDate__c;
            }
        }
        if(maxDate == Date.newInstance(1900,1,1)){
            return null;
        }else{
            return maxDate;
        }
    }}
    public Integer monthsTerm {
        get{
            if(minQlStartDate == null || maxQlEndDate == null){
                return null;
            }
            Integer months = 0;
            Integer yearDiff = maxQlEndDate.year() - minQlStartDate.year();
            Integer monthDiff = maxQlEndDate.month() - minQlStartDate.month();
            months = yearDiff * 12 + monthDiff + 1;
            return months;
        }
    }
    public String autoRenewMessage {
        get {
            if (monthsTerm == null) {
                return 'AUTO RENEW CONTRACT OPT-IN';
            }
            return 'AUTO RENEW CONTRACT OPT-IN ' + monthsTerm + ' MONTH TERM';
        }
    }
    
    public String ccoDealMessage {
        get {
            if (hasCcoDeal) {
                return 'If you do not honor all CCO certificates when presented by consumers we will bill you for the full cash value of the CCO Deal.';
            }
            return null;
        }
    }
    // Current Quote info
    public List<SBQQ__QuoteLine__c> QuoteLines;
    public Map<Id, List<ZVP_Distribution_Version__c>> VersionsBySalesLineHeaderId;
    public Map<Id, List<ZVP_Job_NTA_Selection__c>> NTAsByVersionId;
    public List<QuoteLineWrapper> QuoteLineWrappers {get;set;}

    //Previous Quote info
    public List<SBQQ__QuoteLine__c> PreviousQuoteLines;
    public Map<Id, List<ZVP_Distribution_Version__c>> PreviousVersionsBySalesLineHeaderId;
    public Map<Id, List<ZVP_Job_NTA_Selection__c>> PreviousNTAsByVersionId;
    public List<QuoteLineWrapper> PreviousQuoteLineWrappers;


    public Boolean QuoteLinesFound {get{ return QuoteLineWrappers.size() > 0; }}
    public Decimal TotalQuotePrice {get{ return SubTotalPrice + EstimatedTaxPrice; }}
    public Decimal SubTotalPrice{
        get{
            Decimal price = 0.0;
            for (QuoteLineWrapper qlw : QuoteLineWrappers){
                price += qlw.TotalPrice;

                for(QuoteLineWrapper secondLine : qlw.ChildLines){
                    price += secondLine.TotalPrice;

                    for(QuoteLineWrapper thridLine : secondLine.ChildLines){
                        price += thridLine.TotalPrice;
                    }
                }
            }
            return price;
        }
    }

    public Decimal EstimatedTaxPrice{
        get{
            Decimal price = 0.0;
            for (QuoteLineWrapper qlw : QuoteLineWrappers){
                price += qlw.EstimatedTax;

                for(QuoteLineWrapper secondLine : qlw.ChildLines){
                    price += secondLine.EstimatedTax;

                    for(QuoteLineWrapper thridLine : secondLine.ChildLines){
                        price += thridLine.EstimatedTax;
                    }
                }
            }
            return price;
        }
    }

    public RolledUpLineColumnContentController(Id quoteIdParam){
        QuoteId = quoteIdParam;
        StartUp();  
    }
    
    public RolledUpLineColumnContentController(ApexPages.StandardController controller) {
        QuoteId = (Id)ApexPages.currentPage().getParameters().get('qid');
        StartUp();        
    }
    
    public void StartUp(){
        ShowTax = false;
        IsAmendment = false;
        isAutoRenew = false;
        hasCcoDeal = false;
        QueryRelatedRecords();
        QuoteLineWrappers = CreateQuoteLineWrappersAsBundlesFromQuoteLines(QuoteLines); 
        PreviousQuoteLineWrappers = CreateQuoteLineWrappersAsBundlesFromQuoteLines(PreviousQuoteLines); 
        //HideUnitPriceFromBundleLines(QuoteLineWrappers);
        SetVisiblePrice(QuoteLineWrappers);    
        SetVisiblePrice(PreviousQuoteLineWrappers);
        //HideLowestPrintQuantities(QuoteLineWrappers);
        UpdateWrappersForAmendment(QuoteLineWrappers, PreviousQuoteLineWrappers);
        RollUpSubtotalAndTaxForParentLines(QuoteLineWrappers);
        RollUpSubtotalAndTaxForParentLines(PreviousQuoteLineWrappers);
        //System.debug('QuoteLineWrappers: ' + QuoteLineWrappers);
       // System.debug('QuoteLineWrappers: ' + JSON.serialize(QuoteLineWrappers));
    }       
        
    public void QueryRelatedRecords(){





        // Query current quote lines
        QuoteLines = [SELECT Id, Name, SBQQ__BillingFrequency__c, SBQQ__BillingType__c, SBQQ__ChargeType__c, SBQQ__EffectiveQuantity__c, ZVP_Quantity_Increments__c,
                        SBQQ__ListPrice__c, SBQQ__NetPrice__c, SBQQ__NetTotal__c, SBQQ__PriorQuantity__c, SBQQ__Quantity__c,ZVP_Aggregated_Quantity__c, SBQQ__UpgradedQuantity__c, ZVP_Estimated_Tax__c,
                        SBQQ__Number__c, SBQQ__ProductName__c, SBQQ__ProductCode__c, ZVP_Distribution_Type__c, ZVP_Discount_Promotion__c, ZVP_Sales_Line_Header__c, ZVP_Selective_Targeting__c,
                        SBQQ__ProductFamily__c, SBQQ__EffectiveStartDate__c, SBQQ__StartDate__c, SBQQ__EndDate__c, ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c,
                        SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c,ZVP_Bundle_Deal_Name__c,blng__BillableUnitPrice__c,
                        SBQQ__UpgradedSubscription__c, SBQQ__UpgradedSubscription__r.SBQQ__QuoteLine__c, SBQQ__UpgradedAsset__c, SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__c, SBQQ__Quote__r.SBQQ__Type__c,
                        SBQQ__Quote__r.SBQQ__Account__r.ZVP_Billing_Document_Lines_Display__c, SBQQ__Quote__r.SBQQ__Account__c, ZVP_Multclient__c, SBQQ__Product__r.ZVP_Product_Type__c ,
                        ZVP_CCO_Deal_Price__c,ZVP_CCO_Deal_Value__c, SBQQ__Quote__r.ZVP_Auto_Renew__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_NTA_Presentation_Type__c
                      FROM SBQQ__QuoteLine__c
                      WHERE SBQQ__Quote__c = :QuoteId
                     ORDER BY SBQQ__EffectiveStartDate__c, SBQQ__ProductFamily__c DESC, ZVP_Distribution_Type__c, SBQQ__ProductName__c];
        System.debug('QuoteId: ' + QuoteId + ', Quotelines: ' + JSON.serialize(QuoteLines));
        if ( QuoteLines.size() == 0)    return;
        Id accountId = QuoteLines[0].SBQQ__Quote__r.SBQQ__Account__c;

        //CCO Text
        for (SBQQ__QuoteLine__c ql : QuoteLines) {
            if (ql.SBQQ__ProductCode__c == 'CL-CCODEAL') {
                hasCcoDeal = true;
                break;
            }
        }

        if(QuoteLines.size() > 0 ){//&& !IsAmendment){
            IsAmendment =  QuoteLines[0].SBQQ__Quote__r.SBQQ__Type__c == 'Amendment';
            ShowLineItemDetails = QuoteLines[0].SBQQ__Quote__r.SBQQ__Account__r.ZVP_Billing_Document_Lines_Display__c == 'Detailed';
            isAutoRenew = QuoteLines[0].SBQQ__Quote__r.ZVP_Auto_Renew__c;
        }

        // Query current quote versions
        Set<Id> headerIds = new Set<Id>();
        for(SBQQ__QuoteLine__c ql : QuoteLines){
            headerIds.add(ql.ZVP_Sales_Line_Header__c);
        }
        List<ZVP_Distribution_Version__c> versions = [  SELECT Id, ZVP_Pending_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c
                                                        FROM ZVP_Distribution_Version__c
                                                        WHERE ZVP_Sales_Line_Header__c in :headerIds
                                                        AND ZVP_Pending_Delete__c = FALSE
                                                        ORDER BY ZVP_Sales_Line_Header__c, ZVP_Pending_Short_Name__c];
        System.debug('Versions: ' + JSON.serialize(versions));

        Set<Id> versionIds = new Set<Id>();
        Id currHeader = null;
        VersionsBySalesLineHeaderId = new Map<Id, List<ZVP_Distribution_Version__c>>();
        for(ZVP_Distribution_Version__c vers : versions){
            versionIds.add(vers.Id);
            if(currHeader == vers.ZVP_Sales_Line_Header__c){
                VersionsBySalesLineHeaderId.get(vers.ZVP_Sales_Line_Header__c).add(vers);
            }else{
                VersionsBySalesLineHeaderId.put(vers.ZVP_Sales_Line_Header__c, new List<ZVP_Distribution_Version__c> {vers});
                currHeader = vers.ZVP_Sales_Line_Header__c;
            }
        }
        System.debug('VersionsBySalesLineHeaderId: ' + JSON.serialize(VersionsBySalesLineHeaderId));

        // Query current quote NTAs
        List<ZVP_Job_NTA_Selection__c> ntasAll = [ SELECT id, Name, ZVP_JOBNTA__c, ZVP_Distribution_Version__c, ZVP_Double_Insert__c,
                                                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c,
                                                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c,
                                                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                                                ZVP_JOBNTA__r.ZVP_Job__r.Name,
                                                ZVP_JOBNTA__r.ZVP_NTA__c,
                                                ZVP_JobNTA__r.ZVP_NTA_Desc__c,
                                                ZVP_NTA_Ownership__c 
                                                FROM ZVP_Job_NTA_Selection__c
                                                WHERE ZVP_Distribution_Version__c in :versionIds
                                                AND ZVP_Is_Deleted__c = false
                                                AND ZVP_Pending_Delete__c = FALSE
                                                ORDER BY ZVP_Distribution_Version__c, ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c, ZVP_JOBNTA__r.ZVP_Job__r.Name, ZVP_JOBNTA__r.Name];
       // System.debug('NTAs: ' + JSON.serialize(ntasAll));

       //Limit to NTAs owned by current quote (long text area so can't filter in SOQL)
       List<ZVP_Job_NTA_Selection__c> ntas = new List<ZVP_Job_NTA_Selection__c>();
       for(ZVP_Job_NTA_Selection__c n : ntasAll){
            if(n.ZVP_NTA_Ownership__c == null){
                ntas.add(n);
            } else if(n.ZVP_NTA_Ownership__c.contains(accountId)) {
                ntas.add(n);
            }

       }

        Id currVers = null;
        NTAsByVersionId = new Map<Id, List<ZVP_Job_NTA_Selection__c>>();
        for(ZVP_Job_NTA_Selection__c nta : ntas){
            if(currVers == nta.ZVP_Distribution_Version__c){
                NTAsByVersionId.get(nta.ZVP_Distribution_Version__c).add(nta);
            }else{
                NTAsByVersionId.put(nta.ZVP_Distribution_Version__c, new List<ZVP_Job_NTA_Selection__c>{nta});
                currVers = nta.ZVP_Distribution_Version__c;
            }
        }
       // System.debug('NTAsByVersionId: ' + JSON.serialize(NTAsByVersionId));
        
        // If amendment, query previous lines
        If (IsAmendment){            
            Set<Id> previousQuoteLineIds = new Set<Id>();
            for (SBQQ__QuoteLine__c ql : QuoteLines){
                if(ql.SBQQ__UpgradedSubscription__c != null){
                    previousQuoteLineIds.add(ql.SBQQ__UpgradedSubscription__r.SBQQ__QuoteLine__c);
                }else if(ql.SBQQ__UpgradedAsset__c != null){
                    previousQuoteLineIds.add(ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__c);
                }
            }
            
            PreviousQuoteLines = [  SELECT Id, Name, SBQQ__BillingFrequency__c, SBQQ__BillingType__c, SBQQ__ChargeType__c, SBQQ__EffectiveQuantity__c, ZVP_Quantity_Increments__c,
                                    SBQQ__ListPrice__c, SBQQ__NetPrice__c, SBQQ__NetTotal__c, SBQQ__PriorQuantity__c, SBQQ__Quantity__c,ZVP_Aggregated_Quantity__c, SBQQ__UpgradedQuantity__c, ZVP_Estimated_Tax__c,
                                    SBQQ__Number__c, SBQQ__ProductName__c, SBQQ__ProductCode__c, ZVP_Distribution_Type__c, ZVP_Discount_Promotion__c, ZVP_Sales_Line_Header__c, ZVP_Selective_Targeting__c,
                                    SBQQ__ProductFamily__c, SBQQ__EffectiveStartDate__c, SBQQ__StartDate__c, SBQQ__EndDate__c, ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c,
                                    SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c,
                                    SBQQ__UpgradedSubscription__c, SBQQ__UpgradedSubscription__r.SBQQ__QuoteLine__c, SBQQ__UpgradedAsset__c,
                                    SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__c, SBQQ__Quote__r.SBQQ__Type__c, ZVP_Multclient__c,
                                    ZVP_Bundle_Deal_Name__c, SBQQ__Product__r.ZVP_Product_Type__c, blng__BillableUnitPrice__c,
                                    ZVP_CCO_Deal_Price__c,ZVP_CCO_Deal_Value__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_NTA_Presentation_Type__c
                                    FROM SBQQ__QuoteLine__c
                                    WHERE Id IN :previousQuoteLineIds
                                    ORDER BY SBQQ__EffectiveStartDate__c, SBQQ__ProductFamily__c DESC, ZVP_Distribution_Type__c, SBQQ__ProductName__c];
         //   System.debug('Previous Quotelines: ' + JSON.serialize(PreviousQuoteLines));

            // Query previous quote versions
            Set<Id> previousHeaderIds = new Set<Id>();
            for(SBQQ__QuoteLine__c ql : PreviousQuoteLines){
                previousHeaderIds.add(ql.ZVP_Sales_Line_Header__c);
            }
            List<ZVP_Distribution_Version__c> previousVersions = [  SELECT Id, ZVP_Pending_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c
                                                                    FROM ZVP_Distribution_Version__c
                                                                    WHERE ZVP_Sales_Line_Header__c in :previousHeaderIds
                                                                    AND ZVP_Pending_Delete__c = FALSE
                                                                    ORDER BY ZVP_Sales_Line_Header__c, ZVP_Pending_Short_Name__c];
            System.debug('Previous Versions: ' + JSON.serialize(previousVersions));

            Set<Id> previousVersionsIds = new Set<Id>();
            currHeader = null;
            PreviousVersionsBySalesLineHeaderId = new Map<Id, List<ZVP_Distribution_Version__c>>();
            for(ZVP_Distribution_Version__c vers : previousVersions){
                previousVersionsIds.add(vers.Id);
                if(currHeader == vers.ZVP_Sales_Line_Header__c){
                    PreviousVersionsBySalesLineHeaderId.get(vers.ZVP_Sales_Line_Header__c).add(vers);
                }else{
                    PreviousVersionsBySalesLineHeaderId.put(vers.ZVP_Sales_Line_Header__c, new List<ZVP_Distribution_Version__c> {vers});
                    currHeader = vers.ZVP_Sales_Line_Header__c;
                }
            }
            System.debug('PreviousVersionsBySalesLineHeaderId: ' + JSON.serialize(PreviousVersionsBySalesLineHeaderId));

            // Query previous quote NTAs
            List<ZVP_Job_NTA_Selection__c> previousNTAs = [ SELECT id, Name, ZVP_JOBNTA__c, ZVP_Distribution_Version__c, ZVP_Double_Insert__c,
                                                            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c,
                                                            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c,
                                                            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                                                            ZVP_JOBNTA__r.ZVP_Job__r.Name,
                                                            ZVP_JOBNTA__r.ZVP_NTA__c
                                                            FROM ZVP_Job_NTA_Selection__c
                                                            WHERE ZVP_Distribution_Version__c in :previousVersionsIds
                                                            AND ZVP_Is_Deleted__c = false
                                                            AND ZVP_Pending_Delete__c = FALSE
                                                            ORDER BY ZVP_Distribution_Version__c, ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c, ZVP_JOBNTA__r.ZVP_Job__r.Name, ZVP_JOBNTA__r.Name];
        //    System.debug('previousNTAs: ' + JSON.serialize(previousNTAs));

            currVers = null;
            PreviousNTAsByVersionId = new Map<Id, List<ZVP_Job_NTA_Selection__c>>();
            for(ZVP_Job_NTA_Selection__c nta : previousNTAs){
                if(currVers == nta.ZVP_Distribution_Version__c){
                    PreviousNTAsByVersionId.get(nta.ZVP_Distribution_Version__c).add(nta);
                }else{
                    PreviousNTAsByVersionId.put(nta.ZVP_Distribution_Version__c, new List<ZVP_Job_NTA_Selection__c>{nta});
                    currVers = nta.ZVP_Distribution_Version__c;
                }
            }
        //    System.debug('PreviousNTAsByVersionId: ' + JSON.serialize(PreviousNTAsByVersionId));
        }
    }
        
    public QuoteLineWrapper GetQuoteLineWrapperById(Id qlId, List<QuoteLineWrapper> wrappers){
        System.debug('Wrappers:' + wrappers);
        for (QuoteLineWrapper qlw : wrappers){
            if(qlw.QuoteLineId == qlId){
                return qlw;
            }
            for (QuoteLineWrapper secondLine : qlw.ChildLines){
                if(secondLine.QuoteLineId == qlId){
                    return secondLine;
                }
                for (QuoteLineWrapper thirdLine : secondLine.ChildLines){
                    if(thirdLine.QuoteLineId == qlId){
                        return thirdLine;
                    }
                }
            }
        }
        
        return null;
    }

    public List<QuoteLineWrapper> CreateQuoteLineWrappersAsBundlesFromQuoteLines(List<SBQQ__QuoteLine__c> quoteLines){
        List<QuoteLineWrapper> result = new List<QuoteLineWrapper>();
        List<SBQQ__QuoteLine__c> secondLevelLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> thirdLevelLines = new List<SBQQ__QuoteLine__c>();
        
        //create heirarchy
        if (quoteLines != null){
            for (SBQQ__QuoteLine__c ql : quoteLines){
                if(String.isEmpty(ql.SBQQ__RequiredBy__c)){
                    result.add(new QuoteLineWrapper(ql, VersionsBySalesLineHeaderId.get(ql.ZVP_Sales_Line_Header__c), NTAsByVersionId, 1, ShowLineItemDetails));
                }else if(String.isEmpty(ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c)){
                    secondLevelLines.add(ql);
                }else{
                    thirdLevelLines.add(ql);
                }
            }

            System.debug('Top Lines:' + result );
            System.debug('secondLevelLines:' + secondLevelLines );
            System.debug('thirdLevelLines:' + thirdLevelLines );

            for (SBQQ__QuoteLine__c secondLevelLine : secondLevelLines){
                QuoteLineWrapper secondLevelWrapper = new QuoteLineWrapper(secondLevelLine, VersionsBySalesLineHeaderId.get(secondLevelLine.ZVP_Sales_Line_Header__c), NTAsByVersionId, 2, ShowLineItemDetails);
                for (SBQQ__QuoteLine__c thirdLevelLine : thirdLevelLines){
                    if(thirdLevelLine.SBQQ__RequiredBy__c == secondLevelWrapper.QuoteLineId){
                        secondLevelWrapper.ChildLines.add(new QuoteLineWrapper(thirdLevelLine, VersionsBySalesLineHeaderId.get(thirdLevelLine.ZVP_Sales_Line_Header__c), NTAsByVersionId, 3, ShowLineItemDetails));
                    }
                }
                System.debug('Second Level Line:' + secondLevelLine );
                QuoteLineWrapper parent = GetQuoteLineWrapperById(secondLevelLine.SBQQ__RequiredBy__c, result);   
                System.debug('parent:' + parent); 
                if ( parent <> null )   {   // Parent Not found because it could come from 2 Diffirent Quotes
                    parent.ChildLines.add(secondLevelWrapper);  
                } 
                    
            }
        }

        BubbleSortPrintProductsInBundle(result);
        for(QuoteLineWrapper qlw : result){
            BubbleSortPrintProductsInBundle(qlw.ChildLines);
        }

        return result;
    }

    private void BubbleSortPrintProductsInBundle(List<QuoteLineWrapper> result) {
        for (QuoteLineWrapper qlw1 : result) {
            Integer n = qlw1.ChildLines.size();
            for (Integer i = 0; i < n - 1; i++) {
                for (Integer j = 0; j < n - i - 1; j++) {
                    if (!qlw1.ChildLines[j].IsPrint || (qlw1.ChildLines[j].ProductName > qlw1.ChildLines[j+1].ProductName) ) {
                        BubbleSwap(qlw1, j);
                    }
                }
            }
        }
    }

    private void BubbleSwap(QuoteLineWrapper qlw1, Integer j) {
        // swap arr[j+1] and arr[i]
        QuoteLineWrapper temp = qlw1.ChildLines[j];
        qlw1.ChildLines[j] = qlw1.ChildLines[j + 1];
        qlw1.ChildLines[j + 1] = temp;
    }




    public void UpdateWrappersForAmendment(List<QuoteLineWrapper> currentQuoteLineWrappers, List<QuoteLineWrapper> previousQuoteLineWrappers){
        If (IsAmendment){   
            for (QuoteLineWrapper cqlw : currentQuoteLineWrappers){
                if(cqlw.PreviousQuoteLineId == null){
                    cqlw.PreviousQuoteLineWrapper = new QuoteLineWrapper();
                }else{
                    cqlw.PreviousQuoteLineWrapper = GetQuoteLineWrapperById(cqlw.PreviousQuoteLineId, previousQuoteLineWrappers);
                }
                
                for(QuoteLineWrapper secondLine : cqlw.ChildLines){
                    if(secondLine.PreviousQuoteLineId == null){
                        secondLine.PreviousQuoteLineWrapper = new QuoteLineWrapper();
                    }else{
                        secondLine.PreviousQuoteLineWrapper = GetQuoteLineWrapperById(secondLine.PreviousQuoteLineId, previousQuoteLineWrappers);
                    }
                    
                    for(QuoteLineWrapper thirdLine : secondLine.ChildLines){                       
                        if(thirdLine.PreviousQuoteLineId == null){
                            thirdLine.PreviousQuoteLineWrapper = new QuoteLineWrapper();
                        }else{
                            thirdLine.PreviousQuoteLineWrapper = GetQuoteLineWrapperById(thirdLine.PreviousQuoteLineId, previousQuoteLineWrappers);
                        }
                    } 
                } 
            }
        }
    }




    public void SetVisiblePrice(List<QuoteLineWrapper> quoteLineWs){
        for (QuoteLineWrapper qlw : quoteLineWs){
            
            for(QuoteLineWrapper secondLine : qlw.ChildLines){
                qlw.VisiblePrice += secondLine.TotalPrice;
                qlw.VisibleTotalWithTaxPrice += secondLine.VisibleTotalWithTaxPrice;
                
                for(QuoteLineWrapper thirdLine : secondLine.ChildLines){                       
                    qlw.VisiblePrice += thirdLine.TotalPrice;
                    qlw.VisibleTotalWithTaxPrice += thirdLine.VisibleTotalWithTaxPrice;
                } 
            } 
        }
    }

    public void RollUpSubtotalAndTaxForParentLines(List<QuoteLineWrapper> quoteLineWs){
        for (QuoteLineWrapper qlw : quoteLineWs){

            for(QuoteLineWrapper secondLine : qlw.ChildLines){
                qlw.VisibleSubtotal += secondLine.SubTotal;
                qlw.VisibleEstimatedTax += secondLine.EstimatedTax;

                for(QuoteLineWrapper thirdLine : secondLine.ChildLines){
                    qlw.VisibleSubtotal += thirdLine.SubTotal;
                    qlw.VisibleEstimatedTax += thirdLine.EstimatedTax;
                }
            }
        }
    }



    public class QuoteLineWrapper{
        public Id QuoteLineId;
        public String ProductName {get; set;}
        public String DiscountPromo {get;set;}
        public Integer HierarchyLevel {get;set;}
        public Decimal Quantity;
        public Decimal VisibleQuantity {
            get{
                return (QuantityMultiplier == null) ? Quantity : Quantity * QuantityMultiplier;
            }
        }
        public Decimal QuantityMultiplier {get; set;}
        public Decimal EstimatedTax {get; set;}
        public Date StartDate {get; set;}
        public Decimal SubTotal {get; set;}
        public Decimal TotalPrice {get; set;}
        public Decimal TotalWithTaxPrice {get; set;}
        public Decimal UnitPrice {get; set;}
        public Decimal VisiblePrice {get; set;}
        public Decimal VisibleSubtotal {get; set;}
        public Decimal VisibleEstimatedTax {get; set;}
        public Decimal VisibleTotalWithTaxPrice {get; set;}
        public List<QuoteLineWrapper> ChildLines {get; set;}
        public List<VersionWrapper> Versions {get;set;}
        public Boolean IsPrint {get;set;}
        public Boolean IsSurcharge {get;set;}
        public Boolean IsTradeBarter {get;set;}
        public String DistributionType;
        public Boolean SelectiveTargetting {get;set;}
        public Boolean ShowExpandedDistribution {get;set;}
        public Boolean ShowAsDistribution {
            get{
                //return IsPrint && String.isNotEmpty(DistributionType);
                return IsPrint && (Versions.size() > 0);
            } 
        }
        public Boolean ShowChildLines {get; set;}
        public Boolean ShowLineItemDetails {get; set;}
        public Boolean ShowUnitPrice {
            get{
                // if detailed and 1st level and has child lines, hide $$
                if(ShowLineItemDetails && HierarchyLevel == 1 && !ChildLines.isEmpty()){
                    return false;
                }

                // if 2nd level and has child lines, hide $$
                if(HierarchyLevel == 2 && !ChildLines.isEmpty()){
                    return false;
                }

                if(!ShowLineItemDetails){
                    // if summary and 1st level, show $$
                    if(HierarchyLevel == 1){
                        return true;
                    }
					
                    // if summary and surcharge, show $$ (do before lower hierarchy checks)
                    if(IsSurcharge){
						return true;
                    }

                    // if summary and trade and barter, show $$ (do before lower hierarchy checks)
                    if(IsTradeBarter){
						return true;
                    }
                                        
                    // if summary, 2nd and 3rd level lines should not show $$
                    if (HierarchyLevel == 2 || HierarchyLevel == 3) {
                        return false;
                    }
                }

                // return true;
                return ShowLineItemDetails;
            }
        }

        public Boolean ShowEstimatedTax {get {return ShowUnitPrice;}}
        public Boolean ShowSubTotal {get {return ShowUnitPrice;}}
        public Boolean ShowMoney {
            get{
                // only show total for 1st level lines
                return HierarchyLevel == 1;
            }
        }
        public Boolean ShowQuantity {
            get {
                if (HierarchyLevel == 1) {
                    // if first level and is print and has child lines -> hide quantity
                    if (IsPrint && !ChildLines.isEmpty()) {
                        return false;
                    }
                } else if (HierarchyLevel == 2) {
                    // if second level and is print and has child lines -> hide quantity
                    if (IsPrint && !ChildLines.isEmpty()) {
                        return false;
                    }
                }

                return true;
            }
        }


        // Amendment Only - references to previous line and logic for changes
        public Id PreviousQuoteLineId;
        public QuoteLineWrapper PreviousQuoteLineWrapper;  
        public Boolean IsNewQuoteLine {
            get{
                return PreviousQuoteLineId == null;
            }
        }
        public Boolean VisibleQuantityChanged {
            get{
                if (PreviousQuoteLineWrapper == null){
                    return false;
                }else{
                    return VisibleQuantity != PreviousQuoteLineWrapper.VisibleQuantity;
                }
            }
        }        
        public Boolean UnitPriceChanged {
            get{
                if (PreviousQuoteLineWrapper == null){
                    return false;
                }else{
                    return UnitPrice != PreviousQuoteLineWrapper.UnitPrice;
                }
            }
        }
        public Boolean VisibleSubTotalChanged {
            get{
                if (PreviousQuoteLineWrapper == null){
                    return false;
                }
                return VisibleSubTotal != PreviousQuoteLineWrapper.VisibleSubTotal;
            }
        }
        public Boolean VisibleEstimatedTaxChanged {
            get{
                if (PreviousQuoteLineWrapper == null){
                    return false;
                }
                return VisibleEstimatedTax != PreviousQuoteLineWrapper.VisibleEstimatedTax;
            }
        }
        public Boolean VisiblePriceChanged {
            get{
                if (PreviousQuoteLineWrapper == null){
                    return false;
                }else{ 
                    return VisiblePrice != PreviousQuoteLineWrapper.VisiblePrice;
                }
            }
        }
        public Boolean VisibleTotalWithTaxPriceChanged {
            get{
                if (PreviousQuoteLineWrapper == null){
                    return false;
                }else{
                    return VisibleTotalWithTaxPrice != PreviousQuoteLineWrapper.VisibleTotalWithTaxPrice;
                }
            }
        }
        public Boolean ShowDiscountPromo{
            get{
                return DiscountPromo != 'Standard';
            }
        }
        /*public Boolean DisplayNameChanged {
            get{
                if (PreviousQuoteLineWrapper == null){
                    return false;
                }else{
                    if(ShowAsDistribution){
                        return NTAsDisplay != PreviousQuoteLineWrapper.NTAsDisplay;
                    }else{
                        return ProductName != PreviousQuoteLineWrapper.ProductName;
                    }
                }
            }
        }*/
                
        // Constructors - Quote Line Wrapper   
        public QuoteLineWrapper(){
            StartDate = null;
            Quantity = null;
            UnitPrice = null;
            TotalPrice = null;
            VisiblePrice = null;
        }   
        
        public QuoteLineWrapper(SBQQ__QuoteLine__c ql, List<ZVP_Distribution_Version__c> versList, Map<Id, List<ZVP_Job_NTA_Selection__c>> ntasMap, Integer level, boolean detailed){
            HierarchyLevel = level;
            StartDate = ql.SBQQ__EffectiveStartDate__c;
            
            //Product Name
            Integer monthsService = 0;
            if(ql.SBQQ__EndDate__c <> null) monthsService = ql.SBQQ__StartDate__c.monthsBetween(ql.SBQQ__EndDate__c.AddDays(1));
            system.debug('monthsService: ' + monthsService);

            ProductName = ql.SBQQ__ProductName__c;
            if(ql.SBQQ__ProductCode__c == 'Misc_Charge' || ql.SBQQ__ProductCode__c == 'CL-MISC'){
                ProductName += ': ' + ql.ZVP_Misc_Charge_Type__c;
                if(!String.isEmpty(ql.ZVP_Misc_Charge_Other_Type__c)){
                    ProductName += '(' + ql.ZVP_Misc_Charge_Other_Type__c + ')';
                }
            } else if(ql.SBQQ__ProductCode__c == 'CL-CCODEAL'){
               // ProductName += ' $' + Integer.valueOf(ql.ZVP_CCO_Deal_Price__c) + ' For $' + Integer.valueOf(ql.ZVP_CCO_Deal_Value__c);
               Decimal cashValue = ql.SBQQ__Quantity__c * ql.ZVP_CCO_Deal_Price__c;

                ProductName += ' $' 
                    + ql.ZVP_CCO_Deal_Price__c.setScale(2) 
                    + ' For $' 
                    + ql.ZVP_CCO_Deal_Value__c.setScale(2)
                    + ' - Cash Value of $'
                    + cashValue.setScale(2);
            }
            if(ql.ZVP_Bundle_Deal_Name__c <> null) ProductName += ' - ' + ql.ZVP_Bundle_Deal_Name__c;
            if(ql.ZVP_Multclient__c ) ProductName += ' (Multi-Client Deal)';
            //show monthly cost for digital
            if(monthsService>1 && 
                !ql.SBQQ__ProductCode__c.startsWith('Wrapper') && 
                ql.SBQQ__Product__r.ZVP_Product_Type__c=='DigitalProducts[6]' &&
                ql.SBQQ__BillingFrequency__c=='Monthly') ProductName += ' (' + monthsService + ' months at $' + ql.blng__BillableUnitPrice__c + '/ month)';
            if(monthsService>1 && 
                !ql.SBQQ__ProductCode__c.startsWith('Wrapper') && 
                ql.SBQQ__Product__r.ZVP_Product_Type__c=='DigitalProducts[6]' &&
                ql.SBQQ__BillingFrequency__c=='Annual') ProductName += ' (' + monthsService + ' months)';
            
            
            ProductName = ProductName.escapeXml();

            DiscountPromo = ql.ZVP_Discount_Promotion__c;
            Quantity = (Decimal) ql.SBQQ__Quantity__c;
            if(ql.SBQQ__ProductCode__c.startsWith('Wrapper_SOLO')){
                Quantity = (Integer) ql.ZVP_Aggregated_Quantity__c;  // Use Solo Card + Bulk Qty
            }
            //remove qty for digital wrappers
            if(ql.SBQQ__ProductCode__c.startsWith('Wrapper') && ql.SBQQ__Product__r.ZVP_Product_Type__c=='DigitalProducts[6]') Quantity = null;
            system.debug('Quantity: ' + Quantity);
            ShowLineItemDetails = detailed;
            /*
            UnitPrice = ql.SBQQ__NetPrice__c;
            EstimatedTax = ql.ZVP_Estimated_Tax__c;
            SubTotal = Quantity * UnitPrice;
            TotalPrice = SubTotal;
            */

            
            
            UnitPrice = ( ql.SBQQ__ListPrice__c == null) ? 0 : ql.SBQQ__ListPrice__c;
            //TotalPrice = ( ql.SBQQ__NetPrice__c == null) ? 0 : ql.SBQQ__NetPrice__c  * Quantity;
            //TotalPrice = TotalPrice.setscale(2);
            
            

            if(ql.ZVP_Discount_Promotion__c == 'CCO'){
                EstimatedTax = 0;
                TotalPrice = 0;
                VisiblePrice = 0;
                SubTotal = 0;   
                TotalWithTaxPrice = 0;
                VisibleSubtotal = 0;
                VisibleEstimatedTax = 0;
                VisibleTotalWithTaxPrice = 0;
                
            } else{
                EstimatedTax = ql.ZVP_Estimated_Tax__c;
                TotalPrice = ( ql.SBQQ__NetPrice__c == null) ? 0 : ql.SBQQ__NetTotal__c;
                VisiblePrice = TotalPrice;
                SubTotal = TotalPrice;   
                TotalWithTaxPrice = TotalPrice + EstimatedTax;
                VisibleSubtotal = SubTotal;
                VisibleEstimatedTax = EstimatedTax;
                VisibleTotalWithTaxPrice = TotalWithTaxPrice;
            }
            
                    
            
            QuoteLineId = ql.Id;
            ChildLines = new List<QuoteLineWrapper>();
            SelectiveTargetting = ql.ZVP_Selective_Targeting__c;
            ShowChildLines = true;
            //ShowUnitPrice = true;
            //ShowMoney = true;
            IsPrint = ql.SBQQ__ProductFamily__c.contains('Print');
            IsSurcharge = ql.SBQQ__ProductCode__c == 'Surcharge';
            IsTradeBarter = ql.SBQQ__ProductCode__c == 'TradeBarter';
            QuantityMultiplier = ql.ZVP_Quantity_Increments__c;
            //ShowQuantity = true;
            DistributionType = ql.ZVP_Distribution_Type__c; 
            ShowExpandedDistribution = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_NTA_Presentation_Type__c == 'Show Full NTA Name';
            if(ql.SBQQ__UpgradedSubscription__c != null){
                PreviousQuoteLineId = ql.SBQQ__UpgradedSubscription__r.SBQQ__QuoteLine__c;
            }else if(ql.SBQQ__UpgradedAsset__c != null){
                PreviousQuoteLineId = ql.SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__c;
            }else{
                PreviousQuoteLineId = null;
            }

            Versions = new List<VersionWrapper>();
            if(versList != null){
                //System.debug('versList was not null: ' + JSON.serialize(versList));
                for(ZVP_Distribution_Version__c vers : versList){
                    Versions.add(new VersionWrapper(vers, ntasMap.get(vers.Id), ShowExpandedDistribution));

                }

            }
        }
    }

    public class VersionWrapper{
        public List<JobWrapper> Jobs {get;set;}
        public String VersionDisplayName {get;set;}

        public VersionWrapper(ZVP_Distribution_Version__c vers, List<ZVP_Job_NTA_Selection__c> ntas, boolean ShowExpandedDistribution){
            if ( vers.ZVP_Pending_Short_Name__c <> Null)
                VersionDisplayName = vers.ZVP_Pending_Short_Name__c.escapeHtml4();
            Jobs = new List<JobWrapper>();
            List<List<ZVP_Job_NTA_Selection__c>> tempJobs = new List<List<ZVP_Job_NTA_Selection__c>>();
            string currJobName = '';
            if(ntas != null){
                //System.debug('ntas was not null: ' + JSON.serialize(ntas));
                for (ZVP_Job_NTA_Selection__c jobNta : ntas){
                    if(currJobName != jobNta.ZVP_JOBNTA__r.ZVP_Job__r.Name){
                        tempJobs.add(new List<ZVP_Job_NTA_Selection__c>());
                        currJobName = jobNta.ZVP_JOBNTA__r.ZVP_Job__r.Name;
                    }
                    tempJobs[tempJobs.size() - 1].add(jobNta);
                }
                //System.debug('List of list of ntas: ' + tempJobs);
                for (List<ZVP_Job_NTA_Selection__c> job : tempJobs){
                    Jobs.add(new JobWrapper(job, ShowExpandedDistribution));
                }
            }
        }
    }

    public class JobWrapper{
        public string Market {get; set;}
        public string JobName {get; set;}
        public Date MailDate {get; set;}
        public Date InHomeDt1 {get; set;}  
        public Boolean ShowExpandedDistribution {get;set;}

        public String InHomeDt1Display {
            get{
                if(InHomeDt1 != null) {
                    return InHomeDt1.format();
                   // return ((Datetime)InHomeDt1).format('MM/dd/yyyy');
                }else{
                    return '';
                }
                    
            }   
        }
        public List<ZVP_Job_NTA_Selection__c> SelectedNTAs;
        
        public string NTAsDisplay {
            get {
                List<string> ntas = new List<string>();

                if (ShowExpandedDistribution) {
                    for (ZVP_Job_NTA_Selection__c nta : SelectedNTAs) {
                        String ntaDesc  = nta.ZVP_JobNTA__r.ZVP_NTA_Desc__c != null
                            ? nta.ZVP_JobNTA__r.ZVP_NTA_Desc__c.replace('&', '&amp;')
                            : '';
                        string ntaName = nta.ZVP_Double_Insert__c
                            ? nta.ZVP_JOBNTA__r.ZVP_NTA__c + ' - ' + ntaDesc + '(x2)'
                            : nta.ZVP_JOBNTA__r.ZVP_NTA__c + ' - ' + ntaDesc;
                        ntas.add(ntaName);
                    }
                    return String.join(ntas, ', ');

                } else {
                    for (ZVP_Job_NTA_Selection__c nta : SelectedNTAs) {
                        string ntaName = nta.ZVP_Double_Insert__c
                            ? nta.ZVP_JOBNTA__r.ZVP_NTA__c + '(x2)'
                            : nta.ZVP_JOBNTA__r.ZVP_NTA__c;
                        ntas.add(ntaName);
                    }
                    return String.join(ntas, ', ');
                }
            }
        }
        
        // Constructor - Job Wrapper
        public JobWrapper(List<ZVP_Job_NTA_Selection__c> job, boolean ShowExpandedDistribution){
            SelectedNTAs = new List<ZVP_Job_NTA_Selection__c>();
            for (ZVP_Job_NTA_Selection__c nta : job){
                Market = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c.escapeXml();
                InHomeDt1 = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c;
                JobName = nta.ZVP_JOBNTA__r.ZVP_Job__r.Name;
                MailDate = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c;
                this.ShowExpandedDistribution = ShowExpandedDistribution;
                SelectedNTAs.add(nta);
            }
        }
    } 
    
   public class InvalidArgumentException extends Exception{}
}