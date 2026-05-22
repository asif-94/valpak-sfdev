/*
This is Reset Serice Class to Post the Launch Order Finalize and All the Process Code of Launch Order
Adi Kantipudi

History:
SP190 - Created to Process the Launch Order API Request and Initialize the Data and Process QT/Lines/Dist
SP191 - Convert Lead to Account and Proceed to the Launch Order Process
 */


@RestResource(urlMapping='/LaunchOrder/*')
global  class  sfRest_LaunchOrder {
    // global sfRest_LaunchOrder() {

    // }
//------------------------------------------------------------------------------//
    @HttpPost
    global static id finalized(String launchid) {
        system.debug('finalized:'  + launchid);
        // Launch Order Finalized, so Call Launch Order Service to Read the Data
        if ( launchid == null){
            Util.ForceRaiseError('Input launchid missing for Finalize');
        }
        // get_launchOrder(launchid);
        ZVP_Launch_Campaign__c  exo;
        List<ZVP_Launch_Campaign__c> lstexo =  [ select id, Name, ZVP_Franchise__c,
                ZVP_Process_Status__c, ZVP_TaskId__c
        from ZVP_Launch_Campaign__c
        where ZVP_LaunchId__c = :launchid Limit 1];
        if (lstexo.size() > 0)  exo = lstexo[0];
// Store the Data and Assign to Home Office, if No Lauch Request Found
        if ( exo == null){
            exo = new ZVP_Launch_Campaign__c();     // Create a New Record
            exo.ZVP_LaunchId__c = launchid;
            exo.ZVP_Franchise__c = Util.getFranbyExtId('3920').id;  // Home Office
        }

        exo.ZVP_Process_Status__c = 'Finalized';
        //if ( exo.ZVP_Franchise__c == null )
        //    exo.ZVP_Franchise__c = Util.getFranbyExtId('3920').id;  // Home Office

 // Close Task up on Finalize
        if( exo.ZVP_TaskId__c <> null ) {
            Task t = [ Select id, status from Task where id = :exo.ZVP_TaskId__c];
            t.status = 'Completed';
            update t;
        }


        upsert exo;

        return exo.id;
    }

    //------------------------------------------------------------------------------//

    @InvocableMethod(label='External Order Request Process Invoke')
    global static void ExternalOrderRequestProcess(List<ID> ids) {
        // Now Call Queueable Class to Process Next Step , so it will Async Process
        try{
            if(Limits.getQueueableJobs() >= 1){
                ExternalOrderRequestProcess_Future(ids);
                system.debug('Already have Quable' + Limits.getQueueableJobs());
            }
            else {
                ID jobID = System.enqueueJob(new LaunchOrderQuauableProcess(ids));
                System.debug('jobID'+jobID);
            }

        }catch(Exception e){
            Util.sendMail('salesforceCRM@valpak.com', 'Lauch Quauable Call Fail - ' + ids[0],
                    'Lauch Quauable Call Fail. Please See in Setup->Apex Jobs for More Info.' + '\n' +
                        'Change Lauch Campaign Process Status to Re-Process.');
        }


    }       // End of Invoke

    @future
    global static void ExternalOrderRequestProcess_Future(List<ID> ids) {

        ID jobID = System.enqueueJob(new LaunchOrderQuauableProcess(ids));
        System.debug('jobID Future Call'+jobID);

    }

    global static void ExternalOrder_Process_steps(List<ID> ids) {
        List<ZVP_Launch_Campaign__c> lstExo =  [SELECT Id, Name,ZVP_LaunchId__c,
                ZVP_Franchise_Number__c, ZVP_Franchise__c,
                ZVP_Distribution__c, ZVP_Campaign_Details__c, ZVP_Campaign_Name__c,
                ZVP_Lead__c, ZVP_Lead__r.OwnerId,
                ZVP_Account__c, ZVP_Process_Status__c, ZVP_Message_Text__c,
                ZVP_Material__c, ZVP_Quote__c,ZVP_NTA_Cost__c,
                ZVP_Total_House_Hold__c, ZVP_TaskId__c
        FROM ZVP_Launch_Campaign__c WHERE Id in :ids ];
        for (ZVP_Launch_Campaign__c exo : lstExo) {
            system.debug('Process Start Before:' + exo.ZVP_Process_Status__c);
            switch on exo.ZVP_Process_Status__c {
                when 'Pending' {

                }
                when 'Finalized' {
                    Process_get_ExterOrderData(exo);
                }
                when 'Initialized' {
                    Process_Validate_ExternalOrder_Data(exo);
                }
                when 'Validated' {
                    Process_Create_Quote_Header(exo);
                }
                when 'Quote Header' {
                    Process_QuoteLines(exo);
                }
                when 'Quote Lines' {

                    Process_DistributionData(exo);                      // At the End Call QT Calc in Future Call
                }
                when 'Distribution' {

                    if ( !Test.isRunningTest() )
                        Util.wait(10000);       // 10 Seconds Wait before Approval Req, so CPQ Calc Finish
                    process_call_qt_Calculate(exo.ZVP_Quote__c);

                    exo.ZVP_Process_Status__c = 'Completed';
                    update exo;

                }

                when 'Business Error' {
                    Process_error(exo);
                }
                when 'Error' {
                    Process_error(exo);
                }
                when else {		  // default block, optional

                }
            }       // Switch
            system.debug('Process Start After:' + exo.ZVP_Process_Status__c);
        }   // for Each Order

    }       // End of Invoke


//------------------------------------------------------------------------------//
    global static void Process_get_ExterOrderData (ZVP_Launch_Campaign__c exo){

        // Get the Launch Order and Save the Results
        String jsonDataRet;
        system.debug('Start Retrive Launch Order:' + exo);
        try{
            Http h = new Http();
            HttpRequest req = new HttpRequest();

            string CallUrl = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_URL__c) +
                    '/api/ads/launch?launchid=' + exo.ZVP_LaunchId__c;

            req.setEndpoint(CallUrl);
            req.setMethod('GET');
            String authorizationKey = (String) Valpak__c.getOrgDefaults().get (Valpak__c.Valpak_API_Key__c);
            req.setHeader('Authorization', 'Bearer ' + authorizationKey);

            req.setTimeout(60000);
            system.debug('Request:' + req);
            //req.setHeader('Content-Type',  'application/x-www-form-urlencoded');


            HttpResponse res = h.send(req);
            System.debug('Ret Status:' + res.getStatus() );
            if (res.getStatusCode() != 200) {
                system.debug('Get Launch Oreder Details Failed.' + '\n' +  res.getStatus());
                exo.ZVP_Process_Status__c = 'Error';
                exo.ZVP_Message_Text__c = 'Get Launch Oreder Details Failed.' + '\n' +  res.getStatus() ;
                upsert exo;
                return ;
            }
            jsonDataRet = res.getBody();
            System.debug('Return Json Data' + jsonDataRet);

            LaunchOrder LOrd = ((lordwrapper) Json.deserialize(jsonDataRet, lordwrapper.class)).lord;
            system.debug('LOrd:' + LOrd);
            ZVP_Launch_Campaign__c exord = saveLaunchOrder( LOrd, exo );

        }catch(Exception e){
            system.debug('Get Launch Oreder Details Failed.' + '\n' + e.getMessage());
            exo.ZVP_Process_Status__c = 'Error';
            exo.ZVP_Message_Text__c = 'Get Launch Oreder Details Failed.' + '\n' + e.getMessage();
            upsert exo;
        }
    }
