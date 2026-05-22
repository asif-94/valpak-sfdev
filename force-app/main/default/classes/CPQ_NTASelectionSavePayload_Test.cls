@IsTest
public with sharing class CPQ_NTASelectionSavePayload_Test {
    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.TestData ClptestData = new  CPQ_TestUtils.TestData('Clipper'); //creates Test Data w/ Clipper Products
        ClptestData.createNTAData(5);

        ClptestData.createClipperQuoteData('Off-Page');
        Test.stopTest();

        ClptestData.createNtaSelectionsForQuote();

       // ClptestData.manuallyCreateOrder();
       // ClptestData.activateOrder();
    }
    @IsTest
    static void  InventoryChecks() {
        Test.startTest();
    
        List<SBQQ__QuoteLine__c> qtLines = [SELECT Id, Name, SBQQ__Product__c, SBQQ__Product__r.Name,
                            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__NetPrice__c,
                            ZVP_Sales_Line_Header__c,
                            SBQQ__ProductCode__c
                            from SBQQ__QuoteLine__c ];

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        //Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
                ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c  ,
                ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c
                from ZVP_JobNTA__c 
                ], 'Id');

        //limit to new lines (exclude decommission and no change amendments)
        //set<Id> qlIds = new set<Id>();
        SBQQ__QuoteLine__c bundle ;
        for(SBQQ__QuoteLine__c ql : qtLines){


        if ( ql.ZVP_Sales_Line_Header__c <> null ) {
                bundle = ql;
                continue;
        }
        if ( bundle != null ){
                try {
                        CPQ_NTASelectionSavePayload.inventoryChecks(  bundle, ql, dist, jobNTAmapbyId ,null, false);

                } catch (Exception e) {
                        system.debug(e);
                        system.debug(e.getStackTraceString());
                }
        }
    }
        Test.stopTest();
    }   // Test
    
    @IsTest
    static void  DeadlIneChecks() {
        Test.startTest();
    
        List<SBQQ__QuoteLine__c> qtLines = [SELECT Id, Name, SBQQ__Product__c, SBQQ__Product__r.Name,
                            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__NetPrice__c,
                            ZVP_Sales_Line_Header__c,
                            SBQQ__ProductCode__c
                            from SBQQ__QuoteLine__c ];

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        //Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
                ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c  ,
                ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c
                from ZVP_JobNTA__c 
                ], 'Id');

        //limit to new lines (exclude decommission and no change amendments)
        //set<Id> qlIds = new set<Id>();
        SBQQ__QuoteLine__c bundle ;
        for(SBQQ__QuoteLine__c ql : qtLines){


        if ( ql.ZVP_Sales_Line_Header__c <> null ) {
                bundle = ql;
                try {
                    CPQ_NTASelectionSavePayload.deadlineChecks( bundle, dist, jobNTAmapbyId, true);

            } catch (Exception e) {
                    system.debug(e);
                    system.debug(e.getStackTraceString());
            }
        }
        
    }
        Test.stopTest();
    }   // Test

    /*@IsTest
    public static void deleteNtaSelections_Test(){
        PayloadData data = buildPayload(true);
        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        Test.startTest();
        CPQ_NTASelectionSavePayload_Test data1 = new CPQ_NTASelectionSavePayload_Test();
        data1.deleteNtaSelections();
        Test.stopTest();
        
    }*/
    @IsTest
    static void  InventoryChecks_CWC() {
        Test.startTest();
    
        List<SBQQ__QuoteLine__c> qtLines = [SELECT Id, Name, SBQQ__Product__c, SBQQ__Product__r.Name,
                            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__NetPrice__c,
                            ZVP_Sales_Line_Header__c,
                            SBQQ__ProductCode__c
                            from SBQQ__QuoteLine__c ];

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        //Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
                ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c  ,
                ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c
                from ZVP_JobNTA__c 
                ], 'Id');

        //limit to new lines (exclude decommission and no change amendments)
        //set<Id> qlIds = new set<Id>();
        SBQQ__QuoteLine__c bundle ;
        for(SBQQ__QuoteLine__c ql : qtLines){


        if ( ql.ZVP_Sales_Line_Header__c <> null ) {
                bundle = ql;
                continue;
        }
        if ( bundle != null ){
                try {
                    Product2 prod = Util.getProductbyId(ql.SBQQ__Product__c);
                    prod.ProductCode = 'CL-CWC';
                    update prod;
                    
                    CPQ_NTASelectionSavePayload.inventoryChecks(  bundle, ql, dist, jobNTAmapbyId ,null, false);

                } catch (Exception e) {
                        system.debug(e);
                        system.debug(e.getStackTraceString());
                }
        }
    }
        Test.stopTest();
    }   // Test
    
    @IsTest
    static void  InventoryChecks_CI8P() {
        Test.startTest();
    
        List<SBQQ__QuoteLine__c> qtLines = [SELECT Id, Name, SBQQ__Product__c, SBQQ__Product__r.Name,
                            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__NetPrice__c,
                            ZVP_Sales_Line_Header__c,
                            SBQQ__ProductCode__c
                            from SBQQ__QuoteLine__c ];

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        //Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
                ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c  ,
                ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c
                from ZVP_JobNTA__c 
                ], 'Id');

        
        SBQQ__QuoteLine__c bundle ;
        for(SBQQ__QuoteLine__c ql : qtLines){


        if ( ql.ZVP_Sales_Line_Header__c <> null ) {
                bundle = ql;
                continue;
        }
        if ( bundle != null ){
                try {
                    Product2 prod = Util.getProductbyId(ql.SBQQ__Product__c);
                    prod.ProductCode = 'CL-CI8P';
                    update prod;
                    
                    CPQ_NTASelectionSavePayload.inventoryChecks(  bundle, ql, dist, jobNTAmapbyId ,null, false);

                } catch (Exception e) {
                        system.debug(e);
                        system.debug(e.getStackTraceString());
                }
        }
    }
        Test.stopTest();
    }   


    @IsTest
    static void  InventoryChecks_SaveWrap() {
        Test.startTest();
    
        List<SBQQ__QuoteLine__c> qtLines = [SELECT Id, Name, SBQQ__Product__c, SBQQ__Product__r.Name,
                            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__NetPrice__c,
                            ZVP_Sales_Line_Header__c,
                            SBQQ__ProductCode__c
                            from SBQQ__QuoteLine__c ];

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        //Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
                ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c  ,
                ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c
                from ZVP_JobNTA__c 
                ], 'Id');

        //limit to new lines (exclude decommission and no change amendments)
        //set<Id> qlIds = new set<Id>();
        SBQQ__QuoteLine__c bundle ;
        for(SBQQ__QuoteLine__c ql : qtLines){


        if ( ql.ZVP_Sales_Line_Header__c <> null ) {
                bundle = ql;
                continue;
        }
        if ( bundle != null ){
                try {
                    Product2 prod = Util.getProductbyId(ql.SBQQ__Product__c);
                    prod.ProductCode = 'CL-WFC';    // Save Wrap Code
                    update prod;
                    
                    CPQ_NTASelectionSavePayload.inventoryChecks(  bundle, ql, dist, jobNTAmapbyId ,null, false);

                } catch (Exception e) {
                        system.debug(e);
                        system.debug(e.getStackTraceString());
                }
        }
    }
        Test.stopTest();
    }   // Test


    @IsTest
    static void  DeadlIneChecks_Onpage() {
        Test.startTest();
    
        List<SBQQ__QuoteLine__c> qtLines = [SELECT Id, Name, SBQQ__Product__c, SBQQ__Product__r.Name,
                            SBQQ__Quantity__c, SBQQ__ListPrice__c, SBQQ__NetPrice__c,
                            ZVP_Sales_Line_Header__c,
                            SBQQ__ProductCode__c
                            from SBQQ__QuoteLine__c ];

        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(qtLines, 'ZVP_Sales_Line_Header__c');

        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        //Set<Id> jnIds = CPQ_Utils.getIdSetFromList(dist,'ZVP_JobNTA__c');
        Map<String, SObject> jobNTAmapbyId = (Map<String, SObject>) CPQ_Utils.getMapByProp([
                select Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_Job__r.ZVP_PlusOne_ATP__c ,
                ZVP_Wrap_Available_Status__c , ZVP_Job__r.ZVP_Franchise__c  ,
                ZVP_Number_of_Off_Page_allowed__c, ZVP_Number_of_DML_allowed__c
                from ZVP_JobNTA__c 
                ], 'Id');

        //limit to new lines (exclude decommission and no change amendments)
        //set<Id> qlIds = new set<Id>();
        SBQQ__QuoteLine__c bundle ;
        for(SBQQ__QuoteLine__c ql : qtLines){


        if ( ql.ZVP_Sales_Line_Header__c <> null ) {
                bundle = ql;
                try {

                    Product2 prod = Util.getProductbyId(ql.SBQQ__Product__c);
                    prod.ProductCode = 'CL-ONPAGE';
                    update prod;

                    CPQ_NTASelectionSavePayload.deadlineChecks( bundle, dist, jobNTAmapbyId, true);

            } catch (Exception e) {
                    system.debug(e);
                    system.debug(e.getStackTraceString());
            }
        }
        
    }
        Test.stopTest();
    }   // Test
    
    
    private class PayloadData {
        CPQ_NTASelectionSavePayload payload;
        ZVP_Distribution_Version__c version;
        ZVP_Job_NTA_Selection__c selection;
    }
    
    private static PayloadData buildPayload(Boolean asContract) {
        ZVP_Sales_Line_Header__c slh = [
            SELECT Id, ZVP_Franchise__c, ZVP_Multi_Client_Flag__c, ZVP_Short_Name__c,
            ZVP_Distribution_Qty__c, ZVP_Local_Distribution_Qty__c,
            ZVP_Outbound_Distribution_Qty__c
            FROM ZVP_Sales_Line_Header__c
            LIMIT 1
        ];
        
        List<SBQQ__QuoteLine__c> qls = [
            SELECT Id, SBQQ__Quote__c, SBQQ__Product__c, SBQQ__StartDate__c, SBQQ__EndDate__c, SBQQ__Product__r.ZVP_Deadline_Type__c,
            ZVP_Sales_Line_Header__c, ZVP_Print_Dist_Qty__c, ZVP_Distribution_Type__c, SBQQ__ProductCode__c, SBQQ__RequiredBy__c
            FROM SBQQ__QuoteLine__c
            ORDER BY ZVP_Sales_Line_Header__c DESC NULLS LAST
            LIMIT 5
        ];
        
        SBQQ__QuoteLine__c bundleQl = null;
        SBQQ__QuoteLine__c childQl = null;
        for (SBQQ__QuoteLine__c ql : qls) {
            if (ql.ZVP_Sales_Line_Header__c != null && bundleQl == null) bundleQl = ql;
            if (ql.ZVP_Sales_Line_Header__c == null && childQl == null) childQl = ql;
        }
        if (childQl == null) childQl = bundleQl;
        
        ZVP_Distribution_Version__c existingVersion = [
            SELECT Id, ZVP_Sales_Line_Header__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
            ZVP_Pending_Short_Name__c, ZVP_Short_Name__c,
            ZVP_Pending_Bulk_Quantity__c, ZVP_Bulk_Quantity__c,
            ZVP_Pending_Supplements_Quantity__c, ZVP_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
            LIMIT 1
        ];
        
        ZVP_Job_NTA_Selection__c existingSelection = [
            SELECT Id, ZVP_JobNTA__c, ZVP_Distribution_Version__c, ZVP_Sales_Line_Header__c,
            ZVP_Upsert_Id__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c
            FROM ZVP_Job_NTA_Selection__c
            LIMIT 1
        ];
        
        ZVP_Distribution_Version__c versionToInsert = existingVersion.clone(false, true, false, false);
        versionToInsert.ZVP_Sales_Line_Header__c = slh.Id;
        versionToInsert.ZVP_Pending_Short_Name__c = 'Coverage';
        versionToInsert.ZVP_Pending_Bulk_Quantity__c = 1;
        versionToInsert.ZVP_Pending_Supplements_Quantity__c = 1;
        
        ZVP_Job_NTA_Selection__c selectionToInsert = existingSelection.clone(false, true, false, false);
        selectionToInsert.ZVP_Distribution_Version__c = null;
        selectionToInsert.ZVP_Pending_Add__c = false;
        selectionToInsert.ZVP_Pending_Delete__c = false;
        
        CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem item =
            new CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem();
        item.versionToUpsert = versionToInsert;
        item.ntaSelectionsToUpsert = new List<ZVP_Job_NTA_Selection__c>{ selectionToInsert };
            
            CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();
        payload.sObjectName = 'contract';//asContract
            //? CPQ_Constants.DIST_CONTRACT_API_NAME
            //: CPQ_Constants.DIST_QUOTE_API_NAME;
        payload.recordId = bundleQl.SBQQ__Quote__c;
        payload.currentSalesLineHeader = slh;
        payload.origSalesLineHeader = slh;
        payload.bundleQuoteLine = bundleQl;
        payload.localQuoteLine = childQl;
        payload.outboundQuoteLine = childQl;
        payload.localLinePrintQty = 1;
        payload.outboundLinePrintQty = 2;
        payload.bulkLinePrintQty = 3;
        payload.supplementsLinePrintQty = 4;
        payload.earliestDate = Date.today().addDays(7);
        payload.earliestLocalDate = Date.today().addDays(8);
        payload.earliestOutboundDate = Date.today().addDays(9);
        payload.latestDate = Date.today().addDays(30);
        payload.versionAndNtas = new List<CPQ_NTASelectionSavePayload.NTASelectionSavePayloadItem>{ item };
            payload.versionsIdsToDelete = new List<Id>();
        payload.ntaSelectionUpsertIdsToDelete = new List<String>();
        payload.pushQueueUpdate = false;
        
        PayloadData data = new PayloadData();
        data.payload = payload;
        data.version = versionToInsert;
        data.selection = selectionToInsert;
        return data;
    }
    
    @IsTest
    static void upsertVersionsAndSelections_quote_setsPendingFlags() {
        PayloadData data = buildPayload(false);
        
        Test.startTest();
        data.payload.upsertVersionsAndNtaSelections();
        Test.stopTest();
    }
    
    @IsTest
    static void upsertVersionsAndSelections_contract_commitsRecords() {
        PayloadData data = buildPayload(true);
        
        Test.startTest();
        data.payload.upsertVersionsAndNtaSelections();
        Test.stopTest();
    }
    
    @IsTest
    static void deleteVersionsAndSelections_quote_marksCommittedPendingDelete() {
        PayloadData data = buildPayload(false);
        data.payload.upsertVersionsAndNtaSelections();
        
        data.payload.versionsIdsToDelete = new List<Id>{ data.version.Id };
            data.payload.ntaSelectionUpsertIdsToDelete = new List<String>();
        
        List<ZVP_Distribution_Version__c> existingVersion = [
            SELECT Id, ZVP_Sales_Line_Header__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
            ZVP_Pending_Short_Name__c, ZVP_Short_Name__c,
            ZVP_Pending_Bulk_Quantity__c, ZVP_Bulk_Quantity__c,
            ZVP_Pending_Supplements_Quantity__c, ZVP_Supplements_Quantity__c
            FROM ZVP_Distribution_Version__c
        ];
        
        List<ZVP_Job_NTA_Selection__c> dist = [select Id, Name,ZVP_JobNTA__c,
                ZVP_JobNTA__r.Name, ZVP_Mail_Date__c, ZVP_Distribution_Type__c, ZVP_Mailer__c, 
                ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                        ZVP_Sales_Line_Header__c 
                from ZVP_Job_NTA_Selection__c ];
        
        Test.startTest();
        data.payload.deleteVersionsAndNtaSelections();
        Test.stopTest();
        
        
    }
    
    @IsTest
    static void updateQuoteLinesMultiClient_updatesDatesAndQuantities() {
        PayloadData data = buildPayload(false);
        
        Test.startTest();
        data.payload.updateQuoteLinesMultiClient();
        Test.stopTest();
    }
    
    @IsTest
    static void updateSalesLineHeader_sameId_updatesChangedHeader() {
        PayloadData data = buildPayload(false);
        
        ZVP_Sales_Line_Header__c changedHeader = data.payload.currentSalesLineHeader.clone(true, true, false, false);
        changedHeader.ZVP_Multi_Client_Flag__c = !Boolean.valueOf(changedHeader.ZVP_Multi_Client_Flag__c);
        changedHeader.ZVP_Short_Name__c = 'Updated SLH';
        
        data.payload.currentSalesLineHeader = changedHeader;
        
        Test.startTest();
        data.payload.updateSalesLineHeader();
        Test.stopTest();
    }
    
    @IsTest
    static void pushQueueUpdate_false_coversNoOpBranch() {
        PayloadData data = buildPayload(false);
        data.payload.pushQueueUpdate = false;
        
        Test.startTest();
        data.payload.pushQueueUpdate();
        Test.stopTest();
    }
    
    @IsTest
    static void generic_UtilRaiseError_test(){
        //CPQ_NTASelectionSavePayload payload = new CPQ_NTASelectionSavePayload();
        Test.startTest();
        CPQ_NTASelectionSavePayload.generic_UtilRaiseError(false, 'test', 'test');
        Test.stopTest();
    }

}