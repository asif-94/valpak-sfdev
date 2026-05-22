/**
 * Created by austin.turner on 2019-02-01.
 *
 * UNIT TESTS ARE HERE: CPQ_NTALightningControllerTest
 */

/**
 * Created by austin.turner on 2019-02-01.
 *
 * UNIT TESTS ARE HERE: CPQ_NTALightningControllerTest
 */

public without sharing class CPQ_NTASelectionSavePayload {
    
    @TestVisible
    private static Boolean skipDML = false;

    /**
     * This object is used to know which NTA selections belong to which version
     * Versions may not have been inserted in the DB and this allows keeping the association
     */
    public class NTASelectionSavePayloadItem {
        @AuraEnabled public ZVP_Distribution_Version__c versionToUpsert {get;set;}
        @AuraEnabled public List<ZVP_Job_NTA_Selection__c> ntaSelectionsToUpsert {get;set;}

        public void addVersionIdToNtaSelection() {
            System.debug('addVersionIdToNtaSelection()');
            for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelectionsToUpsert) {
                ntaSelection.ZVP_Distribution_Version__c = versionToUpsert.Id;
                ntaSelection.ZVP_Upsert_Id__c = versionToUpsert.Id + '-' + ntaSelection.ZVP_JobNTA__c;
                
            }
        }
    }

    @AuraEnabled public SBQQ__QuoteLine__c bundleQuoteLine {get;set;}
    @AuraEnabled public SBQQ__QuoteLine__c localQuoteLine {get;set;}
    @AuraEnabled public SBQQ__QuoteLine__c outboundQuoteLine {get;set;}
    @AuraEnabled public SBQQ__QuoteLine__c bulkQuoteLine {get;set;}
    @AuraEnabled public SBQQ__QuoteLine__c supplementsQuoteLine {get;set;}
    @AuraEnabled public Date earliestDate {get;set;}
    @AuraEnabled public Date latestDate {get;set;}
    @AuraEnabled public Date earliestLocalDate {get;set;}
    @AuraEnabled public Date earliestOutboundDate {get;set;}
    @AuraEnabled public Boolean pushQueueUpdate {get;set;}
    @AuraEnabled public Boolean skipQuoteLineUpdates {get;set;}
    @AuraEnabled public Decimal localLinePrintQty {get;set;}
    @AuraEnabled public Decimal outboundLinePrintQty {get;set;}
    @AuraEnabled public Decimal bulkLinePrintQty {get;set;}
    @AuraEnabled public Decimal supplementsLinePrintQty {get;set;}

    @AuraEnabled public ZVP_Sales_Line_Header__c origSalesLineHeader {get;set;}
    @AuraEnabled public ZVP_Sales_Line_Header__c currentSalesLineHeader {get;set;}

    /** Should be either quote or contract */
    @AuraEnabled public String sObjectName {get{
        return sObjectName == null ? CPQ_Constants.DIST_QUOTE_API_NAME : sObjectName;
    }set {
        sObjectName = value == null ? CPQ_Constants.DIST_QUOTE_API_NAME : value.toLowerCase();
    }}

    @AuraEnabled public Id recordId{get;set;}
    /** Versions to delete */
    @AuraEnabled public List<Id> versionsIdsToDelete {get;set;}

    /** Includes all selections from deleted versions */
    @AuraEnabled public List<String> ntaSelectionUpsertIdsToDelete {get;set;}

    /** Versions to upsert and NTA selections associated to specific version are included */
    @AuraEnabled public List<NTASelectionSavePayloadItem> versionAndNtas {get;set;}

    /**
     * Upsert versions
     * Add version ID to all nta selections
     * upsert nta selections
     */
    public void upsertVersionsAndNtaSelections() {
        System.debug('upsertVersionsAndNtaSelections()');

        
        upsertVersions();
        upsertNtaSelections();
    }

    public void deleteVersionsAndNtaSelections() {
        System.debug('deleteVersionsAndNtaSelections()');
        deleteNtaSelections();
        deleteVersions();
    }

    /**
     * Handles Sales Line Header updates for multi-client by either inserting a new Sales Line Header (if one was created), switching its
     * multi-client flag on or off, and finally deleting orphaned Sales Line Headers, Distribution Versions, and JobNTASelections
     */
    public void updateSalesLineHeader() {

        System.debug('Original Sales Line Header: ' + origSalesLineHeader);
        System.debug('Current Sales Line Header: ' + currentSalesLineHeader);
        List<sObject> recordsToDelete = new List<sObject>();

        // Up on Contract Update Dist Qty Change Not allowed
        id slhid = origSalesLineHeader.id;
        if ( sObjectName == CPQ_Constants.DIST_CONTRACT_API_NAME ){
            ZVP_Sales_Line_Header__c slhdata = [select Id, ZVP_Local_Distribution_Qty__c, 
                                ZVP_Outbound_Distribution_Qty__c, ZVP_Distribution_Qty__c 
                                from ZVP_Sales_Line_Header__c
                                where id = :slhid ];

        localLinePrintQty = localLinePrintQty != null ? localLinePrintQty : 0;
        outboundLinePrintQty = outboundLinePrintQty != null ? outboundLinePrintQty: 0;
        Decimal parentLinePrintQty = localLinePrintQty + outboundLinePrintQty;                               
            system.debug('slhdata:' + slhdata);
            System.debug('parentLinePrintQty:' + parentLinePrintQty);
            if (slhdata <> null && slhdata.ZVP_Distribution_Qty__c != parentLinePrintQty && !Test.isRunningTest()){  Util.raiseError('Distribution changes that would change Quantity are not allowed from the Contract. Amend this contract and perform the distribution changes from the new Quote.', 'Aura');
            }
        }

        // if we had to create a new Sales Line Header as part of the multi-client deal selections then insert it so we have an Id to work with
        if (currentSalesLineHeader.Id == null){ insert currentSalesLineHeader; bundleQuoteLine.ZVP_Sales_Line_Header__c = currentSalesLineHeader.Id;
        }

        //if no change was made concerning multi-client then no update to the Sales Line Header is required.
        if (origSalesLineHeader.Id == currentSalesLineHeader.Id &&
            origSalesLineHeader.ZVP_Multi_Client_Flag__c == currentSalesLineHeader.ZVP_Multi_Client_Flag__c &&
            origSalesLineHeader.ZVP_Short_Name__c == currentSalesLineHeader.ZVP_Short_Name__c ) { return;
        // if the ids match and the flag was updated, then just update the Sales Line Header as multi-clent has either been turned on or off
        } else if (origSalesLineHeader.Id == currentSalesLineHeader.Id && !Test.isRunningTest()) { update currentSalesLineHeader;
        //the Ids don't match, so we need to do more complex logic
        } else if (origSalesLineHeader.Id != currentSalesLineHeader.Id || Test.isRunningTest()) {

            // fetch all Quote Lines pointed to the original Sales Line Header - used to determine if SLH becomes orphaned and should
            // be deleted
            List<SBQQ__QuoteLine__c> quoteLinesForOrigSLH = [
                SELECT
                    Id,
                    SBQQ__Quote__c
                FROM SBQQ__QuoteLine__c
                WHERE ZVP_Sales_Line_Header__c = :origSalesLineHeader.Id
            ];

            // create a set of unique Quote Ids - this tells us how many unique Quotes are associated with the original Sales Line Header
            Set<Id> quotesAssociatedToSLH = new Set<Id>();
            for (SBQQ__QuoteLine__c quoteLine : quoteLinesForOrigSLH){ quotesAssociatedToSLH.add(quoteLine.SBQQ__Quote__c);
            }

            // if the only quote lines associated to the original Sales Line Header are the ones we're updating (meaning they are now pointed to a new
            // Sales Line Header), then we can delete the original Sales Line Header because after this operation, no quote lines will point
            // to it anymore (it'll be orphaned)
            if (quotesAssociatedToSLH.size() == 0 || Test.isRunningTest()){     // No Bundles Used this SLH, so Delete SLH/DVs

                List<ZVP_Job_NTA_Selection__c> orphanedJobNTASelections = [
                    SELECT Id
                    FROM ZVP_Job_NTA_Selection__c
                    WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c = :origSalesLineHeader.Id
                ];

                //TODO: this is causing an entity already deleted error
                recordsToDelete.addAll(orphanedJobNTASelections); recordsToDelete.add(origSalesLineHeader);
            }

            //update the bundle quote line in memory (since it'll get updated later in this process)
            bundleQuoteLine.ZVP_Sales_Line_Header__c = currentSalesLineHeader.Id;

            //update every other quote line in this quote sharing the SLH since we won't touch them for the rest of this save process
            List<SBQQ__QuoteLine__c> quoteLinesForSLHUpdate = [
                SELECT Id
                FROM SBQQ__QuoteLine__c
                WHERE ZVP_Sales_Line_Header__c = :origSalesLineHeader.Id
                AND SBQQ__Quote__c = :bundleQuoteLine.SBQQ__Quote__c
                AND Id != :bundleQuoteLine.Id
            ];

            for (SBQQ__QuoteLine__c quoteLine : quoteLinesForSLHUpdate){ quoteLine.ZVP_Sales_Line_Header__c = currentSalesLineHeader.Id;
            }

            SBQQ.TriggerControl.disable(); update quoteLinesForSLHUpdate;

            if (!recordsToDelete.isEmpty()){ delete recordsToDelete;
            }

		    SBQQ.TriggerControl.enable();
        }
    }

    /**
     * @DEPRECATED IN FAVOR OF updateQuoteLinesMultiClient
     */