//------------------------------------------------------------------------------//
    global static ZVP_Launch_Campaign__c saveLaunchOrder(LaunchOrder lord, ZVP_Launch_Campaign__c exo) {
        System.debug('saveLaunchOrder:' + JSON.serialize(lord));
        if ( lord == null ) {
            return null;
        }

        try {
            system.debug('Parse Start:' + lord);
            system.debug('dist' + lord.dist);
            exo.ZVP_Google_Place_Id__c = lord.placeId;
            exo.ZVP_DB_USA_Id__c = lord.dbusaId;
            exo.ZVP_Campaign_Name__c = lord.campaignName;
            exo.ZVP_Category_1__c = lord.categoryDescription;
            exo.ZVP_Category_2__c = lord.categoryDescription2;
            exo.ZVP_Instructions__c = lord.instructions;
            exo.ZVP_LaunchId__c = lord.Launchid;
            exo.ZVP_Material__c = lord.material;
            exo.ZVP_Franchise_Number__c = lord.demographics.franchise.franchiseId;
            exo.ZVP_Campaign_Details__c = json.serialize(lord.campaign);
            exo.ZVP_Distribution__c = json.serialize(lord.dist);
            exo.ZVP_Total_House_Hold__c = lord.totalHouseholds;
            exo.ZVP_NTA_Cost__c = lord.campaign.advNtaCost;

            if ( lord.accountId <> null) exo.ZVP_Account__c = lord.accountId;
            if ( lord.leadId <> null ) exo.ZVP_Lead__c = lord.leadId;
            exo.ZVP_Process_Status__c = 'Initialized';
            upsert exo;
        } catch(Exception e){
            exo.ZVP_Process_Status__c = 'Error';
            exo.ZVP_Message_Text__c = 'Launch Order Data Parsing Failed';
            upsert exo;
        }

        return exo;               // Return Final Results Back

    }

    //------------------------------------------------------------------------------//
    global static void Process_Validate_ExternalOrder_Data (ZVP_Launch_Campaign__c exo){

        // Do all Data Validations and Change Staus to Validated

        exo.ZVP_Message_Text__c = null;
        // Fill Correct Franchise Based on Franchise Number
        if ( exo.ZVP_Franchise_Number__c != null){
            exo.ZVP_Franchise__c = Util.getFranbyExtId(exo.ZVP_Franchise_Number__c).id;
        }

        // First Find the Lead and See if Lead Already Converted to Account
        if ( exo.ZVP_Account__c == null && exo.ZVP_Lead__c <> null){
            Lead l = [select Id,Name,ZVP_Franchise__c,  ConvertedAccountId   from Lead where id = :exo.ZVP_Lead__c];
            system.debug('Lead Data:' + l);
            if ( l.ConvertedAccountId <> null)
                exo.ZVP_Account__c  = l.ConvertedAccountId;
        }

        // If Account Not Found then Create an Account from Lead
        if ( exo.ZVP_Account__c == null && exo.ZVP_Lead__c <> null){
            Map<String,Object> result = new Map<String,Object>();
            try {
                result = ZVP_ConvertLead.convertLead( exo.ZVP_Lead__c, null,null,
                        null, false,
                        true,null,false  );
                system.debug('Lead Convert Result:' + result);
                if (result.get('AccountID') <> null ){
                    exo.ZVP_Account__c  = (id)  result.get('AccountID');
                    // Change Owner of the Account to Lead Owner
                    Account a = [ Select Id, OwnerId from Account where id = :exo.ZVP_Account__c];
                    a.OwnerId = exo.ZVP_Lead__r.OwnerId;
                    update a;
                }

            }
            catch ( Exception e){
                exo.ZVP_Process_Status__c = 'Business Error';
                if ( e.getMessage().contains('DUPLICATES_DETECTED'))
                    exo.ZVP_Message_Text__c = 'Error Lead Convert process. Duplicates Found, so Convert Manually to Process your Launch Order';
                else
                        exo.ZVP_Message_Text__c = 'Error Lead Convert process. Convert Lead first to Process your Launch Request. ' +
                                e.getMessage();
                update exo;
                return ;
            }


        }


        if ( exo.ZVP_Account__c == null){
            exo.ZVP_Message_Text__c = 'No Account Found.';
        }

        if (  exo.ZVP_Message_Text__c == null)
            exo.ZVP_Process_Status__c = 'Validated';
        else if ( exo.ZVP_Process_Status__c <> 'Business Error' )
            exo.ZVP_Process_Status__c = 'Error';

        update exo;

    }

    //------------------------------------------------------------------------------//
    global static void Process_Create_Quote_Header (ZVP_Launch_Campaign__c exo){

        // Create Opportunity , if No Open Oppot
        // Create a Quote for the Account.
        exo.ZVP_Message_Text__c = null;
        try{
            if ( exo.zvp_quote__c == null ){
                SBQQ.TriggerControl.disable();
                SBQQ__Quote__c quote =  SimpleQuoteController.CreateOpptandQuote(exo.zvp_account__c,1, null, true);   // Create and Save Quote First
                Id quoteid = quote.Id;
                exo.zvp_quote__c = quoteid;

                // Update QT and Oppt Owner as Account Owner
                SBQQ__Quote__c qt = [ select id, Name,ZVP_Internal_Notes__c,ownerid, SBQQ__Account__r.OwnerId, SBQQ__Opportunity2__c
                from SBQQ__Quote__c
                where id = :quoteid ];
                qt.ZVP_Internal_Notes__c = exo.ZVP_Instructions__c;
                qt.ownerid = qt.SBQQ__Account__r.OwnerId;
                qt.ZVP_Source_App__c = 'Launch';
                update qt;

                Opportunity oppt = [ select Id, Name, OwnerId from Opportunity where id = :qt.SBQQ__Opportunity2__c];
                oppt.ownerid = qt.SBQQ__Account__r.OwnerId;
                update oppt;
                SBQQ.TriggerControl.enable();

            }
            exo.ZVP_Process_Status__c = 'Quote Header';
        } catch(Exception e){
            exo.ZVP_Process_Status__c = 'Error';
            exo.ZVP_Message_Text__c = 'Quote Create Failed' + '\n' + '\n' + e.getMessage();

        }

        update exo;
    }
    //------------------------------------------------------------------------------//
    global static void Process_QuoteLines (ZVP_Launch_Campaign__c exo){
        Id headerProductId ;
        id pricebookId;
        CPQ_ApiDataModels.QuoteModel quoteModel;
        SBQQ__Quote__c qt;
        // Now Create Product Lines

        exo.ZVP_Message_Text__c = null;

        if ( exo.zvp_quote__c == null)
            exo.ZVP_Message_Text__c = 'No Quote Created to Process Quote Lines';
        else {
            qt = [ select id, Name, SBQQ__PriceBook__c, CurrencyIsoCode ,
                SBQQ__Account__r.ZVP_Franchise__c, ZVP_Account_Name__c
                from SBQQ__Quote__c
            where id = :exo.zvp_quote__c ];
            quoteModel = CPQ_ApiWrapper.getQuoteModel(exo.zvp_quote__c);
        }


        if ( exo.ZVP_Material__c == null)
            exo.ZVP_Message_Text__c = 'No Product name Specified';
        else {
            List<Product2> lstProd = [ select id, Name from Product2
            where ProductCode = :exo.ZVP_Material__c limit 1 ] ;
            if ( lstProd.size() > 0 ){
                headerProductId = lstProd[0].id;
                List<PricebookEntry> lstprbEntry = [select Id , Pricebook2Id , Product2Id, ProductCode, CurrencyIsoCode
                from PricebookEntry
                where ProductCode  = :exo.ZVP_Material__c
                and Pricebook2Id = :qt.SBQQ__PriceBook__c
                and CurrencyIsoCode  = :qt.CurrencyIsoCode Limit 1];
                if ( lstprbEntry.size() == 0)
                    exo.ZVP_Message_Text__c = 'No Price Book Entry Found ' + exo.ZVP_Material__c + '\n' +
                            qt.SBQQ__PriceBook__c;
            }
            else
                    exo.ZVP_Message_Text__c = 'No Product Master Record Found ' + exo.ZVP_Material__c;
        }  // Material

        if ( exo.ZVP_Distribution__c == null){
            exo.ZVP_Message_Text__c = exo.ZVP_Message_Text__c + '\n' + 'No Distribution Data in Launch Order';
        }

        if ( exo.ZVP_Message_Text__c <> null ) {
            exo.ZVP_Process_Status__c = 'Error';
            upsert exo;
            return;
        }


        List<distdetailswrapper> distdet = get_distdetails(exo);
        system.debug('distdet:' + distdet);



        Map<String, mpwrapper> distsum = get_distsummary_bymp(distdet);
        system.debug('Dist Summary:' + distsum);
// Now Create one Line for Each Mailing Period and Set the Line Start Date = Earliest Mail Date

        List<String> mpList = new List<String>();
        mpList.addAll(distsum.keySet());
        mpList.sort();


        try{

            CPQ_ApiDataModels.QuoteModel updatedQuoteModel;
            List<CPQ_ApiDataModels.ProductModel> lstproductData = new List<CPQ_ApiDataModels.ProductModel>();

            CPQ_ApiDataModels.ProductModel productData = CPQ_ApiWrapper.loadProduct(headerProductId, qt.SBQQ__PriceBook__c, qt.CurrencyIsoCode);



            productData.configuration.configured = true;
            productData.configuration.configurationEntered = true;

// Add an Outbound Option, if Outbound Qty > 0
            SBQQ__ProductOption__c productOption = new SBQQ__ProductOption__c();
            for ( CPQ_ApiDataModels.OptionModel opt: productData.options ) {

                if (opt.record.SBQQ__ProductCode__c.contains('Outbound') ) {
                    productOption = opt.record;
                    system.debug('New Option Add:' + productOption);

                    CPQ_ApiDataModels.ConfigurationModel config = new CPQ_ApiDataModels.ConfigurationModel();
                    config.configuredProductId = productOption.SBQQ__OptionalSKU__c;
                    config.optionId = productOption.Id;
                    config.optionData = productOption;
                    config.configurationData = new SBQQ__ProductOption__c();
//config.inheritedConfigurationData = productOption.record.Id; // should not need
                    config.optionConfigurations = new List<CPQ_ApiDataModels.ConfigurationModel>();
                    config.configured = true;
                    config.configurationEntered = true;
                    config.changedByProductActions = false;
                    config.isDynamicOption = false;
                    config.isUpgrade = false;
                    config.disabledOptionIds = null;
                    config.hiddenOptionIds = null;
//config.listPrice = productOption.record.Id; // NEED TO GET FROM product2? or is it set automatically?
                    config.priceEditable = false;
                    config.validationMessages = new List<String>();

// Update product options so these fields flow to the quote line (does not save to product option catalog rec)
                    config.optionData.SBQQ__Selected__c = true;
//config.optionData.Media_Partner__c = mediaPartnerId; // should be same for all lines in bundle
                    config.optionData.SBQQ__Quantity__c = 1;

                    productData.configuration.optionConfigurations.add(config);

                } // Outbound
            } // Options
            Boolean skipCalculate = true;


            system.debug(productData);

// Add Lines for Each Mailing Month
            Map<Integer,String> mapMPIndex = new Map<Integer,String>();
            integer counter = 0;
            for(String mpm: mpList) {

                mapMPIndex.put(counter, mpm);
                counter++;
                mpwrapper dsum = distsum.get(mpm);
                system.debug('mapMailingPeriods:'  +  dsum );
                /*
                // Fill Local Qty from Local NTAs
                for ( CPQ_ApiDataModels.ConfigurationModel config: productData.configuration.optionConfigurations){
                    system.debug('Product Code:' + config.optionData.SBQQ__ProductCode__c);
                    if ( config.optionData.SBQQ__ProductCode__c.contains('Local'))
                        config.optionData.SBQQ__Quantity__c = dsum.local_qty;
                    if ( config.optionData.SBQQ__ProductCode__c.contains('Outbound'))
                        config.optionData.SBQQ__Quantity__c = dsum.outbound_qty;
                    if ( config.configuredProductId == headerProductId)         //Parent Line
                        config.optionData.SBQQ__Quantity__c = dsum.local_qty + dsum.outbound_qty;

                }
                */
                lstproductData.add(productData);


            }       // Mailing Periods
            CPQ_ApiWrapper.debug = true;
            CPQ_ApiDataModels.ProductAddContext productAddPayload = new CPQ_ApiDataModels.ProductAddContext(skipCalculate, quoteModel, lstproductData);

            updatedQuoteModel = CPQ_ApiWrapper.addProductsToQuote(productAddPayload);
            //System.debug(LoggingLevel.WARN, 'productAddPayload ----> ' + JSON.serialize(productAddPayload));

// Assign Dates for Each Monthly Lines from Earliest Job's Mail Daete of Mailing Period

            counter = 0;


            mpwrapper dsum = new  mpwrapper();
            for(CPQ_ApiDataModels.QuoteLineModel currentLineItem : updatedQuoteModel.lineItems){
                if ( currentLineItem.parentItemKey == null){
                    dsum = distsum.get(mapMPIndex.get(counter));
                    counter++;
                }
                system.debug('QT Line:' +currentLineItem.record);
                system.debug('MP Summary:' + dsum);
                currentLineItem.record.SBQQ__StartDate__c = dsum.earliest_MaDate;        // Set Date for All Lines in Bundle


                if ( currentLineItem.parentItemKey == null){
                    currentLineItem.record.SBQQ__Quantity__c = dsum.local_qty + dsum.outbound_qty;

                // Create New SLH when Creating New QLs
                //if ( currentLineItem.record.ZVP_Line_Needs_Sales_Line_Header__c == true && currentLineItem.record.SBQQ__ProductFamily__c == 'Valpak Print') {

                    Date startDate = currentLineItem.record.SBQQ__StartDate__c;
                    Datetime dt = datetime.newInstance(startDate.year(), startDate.month(),startDate.day());                

                    ZVP_Sales_Line_Header__c slhNew = new ZVP_Sales_Line_Header__c(
                                ZVP_Franchise__c = qt.SBQQ__Account__r.ZVP_Franchise__c, 
                                ZVP_Short_Name__c = qt.ZVP_Account_Name__c + ' - ' + dt.format('MMMMM') + ' - ' + dt.format('YYYY'));
                    Insert slhNew;
                    currentLineItem.record.ZVP_Sales_Line_Header__c = slhNew.id;
                //}   // SLH Req                    
                }
                else{

                    if (  currentLineItem.record.ZVP_Distribution_Type__c <> null ){    // Dist Type Found
                        if ( exo.ZVP_NTA_Cost__c <> null)  // NTA Cost Entered in Launch
                            currentLineItem.record.SBQQ__ListPrice__c = exo.ZVP_NTA_Cost__c;
                        if ( currentLineItem.record.ZVP_Distribution_Type__c.contains('Local'))
                            currentLineItem.record.SBQQ__Quantity__c = dsum.local_qty;
                        if ( currentLineItem.record.ZVP_Distribution_Type__c.contains('Outbound'))
                            currentLineItem.record.SBQQ__Quantity__c = dsum.outbound_qty;
                    }

                }


                system.debug('Product Code: ' + currentLineItem.record.SBQQ__Product__c);
                system.debug('Line Number: ' + currentLineItem.record.SBQQ__Number__c);
                system.debug('St Date: ' + currentLineItem.record.SBQQ__StartDate__c);
                system.debug('Qty: ' + currentLineItem.record.SBQQ__Quantity__c);
            }  // All New Lines


            //CPQ_ApiWrapper.debug = true;
            CPQ_ApiDataModels.QuoteModel savedQuoteModel ;
            savedQuoteModel = CPQ_ApiWrapper.calculateAndSaveQuote(updatedQuoteModel);
            // savedQuoteModel = CPQ_ApiWrapper.saveQuote(updatedQuoteModel);

        exo.ZVP_Process_Status__c = 'Quote Lines';

        } catch(Exception e){
            exo.ZVP_Process_Status__c = 'Error';
            exo.ZVP_Message_Text__c = 'Quote Lines Create Failed' + '\n' + e.getMessage();
        }

        update exo;

    }

    //------------------------------------------------------------------------------//
    // @future (callout=true)
    global static void process_call_qt_Calculate (Id qtid){

        CPQ_ApiWrapper.calculateQuote_Callback(qtid, 'CPQ_Callback');  // Call QT CPQ Calc


    }
    /*
    //------------------------------------------------------------------------------//
    @future (callout=true)
    global static void Process_DistributionData_future (Id exoId){
        List<ZVP_Launch_Campaign__c> lstExo =  [SELECT Id, Name,ZVP_LaunchId__c,
                ZVP_Franchise_Number__c, ZVP_Franchise__c,
                ZVP_Distribution__c, ZVP_Campaign_Details__c, ZVP_Campaign_Name__c,
                ZVP_Account__c, ZVP_Process_Status__c, ZVP_Message_Text__c,
                ZVP_Material__c, ZVP_Quote__c,
                ZVP_Total_House_Hold__c
        FROM ZVP_Launch_Campaign__c WHERE Id = :exoid ];
        for (ZVP_Launch_Campaign__c exo : lstExo) {
            Process_DistributionData(exo);
        }
    }       // Future Class

*/

    //------------------------------------------------------------------------------//
    global static void Process_DistributionData (ZVP_Launch_Campaign__c exo){

        set<id> slhids = new Set<Id>();
        List<ZVP_Distribution_Version__c> lstDverIns = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Distribution_Version__c> lstDver = new List<ZVP_Distribution_Version__c>();
        Boolean dist_not_matched = false;
        List<SBQQ__QuoteLine__c> lstDelQL = new List<SBQQ__QuoteLine__c> ();

        // Get QT Lines First
        List<SBQQ__QuoteLine__c> lstQL = [ select Id, Name, SBQQ__Number__c, SBQQ__Quote__r.Name,
                ZVP_Sales_Line_Header__c, SBQQ__RequiredBy__c,SBQQ__ProductCode__c,
                SBQQ__Quantity__c,ZVP_Print_Quantity__c, ZVP_Print_Dist_Qty__c,
                SBQQ__ProductFamily__c,SBQQ__EffectiveStartDate__c,
                ZVP_Franchise_Id__c,ZVP_Account_Name__c,
                ZVP_Line_Needs_Sales_Line_Header__c
        from SBQQ__QuoteLine__c
        where SBQQ__Quote__c = :exo.zvp_quote__c
        order by SBQQ__Number__c  ];
        if ( lstQL.size() == 0){
            exo.ZVP_Process_Status__c = 'Error';
            exo.ZVP_Message_Text__c = 'No Quote Lines With Sales Line Header Found';
            update exo;
            return;
        }

       // QuoteLineTriggerHandler.createNewSLHforQL(lstQL);       // Create SLH First before Dist Load


// For Each SLH Line Process Dist
        for (SBQQ__QuoteLine__c ql: lstQL ){
            if ( ql.ZVP_Sales_Line_Header__c == null)  continue;

            slhids.add(ql.ZVP_Sales_Line_Header__c);
        }


        // Find Dist Versions, If any
        lstDver = [ select Id, Name, ZVP_Short_Name__c, ZVP_Sales_Line_Header__c
        from ZVP_Distribution_Version__c
        where ZVP_Sales_Line_Header__c in :slhids ];

        if ( lstDver.size() == 0) {       // No Versions Exists, so Create New
            // Now Create Version For Each SLH
            for (SBQQ__QuoteLine__c ql: lstQL ){
                if ( ql.ZVP_Sales_Line_Header__c == null)  continue;
                ZVP_Distribution_Version__c dv = new ZVP_Distribution_Version__c();
                dv.ZVP_Short_Name__c = 'V1';
                dv.ZVP_Sales_Line_Header__c = ql.ZVP_Sales_Line_Header__c;
                dv.ZVP_Pending_Add__c = true;
                lstDverIns.add(dv);


            }
            if ( lstDverIns.size() > 0)
                insert lstDverIns;

            // Re-read Versions Ids with Header
            lstDver = [ select Id, Name, ZVP_Short_Name__c, ZVP_Sales_Line_Header__c
            from ZVP_Distribution_Version__c
            where ZVP_Sales_Line_Header__c in :slhids ];
        }


        List<distdetailswrapper> distdet = get_distdetails(exo);
        system.debug('distdet:' + distdet);

        Map<String, mpwrapper> distsum = get_distsummary_bymp(distdet);
        system.debug('Dist Summary:' + distsum);

        List<String> mpList = new List<String>();
        mpList.addAll(distsum.keySet());
        mpList.sort();

        Map<Integer,String> mapMPIndex = new Map<Integer,String>();
        integer counter = 0;
        for(String mpm: mpList) {

            mapMPIndex.put(counter, mpm);
            counter++;
        }

        // Now Add Dist For Each Line/SLH
        List<ZVP_Job_NTA_Selection__c> jobNTASelections = new List<ZVP_Job_NTA_Selection__c>();
        counter = 0;
        for ( SBQQ__QuoteLine__c ql: lstQL){
            if ( ql.ZVP_Sales_Line_Header__c == null)  continue;
            String mpm = mapMPIndex.get(counter);
            counter++;
            ZVP_Distribution_Version__c currVersion;
            for ( ZVP_Distribution_Version__c v: lstDver )      // Find Version For SLH
                if ( v.ZVP_Sales_Line_Header__c == ql.ZVP_Sales_Line_Header__c)
                    currVersion = v;

            for ( distdetailswrapper ddw: distdet) {
                if ( ddw.job.ZVP_MP_Year_Month__c <> mpm) Continue;  // Only Add Current Line MP Dist

                ZVP_Job_NTA_Selection__c jns = new ZVP_Job_NTA_Selection__c();
                jns.ZVP_Distribution_Version__c = currVersion.id;
                if ( ddw.jobnta == null) {  // Not Valid Projected Job/NTA Combination
                    dist_not_matched = true;
                    continue;
                }
                jns.ZVP_JobNTA__c = ddw.jobnta.id;
                jns.ZVP_Pending_Add__c = true;
                jobNTASelections.add(jns);

                ql.ZVP_Print_Dist_Qty__c += ddw.jobnta.ZVP_NTA_Qty__c;      // Add Dist Qty


            }       // All Dist

        }
        system.debug('jobNTASelections:' + jobNTASelections);
        try{
            QuoteLineTriggerHandler.SaveFromDistribution = true;
            if ( jobNTASelections.size() > 0)
                insert jobNTASelections;

            // Update Local Qty
            List<AggregateResult> agrDistJct = [ select   ZVP_Quote_Line__c,
                    Sum( ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Qty__c  ) Qty
            from ZVP_Distribution_QL_Junction__c
            where ZVP_Quote_Line__r.SBQQ__Quote__c = :exo.zvp_quote__c
            and ZVP_Insert_Type__c = 'Local'
            group by ZVP_Quote_Line__c];
            for(AggregateResult aggdist : agrDistJct){
                id QlParentId = (Id) aggdist.get('ZVP_Quote_Line__c');
                Decimal distQty = (Decimal) aggdist.get('Qty');
                for ( SBQQ__QuoteLine__c ql: lstQL) {
                    if ( ql.SBQQ__RequiredBy__c == QlParentId && ql.SBQQ__ProductCode__c.contains('Local'))
                        ql.ZVP_Print_Dist_Qty__c = distqty;         // Update Print Dist Qty
                } /// QL

            } // Aggr

            // Update Outbound Qty
            agrDistJct = [ select   ZVP_Quote_Line__c,
                    Sum( ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Qty__c  ) Qty
            from ZVP_Distribution_QL_Junction__c
            where ZVP_Quote_Line__r.SBQQ__Quote__c = :exo.zvp_quote__c
            and ZVP_Insert_Type__c = 'Outbound'
            group by ZVP_Quote_Line__c];
            for(AggregateResult aggdist : agrDistJct){
                id QlParentId = (Id) aggdist.get('ZVP_Quote_Line__c');
                Decimal distQty = (Decimal) aggdist.get('Qty');
                for ( SBQQ__QuoteLine__c ql: lstQL) {
                    if (  ql.SBQQ__RequiredBy__c == QlParentId && ql.SBQQ__ProductCode__c.contains('Outbound'))
                        ql.ZVP_Print_Dist_Qty__c = distqty;         // Update Print Dist Qty
                } /// QL

            } // Aggr

            // Coleted All Lnes Qith Sales Qty is 0 and Delete them
            for(SBQQ__QuoteLine__c ql: lstQL){
                if (  ql.SBQQ__Quantity__c == 0 )
                    lstDelQL.add(ql);
            }
            try{
                SBQQ.TriggerControl.disable();      // To Avoid Too many Quable Calls
                update lstQL;           // Update QL
                if ( lstDelQL.size() > 0)   // 0 Qty Lines Delete
                    delete lstDelQL;
                SBQQ.TriggerControl.enable();


                if ( dist_not_matched){
                    exo.ZVP_Process_Status__c = 'Business Error';
                    exo.ZVP_Message_Text__c = 'Distribution Not matched with Order Qty. Please Check Distribution.';
                }
                else{
                    exo.ZVP_Process_Status__c = 'Distribution';
                    //process_call_qt_Calculate(exo.id);          // Call Async Calc Qt
                }


            } catch(Exception e){
                exo.ZVP_Process_Status__c = 'Error';
                exo.ZVP_Message_Text__c = 'Update Quote Lines Dist Qty Failed' + '\n' + e.getMessage();
            }

        } catch(Exception e){
            exo.ZVP_Process_Status__c = 'Error';
            exo.ZVP_Message_Text__c = 'Adding Distribution Failed' + '\n' + e.getMessage();
        }
        upsert exo;
        // if (exo.ZVP_Process_Status__c == 'Distribution' )
        //     process_call_qt_Calculate(exo.id);          // Call Async Calc Qt


    }
