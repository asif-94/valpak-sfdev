/**
 * Created by austinturner on 6/4/18.
 */

public without sharing class CPQ_NTASelectionHandler {

    // static variables for processing quote lines to determine SLH assignment or creation 
    public static Map<Id, SBQQ__QuoteLine__c> processedQuoteLines = new Map<Id, SBQQ__QuoteLine__c>();

    
    // map of SBQQ__RequiredBy__c and the list of quote lines that are direct children of that line 
    public static Map<Id, List<SBQQ__QuoteLine__c>> processedSiblings = new Map<Id, List<SBQQ__QuoteLine__c>>();

    /**
     *
     * PUBLIC METHODS
     *
     */

    /**
     * Added 2.13.19
     *
     * For quotes that are newly marked as accepted,
     * commit all the distribution records
     * ZVP_Pending_Add__c=true versions and NTA selections are marked as ZVP_Pending_Add__c=false (meaning committed)
     * ZVP_Pending_Delete__c=true versions and NTA selections are deleted from the database
     * If ZVP_Pending_Delete__c=true on a version, all records are completely removed regardless of status
     *
     *
     * @param newlyAcceptedQuotes
     */
    public static void commitDistribution(List<SBQQ__Quote__c> acceptedQuotes) {
        System.debug('commitDistribution(): ' + acceptedQuotes);

        
        List<ZVP_Sales_Line_Header__c> salesLineHeaders = [
            SELECT Id, ZVP_Franchise__c, ZVP_Multi_Client_Flag__c
            FROM ZVP_Sales_Line_Header__c
            WHERE Id IN (SELECT ZVP_Sales_Line_Header__c FROM SBQQ__QuoteLine__c WHERE SBQQ__Quote__c IN :acceptedQuotes)
        ];

        List<ZVP_Distribution_Version__c> versions = [
            SELECT Id, ZVP_Pending_Add__c, ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Delete__c,
                ZVP_Pending_Short_Name__c, ZVP_Pending_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            WHERE ZVP_Sales_Line_Header__c IN :salesLineHeaders
        ];


        // get quote lines that have SLH
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Distribution_Type__c, ZVP_Distribution_Version__c,
                ZVP_Distribution_Version__r.ZVP_Pending_Add__c, ZVP_Distribution_Version__r.ZVP_Pending_Delete__c,
                ZVP_Double_Insert__c, ZVP_JobNTA__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                ZVP_Upsert_Id__c, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c,
                ZVP_Distribution_Version__r.ZVP_Pending_Short_Name__c,
                ZVP_JobNTA__r.ZVP_Delete_Flag__c 
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN :salesLineHeaders
            AND (
                ZVP_Pending_Add__c = true
                OR ZVP_Pending_Delete__c = true
                OR ZVP_Distribution_Version__r.ZVP_Pending_Add__c = true
                OR ZVP_Distribution_Version__r.ZVP_Pending_Delete__c = true
            )
        ];

        commitNTASelectionsAndVersions(ntaSelections, versions);

    }

    /**
     * When quotes are cancelled, all pending distribution changes are reverted back to the original state
     *
     * @param cancelledQuote
     */
    public static void revertDistribution(List<SBQQ__Quote__c> cancelledQuote) {
        System.debug('revertDistribution(): ' + cancelledQuote);




        List<ZVP_Sales_Line_Header__c> salesLineHeaders = [
            SELECT Id, ZVP_Franchise__c, ZVP_Multi_Client_Flag__c
            FROM ZVP_Sales_Line_Header__c
            WHERE Id IN (SELECT ZVP_Sales_Line_Header__c FROM SBQQ__QuoteLine__c WHERE SBQQ__Quote__c IN :cancelledQuote)
        ];

        // get quote lines that have SLH
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT Id, ZVP_Distribution_Type__c, ZVP_Distribution_Version__c,
                ZVP_Distribution_Version__r.ZVP_Pending_Add__c, ZVP_Distribution_Version__r.ZVP_Pending_Delete__c,
                ZVP_Double_Insert__c, ZVP_JobNTA__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                ZVP_Upsert_Id__c, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN :salesLineHeaders
            AND (
                ZVP_Pending_Add__c = true
                OR ZVP_Pending_Delete__c = true
                OR ZVP_Distribution_Version__r.ZVP_Pending_Add__c = true
                OR ZVP_Distribution_Version__r.ZVP_Pending_Delete__c = true
                OR ZVP_Distribution_Version__r.ZVP_Pending_Short_Name__c != null
                OR ZVP_Distribution_Version__r.ZVP_Pending_Bulk_Quantity__c != null
                OR ZVP_Distribution_Version__r.ZVP_Pending_Supplements_Quantity__c != null
            )
        ];

        revertNTASelectionsAndVersions(ntaSelections);

    }


    /**
     * Added 2.14.19
     *
     * This should be called after CPQ twin fields are initialized, but could also be called at other times
     * For example, if ZVP_Line_Needs_Sales_Line_Header__c was set manually from false to true
     *
     * If quote lines already have a SLH lookup AND SBQQ__Source__c != null, then a new SLH record will be created
     * Amendments carry the original SLH record and a new record will not be created in these cases
     *
     * TODO: Shared SLH for lines in the same bundle (e.x. digital and print)
     *
     * @param quoteLines
     */
    /*
    public static void createSLHIfNeeded(List<SBQQ__QuoteLine__c> quoteLines) {
        createSLHIfNeeded(quoteLines, false);
    }
    public static void createSLHIfNeeded(List<SBQQ__QuoteLine__c> quoteLines, Boolean performDml) {
        System.debug('createSLHIfNeeded(): ' + quoteLines);

        List<SBQQ__QuoteLine__c> quoteLinesToUpdate = new List<SBQQ__QuoteLine__C>();
        List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert = new List<ZVP_Sales_Line_Header__c>();

        if(quoteLines.size() > 0) {

            for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
                if(quoteLine.ZVP_Line_Needs_Sales_Line_Header__c) {
                    // If cloned OR if ZVP_Sales_Line_Header__c is null, create a new sales line header
                    // TODO: ensure that on amendments, this field is twinned so that this code does not run
                    if(quoteLine.SBQQ__Source__c != null || quoteLine.ZVP_Sales_Line_Header__c == null) {

                        salesLineHeadersToInsert.add(new ZVP_Sales_Line_Header__c(
                            ZVP_Franchise__c = quoteLine.ZVP_Franchise_Id__c,
                            ZVP_Short_Name__c = quoteLine.ZVP_Account_Name__c + ' :: Start Date - ' + quoteLine.SBQQ__EffectiveStartDate__c.format()
                        ));

                        // This ensures the index of the QL will be the same as the index for salesLineHeadersToInsert
                        quoteLinesToUpdate.add(quoteLine);


                    }
                }
            }

            System.debug('salesLineHeadersToInsert: ' + salesLineHeadersToInsert);
            System.debug('quoteLinesToUpdate: ' + quoteLinesToUpdate);

            if(salesLineHeadersToInsert.size() > 0) {
                insert salesLineHeadersToInsert;
                for(Integer i = 0; i < quoteLinesToUpdate.size(); i++) {
                    quoteLinesToUpdate[i].ZVP_Sales_Line_Header__c = salesLineHeadersToInsert[i].Id;
                }
                if(performDml) {
                    SBQQ.TriggerControl.disable();
                    update quoteLinesToUpdate;
                    SBQQ.TriggerControl.enable();
                }
            }

        } else {
            System.debug('No quote lines meet ZVP_Line_Needs_Sales_Line_Header__c=true, skipping');
        }

    }
*/