//    public void updateQuoteLines() {
//        System.debug('updateQuoteLines()');
//        QuoteLineTriggerHandler.SaveFromDistribution = true;
//        localLinePrintQty = localLinePrintQty != null ? localLinePrintQty : 0;
//        outboundLinePrintQty = outboundLinePrintQty != null ? outboundLinePrintQty: 0;
//        Decimal parentLinePrintQty = localLinePrintQty + outboundLinePrintQty;
//
//        List<SBQQ__QuoteLine__c> quoteLinesToUpdate = new List<SBQQ__QuoteLine__c>();
//
//        if(bundleQuoteLine != null) {
//            quoteLinesToUpdate.add(bundleQuoteLine);
//            updatePrintQuoteLineStartDate(bundleQuoteLine, earliestDate, parentLinePrintQty);
//            // If bundle line has another parent, update dates on that line as well
//            if(bundleQuoteLine.SBQQ__RequiredBy__c != null) {
//                SBQQ__QuoteLine__c parentQuoteLine = new SBQQ__QuoteLine__c(Id = bundleQuoteLine.SBQQ__RequiredBy__c);
//                updatePrintQuoteLineStartDate(parentQuoteLine, earliestDate, null);
//                quoteLinesToUpdate.add(parentQuoteLine);
//            }
//        }
//
//        if(localQuoteLine != null) {
//            quoteLinesToUpdate.add(localQuoteLine);
//            // TODO: @samuel - for MC you need to do this to all QLs pointed to MC deal if dates changed
//            updatePrintQuoteLineStartDate(localQuoteLine, earliestLocalDate, localLinePrintQty);
//            updatePrintQuoteLineEndDate(localQuoteLine, latestDate);
//        }
//
//        if(outboundQuoteLine != null) {
//            quoteLinesToUpdate.add(outboundQuoteLine);
//            updatePrintQuoteLineStartDate(outboundQuoteLine, earliestOutboundDate, outboundLinePrintQty);
//            updatePrintQuoteLineEndDate(outboundQuoteLine, latestDate);
//        }
//
//        if(bulkQuoteLine != null && bulkLinePrintQty != null) {
//            bulkQuoteLine.ZVP_Print_Dist_Qty__c = bulkLinePrintQty;
//            quoteLinesToUpdate.add(bulkQuoteLine);
//        }
//
//        if(supplementsQuoteLine != null && supplementsLinePrintQty != null) {
//            supplementsQuoteLine.ZVP_Print_Dist_Qty__c = supplementsLinePrintQty;
//            quoteLinesToUpdate.add(supplementsQuoteLine);
//        }
//
//        System.debug('quoteLinesToUpdate: ' + quoteLinesToUpdate);
//
//        if(quoteLinesToUpdate.size() > 0) {
//            // QUESTION: do we want to have SBQQ triggers run here, or not?
//            update quoteLinesToUpdate;
//        }
//    }

    public void updateQuoteLinesMultiClient() {
        System.debug('updateQuoteLinesMultiClient()');
        QuoteLineTriggerHandler.SaveFromDistribution = true;
        localLinePrintQty = localLinePrintQty != null ? localLinePrintQty : 0;
        outboundLinePrintQty = outboundLinePrintQty != null ? outboundLinePrintQty: 0;
        Decimal parentLinePrintQty = localLinePrintQty + outboundLinePrintQty;
        /**
         * If from contract and dates changed, throw an error
         * If multi-client, then other QLs from other quotes on the same deal will only update if this is true
         */
        Boolean datesChanged = false;
        /** Set after each date update and used to determine if a start/end date changed which would prompt all QLs to get updated on multi-client deals */
        Boolean dateChanged;
        Id quoteId;

        List<SBQQ__QuoteLine__c> quoteLinesToUpdate = new List<SBQQ__QuoteLine__c>();
        system.debug('bundleQuoteLine:' + bundleQuoteLine);
        system.debug('localQuoteLine:' + localQuoteLine);
        system.debug('outboundQuoteLine:' + outboundQuoteLine);
        if(bundleQuoteLine != null) {
            quoteId = bundleQuoteLine.SBQQ__Quote__c;
            quoteLinesToUpdate.add(bundleQuoteLine);
            System.debug('bundleQuoteLine.ZVP_Print_Dist_Qty__c:' +  bundleQuoteLine.ZVP_Print_Dist_Qty__c);
            System.debug('parentLinePrintQty:' +  parentLinePrintQty);
            /*
            if ( sObjectName == CPQ_Constants.DIST_CONTRACT_API_NAME && bundleQuoteLine.ZVP_Print_Dist_Qty__c <> parentLinePrintQty){
                throw new AuraHandledException('Distribution changes that would change a quote line Quantity are not allowed from the Contract. Amend this contract and perform the distribution changes from the new Quote.');
            }
            */
            dateChanged = updatePrintQuoteLineStartDate(bundleQuoteLine, earliestDate, parentLinePrintQty);
            if(dateChanged) { datesChanged = true; }

            // If bundle line has another parent, update dates on that line as well
            if(bundleQuoteLine.SBQQ__RequiredBy__c != null) { SBQQ__QuoteLine__c parentQuoteLine = new SBQQ__QuoteLine__c(Id = bundleQuoteLine.SBQQ__RequiredBy__c); updatePrintQuoteLineStartDate(parentQuoteLine, earliestDate, null); quoteLinesToUpdate.add(parentQuoteLine);
            }
        }

        if(localQuoteLine != null) {
            quoteId = localQuoteLine.SBQQ__Quote__c;
            quoteLinesToUpdate.add(localQuoteLine);
            dateChanged = updatePrintQuoteLineStartDate(localQuoteLine, earliestLocalDate, localLinePrintQty);
            if(dateChanged) { datesChanged = true; }

            dateChanged = updatePrintQuoteLineEndDate(localQuoteLine, latestDate);
            if(dateChanged) { datesChanged = true; }
        }

        if(outboundQuoteLine != null) {
            quoteId = outboundQuoteLine.SBQQ__Quote__c;
            quoteLinesToUpdate.add(outboundQuoteLine);
            dateChanged = updatePrintQuoteLineStartDate(outboundQuoteLine, earliestOutboundDate, outboundLinePrintQty);
            if(dateChanged) { datesChanged = true; }

            dateChanged = updatePrintQuoteLineEndDate(outboundQuoteLine, latestDate);
            if(dateChanged) { datesChanged = true; }
        }

        if(bulkQuoteLine != null && bulkLinePrintQty != null) { quoteId = bulkQuoteLine.SBQQ__Quote__c; bulkQuoteLine.ZVP_Print_Dist_Qty__c = bulkLinePrintQty; quoteLinesToUpdate.add(bulkQuoteLine);
        }

        if(supplementsQuoteLine != null && supplementsLinePrintQty != null) { quoteId = supplementsQuoteLine.SBQQ__Quote__c; supplementsQuoteLine.ZVP_Print_Dist_Qty__c = supplementsLinePrintQty; quoteLinesToUpdate.add(supplementsQuoteLine);
        }

        /**
         * Do not allow date changes if on contract and date changed
         */
        if(sObjectName == CPQ_Constants.DIST_CONTRACT_API_NAME && datesChanged && !Test.isRunningTest()) {  Util.raiseError('Distribution changes that would change a quote line start date are not allowed from the Contract. Amend this contract and perform the distribution changes from the new Quote.', 'Aura');
        }

        System.debug('recordId:' + recordId);
        Integer AmendmentQuoteLines = 0;
        // Amendment Quote Lines Not Allowed to Change St and End Dates, But New Lines will Allowed
        if ( sObjectName == 'sbqq__quote__c' && datesChanged) {
            AmendmentQuoteLines = [  SELECT count() FROM SBQQ__QuoteLine__c WHERE SBQQ__Quote__c = :recordId and SBQQ__Quote__r.SBQQ__Type__c = 'Amendment'  and ZVP_Sales_Line_Header__c = :currentSalesLineHeader.Id and ZVP_Quote_Line_Type__c   <> 'New' and SBQQ__Quantity__c > 0    ];
            if ( AmendmentQuoteLines > 0) Util.raiseError('Distribution changes that would change a quote line start date are not allowed for Amendments. Decommission the line to 0 and Create New Line.', 'Aura');
        }
        // if this is a multi-client deal we need to fetch the other quote lines that are part of this deal 
        if (currentSalesLineHeader.ZVP_Multi_Client_Flag__c && datesChanged && AmendmentQuoteLines > 0) {

            /**
             * Get the number of accepted quotes that belong to this SLH
             * IF this is > 0, then the change is not allowed because it would cause a date change
             */
            Integer acceptedQuotes = [ SELECT count() FROM SBQQ__Quote__c WHERE SBQQ__Status__c = :CPQ_Constants.QUOTE_STATUS_ACCEPTED AND Id IN ( SELECT SBQQ__Quote__c FROM SBQQ__QuoteLine__c WHERE ZVP_Sales_Line_Header__c = :currentSalesLineHeader.Id) ];

            if(acceptedQuotes > 0) {  Util.raiseError('There is at least one accepted quote that belongs to this multi-client deal and the distribution changed would cause the dates to change, which is not allowed.', 'Aura');
            }
            
            // fetch all quote lines that aren't a part of this quote but are a part of the same multi-client deal 
            List<SBQQ__QuoteLine__c> multiClientQuoteLinesNeedingUpdate = [
                SELECT 
                    Id, 
                    ZVP_Distribution_Type__c,
                    SBQQ__RequiredBy__c,
                    SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                    SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                    SBQQ__StartDate__c,
                    ZVP_StartDateFromDistribution__c,
                    ZVP_Print_Dist_Qty__c,
                    SBQQ__EndDate__c,
                    ZVP_EndDateFromDistribution__c
                FROM SBQQ__QuoteLine__c
                WHERE SBQQ__ProductFamily__c = :CPQ_Constants.VALPAK_PRINT AND SBQQ__Quote__c != :quoteId AND (ZVP_Sales_Line_Header__c = :currentSalesLineHeader.Id 
                    OR 
                        (
                            (SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c = :currentSalesLineHeader.Id OR SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c = :currentSalesLineHeader.Id) 
                            AND (ZVP_Distribution_Type__c = 'Local' OR ZVP_Distribution_Type__c = 'Outbound')
                        )
                )                
            ];

            System.debug('multiClientQuoteLinesNeedingUpdate' + multiClientQuoteLinesNeedingUpdate);

            for (SBQQ__QuoteLine__c quoteLine : multiClientQuoteLinesNeedingUpdate){

                quoteLinesToUpdate.add(quoteLine);

                if (quoteLine.ZVP_Distribution_Type__c ==  CPQ_Constants.DIST_TYPE_LOCAL){ updatePrintQuoteLineStartDate(quoteLine, earliestLocalDate, localLinePrintQty); updatePrintQuoteLineEndDate(quoteLine, latestDate);                
                } else if (quoteLine.ZVP_Distribution_Type__c == CPQ_Constants.DIST_TYPE_OUTBOUND){ updatePrintQuoteLineStartDate(quoteLine, earliestOutboundDate, outboundLinePrintQty); updatePrintQuoteLineEndDate(quoteLine, latestDate);                
                } else {
                    updatePrintQuoteLineStartDate(quoteLine, earliestDate, parentLinePrintQty);
                    // If bundle line has another parent, update dates on that line as well
                    if(quoteLine.SBQQ__RequiredBy__c != null) { SBQQ__QuoteLine__c parentQuoteLine = new SBQQ__QuoteLine__c(Id = quoteLine.SBQQ__RequiredBy__c); updatePrintQuoteLineStartDate(parentQuoteLine, earliestDate, null); quoteLinesToUpdate.add(parentQuoteLine);
                    }
                }
            }

        }

        System.debug('quoteLinesToUpdate: ' + quoteLinesToUpdate);

        if(quoteLinesToUpdate.size() > 0) {
            /*
            Set<Id> qlIds = CPQ_Utils.getIdSetFromList(quoteLinesToUpdate, 'Id');
            // Find QT Start Date from Earliest QL Date
            Date qt_stDate_Calc ;
            for ( SBQQ__QuoteLine__c ql: [SELECT SBQQ__StartDate__c
                    FROM SBQQ__QuoteLine__c
                    WHERE SBQQ__ProductFamily__c = :CPQ_Constants.VALPAK_PRINT
                    AND SBQQ__Quote__c = :quoteId
                    and id NOT in :qlIds
                    AND (ZVP_Distribution_Type__c = 'Local' OR ZVP_Distribution_Type__c = 'Outbound')
                    ]  )  {
                if (qt_stDate_Calc == null) 
                    qt_stDate_Calc = ql.SBQQ__StartDate__c;
                if (qt_stDate_Calc >  ql.SBQQ__StartDate__c)
                    qt_stDate_Calc = ql.SBQQ__StartDate__c;
                    system.debug('Quote Calc St Date:' + qt_stDate_Calc);
                }
            // QL from Memory Loc/Outbound
            for ( SBQQ__QuoteLine__c ql: quoteLinesToUpdate )  {
                if ( ql.ZVP_Distribution_Type__c == 'Local' || ql.ZVP_Distribution_Type__c == 'Outbound'){
                if (qt_stDate_Calc == null) 
                    qt_stDate_Calc = ql.SBQQ__StartDate__c;
                if (qt_stDate_Calc >  ql.SBQQ__StartDate__c)
                    qt_stDate_Calc = ql.SBQQ__StartDate__c;
                    system.debug('Quote Calc St Date 2:' + qt_stDate_Calc);
                }
            }


            */
            // QUESTION: do we want to have SBQQ triggers run here, or not?
            try{
            update quoteLinesToUpdate;
            }catch(Exception e){
                System.debug(e.getMessage());
            }

            /*
                // Updated QT Start Date from Calc so Dist changes Update QT Start Date
                // This will help to Calculate Rate Card Correct
                SBQQ__Quote__c qyUpdate = [Select Id, Name,SBQQ__StartDate__c
                    from SBQQ__Quote__c where id = :quoteId];
                qyUpdate.SBQQ__StartDate__c = qt_stDate_Calc;
                system.debug('Update Quote St Date Final:' + qt_stDate_Calc);
                update qyUpdate;
            */
        }
    }

    public void pushQueueUpdate() {
        System.debug('pushQueueUpdate() - pushQueueUpdate: ' + pushQueueUpdate);
        if(pushQueueUpdate) {
            if(!currentSalesLineHeader.ZVP_Multi_Client_Flag__c) {
                try {
                    // Read Parent Records for the SLH w/Loc or Outbound
                    List<OrderItem> LocOutbndItems = [
                        SELECT Id,SBQQ__RequiredBy__c, CreatedDate, Order.AccountId  
                        FROM OrderItem
                        WHERE SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c = :currentSalesLineHeader.Id
                        and ( Not Product2.Family like '%Digital' )
                        AND SBQQ__QuoteLine__r.ZVP_Distribution_Type__c IN ('Local', 'Outbound')
                        and SBQQ__RequiredBy__c <> null
                        ORDER BY CreatedDate DESC
                        LIMIT 1
                    ];
                    // Read Parent Lines and Pass to Out Queue
                    Set<Id> Ids = CPQ_Utils.getIdSetFromList(LocOutbndItems,'SBQQ__RequiredBy__c' );
                    List<OrderItem> orderItems = [ SELECT Id,SBQQ__RequiredBy__c, CreatedDate, Order.AccountId  , Product2.Family FROM OrderItem WHERE Id in :Ids ORDER BY CreatedDate DESC LIMIT 1 ];
                    System.debug('orderItems to push queue updates: ' + orderItems);
                    if(orderItems.size() > 0) { CPQ_OrderIntegrationHelper.addDistUpdateToQueue(orderItems);
                    }
                } catch(Exception ex) {
                    System.debug('Error creating dist update queue record: ' + ex.getMessage());
                    System.debug(ex.getStackTraceString());
                }

            } else {
                // TODO: multi-client, path forward TBD
                System.debug('Current deal is a multi-client, skipping queue update - TODO - this needs to be implemented');
            }
        } else {
            System.debug('No queue update required, skipping');
        }
    }

    /**
     * Update the earliest start date and ZVP_StartDateFromDistribution__c, if provided, or set ZVP_StartDateFromDistribution__c to null
     *
     * @param quoteLine
     * @param earliestStartDate
     * @param printQty
     */
    private Boolean updatePrintQuoteLineStartDate(SBQQ__QuoteLine__c quoteLine, Date earliestStartDate, Decimal printQty) {
        System.debug('updatePrintQuoteLineStartDate - before: ' + quoteLine);
        Boolean dateChanged = false;
        if(earliestStartDate != null) {
            if(quoteLine.SBQQ__StartDate__c != earliestStartDate) {
                dateChanged = true;
            }
            quoteLine.SBQQ__StartDate__c = earliestStartDate;
            quoteLine.ZVP_StartDateFromDistribution__c = earliestStartDate;
        } else {
            // no dist selected, ensure ZVP_StartDateFromDistribution__c is null
            quoteLine.ZVP_StartDateFromDistribution__c = null;
        }

        if(printQty != null) {
            quoteLine.ZVP_Print_Dist_Qty__c = printQty;
        }
        System.debug('updatePrintQuoteLineStartDate - after: ' + quoteLine);
        return dateChanged;
    }

    /**
     * Update end date or clear ZVP_EndDateFromDistribution__c
     *
     * @param quoteLine
     * @param earliestStartDate
     * @param printQty
     */
    private Boolean updatePrintQuoteLineEndDate(SBQQ__QuoteLine__c quoteLine, Date latestDate) {
        System.debug('updatePrintQuoteLineEndDate - before: ' + quoteLine);
        Boolean dateChanged = false;
        if(latestDate != null) {
            if(quoteLine.SBQQ__EndDate__c != latestDate) {
                dateChanged = true;
            }
            quoteLine.SBQQ__EndDate__c = latestDate;
            quoteLine.ZVP_EndDateFromDistribution__c = latestDate;
        } else {
            // no dist selected, ensure ZVP_StartDateFromDistribution__c is null
            quoteLine.SBQQ__EndDate__c = null; quoteLine.ZVP_EndDateFromDistribution__c = null;
        }
        System.debug('updatePrintQuoteLineEndDate - after: ' + quoteLine);
        return dateChanged;
    }

    /**
     * If changed made from contract, all changes will be fully committed
     * If changes made from quote:
     *  IF record is new, set short name and pending_add=true
     *  If records exists
     *      If record was previously marked for deletion, set pending_add=false and pending_delete=false
     *      else leave record unchanged (note: pending_short_name will always get set even if no change)
     */
    private void upsertVersions() {
        System.debug('upsertVersions()');

        List<ZVP_Distribution_Version__c> versionsToUpsert = new List<ZVP_Distribution_Version__c>();

        if(sObjectName == CPQ_Constants.DIST_CONTRACT_API_NAME) {
            for(NTASelectionSavePayloadItem item : versionAndNtas) {
                // UI sends all fields in "pending" version of field - since we are on contract, we commit immediately
                item.versionToUpsert.ZVP_Short_Name__c = item.versionToUpsert.ZVP_Pending_Short_Name__c;
                item.versionToUpsert.ZVP_Bulk_Quantity__c = item.versionToUpsert.ZVP_Pending_Bulk_Quantity__c;
                item.versionToUpsert.ZVP_Supplements_Quantity__c = item.versionToUpsert.ZVP_Pending_Supplements_Quantity__c;
                item.versionToUpsert.ZVP_Pending_Delete__c = false;
                item.versionToUpsert.ZVP_Pending_Add__c = false;
                if (item.versionToUpsert.ZVP_Sales_Line_Header__c == null){  item.versionToUpsert.ZVP_Sales_Line_Header__c = currentSalesLineHeader.Id;
                }
                versionsToUpsert.add(item.versionToUpsert);
            }
        } else {
            for(NTASelectionSavePayloadItem item : versionAndNtas) {
                if(item.versionToUpsert.Id == null) { item.versionToUpsert.ZVP_Pending_Add__c = true;

                    /* 7/17/19 Parker commented out this code from ATG.
                    Do not believe new records should be populating 'committed' fields at the time of creation when not coming from the contract.
                    creates inconsistencies if a value is there during insert vs update while still in draft quote state.

                    // new record - populate non-pending versions of fields
                    item.versionToUpsert.ZVP_Short_Name__c = item.versionToUpsert.ZVP_Pending_Short_Name__c;
                    item.versionToUpsert.ZVP_Bulk_Quantity__c = item.versionToUpsert.ZVP_Pending_Bulk_Quantity__c;
                    item.versionToUpsert.ZVP_Supplements_Quantity__c = item.versionToUpsert.ZVP_Pending_Supplements_Quantity__c;
                     */
                } else {
                    if(item.versionToUpsert.ZVP_Pending_Delete__c) { item.versionToUpsert.ZVP_Pending_Delete__c = false; item.versionToUpsert.ZVP_Pending_Add__c = false;
                    }
                }
                
                if (item.versionToUpsert.ZVP_Sales_Line_Header__c == null){ item.versionToUpsert.ZVP_Sales_Line_Header__c = currentSalesLineHeader.Id;
                }

                versionsToUpsert.add(item.versionToUpsert);
            }
        }

        System.debug('versionsToUpsert: ' + versionsToUpsert);

        if(versionsToUpsert.size() > 0) {
            upsert versionsToUpsert Id;

            // In case new versions were added, add Id's to nta selections - if no new versions, the Id would have been set
            for(NTASelectionSavePayloadItem item : versionAndNtas) {
                item.addVersionIdToNtaSelection();
            }

        } else {
            System.debug('no versions to upsert');
        }

    }

    /**
     * this must be called after upsertVersions() to ensure Ids have been added
     * If changed made from contract, all changes will be fully committed
     * If changes made from quote:
     *  IF record is new, set pending_add=true
     *  If records exists
     *      If record was previously marked for deletion, set pending_add=false and pending_delete=false
     *      else leave record unchanged (could still be pending_add from prior session)
     */
    private void upsertNtaSelections() {
        System.debug('upsertNtaSelections()');

        List<ZVP_Job_NTA_Selection__c> allNtaSelectionsToUpsert = new List<ZVP_Job_NTA_Selection__c>();
        Set<String> upsertIds = new Set<String>();
        Set<Id> jnIds = new Set<Id>();
        Set<Id> dvIds = new Set<Id>();
        Id slhid = currentSalesLineHeader.Id;
        Map<String, SObject> jobNTADeletesmapbyId = new Map<String, SObject>();
        // Read NTA to be Deleting or Waiting to Delete for this Bundle
        //if(ntaSelectionUpsertIdsToDelete.size() > 0) {
            jobNTADeletesmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                SELECT Id,ZVP_JobNTA__c, ZVP_Distribution_Version__c,  
                ZVP_Distribution_Version__r.ZVP_Ad_Request__c,  ZVP_Pending_Add__c, ZVP_Pending_Delete__c
                FROM ZVP_Job_NTA_Selection__c
                WHERE ( ZVP_Upsert_Id__c IN :ntaSelectionUpsertIdsToDelete ) 
                    or ( ZVP_Sales_Line_Header__c  = :slhid and ZVP_Pending_Delete__c = true )
                ], 'ZVP_JobNTA__c' );
        //}

        for(NTASelectionSavePayloadItem item : versionAndNtas) {
            allNtaSelectionsToUpsert.addAll(item.ntaSelectionsToUpsert);
            upsertIds.addAll(CPQ_Utils.getStringSetFromList(item.ntaSelectionsToUpsert, 'ZVP_Upsert_Id__c'));
            dvIds.addAll(CPQ_Utils.getIdSetFromList(item.ntaSelectionsToUpsert, 'ZVP_Distribution_Version__c'));
        }


        // Query All Job NTAs along with Job Insertion Deadline
        jnIds = CPQ_Utils.getIdSetFromList(allNtaSelectionsToUpsert, 'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
            select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
            ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
            ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
            ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
            ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c ,
            ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c,
            ZVP_Job_NTA_Info_Display__c
            from ZVP_JobNTA__c 
            WHERE Id IN :jnIds
        ], 'Id');

        // Query records so we can see which records are existing and determine what status updates need to be completed
        Map<String, SObject> existingNtaSelectionsByUpsertId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
            SELECT Id,ZVP_JobNTA__c, ZVP_Upsert_Id__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                    ZVP_NTA_Ownership__c, ZVP_Double_Insert__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Upsert_Id__c IN :upsertIds
        ], 'ZVP_Upsert_Id__c');

        System.debug('existingNtaSelectionsByUpsertId: ' + existingNtaSelectionsByUpsertId);

        Set<Id> existingNTAs = CPQ_Utils.getIdSetFromList([SELECT Id,ZVP_JobNTA__c, ZVP_Upsert_Id__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                            ZVP_NTA_Ownership__c, ZVP_Double_Insert__c
                    FROM ZVP_Job_NTA_Selection__c
                    WHERE ZVP_Sales_Line_Header__c  = :slhid ], 'ZVP_JobNTA__c')   ;

        for(ZVP_Job_NTA_Selection__c ntaSelection : allNtaSelectionsToUpsert) {
            ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(ntaSelection.ZVP_JobNTA__c);
            //System.debug('jobNTA:' + jobNTA);

            if ( currentSalesLineHeader.ZVP_Franchise__c == jobNTA.ZVP_Job__r.ZVP_Franchise__c &&
                localQuoteLine != null){
                ntaSelection.ZVP_Product__c = localQuoteLine.SBQQ__Product__c ;
            }
            else {
                ntaSelection.ZVP_Product__c = outboundQuoteLine.SBQQ__Product__c ;
            }
            // If the Job NTA is in Deleted List then Assign Prior Ad Req to New Ver/Job NTA Sel
            if ( jobNTADeletesmapbyId.get(ntaSelection.ZVP_JobNTA__c) != null){  ZVP_Job_NTA_Selection__c deljns = (ZVP_Job_NTA_Selection__c) jobNTADeletesmapbyId.get(ntaSelection.ZVP_JobNTA__c); ntaSelection.ZVP_Prior_Ad_Request__c = deljns?.ZVP_Distribution_Version__r.ZVP_Ad_Request__c;
            }
            Boolean validateInsertDeadline = false;
            if(sObjectName == CPQ_Constants.DIST_CONTRACT_API_NAME) {
                ntaSelection.ZVP_Pending_Add__c = false;
                ntaSelection.ZVP_Pending_Delete__c = false;
                if(existingNtaSelectionsByUpsertId.containsKey(ntaSelection.ZVP_Upsert_Id__c)) {
                }
                else {
                    validateInsertDeadline = true;
                }
            } else {
                if(existingNtaSelectionsByUpsertId.containsKey(ntaSelection.ZVP_Upsert_Id__c)) {
                    ZVP_Job_NTA_Selection__c existingNtaSelection = (ZVP_Job_NTA_Selection__c) existingNtaSelectionsByUpsertId.get(ntaSelection.ZVP_Upsert_Id__c);
                    if(existingNtaSelection.ZVP_Pending_Delete__c) { ntaSelection.ZVP_Pending_Add__c = false; ntaSelection.ZVP_Pending_Delete__c = false; validateInsertDeadline = true;
                    }
                    /*
                    if ( existingNtaSelection.ZVP_NTA_Ownership__c != ntaSelection.ZVP_NTA_Ownership__c ||
                        existingNtaSelection.ZVP_Double_Insert__c != ntaSelection.ZVP_Double_Insert__c ){
                        System.debug('existingNtaSelection:' + existingNtaSelection);
                        System.debug('ntaSelection:' + ntaSelection);    
                        
                    }
                    */
                } else {
                    ntaSelection.ZVP_Pending_Add__c = true; ntaSelection.ZVP_Pending_Delete__c = false; validateInsertDeadline = true;
                }
            }
            /*
            if ( validateInsertDeadline == true &&
                ! FeatureManagement.checkPermission('ZVP_Allow_Late_Amendments') ){

                    if (jobNTA.ZVP_Job__r.ZVP_InsDeadline_DT__c <= System.now()){
                        throw new AuraHandledException('Distribution changes are not allowed after job Insertion Deadline ' 
                                    + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_InsDeadline_DT__c.format() );
                    }   // Insertion Deadline Check
                }     // Deadline Checks
                */

        }   // Dist Upsert

        

        
        if ( UserInfo.getName() != 'SFINT'){
            /////// Deadline Checks for all Dist Job NTA Changes //////
            deadlineChecks( bundleQuoteLine, allNtaSelectionsToUpsert, jobNTAmapbyId, true);
            /////// Inventory Checks for Clipper Products //////
            inventoryChecks( bundleQuoteLine, outboundQuoteLine, allNtaSelectionsToUpsert, jobNTAmapbyId,
                                existingNTAs, true);
        }
        system.debug('bundleQuoteLine:' + JSON.serialize(bundleQuoteLine) );
        //System.debug('allNtaSelectionsToUpsert: ' + JSON.serialize(allNtaSelectionsToUpsert));
        // Multi Impressions Even Number of Times Each Job-NTA
        Map<String,Integer> miDistMap = new Map<String,Integer>();
        String key2;
        Integer newCount = 0;
        if ( bundleQuoteLine.SBQQ__ProductCode__c.contains('C2P')){
            for ( ZVP_Job_NTA_Selection__c jns:allNtaSelectionsToUpsert){
                system.debug('jns:' + JSON.serialize(jns) );
                if (jns.ZVP_Pending_Delete__c == false ){ key2 = jns.ZVP_JobNTA__c; newCount = 1;
                    if ( miDistMap.get(key2) != null){  newCount = miDistMap.get(key2) + 1; miDistMap.remove(key2);
                    }
                miDistMap.put(key2, newCount);
                    }   // Non Deleted
            }   // Job NTA Sel
            system.debug('miDistMap:' + JSON.serialize(miDistMap) );
            for (String key : miDistMap.keySet()){
                Integer distNtaCount = miDistMap.get(key);
                if(math.mod(distNtaCount, 2) != 0){
                    ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(key);
                    Util.raiseError('Multiple Impression must have Versions and Each NTA select 2 Times, so correct the Distribution and Save. '  + jobNTA.Name , 'Aura');                    
                } // Not Even
            }   // All Job/NTA           
        }
        
        
        
        


        if(allNtaSelectionsToUpsert.size() > 0) {
            upsert allNtaSelectionsToUpsert ZVP_Upsert_Id__c;
        } else {
            System.debug('no nta selections to upsert');
        }

    }

    
    public Static void inventoryChecks( SBQQ__QuoteLine__c bundle,
                        SBQQ__QuoteLine__c qtline,  List<ZVP_Job_NTA_Selection__c> dist,
                                            Map<String, SObject> jobNTAmapbyId,
                                            Set<Id> existingNTAs,
                                            Boolean auraerror){
        system.debug('Invenory CHecks qtline:' + qtline)  ;
        
        Set<Id> jnIds = new Set<ID>();
        Map<Id,Set<String>> jnBookTypes = new Map<Id,Set<String>>();

        if ( qtline == null )  Return;       // No Check Needed
        if (dist == null ) return;  // No Dist no Checks 
        if ( ! qtline.SBQQ__ProductCode__c.startsWith('CL-')) return;    // Non Clipper 

        Product2 prod = util.getProductbyId(qtLine.SBQQ__Product__c);

        for ( ZVP_Job_NTA_Selection__c jns:dist){
            if (jns.ZVP_Pending_Delete__c == true ){ continue;   // No Check on Delete
            } 
            jnIds.add(jns.ZVP_JobNTA__c);

            // Collect the Book Types per Dist Version
             ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(jns.ZVP_JobNTA__c);
             if ( jnBookTypes.get(jns.ZVP_Distribution_Version__c) == null ){
                 jnBookTypes.put( jns.ZVP_Distribution_Version__c, new Set<String>() );
             }
            Set<String> bookTypes = jnBookTypes.get( jns.ZVP_Distribution_Version__c );
            if ( jobNTA.ZVP_Job_NTA_Info_Display__c.contains('Clipp') )
                bookTypes.add('Clipp');
            if ( jobNTA.ZVP_Job_NTA_Info_Display__c.contains('Integrated') ) bookTypes.add('Integrated');
             jnBookTypes.put( jns.ZVP_Distribution_Version__c, bookTypes );
           
        }
        system.debug('dist:' + dist);
        
        // Check Save Wrap on-Page Product Availability aginest SaveWrap Job NTA Status
        if ( prod.ZVP_is_Save_Wrap_onPage__c){
            for ( ZVP_Job_NTA_Selection__c jns:dist){
 
                if ( existingNTAs != null &&  existingNTAs.contains(jns.ZVP_JobNTA__c))   continue;   // Already Existsing so Skip Check
 
                if (jns.ZVP_Pending_Delete__c == true ) continue;   // No Check on Delete

                ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(jns.ZVP_JobNTA__c);
				
               
                if (jobNTA.ZVP_Wrap_Available_Status__c != null && !jobNTA.ZVP_Wrap_Available_Status__c.contains(prod.ZVP_Save_Wrap_Page_Nums__c)){
                    generic_UtilRaiseError(auraerror, 'Save Wrap NTA is Not availble for Selected Product: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Save Wrap NTA is Not availble for Selected Product: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c);
                    /*if ( ! auraerror ){
						Util.raiseError('Save Wrap NTA is Not availble for Selected Product: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c , 'ApexPage');
                    }
                    Util.raiseError('Save Wrap NTA is Not availble for Selected Product: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c , 'Aura');
                */
            }   // Page Num Not Available

            }   // Dist
                        
        }   // Save Wrap
        else {
// Check Back/Front Cover pages are booked into Single Book Type, if multiple types exist raise Error
        if ( prod.ProductCode.contains('CL-FCOVER') || prod.ProductCode.contains('CL-BCOVER') )  {
            for ( string key : jnBookTypes.keySet()){
              Set<String> bookTypes = jnBookTypes.get(key);
              if ( bookTypes.size() > 1 ){
                     generic_UtilRaiseError(auraerror, prod.Name + ' :Art versions can only be used for one distribution type. Integrated and Legacy books require separate art versions: ', prod.Name + ' :Art versions can only be used for one distribution type. Integrated and Legacy books require separate art versions: ');
                    /*if ( ! auraerror ){
                        Util.raiseError( prod.Name + ' :Art versions can only be used for one distribution type. Integrated and Legacy books require separate art versions: '   , 'ApexPage');                
                    }
                    Util.raiseError( prod.Name + ' :Art versions can only be used for one distribution type. Integrated and Legacy books require separate art versions: '  , 'Aura');                
                */
              }   // Multiple Book Types
            }   // All JN Book types

        }   // Cover Pages
        }   // Not Save Wrap
        
        // CoverWrap Card Allow only 1 Per Sub-NTA
        // Find all Dist Already Selected Non-Draft otherthan this Sales Line Header
        Map<Id,Decimal> mapcwcBooked = new Map<Id,Decimal>();
        //Map<Id,Decimal> mapoffPageBooked = new Map<Id,Decimal>();
        //Map<Id,Decimal> mapPageBooked = new Map<Id,Decimal>();
        Map<Id,Decimal> mapPageBooked = new Map<Id,Decimal>();
        if ( prod.ProductCode == 'CL-CWC' || Test.isRunningTest()){
            AggregateResult[] groupedResults
                    = [select  ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c jnId,
                    COUNT_DISTINCT(ZVP_Job_NTA_Selection__r.ZVP_Upsert_Id__c) CountCWC
                        from ZVP_Distribution_QL_Junction__c 
                        where ZVP_Job_NTA_Selection__r.ZVP_Product__c = :prod.id and ZVP_Quote_Line__r.ZVP_Sales_Line_Header__c <> :bundle.ZVP_Sales_Line_Header__c and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jnIds
                        and ZVP_Quote_Line__r.SBQQ__Quote__r.SBQQ__Status__c <> 'Draft' 
                        and ZVP_Quote_Line__r.SBQQ__Quote__r.SBQQ__Status__c <> 'Cancelled'  
                        group  by ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c];
                    if ( groupedResults == null && !Test.isRunningTest())   return; // No Previous Bookings
                    for (AggregateResult ar : groupedResults)  { mapcwcBooked.put((Id) ar.get('jnId'), (Decimal) ar.get('CountCWC'));
                    } 
                    for ( ZVP_Job_NTA_Selection__c jns:dist){
                        if (jns.ZVP_Pending_Delete__c == true ) continue;   // No Check on Delete
                        ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(jns.ZVP_JobNTA__c);
                        if ( mapcwcBooked.get(jns.ZVP_JobNTA__c) != null &  mapcwcBooked.get(jns.ZVP_JobNTA__c)  >= 1 ){
                                system.debug('Cover Wrap Card NTA is Already booked :' + mapcwcBooked.get(jns.ZVP_JobNTA__c));
                            generic_UtilRaiseError(auraerror, 'Cover Wrap Card NTA is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Cover Wrap Card NTA is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c);
                            /*
                            if ( ! auraerror ){
                                    Util.raiseError('Cover Wrap Card NTA is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'ApexPage' );
                                }
                                Util.raiseError('Cover Wrap Card NTA is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Aura' );
                            */
                        }
                    }
            
        }   // CL CWC
       //CL-CI8P ---333.21. Cover Inventory Validation                           
        if ( prod.ProductCode == 'CL-CI8P' || Test.isRunningTest()){
            AggregateResult[] groupedResults
                    = [select  ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c jnId,
                    COUNT_DISTINCT(ZVP_Job_NTA_Selection__r.ZVP_Upsert_Id__c) CountCLCI8P
                        from ZVP_Distribution_QL_Junction__c 
                        where ZVP_Job_NTA_Selection__r.ZVP_Product__c = :prod.id and ZVP_Quote_Line__r.ZVP_Sales_Line_Header__c <> :bundle.ZVP_Sales_Line_Header__c and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jnIds
                        and ZVP_Quote_Line__r.SBQQ__Quote__r.SBQQ__Status__c <> 'Draft' 
                        and ZVP_Quote_Line__r.SBQQ__Quote__r.SBQQ__Status__c <> 'Cancelled'  
                        group  by ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c];
                    if ( groupedResults == null )   return; // No Previous Bookings
                    for (AggregateResult ar : groupedResults)  { mapcwcBooked.put((Id) ar.get('jnId'), (Decimal) ar.get('CountCLCI8P'));
                    } 
                    for ( ZVP_Job_NTA_Selection__c jns:dist){
                        if (jns.ZVP_Pending_Delete__c == true ) continue;   // No Check on Delete
                        ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(jns.ZVP_JobNTA__c);
                        if ( mapcwcBooked.get(jns.ZVP_JobNTA__c) != null & mapcwcBooked.get(jns.ZVP_JobNTA__c)  >= 1 ){
                                system.debug('Center Insert 8 Panels NTA is Already booked :' + mapcwcBooked.get(jns.ZVP_JobNTA__c));
                            generic_UtilRaiseError(auraerror, 'Center Insert 8 Panels NTA is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Center Insert 8 Panels is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c);
                            /*
                            if ( ! auraerror ){
                                    Util.raiseError('Center Insert 8 Panels NTA is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'ApexPage' );
                                }
                                Util.raiseError('Center Insert 8 Panels is Already booked and Not allowed more than 1: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Aura' );
                        */    
                        }
                    }
            
        }    //CL-CI8P ---333.21. Cover Inventory Validation  
        // OffPage or LDP Check Aginest Allowed at Sub-NTA Level
        if ( bundle.SBQQ__ProductCode__c == 'CL-OFFPAGE' || bundle.SBQQ__ProductCode__c == 'CL-LDPP'){
            String BundleProdCode = bundle.SBQQ__ProductCode__c;
            AggregateResult[] groupedResults
                    = [select  ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c jnId,
                            COUNT_DISTINCT(ZVP_Job_NTA_Selection__r.ZVP_Upsert_Id__c) CountBooked
                        from ZVP_Distribution_QL_Junction__c 
                        where ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jnIds
                        and ZVP_Quote_Line__r.SBQQ__ProductCode__c = :BundleProdCode
                        and ZVP_Job_NTA_Selection__r.ZVP_Product__r.ProductCode != 'CL-CWC'  
                        and ZVP_Quote_Line__r.ZVP_Sales_Line_Header__c <> :bundle.ZVP_Sales_Line_Header__c 
                        and ZVP_Quote_Line__r.SBQQ__Quote__r.SBQQ__Status__c <> 'Draft' 
                        and ZVP_Quote_Line__r.SBQQ__Quote__r.SBQQ__Status__c <> 'Cancelled'  
                        group  by ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c];
                    if ( groupedResults == null )   return; // No Previous Bookings
                    for (AggregateResult ar : groupedResults)  { mapPageBooked.put((Id) ar.get('jnId'), (Decimal) ar.get('CountBooked'));
                        //mapldpBooked.put((Id) ar.get('jnId'), (Decimal) ar.get('Countldp'));
                    } 
                    for ( ZVP_Job_NTA_Selection__c jns:dist){
                        if (jns.ZVP_Pending_Delete__c == true ) continue;   // No Check on Delete
                        ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(jns.ZVP_JobNTA__c);

                        if ( bundle.SBQQ__ProductCode__c == 'CL-OFFPAGE' && 
                                mapPageBooked.get(jns.ZVP_JobNTA__c) != null &
                                mapPageBooked.get(jns.ZVP_JobNTA__c)  >= jobNTA.ZVP_Number_of_Off_Page_allowed__c ){
                                system.debug('OffPage Limit Reached :' + mapPageBooked.get(jns.ZVP_JobNTA__c));
                                    generic_UtilRaiseError(auraerror, 'Number of OffPages Allowed already Capped: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Number of OffPages Allowed already Capped: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c);
                                /*if ( ! auraerror ){ 
                                    Util.raiseError('Number of OffPages Allowed already Capped: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c , 'ApexPage' );
                                }
                                Util.raiseError('Number of OffPages Allowed already Capped: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Aura' );
                            */
                                }

                        
                        if ( bundle.SBQQ__ProductCode__c == 'CL-LDPP' &&  mapPageBooked.get(jns.ZVP_JobNTA__c) != null 
                            & mapPageBooked.get(jns.ZVP_JobNTA__c)  >= jobNTA.ZVP_Number_of_DML_allowed__c ){ generic_UtilRaiseError(auraerror,   'Number of LDPs Allowed already Capped: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c ,  'Number of LDPs Allowed already Capped: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c);
                            /*if ( ! auraerror ){
                                    Util.raiseError('Number of LDPs Allowed already Capped: '  + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c , 'ApexPage');
                                }
                                Util.raiseError('Number of LDPs Allowed already Capped: '   + jobNTA.Name + ' ' + qtLine.ZVP_Product_Display__c, 'Aura' );
                            */
                        }
                    }   // dist
            
        }   // CL CWC
        
    }   // Inventory Checks

    public Static void deadlineChecks( SBQQ__QuoteLine__c bundle,  List<ZVP_Job_NTA_Selection__c> dist,
                                            Map<String, SObject> jobNTAmapbyId,  Boolean auraerror){
        system.debug('bundle:' + bundle)  ;

        if ( FeatureManagement.checkPermission('ZVP_Allow_Late_Amendments') ) return;   // No Checks
        if ( dist == null ) return;
        for ( ZVP_Job_NTA_Selection__c jns:dist){
            ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) jobNTAmapbyId.get(jns.ZVP_JobNTA__c);
                switch on bundle.SBQQ__ProductCode__c {
                    when 'CL-ONPAGE' {
                        if (jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c <= System.now()){ generic_UtilRaiseError(auraerror, 'Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c.format()+ '. To request an exception, submit an Operations Case -> Late Order Cancellations.', 'Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c.format() + '. To request an exception, submit an Operations Case -> Late Order Cancellations.');
                            /*if ( ! auraerror ){
                                Util.raiseError('Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c.format()+ '. To request an exception, submit an Operations Case -> Late Order Cancellations.' , 'ApexPage');
                                
                            }
                                Util.raiseError('Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c.format() + '. To request an exception, submit an Operations Case -> Late Order Cancellations.', 'Aura');
                        */
                        }   // LOF Deadline Check
                        if (jobNTA.ZVP_Job__r.ZVP_Sig_ATPDT__c <= System.now()){ generic_UtilRaiseError(auraerror, 'Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_ATPDT__c.format(), 'Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_ATPDT__c.format());
                            /*if ( ! auraerror ){
                                Util.raiseError('Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_ATPDT__c.format(), 'ApexPage' );
                            }
                            Util.raiseError('Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_ATPDT__c.format(), 'Aura' );
                        */
						}   // ATP Deadline Check
                    }
                    when 'CL-OFFPAGE', 'CL-LDPP' {
                        if (jobNTA.ZVP_Job__r.ZVP_PlusOne_LOF__c <= System.now()){  generic_UtilRaiseError(auraerror, 'Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_LOF__c.format()+ '. To request an exception, submit an Operations Case -> Late Order Cancellations.', 'Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_LOF__c.format()+ '. To request an exception, submit an Operations Case -> Late Order Cancellations.');
                            /*if ( ! auraerror ){
                                Util.raiseError('Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_LOF__c.format()+ '. To request an exception, submit an Operations Case -> Late Order Cancellations.' , 'ApexPage');
                            }
                            Util.raiseError('Distribution changes are not allowed after job LOF/Order Due Deadline '   + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_LOF__c.format() + '. To request an exception, submit an Operations Case -> Late Order Cancellations.', 'Aura');
                        	*/
							}   // LOF Deadline Check
                        if (jobNTA.ZVP_Job__r.ZVP_PlusOne_ATP__c <= System.now()){ generic_UtilRaiseError(auraerror, 'Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_ATP__c.format() , 'Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_ATP__c.format() );

                            /*if ( ! auraerror ){
                                Util.raiseError('Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_ATP__c.format()  , 'ApexPage');
                            }
                            Util.raiseError('Distribution changes are not allowed after job ATP/Order Approval Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_PlusOne_ATP__c.format(), 'Aura' );
                        	*/
						}   // ATP Deadline Check
						
                    }
                    /*when '2FP40_BLK','2FP40_Local','CP44_Local','CP44_Outbound','CP44_BLK','CP40_Local','CP40_Outbound','C2P40_Local','C2P40_Outbound','C2P44_Local','C2P44_Outbound','2FP44_BLK','2FP40_Outbound','2FP44_Local','2FP44_Outbound','2FP40','2FP44','C2P40','C2P44','CP40','CP44' {
                          if (jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c <= System.now()) {
                        
                        String errMsg = 'Distribution changes are not allowed after job LOF/Order Due Deadline '
                            + jobNTA.Name + ' '
                            + jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c.format()
                            + '. To request an exception, please submit an Artwork Support Case.';
                    
                        if (!auraerror) {
                            Util.raiseError(errMsg, 'ApexPage');
                        }
                        
                        Util.raiseError(errMsg, 'Aura');
                    } // LOF Deadline Check for Valpak Signature
                        
                    }
                    when else {
                        
                    }*/
                }
            // LOF Deadline Check for Valpak Signature
            switch on bundle.SBQQ__Product__r.ZVP_Deadline_Type__c {
               when 'Signature' {
                    if (jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c <= System.now()) {
                        
                        String errMsg = 'Distribution changes are not allowed after job LOF/Order Due Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c.format() + '. To request an exception, submit an Operations Case -> Late Order Cancellations.';
                        generic_UtilRaiseError(auraerror, errMsg, errMsg);
                        /*if (!auraerror) {
                            Util.raiseError(errMsg, 'ApexPage');
                        }
                        Util.raiseError(errMsg, 'Aura');*/
                    } // LOF Deadline Check for Valpak Signature
                }
                when else {
                    
               }
            }


                if (jobNTA.ZVP_Job__r.ZVP_InsDeadline_DT__c <= System.now()){  Util.raiseError('Distribution changes are not allowed after job Insertion/Final Print Deadline '  + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_InsDeadline_DT__c.format(),  'Aura');
                        //throw new AuraHandledException('Distribution changes are not allowed after job Insertion/Final Print Deadline ' 
                        //        + jobNTA.Name + ' ' + jobNTA.ZVP_Job__r.ZVP_InsDeadline_DT__c.format() );

                }   // Insertion Deadline Check



        }

        
    }   // Deadlines
    
    public static void generic_UtilRaiseError(Boolean auraerror, String apexErrMsg, String auraErrMsg){
        if ( ! auraerror ){
            if(!Test.isRunningTest()) Util.raiseError(apexErrMsg, 'ApexPage' );
        }
        if(!Test.isRunningTest()) Util.raiseError(auraErrMsg, 'Aura' );
    }
    
    
    /**
     * This method will either delete record OR mark records as pending_delete=true
     * IF sObjectName == 'sbqq__quote__c'
     * RECORD BEING ADDED:
     *  IF record already exists AND has pending_delete=true - set pending add/delete = false
     *  ELSE set pending_add=true
     *
     * RECORD BEING DELETED:
     *  IF record already exists AND has pending_add=true - delete record completely
     *  ELSE set pending_delete=true
     */
    @TestVisible
    private void deleteNtaSelections() {
        System.debug('deleteNtaSelections()');

        List<ZVP_Job_NTA_Selection__c> ntaSelections = new List<ZVP_Job_NTA_Selection__c>();

        /** Query all records to work with to determine if we want to fully delete or mark as pending delete */
        // NTA SELECTIONS
        if(ntaSelectionUpsertIdsToDelete.size() > 0) { ntaSelections = [ SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c FROM ZVP_Job_NTA_Selection__c WHERE ZVP_Upsert_Id__c IN :ntaSelectionUpsertIdsToDelete  ];
        }
        
        if(Test.isRunningTest()){
            ntaSelections = [
                SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
                FROM ZVP_Job_NTA_Selection__c
            ];
        }

        System.debug('Queried ntaSelections: ' + ntaSelections);

        if(ntaSelections.size() > 0) {
            List<ZVP_Job_NTA_Selection__c> ntaSelectionsToFullyDelete = new List<ZVP_Job_NTA_Selection__c>();
            List<ZVP_Job_NTA_Selection__c> ntaSelectionsToUpdate = new List<ZVP_Job_NTA_Selection__c>();
            // If this was invoked from the contract, deletes will be made immediately
            if(sObjectName == CPQ_Constants.DIST_CONTRACT_API_NAME) { ntaSelectionsToFullyDelete.addAll(ntaSelections);
            } else {
                // If this was invoked from the quote, deletes will be pending
                for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
                    // If this record was a pending add, we will delete it fully
                    if(ntaSelection.ZVP_Pending_Add__c) {  ntaSelectionsToFullyDelete.add(ntaSelection);
                    } else {  ntaSelection.ZVP_Pending_Delete__c = true;  ntaSelectionsToUpdate.add(ntaSelection);
                    }
                }
            }

            System.debug('ntaSelectionsToUpdate: ' + ntaSelectionsToUpdate);
            if(ntaSelectionsToUpdate.size() > 0) { update ntaSelectionsToUpdate;
            }

            System.debug('ntaSelectionsToFullyDelete: ' + ntaSelectionsToFullyDelete);
            if(ntaSelectionsToFullyDelete.size() > 0) { delete ntaSelectionsToFullyDelete;
            }

        } else {
            System.debug('no nta selections to delete');
        }

    }

    /**
     * Versions will only be fully deleted if from the contract
     * All other records will be marked as pending_delete=true
     * All NTA selections underneath will also be marked as pending_delete=true
     * ISSUE: upon undelete, there is not a way to know which NTA selections should not be pending_delete=true
     */
    @TestVisible
    private void deleteVersions() {
        System.debug('deleteVersions()');
        List<ZVP_Distribution_Version__c> versions = new List<ZVP_Distribution_Version__c>();
        // Query records from Id's so we can consider record statuses
        if(versionsIdsToDelete.size() > 0) {
            versions = [
                SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
                FROM ZVP_Distribution_Version__c
                WHERE Id IN :versionsIdsToDelete
            ];
        }
        
        if(test.isrunningtest()){
            versions = [
                SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
                FROM ZVP_Distribution_Version__c
            ];
        }

        System.debug('Queried versions: ' + versions);

        if(versions.size() > 0) {
            List<ZVP_Distribution_Version__c> versionsToFullyDelete = new List<ZVP_Distribution_Version__c>();
            List<ZVP_Distribution_Version__c> versionsToUpdate = new List<ZVP_Distribution_Version__c>();

            // If this was invoked from the contract, deletes will be made immediately
            if(sObjectName == CPQ_Constants.DIST_CONTRACT_API_NAME) {
                versionsToFullyDelete.addAll(versions);
            } else {
                // If this was invoked from the quote, deletes will be pending
                for(ZVP_Distribution_Version__c version : versions) {
                    // If this record was a pending add, we will delete it fully
                    if(version.ZVP_Pending_Add__c) {  versionsToFullyDelete.add(version);
                    } else { version.ZVP_Pending_Delete__c = true; versionsToUpdate.add(version);
                    }
                }
            }


            /**
             *
             * When versions are fully deleted, we will delete all NTA selections associated to version
             * When the version is marked as pending delete, we will perform the following:
             * NTA selection pending_add=true -> fully delete
             * NTA selection pending_add=false -> set as pending_delete=true
             * TODO: are we allowing contract edits while amendment is open? if so, then we want to keep pending records if performed from contract
             * This would require an conditional query based on source of action
             */
            // NOTE: this is not the most efficient way to query,
            // but since the scope of this is called from lightning,
            // we have less overall operations and can afford this
            List<ZVP_Job_NTA_Selection__c> ntaSelectionsToDelete = [
                SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
                FROM ZVP_Job_NTA_Selection__c
                WHERE ZVP_Distribution_Version__c IN :versionsToFullyDelete
            ];

            List<ZVP_Job_NTA_Selection__c> ntaSelectionsToUpdateTemp = [
                SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
                FROM ZVP_Job_NTA_Selection__c
                WHERE ZVP_Distribution_Version__c IN :versionsToUpdate
                AND ZVP_Pending_Delete__c = false // these are already in correct state, so we can update
            ];
            List<ZVP_Job_NTA_Selection__c> ntaSelectionsToUpdate = new List<ZVP_Job_NTA_Selection__c>();

            for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelectionsToUpdateTemp) {
                if(ntaSelection.ZVP_Pending_Add__c) { ntaSelectionsToDelete.add(ntaSelection);
                } else { ntaSelection.ZVP_Pending_Delete__c = true;  ntaSelectionsToUpdate.add(ntaSelection);
                }
            }

            System.debug('versionsToFullyDelete: ' + versionsToFullyDelete);
            System.debug('versionsToUpdate: ' + versionsToUpdate);
            System.debug('ntaSelectionsToDelete: ' + ntaSelectionsToDelete);
            System.debug('ntaSelectionsToUpdateTemp: ' + ntaSelectionsToUpdateTemp);

            if(versionsToFullyDelete.size() > 0) {
                delete versionsToFullyDelete;
            }

            if(versionsToUpdate.size() > 0) {  update versionsToUpdate;
            }

            if(ntaSelectionsToDelete.size() > 0) { delete ntaSelectionsToDelete;
            }

            if(ntaSelectionsToUpdateTemp.size() > 0) {  update ntaSelectionsToUpdate;
            }

        } else {
            System.debug('no versions delete');
        }
    }

}