/*
    global static void Process_ApprovalRequest_future (Id exoid){

        if ( !Test.isRunningTest() )
            Util.wait(20000);       // 20 Seconds Wait before Approval Req, so CPQ Calc Finish

        List<ZVP_Launch_Campaign__c> lstExo =  [SELECT Id, Name ,
                ZVP_Quote__c
        FROM ZVP_Launch_Campaign__c WHERE Id = :exoid ];
    for (ZVP_Launch_Campaign__c exo : lstExo) {
        Process_ApprovalRequest(exo);
    }
}

    //------------------------------------------------------------------------------//

    global static void Process_ApprovalRequest (ZVP_Launch_Campaign__c exo){

        //   Send to Approval Request
            try{
                if ( exo.zvp_quote__c != null) {
                    SBAA.ApprovalAPI.submit(exo.zvp_quote__c, SBAA__Approval__c.Quote__c);
                    exo.ZVP_Process_Status__c = 'Approval';
                }
            } catch(Exception e){
                exo.ZVP_Process_Status__c = 'Error';
                exo.ZVP_Message_Text__c = 'Submit For Approval Failed' + '\n' + e.getMessage();
                }

        upsert exo;
    }
*/
    //------------------------------------------------------------------------------//
    global static List<distdetailswrapper> get_distdetails(ZVP_Launch_Campaign__c exo){
        // Get Dist Details from EXO Json String

        List<distdetailswrapper> distdet = new List<distdetailswrapper>();
        List<String> jobs = new List<String>();
        Map<String,ZVP_Job__c> mapJob = new Map<String,ZVP_Job__c >();
        Map<String,ZVP_JobNTA__c> mapJobnta = new Map<String,ZVP_JobNTA__c >();


        if (exo.ZVP_Distribution__c == null ) return null;

        List<distjobnta> dist = (List<distjobnta>) JSON.deserialize(exo.ZVP_Distribution__c, List<distjobnta>.class);
        system.debug('dist:' + dist);
// Find all the Jobs from Dist and read all the Job NTAs from Master List
        for ( distjobnta d: dist ){
            for (String s: d.jobs) jobs.add(s);
        }
        system.debug('All Jobs List:' + jobs);
        for ( ZVP_Job__c j: [select Id, Name, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber,
                ZVP_MailDate__c, ZVP_MP_Year_Month__c
        from ZVP_Job__c
        where name in :jobs
        order by ZVP_MP_Year_Month__c, ZVP_MailDate__c ]){
            mapjob.put(j.name, j);
        }
        system.debug('All Jobs:' + mapJob);
        for ( ZVP_JobNTA__c  jn: [select id, name, ZVP_Job__r.ZVP_MP_Year_Month__c,  ZVP_Job__r.ZVP_MailDate__c,
                ZVP_Job__c, ZVP_Job__r.ZVP_Franchise__c,  ZVP_Job__r.ZVP_Franchise__r.AccountNumber,
                ZVP_NTA_Qty__c
        from ZVP_JobNTA__c WHERE ZVP_Job__r.name in :jobs
        order by ZVP_Job__r.ZVP_MP_Year_Month__c,  ZVP_Job__r.ZVP_MailDate__c desc ]){
            mapJobnta.put( jn.Name, jn);
        }
        system.debug('All Job NTAs:' + mapJobnta);


        for ( distjobnta d: dist ){
            for (String j: d.jobs) {
                for (string n: d.ntas) {
                    distdetailswrapper dd = new distdetailswrapper();
                    dd.seller = exo.ZVP_Franchise_Number__c;
                    dd.mailier = d.franchiseId;
                    dd.jobname = j;
                    dd.jobntaname = j + '-' + n;
                    dd.job = mapJob.get(j);
                    dd.jobnta = mapJobnta.get(dd.jobntaname);
                    if ( dd.seller == dd.mailier )
                        dd.local_qty++;
                    else
                            dd.outbound_qty++;

                    if ( dd.jobnta <> null)
                        dd.validnta = true;
                    else
                            dd.validnta = false;

                    distdet.add(dd);

                }       // NTAs
            }   // Jobs
        }   // Dist

        return distdet;

    }
    //------------------------------------------------------------------------------//
    global  static Map<string, mpwrapper> get_distsummary_bymp( List<distdetailswrapper> distdet){
        Map<string, mpwrapper> distsum = new Map<string, mpwrapper>();

        if ( distdet == null) return null;

        for ( distdetailswrapper dd: distdet ){
            mpwrapper mpsum = distsum.get(dd.job.ZVP_MP_Year_Month__c);
            if ( mpsum == null){
                mpsum = new mpwrapper();
                mpsum.earliest_MaDate = dd.job.ZVP_MailDate__c;
            }

            mpsum.mailingperiod = dd.job.ZVP_MP_Year_Month__c;
            mpsum.local_qty += dd.local_qty;
            mpsum.outbound_qty += dd.outbound_qty;
            if ( dd.job.ZVP_MailDate__c < mpsum.earliest_MaDate )
                mpsum.earliest_MaDate = dd.job.ZVP_MailDate__c;

            distsum.put(dd.job.ZVP_MP_Year_Month__c,mpsum);

        }// All Job NTA
        return distsum;
    }
    //------------------------------------------------------------------------------//
    global static void Process_error (ZVP_Launch_Campaign__c exo) {
        // exo.ZVP_Message_Text__c = exo.ZVP_Message_Text__c + '\n' + 'Error Email Sent';
        Util.sendMail( 'salesforceCRM@valpak.com',
                'Launch Process Process Error: ' + exo.name ,
                'Launch Id: ' + exo.ZVP_LaunchId__c + '\n' + exo.ZVP_Message_Text__c );


        system.debug('Error Message:' + exo.ZVP_Message_Text__c);
        // upsert exo;
    }

