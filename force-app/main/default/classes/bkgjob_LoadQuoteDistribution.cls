public class bkgjob_LoadQuoteDistribution implements Database.Batchable<SObject>, Database.StateFul {
    Map<String,Map<String,List<String>>> mapLineVerJobNTAs = new Map<String,Map<String,List<String>>>();
    Map<String,Map<String,List<ZVP_JobNTA__c>>> mapBundleVerJobNTAs = new Map<String,Map<String,List<ZVP_JobNTA__c>>>();
    Id QuoteId ;
    Boolean removeDistBeforeLoad;
    Set<String> prodCodes;
    Integer bundleNum = 0;
    // Constructor to initialize the list
    public bkgjob_LoadQuoteDistribution(Id QtId, Set<String> prodCodes,
                                    Boolean removeDistBeforeLoad,
                                    Map<String,Map<String,List<String>>> mapLineVerJobNTAs) {
        this.mapLineVerJobNTAs = mapLineVerJobNTAs;
        this.QuoteId = QtId;
        this.removeDistBeforeLoad = removeDistBeforeLoad;
        this.prodCodes = prodCodes;
    }

    // Start method
    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator([SELECT Id, Name,SBQQ__OptionalSKU__c,  SBQQ__OptionalSKU__r.ProductCode , 
                SBQQ__ConfiguredSKU__r.ProductCode, SBQQ__OptionalSKU__r.ZVP_Product_Group2__c
                FROM SBQQ__ProductOption__c 
                WHERE SBQQ__OptionalSKU__r.ProductCode in :prodCodes
                order by SBQQ__OptionalSKU__r.ZVP_Save_Wrap_Page_Nums__c ]); 
    }

    // Execute method
    public void execute(Database.BatchableContext BC, List<SBQQ__ProductOption__c> lstProdOpt) {
        Datetime StartTime = system.now();

        SBQQ__Quote__c qt = [Select Id, Name, SBQQ__Account__c from SBQQ__Quote__c where id =:QuoteId   Limit 1];
        /*
        Integer bundleNum = (Integer) [select  SBQQ__Number__c  from SBQQ__QuoteLine__c where SBQQ__Quote__c = :QuoteId 
                                    and ZVP_Line_Needs_Sales_Line_Header__c = true 
                                    order by SBQQ__Number__c desc 
                                    limit 1]?.SBQQ__Number__c;
        if ( bundleNum == null) bundleNum = 0;
        */
        bundleNum++;
        Id OptId = lstProdOpt[0].Id;
        SimpleQuoteController.createQuoteandBundleNow(qt.SBQQ__Account__c, qt.SBQQ__Account__c, lstProdOpt[0].SBQQ__OptionalSKU__r.ZVP_Product_Group2__c, optId, qt.Id, 1, false, 0, 0,  bundleNum);
        //Util.wait(15000);       // Wait 15 Seconds to find the Record
        SBQQ__QuoteLine__c  bundleLine = [select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c, 
                                        SBQQ__StartDate__c,SBQQ__ProductFamily__c,  ZVP_Sales_Line_Header__c , 
                                        SBQQ__ListPrice__c, SBQQ__Quantity__c  
                                    from SBQQ__QuoteLine__c  
                                    where SBQQ__Quote__c = :QuoteId 
                                    and ZVP_Line_Needs_Sales_Line_Header__c = true 
                                    order by Name desc 
                                    limit 1];
// Find the NTAs Data for this Product/Bundle

        Map<String,List<String>> VerNTAs = mapLineVerJobNTAs.get(lstProdOpt[0].SBQQ__OptionalSKU__r.ProductCode);
        if ( VerNTAs == null) return;     // No Dist for this Bundle/Product 
        Set<Id> jnIds = new Set<Id>();
        for (String ver : VerNTAs.keySet()){
            for(String ntastr : VerNTAs.get(ver)){
                jnIds.add( (Id) ntastr.split(',')[0]);
            }
            
        }   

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
// Prepare the NTA by Version for this Bundle
        Map<String,List<ZVP_JobNTA__c>> mapVerJobNTAs = new Map<String,List<ZVP_JobNTA__c>>();

        for (String ver : VerNTAs.keySet()){
            List<ZVP_JobNTA__c> lstJn = new List<ZVP_JobNTA__c>();
            for(String ntastr : VerNTAs.get(ver)){
                 lstJn.Add((ZVP_JobNTA__c) mapJobNTA.get(ntastr.split(',')[0]));
            }
            
            mapVerJobNTAs.put(ver, lstJn );
        } 

       // bkjobLoadDistFromFile.loadDistributionNow(QuoteId, bundleLine, mapVerJobNTAs , removeDistBeforeLoad );
        mapBundleVerJobNTAs.put(bundleLine.SBQQ__Number__c.format(), mapVerJobNTAs);
//        Util.wait(10000);       // Wait 10 Seconds Between Each Bundle So CPQ Calc Did not Fail

        
    }
    // Finish method
    public void finish(Database.BatchableContext BC) {
        System.debug('Batch Completed');
        system.debug('mapBundleVerJobNTAs:' + mapBundleVerJobNTAs);
        if ( Test.isRunningTest()) return;
        // Load the Distribution Now
        bkjobLoadDistFromFile batch = new bkjobLoadDistFromFile(QuoteId, false, mapBundleVerJobNTAs);
        Database.executeBatch(batch, 1); // Optional batch size
    }
}