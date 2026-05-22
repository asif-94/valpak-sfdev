/**
 * Created by austinturner on 5/16/18.
 */

public without sharing class AssetTriggerHandler extends TriggerHandler {


    protected override void beforeInsert() {
        System.debug('asset beforeInsert() Trigger.new' + Trigger.new);


    }

    protected override void beforeUpdate() {
        System.debug('asset beforeUpdate() Trigger.new' + Trigger.new);
        System.debug('asset beforeUpdate() Trigger.old' + Trigger.old);


        // Clear Revised Asset if that is belongs to Diffirent Contract , so Renewal Assets is Not link to Origial Contract/Assets
        // For Renewal Assign Grand Parent or Parent Subscription as Root Id so Nested Bundle Structure is maintained in Amendments
        
        Validate_and_Clear_revisedAsset(Trigger.new);

        // Also block update of Latest QL to be from a different contract aka the renewal 
        List<Asset> assetsWithLatestQLChanged = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'SBQQ__LatestQuoteLine__c');
        if(assetsWithLatestQLChanged.size() > 0) {
         //   Logger.debug('assetsWithLatestQLChanged size: ' + assetsWithLatestQLChanged.size());
            Validate_LatestQuoteLine(assetsWithLatestQLChanged, (Map<Id,Asset>)Trigger.oldMap);
        }

       // Logger.saveLog();
        
 
    }

    protected override void afterInsert() {
        System.debug('asset afterInsert() Trigger.new' + Trigger.new);

    }

    protected override void afterUpdate() {
        System.debug('asset afterUpdate() Trigger.new' + Trigger.new);
        System.debug('asset afterUpdate() Trigger.old' + Trigger.old);

        List<Asset> assetsWithOrderProductAdded = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'SBQQ__OrderProduct__c');
        if(assetsWithOrderProductAdded.size() > 0) {
            addContractIdToAsset(assetsWithOrderProductAdded);
        }

        List<Asset> amendmentAssets = CPQ_Utils.findRecsWithNonMatchingValue(Trigger.new, 'SBQQ__RevisedAsset__c', null);
        if(amendmentAssets.size() > 0) {
//            CPQ_NTASelectionHandler.deprecateDistOnAmendmentAsset(amendmentAssets); // @DEPRECATED 2.11.19
        }
    }

    /**
     * This method only works for asssets created as part of amendment,
     * otherwise the order does not yet have the contract id
     *
     * @param assets
     */
//----------------------------------------------------------------------------------------------------------//
    @TestVisible
    private void addContractIdToAsset(List<Asset> assets) {
        System.debug('addContractIdToAsset() recs: ' + assets);

        List<Asset> queriedAssets = [
            SELECT Id, SBQQ__OrderProduct__c, SBQQ__OrderProduct__r.Order.ZVP_Contract__c, ZVP_Contract__c,
                ZVP_Contract_Id_Text__c, SBQQ__RevisedAsset__c, SBQQ__QuoteLine__c
            FROM Asset
            WHERE Id IN :CPQ_Utils.getIdSetFromList(assets, 'Id')
            AND SBQQ__OrderProduct__r.Order.ZVP_Contract__c != null
        ];

        if(queriedAssets.size() > 0) {
            for(Asset asset : queriedAssets) {
                asset.ZVP_Contract__c = asset.SBQQ__OrderProduct__r.Order.ZVP_Contract__c;
            }
            update queriedAssets;
//            CPQ_NTASelectionHandler.addAssetToNtaSelections(queriedAssets); // @DEPRECATED 2.11.19
        }
    }
//----------------------------------------------------------------------------------------------------------//

   /*
    @TestVisible
    private void assignUsageEndDate(List<Asset> assets) {
        for (Asset asset :assets){
            system.debug('Asset sub Req:' + asset.ZVP_Required_Subscription_End_Date__c);
            asset.UsageEndDate = asset.ZVP_Required_Subscription_End_Date__c;
        }
    }
    */