/*
    public static void createSLHIfNeededMultiClient(List<SBQQ__QuoteLine__c> quoteLines){

        System.debug('createSLHIfNeededMultiClient(): ' + Json.serialize(quoteLines));




        // flow
        // 1. if these are top-line quote lines then create Sales Line Headers if they need them (no ancestors or siblings to check)
        // 2. if these are not top-line quote lines
        //  a. check if an ancestor in this transaction has a Sales Line Header they can use
        //  b. (if needed) check to see if an ancestor in the database has a Sales Line Header they can use 
        //  c. check if a sibling in this transaction has a Sales Line Header they can use 
        //  d. (if needed) check if a sibling in the database has a Sales Line Header they can use 
        //  e. for the remaining quote lines that didn't get a Sales Line Header from their ancestor or sibling, create one 

        if (quoteLines == null || quoteLines.isEmpty()){
            return;
        }

        // store a record of every quote line that we've processed in this transaction, which allows us to know which quote lines we've already seen in this transaction 
        processedQuoteLines.putAll(quoteLines);

        // running list of all the quote lines in this scope that have been updated with a Sales Line Header
        List<SBQQ__QuoteLine__c> quoteLinesToUpdate = new List<SBQQ__QuoteLine__c>();

        List<SBQQ__QuoteLine__c> quoteLinesThatMayNeedSLH = CPQ_Utils.findRecsWithMatchingValue(quoteLines, 'ZVP_Line_Needs_Sales_Line_Header__c', true);
        
        // check if this is a top-line quote line 
        if (quoteLines[0].SBQQ__RequiredBy__c == null){

            System.debug('Processing top-line quote lines');
            
            // if there are any lines that need a SLH then create the SLH and insert them 
            if (quoteLinesThatMayNeedSLH != null && !quoteLinesThatMayNeedSLH.isEmpty()){
                createSLHForQuoteLines(quoteLinesThatMayNeedSLH, quoteLinesToUpdate);
            }
        } else {
            // we are somewhere in the bundle structure so need to check ancestors and siblings for Sales Line Headers 
            System.debug('Processing child quote lines');

            List<SBQQ__QuoteLine__c> quoteLinesNeedAncestorDatabaseCheck = new List<SBQQ__QuoteLine__c>();
            List<SBQQ__QuoteLine__c> quoteLinesNeedSiblingTransactionCheck = new List<SBQQ__QuoteLine__c>();
            List<SBQQ__QuoteLine__c> quoteLinesNeedSiblingDatabaseCheck = new List<SBQQ__QuoteLine__c>();
            List<SBQQ__QuoteLine__c> quoteLinesNeedsSLHCreated = new List<SBQQ__QuoteLine__c>();

            // process quote lines against the ancestors we have in this transaction 
            processQuoteLinesAncestorTransactionCheck(quoteLinesThatMayNeedSLH, quoteLinesNeedAncestorDatabaseCheck, quoteLinesNeedSiblingTransactionCheck, quoteLinesToUpdate);

            // process any quote lines whose ancestry we don't have in this transaction  
            if (quoteLinesNeedAncestorDatabaseCheck.size() > 0){
                findSLHInDatabaseAncestors(quoteLinesNeedAncestorDatabaseCheck, quoteLinesNeedSiblingTransactionCheck, quoteLinesToUpdate);
            }

            //process any quote lines against any siblings we have in this transaction 
            if (!quoteLinesNeedSiblingTransactionCheck.isEmpty()){
                processQuoteLinesNeedingSiblingTransactionCheck(quoteLinesNeedSiblingTransactionCheck, quoteLinesNeedSiblingDatabaseCheck, quoteLinesNeedsSLHCreated, quoteLinesToUpdate);
            }
            
            // process any quote lines whose sibligs we don't have in this transaction 
            if (!quoteLinesNeedSiblingDatabaseCheck.isEmpty()){
                findSLHInDatabaseSiblings(quoteLinesNeedSiblingDatabaseCheck, quoteLinesNeedsSLHCreated, quoteLinesToUpdate);
            }

            // if we weren't able to find a Sales Line Header among the quote lines's ancestry and siblings, then we need to create it 
            if (!quoteLinesNeedsSLHCreated.isEmpty()){
                createSLHForChildQuoteLines(quoteLinesNeedsSLHCreated, quoteLinesToUpdate);
            }
        }

        // update all quote lines that were just inserted with a Sales Line Header if they need one
        if (!quoteLinesToUpdate.isEmpty()){
            System.debug('Updating quote lines with Sales Line Headers: ' + Json.serialize(quoteLinesToUpdate));
            SBQQ.TriggerControl.disable();
            update quoteLinesToUpdate;
            SBQQ.TriggerControl.enable();
        }
    }  
   */


    /**
     * For given sales line headers, get a map of quantities by SLH Id
     * This is used when new amendment quotes are created, where we need to re-calculate the print quantity
     * in case any distribution updates were made directly from the contract prior to the amendment.
     *
     * Example output: { "a790t000000DEVxAAO": 20000.0, "a790t000000DEWRAA4": 50000.0 }
     *
     * @param salesLineHeaderIds
     *
     * @return
     */
    /*
    public static Map<String, Map<String, Decimal>> getPrintDistQty(Set<Id> salesLineHeaderIds) {

        Map<String, Map<String, Decimal>> quantityBySalesLineHeaderId = new Map<String, Map<String, Decimal>>();

        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c, ZVP_Print_Quantity__c

            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN :salesLineHeaderIds
        ];

        System.debug('ntaSelections: ' + ntaSelections);

        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {

            Map<String, Decimal> currDistMap;
            Decimal currPrintQty = 0; // may update if ZVP_Distribution_Type__c already initialized
            if(!quantityBySalesLineHeaderId.containsKey(ntaSelection.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c)) {
                currDistMap = new Map<String, Decimal>();
                quantityBySalesLineHeaderId.put(ntaSelection.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, currDistMap);
            } else {
                currDistMap = quantityBySalesLineHeaderId.get(ntaSelection.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c);
            }

            if(currDistMap.containsKey(ntaSelection.ZVP_Distribution_Type__c)) {
                currPrintQty = currDistMap.get(ntaSelection.ZVP_Distribution_Type__c);
            }
            currDistMap.put(ntaSelection.ZVP_Distribution_Type__c, currPrintQty + ntaSelection.ZVP_Print_Quantity__c);
        }
*/
        /**
         * Get the combined total to allow stamping to the parent quote line
         */
        /*
        for(String salesLineHeaderId : quantityBySalesLineHeaderId.keySet()) {
            Map<String, Decimal> quantities = quantityBySalesLineHeaderId.get(salesLineHeaderId);
            Decimal total = 0;
            for(Decimal quantity : quantities.values()) {
                total += quantity;
            }
            quantities.put('total',total);
        }

        return quantityBySalesLineHeaderId;

    }
*/
    @Future
    public static void deleteDistOnQuoteLineDeleteFuture(Set<Id> salesLineHeaders, Set<Id> deletedQuoteLineIds) {
        deleteDistOnQuoteLineDelete(salesLineHeaders, deletedQuoteLineIds);
    }

    /**
     * For provided sales line headers, check if any other quote lines are still using the record
     * For all the sales line headers that are no longer in use, delete NTA selections, version, and sales line headers
     *
     * @param salesLineHeaders
     */
    public static void deleteDistOnQuoteLineDelete(Set<Id> salesLineHeaders, Set<Id> deletedQuoteLineIds) {

        // Remove all sales lines header Ids from list that have other quote lines associated
        List<SBQQ__QuoteLine__c> remainingQuoteLines = [
            SELECT Id, ZVP_Sales_Line_Header__c
            FROM SBQQ__QuoteLine__c
            WHERE ZVP_Sales_Line_Header__c IN :salesLineHeaders
            AND Id NOT IN :deletedQuoteLineIds
        ];
        for(SBQQ__QuoteLine__c remainingQuoteLine : remainingQuoteLines) {
            salesLineHeaders.remove(remainingQuoteLine.ZVP_Sales_Line_Header__c);
        }

        if(salesLineHeaders.size() > 0) {

            System.debug('salesLineHeaders that do not have any remaining quote lines: ' + salesLineHeaders);
            delete [ select Id from ZVP_Job_NTA_Selection__c where ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c in :salesLineHeaders];
            delete [ select Id from ZVP_Distribution_Version__c  where ZVP_Sales_Line_Header__c in :salesLineHeaders];
            delete [ Select Id from ZVP_Distribution_QL_Junction__c  
                    where ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c in :salesLineHeaders];

            Delete [ Select id from ZVP_Sales_Line_Header__c WHERE Id IN :salesLineHeaders];

            /*
            List<ZVP_Sales_Line_Header__c> salesLinesHeadersToDelete = [
                SELECT Id
                FROM ZVP_Sales_Line_Header__c
                WHERE Id IN :salesLineHeaders
            ];

            List<ZVP_Distribution_Version__c> versions = [
                SELECT Id, ZVP_Sales_Line_Header__c
                FROM ZVP_Distribution_Version__c
                WHERE ZVP_Sales_Line_Header__c IN :salesLineHeaders
            ];
            List<ZVP_Job_NTA_Selection__c> ntaSelections = [
                SELECT Id, ZVP_Distribution_Version__c, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
                FROM ZVP_Job_NTA_Selection__c
                WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN :salesLineHeaders
            ];
            System.debug('deleting salesLinesHeadersToDelete: ' + salesLinesHeadersToDelete);
            System.debug('deleting versions: ' + versions);
            System.debug('deleting ntaSelections: ' + ntaSelections);
            if(ntaSelections.size() > 0) {
                delete ntaSelections;
            }
            if(versions.size() > 0) {
                delete versions;
            }
            
            if(salesLinesHeadersToDelete.size() > 0) {
                 delete salesLinesHeadersToDelete;

            }
            */
        } else {
            System.debug('Sales line header still in use, not deleting any records');
        }
    }



    /**
     *
     * PRIVATE METHODS
     *
     */


    /**
     * For each NTA selection, figure out updates and deletes needed
     * This method also handles Distribution Versions commits as well
     *
     * @param ntaSelections
     */
    @TestVisible
    private static void commitNTASelectionsAndVersions(List<ZVP_Job_NTA_Selection__c> ntaSelections, List<ZVP_Distribution_Version__c> versions) {
        System.debug('commitNTASelectionsAndVersions(): ' + ntaSelections);

        List<ZVP_Job_NTA_Selection__c> ntaSelectionsToUpdate = new List<ZVP_Job_NTA_Selection__c>();
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsToDelete = new List<ZVP_Job_NTA_Selection__c>();
        Set<Id> jobNTAIdsResendtoSAP = new Set<Id>();
//        // Each version Id is stored in a set since it will be evaluated for each NTA selection
//        Set<Id> versionIdsToUpdate = new Set<Id>();
//        Set<Id> versionIdsToDelete = new Set<Id>();

        // The Set of Ids are turned into concrete SObjects and stored here for DML operations
        List<ZVP_Distribution_Version__c> versionsToUpdate = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Distribution_Version__c> versionsToDelete = new List<ZVP_Distribution_Version__c>();

        for(ZVP_Distribution_Version__c version : versions) {
            if(version.ZVP_Pending_Delete__c) {
                versionsToDelete.add(version);
            } else {
                if(version.ZVP_Pending_Add__c ||
                    version.ZVP_Pending_Short_Name__c != null ||
                    version.ZVP_Pending_Bulk_Quantity__c != null ||
                    version.ZVP_Pending_Supplements_Quantity__c != null
                ) {
                    version.ZVP_Pending_Add__c = false;
                    version.ZVP_Short_Name__c = version.ZVP_Pending_Short_Name__c;
                    version.ZVP_Bulk_Quantity__c = version.ZVP_Pending_Bulk_Quantity__c;
                    version.ZVP_Supplements_Quantity__c = version.ZVP_Pending_Supplements_Quantity__c;

                    /* 7/17/19 Parker commented out this code from ATG.
                    Do not believe we should clear out pending fields. Things, such as the quote doc, reference these fields. better to leave them than try to write logic on which field should be referenced.

                    // Clear all pending fields
                    version.ZVP_Pending_Short_Name__c = null;
                    version.ZVP_Pending_Bulk_Quantity__c = null;
                    version.ZVP_Pending_Supplements_Quantity__c = null;
                    */


                    // commit distribution version if pending add
                    // All NTA selections should also be pending add and wil lbe handled below
                    versionsToUpdate.add(version);
                }
            }
        }

        /**
         * For each NTA selection, figure out:
         * versions to be deleted
         * versions to be committed
         * NTA selections to be deleted
         * NTA selections to be committed
         */
        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            // If version is deleted, also delete NTA selection no matter the pending status
            // Job/NTA Master Data Deleted then Remove Job NTA Selection
            if(ntaSelection.ZVP_Distribution_Version__r.ZVP_Pending_Delete__c || 
                ntaSelection.ZVP_Pending_Delete__c ||
                ntaSelection.ZVP_JobNTA__r.ZVP_Delete_Flag__c ) {
                ntaSelectionsToDelete.add(ntaSelection);
                // Resend Clip Job NTA to SAP for Delete Here. for Inserts bkg job Sales Distribution Summary will Handle Resends         
                jobNTAIdsResendtoSAP.add(ntaSelection.ZVP_JobNTA__c);   
            } else if(ntaSelection.ZVP_Pending_Add__c) {
                // commit NTA selections if pending add
                ntaSelection.ZVP_Pending_Add__c = false;
                ntaSelectionsToUpdate.add(ntaSelection);
                
            }
        }
