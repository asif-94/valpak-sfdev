public without sharing class bkgjob_JobNTA_Summary implements Database.batchable<SObject> {
    Set<Id> JobNTAIds = new Set<ID>();
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    
    public Integer rowsLimit;
    public Integer Records_per_Queue = 1;
    public String query = 'SELECT Id, Name, ZVP_is_Sub_NTA__c, ZVP_Job__r.ZVP_is_Clipper_Magazine__c,' +
                            ' ZVP_Job__r.Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_Franchise__c ' +
                            ' FROM ZVP_JobNTA__c where id in :JobNTAIds ' ;

        
    public bkgjob_JobNTA_Summary() {
        current_datetime = datetime.now(); // Keep Current Time
        ZVP_Background_Job__c bk = new ZVP_Background_Job__c();
        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c,
            ZVP_Select_Rows_Limit__c, ZVP_Records_per_Queue__c 
            from ZVP_Background_Job__c
        where Background_Job_Key__c  = 'RunJobNTA_Summary'];
        if ( bkgjobs.size() > 0) {
        last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        //last_success_Datetime = last_success_Datetime.addHours(-1);//Prevents missed SD records due to timing:https://valpakitss.atlassian.net/browse/CRM-60621
        bk = bkgjobs[0];
        }
        rowsLimit = (Integer) bk.ZVP_Select_Rows_Limit__c;
        Records_per_Queue = (Integer) bk.ZVP_Records_per_Queue__c;
        List<ZVP_Sales_Distribution__c> lstSD = [SELECT Id, ZVP_Contract__c , LastModifiedDate,
                                        ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c 
                                     from ZVP_Sales_Distribution__c 
                                    where LastModifiedDate > :last_success_Datetime 
                                    and ZVP_Job_NTA_Selection__c <> null 
                                    order by LastModifiedDate 
                                    limit :rowsLimit];

        if ( lstSD.size() > 0){
            this.JobNTAIds = CPQ_Utils.getIdSetFromList(lstSD, 'ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c');
        
        Integer records = lstSD.size() - 1;
        if (records >= 0 ) {
            current_datetime = lstSD[records].LastModifiedDate;
            }
        }   // lst SD
        // Special Logic to Add Job NTA Selection That are Deleted Since Last Success Run - 10 MIn
        // This Will Cover the NTAs that Specific Pc is Deleted and Not Exists in Sales Distribution or 0 Pcs in NTA
        Datetime last_success_2 = last_success_Datetime.addMinutes(-10);
        for ( ZVP_Job_NTA_Selection__c jns: [SELECT  Id, Name, ZVP_JobNTA__c,  IsDeleted 
                                from ZVP_Job_NTA_Selection__c   
                                where LastModifiedDate > :last_success_2 ALL ROWS ]){
                                    if ( jns.IsDeleted)
                                        this.JobNTAIds.add(jns.ZVP_JobNTA__c) ;
        }   // JNS Deleted
    }

    public bkgjob_JobNTA_Summary(Set<Id> jobntaIds) {
        this.JobNTAIds = jobntaIds;
    }
    public bkgjob_JobNTA_Summary(Id jobntaId) {
        this.JobNTAIds.add(jobntaId);
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<ZVP_JobNTA__c> lstJobNTA) {
        List<Id> scopeRecordIds = new List<Id>();
       for (ZVP_JobNTA__c jn : lstJobNTA) {
        scopeRecordIds.add(jn.Id);
       }
       
        System.enqueueJob(new bkgjob_JobNTA_Summary_q(scopeRecordIds, Records_per_Queue));
    }   // Execute

    // Main Logic to Process Job NTAs 
    public static void calcJobNTASummary(Set<Id> JobNTAIds) {
        
        Set<Id> ClippjnIds = New Set<Id>();
        Set<Id> valpakjnIds = New Set<Id>();
        for ( ZVP_JobNTA__c jn: [Select id , Name, ZVP_is_Sub_NTA__c,
                               ZVP_Job__r.ZVP_is_Clipper_Magazine__c 
                        from ZVP_JobNTA__c 
                        where Id in :JobNTAIds ] ){ 
            if ( jn.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == true){
                ClippjnIds.add(jn.id);
            }
            else {
                valpakjnIds.add(jn.id);
            }
        }
        if ( ClippjnIds.size() > 0)
            CalcMagazineSummary(ClippjnIds);    // Re-calc Job NTA Summaries for Clipper Job NTAs
        if ( valpakjnIds.size() > 0)
            CalcEnvelopeSummary(valpakjnIds);    // Re-calc Job NTA Summaries for Valpak Job NTAs

    }
 
    
