public class bkjobLoadDistFromFile implements Database.Batchable<SObject> {
    Map<String,Map<String,List<ZVP_JobNTA__c>>> mapLineVerJobNTAs = new Map<String,Map<String,List<ZVP_JobNTA__c>>>();
    Id QuoteId ;
    Boolean removeDistBeforeLoad;
    // Constructor to initialize the list
    public bkjobLoadDistFromFile(Id QtId, 
                                    Boolean removeDistBeforeLoad,
                                    Map<String,Map<String,List<ZVP_JobNTA__c>>> mapLineVerJobNTAs) {
        this.mapLineVerJobNTAs = mapLineVerJobNTAs;
        this.QuoteId = QtId;
        this.removeDistBeforeLoad = removeDistBeforeLoad;
    }

    // Start method
    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator([select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c, 
                SBQQ__StartDate__c,SBQQ__ProductFamily__c,  ZVP_Sales_Line_Header__c , 
                SBQQ__ListPrice__c, SBQQ__Quantity__c  
            from SBQQ__QuoteLine__c where SBQQ__Quote__c = :QuoteId
            and ZVP_Line_Needs_Sales_Line_Header__c = true 
            and SBQQ__ProductFamily__c like '%Print']); // Placeholder query
    }

    // Execute method
    public void execute(Database.BatchableContext BC, List<SBQQ__QuoteLine__c> lstQl) {

        String bundleNum = lstQl[0].SBQQ__Number__c.format();
        Map<String,List<ZVP_JobNTA__c>> mapVerJobNTAs = mapLineVerJobNTAs.get(bundleNum);
        if ( mapVerJobNTAs == null) return;     // No Dist for this Bundle


        loadDistributionNow(QuoteId, lstQl[0], mapVerJobNTAs , removeDistBeforeLoad );

        Util.wait(10000);       // Wait 10 Seconds Between Each Bundle So CPQ Calc Did not Fail


    }
    public Static void loadDistributionNow(Id QuoteId , SBQQ__QuoteLine__c QlBundle, Map<String,List<ZVP_JobNTA__c>> mapVerJobNTAs , Boolean removeDistBeforeLoad){

        system.debug('QuoteId:' + QuoteId);
        SBQQ__Quote__c quote = (SBQQ__Quote__c) (CPQ_Utils.queryAllSObjectFields('SBQQ__Quote__c','', 'WHERE Id = \'' + QuoteId + '\'')[0]);


        String bundleNum = QlBundle.SBQQ__Number__c.format();
        system.debug('bundleNum:' + bundleNum);
        system.debug('mapLineVerJobNTAs:' + JSON.serialize(mapVerJobNTAs));

        Id quoteBundleLineId =  QlBundle.Id;
        List<SBQQ__QuoteLine__c> lstQlAll = CPQ_NTALightningController.getQuoteLinesSLH(quoteBundleLineId);     // get QL and Create SLH If not found

        Id slhId = QlBundle.ZVP_Sales_Line_Header__c;
        SBQQ__QuoteLine__c bundleQuoteLine = (SBQQ__QuoteLine__c) (CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c','', 'WHERE Id = \'' + quoteBundleLineId + '\'')[0]);
 
        List<Sobject> locLines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c','', 'WHERE ZVP_Distribution_Type__c = \'Local\' and SBQQ__RequiredBy__c = \'' + bundleQuoteLine.id + '\' ');
        SBQQ__QuoteLine__c localQuoteLine = null ;
        if ( locLines.size() > 0 ) 
            localQuoteLine = (SBQQ__QuoteLine__c) (locLines[0]);
        
        list<Sobject> outboundLines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c','', 'WHERE ZVP_Distribution_Type__c = \'Outbound\' and SBQQ__RequiredBy__c = \'' + bundleQuoteLine.id + '\' ');
        SBQQ__QuoteLine__c outboundQuoteLine = null;
        if ( outboundLines.size() > 0)
            outboundQuoteLine = (SBQQ__QuoteLine__c) (outboundLines[0]);
            
        ZVP_Sales_Line_Header__c salesLineHeader = (ZVP_Sales_Line_Header__c) (CPQ_Utils.queryAllSObjectFields('ZVP_Sales_Line_Header__c','', 'WHERE Id = \'' + bundleQuoteLine.ZVP_Sales_Line_Header__c + '\'')[0]);



        // So far No Errors in Data file , so Now Try to Process the Data 
        CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();

        payload.recordId = QuoteId;
        payLoad.sObjectName = 'sbqq__quote__c';
        payload.bundleQuoteLine = bundleQuoteLine;
        payload.localQuoteLine = localQuoteLine;
        payload.outboundQuoteLine = outboundQuoteLine;

        if ( localQuoteLine != null)    payload.localLinePrintQty = 0;
        if ( outboundQuoteLine != null )  payload.outboundLinePrintQty = 0;

        payload.pushQueueUpdate = false;    // Draft QT will Not Send to Queue
        payload.origSalesLineHeader = salesLineHeader;
        payload.currentSalesLineHeader = salesLineHeader;
        //payload.currentSalesLineHeader = salesLineHeader.clone(true, true);
        payload.sObjectName = 'SBQQ__Quote__c';
        payload.versionsIdsToDelete = new List<Id>{};
        payload.ntaSelectionUpsertIdsToDelete = new List<Id>();
        payload.versionAndNtas = new List<CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem>();


        // Remove Old Dist If Requested
        if ( removeDistBeforeLoad ){
            
            for ( ZVP_Distribution_Version__c dv: [select Id from ZVP_Distribution_Version__c where ZVP_Sales_Line_Header__c = :slhId]){
                payload.versionsIdsToDelete.add(dv.id);
            }
            for ( ZVP_Job_NTA_Selection__c jns: [select Id from ZVP_Job_NTA_Selection__c where ZVP_Sales_Line_Header__c = :slhId]){
                payload.ntaSelectionUpsertIdsToDelete.add(jns.id);
            }
        }
        // Read all Dist by Dist Vers with all NTAs
        Map<String, ZVP_Distribution_Version__c> dvmap = new Map<String, ZVP_Distribution_Version__c>();
        for ( ZVP_Distribution_Version__c dv: [select Id, ZVP_Sales_Line_Header__c,ZVP_Pending_Short_Name__c, Name, 
            (select id, Name, ZVP_JobNTA__c,   ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Upsert_Id__c, ZVP_NTA_Ownership__c
                    from Job_NTA_Selections__r ) 
        from ZVP_Distribution_Version__c where ZVP_Sales_Line_Header__c = :slhId]){
            dvmap.put(dv.ZVP_Pending_Short_Name__c, dv);
        }

        // Add Versions and Cooresponding NTAs
        for ( String verNameKey: mapVerJobNTAs.keySet()){
            CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem payloadItem = new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();


        string verName = verNameKey.split('-')[1];      // Key is Bunlde Line - Version Name

        ZVP_Distribution_Version__c dvold = dvmap.get(verName); // Find Dist Ver by Short Name
        List<ZVP_Job_NTA_Selection__c> oldJNs = new List<ZVP_Job_NTA_Selection__c>();
        Map<Id, ZVP_Job_NTA_Selection__c> oldJNmap = new Map<Id, ZVP_Job_NTA_Selection__c>();

        if ( dvold == null){    // No Old Version for this Short Name
            payloadItem.versionToUpsert = new ZVP_Distribution_Version__c(
                ZVP_Pending_Short_Name__c = verName,
                ZVP_Pending_Add__c = false, 
                ZVP_Pending_Delete__c = false, 
                ZVP_Pending_Bulk_Quantity__c = 0,
                ZVP_Pending_Supplements_Quantity__c = 0
            );
        }
        else {
            payloadItem.versionToUpsert = dvold;
            oldJNs = dvold.Job_NTA_Selections__r;
            if ( oldJNs <> null) {
                for (ZVP_Job_NTA_Selection__c jnold: oldJNs){
                    oldJNmap.put(jnold.ZVP_JobNTA__c, jnold); 
                }
            }
            
        }
        List<ZVP_JobNTA__c> lstjn = mapVerJobNTAs.get(verNameKey);
        // Add NTAs under Each Version
        List<ZVP_Job_NTA_Selection__c> newJNs = new List<ZVP_Job_NTA_Selection__c>();

        for (ZVP_JobNTA__c jn: lstjn  ){
            ZVP_Job_NTA_Selection__c newNtaSelection = New ZVP_Job_NTA_Selection__c( );

            ZVP_Job_NTA_Selection__c jno = oldJNmap.get(jn.id); // Find Old Job NTA Record within Version
            
            if ( jno == null || removeDistBeforeLoad ){
                newNtaSelection.ZVP_JobNTA__c = jn.id ;
                newNtaSelection.ZVP_Distribution_Version__c = null ;
            }
            else {  // Not Delete Old , so Use Same Record
                newNtaSelection = jno;
            }

            // For Multi-Client Dist, Add Current Quote Account as Ownership to NTA
            if ( salesLineHeader.ZVP_Multi_Client_Flag__c){
                if ( newNtaSelection.ZVP_NTA_Ownership__c == null)
                    newNtaSelection.ZVP_NTA_Ownership__c = quote.SBQQ__Account__c;
                else if ( ! newNtaSelection.ZVP_NTA_Ownership__c.contains(quote.SBQQ__Account__c) ){
                    newNtaSelection.ZVP_NTA_Ownership__c = newNtaSelection.ZVP_NTA_Ownership__c + ';' + quote.SBQQ__Account__c;
                }

            } // MC
            // Find the Loc/Out Qty and and Find Dist Dates
            if ( payload.earliestDate == null || payload.earliestDate > jn.ZVP_Job__r.ZVP_MailDate__c)
                        payload.earliestDate = jn.ZVP_Job__r.ZVP_MailDate__c;
            if ( payload.latestDate == null || payload.latestDate < jn.ZVP_Job__r.ZVP_MailDate__c)
                        payload.latestDate = jn.ZVP_Job__r.ZVP_MailDate__c;

            if ( localQuoteLine != null && quote.ZVP_Franchise_Account_Number__c == jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber ){
                payload.localLinePrintQty += jn.ZVP_NTA_Qty__c;
            if ( payload.earliestLocalDate == null || payload.earliestLocalDate > jn.ZVP_Job__r.ZVP_MailDate__c)
                    payload.earliestLocalDate = jn.ZVP_Job__r.ZVP_MailDate__c;

            }

            if ( outboundQuoteLine != null && quote.ZVP_Franchise_Account_Number__c != jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber ){
                payload.outboundLinePrintQty += jn.ZVP_NTA_Qty__c;
            if ( payload.earliestOutboundDate == null || payload.earliestOutboundDate > jn.ZVP_Job__r.ZVP_MailDate__c)
                payload.earliestOutboundDate = jn.ZVP_Job__r.ZVP_MailDate__c;
            }

            newJNs.add(newNtaSelection);
        }


        payloadItem.ntaSelectionsToUpsert = newJNs;

        payload.versionAndNtas.add(payloadItem);
        }   // Vers

        try {
            
            CPQ_NTALightningController.saveNTASelectionsSLH(JSON.serialize(payload));

        } catch(Exception ex) {
            system.debug('Upload Distribution Faield: ' + ex.getMessage() );
            
            Util.sendMail(UserInfo.getUserEmail(), 'Upload Distribution Failed:  ' + quote.Name + ' Bundle Line:' + bundleNum,
                ex.getMessage());
        } 
            
    }
    // Finish method
    public void finish(Database.BatchableContext BC) {
        System.debug('Batch Completed');
    }
}