//        /**
//         * Move all pending fields (except delete) to committed
//         */
//        versionsToUpdate = [
//            SELECT Id, ZVP_Bulk_Quantity__c, ZVP_Pending_Add__c,
//                ZVP_Pending_Bulk_Quantity__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c,
//                ZVP_Pending_Supplements_Quantity__c, ZVP_Sales_Line_Header__c, ZVP_Short_Name__c,
//                ZVP_Supplements_Quantity__c
//            FROM ZVP_Distribution_Version__c
//            WHERE Id IN :versionIdsToUpdate
//        ];
//        for(ZVP_Distribution_Version__c version : versionsToUpdate) {
//            version.ZVP_Pending_Add__c = false;
//            version.ZVP_Short_Name__c = version.ZVP_Pending_Short_Name__c;
//            version.ZVP_Bulk_Quantity__c = version.ZVP_Pending_Bulk_Quantity__c;
//            version.ZVP_Supplements_Quantity__c = version.ZVP_Pending_Supplements_Quantity__c;
//            // Clear all pending fields
//            version.ZVP_Pending_Short_Name__c = null;
//            version.ZVP_Pending_Bulk_Quantity__c = null;
//            version.ZVP_Pending_Supplements_Quantity__c = null;
//        }
//        for(Id versionId : versionIdsToDelete) {
//            versionsToDelete.add(new ZVP_Distribution_Version__c(Id = versionId));
//        }

        // Reset Processed Date Time for Clipper NTAs to Resend the Clipp Dist to SAP
        List<ZVP_JobNTA__c> jobNTAtoResend = [select Id, Name, ZVP_Processed_Time_Dist_to_SAP__c
                            from ZVP_JobNTA__c 
                            where id in :jobNTAIdsResendtoSAP
                            and ZVP_Processed_Time_Dist_to_SAP__c != null
                            and ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true ]; 
        for ( ZVP_JobNTA__c jnta : jobNTAtoResend   ){
            jnta.ZVP_Processed_Time_Dist_to_SAP__c = null;
        }
        if ( jobNTAtoResend.size() > 0){
            update jobNTAtoResend;
        }
            

        System.debug('ntaSelectionsToUpdate: ' + ntaSelectionsToUpdate);
        System.debug('ntaSelectionsToDelete: ' + ntaSelectionsToDelete);
        System.debug('versionsToUpdate: ' + versionsToUpdate);
        System.debug('versionsToDelete: ' + versionsToDelete);

        if(ntaSelectionsToUpdate.size() > 0) {
            update ntaSelectionsToUpdate;
        }
        if(ntaSelectionsToDelete.size() > 0) {
            delete ntaSelectionsToDelete;
        }
        if(versionsToUpdate.size() > 0) {
            update versionsToUpdate;
        }
        if(versionsToDelete.size() > 0) {
            delete versionsToDelete;
        }
    }

    /**
     * When a quote is cancelled, all pending distribution changes are backed out
     * This ensured that the next amendment does not include these changes
     *
     * @param ntaSelections
     */
    @TestVisible
    private static void revertNTASelectionsAndVersions(List<ZVP_Job_NTA_Selection__c> ntaSelections) {
        System.debug('revertNTASelectionsAndVersions(): ' + ntaSelections);

        List<ZVP_Job_NTA_Selection__c> ntaSelectionsToUpdate = new List<ZVP_Job_NTA_Selection__c>();
        List<ZVP_Job_NTA_Selection__c> ntaSelectionsToDelete = new List<ZVP_Job_NTA_Selection__c>();

        // Each version Id is stored in a set since it will be evaluated for each NTA selection
        Set<Id> versionIdsToUpdate = new Set<Id>();
        Set<Id> versionIdsToDelete = new Set<Id>();

        // The Set of Ids are turned into concrete SObjects and stored here for DML operations
        List<ZVP_Distribution_Version__c> versionsToUpdate = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Distribution_Version__c> versionsToDelete = new List<ZVP_Distribution_Version__c>();

        /**
         * For each NTA selection, figure out:
         * versions to be deleted
         * versions to be committed
         * NTA selections to be deleted
         * NTA selections to be committed
         */
        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            // If version was pending add and we need to remove it as quote was cancelled, also delete NTA selection no matter the pending status
            if(ntaSelection.ZVP_Distribution_Version__r.ZVP_Pending_Add__c) {
                versionIdsToDelete.add(ntaSelection.ZVP_Distribution_Version__c);
                ntaSelectionsToDelete.add(ntaSelection);
            } else {
                // All pending fields on version will be cleared out
                versionIdsToUpdate.add(ntaSelection.ZVP_Distribution_Version__c);
                // Re-commit nta selections that are marked as pending delete
                if(ntaSelection.ZVP_Pending_Delete__c) {
                    ntaSelection.ZVP_Pending_Delete__c = false;
                    ntaSelectionsToUpdate.add(ntaSelection);
                } else if(ntaSelection.ZVP_Pending_Add__c) {
                    // Delete pending add NTA selection
                    ntaSelectionsToDelete.add(ntaSelection);
                }
            }
        }
        /**
         * Clear all pending fields on version to put it back to committed state
         */
        for(Id versionId : versionIdsToUpdate) {
            versionsToUpdate.add(new ZVP_Distribution_Version__c(
                Id = versionId,
                ZVP_Pending_Add__c = false,
                ZVP_Pending_Delete__c = false,
                ZVP_Pending_Short_Name__c = null,
                ZVP_Pending_Bulk_Quantity__c = null,
                ZVP_Pending_Supplements_Quantity__c = null
            ));
        }
        for(Id versionId : versionIdsToDelete) {
            versionsToDelete.add(new ZVP_Distribution_Version__c(Id = versionId));
        }

        System.debug('ntaSelectionsToUpdate: ' + ntaSelectionsToUpdate);
        System.debug('ntaSelectionsToDelete: ' + ntaSelectionsToDelete);
        System.debug('versionsToUpdate: ' + versionsToUpdate);
        System.debug('versionsToDelete: ' + versionsToDelete);

        if(ntaSelectionsToUpdate.size() > 0) {
            update ntaSelectionsToUpdate;
        }
        if(ntaSelectionsToDelete.size() > 0) {
            delete ntaSelectionsToDelete;
        }
        if(versionsToUpdate.size() > 0) {
            update versionsToUpdate;
        }
        if(versionsToDelete.size() > 0) {
            delete versionsToDelete;
        }
    }

    /**
     * Create and insert Sales Line Headers for Quote Lines that need them 
     */
    @TestVisible
    private static void createSLHForQuoteLines(List<SBQQ__QuoteLine__c> quoteLines, List<SBQQ__QuoteLine__c> quoteLinesToUpdate){
        System.debug('createSLHForQuoteLines(): ' + quoteLines);

        List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert = new List<ZVP_Sales_Line_Header__c>();
        List<SBQQ__QuoteLine__c> quoteLineSLHMatch = new List<SBQQ__QuoteLine__c>();        

        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            // If cloned OR if ZVP_Sales_Line_Header__c is null, create a new sales line header
            // TODO: ensure that on amendments, this field is twinned so that this code does not run
            if(quoteLine.SBQQ__Source__c != null || quoteLine.ZVP_Sales_Line_Header__c == null) {

                Date startDate = quoteLine.SBQQ__EffectiveStartDate__c;
                Datetime dt = datetime.newInstance(startDate.year(), startDate.month(),startDate.day());                

                salesLineHeadersToInsert.add(new ZVP_Sales_Line_Header__c(
                    ZVP_Franchise__c = quoteLine.ZVP_Franchise_Id__c,
                    ZVP_Short_Name__c = quoteLine.ZVP_Account_Name__c + ' - ' + dt.format('MMMMM') + ' - ' + dt.format('YYYY')
                ));

                // String shortname = 

                // This ensures the index of the QL will be the same as the index for salesLineHeadersToInsert
                quoteLineSLHMatch.add(quoteLine);
            }
        }

        System.debug('salesLineHeadersToInsert: ' + salesLineHeadersToInsert);
        System.debug('quoteLinesToUpdate: ' + quoteLineSLHMatch);

        if(salesLineHeadersToInsert.size() > 0) {
            insert salesLineHeadersToInsert;
            for(Integer i = 0; i < quoteLineSLHMatch.size(); i++) {
                SBQQ__QuoteLine__c updatedQuoteLine = new SBQQ__QuoteLine__c();
                updatedQuoteLine.Id = quoteLineSLHMatch[i].Id;
                updatedQuoteLine.ZVP_Sales_Line_Header__c = salesLineHeadersToInsert[i].Id;
                quoteLinesToUpdate.add(updatedQuoteLine);
                //quoteLineSLHMatch[i].ZVP_Sales_Line_Header__c = salesLineHeadersToInsert[i].Id;
                //quoteLinesToUpdate.add(quoteLineSLHMatch[i]);
                addToprocessedSiblings(quoteLineSLHMatch[i]);
            }
        }
    }

    /**
     * Create and insert Sales Line Headers for Quote Lines that need them 
     */
    @TestVisible
    private static void createSLHForChildQuoteLines(List<SBQQ__QuoteLine__c> quoteLines, List<SBQQ__QuoteLine__c> quoteLinesToUpdate){
        System.debug('createSLHForChildQuoteLines(): ' + quoteLines);

        Map<String, List<SBQQ__QuoteLine__c>> siblingMap = CPQ_Utils.getMapWithListFromSObjectListPropAny(quoteLines, 'SBQQ__RequiredBy__c');

        List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert = new List<ZVP_Sales_Line_Header__c>();
        List<SBQQ__QuoteLine__c> quoteLineSLHMatch = new List<SBQQ__QuoteLine__c>();    
        List<String> siblingMapKeys = new List<String>(siblingMap.keySet());

        // FIXME: assumes that all quote lines in this method need a SLH created for them 
        for (String parentId : siblingMapKeys){
            
            //get the first quote line since we can assume all siblings share the same Franchise information 
            SBQQ__QuoteLine__c quoteLine = siblingMap.get(parentId).get(0);

            System.debug('Quote Line for SLH creation: ' + quoteLine);

            Date startDate = quoteLine.SBQQ__EffectiveStartDate__c;
            Datetime dt = datetime.newInstance(startDate.year(), startDate.month(),startDate.day());                

            salesLineHeadersToInsert.add(new ZVP_Sales_Line_Header__c(
                ZVP_Franchise__c = quoteLine.ZVP_Franchise_Id__c,
                ZVP_Short_Name__c = quoteLine.ZVP_Account_Name__c + ' - ' + dt.format('MMMMM') + ' - ' + dt.format('YYYY')
            ));                     
        }

        insert salesLineHeadersToInsert;
        
        // update every list of siblings in this scope with the same SLH information 
        for (Integer i = 0; i < salesLineHeadersToInsert.size(); i++){
            List<SBQQ__QuoteLine__c> siblingsNeedingSLH = siblingMap.get(siblingMapKeys.get(i));

            for (SBQQ__QuoteLine__c quoteLine : siblingsNeedingSLH){
                SBQQ__QuoteLine__c updatedQuoteLine = new SBQQ__QuoteLine__c();
                updatedQuoteLine.Id = quoteLine.Id;
                updatedQuoteLine.ZVP_Sales_Line_Header__c = salesLineHeadersToInsert.get(i).Id;
                quoteLinesToUpdate.add(updatedQuoteLine);
                //quoteLine.ZVP_Sales_Line_Header__c = salesLineHeadersToInsert.get(i).Id;
                //quoteLinesToUpdate.add(quoteLine);
                addToprocessedSiblings(quoteLine);
            }
        }
    }

    /**
     * check to see if an ancestor in this transaction has a Sales Line Header the Quote Lines can use 
     */
    @TestVisible
    private static void processQuoteLinesAncestorTransactionCheck(List<SBQQ__QuoteLine__c> quoteLines, List<SBQQ__QuoteLine__c> quoteLinesNeedAncestorDatabaseCheck, 
        List<SBQQ__QuoteLine__c> quoteLinesNeedSiblingTransactionCheck, List<SBQQ__QuoteLine__c> quoteLinesToUpdate){

        System.debug('processQuoteLinesAncestorTransactionCheck(): ' + quoteLines);

        // see if an ancestor in this transaction has a Sales Line Header we could inherit from 
        for (SBQQ__QuoteLine__c quoteLine : quoteLines){

            SBQQ__QuoteLine__c ancestorQuoteLine = findSLHInTransactionsAncestors(quoteLine);

            // null = we need to query more since it had more parents that we don't have
            // SLH present = use it
            // SLH not present but RequiredBy__c == null, not present but we reached the top so don't query anymore 
            if (ancestorQuoteLine == null){
                quoteLinesNeedAncestorDatabaseCheck.add(quoteLine);
            } else if (ancestorQuoteLine.ZVP_Sales_Line_Header__c != null){
                SBQQ__QuoteLine__c updatedQuoteLine = new SBQQ__QuoteLine__c();
                updatedQuoteLine.Id = quoteLine.Id;
                updatedQuoteLine.ZVP_Sales_Line_Header__c = ancestorQuoteLine.ZVP_Sales_Line_Header__c;
                quoteLinesToUpdate.add(updatedQuoteLine);
                // quoteLine.ZVP_Sales_Line_Header__c = ancestorQuoteLine.ZVP_Sales_Line_Header__c;
                // quoteLinesToUpdate.add(quoteLine);
                addToprocessedSiblings(quoteLine);
            } else {
                quoteLinesNeedSiblingTransactionCheck.add(quoteLine);
            }
        }
    }

    /**
     * check if an ancestor in the transaction context of this child quote line has a SLH that we can use 
     */
    @TestVisible
    private static SBQQ__QuoteLine__c findSLHInTransactionsAncestors(SBQQ__QuoteLine__c childQuoteLine){

        System.debug('findSLHInTransactionsAncestors(): ' + childQuoteLine);

        SBQQ__QuoteLine__c parentQuoteLine = processedQuoteLines.get(childQuoteLine.SBQQ__RequiredBy__c);

        if (parentQuoteLine != null && parentQuoteLine.ZVP_Sales_Line_Header__c  == null && parentQuoteLine.SBQQ__RequiredBy__c != null){
            return findSLHInTransactionsAncestors(parentQuoteLine);
        } else {
            return parentQuoteLine;
        }
    }

    /**
     * Adds an entry to the processedSiblings map, ignores top-line quote lines 
     */
    @TestVisible
    private static void addToprocessedSiblings(SBQQ__QuoteLine__c quoteLine){

        System.debug('addToprocessedSiblings(): ' + quoteLine);

        if (quoteLine.SBQQ__RequiredBy__c != null){
            if (processedSiblings.get(quoteLine.SBQQ__RequiredBy__c) == null){
                List<SBQQ__QuoteLine__c> siblings = new List<SBQQ__QuoteLine__c>{quoteLine};
                processedSiblings.put(quoteLine.SBQQ__RequiredBy__c, siblings);
            } else {
                processedSiblings.get(quoteLine.SBQQ__RequiredBy__c).add(quoteLine);
            }
        }
    }

    @TestVisible
    private static Boolean isTopLinePresentInTransaction(SBQQ__QuoteLine__c quoteLine){
        
        System.debug('isTopLinePresentInTransaction(): ' + quoteLine);
        
        SBQQ__QuoteLine__c parentQuoteLine = processedQuoteLines.get(quoteLine.SBQQ__RequiredBy__c);

        if (parentQuoteLine != null && parentQuoteLine.SBQQ__RequiredBy__c != null){
            return isTopLinePresentInTransaction(parentQuoteLine);
        } else if (parentQuoteLine != null && parentQuoteLine.SBQQ__RequiredBy__c == null) {
            return true;
        } else {
            return false;
        }
    }

    /**
     * fetch all ancestor quote lines up to five levels up for each quote line whose ancestry wasn't contained in this transaction 
     * and check to see if they have a Sales Line Header we can use. 
     */
    @TestVisible
    private static void findSLHInDatabaseAncestors(List<SBQQ__QuoteLine__c> quoteLines, List<SBQQ__QuoteLine__c> quoteLinesNeedSiblingTransactionCheck, List<SBQQ__QuoteLine__c> quoteLinesToUpdate){

        System.debug('findSLHInDatabaseAncestors(): ' + quoteLines);

        // 1. fetch the list of quote lines that are ancestors
        // 2. for each quote line fetched navigate through its ancestors looking for a SLH 
        // 3. if I find one update the quote line with a look-up to the SLH and add it to list of quoteLinesToUpdate
        // 4. if there are any quote lines that I don't find, then add them to a list to return

        List<SBQQ__QuoteLine__c> quoteLinesNeedSiblingTransactionCheckSearch = new List<SBQQ__QuoteLine__c>();
        Set<Id> quoteLineNeedsAncestorsIds = new Set<Id>();
        Map<Id, SBQQ__QuoteLine__c> quoteLinesMap = new Map<Id, SBQQ__QuoteLine__c>(quoteLines);

        // generate a Set of Ids of the quote lines we want ancestors for 
        for (SBQQ__QuoteLine__c quoteLine : quoteLines){
            quoteLineNeedsAncestorsIds.add(quoteLine.Id);
        }


        // FIXME: this queries five levels up from the base quote line in the trigger scope, so we could technically have some overlap with the ancestors already in this transaction
        List<SBQQ__QuoteLine__c> ancestorQuoteLines = [
            SELECT Id, SBQQ__RequiredBy__c, ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c
            FROM SBQQ__QuoteLine__c
            WHERE Id IN :quoteLineNeedsAncestorsIds


        ];

        System.debug('Ancesstor DB Quote Lines: ' + ancestorQuoteLines);

        for (SBQQ__QuoteLine__c quoteLine : ancestorQuoteLines){
            Id slhId = fetchSLHIdFromAncestor(quoteLine);
            System.debug('Ancestor SLH Id:' + slhId);





            if (slhId == null){
                quoteLinesNeedSiblingTransactionCheckSearch.add(quoteLinesMap.get(quoteLine.Id));
            } else {
                SBQQ__QuoteLine__c updatedQuoteLine = new SBQQ__QuoteLine__c();
                updatedQuoteLine.Id = quoteLine.Id;
                updatedQuoteLine.ZVP_Sales_Line_Header__c = slhId;
                quoteLinesToUpdate.add(updatedQuoteLine);
                // quoteLinesMap.get(quoteLine.Id).ZVP_Sales_Line_Header__c = slhId;
                // quoteLinesToUpdate.add(quoteLinesMap.get(quoteLine.Id));
                addToprocessedSiblings(quoteLinesMap.get(quoteLine.Id));
            }
        }

        quoteLinesNeedSiblingTransactionCheck.addAll(quoteLinesNeedSiblingTransactionCheckSearch); 
    }

    /**
     * Navigate through the ancestry chain (up to five levels) to find the a SLH Id
     */
    @TestVisible
    private static Id fetchSLHIdFromAncestor(SBQQ__QuoteLine__c quoteLine){




        Id slhId;

        if (quoteLine.SBQQ__RequiredBy__c != null){
            
            if (quoteLine.SBQQ__RequiredBy__c != null && quoteLine.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null){
                slhId =  quoteLine.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            } else if (quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c != null && quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null){
                slhId = quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            } else if (quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c != null && quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null){
                slhId = quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            } else if (quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c != null && quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null){
                slhId = quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            } else if (quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c != null && quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null){
                slhId = quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            }
        }

        return slhId;
    }


    /**
     * For the list of quote lines that need to have their sibling relationships checked, process them against the list of siblings in this 
        transaction and divide the group into:
     * 1. a list of quote lines where the Sales Line Header was found on a sibling 
     * 2. a list of quote lines where the Sales Line Header was not found on a sibling and the quote line's entire family tree is present 
        in this transaction (so no need to query for siblings)
     * 3. a list of quote lines where the Sales Line Header was not found on a sibling and the quote line's entire family tree is not 
        present in this transaction (so we need to query for siblings)
     */
    @TestVisible
    private static void processQuoteLinesNeedingSiblingTransactionCheck(List<SBQQ__QuoteLine__c> quoteLines, List<SBQQ__QuoteLine__c> quoteLinesNeedSiblingDatabaseCheck, 
        List<SBQQ__QuoteLine__c> quoteLinesNeedsSLHCreated, List<SBQQ__QuoteLine__c> quoteLinesToUpdate){
        
        System.debug('processQuoteLinesNeedingSiblingTransactionCheck(): ' + quoteLines);

        for (SBQQ__QuoteLine__c quoteLine : quoteLines){


            List<SBQQ__QuoteLine__c> siblings = processedSiblings.get(quoteLine.SBQQ__RequiredBy__c);

            Id slhId;

            if (siblings != null && !siblings.isEmpty()){
                for (SBQQ__QuoteLine__c sibling : siblings){
                    if (sibling.ZVP_Sales_Line_Header__c != null){
                        slhId = sibling.ZVP_Sales_Line_Header__c;
                        break;
                    }
                }
            }

            if (slhId == null){
                if (isTopLinePresentInTransaction(quoteLine)){
                    quoteLinesNeedsSLHCreated.add(quoteLine);
                } else {
                    quoteLinesNeedSiblingDatabaseCheck.add(quoteLine);
                }
            } else {
                SBQQ__QuoteLine__c updatedQuoteLine = new SBQQ__QuoteLine__c();
                updatedQuoteLine.Id = quoteLine.Id;
                updatedQuoteLine.ZVP_Sales_Line_Header__c = slhId;
                quoteLinesToUpdate.add(updatedQuoteLine);
                //quoteLine.ZVP_Sales_Line_Header__c = slhId;
                //quoteLinesToUpdate.add(quoteLine);
                addToprocessedSiblings(quoteLine);
            }
        }
    }

    @TestVisible
    private static void findSLHInDatabaseSiblings(List<SBQQ__QuoteLine__c> quoteLines, List<SBQQ__QuoteLine__c> quoteLinesNeedsSLHCreated, List<SBQQ__QuoteLine__c> quoteLinesToUpdate){
        System.debug('findSLHInDatabaseSiblings(): ' + quoteLines);

        // 1. fetch the list of quote lines that are siblings
        // 2. for each quote line fetched see if it has a SLH 
        // 3. if I find one update the quote line with a look-up to the SLH and add it to list of quoteLinesToUpdate
        // 4. if there are any quote lines that aren't updated with a SLH, add them to a list of quotes lines that need a SLH created

        Set<Id> quoteLineRequiredByIds = CPQ_UTILS.getIdSetFromList(quoteLines, 'SBQQ__RequiredBy__c');

        List<SBQQ__QuoteLine__c> siblingQuoteLinesWithSLH = [
            SELECT 
                Id, 
                SBQQ__RequiredBy__c, 
                ZVP_Sales_Line_Header__c
            FROM SBQQ__QuoteLine__c
            WHERE ZVP_Sales_Line_Header__c != null AND SBQQ__RequiredBy__c IN :quoteLineRequiredByIds
        ];

        System.debug('Database siblings with SLH:' + siblingQuoteLinesWithSLH);

        Map<String, List<SBQQ__QuoteLine__c>> siblingMap = CPQ_Utils.getMapWithListFromSObjectListPropAny(siblingQuoteLinesWithSLH, 'SBQQ__RequiredBy__c');

        System.debug('siblingMap:' + siblingMap);

        for (SBQQ__QuoteLine__c quoteLine : quoteLines){
            List<SBQQ__QuoteLine__c> siblings = siblingMap.get(quoteLine.SBQQ__RequiredBy__c);
            if (siblings != null && !siblings.isEmpty()){
                SBQQ__QuoteLine__c updatedQuoteLine = new SBQQ__QuoteLine__c();
                updatedQuoteLine.Id = quoteLine.Id;
                updatedQuoteLine.ZVP_Sales_Line_Header__c = siblings.get(0).ZVP_Sales_Line_Header__c;
                quoteLinesToUpdate.add(updatedQuoteLine);
                //quoteLine.ZVP_Sales_Line_Header__c = siblings.get(0).ZVP_Sales_Line_Header__c;
                //quoteLinesToUpdate.add(quoteLine);
                addToprocessedSiblings(quoteLine);
            } else {
                quoteLinesNeedsSLHCreated.add(quoteLine);
            }
        }
    }  


    /**
     * @DEPRECATED 2.11.19
     * All code below is deprecated as part of versioning
     */


