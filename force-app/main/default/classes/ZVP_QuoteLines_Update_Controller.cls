public with sharing class ZVP_QuoteLines_Update_Controller {
    public Id QuoteId ;
    public boolean hasBeenClickedAlready{ get; set; } 
    public SBQQ__Quote__c  qt{ get; set; }
    public List<wrapQuoteLine> wrapQLList {get; set;}
    public  ZVP_QuoteLines_Update_Controller (){
        hasBeenClickedAlready = false;
        QuoteId = ApexPages.currentPage().getParameters().get('Id');
        qt = [select Id, Name,  SBQQ__Account__r.Name, SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
                SBQQ__Account__r.ZVP_External_ID__c, SBQQ__StartDate__c, SBQQ__Type__c, SBQQ__Status__c
            from SBQQ__Quote__c where id = :QuoteId];

        find_quoteLines(QuoteId);

    }
    public void find_quoteLines(Id qid){

        if(wrapQLList == null) {
            wrapQLList = new List<wrapQuoteLine>();
            for(SBQQ__QuoteLine__c ql: [select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c,
                SBQQ__ProductCode__c,  SBQQ__ProductName__c, SBQQ__StartDate__c, SBQQ__ListPrice__c, SBQQ__Quantity__c, ZVP_Sales_Line_Header__c, 
                SBQQ__RequiredBy__r.SBQQ__Number__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c
                from SBQQ__QuoteLine__c
                where SBQQ__Quote__c = :qid
                and ( ZVP_Line_Needs_Sales_Line_Header__c = true or SBQQ__Product__r.ZVP_is_Desoto_Scenario_Req__c = true  or SBQQ__ProductCode__c like 'SOLO_Postcard_%' )
                and SBQQ__Quote__r.SBQQ__Type__c = 'Amendment'
                and SBQQ__Quote__r.SBQQ__Status__c = 'Draft'
                and ZVP_Quote_Line_Type__c <> 'New'
                and SBQQ__StartDate__c >= today
                and SBQQ__Quantity__c > 0
                and SBQQ__ProductFamily__c in ('Valpak Print', 'Clipper Print', 'Solo') ]) {
            wrapQLList.add(new wrapQuoteLine(ql));
            }
            system.debug('wrapQLList:' + wrapQLList);
    } 
    }

    public PageReference processDecommission() {

        Set<Id> qlids = new Set<Id>();
        for ( wrapQuoteLine wql: wrapQLList){
            if (wql.selected){
                System.debug('Decommissiom:' + wql.qtl);
                qlids.add(wql.qtl.id);
                if ( wql.qtl.SBQQ__RequiredBy__c != null)   // Add Parent If any
                    qlids.add(wql.qtl.SBQQ__RequiredBy__c);
            }
        }

        system.debug('Decommission qlids: ' + qlids);
        if ( qlids.size() == 0 ) return redirectToQLE(QuoteId);
        List<SBQQ__QuoteLine__c> lstql = new List<SBQQ__QuoteLine__c>();
        lstql = [Select Id, Name,SBQQ__Number__c, SBQQ__Quantity__c, ZVP_Decommission_Button_Used__c
                    from SBQQ__QuoteLine__c 
                    where SBQQ__Quote__c = :QuoteId
                    and ( id in :qlids
                    or SBQQ__RequiredBy__c in :qlids
                    or SBQQ__RequiredBy__r.SBQQ__RequiredBy__c in :qlids )];
        for(SBQQ__QuoteLine__c ql: lstql){
            ql.SBQQ__Quantity__c = 0;
            ql.ZVP_Decommission_Button_Used__c = true;
        }
        update lstql;
        system.debug('Decomm lstql:' + lstql);

        return redirectToQLE(QuoteId);
    }
    public PageReference processReplace() {
        Set<Id> qlids = new Set<Id>();
        Set<Id> slhIds = new Set<Id>();
        List<SBQQ__QuoteLine__c> ClonedFirstLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedSecondLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedThirdLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> DecommLines = new List<SBQQ__QuoteLine__c>();

        

        // Start Repalce Process
        hasBeenClickedAlready = true;
        
        for ( wrapQuoteLine wql: wrapQLList){
            if (wql.selected){
                System.debug('Replace:' + wql.qtl);
                qlids.add(wql.qtl.id);
                if ( wql.qtl.SBQQ__RequiredBy__c != null)   // Add Parent If any
                    qlids.add(wql.qtl.SBQQ__RequiredBy__c);
            }
        }
        if ( qlids.size() == 0 ) return redirectToQLE(QuoteId);
        // Collect the QLs and Process
        List<SBQQ__QuoteLine__c> quotelines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> sourcelines = new List<SBQQ__QuoteLine__c>();

        quotelines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c', 
                                    ' ,SBQQ__Quote__r.SBQQ__MasterContract__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c ' + 
                                    ' , SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name ',
                            'WHERE SBQQ__Quote__c = \'' + QuoteId + '\''  +
                            ' ORDER BY SBQQ__Number__c');

        
        for (SBQQ__QuoteLine__c ql: quotelines ) {
            // Part of Seleceted Bundle QL
            if ( ! (qlids.contains(ql.id ) || 
                qlids.contains(ql.SBQQ__RequiredBy__c ) ||
                qlids.contains(ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c ) ) )
                continue;       // Skip Not Part of the Selected List
                sourcelines.add(ql);
                if ( ql.ZVP_Staff_Sales_Header__c <> null)
                    slhIds.add(ql.ZVP_Staff_Sales_Header__c);
        }
        if ( sourcelines.size() == 0)   return redirectToQLE(QuoteId);
        // Now Create New Bundles and Decommission Source Bundles
        List<List<Sobject>> newResults = create_newBundles( sourcelines, true);
        ClonedFirstLines = (List<SBQQ__QuoteLine__c>) newResults[0];
        ClonedSecondLines = (List<SBQQ__QuoteLine__c>) newResults[1];
        ClonedThirdLines = (List<SBQQ__QuoteLine__c>) newResults[2];
        DecommLines = (List<SBQQ__QuoteLine__c>) newResults[3];

        // now Insert New Lines and Update Decommission Lines
        Savepoint sp = Database.setSavepoint();

        try {
            // Disable CPQ triggers to prevent calculator service failures
            SBQQ.TriggerControl.disable();

            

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

            // Run QT Calc Now to Show Updated Lines w/ Price Edits
            SBQQ__Quote__c quote = [ select id, Name, ZVP_Run_Calculator_Now__c
                                    from SBQQ__Quote__c where id = :QuoteId];
            quote.ZVP_Run_Calculator_Now__c = !quote.ZVP_Run_Calculator_Now__c;
            update quote;

        } catch (exception e) {
            Database.rollback(sp);
            SBQQ.TriggerControl.enable();
            System.debug('Decommissioned - An exception occurred: ' + e.getMessage());
            throw e;
        } finally {

        }

        return redirectToQLE(QuoteId);
    }

    public static  List<List<Sobject>> create_newBundles( List<SBQQ__QuoteLine__c> sourcelines,Boolean Decommission_SourceLines){
        Map<Id,String> CloneIdMap = new Map<Id,String>();
        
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

        List<SBQQ__QuoteLine__c> ClonedFirstLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedSecondLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> ClonedThirdLines = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> DecommLines = new List<SBQQ__QuoteLine__c>();

        Long currentTimeMillis = System.currentTimeMillis();
        Id QtId = sourcelines[0]?.SBQQ__Quote__c;
        Decimal NextLineNumber = [Select  SBQQ__Number__c from SBQQ__QuoteLine__c  where SBQQ__Quote__c =  :QtId  order by SBQQ__Number__c desc Limit 1 ]?.SBQQ__Number__c;
        NextLineNumber++;       // Start Next After Last QL Number
        for ( SBQQ__QuoteLine__c ql: sourcelines){
            SBQQ__QuoteLine__c qlnew = new SBQQ__QuoteLine__c(SBQQ__Quote__c = ql.SBQQ__Quote__c);
            qlnew = (SBQQ__QuoteLine__c) CPQ_Utils.clone(ql, qlnew, 
                                            CPQ_Utils.getAllFieldsExceptBlacklist('SBQQ__QuoteLine__c', blackListFields, true));

            qlnew.SBQQ__UpgradedQuantity__c = null;
            qlnew.SBQQ__UpgradedSubscription__c = null;
            qlnew.SBQQ__UpgradedAsset__c = null;
            qlnew.SBQQ__PriorQuantity__c = null;
            qlnew.SBQQ__RequiredBy__r = null;
            qlnew.SBQQ__EndDate__c = null;  // So that New Changes will Decide End Date

            String cloneId1 = ql.SBQQ__Quote__c + '-' + currentTimeMillis + '-' + NextLineNumber;
            qlnew.ZVP_ParentCloneId__c = cloneId1;
            CloneIdMap.put(ql.id, cloneId1);        // Keep Clone Id Map
            system.debug('Line Clone Id: ' + NextLineNumber + ':' + cloneId1);
            qlnew.SBQQ__Number__c = NextLineNumber;
            qlnew.ZVP_Sales_Line_Header__c = ql.ZVP_Sales_Line_Header__c;
            qlnew.SBQQ__Source__c = ql.id;      // Keep Source Id Link
            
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
            ql.ZVP_Print_Dist_Qty__c = 0;
            ql.ZVP_StartDateFromDistribution__c = null;
            ql.ZVP_EndDateFromDistribution__c = null;
            DecommLines.add(ql);
        }   // Source Lines

        return new List<List<Sobject>>{ClonedFirstLines, ClonedSecondLines, ClonedThirdLines, DecommLines};

    }

    private PageReference redirectToQLE(Id quoteId) {
        String url = '/apex/sbqq__sb?scontrolCaching=1&id={0}#quote/le?qId={0}';
        url = String.format(url, new List<String>{ quoteId });
        System.debug(LoggingLevel.WARN, 'redirect url: ' + url);

        PageReference pg = new PageReference(url);
        pg.setRedirect(true);
        return pg;
    }

    public PageReference back(){

        return redirectToQLE(QuoteId);
    }

    public PageReference captureButtonClick() {
        hasBeenClickedAlready = true;
        return null;
     }
    
    public class wrapQuoteLine {
        public SBQQ__QuoteLine__c qtl {get; set;}
        public Boolean selected {get; set;}
 
        public wrapQuoteLine(SBQQ__QuoteLine__c Qline) {
            qtl = Qline;
            selected = false;
        }
    }

}