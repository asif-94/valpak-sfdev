/**
 * Created by pmelech on 5/2/2019.
 */
public without sharing class CloneQuoteLineWithRelatedController {

    public Id QuoteId { get; set; }
    public Boolean keepSameStDate {get; set;}
    public Boolean keepSameDealName {get;set;}
    
    public Boolean isDisabled {get;set;}

    public String selectedBundle {get; set;}
    public SBQQ__Quote__c Quote{ get; set; }
    public List<SBQQ__QuoteLine__c> QuoteLines;
    public List<SBQQ__QuoteLine__c> QuoteLinesAll;
    public Date jobs_start_date ;
    public Boolean showJobs {get; set;}
    public Boolean Distribution_Found {get; set;}
    public List<SelectOption> bundles = new List<SelectOption>();
    public List<jobWrapper> lcljobs { get; set;}

    // seed quote lines
    public SBQQ__QuoteLine__c SeedBundleFirstLine;
    public List<SBQQ__QuoteLine__c> SeedBundleSecondLines;
    public List<SBQQ__QuoteLine__c> SeedBundleThirdLines;

    // seed distribution
    public ZVP_Sales_Line_Header__c SeedSalesLineHeader;
    public List<ZVP_Distribution_Version__c> SeedDistributionVersions;
    public List<ZVP_Job_NTA_Selection__c> SeedJobNTASelections;
    public static String SeeddistBaseFranchise;            // First Local or Earliest Outbound Franchise
    
    // cloned quote lines
    public List<SBQQ__QuoteLine__c> ClonedFirstLines;
    public List<SBQQ__QuoteLine__c> ClonedSecondLines;
    public List<SBQQ__QuoteLine__c> ClonedThirdLines;

    // cloned distribution
    public List<ZVP_Sales_Line_Header__c> ClonedSalesLineHeaders;
    public List<ZVP_Distribution_Version__c> ClonedDistributionVersions;
    public Map<String, ZVP_Sales_Line_Header__c> ClonedHeaderIdToClonedHeaderMap;
    public Map<String, List<ZVP_Distribution_Version__c>> ClonedHeaderIdToClonedVersionsMap;
    public List<ZVP_Job_NTA_Selection__c> ClonedJobNTASelections;

    // projections info
    public static Map<String, ZVP_Job__c> FutureJobs;
    public static Map<String, List<ZVP_Job__c>> FutureJobs2;
    public static List<ZVP_Job__c> baseLineFranJobs;
    public static Map<Id, Map<String, ZVP_JobNTA__c>> JobToNtaToJobNtaMap;
    public static Map<Id,ZVP_Job__c> jobMaster;
    public static Map<Integer,List<ZVP_Job__c>> jobMatrix;  // Monthly and Each Franchise Job
    public static Map<String,List<ZVP_Job__c>> franjobMaster;
    public static Map<String,Integer>  mpCycles = New Map<String,Integer>();
    public static Set<Integer> reviewMonths = New Set<Integer>();
    public static Set<Id> excludeJobIds = New Set<Id>();

    public List<String> QuoteLineFields;
    public static Decimal NextLineNumber;

    public String Solo_Cal_name = '';
    public Boolean Solo_SeedBundle_Selected = false;

    public  List<SelectOption> getListBundles(){
        return bundles;
    }

    // Gates the Clone button. Returns true only when every required input is supplied
    // and the action has not already been submitted.
    public Boolean getCanClone() {
        if (isDisabled == true) return false;                                   // Already clicked
        if (String.isBlank(selectedBundle)) return false;                       // Source bundle not chosen
        if (Distribution_Found == false) return false;                          // Missing SLH on selected bundle
        if (Quote == null) return false;
        if (showJobs == true) {                                                 // Local jobs visible: need >=1 selected
            return getNumOfJobsSelected() > 0;
        }
        return Quote.ZVP_Frequency__c != null && Quote.ZVP_Frequency__c > 0;
    }

    public  List<SelectOption> findListBundles() 
    {
       // List<SelectOption> bundles = new List<SelectOption>();

        Integer count = 0;
        for(SBQQ__QuoteLine__c ql : [Select Id, Name,  SBQQ__Number__c, SBQQ__Product__r.Name,  SBQQ__Quantity__c,   SBQQ__StartDate__c ,
                                    SBQQ__ProductFamily__c  , ZVP_Sales_Line_Header__c
                                from SBQQ__QuoteLine__c
                                    WHERE SBQQ__Quote__c = :QuoteId
                                    and SBQQ__StartDate__c <> null
                                    and SBQQ__RequiredBy__c = null Order by SBQQ__Number__c ]){
            count++;
            bundles.add(new SelectOption(ql.Name,  ql.SBQQ__Number__c + ':' + ql.SBQQ__Product__r.Name + '-' + ql.SBQQ__StartDate__c.format()  ));
            if ( count == 1 ){
                selectedBundle = ql.Name;
               
            } 

        }       // QL

       
            find_selected_bundle_info(selectedBundle);
            system.debug('showJobs:' + jobs_start_date +  showJobs);
            findlocal_jobs();

        return bundles;
    }

    public CloneQuoteLineWithRelatedController() {

        QuoteId = (Id) ApexPages.currentPage().getParameters().get('qid');
        Quote = GetQuote(QuoteId);

        GetObjectFields();
        lcljobs = new List<jobWrapper>();
        Quote.ZVP_Frequency__c = Quote.ZVP_Frequency__c -1;
        isDisabled = false;
    }

    public CloneQuoteLineWithRelatedController(Id quoteIdParam) {

        QuoteId = quoteIdParam;
        Quote = GetQuote(QuoteId);
        GetObjectFields();
        Quote.ZVP_Frequency__c = Quote.ZVP_Frequency__c -1;
        isDisabled = false;
    }

    public PageReference CloneLinesWithRelated() {
        System.debug('Quote Id: ' + QuoteId);
        System.debug('selectedBundle: ' + selectedBundle);
        System.debug('keepSameStDate: ' + keepSameStDate);
        System.debug('keepSameDealName: ' + keepSameDealName);

        isDisabled = true;

        Date startJobsDate;
        Date End_jobs_date;

        if ( selectedBundle == null ) return redirectToQLE(QuoteId);
        if(keepSameDealName == null) keepSameDealName = false;

        // Get All QL by Qid
        QuoteLinesAll = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c', '', 'WHERE SBQQ__Quote__c = \'' + QuoteId + '\' ORDER BY SBQQ__Number__c');
        NextLineNumber = (QuoteLinesAll[(QuoteLinesAll.size() - 1)].SBQQ__Number__c + 1);
        QuoteLines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c', '',
                        'WHERE SBQQ__Quote__c = \'' + QuoteId + '\'' +
                        ' and ( Name  = \'' + selectedBundle + '\'' + 
                        '  or SBQQ__RequiredBy__r.Name = \'' + selectedBundle + '\'' +
                        '  or SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.Name = \'' + selectedBundle + '\' ) ' +
                        ' ORDER BY SBQQ__Number__c');

        if (QuoteLines.size() == 0)  return redirectToQLE(QuoteId);

        // Find Number of Jobs Selected If any
        if ( showJobs == true){
            Quote.ZVP_Frequency__c = getNumOfJobsSelected() + 1;       // Add Source Bundle 
            for ( jobWrapper lj:lcljobs){    // Fill Exluded Jobs List , so it will Skip in Clone
                if ( lj.selected == false){
                    excludeJobIds.add(lj.job.id);
                }
                else {
                    End_jobs_date = lj.job.ZVP_MailDate__c;
                }
                    
            }
        } else {
            Quote.ZVP_Frequency__c =  Quote.ZVP_Frequency__c + 1; //Add source bundle 
        }
        if ( Quote.ZVP_Frequency__c == 1 ) return redirectToQLE(QuoteId);   // No Extra Clone Req

        // Determine Solo Calendar , if Seed Bundle is Solo
        for (SBQQ__QuoteLine__c quoteLine: QuoteLines ){
            if ( !quoteLine.SBQQ__ProductCode__c.contains('SOLO_Postcard') ) Continue;      // Not Post Card
            Solo_SeedBundle_Selected = true;
            if ( quoteLine.SBQQ__ProductCode__c.contains ('Life_Event') ) { 
                Solo_Cal_name = 'ZVP_C2-Solo Life Event Schedule';
            }
            else {  // Reg Solo
                Solo_Cal_name = 'ZVP_C3-Solo Schedule';
                }
        }   // Seed QL Lines


            // Get seed bundle
            SetSeedBundleQuoteLines(QuoteLines);


            // Get Current Distribution
            PopulateSeedDistributionRecords();

            // Read Dist and Projections only When Seed Bundle Has SLH
            Set<Id> SeedSlhIds = CPQ_Utils.getIdSetFromList(QuoteLines, 'ZVP_Sales_Line_Header__c');
            if ( SeedSlhIds?.size() > 0){       // SLH Exists
                system.debug('Read Dist From SLH:' + SeedSlhIds);
            // Query Future jobs w/ ntas
            Set<String> franchiseIds = new Set<String>();
            Set<String> NTAs = new Set<String>();
            Set<String> Brands = new Set<String>();
            franchiseIds.add(Quote.ZVP_Franchise_Account_Number__c);    // Account Franchise
            

            for (ZVP_Job_NTA_Selection__c selectedNTA : SeedJobNTASelections) {
                franchiseIds.add(selectedNTA.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber);  // Mailing Franchise
                NTAs.add(selectedNTA.ZVP_JobNTA__r.ZVP_NTA__c);
                Brands.add(selectedNTA.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c);
            }
            System.debug('NTAs:' + NTAs);
            System.debug('Brands:' + Brands);

            // Use Base Franchise as Local or Earliest Outbound Franchise
            for (ZVP_Job_NTA_Selection__c selectedNTA : SeedJobNTASelections) {
                if ( selectedNTA.ZVP_Distribution_Type__c == 'Local')
                SeeddistBaseFranchise = selectedNTA.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber;
            }

            if ( SeeddistBaseFranchise == null && SeedJobNTASelections.size() > 0)
                SeeddistBaseFranchise = SeedJobNTASelections[0].ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber;

            // Use Earliest JOb Mail Date as Starting Job , If No Dist Use Quote Start Date

            if ( SeedJobNTASelections.size() > 0)
                startJobsDate = SeedJobNTASelections[0].ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c;
            else
                startJobsDate =  Quote.SBQQ__StartDate__c;
            
            Integer num_months = (Integer) Quote.ZVP_Frequency__c;
            if ( End_jobs_date <> null)
                num_months = startJobsDate.monthsBetween(End_jobs_date) + 1;
            //    List<object> jobsWithNTAResults = new List<object> (); 
            List<object> jobsWithNTAResults = CloneDistributionHandler.GetFutureJobsWithNTAs(franchiseIds,
                                                SeeddistBaseFranchise, startJobsDate , 
                                                NTAs,Brands, excludeJobIds,
                                                num_months);
      
            FutureJobs = (Map<String, ZVP_Job__c>) jobsWithNTAResults[0];
            JobToNtaToJobNtaMap = (Map<Id, Map<String, ZVP_JobNTA__c>>) jobsWithNTAResults[1];
            FutureJobs2 = (Map<String, List<ZVP_Job__c>>) jobsWithNTAResults[2];
            baseLineFranJobs = (List<ZVP_Job__c>) jobsWithNTAResults[3];
            jobMaster = (Map<Id,ZVP_Job__c> ) jobsWithNTAResults[4];
            jobMatrix = (Map<Integer,List<ZVP_Job__c>>) jobsWithNTAResults[5];
            franjobMaster = ( Map<String,List<ZVP_Job__c>> ) jobsWithNTAResults[6];
            mpCycles = (Map<String,Integer>) jobsWithNTAResults[7];

            // Add 0th Month as Base Jobs in Job Matrix. Note Already Base Fran Job Added First in Each Month bucket
            Set<Id> nonBaseJobs = new Set<Id>();
            Set<String> nonBaseFrans = new Set<String>();
            for (ZVP_Job_NTA_Selection__c selectedNTA : SeedJobNTASelections){
                if (selectedNTA.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber <> SeeddistBaseFranchise  ){
                    nonBaseJobs.add(selectedNTA.ZVP_JobNTA__r.ZVP_Job__c);
                    nonBaseFrans.add(selectedNTA.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber);
                }
                    
            }
            // Add All Non-Base Fran Jobs to 0th Month Bucket
            for(Id idkey: nonBaseJobs){
                jobMatrix.get(0).add(jobMaster.get(idkey)) ; 
            }
            // For Each Non-Base Franchises Add Next Job to Nearest Monthly Bucket by Considering Days Gap Between Seeded Jobs
            
            for (String fran: nonBaseFrans) {
                ZVP_Job__c seedNonBaseJob;
                ZVP_Job__c seedBaseJob;
                for (ZVP_Job__c NonBasej: franjobMaster.get(fran) ){
                    system.debug('NonBasejL' + NonBasej);
                    // Skip the Job that is Booked in Seed List
                    if ( nonBaseJobs.contains(NonBasej.Id) ){
                        seedNonBaseJob = NonBasej;
                        Continue;
                    } 
                    if ( seedNonBaseJob == null) Continue;  // NonBase Seed Job Not Found , could be Earlier Job 
                    Integer closestBaseJobIndex = 0;
                    Integer daysGap = 9999;
                        // For Each Monthly Bucket find Closest MailDate Job (Skip 0 for Seed Dist)
                    for (Integer i = 1; i < baseLineFranJobs.size(); i++) {
                        ZVP_Job__c bj = jobMatrix.get(i)[0];    // Base Franchise Job
                        seedBaseJob = jobMatrix.get(0)[0];      // Base Fran Seed Job
                        system.debug('seedBaseJob:' + seedBaseJob);
                        system.debug('seedNonBaseJob:' + seedNonBaseJob);
                        Integer daysGapSeedJobs = seedBaseJob?.ZVP_MailDate__c.daysBetween(seedNonBaseJob?.ZVP_MailDate__c);
                        if ( math.abs(bj.ZVP_MailDate__c.daysBetween(NonBasej.ZVP_MailDate__c) - daysGapSeedJobs ) < daysGap ){
                            // makesure There is MP Cycles Gap between should be <= 5
                            Integer bjMpIndex = mpCycles.get( (Integer) bj.ZVP_MP_YEAR__c + '-' + (Integer) bj.ZVP_MP_CYCLE__c);
                            Integer NonbjMpIndex = mpCycles.get( (Integer) NonBasej.ZVP_MP_YEAR__c + '-' + (Integer) NonBasej.ZVP_MP_CYCLE__c);
                            system.debug('MP Cycle Gap:' + bjMpIndex + NonbjMpIndex );
                            if ( math.abs( bjMpIndex - NonbjMpIndex) > 5)   Continue;
                            closestBaseJobIndex = i; 
                            daysGap = math.abs(bj.ZVP_MailDate__c.daysBetween(NonBasej.ZVP_MailDate__c) - daysGapSeedJobs) ;
                        }
                        else {
                            break;      // New Gap is bigger than Previous Smallest, so Exit loop
                        }
                    }  
                    // If Found then Add new Non-Base Fran job to Monthly Bucket List
                    if ( closestBaseJobIndex > 0){
                        jobMatrix.get(closestBaseJobIndex).add(NonBasej) ; 
                        system.debug('NonBase Job Added:' + closestBaseJobIndex + NonBasej);
                    }
                            


                }   // For Each Job in Order
            }       // for all NonBase Fran
        }   // Seed SLH Exists 

            system.debug('jobMatrix Final:' + jobMatrix);

            if (ValidateCloneScenario(QuoteLinesAll, (Integer) Quote.ZVP_Frequency__c, SeedJobNTASelections.size())) {
                // copy QLs (blacklist both header ids)
                CloneBundleToFrequency(SeedBundleFirstLine, SeedBundleSecondLines, SeedBundleThirdLines, 
                            (Integer) Quote.ZVP_Frequency__c, 
                            FutureJobs, JobToNtaToJobNtaMap);

                // insert 6 sets of records
                InsertNewRecords();
            }
        

        return redirectToQLE(QuoteId);
    }

    private void PopulateSeedDistributionRecords() {
        List<SBQQ__QuoteLine__c> distLines = new List<SBQQ__QuoteLine__c>();
        distLines.add(SeedBundleFirstLine);
        distLines.addAll(SeedBundleSecondLines);
        List<Object> results = CloneDistributionHandler.QueryCurrentDistribution(CPQ_Utils.getIdSetFromList(distLines, 'ZVP_Sales_Line_Header__c'));

        List<ZVP_Sales_Line_Header__c> headerResults = (List<ZVP_Sales_Line_Header__c>) results[0];
        List<ZVP_Distribution_Version__c> versionResults = (List<ZVP_Distribution_Version__c>) results[1];
        List<ZVP_Job_NTA_Selection__c> distResults = (List<ZVP_Job_NTA_Selection__c>) results[2];

        if (!headerResults.isEmpty()) {
            SeedSalesLineHeader = headerResults[0];
        }
        SeedDistributionVersions = versionResults;
        SeedJobNTASelections = distResults;
        
    }

    private void SetSeedBundleQuoteLines(List<SBQQ__QuoteLine__c> quoteLs) {
        SeedBundleFirstLine = quoteLs[0];
        SeedBundleSecondLines = new List<SBQQ__QuoteLine__c>();
        SeedBundleThirdLines = new List<SBQQ__QuoteLine__c>();

        for (Integer i = 1; i < quoteLs.size(); i++) {
            if (quoteLs[i].SBQQ__RequiredBy__c == null) {
                break;
            } else if (quoteLs[i].SBQQ__RequiredBy__c == SeedBundleFirstLine.Id) {
                SeedBundleSecondLines.add(quoteLs[i]);
            } else {
                SeedBundleThirdLines.add(quoteLs[i]);
            }
        }
    }

    private Boolean ValidateCloneScenario(List<SBQQ__QuoteLine__c> qls, Integer frequency, Integer distRecordCount) {
        Boolean shouldClone = true;


        // Prevent timeout on too large of clone
        shouldClone = shouldClone && ((distRecordCount * (frequency - 1)) <= 2750);

        return shouldClone;
    }

    private void CloneBundleToFrequency(SBQQ__QuoteLine__c seedFirstLine,
                List<SBQQ__QuoteLine__c> seedSecondLines, 
                List<SBQQ__QuoteLine__c> seedThirdLines,
                Integer frequency, 
                Map<String, ZVP_Job__c> jobs,
                Map<Id, Map<String, ZVP_JobNTA__c>> JobToNtaToJobNtaMap) {

        ClonedFirstLines = new List<SBQQ__QuoteLine__c>();
        ClonedSecondLines = new List<SBQQ__QuoteLine__c>();
        ClonedThirdLines = new List<SBQQ__QuoteLine__c>();
        ClonedSalesLineHeaders = new List<ZVP_Sales_Line_Header__c>();
        ClonedDistributionVersions = new List<ZVP_Distribution_Version__c>();
        ClonedHeaderIdToClonedHeaderMap = new Map<String, ZVP_Sales_Line_Header__c>();
        ClonedHeaderIdToClonedVersionsMap = new Map<String, List<ZVP_Distribution_Version__c>>();
        ClonedJobNTASelections = new List<ZVP_Job_NTA_Selection__c>();

        for (Integer i = 1; i < frequency; i++) {
            Integer CloneFreqStep = 0;

            if ( keepSameStDate == false ){
                CloneFreqStep = i;
            }

            CloneBundle(seedFirstLine, seedSecondLines, seedThirdLines, jobs, 
                JobToNtaToJobNtaMap,  CloneFreqStep);
        }
    }

    private void CloneBundle(SBQQ__QuoteLine__c seedFirstLine, List<SBQQ__QuoteLine__c> seedSecondLines, List<SBQQ__QuoteLine__c> seedThirdLines,
            Map<String, ZVP_Job__c> jobs,
            Map<Id, Map<String, ZVP_JobNTA__c>> JobToNtaToJobNtaMap,
            Integer mailingPeriodOffset) {
        List<SBQQ__QuoteLine__c> clonedBundleLines = new List<SBQQ__QuoteLine__c>();

        // Clone Line
        SBQQ__QuoteLine__c nql1 = CloneQuoteLine(seedFirstLine, quoteLineFields);

        // Create fake parent Id, used if child lines exist
        Long currentTimeMillis = System.currentTimeMillis();
        String cloneId1 = QuoteId + '-' + currentTimeMillis + '-' + NextLineNumber;
        nql1.ZVP_ParentCloneId__c = cloneId1;

        // Clone dist records (if any) and save reference to header
        List<object> cloneDistResults;
        if(SeedSalesLineHeader != null){
            cloneDistResults = CloneDistributionHandler.CloneDistributionRecords(SeedSalesLineHeader, SeedDistributionVersions, SeedJobNTASelections,
                    ClonedSalesLineHeaders, ClonedDistributionVersions, ClonedJobNTASelections,
                    FutureJobs, JobToNtaToJobNtaMap, mailingPeriodOffset,
                    ClonedHeaderIdToClonedHeaderMap, ClonedHeaderIdToClonedVersionsMap);
            CloneDistributionHandler.SetQuoteLineHeaderAndDistAndDates(cloneDistResults, nql1,Quote, seedFirstLine.ZVP_Sales_Line_Header__c, null, SeedSalesLineHeader.Id);
            if ( nql1.ZVP_Line_Needs_Sales_Line_Header__c == true &&
                nql1.SBQQ__ProductCode__c <> 'Digital_Package' && 
                reviewMonths.contains(mailingPeriodOffset))
                nql1.ZVP_Dist_Review_Required__c = true;        // Set Review Required
        }

        // Set next number

        nql1.SBQQ__Number__c = NextLineNumber;
        NextLineNumber++;

        // Add to insert list
        ClonedFirstLines.add(nql1);
        clonedBundleLines.add(nql1);

        // Repeat steps for child lines
        for (SBQQ__QuoteLine__c seedSecondLine : seedSecondLines) {
            if (seedSecondLine.SBQQ__RequiredBy__c <> seedFirstLine.Id) Continue;
                SBQQ__QuoteLine__c nql2 = CloneQuoteLine(seedSecondLine, quoteLineFields);

                String cloneId2 = QuoteId + '-' + currentTimeMillis + '-' + NextLineNumber;
                nql2.ZVP_ParentCloneId__c = cloneId2;

                // Create fakeParent reference. Use Id from previous parent tier
                // This technique is used so that parent and child lines can be inserted in a single DML statement
                nql2.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);
                if ( SeedSalesLineHeader != null)
                    CloneDistributionHandler.SetQuoteLineHeaderAndDistAndDates(cloneDistResults, nql2,Quote, seedSecondLine.ZVP_Sales_Line_Header__c, nql1, SeedSalesLineHeader.Id);

                if (nql2.ZVP_Line_Needs_Sales_Line_Header__c == true &&
                    nql2.SBQQ__ProductCode__c <> 'Digital_Package' &&
                    reviewMonths.contains(mailingPeriodOffset) )
                nql2.ZVP_Dist_Review_Required__c = true;        // Set Review Required
                
                nql2.SBQQ__Number__c = NextLineNumber;
                NextLineNumber++;

                keepSameStDate_proc(seedSecondLine, nql2);
                // Add to insert list
                ClonedSecondLines.add(nql2);
                clonedBundleLines.add(nql2);

                for (SBQQ__QuoteLine__c seedThirdLine : seedThirdLines) {
                    if (seedThirdLine.SBQQ__RequiredBy__c <> seedSecondLine.Id) continue;
                        SBQQ__QuoteLine__c nql3 = CloneQuoteLine(seedThirdLine, quoteLineFields);

                        nql3.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId2);
                        if ( SeedSalesLineHeader != null)
                            CloneDistributionHandler.SetQuoteLineHeaderAndDistAndDates(cloneDistResults, nql3,Quote, seedThirdLine.ZVP_Sales_Line_Header__c, nql2, SeedSalesLineHeader.Id);

                        nql3.SBQQ__Number__c = NextLineNumber;
                        NextLineNumber++;

                        keepSameStDate_proc(seedThirdLine, nql3);
                        // Add to insert list
                        ClonedThirdLines.add(nql3);
                        clonedBundleLines.add(nql3);

                }   // Third Line

                keepSameStDate_proc(seedSecondLine, nql2);       // Call One more time after Level 3 Calc
            
        }   // Second Lines

        CloneDistributionHandler.SetDatesByDistribution(clonedBundleLines, cloneDistResults, jobs, Quote.ZVP_Franchise_Account_Number__c, mailingPeriodOffset);
        keepSameStDate_proc(seedFirstLine, nql1);
       // Apply Next Valid Date for Solo , NOT Apply for Life Events
        if ( keepSameStDate  == false && Solo_SeedBundle_Selected == true && 
            Solo_Cal_name == 'ZVP_C3-Solo Schedule' ) {
            determine_solo_Event_date(clonedBundleLines);  // Pass All New Lines
        }
    
        
    }

    private SBQQ__QuoteLine__c CloneQuoteLine(SBQQ__QuoteLine__c seedQuoteLine, List<String> quoteLineFields) {
        SBQQ__QuoteLine__c newQL = new SBQQ__QuoteLine__c(SBQQ__Quote__c = seedQuoteLine.SBQQ__Quote__c);
        newQL = (SBQQ__QuoteLine__c) CPQ_Utils.clone(seedQuoteLine, newQL, quoteLineFields);

        newQL.ZVP_Print_Dist_Qty__c = 0;
        newQL.ZVP_StartDateFromDistribution__c = null;
        newQL.ZVP_EndDateFromDistribution__c = null;
        newQL.SBQQ__Source__c = null;
        newQl.ZVP_Sales_Promo__c = null;
        newQl.SBQQ__EndDate__c = null;
        newQl.ZVP_Desoto_Scenario__c = null;
		
        if(!keepSameDealName) newQL.ZVP_Bundle_Deal_Name__c = null;
//        newQL.SBQQ__PriorQuantity__c = null; // Like a New Line
        return newQL;
    }

    private void InsertNewRecords() {
        Savepoint sp = Database.setSavepoint();

        try {
            // Disable CPQ triggers to prevent calculator service failures
            SBQQ.TriggerControl.disable();

            // minimize time between inserts in case error or governor limit
            System.debug('Inserting Sales Line Headers' + ClonedSalesLineHeaders);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedSalesLineHeaders, true), 'Sales Line Headers');
            CloneDistributionHandler.UpdateDistributionRelationships(ClonedHeaderIdToClonedHeaderMap, ClonedHeaderIdToClonedVersionsMap);
            System.debug('Inserting Quote Lines 1' + ClonedFirstLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedFirstLines, true), 'Quote Lines 1');
            System.debug('Inserting Quote Lines 2' + ClonedSecondLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedSecondLines, true), 'Quote Lines 2');
            System.debug('Inserting Quote Lines 3' + ClonedThirdLines);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedThirdLines, true), 'Quote Lines 3');
            System.debug('Inserting Distribution Versions' + ClonedDistributionVersions);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedDistributionVersions, true), 'Distribution Versions');
            System.debug('Inserting Job NTA Selections' + ClonedJobNTASelections);
            CPQ_Utils.CheckSaveResults(Database.insert(ClonedJobNTASelections, true), 'Job NTA Selections');

        } catch (exception e) {
            Database.rollback(sp);
            SBQQ.TriggerControl.enable();
            throw e;
        } finally {
            // Turn CPQ triggers back on
            SBQQ.TriggerControl.enable();
            // Calculate Quote Now
            quote.ZVP_Run_Calculator_Now__c = !quote.ZVP_Run_Calculator_Now__c; // toggle Run Calc
            update quote;   
        }
    }

    private void GetObjectFields() {
        QuoteLineFields = GetQuoteLineFields();
    }

    private static List<String> GetQuoteLineFields() {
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
        blackListFields.add('ZVP_ParentCloneId__c');
        blackListFields.add('ZVP_Staff_Sales_Header__c');
        blackListFields.add('ZVP_Sales_Line_Header__c');
        blackListFields.add('SBQQ__PriorQuantity__c');
        blackListFields.add('SBQQ__Existing__c');
        blackListFields.add('ZVP_Original_Quote_Line_Start_Date__c');
        blackListFields.add('ZVP_List_ID__c');
        blackListFields.add('ZVP_List_Request__c');
        blackListFields.add('ZVP_Ad_Request__c');

        return CPQ_Utils.getAllFieldsExceptBlacklist('SBQQ__QuoteLine__c', blackListFields, true);
    }

    public SBQQ__Quote__c GetQuote(Id quoteId) {
        return [SELECT Id, SBQQ__StartDate__c, ZVP_Franchise_Account_Number__c, ZVP_Frequency__c,
                    SBQQ__Account__c, ZVP_Run_Calculator_Now__c,
                    ZVP_Account_Name__c
                FROM SBQQ__Quote__c
                WHERE Id = :quoteId];
    }

    public void determine_solo_Event_date(List<SBQQ__QuoteLine__c> QuoteLines){

        for ( SBQQ__QuoteLine__c QuoteLine: QuoteLines){
            date stdate = quoteLine.SBQQ__StartDate__c;  
            Datetime event_stDatetime = [Select Id, StartDateTime,  EndDateTime  from Event 
                                                where ZVP_Owner_Name__c  = :Solo_Cal_name
                                                and StartDateTime >= :stdate 
                                                order by StartDateTime 
                                                Limit 1]?.StartDateTime;
                system.debug('event_stDatetime:' + event_stDatetime);
 
                quoteLine.SBQQ__StartDate__c = event_stDatetime?.dateGMT(); 
        }   // QL
    }

    public Pagereference doloadinit(){
        System.debug('doloadinit start...');
        bundles = findListBundles();
        return null;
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

    private void keepSameStDate_proc(SBQQ__QuoteLine__c seedQl, SBQQ__QuoteLine__c newQl){
            if ( keepSameStDate  == true) {
                system.debug('keepSameStDate' + keepSameStDate);
            system.debug('St Date:' +newQl.SBQQ__StartDate__c + seedQl.SBQQ__StartDate__c );
            newQl.SBQQ__StartDate__c = seedQl.SBQQ__StartDate__c;
            newQl.ZVP_StartDateFromDistribution__c = seedQl.ZVP_StartDateFromDistribution__c;
            newQl.ZVP_EndDateFromDistribution__c = seedQl.ZVP_EndDateFromDistribution__c;
            //newQl.SBQQ__EndDate__c = seedQl.SBQQ__EndDate__c;
        }
    }

    
 
    public void findlocal_jobs(){
        
        System.debug('local_jobs Start.....');
        lcljobs = new List<jobWrapper>();
        if ( showJobs == false) return ;        // No Jobs

        system.debug('jobs_start_date:' + jobs_start_date);
        for ( ZVP_Job__c j : [select Id , Name ,ZVP_NumberofNTAs__c, ZVP_Mail_Date_Formatted__c, ZVP_MailDate__c, 
                ZVP_InhomeDt1__c,ZVP_MP_Year_Month__c, ZVP_Franchise_ID__c  
                from ZVP_Job__c  
                where ZVP_Franchise_ID__c = :Quote.ZVP_Franchise_Account_Number__c 
                and ZVP_MailDate__c > :jobs_start_date
                and ZVP_MailDate__c >= today 
                and ZVP_Delete_Flag__c = false  // Non-Deletd
                order by ZVP_MailDate__c limit 24] ){
                    lcljobs.add(new jobWrapper(j));
                }
        integer count = 0; 
        for (jobWrapper j: lcljobs )  {
            count++;
            if ( count > Quote.ZVP_Frequency__c){
                j.selected = false;
            }
        }      
        
    }
    public Integer getNumOfJobsSelected(){
       Integer jobSelected = 0;
       for (jobWrapper j: lcljobs){
           if (j.selected)  jobSelected++;
       }
       return jobSelected;
    }
    public void  change()
    {
        system.debug('Change .....' + selectedBundle);
        
        find_selected_bundle_info(selectedBundle);
 
        if  ( keepSameStDate == true ) {
            showJobs = false;
            return ;
        }

        findlocal_jobs();   // Find Local Jobs based on Local St Date
        system.debug('Change showJobs:' + QuoteLines.size() +  showJobs);
    }

    public void find_selected_bundle_info(String selectedBundle){

        Integer count = 0 ;
        Boolean isLocalLineExists = false;
        // Find Local Earliest Date, If any
        Distribution_Found = true;
        showJobs = false;
        QuoteLines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c', '',
                        'WHERE SBQQ__Quote__c = \'' + QuoteId + '\'' +
                        ' and ( Name  = \'' + selectedBundle + '\'' + 
                        '  or SBQQ__RequiredBy__r.Name = \'' + selectedBundle + '\'' +
                        '  or SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.Name = \'' + selectedBundle + '\' ) ' +
                        ' ORDER BY SBQQ__Number__c');
        for (SBQQ__QuoteLine__c ql: QuoteLines ){
            count++;
            if ( count == 1){
                jobs_start_date =  ql.SBQQ__StartDate__c;
            }
                
            if ( ql.SBQQ__ProductFamily__c == 'Valpak Print' ||  ql.SBQQ__ProductFamily__c == 'Clipper Print'){
                showJobs = true;
                if ( ql.ZVP_Line_Needs_Sales_Line_Header__c == true && ql.ZVP_Sales_Line_Header__c == null ){
                    Distribution_Found = false;
                    
                }
            
            }

            // Use Local Date as Start Date
            if ( ql.ZVP_Distribution_Type__c == 'Local'){
                jobs_start_date =  ql.SBQQ__StartDate__c;
                isLocalLineExists = true;
            }
        }
        if (Distribution_Found == false )
            showJobs = false;               // Don't Show Jobs when No Distribution at Selected Bundle
        if ( isLocalLineExists == false)
            showJobs = false;               // No Local Product in Selected Bundle so Don't show Jobs

    }
    public class jobWrapper {
        public ZVP_Job__c job { get; set; }
        public Boolean selected { get; set; }
    
        public jobWrapper(ZVP_Job__c j) {
            this.job = j;
            this.selected = true;
        }
    }



}