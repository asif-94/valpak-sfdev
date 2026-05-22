/**
 * Created by pmelech on 5/9/2019.
 */

public without sharing class CloneDistributionHandler {



    public static List<Object> QueryCurrentDistribution(Set<Id> headerIds) {
        if(headerIds.size() <= 0){
            return new List<Object>{new List<ZVP_Sales_Line_Header__c>(), new List<ZVP_Distribution_Version__c>(), new List<ZVP_Job_NTA_Selection__c>()};
        }

        // Query Headers
        String headerIdStr = String.join(new List<Id>(headerIds), '\',\'');
        List<ZVP_Sales_Line_Header__c> headerResults = CPQ_Utils.queryAllSObjectFields('ZVP_Sales_Line_Header__c', '', 'WHERE Id IN (\'' + headerIdStr + '\')');

        // Query Versions
        List<ZVP_Distribution_Version__c> versionResults = CPQ_Utils.queryAllSObjectFields('ZVP_Distribution_Version__c', '', 'WHERE ZVP_Sales_Line_Header__c IN (\'' + headerIdStr + '\')');

        // Query Job NTA selections
        List<ZVP_Job_NTA_Selection__c> distResults = CPQ_Utils.queryAllSObjectFields('ZVP_Job_NTA_Selection__c',
                ', ZVP_JobNTA__r.ZVP_NTA__c, ZVP_JobNTA__r.ZVP_Job__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_MONTH__c,  ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_YEAR__c, ' +
                ' ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_Year_Month__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_CYCLE__c,ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, ' +
                ' ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, ' +
                ' ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c, ZVP_JobNTA__r.ZVP_NTA_Qty__c  ' ,
                'WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN (\'' + headerIdStr + '\') order by ZVP_Mail_Date__c ');

        return new List<object>{headerResults, versionResults, distResults};
    }

    public static List<object> GetFutureJobsWithNTAs(Set<String> FranchiseIds, String distBaseFranchise, Date lowerBoundary, 
                                                        Set<String> NTAs, Set<String> Brands, Set<Id> excludeJobIds,
                                                        Integer num_months) {
        // this query could fail for a national ad depending on the state of projections (limit 50,000 rows)
        System.debug('Querying jobs for the following franchises: ' + FranchiseIds);
        System.debug('Querying jobs for lowerBoundary: ' + lowerBoundary);
        Date End_date = lowerBoundary.addDays( num_months * 30) + 31;     // Read All Projections upto Number Months + 1
        List<ZVP_Job__c> jobs = [
                SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__r.AccountNumber,ZVP_is_Clipper_Magazine__c,ZVP_Brand__c,
                        ZVP_MP_MONTH__c, ZVP_MP_YEAR__c,ZVP_MP_CYCLE__c,ZVP_MP_Year_Month__c
                FROM ZVP_Job__c
                WHERE ZVP_MailDate__c >= :lowerBoundary
                AND ZVP_MailDate__c <= :End_date           // Up to Months + 1
                AND ZVP_Delete_Flag__c = false
                AND ZVP_Brand__c in :Brands 
                AND ZVP_Franchise__r.AccountNumber IN :FranchiseIds
                AND ( NOT ID in :excludeJobIds )        // Exclude Local Jobs, If any
                ORDER BY ZVP_MailDate__c
        ];

        // Read All NTAs for the Jobs up to 50,000 Records 
        Set<Id> jIds = CPQ_Utils.getIdSetFromList(jobs, 'Id');
        Map<String, List<ZVP_JobNTA__c>> jobNtasMap = (Map<String,List<ZVP_JobNTA__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(
                                                                    [SELECT Id, Name, ZVP_NTA__c, ZVP_Job__c  , ZVP_NTA_Qty__c
                                                                        FROM ZVP_JobNTA__c
                                                                        WHERE ZVP_Job__c in :jIds
                                                                        and ZVP_Delete_Flag__c = false
                                                                        and ZVP_NTA__c in :NTAs
                                                                        order by ZVP_Job__r.ZVP_MailDate__c , Name
                                                                        Limit 50000], 'ZVP_Job__c')   ;

        List<ZVP_Job__c> baseLineFranJobs = new List<ZVP_Job__c>();
        Map<Id,ZVP_Job__c> jobMaster = new Map<Id,ZVP_Job__c>(); 
        Map<String,List<ZVP_Job__c>> franjobMaster = new Map<String,List<ZVP_Job__c>>(); 
        Map<String, ZVP_Job__c> jobsMap = new Map<String, ZVP_Job__c>();
        Map<String, List<ZVP_Job__c>> jobsMap2 = new Map<String, List<ZVP_Job__c>>();
        Map<Id, Map<String, ZVP_JobNTA__c>> jobToNtaToJobNtaMap = new Map<Id, Map<String, ZVP_JobNTA__c>> ();
        
        franjobMaster = (Map<String,List<ZVP_Job__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(jobs,'ZVP_Franchise__r.AccountNumber');

        for (ZVP_Job__c job : jobs) {
            String mapkey = job.ZVP_Franchise__r.AccountNumber + '___' + job.ZVP_MP_MONTH__c + '___' + job.ZVP_MP_YEAR__c;
            jobsMap.put(mapkey, job);
            jobMaster.put(job.id, job);


            if(!jobsMap2.containsKey(mapkey)) {
                jobsMap2.put(mapkey, new List<ZVP_Job__c>());
            }
            jobsMap2.get(mapkey).add(job);
            if ( job.ZVP_Franchise__r.AccountNumber == distBaseFranchise )
                baseLineFranJobs.add(job);
            Map<String, ZVP_JobNTA__c> ntaToJobNtaMap = new Map<String, ZVP_JobNTA__c>();
            if ( jobNtasMap.get(job.Id) <> null){
                for (ZVP_JobNTA__c jobNta : jobNtasMap.get(job.Id)) {
                    ntaToJobNtaMap.put(jobNta.ZVP_NTA__c, jobNta);
                }
            }
            /*
            for (ZVP_JobNTA__c jobNta : job.Job_NTAs__r) {
                ntaToJobNtaMap.put(jobNta.ZVP_NTA__c, jobNta);
            }
            */
            jobToNtaToJobNtaMap.put(job.Id, ntaToJobNtaMap);
        }

         // Add Base Line Franchise Jobs to Each Month as Job Matrix
        Map<Integer,List<ZVP_Job__c>> jobMatrix = new Map<Integer,List<ZVP_Job__c>>();
        for (Integer i = 0; i < baseLineFranJobs.size(); i++) {
            jobMatrix.put(i, new List<ZVP_Job__c>()) ;
            jobMatrix.get(i).add(baseLineFranJobs[i]);
        }
        System.debug('jobMatrix:' + jobMatrix);


        // Prepare Mailig Period Cycles Map
        Map<String,Integer>  mpCycles = New Map<String,Integer>();
        Integer mpCycleIndex = 0;
        for ( ZVP_Mailing_Period__mdt mp: [select Id, ZVP_Mailing_Period_Year__c,
                ZVP_Min_Mailing_Period_Cycle__c,  ZVP_Max_Mailing_Period_Cycle__c, ZVP_Number_of_Cycles__c  
                from ZVP_Mailing_Period__mdt
                where ZVP_Mailing_Period_Year__c >= 2018
                order by ZVP_Mailing_Period_Year__c]){
                    Integer count = (Integer) mp.ZVP_Min_Mailing_Period_Cycle__c;
                    do {
                    mpCycleIndex++;
                    mpCycles.put((Integer) mp.ZVP_Mailing_Period_Year__c + '-' + count , mpCycleIndex);
                    count = count + 10;
                    } while (count <= mp.ZVP_Max_Mailing_Period_Cycle__c);       
                }

        return new list<object>{
                jobsMap, jobToNtaToJobNtaMap, 
                jobsMap2, baseLineFranJobs, jobMaster, jobMatrix, franjobMaster,
                mpCycles
        };
    }

    public static List<object> CloneDistributionRecords(
                                        ZVP_Sales_Line_Header__c seedHeader, 
                                        List<ZVP_Distribution_Version__c> seedVersions, 
                                        List<ZVP_Job_NTA_Selection__c> seedNTAs,
                                        List<ZVP_Sales_Line_Header__c> clonedHeaders, 
                                        List<ZVP_Distribution_Version__c> clonedVersions, 
                                        List<ZVP_Job_NTA_Selection__c> clonedNTAs,
                                        Map<String, ZVP_Job__c> futureJobs, 
                                        Map<Id, Map<String, ZVP_JobNTA__c>> jbToNtaToJobNtaMap, 
                                        Integer nextJobIndex,
                                        Map<String, ZVP_Sales_Line_Header__c> cloneIdToClonedHeaderMap, 
                                        Map<String, List<ZVP_Distribution_Version__c>> cloneIdToClonedVersionsMap){

        if(seedNTAs.size() > 0){
            Date earliestSelectedLocalMailDate;
            Date earliestSelectedOutboundMailDate;
            Date latestSelectedMailDate;
            Map<string, Integer> ntaCounts = new Map<String, Integer>();
            Map<string, Decimal> ntaQuantitys = new Map<String, Decimal>();
            Long currentTimeMillis = System.currentTimeMillis();
            List<String> salesLineHeaderFields = GetSalesLineHeaderFields();
            List<String> distributionVersionFields = GetDistributionVersionFields();
            List<String> jobNTASelectionFields = GetJobNTASelectionFieldsFields();

            ZVP_Sales_Line_Header__c clonedHeader = new ZVP_Sales_Line_Header__c();
            //TODO: consider a 'standard' clone here
            clonedHeader = (ZVP_Sales_Line_Header__c)CPQ_Utils.clone(seedHeader, clonedHeader, salesLineHeaderFields);
            String cloneId1 = seedHeader.Id + '-' + currentTimeMillis + '-' + nextJobIndex;
            clonedHeader.ZVP_HeaderCloneId__c = cloneId1;

            clonedHeaders.add(clonedHeader);
            cloneIdToClonedHeaderMap.put(cloneId1, clonedHeader);
            cloneIdToClonedVersionsMap.put(cloneId1, new List<ZVP_Distribution_Version__c>());

            for(ZVP_Distribution_Version__c seedVersion : seedVersions){
                if ( seedVersion.ZVP_Pending_Delete__c) Continue;   // Skip Pending Delete
                ZVP_Distribution_Version__c clonedVersion = new ZVP_Distribution_Version__c();
                //TODO: consider a 'standard' clone here
                clonedVersion = (ZVP_Distribution_Version__c)CPQ_Utils.clone(seedVersion, clonedVersion, distributionVersionFields);

                String cloneId2 = seedVersion.Id + '-' + currentTimeMillis + '-' + nextJobIndex;
                clonedVersion.ZVP_VersionCloneId__c = cloneId2;
                clonedVersion.ZVP_Pending_Add__c    = true;     // New Version is Pending
                //seedVersion.ZVP_Sales_Line_Header__r = new ZVP_Sales_Line_Header__c(ZVP_HeaderCloneId__c = cloneId1);
                //seedVersion.ZVP_Sales_Line_Header__c = cloneId1;

                clonedVersions.add(clonedVersion);
                cloneIdToClonedVersionsMap.get(cloneId1).add(clonedVersion);

                for(ZVP_Job_NTA_Selection__c seedNTASelection : seedNTAs){
                    if ( seedNTASelection.ZVP_Pending_Delete__c) Continue;   // Skip Pending Delete
                    
                    if(seedNTASelection.ZVP_Distribution_Version__c == seedVersion.Id) {
                        // Get next job
                        ZVP_Job__c nextJob = CloneDistributionHandler.GetNextJobByOffset(futureJobs, seedNTASelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber, seedNTASelection.ZVP_JobNTA__r.ZVP_Job__r, nextJobIndex);

                        if (nextJob != null) {
                            if (seedNTASelection.ZVP_Distribution_Type__c == 'Local') {
                                earliestSelectedLocalMailDate = earliestSelectedLocalMailDate < nextJob.ZVP_MailDate__c ? earliestSelectedLocalMailDate : nextJob.ZVP_MailDate__c;
                            } else {
                                earliestSelectedOutboundMailDate = earliestSelectedOutboundMailDate < nextJob.ZVP_MailDate__c ? earliestSelectedOutboundMailDate : nextJob.ZVP_MailDate__c;
                            }
                            latestSelectedMailDate = latestSelectedMailDate > nextJob.ZVP_MailDate__c ? latestSelectedMailDate : nextJob.ZVP_MailDate__c;

                            // find matching NTA within next job
                            Map<String, ZVP_JobNTA__c> NtaToJobNtaMap = jbToNtaToJobNtaMap.get(nextJob.Id);
                            ZVP_JobNTA__c nextJobNTA = NtaToJobNtaMap?.get(seedNTASelection.ZVP_JobNTA__r.ZVP_NTA__c);

                            if (nextJobNTA != null) {
                                //clone existing nta selection
                                ZVP_Job_NTA_Selection__c clonedDist = new ZVP_Job_NTA_Selection__c();
                                clonedDist = (ZVP_Job_NTA_Selection__c) CPQ_Utils.clone(seedNTASelection, clonedDist, jobNTASelectionFields);

                                //change related job to nextJob
                                clonedDist.ZVP_JobNTA__c = nextJobNTA.Id;

                                // set version reference
                                clonedDist.ZVP_Distribution_Version__r = new ZVP_Distribution_Version__c(ZVP_VersionCloneId__c = cloneId2);
                                //clonedDist.ZVP_Distribution_Version__c = cloneId2;

                                // set Upsert Id to null. WFR will set to correct value afterwords
                                clonedDist.ZVP_Upsert_Id__c = null;
                                clonedDist.ZVP_Pending_Add__c = true;       // New Dist is Pending
                                //add to insert list
                                clonedNTAs.add(clonedDist);

                                Integer ntaCount = ntaCounts.remove(seedNTASelection.ZVP_Distribution_Type__c);
                                if (ntaCount == null){
                                    ntaCount = 0;
                                }
                                Decimal ntaQuantity = ntaQuantitys.remove(seedNTASelection.ZVP_Distribution_Type__c);
                                if (ntaQuantity == null){
                                    ntaQuantity = 0;
                                }
                                
                                // increase for NTA
                                ntaCount++;
                                ntaQuantity += nextJobNTA.ZVP_NTA_Qty__c;

                                // increase again if double insert
                                if (clonedDist.ZVP_Double_Insert__c) {
                                    ntaCount++;
                                    ntaQuantity += nextJobNTA.ZVP_NTA_Qty__c;
                                }
                                ntaCounts.put(seedNTASelection.ZVP_Distribution_Type__c, ntaCount);
                                ntaQuantitys.put(seedNTASelection.ZVP_Distribution_Type__c, ntaQuantity);
                            }
                            else { // NTA Not Found so Review Required
                                CloneQuoteLineWithRelatedController.reviewMonths.add(nextJobIndex);
                            }
                        }
                        else {  // Job Not Found so Review Required 
                            CloneQuoteLineWithRelatedController.reviewMonths.add(nextJobIndex);
                        }
                    }
                }

            }


            return new List<object> {clonedHeader, earliestSelectedLocalMailDate, earliestSelectedOutboundMailDate, latestSelectedMailDate, ntaCounts, ntaQuantitys};
        }else{
            System.debug('No distribution to clone');
            return null;
        }
    }


    public static ZVP_Job__c GetNextJobByOffset(Map<String, ZVP_Job__c> jobs, String franchiseId, ZVP_Job__c currentJob, Integer nextJobIndex) {
        ZVP_Job__c nextJob = new ZVP_Job__c();
        ZVP_Job__c baseFranJob = new ZVP_Job__c();

        // NOTE: jobs parameter is NOT Using anymore , so we can eliminate that Paramer called from many places

        // The Following Code is to Find the Next Job for a given Franchise based on Next Job Index
        // For Renewal it will be Next Sequential Job for the Franchise
        // For Clone to Frequency it will be the closet Job from Base Franchise to Given Mailing Franchise
        system.debug('GetNextJobByOffset:' + franchiseId);
        system.debug('nextJobIndex:' + nextJobIndex);
        system.debug('Base Franchise:' + CloneQuoteLineWithRelatedController.SeeddistBaseFranchise);

        // Read Monthly Jobs prepared before by MP or next Job Index
        List<ZVP_Job__c> monthlyJobs = CloneQuoteLineWithRelatedController.jobMatrix?.get(nextJobIndex);
        // Read Fanchise Jobs list for a Given Mailing Franchise
        List<ZVP_Job__c> franJobs = CloneQuoteLineWithRelatedController.franjobMaster?.get(franchiseId);
        System.debug('monthly Jobs:' + franchiseId + monthlyJobs );
        System.debug('franJobs:' + franchiseId + franJobs );


        if ( CloneQuoteLineWithRelatedController.SeeddistBaseFranchise != null ) {  // Clone to Frequency
            if ( monthlyJobs == null ) return nextJob;      // No Future Jobs
        if ( CloneQuoteLineWithRelatedController.SeeddistBaseFranchise == franchiseId ) {
                // Find first Job in the Job Matrix for that Month (That is Base Fran Job)
                    if ( monthlyJobs?.size() > 0) nextJob = monthlyJobs[0];
                }
                else {
                  // Find the Matching Jobs List If Found More than One the Apply Mailiing Period Filter
                    for (ZVP_Job__c j: monthlyJobs) {
                        system.debug('monthly Job Account:' + j.ZVP_Franchise__r.AccountNumber + j.Name);
                        if ( j.ZVP_Franchise__r.AccountNumber == CloneQuoteLineWithRelatedController.SeeddistBaseFranchise) 
                            baseFranJob =  j;
                        
                        if ( j.ZVP_Franchise__r.AccountNumber <> franchiseId) Continue;  // Skip Diff Franchise
                        
                        if ( nextJob.id == null ){
                            nextJob = j; 
                        }
                        else{
                        // If more than One Job for the Non-Base Franchise Then Closed Job to Base Franchise Job in this Bucket
                            system.debug('baseFranJob:' + baseFranJob);
                            system.debug('j:' + j);

                            CloneQuoteLineWithRelatedController.reviewMonths.add(nextJobIndex);
                            
                            // If 2nd Job is Closer than 1st job use 2nd Job otherwise use 1st Job 
                            if (math.abs(baseFranJob.ZVP_MailDate__c.daysBetween(j.ZVP_MailDate__c)) <
                                math.abs(baseFranJob.ZVP_MailDate__c.daysBetween(nextJob.ZVP_MailDate__c)))
                                nextJob = j;

                        }   
                    }
                    system.debug('Next Job:' + nextJobIndex + nextJob);
                }
                
        }
        else {          // Renewal  NowGet Next Job Index for the Franchise
            if ( franJobs?.size() > nextJobIndex){
                nextJob = franJobs[nextJobIndex];           // Next n-th Job  for this Franchise, If Found
            }
            /*
        // calculate desired mailing period year and month
        Integer offsetMonths = (Integer) currentJob.ZVP_MP_MONTH__c + mailingPeriodOffset;
        Integer nextMPYear = (Integer) currentJob.ZVP_MP_YEAR__c + (offsetMonths - 1) / 12;
        Integer nextMPMonth = Math.mod(offsetMonths, 12) == 0 ? 12 : Math.mod(offsetMonths, 12);

        String jobKey = franchiseId + '___' + nextMPMonth + '___' + nextMPYear;
        //System.debug('looking for job: ' + jobKey + ' from: ' + JSON.serialize(jobs));
        nextJob = jobs.get(jobKey);
        */
        }   // Base Fran

        // If No Next Job found then have to Flag the QL with Review Required
        if ( nextJob == null || nextJob.id == null) 
            CloneQuoteLineWithRelatedController.reviewMonths.add(nextJobIndex);
        return nextJob;
    }


    public static void SetQuoteLineHeaderAndDistAndDates(List<Object> cloneDistResults, SBQQ__QuoteLine__c newQuoteLine, SBQQ__Quote__c qt,
        Id previousSLHId, SBQQ__QuoteLine__c parentLine, Id seedSalesLineHeaderId) {
        if (cloneDistResults != null) {
            ZVP_Sales_Line_Header__c clonedHeader = (ZVP_Sales_Line_Header__c)cloneDistResults[0];
            Date earliestSelectedLocalMailDate = (Date)cloneDistResults[1];
            Date earliestSelectedOutboundMailDate = (Date)cloneDistResults[2];
            Date latestSelectedMailDate = (Date)cloneDistResults[3];
            Map<String, Integer> ntaCounts = (Map<String, Integer>)cloneDistResults[4];
            Map<String, Decimal> ntaQuantitys = (Map<String, Decimal>)cloneDistResults[5];
            
            // SeedSalesLineHeader could be null, but should not happen if seedLine.ZVP_Sales_Line_Header__c != null
            if (previousSLHId != null && previousSLHId == seedSalesLineHeaderId) {
                newQuoteLine.ZVP_Sales_Line_Header__r = new ZVP_Sales_Line_Header__c(ZVP_HeaderCloneId__c = clonedHeader.ZVP_HeaderCloneId__c);
            }

            // set all lines to EMD
            Date earliestMailDate;
            if(earliestSelectedOutboundMailDate == null){
                earliestMailDate = earliestSelectedLocalMailDate;
            }else{
                earliestMailDate = earliestSelectedLocalMailDate < earliestSelectedOutboundMailDate ? earliestSelectedLocalMailDate : earliestSelectedOutboundMailDate;
                earliestMailDate = earliestSelectedLocalMailDate < earliestSelectedOutboundMailDate ? earliestSelectedLocalMailDate : earliestSelectedOutboundMailDate;
            }
            newQuoteLine.SBQQ__StartDate__c = earliestMailDate;

            if(parentLine == null){
                newQuoteLine.ZVP_StartDateFromDistribution__c = earliestMailDate;
            }

            // default _ qty to 0
            newQuoteLine.ZVP_Print_Dist_Qty__c = 0;

            // if line dist type is local or outbound, set start date (again) and end date
            if(newQuoteLine.ZVP_Distribution_Type__c == 'Local' || newQuoteLine.ZVP_Distribution_Type__c == 'Outbound'){
                newQuoteLine.SBQQ__StartDate__c = (newQuoteLine.ZVP_Distribution_Type__c == 'Local' ? earliestSelectedLocalMailDate : earliestSelectedOutboundMailDate);
                newQuoteLine.ZVP_StartDateFromDistribution__c = (newQuoteLine.ZVP_Distribution_Type__c == 'Local' ? earliestSelectedLocalMailDate : earliestSelectedOutboundMailDate);
                parentLine.ZVP_StartDateFromDistribution__c = earliestMailDate;
                newQuoteLine.SBQQ__EndDate__c = latestSelectedMailDate;
                newQuoteLine.ZVP_EndDateFromDistribution__c = latestSelectedMailDate;
                //newQuoteLine.ZVP_Print_Dist_Qty__c = ntaCounts.get(newQuoteLine.ZVP_Distribution_Type__c) == null ? 0 : 10000 * ntaCounts.get(newQuoteLine.ZVP_Distribution_Type__c);
                newQuoteLine.ZVP_Print_Dist_Qty__c = ntaQuantitys.get(newQuoteLine.ZVP_Distribution_Type__c) == null ? 0 : ntaQuantitys.get(newQuoteLine.ZVP_Distribution_Type__c);
                newQuoteLine.SBQQ__Quantity__c = newQuoteLine.ZVP_Print_Dist_Qty__c / newQuoteLine.ZVP_Quantity_Increments__c;
                parentLine.ZVP_Print_Dist_Qty__c += newQuoteLine.ZVP_Print_Dist_Qty__c;

            }
            if(newQuoteLine.ZVP_Distribution_Type__c == 'Bulk' ){
                newQuoteLine.ZVP_Print_Dist_Qty__c = newQuoteLine.SBQQ__Quantity__c * 10000;    // Assign Bulk Dist Qty
            }
            if ( clonedHeader <> null ){
               // SBQQ__Quote__c qt = CloneQuoteLineWithRelatedController.Qt_global;
                //Id qtid = newQuoteLine.SBQQ__Quote__c;
                //SBQQ__Quote__c qt = [Select id, Name , ZVP_Account_Name__c from SBQQ__Quote__c where id = :qtid ];
                DateTime dt = (newQuoteLine.SBQQ__StartDate__c == null) ? system.today() : newQuoteLine.SBQQ__StartDate__c ;
                clonedHeader.ZVP_Short_Name__c = qt.ZVP_Account_Name__c + ' - ' + dt.format('MMMM')+'-'+dt.format('YYYY');
            }
        }
    }

    public static void SetDatesByDistribution(List<SBQQ__QuoteLine__c> clonedBundleLines, List<object> cloneDistResults, Map<String, ZVP_Job__c> jobs, string franchiseId, Integer mailingPeriodOffset){
        Date earliestSelectedMailDate;
        Date latestSelectedMailDate;

        if(cloneDistResults != null){
            Date earliestSelectedLocalMailDate = (Date)cloneDistResults[1];
            Date earliestSelectedOutboundMailDate = (Date)cloneDistResults[2];
            if(earliestSelectedLocalMailDate == null){
                earliestSelectedMailDate = earliestSelectedOutboundMailDate;
            }else{
                earliestSelectedMailDate = (earliestSelectedLocalMailDate > earliestSelectedOutboundMailDate ? earliestSelectedOutboundMailDate : earliestSelectedLocalMailDate);
            }
            latestSelectedMailDate = (Date)cloneDistResults[3];
        }

        // if EMD not found, get next offset job for dates
        if(earliestSelectedMailDate == null && jobs <> null ){
            ZVP_Job__c currentJob;

            for(ZVP_Job__c job : jobs.values()){
                if(job.ZVP_Franchise__r.AccountNumber == franchiseId && job.ZVP_MailDate__c >= clonedBundleLines[0].SBQQ__StartDate__c){
                    currentJob = job;
                    break;
                }
            }

            // Get next job
            If(currentJob != null){
                ZVP_Job__c nextLocalJob = CloneDistributionHandler.GetNextJobByOffset(jobs, franchiseId, currentJob, mailingPeriodOffset);
                if(nextLocalJob != null) earliestSelectedMailDate = nextLocalJob.ZVP_MailDate__c;
            }
        }

        // if EMD still not found, increment original start date by months from offset
        if(earliestSelectedMailDate == null && clonedBundleLines[0].SBQQ__StartDate__c != null){
            earliestSelectedMailDate = clonedBundleLines[0].SBQQ__StartDate__c.addMonths(mailingPeriodOffset);
        }


        // set all lines to correct start dates where datefromdist == null
        for(SBQQ__QuoteLine__c clonedQL : clonedBundleLines){
            if(earliestSelectedMailDate != null && clonedQL.ZVP_StartDateFromDistribution__c == null){
                clonedQL.SBQQ__StartDate__c = earliestSelectedMailDate;
                //clonedQL.ZVP_StartDateFromDistribution__c = earliestSelectedMailDate;
            }

            if(clonedQL.ZVP_EndDateFromDistribution__c != null){
                clonedQL.SBQQ__EndDate__c = latestSelectedMailDate;
                clonedQL.ZVP_EndDateFromDistribution__c = latestSelectedMailDate;
            }
        }

    }

    public static void UpdateDistributionRelationships(Map<String, ZVP_Sales_Line_Header__c> clonedHeaderIdToClonedHeaderMap, Map<String, List<ZVP_Distribution_Version__c>> clonedHeaderIdToClonedVersionsMap) {
        //System.debug('clonedHeaderIdToClonedHeaderMap: ' + Json.serialize(clonedHeaderIdToClonedHeaderMap));
        //System.debug('clonedHeaderIdToClonedVersionsMap: ' + Json.serialize(clonedHeaderIdToClonedVersionsMap));

        for (String headerCloneId : clonedHeaderIdToClonedVersionsMap.keySet()) {
            //System.debug('header: ' + JSON.serialize(header));
            List<ZVP_Distribution_Version__c> versions = clonedHeaderIdToClonedVersionsMap.get(headerCloneId);
            for (ZVP_Distribution_Version__c version : versions) {
                version.ZVP_Sales_Line_Header__c = clonedHeaderIdToClonedHeaderMap.get(headerCloneId).Id;
            }
        }
    }

    public static List<String> GetSalesLineHeaderFields(){
        List<String> blackListFields = new List<String>();
        blackListFields.add('ZVP_Multi_Client_Flag__c');
        blackListFields.add('ZVP_Renewed_SL_Header__c');
        blackListFields.add('ZVP_Short_Name__c');
        blackListFields.add('ZVP_Local_Distribution_Qty__c');
        blackListFields.add('ZVP_Local_Dist_Start_Date__c');
        blackListFields.add('ZVP_Local_Dist_End_Date__c');
        blackListFields.add('ZVP_Outbound_Distribution_Qty__c');
        blackListFields.add('ZVP_Outbound_Dist_Start_Date__c');
        blackListFields.add('ZVP_Outbound_Dist_End_Date__c');
        blackListFields.add('LastModifiedDate');
        blackListFields.add('CreatedDate');
        blackListFields.add('CreatedBy');
        return CPQ_Utils.getAllFieldsExceptBlacklist('ZVP_Sales_Line_Header__c', blackListFields, true);
    }

    public static List<String> GetDistributionVersionFields(){
        List<String> blackListFields = new List<String>();
        blackListFields.add('ZVP_Sales_Line_Header__c');
        blackListFields.add('ZVP_Ad_Request__c');
        blackListFields.add('LastModifiedDate');
        blackListFields.add('CreatedDate');
        blackListFields.add('CreatedBy');
        return CPQ_Utils.getAllFieldsExceptBlacklist('ZVP_Distribution_Version__c', blackListFields, true);
    }

    public static List<String> GetJobNTASelectionFieldsFields(){
        List<String> blackListFields = new List<String>();
        blackListFields.add('ZVP_Bundle_Quote_Line__c');
        blackListFields.add('ZVP_Quote_Line__c');
        blackListFields.add('ZVP_Distribution_Version__c');
        blackListFields.add('ZVP_NTA_Ownership__c');
        blackListFields.add('LastModifiedDate');
        blackListFields.add('CreatedDate');
        blackListFields.add('CreatedBy');
        return CPQ_Utils.getAllFieldsExceptBlacklist('ZVP_Job_NTA_Selection__c', blackListFields, true);
    }

}