//    public static void addOrderProductToNtaSelections(List<OrderItem> orderProducts) {
//
//        Map<String, SObject> quoteLineIdToOp = CPQ_Utils.getMapByProp(orderProducts, 'SBQQ__QuoteLine__c');
//
//        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
//            SELECT Id, ZVP_Quote_Line__c, ZVP_Quote__c
//            FROM ZVP_Job_NTA_Selection__c
//            WHERE  ZVP_Quote_Line__c IN :quoteLineIdToOp.keySet()
//        ];
//
//        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
//
//            OrderItem orderItem = (OrderItem) quoteLineIdToOp.get(ntaSelection.ZVP_Quote_Line__c);
//
//            System.debug('orderItem: ' + orderItem);
//
//            ntaSelection.ZVP_Order_Product__c = orderItem.Id;
//            ntaSelection.ZVP_Order__c = orderItem.OrderId;
//
//        }
//
//        System.debug('Updating NTA selections: ' + ntaSelections);
//
//        update ntaSelections;
//
//    }

    // @DEPRECATED 2.11.19
//    public static void addAssetToNtaSelections(List<Asset> assets) {
//        System.debug('addAssetToNtaSelections() recs: ' + assets);
//
//        Map<String, SObject> quoteLineIdToAsset = CPQ_Utils.getMapByProp(assets, 'SBQQ__QuoteLine__c');
//
//        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
//            SELECT Id, ZVP_Quote_Line__c, ZVP_Quote__c, ZVP_Asset__c
//            FROM ZVP_Job_NTA_Selection__c
//            WHERE  ZVP_Quote_Line__c IN :quoteLineIdToAsset.keySet()
//            AND (ZVP_Asset__c = null OR ZVP_Contract__c = null)
//        ];
//
//        for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
//
//            Asset asset = (Asset) quoteLineIdToAsset.get(ntaSelection.ZVP_Quote_Line__c);
//
//            ntaSelection.ZVP_Asset__c = asset.Id;
//            ntaSelection.ZVP_Contract__c = asset.ZVP_Contract__c;
//
//        }
//
//        System.debug('Updating NTA selections: ' + ntaSelections);
//        if(ntaSelections.size() > 0) {
//            update ntaSelections;
//        }
//    }


    // @DEPRECATED 2.11.19