//--------------------------------------------------------------------------------------//
    public static void CalcMagazineSummary(Set<Id> jobNTAIds ) {

        
        // Find the Legacy Issue Codes for the Job NTA. This is required to Process Main + Sub NTAs Together
        Set<String> jobNTAKeys = CPQ_Utils.getStringSetFromList([SELECT Id, Name, ZVP_Clipp_Job_NTA_Key__c
                                 FROM ZVP_JobNTA__c 
                                    where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true 
                                    and id in :jobNTAIds],'ZVP_Clipp_Job_NTA_Key__c');

        // Find the All Job NTA Selection Ids first and then Read Detals of the Magazine Summary
        Set<Id> jnsIds = CPQ_Utils.getIdSetFromList([select Id from ZVP_Job_NTA_Selection__c 
                        where ZVP_JobNTA__r.ZVP_Clipp_Job_NTA_Key__c in :jobNTAKeys
                        and ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true], 'Id');

        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' , ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c ' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Desoto_Graphic_Deadline__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
                ' ,ZVP_Mail_Date__c, ZVP_NTA_Qty__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_is_Valassis_Printing__c ' + 
               // ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Clipp_Job_NTA_Key__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where ZVP_Job_NTA_Selection__c in :jnsIds ' + 
                    ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Order_Product_Summary__r.ZVP_Product_Code__c like \'CL-%\' ' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c != null ' + 
                    ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0' ;                        // Show Non-Canclled Items
            soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
      
        Transient Map<String,MagazineSummary> mapMagSum = new Map<String,MagazineSummary>();
        TRansient Map<String,String> mapUnqDvs = new Map<String,String>();
        // Prepare the Final Results
       
        for ( ZVP_Sales_Distribution__c sd: Database.query(soql)){
            String key = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Clipp_Job_NTA_Key__c;        // Legacy Issue + Wrap Geo Profile Id
           
            if ( mapMagSum.get(key) == null)
                mapMagSum.put(key, new MagazineSummary());

            MagazineSummary magSum = mapMagSum.get(key);
            magSum.key = key;
            magSum.MailDate = sd.ZVP_Mail_Date__c;
            magSum.Mailer = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c;
            magSum.brand = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c;
            magSum.issueCode =  sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            magSum.isValassisPrinting = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_is_Valassis_Printing__c;
           //if ( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c != 'Sub-NTA [7]'){
              
           //     magSum.pageGoal = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c;
                 
           // }
           
            String prodBucket = sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;
            String ClientName = sd.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name;
            if ( sd.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber == '3072' )
                ClientName = 'National Client';
            Decimal curr_pageCount = 0;
            switch on prodBucket  {
                when 'Front' {
                    
                    magSum.Count_Front += 1;
                    curr_pageCount = 1;
                    if ( ! magSum.Client_Front.contains(ClientName)){
                        if ( magSum.Client_Front.length() > 0) magSum.Client_Front += ',';
                        magSum.Client_Front += ClientName;
                    }
                        
                }
                when 'Back' {
                   
                    magSum.Count_Back += 1;
                    curr_pageCount = 1;
                    if ( ! magSum.Client_Back.contains(ClientName)){
                        if ( magSum.Client_Back.length() > 0) magSum.Client_Back += ',';
                        magSum.Client_Back += ClientName;
                    }
                    
                }
                when '2P'  {
                    magSum.Count_2P += 1;
                    curr_pageCount = 2;
                }
                when 'Full'  {
                    magSum.Count_Full += 1;
                    curr_pageCount = 1;
                }
                when 'Third'  {
                    magSum.Count_Third += 1;
                    curr_pageCount = .33;
                }
                /*
                when 'PostCard'  {
                    magSum.Count_PostCard += 1;
                }
                when 'Insert'  {
                    magSum.Count_Insert += 1;
                }
                when 'CSI'  {
                    magSum.Count_CSI += 1;
                }
                    */
                when 'Half'  {
                    magSum.Count_Half += 1;
                    curr_pageCount = .5;
                }
                when else {
                    if ( sd.ZVP_Order_Product_Summary__r.ZVP_Product_Code__c == 'CL-CWC' ){
                        magSum.Count_CoverWrapCard += 1;
                        //magSum.Client_CoverWrapCard += ClientName;
                        //https://valpakitss.atlassian.net/browse/CRM-60619
                        if ( ! magSum.Client_CoverWrapCard.contains(ClientName)){
                            if ( magSum.Client_CoverWrapCard.length() > 0) magSum.Client_CoverWrapCard += ',';
                                magSum.Client_CoverWrapCard += ClientName;
                        }
                    }
                }

            }
            
            if ( sd.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber == '3072' ){
                magSum.NSsoldpages += curr_pageCount.setScale(2, RoundingMode.CEILING);
            }
            Decimal adPrice = sd.ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c * ( sd.ZVP_NTA_Qty__c / ( sd.ZVP_Order_Product_Summary__r.ZVP_Quantity__c * 1000.00) );
            adPrice = adPrice.setscale(2, RoundingMode.HALF_UP);
            MagSum.TotalPrice += adPrice;
            // Find Unq Dist Ver by Issue + Prod Bucket
            if ( prodBucket == 'Insert' || prodBucket == 'PostCard' || prodBucket == 'CSI' ){
                String Key2 = key + '-' + sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;

                if ( mapUnqDvs.get(key2) == null )
                    mapUnqDvs.put(key2,'');
                
                String unqDvs = mapUnqDvs.get(key2);
                if (!unqDvs.contains(sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name))
                    unqDvs += ',' + sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name;
                mapUnqDvs.put(key2,unqDvs);
            }
            // Unique CCO Dvs
            if ( sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c == 'CCO'){
                String Key3 = key + '-' + 'CCO';
                if ( mapUnqDvs.get(key3) == null )
                    mapUnqDvs.put(key3,'');
                
                String unqDvs = mapUnqDvs.get(key3);

                if (unqDvs.contains(sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name) == false)
                    unqDvs +=  ',' + sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name;
                mapUnqDvs.put(key3,unqDvs); 
                system.debug('key3  unqDvs' + key3 + ' : ' + unqDvs ); 
            }
            
            mapMagSum.put(key,magSum);
        }   // Prod Bucket

        
         

        for ( String k1: mapMagSum.keySet() ){
            MagazineSummary ms = mapMagSum.get(k1); 
            // Get Unique Counts for Inserts, PostCards ( Reduce 1 Count to Remove Initial comma from Unq Strings)
            String unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'Insert');
            if ( unqDvs != null)
                ms.Unq_Count_Insert = unqDvs.split(',').size() - 1;

            unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'PostCard');
            if ( unqDvs != null)
                ms.Unq_Count_PostCard = unqDvs.split(',').size() - 1;

            unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'CSI');
            if ( unqDvs != null)
                    ms.Unq_Count_CSI = unqDvs.split(',').size() - 1;

            unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'CCO');
            if ( unqDvs != null){
                //system.debug('CCO unqDvs:' + unqDvs);
                ms.Unq_Count_CCO = unqDvs.split(',').size() - 1;
            }
                

            // Calculate Tot  Pages
            ms.tot_pages = ms.Count_Front + ms.Count_Back + ms.Count_Full + ms.Count_Half / 2 +
                        ms.Count_2P * 2 +
                        (ms.Count_Third / 3 ).setScale(2, RoundingMode.CEILING);

            // Calculate Remnants
            if ( ms.Mailer.contains('4645') ){  // Save Wrap, No Remnants 
                ms.soldpages = ms.tot_pages;
            }
            else {
                ms.soldpages = ms.tot_pages;
                
                Decimal CalcSoldPages = ms.tot_pages;
                Decimal addAditionalPagestoSell = 0;
                if ( ms.Count_Front == 0)
                    addAditionalPagestoSell += 1;   // Add 1 Page if No Front Ads as it will be Sold Later 
                 
                if ( ms.Count_Back == 0)
                    addAditionalPagestoSell += 1;   // Add 1 Page if No Back Ads as it will be Sold Later 
                
                if (ms.Count_Half > 0){
                     Integer remainderHalf = Math.mod( (Integer) ms.Count_Half, 2);
                     addAditionalPagestoSell +=   remainderHalf / 2;     // Add 1 Half Page if Odd Number of Half Ads as it will be Sold Later since 2 Halfs Make 1 Full Page
                 }

                 if (ms.Count_Third > 0){
                     Integer remainder = Math.mod( (Integer) ms.Count_Third, 3);
                     Integer missingToMultipleOf3 = 3 - remainder;
                     addAditionalPagestoSell += ( addAditionalPagestoSell / 3 ).setScale(0, RoundingMode.CEILING);     // Add Pages to Make it Multiple of 3 since 3 Thirds Make 1 Full Page and it will be Sold Later
                 }
                    
                
                 CalcSoldPages += addAditionalPagestoSell;  // Add Additional Pages to Sell to Calc Sold Pages Before Remnant Logic Since it will be Sold Later as well


                if ( ms.brand.contains('Digest')){
                    ms.needpages = Math.ceil(CalcSoldPages / 8) * 8 - CalcSoldPages;
                }
                else if ( ms.isValassisPrinting ) { // Valassis is Printer
                    if ( CalcSoldPages < 40) {
                        ms.needpages = Math.ceil(CalcSoldPages / 4) * 4 - CalcSoldPages;
                    }
                    else {
                        ms.needpages = Math.ceil(CalcSoldPages / 8) * 8 - CalcSoldPages;
                    }
                }
                else {
                    ms.needpages = Math.ceil(CalcSoldPages / 4) * 4 - CalcSoldPages;
                }
                   
                ms.needpages += addAditionalPagestoSell;  // Add Front/Back Page to Need Pages as well since it will be Sold Later
 
            }
            mapMagSum.put(k1,ms);   // Update Back to Map

        }       // Mag Lines

    // Update Back to Job NTA Object Summary
        List<ZVP_JobNTA__c> lstJobNTAUpd = new List<ZVP_JobNTA__c>();
       
        for( ZVP_JobNTA__c jn: [SELECT  id, Name,
                    ZVP_is_Sub_NTA__c,  ZVP_Legacy_Issue__c,   
                    ZVP_Job__r.ZVP_Franchise__r.AccountNumber, ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c ,
                    ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,
                    ZVP_Magazine_Total_Revenue__c , ZVP_Magazine_Count_Front__c, ZVP_Magazine_Count_Back__c, ZVP_Magazine_Count_Full__c,
                    ZVP_Magazine_Count_Half__c, ZVP_Magazine_Count_2P__c, ZVP_Magazine_Count_Third__c,
                    ZVP_Magazine_Count_CCO__c, ZVP_Magazine_Count_Insert__c, ZVP_Magazine_Count_PostCard__c, ZVP_Magazine_Count_CSI__c,
                    ZVP_Magazine_Sold_Pages__c,ZVP_Magazine_NS_Sold_Pages__c	, ZVP_Magazine_Need_Pages__c, ZVP_Clipp_Job_NTA_Key__c,
                    ZVP_Magazine_Count_Cover_Wrap_Card__c,
                    ZVP_Magazine_Client_Front__c, ZVP_Magazine_Client_Back__c, ZVP_Magazine_Client_Cover_Wrap_Card__c
                    from ZVP_JobNTA__c 
                    where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true
                    and ZVP_is_Sub_NTA__c = false       // Only Main NTAs No Summaries at Sub-NTA Level
                    and ZVP_Clipp_Job_NTA_Key__c in :jobNTAKeys
                        ] ){
                        jn.ZVP_Magazine_Total_Revenue__c = 0;
                        jn.ZVP_Magazine_Count_Front__c = 0;
                        jn.ZVP_Magazine_Count_Back__c = 0;
                        jn.ZVP_Magazine_Count_Full__c = 0;
                        jn.ZVP_Magazine_Count_Half__c = 0;
                        jn.ZVP_Magazine_Count_2P__c = 0;
                        jn.ZVP_Magazine_Count_Third__c = 0;
                        jn.ZVP_Magazine_Count_CCO__c = 0;
                        jn.ZVP_Magazine_Count_Insert__c = 0;
                        jn.ZVP_Magazine_Count_PostCard__c = 0;
                        jn.ZVP_Magazine_Count_CSI__c = 0;
                        jn.ZVP_Magazine_Sold_Pages__c = 0;
                        jn.ZVP_Magazine_NS_Sold_Pages__c	 = 0;
                        jn.ZVP_Magazine_Need_Pages__c = 0;
                        jn.ZVP_Magazine_Count_Cover_Wrap_Card__c = 0;
                        jn.ZVP_Magazine_Client_Front__c = '';
                        jn.ZVP_Magazine_Client_Back__c = '';
                        jn.ZVP_Magazine_Client_Cover_Wrap_Card__c = '';

                        MagazineSummary ms = mapMagSum.get( jn.ZVP_Clipp_Job_NTA_Key__c);
                        if ( ms != null ){    
                      
                            jn.ZVP_Magazine_Total_Revenue__c = ms.TotalPrice;
                            jn.ZVP_Magazine_Count_Front__c = ms.Count_Front;
                            jn.ZVP_Magazine_Count_Back__c = ms.Count_Back;
                            jn.ZVP_Magazine_Count_Full__c = ms.Count_Full;
                            jn.ZVP_Magazine_Count_Half__c = ms.Count_Half;
                            jn.ZVP_Magazine_Count_2P__c = ms.Count_2P;
                            jn.ZVP_Magazine_Count_Third__c = ms.Count_Third;
                            jn.ZVP_Magazine_Count_CCO__c = ms.Unq_Count_CCO;
                            jn.ZVP_Magazine_Count_Insert__c = ms.Unq_Count_Insert;
                            jn.ZVP_Magazine_Count_PostCard__c = ms.Unq_Count_PostCard;
                            jn.ZVP_Magazine_Count_CSI__c = ms.Unq_Count_CSI;
                            jn.ZVP_Magazine_Sold_Pages__c = ms.soldpages;
                            jn.ZVP_Magazine_NS_Sold_Pages__c = ms.NSsoldpages;
                            jn.ZVP_Magazine_Need_Pages__c = ms.needpages;
                            jn.ZVP_Magazine_Count_Cover_Wrap_Card__c = ms.Count_CoverWrapCard;
                            jn.ZVP_Magazine_Client_Front__c = ms.Client_Front;
                            jn.ZVP_Magazine_Client_Back__c = ms.Client_Back;
                            jn.ZVP_Magazine_Client_Cover_Wrap_Card__c = ms.Client_CoverWrapCard;
                        
                        }
                        lstJobNTAUpd.add(jn);
                    }// for all Job NTAs     
        

        update lstJobNTAUpd;  // Update Job NTA   Data

    }
    
    //-------------------------------------------------------------------------------//
    public static void CalcEnvelopeSummary(Set<Id> jobNTAIds ) {

       Map<Id, ZVP_JobNTA__c> mapJobNTA = new Map<Id, ZVP_JobNTA__c>();
        
        // Find the All Job NTA Selection Ids first and then Read Detals of the Magazine Summary
        for ( ZVP_JobNTA__c jn: [select id, Name, 
                    ZVP_Envelope_Count_PlusOne__c,
                    ZVP_Envelope_Count_SI__c,
                    ZVP_Envelope_Count_Oversize__c,
                    ZVP_Envelope_Count_Other__c,
                    ZVP_Envelope_Count_2F__c,
                    ZVP_Envelope_Count_6F__c,
                    ZVP_Envelope_Count_3F__c,
                    ZVP_Envelope_Count_Circular__c,
                    ZVP_Envelope_Count_OnPak__c,
                    ZVP_Envelope_Count_Coupon__c,
                    ZVP_Envelope_Count_CpnCard__c
        from ZVP_JobNTA__c where id in:jobNTAIds]){
            jn.ZVP_Envelope_Count_PlusOne__c = 0;
            jn.ZVP_Envelope_Count_PlusOne__c = 0;
            jn.ZVP_Envelope_Count_SI__c = 0;
            jn.ZVP_Envelope_Count_Oversize__c = 0;
            jn.ZVP_Envelope_Count_Other__c = 0;
            jn.ZVP_Envelope_Count_2F__c = 0;
            jn.ZVP_Envelope_Count_6F__c = 0;
            jn.ZVP_Envelope_Count_3F__c = 0;
            jn.ZVP_Envelope_Count_Circular__c = 0;
            jn.ZVP_Envelope_Count_OnPak__c = 0;
            jn.ZVP_Envelope_Count_Coupon__c = 0;
            jn.ZVP_Envelope_Count_CpnCard__c = 0;
            mapJobNTA.put(jn.Id, jn);
        }

        Set<Id> jnsIds = CPQ_Utils.getIdSetFromList([select Id from ZVP_Job_NTA_Selection__c 
                        where ZVP_JobNTA__c in :jobNTAIds
                        and ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = false], 'Id');

        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' , ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c ' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Desoto_Graphic_Deadline__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
                ' ,ZVP_Mail_Date__c, ZVP_NTA_Qty__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
             //   ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where ZVP_Job_NTA_Selection__c in :jnsIds ' + 
                    ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jobNTAIds ' +      // Job NTAs
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0' ;                        // Show Non-Canclled Items
            soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
      
        Transient Map<String,MagazineSummary> mapMagSum = new Map<String,MagazineSummary>();
        TRansient Map<String,String> mapUnqDvs = new Map<String,String>();
        // Prepare the Final Results
        for ( ZVP_Sales_Distribution__c sd: Database.query(soql)){
            ZVP_JobNTA__c jnsum = mapJobNTA.get(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c);
            if ( jnsum == null) Continue;

            

            String prodBucket = sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;
            switch on prodBucket  {
                when 'PlusOne' {
                    
                    jnsum.ZVP_Envelope_Count_PlusOne__c = addPcCount(jnsum.ZVP_Envelope_Count_PlusOne__c, 1);
                }
                when 'SI' {
                   
                    jnsum.ZVP_Envelope_Count_SI__c = addPcCount(jnsum.ZVP_Envelope_Count_SI__c, 1);
                }
                when 'Oversize'  {
                    jnsum.ZVP_Envelope_Count_Oversize__c = addPcCount(jnsum.ZVP_Envelope_Count_Oversize__c, 1);
                }
                when '2F'  {
                    jnsum.ZVP_Envelope_Count_2F__c  = addPcCount(jnsum.ZVP_Envelope_Count_2F__c, 1);
                }
                when '6F'  {
                    jnsum.ZVP_Envelope_Count_6F__c = addPcCount(jnsum.ZVP_Envelope_Count_6F__c, 1);
                }
                when '3F'  {
                    jnsum.ZVP_Envelope_Count_3F__c = addPcCount(jnsum.ZVP_Envelope_Count_3F__c, 1);
                }
                when 'Circular'  {
                    jnsum.ZVP_Envelope_Count_Circular__c = addPcCount(jnsum.ZVP_Envelope_Count_Circular__c, 1);
                }
                when 'OnPak'  {
                    jnsum.ZVP_Envelope_Count_OnPak__c = addPcCount(jnsum.ZVP_Envelope_Count_OnPak__c, 1);
                }
                when 'Coupon'  {
                     
                    jnsum.ZVP_Envelope_Count_Coupon__c =  addPcCount(jnsum.ZVP_Envelope_Count_Coupon__c, 1);
                }
                when 'CpnCard'  {
                    jnsum.ZVP_Envelope_Count_CpnCard__c = addPcCount(jnsum.ZVP_Envelope_Count_CpnCard__c, 1);
                }
                when else {
                    jnsum.ZVP_Envelope_Count_Other__c = addPcCount(jnsum.ZVP_Envelope_Count_Other__c, 1);
                }

            }

           mapJobNTA.put(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c, jnsum);
        }   // Prod Bucket

        
    // Update Back to Job NTA Object Summary
        List<ZVP_JobNTA__c> lstJobNTAUpd = new List<ZVP_JobNTA__c>();
        lstJobNTAUpd = mapJobNTA.values();

        update lstJobNTAUpd;  // Update Job NTA   Data

    }

    public static Decimal addPcCount(Decimal fldCount , Integer Count ) {
        if ( fldCount == null )
            fldCount = 1;
        else 
            fldCount = fldCount + count;
        return fldCount;
    }

    
     //----------------------------------------------------------------------------//
     public class MagazineSummary {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }

        @AuraEnabled public Date MailDate { get; set; }
        @AuraEnabled public String Mailer { get; set; }
        @AuraEnabled public String issueCode { get; set; }
        @AuraEnabled public Boolean isValassisPrinting { get; set; }
        //@AuraEnabled public String issueName { get; set; }
        //@AuraEnabled public Decimal projecetdQty { get; set; }
        @AuraEnabled public Decimal pageGoal { get; set; }
        @AuraEnabled public string brand {get; set;}
       // @AuraEnabled public string jobNTA {get; set;}
        @AuraEnabled public Decimal Count_Front { get; set; }
        @AuraEnabled public Decimal Count_Back { get; set; }
        @AuraEnabled public Decimal Count_Full { get; set; }
        @AuraEnabled public Decimal Count_Half { get; set; }
        @AuraEnabled public Decimal Count_Third { get; set; }
        @AuraEnabled public Decimal Count_2P { get; set; }
        @AuraEnabled public Decimal Count_PostCard { get; set; }
        @AuraEnabled public Decimal Count_CoverWrapCard { get; set; }
        @AuraEnabled public String  Client_Front { get; set; }
        @AuraEnabled public String  Client_Back { get; set; }
        @AuraEnabled public String  Client_CoverWrapCard { get; set; }
        @AuraEnabled public Decimal Unq_Count_Insert { get; set; }
        @AuraEnabled public Decimal Unq_Count_PostCard { get; set; }
        @AuraEnabled public Decimal Unq_Count_CSI { get; set; }
        @AuraEnabled public Decimal Unq_Count_CCO { get; set; }
        @AuraEnabled public Decimal tot_pages { get; set; }
        @AuraEnabled public Decimal soldpages { get; set; }
        @AuraEnabled public Decimal NSsoldpages { get; set; }
        @AuraEnabled public Decimal needpages { get; set; }
        @AuraEnabled public Decimal TotalPrice { get; set; }

        public MagazineSummary( ){
            
            Count_Full = 0;
            Count_Front = 0;
            Count_Back = 0;
            Count_Half = 0;
            Count_Third = 0;
            Count_2P = 0;
            Count_CoverWrapCard = 0;
            Count_PostCard = 0;
            Client_Front = '';
            Client_Back = '';
            Client_CoverWrapCard = '';
            Unq_Count_Insert = 0;
            Unq_Count_PostCard = 0;
            Unq_Count_CSI = 0;
            Unq_Count_CCO = 0;
            soldpages = 0;
            NSsoldpages = 0;
            tot_pages = 0;
            needpages = 0;
            TotalPrice = 0;

          }   // Constructor
    }       // Magazine Summary Class

    public void finish(Database.BatchableContext BC) {
        if ( current_datetime != null) {
            List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunJobNTA_Summary'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;
        }
        System.debug('Finished processing');
       // Util.sendMail(UserInfo.getUserEmail(), 'Assign Staff to Quotes Finish',
      //          'Assign Staff to Quotes Process Completed' );
    }

 //   Database.executeBatch(new bkgjob_JobNTA_Summary('<JobNTAIds>'), 1);
 // Database.executeBatch(new bkgjob_JobNTA_Summary('JobNTAId'), 1);




}