//------------------------------------------------------------------------------//
    global class lordwrapper {
        LaunchOrder lord {get;set;}
    }
    global class LaunchOrder {
        //global String Launchid ;
        global String Launchid { get; set; }
        global Authuser authUser { get; set; }
        global String dbusaId { get; set; }
        global string placeId { get; set; }
        global String categoryDescription { get; set; }
        global String categoryDescription2 { get; set; }
        global Demographics demographics { get; set; }
        global String instructions { get; set; }
        global Datetime Createts { get; set; }
        global Datetime Updatets { get; set; }
        global String status { get; set; }
        global Integer totalHouseholds { get; set; }
        // global String myOffers { get; set; }
        global Campaign campaign { get; set; }
        global String material { get; set; }
        global String busInformation { get; set; }
        global String campaignName { get; set; }
        global List<distjobnta> dist { get; set; }
        global String env { get; set; }
        global String accountId { get; set; }
        global string leadId { get; set; }

        // global Integer Returncode ;
        // global String ReturnMessage   ;
        //  global String sfdc_object_id   ;

    }       // Launch Order

    global class Authuser
    {
        global String userId { get; set; }
        global String type { get; set; }
        global String userName { get; set; }
    }       // AuthUser

    global class Demographics
    {
        global String businessName { get; set; }
        global String formattedAddress { get; set; }
        global String formattedPhoneNumber { get; set; }
        global Franchise franchise { get; set; }
        global String lat { get; set; }
        global String lng { get; set; }
        global String radius { get; set; }
        global String physicalAddress { get; set; }
        global String physicalAddressState { get; set; }
        global String physicalAddressCity { get; set; }
        global String physicalAddressZip { get; set; }
        global String phone { get; set; }
        global String email { get; set; }
        global String url { get; set; }
        global String urlFacebook { get; set; }
    }           // Demographics

    global class Franchise
    {
        global String franchiseId { get; set; }
        global String franchiseName { get; set; }
        global String franchiseTypeId { get; set; }
        global String email { get; set; }
        global String phoneNumber { get; set; }
        global String faxNumber { get; set; }
        global String streetAddress { get; set; }
        global String city { get; set; }
        global String state { get; set; }
        global String postalCode { get; set; }
        global String country { get; set; }
        global String franchiseURL { get; set; }
        global String mailRegionCode { get; set; }
        global String owner { get; set; }
        global String marketSizeId { get; set; }
    }       // Franchise

    global class Campaign
    {
        global String advFirstName { get; set; }
        global String advLastName { get; set; }
        global String advStreetAddress { get; set; }
        global String advCity { get; set; }
        global String advState { get; set; }
        global String advZipCode { get; set; }
        global String advEmail { get; set; }
        global String advPhone { get; set; }
        global String advTerms { get; set; }
        global String repName { get; set; }
        global String repEmail { get; set; }
        global Integer advTotalCost { get; set; }
        global Datetime advContractDate { get; set; }
        global Decimal advNtaCost { get; set; }
        global List<advAddFee> advAddFees { get; set; }
        global String repNotes  { get; set; }
    }   // Campaign

    global class distjobnta{
        global String franchiseId { get; set; }
        global List<String> ntas { get; set; }
        global List<String> jobs { get; set; }

    }   // Dist Job NTA

    global class advAddFee{
        global String title { get; set; }
        global Decimal amount { get; set; }
    }       // Adv Fee

    global class distwrapper {
        List<distjobnta> dist {get;set;}
    }

    global class distdetailswrapper {
        string seller ;
        string mailier;
        string jobname;
        string jobntaname;
        ZVP_Job__c job;
        ZVP_JobNTA__c jobnta;
        boolean validnta;
        Integer local_qty = 0;
        Integer outbound_qty = 0;
    }
    global class mpwrapper {
        string mailingperiod ;
        Date earliest_MaDate;
        Integer local_qty = 0;
        Integer outbound_qty = 0;
    }
}