//    public static void deprecateDistOnAmendmentAsset(List<Asset> assets) {
//        System.debug('deprecateDistOnAmendmentAsset() recs: ' + assets);
//
//        Set<Id> assetIds = CPQ_Utils.getIdSetFromList(assets, 'SBQQ__RevisedAsset__c');
//
//        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
//            SELECT Id, ZVP_Account__c, ZVP_Asset__c, ZVP_Bundle_Quote_Line__c, ZVP_Contract__c, ZVP_Distribution_Type__c,
//                ZVP_Is_Deleted__c, ZVP_JobNTA__c, ZVP_Order_Product__c, ZVP_Order__c, ZVP_Quote_Line__c, ZVP_Quote__c, ZVP_Upsert_Id__c
//            FROM ZVP_Job_NTA_Selection__c
//            WHERE ZVP_Asset__c IN :assetIds
//        ];
//
//        if(ntaSelections.size() > 0) {
//            for(ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
//                ntaSelection.ZVP_Asset__c = null;
//                ntaSelection.ZVP_Contract__c = null;
//                ntaSelection.ZVP_Is_Deleted__c = true;
//            }
//
//            System.debug('deprecating nta selections ' + ntaSelections);
//
//            update ntaSelections;
//        }
//    }

//    public static void copyNonAmendedDistFromQuoteToContract(Set<Id> orderIds) {
//        System.debug('copyNonAmendedDistFromQuoteToContract() ids: ' + orderIds);
//        // query order with order products
//        // Query all quote lines, determine which quote lines had dist updates but were not ordered
//        // delete old dist records and insert new dist records with updates made
//        // retain: old quote line, old asset, etc.. (might need to query to get asset)
//
//        List<Order> orders = [
//            SELECT Id, SBQQ__Quote__c,
//                (SELECT Id, SBQQ__QuoteLine__c FROM OrderItems)
//            FROM Order
//            WHERE Id IN :orderIds
//        ];
//
//        Set<Id> quoteIds = CPQ_Utils.getIdSetFromList(orders, 'SBQQ__Quote__c');
//        Set<Id> quoteLineIds = new Set<Id>();
//        for(Order order : orders) {
//            for(OrderItem orderItem : order.orderItems) {
//                quoteLineIds.add(orderItem.SBQQ__QuoteLine__c);
//            }
//        }
//        List<SBQQ__QuoteLine__c> quoteLines = [
//            SELECT Id, SBQQ__UpgradedAsset__c,
//                SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__c, SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__c,
//                SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__RequiredBy__c, SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.ZVP_Distribution_Type__c,
//                SBQQ__UpgradedAsset__r.SBQQ__OrderProduct__c, SBQQ__UpgradedAsset__r.SBQQ__OrderProduct__r.OrderId, SBQQ__UpgradedAsset__r.SBQQ__QuoteLine__c,
//                SBQQ__UpgradedAsset__r.ZVP_Contract__c,
//            (SELECT Id, Name, ZVP_Account__c, ZVP_Asset__c, ZVP_Bundle_Quote_Line__c, ZVP_Contract__c,
//                    ZVP_Distribution_Type__c, ZVP_Is_Deleted__c, ZVP_JobNTA__c, ZVP_Order_Product__c, ZVP_Order__c,
//                    ZVP_Quote_Line__c, ZVP_Quote__c, ZVP_Upsert_Id__c
//                FROM Job_NTA_Selections__r)
//            FROM SBQQ__QuoteLine__c
//            WHERE SBQQ__Quote__c IN :quoteIds // get all quote lines for quote
//            AND Id NOT IN :quoteLineIds // that were not ordered
//            AND SBQQ__UpgradedAsset__c != null // and is an amended quote line
//            AND ZVP_Has_NTA_Update__c = true // and have dist update
//            AND ZVP_Distribution_Type__c != null // and are a dist eligible line (local/outbound)
//        ];
//
//        System.debug('Quote lines that need queue update: ' + quoteLines);
//
//        if(quoteLines.size() > 0) {
//            List<ZVP_Job_NTA_Selection__c> ntaSelectionsToCreate = new List<ZVP_Job_NTA_Selection__c>();
//            Set<Id> assetIdsToDeleteNtaSelections = new Set<Id>();
//            Set<Id> orderItemsThatNeedUpdateQueueRec = new Set<Id>();
//
//            for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
//                for(ZVP_Job_NTA_Selection__c ntaSelection : quoteLine.Job_NTA_Selections__r) {
//
//                    ZVP_Job_NTA_Selection__c clonedNtaSelection = ntaSelection.clone();
//
//                    clonedNtaSelection.ZVP_Contract__c = quoteLine.SBQQ__UpgradedAsset__r.ZVP_Contract__c;
//                    clonedNtaSelection.ZVP_Asset__c = quoteLine.SBQQ__UpgradedAsset__c;
//                    clonedNtaSelection.ZVP_Order__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__OrderProduct__r.OrderId;
//                    clonedNtaSelection.ZVP_Order_Product__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__OrderProduct__c;
//                    clonedNtaSelection.ZVP_Quote__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__Quote__c;
//                    clonedNtaSelection.ZVP_Quote_Line__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__c;
//                    clonedNtaSelection.ZVP_Bundle_Quote_Line__c = quoteLine.SBQQ__UpgradedAsset__r.SBQQ__LatestQuoteLine__r.SBQQ__RequiredBy__c;
//
//                    System.debug('clonedNtaSelection: ' + clonedNtaSelection);
//
//                    assetIdsToDeleteNtaSelections.add(clonedNtaSelection.ZVP_Asset__c);
//                    ntaSelectionsToCreate.add(clonedNtaSelection);
//                    orderItemsThatNeedUpdateQueueRec.add(clonedNtaSelection.ZVP_Order_Product__c);
//                }
//            }
//
//            System.debug('assetIdsToDeleteNtaSelections: ' + assetIdsToDeleteNtaSelections);
//            System.debug('ntaSelectionsToCreate: ' + ntaSelectionsToCreate);
//            System.debug('orderItemsThatNeedUpdateQueueRec: ' + orderItemsThatNeedUpdateQueueRec);
//
//            System.debug('Deleting NTA selections that belonged to original asset - ' + assetIdsToDeleteNtaSelections);
//            delete [SELECT Id FROM ZVP_Job_NTA_Selection__c WHERE ZVP_Asset__c IN :assetIdsToDeleteNtaSelections];
//
//            System.debug('Inserting new nta selections on original asset - ' + ntaSelectionsToCreate);
//            insert ntaSelectionsToCreate;
//
//            CPQ_OrderIntegrationHelper.addDistUpdateToQueue(orderItemsThatNeedUpdateQueueRec);
//
//        }
//    }

}