//----------------------------------------------------------------------------------------------------------//
    @TestVisible
    private void Validate_and_Clear_revisedAsset(List<Asset> assets) {
        

        Set<id> ids = CPQ_Utils.getIdSetFromList(assets, 'Id');
        Map<Id, Asset> mapAssets = new map<ID,Asset> ([ select id, SBQQ__RequiredBySubscription__c,
                                                    SBQQ__RequiredBySubscription__r.SBQQ__RequiredById__c
                                                    from Asset 
                                                    where id in :ids]);
        for (Asset asset :assets){
            // No Contract Assigned and No Revised Asset Yet Skip the Process
            if ( asset.ZVP_Contract__c == null ||
                    asset.SBQQ__RevisedAsset__c == null) continue;
            Asset assetRead = mapAssets.get(asset.id);
            system.debug('Revised Asset : ' + asset.id  + ':' + asset.ZVP_Contract__c + '-' + asset.ZVP_Revised_Asset_Contract__c);
            // If Current Asset Contract is Not Same as Revised Asset Contract then Clear Revised Asset
            if ( asset.ZVP_Contract__c != asset.ZVP_Revised_Asset_Contract__c){
                system.debug('Revised Asset Not for this Contract ' + asset.ZVP_Revised_Asset_Contract__c);
                asset.SBQQ__RevisedAsset__c = null;
                // For Renewal Assign Grand Parent or Parent Subscription as Root Id so Nested Bundle Structure is maintained in Amendments
                if ( assetRead.SBQQ__RequiredBySubscription__r.SBQQ__RequiredById__c <> null ) {
                    asset.SBQQ__RootId__c = assetRead.SBQQ__RequiredBySubscription__r.SBQQ__RequiredById__c;
                }
                else if ( assetRead.SBQQ__RequiredBySubscription__c <> null ) {
                    asset.SBQQ__RootId__c = assetRead.SBQQ__RequiredBySubscription__c;
                }
            }
        }
    }

//----------------------------------------------------------------------------------------------------------//
@TestVisible
    private void Validate_LatestQuoteLine(List<Asset> assets, Map<Id,Asset> oldAssetMap){
      //  Logger.debug('Validate_LatestQuoteLine called');

        //get latest QL info for asset
        Set<id> LatestQlIds = CPQ_Utils.getIdSetFromList(assets, 'SBQQ__LatestQuoteLine__c');
        Map<Id, SBQQ__QuoteLine__c > mapLateQL = new map<ID,SBQQ__QuoteLine__c > ([ select id, 
                                                                                    SBQQ__Quote__c, 
                                                                                    SBQQ__Quote__r.SBQQ__Type__c
                                                                                    from SBQQ__QuoteLine__c  
                                                                                    where id in :LatestQlIds]);  

        //if latest QL type is renewal AND revised QL <> orig QL (creating quote) then set back to prev value (allow amendments to update value)
        for (Asset ast :assets){

            SBQQ__QuoteLine__c latestQLDetails = mapLateQL.get(ast.SBQQ__LatestQuoteLine__c);
          /*  Logger.debug(ast.id + ' asset id: ' + ast.id);
            Logger.debug(ast.id + ' creating QL: ' + ast.SBQQ__QuoteLine__c);
            Logger.debug(ast.id + ' prev QL: ' + oldAssetMap.get(ast.Id).SBQQ__LatestQuoteLine__c);
            Logger.debug(ast.id + ' new QL: ' + ast.SBQQ__LatestQuoteLine__c);
            Logger.debug(ast.id + ' new Quote: ' + latestQLDetails.SBQQ__Quote__c); 
            Logger.debug(ast.id + ' new Quote Type: ' + latestQLDetails.SBQQ__Quote__r.SBQQ__Type__c); */
            if(latestQLDetails==null) continue;
            if(latestQLDetails.SBQQ__Quote__r.SBQQ__Type__c == 'Renewal' && ast.SBQQ__QuoteLine__c <> ast.SBQQ__LatestQuoteLine__c){
                ast.SBQQ__LatestQuoteLine__c = oldAssetMap.get(ast.Id).SBQQ__LatestQuoteLine__c;
            }
        }
 
    /*  
        Set<id> ids = oldAssetMap.keyset();
        Map<Id, Asset> mapAssets = new map<ID,Asset> ([ select id, 
                                                    ZVP_Contract__r.SBQQ__RenewalOpportunity__r.SBQQ__PrimaryQuote__c 
                                                    from Asset 
                                                    where id in :ids]);
        for (Asset ast :assets){
            Asset detailedAsset = mapAssets.get(ast.Id);
            Logger.debug('asset id: ' + ast.id);
            Logger.debug('prev QL: ' + oldAssetMap.get(ast.Id).SBQQ__LatestQuoteLine__c);
            Logger.debug('new QL: ' + ast.SBQQ__LatestQuoteLine__c);
            Logger.debug('new Quote: ' + ast.SBQQ__LatestQuoteLine__r.SBQQ__Quote__c); //wip
            Logger.debug('contract renewal quote: ' + detailedAsset.ZVP_Contract__r.SBQQ__RenewalOpportunity__r.SBQQ__PrimaryQuote__c);
            
            //if SF trying to update asset last quote line to the renewal quote line, block it
            if(detailedAsset.ZVP_Contract__r.SBQQ__RenewalOpportunity__r.SBQQ__PrimaryQuote__c == null ) continue;

            if(ast.SBQQ__LatestQuoteLine__r.SBQQ__Quote__c == detailedAsset.ZVP_Contract__r.SBQQ__RenewalOpportunity__r.SBQQ__PrimaryQuote__c ){
                ast.SBQQ__LatestQuoteLine__c = oldAssetMap.get(ast.Id).SBQQ__LatestQuoteLine__c;
            }

        }
*/
    }



//----------------------------------------------------------------------------------------------------------//

}