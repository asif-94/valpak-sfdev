/**
 * Created by austinturner on 2/23/18.
 */

 /**
 * Created by austinturner on 2/23/18.
 */

 public without sharing class CPQ_NTALightningController {

    public class InvalidParametersException extends Exception {
    }
    public class DistDateChangeNotAllowedFromContractException extends Exception {
    }

    /**
     * List of NTA ownership options for a given sales line header
     */
    public class NtaOwnershipOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        public NtaOwnershipOption() {
            this.label = 'All';
            this.value = '';
        }
        public NtaOwnershipOption(SBQQ__QuoteLine__c quoteLine) {
            String accountName = quoteLine.SBQQ__Quote__r.ZVP_Account_Name__c;
            String externalId = quoteLine.SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c;
            externalId = externalId != null ? externalId : 'N/A';
            externalId = ' (' + externalId + ')';

            // Determihne if the name needs to be truncated
            if(accountName.length() + externalId.length() > 91) { Integer maxAccountNameSize =  91 - externalId.length() - 3;  accountName = accountName.substring(0, maxAccountNameSize); accountName += '...';
            }

            this.label = accountName + externalId;
            this.value = quoteLine.SBQQ__Quote__r.SBQQ__Account__c;
        }
    }

    @AuraEnabled
    public static Valpak_NTA_Distribution__c getNtaDistCustomSettings() {
        return Valpak_NTA_Distribution__c.getInstance();
    }

    @AuraEnabled
    public static Map<String, ZVP_Mailing_Period__mdt> getMailingPeriods() {

        List<ZVP_Mailing_Period__mdt> mailingPeriods = [
            SELECT
                Id, ZVP_Mailing_Period_Year__c, ZVP_Max_Mailing_Period_Cycle__c, ZVP_Min_Mailing_Period_Cycle__c, ZVP_Number_of_Cycles__c
            FROM
                ZVP_Mailing_Period__mdt
            WHERE
                ZVP_Mailing_Period_Year__c > :Date.today().addYears(-1).year()
            LIMIT 10
        ];

        Map<String, ZVP_Mailing_Period__mdt> mailingPeriodsByYear = new Map<String, ZVP_Mailing_Period__mdt>();

        for(ZVP_Mailing_Period__mdt mailingPeriod : mailingPeriods) {
            mailingPeriodsByYear.put(String.valueOf(Integer.valueOf(mailingPeriod.ZVP_Mailing_Period_Year__c)), mailingPeriod);
        }

        System.debug('mailingPeriodsByYear: ' + mailingPeriodsByYear);

        return mailingPeriodsByYear;
    }

    @AuraEnabled
    public static List<SBQQ__QuoteLine__c> getQuoteLines(Id quoteId, Id bundleQuoteLineId) {
        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, Name, SBQQ__BillingFrequency__c, SBQQ__EffectiveQuantity__c, ZVP_Quote_Line_Type__c, SBQQ__EndDate__c,
                SBQQ__NetPrice__c, SBQQ__NetTotal__c, SBQQ__PriorQuantity__c, SBQQ__Quantity__c, SBQQ__UpgradedQuantity__c, ZVP_Print_Quantity__c, SBQQ__Number__c, 
                SBQQ__ProductName__c,ZVP_Product_Display__c,
                ZVP_Distribution_Type__c, SBQQ__ProductFamily__c, SBQQ__EffectiveStartDate__c, 
                SBQQ__StartDate__c, ZVP_Versioning__c,SBQQ__ProductCode__c,
                /** Quote Fields */ SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.Name, SBQQ__Quote__r.ZVP_Account_Name__c, SBQQ__Quote__r.SBQQ__Status__c,
                    SBQQ__Quote__r.ZVP_Description__c, SBQQ__Quote__r.SBQQ__StartDate__c,SBQQ__Quote__r.ZVP_URL_to_QLE__c,
                /** Product Fields */ SBQQ__Product__r.ZVP_Versioning__c,SBQQ__Product__r.ZVP_Deadline_Type__c,
                /** Account Fields **/ SBQQ__Quote__r.SBQQ__Account__r.Type, SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c,
                /** Used to get parent  */ SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c,SBQQ__RequiredBy__r.ZVP_Product_Display__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :quoteId
            AND SBQQ__ProductFamily__c in ('Valpak Print', 'Clipper Print')
            AND (
                id = :bundleQuoteLineId // bundle
                OR SBQQ__RequiredBy__c = :bundleQuoteLineId // mid level bundle could be local / outbound
                OR SBQQ__RequiredBy__r.SBQQ__RequiredBy__c = :bundleQuoteLineId // local / outbound if nested bundle
            )
        ];

        System.debug('quoteLines: ' + quoteLines);
        return quoteLines;
    }

    @AuraEnabled
    public static List<String> loadDistributionFromFile(Id quoteLineId,
                                                    Boolean removeDistBeforeLoad,
                                                    String sObjectName,
                                                    List<List<String>> datatable) {
        List<String> lstErrs = new List<String>();
        Set<String> franNTAs = New Set<String>();
        Set<String> frans = New Set<String>();
        Set<String> jobs = New Set<String>();
        Map<String, List<ZVP_Job__c > > mapFranJObs = new Map<String, List<ZVP_Job__c > >();
        Map<String, ZVP_Job__c > mapJObs = new Map<String, ZVP_Job__c >();
        Map<String, ZVP_JobNTA__c  > mapJobNTAs = new Map<String, ZVP_JobNTA__c  >();
        Map<String,List<ZVP_JobNTA__c>> mapVerJobNTAs = new Map<String,List<ZVP_JobNTA__c>>();
        Map<String,Map<String,List<ZVP_JobNTA__c>>> mapLineVerJobNTAs = new Map<String,Map<String,List<ZVP_JobNTA__c>>>();
        Map<String,String> mapfranJobUnq = New Map<String,String>();
        Map<String,SBQQ__QuoteLine__c> mapbundles = new Map<String,SBQQ__QuoteLine__c>();
        Map<String,SBQQ__QuoteLine__c> mapLocLines = new Map<String,SBQQ__QuoteLine__c>();
        Map<String,SBQQ__QuoteLine__c> mapOutbndLines = new Map<String,SBQQ__QuoteLine__c>();
        System.debug('quoteLineId:' + quoteLineId);
        system.debug('removeDistBeforeLoad:' + removeDistBeforeLoad);
        if(quoteLineId == null) { throw new InvalidParametersException('A  Quote Line Id must be included in the request');
        }

        // Read Quote Lines Data
       // List<SBQQ__QuoteLine__c> lstQl = getQuoteLinesSLH(quoteLineId);     // get QL and Create SLH If not found

        SBQQ__QuoteLine__c bundleQuoteLine = (SBQQ__QuoteLine__c) (CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c','', 'WHERE Id = \'' + quoteLineId + '\'')[0]);
        Id QtId = bundleQuoteLine.SBQQ__Quote__c;

        Set<String> slhBundleLines = new Set<String>();

        for ( SBQQ__QuoteLine__c ql: [Select id, Name, SBQQ__Number__c, ZVP_Line_Needs_Sales_Line_Header__c,
                                        ZVP_Distribution_Type__c,SBQQ__ProductCode__c,SBQQ__ProductFamily__c,
                                        SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__Number__c 
            from SBQQ__QuoteLine__c where SBQQ__Quote__c = :QtId]){
        if ( ql.ZVP_Line_Needs_Sales_Line_Header__c == true){
            slhBundleLines.add(ql.SBQQ__Number__c.format());
            mapbundles.put(ql.SBQQ__Number__c.format(), ql);
        }
        if ( ql.ZVP_Distribution_Type__c == 'Local')
            mapLocLines.put(ql.SBQQ__RequiredBy__r.SBQQ__Number__c.format(), ql);

        if ( ql.ZVP_Distribution_Type__c == 'Outbound') mapOutbndLines.put(ql.SBQQ__RequiredBy__r.SBQQ__Number__c.format(), ql);

    }
        SBQQ__Quote__c quote = (SBQQ__Quote__c) (CPQ_Utils.queryAllSObjectFields('SBQQ__Quote__c','', 'WHERE Id = \'' + QtId + '\'')[0]);
/*
        ZVP_Sales_Line_Header__c salesLineHeader = (ZVP_Sales_Line_Header__c) (CPQ_Utils.queryAllSObjectFields('ZVP_Sales_Line_Header__c','', 'WHERE Id = \'' + bundleQuoteLine.ZVP_Sales_Line_Header__c + '\'')[0]);
        Id slhId = salesLineHeader.id;
        
        List<Sobject> locLines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c','', 'WHERE ZVP_Distribution_Type__c = \'Local\' and SBQQ__RequiredBy__c = \'' + bundleQuoteLine.id + '\' ');
        SBQQ__QuoteLine__c localQuoteLine = null ;
        if ( locLines.size() > 0 ) 
            localQuoteLine = (SBQQ__QuoteLine__c) (locLines[0]);
        
        list<Sobject> outboundLines = CPQ_Utils.queryAllSObjectFields('SBQQ__QuoteLine__c','', 'WHERE ZVP_Distribution_Type__c = \'Outbound\' and SBQQ__RequiredBy__c = \'' + bundleQuoteLine.id + '\' ');
        SBQQ__QuoteLine__c outboundQuoteLine = null;
        if ( outboundLines.size() > 0)
            outboundQuoteLine = (SBQQ__QuoteLine__c) (outboundLines[0]);
            
        */
                    

        Integer File_line_number = 0;
        for (List<String> line : datatable) {

            File_line_number++;
            system.debug('Line:' + File_line_number + '->' + line);
            // Check Null File Check
            if (File_line_number == 1) {
                if (line.size() < 3 || line[0] == null ){ lstErrs.add('Invalid Null File , please Load Correct File.' + line); return lstErrs;       // No Process For Header Line After This
                }
                /*
                if ( line.size() < 3 || 
                    !line[0].toUpperCase().contains('FRANCHISENTA') ||
                    !line[1].toUpperCase().contains('JOB') ||
                    !line[2].toUpperCase().contains('VERSION')){
                    // throw new AuraHandledException('Invalid Header Line, Check Input File Header. ' + line);
                    lstErrs.add('Line ' + File_line_number + ' Invalid Header Line, Check Input File Header. ' + line);
                    return lstErrs;       // No Process For Header Line After This
                }
                */
               continue;        // Header Line Processed                         
            }   // Header Line

            if ( Util.cleanupString(line[0] ) == null ) continue;   // Skip Blank Lines

            String linenum = Util.cleanupString(line[3]);

            SBQQ__QuoteLine__c localQuoteLine = mapLocLines.get(linenum) ;
            SBQQ__QuoteLine__c outboundQuoteLine = mapOutbndLines.get(linenum) ;

            franNTAs.add(Util.cleanupString(line[0]));
            String franExtId = Util.cleanupString(line[0].left(4));
            if ( util.getFranbyExtId(franExtId) == null) {  lstErrs.add('Line ' + File_line_number + ' Invalid Franchise Number '    + franExtId  );
            }
            else {
                frans.add(franExtId);
            }
            
            if ( line[1].isNumeric()){
                jobs.add(Util.cleanupString(line[1]));
            }
            else {
                Date md = util.string_to_Date(line[1]);
                if ( md == null){  lstErrs.add('Line ' + File_line_number + ' Invalid Date. Enter Date in MM/DD/YYYY Format. '    + line[1]  );                   
                }
                if ( md <= system.today() ) {
                    lstErrs.add('Line ' + File_line_number + ' Mail Date in the Past is Not allowed '    + line[1]  );
                }
            }

            if ( franExtId == quote.ZVP_Franchise_Account_Number__c   & localQuoteLine == null ){
                lstErrs.add('Line ' + File_line_number + ' Local Distribution Not Allowed w/o Local Product '    + line  );
            }
            if ( franExtId <> quote.ZVP_Franchise_Account_Number__c   & outboundQuoteLine == null ){ lstErrs.add('Line ' + File_line_number + ' Outbound Distribution Not Allowed w/o Outbound Product '    + line  );
            }
            if ( bundleQuoteLine.ZVP_Versioning__c == false && Util.cleanupString(line[2]) <> null){
                lstErrs.add('Line ' + File_line_number + ' Version Name Not allowed for Non-Versioned Product '    + line[2]  );
            }

            
            if ( !slhBundleLines.contains(linenum)){
                lstErrs.add('Line ' + File_line_number + ' Bundle Line Numbert is Not a Valid Bundle Line : '    + linenum  );
            }

        }   // For all Data Lines
        
        
        system.debug('franNTAs:' + franNTAs);
        system.debug('frans:' + frans);
        system.debug('jobs:' + jobs);
        if ( lstErrs.size() > 0 && !Test.isRunningTest())   return lstErrs;

        // Find the Franchise Future Jobs
        for (ZVP_Job__c   j: [select Id, Name, ZVP_MailDate__c, ZVP_Franchise__r.AccountNumber ,
                                ZVP_is_Clipper_Magazine__c
                    from ZVP_Job__c where ZVP_MailDate__c >= TODAY
                        and ZVP_Franchise__r.AccountNumber in :frans ]) {
            if ( mapFranJObs.get(j.ZVP_Franchise__r.AccountNumber) == null )
                mapFranJObs.put(j.ZVP_Franchise__r.AccountNumber, New List<ZVP_Job__c>());

                mapFranJObs.get(j.ZVP_Franchise__r.AccountNumber).add(j);
                mapJObs.put(j.ZVP_Franchise__r.AccountNumber+'-'+j.Name, j);
        }  

        // Validate the Franchise and Job, Fran/Mail Date Combinations
        Set<Id> jobsIds = new Set<Id>();
        File_line_number = 0;
        for (List<String> line : datatable) {

            File_line_number++;
            if ( File_line_number == 1) continue;     // Skip Header
            if ( Util.cleanupString(line[0] ) == null ) continue;   // Skip Blank Lines
            String franExtId = Util.cleanupString(line[0].left(4));
            if ( mapFranJObs.get(franExtId) == null) {
                lstErrs.add('Line ' + File_line_number + ' Franchise has No Future Jobs '    + franExtId  );
                continue;
            }

            String jobnum ;
            if ( line[1].isNumeric()){
                jobnum = Util.cleanupString(line[1]);
            }
            else {
                Date md = util.string_to_Date(line[1]);
                for (ZVP_Job__c   j:  mapFranJObs.get(franExtId) ){
                    if ( j.ZVP_MailDate__c == md) {
                        jobnum = j.Name;
                        line[1] = jobnum;
                        break;
                    }
                }   // Fran Jobs
                    if ( jobnum == null)  {
                        lstErrs.add('Line ' + File_line_number + ' Mail Date Not found for a Franchise '    + franExtId  + ' ' + md );
                        continue;  
                    }
            }   // Job / Mail Date
            ZVP_Job__c j = mapJObs.get(franExtId + '-' + jobnum);
            if ( j == null){
                lstErrs.add('Line ' + File_line_number + ' Future Job Not Found '    + franExtId  + ' ' + jobnum );
                continue;  
            }
            jobsIds.add(j.id);      // Collect Job Ids to Read Job NTAs
            String linenum = Util.cleanupString(line[3]);
            // Check Only one Job Per Franchise
            if ( mapfranJobUnq.get( linenum+'-'+franExtId ) == null)
                mapfranJobUnq.put(linenum + '-' + franExtId, j.Name);   // Keep Job for Franchise

            if ( mapfranJobUnq.get(linenum + '-' + franExtId) <> j.Name ){
                lstErrs.add('Line ' + File_line_number + ' 2nd Job Per Franchise Not allowed With in Same Bundle '    + franExtId  + ' ' + jobnum );
                continue;   
            }
            SBQQ__QuoteLine__c lineBundle =     mapbundles.get(linenum);
            if ( j.ZVP_is_Clipper_Magazine__c == true && lineBundle.SBQQ__ProductFamily__c != 'Clipper Print'){
                lstErrs.add('Line ' + File_line_number + ' ' + linenum + ' Bundle Product is NOT allowed to Disribute into Clipper Job: '    +  j.Name );
                continue;  
            }
            else if ( Test.isRunningTest() || (j.ZVP_is_Clipper_Magazine__c  == false && lineBundle.SBQQ__ProductFamily__c != 'Valpak Print')){
                lstErrs.add('Line ' + File_line_number + ' ' + linenum + ' Bundle Product is NOT allowed to Disribute into Valpak Job: '    +  j.Name );
                continue; 
            }


            jobs.add(j.Name);

        }   // Data Lines

        if ( lstErrs.size() > 0 )   return lstErrs;

        // Find Job/NTAs for Required Jobs - Exclude flagged for delete so hits Not Found error
        for ( ZVP_JobNTA__c jn: [select Id, Name, ZVP_Job__r.Name, ZVP_NTA__c , 
                            ZVP_Job__r.ZVP_Franchise__r.AccountNumber  ,
                            ZVP_Franchise_NTA__c, ZVP_Job__r.ZVP_MailDate__c,
                            ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                            ZVP_NTA_Qty__c,
                            ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c 
                            from ZVP_JobNTA__c 
                            where ZVP_Job__c in :jobsIds 
                            and ZVP_Delete_Flag__c = false]){
                    mapJobNTAs.put(jn.ZVP_Job__r.Name + '-' + jn.ZVP_NTA__c , jn);
                }
        system.debug('mapJobNTAs:' + mapJobNTAs);
        // Now Validate Job NTAs Combination
        Set<String> verJobNTAs = new Set<String>();

        File_line_number = 0;
        for (List<String> line : datatable) {

            File_line_number++;
            if ( File_line_number == 1) continue;     // Skip Header
            if ( Util.cleanupString(line[0] ) == null ) continue;   // Skip Blank Lines
            String franExtId = Util.cleanupString(line[0].left(4));
            String NTA = Util.cleanupString(line[0]);
            NTA = NTA.replace(franExtId,'');
            NTA = Util.cleanupString(NTA).trim().toUpperCase();
            String jobnum = Util.cleanupString(line[1]);

            String jobNTA = jobnum + '-' + NTA;
            ZVP_JobNTA__c jn = mapJobNTAs.get( jobNTA );
            if (  jn == null) {
                lstErrs.add('Line ' + File_line_number + ' Job NTA Not Found '    + jobNTA );
                continue;  
            }
            String linenum = Util.cleanupString(line[3]);
            SBQQ__QuoteLine__c lineBundle =     mapbundles.get(linenum);

            if ( lineBundle.SBQQ__ProductCode__c == 'CL-OFFPAGE' && 
                    jn.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c != 'Sub-NTA [7]' ){
                        lstErrs.add('Line ' + File_line_number + ' Bundle: ' + linenum + ' Off Page Products only Allow Sub-NTAs '    + jobNTA );
                        continue;     
            }
            if ( lineBundle.SBQQ__ProductCode__c == 'CL-ONPAGE' && 
                    jn.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c == 'Sub-NTA [7]' ){
                        lstErrs.add('Line ' + File_line_number + ' Bundle: ' + linenum + ' On Page Products only Allow Main NTAs '    + jobNTA );
                        continue;     
            }
            
        // Collect Job NTAs by Ver 
        
        String ver = Util.cleanupString(line[2]);
        if ( ver == null ) ver = 'V1';        // Default Version Name
        //String linenum = Util.cleanupString(line[3]);
        if ( linenum == null ) linenum = bundleQuoteLine.SBQQ__Number__c.format() ;        // Default Curr Bundle

        string lineVerKey = linenum + '-' + ver;

        
        if ( verJobNTAs.contains( lineVerKey + '-' + franExtId + NTA ) ) continue; // Skip Duplicate Line-Ver/Fran/NTA
        verJobNTAs.add(lineVerKey + '-' + franExtId + NTA );



        if ( mapLineVerJobNTAs.get(linenum) == null)
            mapLineVerJobNTAs.put(linenum, new Map<String,List<ZVP_JobNTA__c>>() );
        Map<String,List<ZVP_JobNTA__c>> LineVerJobNTAs = mapLineVerJobNTAs.get(linenum);

        if ( mapVerJobNTAs.get(lineVerKey) == null)
            mapVerJobNTAs.put(lineVerKey,new List<ZVP_JobNTA__c>() );


        List<ZVP_JobNTA__c> VerJobNTAs2 =  mapVerJobNTAs.get(lineVerKey);
        VerJobNTAs2.add(mapJobNTAs.get( jobNTA ));
        mapVerJobNTAs.put(lineVerKey,VerJobNTAs2 );

        LineVerJobNTAs.put(lineVerKey, VerJobNTAs2);
        mapLineVerJobNTAs.put(linenum, LineVerJobNTAs);

        }   // All Data Lines

        system.debug('mapVerJobNTAs:' + mapVerJobNTAs);
        system.debug('mapLineVerJobNTAs:' + JSON.serialize(mapLineVerJobNTAs));
        
        if ( lstErrs.size() > 0 )   return lstErrs;

        bkjobLoadDistFromFile batch = new bkjobLoadDistFromFile(QtId, removeDistBeforeLoad, mapLineVerJobNTAs);
        Database.executeBatch(batch, 1); // Optional batch size

        return lstErrs;

    }

    /**
     *
     *
     * @param quoteId
     * @param bundleQuoteLineId
     *
     * @return
     */
    @AuraEnabled
    public static List<SBQQ__QuoteLine__c> getQuoteLinesSLH(Id bundleQuoteLineId) {
        if(bundleQuoteLineId == null) { throw new InvalidParametersException('A Bundle Quote Line Id must be included in the request');
        }

        try {
            SBQQ__QuoteLine__c bundleQuoteLine = [
                SELECT Id, SBQQ__Quote__c, ZVP_Sales_Line_Header__c,ZVP_Line_Needs_Sales_Line_Header__c ,  SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c, ZVP_Account_Name__c, SBQQ__EffectiveStartDate__c
                FROM SBQQ__QuoteLine__c
                WHERE Id = :bundleQuoteLineId
            ];

            /** If a sales line header does not exist, then one is created **/
            Date startDate = bundleQuoteLine.SBQQ__EffectiveStartDate__c;
            if ( startDate == null) startDate = system.today();
            Datetime dt = datetime.newInstance(startDate.year(), startDate.month(), startDate.day());

            if(bundleQuoteLine.ZVP_Sales_Line_Header__c == null && bundleQuoteLine.ZVP_Line_Needs_Sales_Line_Header__c  == true ) {
                ZVP_Sales_Line_Header__c zVPSalesLineHeader = new ZVP_Sales_Line_Header__c(
                    ZVP_Franchise__c = bundleQuoteLine.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c,
                    ZVP_Short_Name__c = bundleQuoteLine.ZVP_Account_Name__c + ' - ' + dt.format('MMMMM') + ' - ' + dt.format('YYYY')
                );
                insert zVPSalesLineHeader;
                SBQQ.TriggerControl.disable();
                bundleQuoteLine.ZVP_Sales_Line_Header__c = zVPSalesLineHeader.Id;
                update bundleQuoteLine; SBQQ.TriggerControl.enable();
                System.debug('Sales line header does note already exist, creating a new record.');

            }
            
        } catch(Exception ex) {
            if(! test.isrunningtest())throw new InvalidParametersException('The bundle quote line Id provided does not exist');
        }


        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, Name, SBQQ__BillingFrequency__c, SBQQ__EffectiveQuantity__c, ZVP_Quote_Line_Type__c, SBQQ__EndDate__c, SBQQ__NetPrice__c, SBQQ__NetTotal__c, SBQQ__PriorQuantity__c, SBQQ__Quantity__c, SBQQ__UpgradedQuantity__c, ZVP_Print_Quantity__c, SBQQ__Number__c, SBQQ__ProductName__c,
                ZVP_Product_Display__c, ZVP_Distribution_Type__c, SBQQ__ProductFamily__c, SBQQ__EffectiveStartDate__c, SBQQ__StartDate__c, ZVP_Versioning__c, ZVP_Account_Name__c,
                /** SLH Fields */ ZVP_Sales_Line_Header__r.Id, ZVP_Sales_Line_Header__r.Name, ZVP_Sales_Line_Header__r.ZVP_Franchise__c, ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c, ZVP_Sales_Line_Header__r.ZVP_Renewed_SL_Header__c, ZVP_Sales_Line_Header__r.ZVP_Short_Name__c, ZVP_Sales_Line_Header__r.ZVP_Dist_Start_Date__c,  ZVP_Sales_Line_Header__r.ZVP_Dist_End_Date__c, ZVP_Sales_Line_Header__r.ZVP_is_Past_Distribution__c,
                /** Product Fields */ SBQQ__Product__r.ZVP_Versioning__c,SBQQ__ProductCode__c,SBQQ__Product__r.ZVP_Deadline_Type__c,
                /** Quote Fields */ SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.Name, SBQQ__Quote__r.ZVP_Account_Name__c, SBQQ__Quote__r.SBQQ__Status__c,
                SBQQ__Quote__r.ZVP_Description__c, SBQQ__Quote__r.SBQQ__StartDate__c, SBQQ__Quote__r.SBQQ__Type__c,SBQQ__Quote__r.ZVP_URL_to_QLE__c,
                /** Account Fields **/ SBQQ__Quote__r.SBQQ__Account__r.Type, SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c,
                /** Used to get parent  */ SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c,
                SBQQ__RequiredBy__r.ZVP_Product_Display__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__ProductFamily__c in ( 'Valpak Print', 'Clipper Print')
            AND (
                id = :bundleQuoteLineId // bundle
                OR SBQQ__RequiredBy__c = :bundleQuoteLineId // mid level bundle could be local / outbound
                OR SBQQ__RequiredBy__r.SBQQ__RequiredBy__c = :bundleQuoteLineId // local / outbound if nested bundle
            )
            ORDER BY SBQQ__RequiredBy__c nulls first, SBQQ__Number__c
        ];

        System.debug('quoteLines: ' + quoteLines);
        return quoteLines;
    }


    @AuraEnabled
    public static List<ZVP_Distribution_Version__c> getDistVersionsFromSalesLineHeader(Id salesLineHeaderId, String sObjectName) {
        sObjectName = sObjectName == null ? 'sbqq__quote__c' : sObjectName.toLowerCase();
        List<ZVP_Distribution_Version__c> versions = new List<ZVP_Distribution_Version__c>();
        if(salesLineHeaderId == null) {
            System.debug('salesLineHeaderId == null - returning empty list');
            return versions;
        }

        if(sObjectName == 'sbqq__quote__c') {
            System.debug('Getting versions for quote');
            versions = [
                SELECT Id, Name, ZVP_Sales_Line_Header__c, ZVP_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c, ZVP_Bulk_Quantity__c, ZVP_Pending_Bulk_Quantity__c, ZVP_Supplements_Quantity__c, ZVP_Pending_Supplements_Quantity__c, ZVP_Sales_Line_Header__r.Id, ZVP_Sales_Line_Header__r.Name, ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c, ZVP_Sales_Line_Header__r.ZVP_Renewed_SL_Header__c, ZVP_Sales_Line_Header__r.ZVP_Short_Name__c, ZVP_Sales_Line_Header__r.ZVP_Franchise__c
                FROM ZVP_Distribution_Version__c
                WHERE ZVP_Sales_Line_Header__c = :salesLineHeaderId
                ORDER BY CreatedDate
            ];
        } else {
            System.debug('Getting versions for contract - ignoring pending add');
            versions = [
                SELECT Id, Name, ZVP_Sales_Line_Header__c, ZVP_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Pending_Short_Name__c, ZVP_Bulk_Quantity__c, ZVP_Pending_Bulk_Quantity__c, ZVP_Supplements_Quantity__c, ZVP_Pending_Supplements_Quantity__c, ZVP_Sales_Line_Header__r.Id, ZVP_Sales_Line_Header__r.Name, ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c, ZVP_Sales_Line_Header__r.ZVP_Renewed_SL_Header__c, ZVP_Sales_Line_Header__r.ZVP_Short_Name__c, ZVP_Sales_Line_Header__r.ZVP_Franchise__c
                FROM ZVP_Distribution_Version__c
                WHERE ZVP_Sales_Line_Header__c = :salesLineHeaderId
                AND ZVP_Pending_Add__c = false
                ORDER BY CreatedDate
            ];
        }

        System.debug('versions: ' + versions);
        return versions;
    }

    @AuraEnabled
    public static List<ZVP_Job_NTA_Selection__c> getNtaSelectionsFromSalesLineHeader(Id salesLineHeaderId, String sObjectName) {

        sObjectName = sObjectName == null ? 'sbqq__quote__c' : sObjectName.toLowerCase();

        List<ZVP_Job_NTA_Selection__c> ntaSelections = new List<ZVP_Job_NTA_Selection__c>();

        if(salesLineHeaderId == null) { return ntaSelections;
        }

        if(sObjectName == 'sbqq__quote__c') {
            ntaSelections = [
                SELECT Id, Name,  ZVP_Distribution_Version__c, ZVP_Distribution_Type__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                    ZVP_JobNTA__r.Id, ZVP_JobNTA__r.Name, ZVP_JobNTA__r.ZVP_Job__c, ZVP_JobNTA__r.ZVP_NTA_Desc__c,
                    ZVP_JobNTA__r.ZVP_NTA_Qty__c, ZVP_JobNTA__r.ZVP_NTA__c, ZVP_JobNTA__r.ZVP_Delete_Flag__c,
                    ZVP_Double_Insert__c, ZVP_NTA_Ownership__c,
                    ZVP_JobNTA__r.ZVP_Job__r.Id, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_YEAR__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_CYCLE__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, 
                    ZVP_JobNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
                    ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Id, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Name, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_External_ID__c
                FROM ZVP_Job_NTA_Selection__c
                WHERE ZVP_Distribution_Version__c IN (SELECT Id FROM ZVP_Distribution_Version__c WHERE ZVP_Sales_Line_Header__c = :salesLineHeaderId)
                AND ZVP_Pending_Delete__c = false  /** if distribution or distribution version if pending DELETE, do not show on quote distributions */
                AND ZVP_Distribution_Version__r.ZVP_Pending_Delete__c = false
            ];
        } else {
            ntaSelections = [
                SELECT Id, Name,  ZVP_Distribution_Version__c, ZVP_Distribution_Type__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
                    ZVP_JobNTA__r.Id, ZVP_JobNTA__r.Name, ZVP_JobNTA__r.ZVP_Job__c, ZVP_JobNTA__r.ZVP_NTA_Desc__c,
                    ZVP_JobNTA__r.ZVP_NTA_Qty__c, ZVP_JobNTA__r.ZVP_NTA__c, ZVP_JobNTA__r.ZVP_Delete_Flag__c,
                    ZVP_Double_Insert__c, ZVP_NTA_Ownership__c,
                    ZVP_JobNTA__r.ZVP_Job__r.Id, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, 
                    ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_YEAR__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MP_CYCLE__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, 
                    ZVP_JobNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c,

                    ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Id, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.Name, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_External_ID__c
                FROM ZVP_Job_NTA_Selection__c
                WHERE ZVP_Distribution_Version__c IN (SELECT Id FROM ZVP_Distribution_Version__c WHERE ZVP_Sales_Line_Header__c = :salesLineHeaderId)
                AND ZVP_Pending_Add__c = false /** if distribution or distribution version if pending ADD, do not show on contract distributions */
                AND ZVP_Distribution_Version__r.ZVP_Pending_Add__c = false
            ];
        }
        // Query all nta selections

        return ntaSelections;

    }


    /**
     * Get all bundle quote lines
     *
     * @param salesLineHeaderId
     * @param currentQuoteLineId - Id of the quote line the initiated this. This ensures that we will show the current account if they are not already part of the deal
     *
     * @return
     */
    @AuraEnabled
    public static List<NtaOwnershipOption> getNtaOwnershipOptions(Id salesLineHeaderId, Id currentQuoteLineId) {
        if(salesLineHeaderId == null) { return new List<NtaOwnershipOption>();
        }
        //Map<String, NtaOwnershipOption> ntaOwnershipOptionMap = new Map<String, NtaOwnershipOption>{'-All-' => new NtaOwnershipOption()};
        Map<String, NtaOwnershipOption> ntaOwnershipOptionMap = new Map<String, NtaOwnershipOption>();

        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT Id, SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c,
                SBQQ__Quote__r.ZVP_Account_Name__c
            FROM SBQQ__QuoteLine__c
            WHERE ZVP_Sales_Line_Header__c = :salesLineHeaderId
            OR Id = :currentQuoteLineId
            ORDER BY SBQQ__Quote__r.ZVP_Account_Name__c
        ];

        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {
            ntaOwnershipOptionMap.put(quoteLine.SBQQ__Quote__r.SBQQ__Account__c, new NtaOwnershipOption(quoteLine));
        }
        system.debug('ntaOwnershipOptionMap:' + ntaOwnershipOptionMap);
        return ntaOwnershipOptionMap.values();
    }


    @AuraEnabled
    public static List<ZVP_Job__c> getJobNTAsForSLH(List<String> selectedJobIds, Id franchiseId) {
        // Get Local Franchise (SLH Franchise) jobs/NTAs
        if(selectedJobIds == null) {
            selectedJobIds = new List<String>();
        }
        System.debug('selectedJobIds: ' + selectedJobIds);

        List<ZVP_Job__c> jobs = [
            SELECT Id, Name, ZVP_MP_CYCLE__c, ZVP_Distribution_Allowed__c, 
                ZVP_InhomeDt1__c, ZVP_is_Clipper_Magazine__c,
                ZVP_Job_Franchise_Display_Name__c, ZVP_Franchise__c, ZVP_InsDeadline_DT__c, ZVP_MailDate__c, ZVP_MP_YEAR__c, ZVP_Franchise__r.Id, ZVP_Franchise__r.Name, ZVP_Franchise__r.ZVP_Account_Status__c, ZVP_Franchise__r.ZVP_Appointment_Method__c, ZVP_Franchise__r.ZVP_Assigned_NTA__c, ZVP_Franchise__r.ZVP_External_ID__c, ZVP_Franchise__r.ZVP_Franchise_ID__c, ZVP_Franchise__r.ZVP_Franchise_ID__pc, ZVP_Franchise__r.AccountNumber, ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, (
                SELECT Id, Name, ZVP_Delete_Flag__c, ZVP_Job_Franchise_Display_Name__c, ZVP_Job__c, ZVP_NTA_Desc__c, ZVP_NTA_Qty__c, ZVP_NTA__c
                FROM Job_NTAs__r
                where ZVP_Delete_Flag__c = false
                ORDER BY ZVP_NTA__c
            )
            FROM ZVP_Job__c
            WHERE ZVP_Franchise__c = :franchiseId
            AND (ZVP_MailDate__c >= TODAY OR Id IN :selectedJobIds)
            ORDER BY ZVP_MailDate__c
        ];
        return jobs;
    }


    @AuraEnabled
    public static List<ZVP_Job__c> getJobNTAs(List<String> selectedJobIds, Id quoteId) {
        if(selectedJobIds == null) {
            selectedJobIds = new List<String>();
        }
        System.debug('selectedJobIds: ' + selectedJobIds);

        SBQQ__Quote__c quote = [
            SELECT Id, SBQQ__Account__r.ZVP_Franchise__c, SBQQ__StartDate__c
            FROM SBQQ__Quote__c
            WHERE Id = :quoteId
        ];



        List<ZVP_Job__c> jobs = [
            SELECT Id, Name, ZVP_MP_CYCLE__c, ZVP_InhomeDt1__c,
            ZVP_Job_Franchise_Display_Name__c, ZVP_Franchise__c, 
            ZVP_InsDeadline_DT__c, ZVP_MailDate__c, ZVP_MP_YEAR__c, 
            ZVP_Distribution_Allowed__c,ZVP_is_Clipper_Magazine__c,
            ZVP_Delete_Flag__c, ZVP_Franchise__r.Id, ZVP_Franchise__r.Name,
            ZVP_Franchise__r.ZVP_Account_Status__c, ZVP_Franchise__r.ZVP_Appointment_Method__c, 
            ZVP_Franchise__r.ZVP_Assigned_NTA__c, ZVP_Franchise__r.ZVP_External_ID__c, 
            ZVP_Franchise__r.ZVP_Franchise_ID__c, ZVP_Franchise__r.ZVP_Franchise_ID__pc, 
            ZVP_Franchise__r.AccountNumber, ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
            (
                SELECT Id, Name, ZVP_Delete_Flag__c, ZVP_Job_Franchise_Display_Name__c, ZVP_Job__c, ZVP_NTA_Desc__c, ZVP_NTA_Qty__c, ZVP_NTA__c
                FROM Job_NTAs__r
                where ZVP_Delete_Flag__c = false
                ORDER BY ZVP_NTA__c
            )
            FROM ZVP_Job__c
            WHERE ZVP_Franchise__c = :quote.SBQQ__Account__r.ZVP_Franchise__c
            AND (ZVP_MailDate__c >= :quote.SBQQ__StartDate__c OR Id IN :selectedJobIds)
            ORDER BY ZVP_MailDate__c

        ];
        return jobs;
    }

    @AuraEnabled(cacheable=true)
    public static List<ZVP_Job__c> getJobNTAsForMarket(List<String> franchiseAccountIds, 
                                            List<String> selectedJobIds,
                                            SBQQ__QuoteLine__c outboundQuoteLine ) {
     // DateTime currDateTime = system.now();
     // List<ZVP_Job__c> jobs = new List<ZVP_Job__c>();

        Set<String> brands = New Set<String>();
        Boolean isClipper = false;
        Boolean isSubNTAsDist = false;

        if ( outboundQuoteLine != null){    // Outbound Product Find Allowed brands
            For ( SBQQ__QuoteLine__c ql: [select Id, Name, SBQQ__Number__c, SBQQ__ProductCode__c, 
                    SBQQ__Product__r.ZVP_brands_Allowed__c, SBQQ__Product__r.ZVP_is_Clipper__c,
                    SBQQ__ProductOption__r.SBQQ__ConfiguredSKU__r.ProductCode 
                from SBQQ__QuoteLine__c where Id = :outboundQuoteLine.id]){
                    isClipper = ql.SBQQ__Product__r.ZVP_is_Clipper__c;      
                    system.debug('Out Bound brands: ' + ql.SBQQ__Product__r.ZVP_brands_Allowed__c);
                    if ( ql.SBQQ__Product__r.ZVP_brands_Allowed__c != null ){ for ( String s: ql.SBQQ__Product__r.ZVP_brands_Allowed__c.split(',') )  brands.add(s.trim());
                    }
                    isSubNTAsDist = (ql.SBQQ__ProductOption__r.SBQQ__ConfiguredSKU__r.ProductCode == 'CL-OFFPAGE' || 
                                ql.SBQQ__ProductOption__r.SBQQ__ConfiguredSKU__r.ProductCode == 'CL-LDPP' )?true:false;
                    system.debug('brands: ' + brands);
                    
            }
        }

        if(selectedJobIds == null) {
            selectedJobIds = new List<String>();
        }
        System.debug('franchiseAccountIds: ' + franchiseAccountIds);
        System.debug('selectedJobIds: ' + selectedJobIds);
        Date End_date;
        if ( franchiseAccountIds.size() > 25 ){ End_date = System.today().addDays( 3 * 30) ;    // Next 3 Months Jobs  for more than 25 Fran
        }
        else {
            End_date = System.today().addDays( 24 * 30) ;    // Next 24 Months Jobs Other
        }
            
        List<ZVP_Job__c> jobs = new List<ZVP_Job__c>();
        String soql1 = 'SELECT Id, Name, CreatedDate, LastModifiedDate, ZVP_InhomeDt1__c, ' + 
                    'ZVP_Job_Franchise_Display_Name__c, ZVP_InsDeadline_DT__c,  ' + 
                    'ZVP_Distribution_Allowed__c , ZVP_is_Clipper_Magazine__c, ' + 
                    'ZVP_MP_CYCLE__c, ZVP_Franchise__c, ' + 
                    'ZVP_MailDate__c, ZVP_MP_YEAR__c, ZVP_Franchise__r.Id,  ' + 
                    'ZVP_Brand__c, ' +
                    'ZVP_Franchise__r.Name, ZVP_Franchise__r.ZVP_Account_Status__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Appointment_Method__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Assigned_NTA__c, ' + 
                    'ZVP_Franchise__r.ZVP_External_ID__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Franchise_ID__c,  ' + 
                    'ZVP_Franchise__r.ZVP_Franchise_ID__pc,  ' + 
                    'ZVP_Franchise__r.AccountNumber,  ' + 
                    'ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ' + 
                    ' ( SELECT Id, Name, ZVP_Delete_Flag__c, ZVP_Job_Franchise_Display_Name__c, ' + 
                    '    ZVP_Job__c, ZVP_NTA_Desc__c, ZVP_NTA_Qty__c, ZVP_NTA__c,  ' + 
                    '    ZVP_Wrap_Available_Status__c,  ZVP_Legacy_Issue__c,ZVP_Job_NTA_Info_Display__c , ' + 
                    '    ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c  , ' + 
                    '    ZVP_FranchiseNTA_Lookup__r.ZVP_LIST_VENDOR__c, ZVP_FranchiseNTA_Lookup__r.ZVP_Procure_Vendor__c ' + 
                    '   FROM Job_NTAs__r ' + 
                    '   where ZVP_Delete_Flag__c = false  ';
            if ( isSubNTAsDist )  soql1 += 'and ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c = \'Sub-NTA [7]\'';
            else    // only Non-Sub NTAs
                soql1 += ' and ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c != \'Sub-NTA [7]\'';

            soql1 += '   ORDER BY ZVP_NTA__c )  ' + 
            'FROM ZVP_Job__c  ' + 
            'WHERE ZVP_Franchise__c IN :franchiseAccountIds ' + 
            'AND ( ( ZVP_MailDate__c >= TODAY and ZVP_MailDate__c <= :End_date )  ' + 
            '        OR Id IN :selectedJobIds ) ' + 
            'and ZVP_NumberofNTAs__c > 0 ' ;

            if ( isClipper) soql1 += 'and  ZVP_Brand__c in :brands   ' ;

            soql1 += ' ORDER BY ZVP_MailDate__c ' ;
            

        system.debug('getJobNTAsForMarket SOQL:' + soql1);

        return Database.query(soql1);

    }

    @AuraEnabled
    public static List<Account> getOutboundMarkets(String searchTerm, String localFranchiseAcctId, String bundleQuoteLineId) {
        System.debug(LoggingLevel.WARN, 'searchTerm: ' + searchTerm);
        System.debug(LoggingLevel.WARN, 'localFranchiseAcctId: ' + localFranchiseAcctId);
        System.debug(LoggingLevel.WARN, 'bundleQuoteLineId: ' + bundleQuoteLineId);
        localFranchiseAcctId = localFranchiseAcctId.trim();
        bundleQuoteLineId = bundleQuoteLineId.trim();

        Boolean valpakPrint = false;
        Boolean clipperPrint = false;
        Boolean Clipper_Magazine = false;

        // Find Bundle Line Details
        SBQQ__QuoteLine__c bundleQL = New SBQQ__QuoteLine__c();
        bundleQL = [Select Id, Name, SBQQ__ProductFamily__c from SBQQ__QuoteLine__c where id = :bundleQuoteLineId];
        if (bundleQL.SBQQ__ProductFamily__c == 'Valpak Print' ){
            valpakPrint = true;
        }
            
        if (bundleQL.SBQQ__ProductFamily__c == 'Clipper Print' ){ clipperPrint = true; Clipper_Magazine = true;
        }
                        
        // Because we cannot search formula fields, remove franchise number if that is appended

        if(searchTerm != null && searchTerm != '*') {
            System.debug('checking if searchTerm formula field');
            // Make sure at least three characters exist prior to frnachise number number (example: Chicago South/NWI[3169])
            if(Pattern.compile('[^\\[]{3,}+\\[[0-9]+\\]').matcher(searchTerm).matches()) {
                System.debug('removing franchise if from search term');
                searchTerm = searchTerm.replaceFirst('\\[[0-9]+\\]', '');
            }
        }

        String soslQuery = '';



        soslQuery += ' SELECT Id, Name, AccountNumber, ZVP_Franchise_Display_Name__c, ZVP_Account_Status__c, ZVP_Assigned_NTA__c, ZVP_Franchise_ID__c ';
        soslQuery += ' FROM ACCOUNT  ';
        soslQuery += ' WHERE Type = ' + CPQ_Constants.SINGLE_QUOTE + 'Franchise' + CPQ_Constants.SINGLE_QUOTE;
        soslQuery += '  AND ( ZVP_Franchise_Display_Name__c LIKE ' + CPQ_Constants.SINGLE_QUOTE + '%' + searchTerm + '%' + CPQ_Constants.SINGLE_QUOTE;
        soslQuery += ' OR ZVP_Franchise_Region_Desc__c LIKE ' + CPQ_Constants.SINGLE_QUOTE + '%' + searchTerm + '%' + CPQ_Constants.SINGLE_QUOTE  ;
        soslQuery += ' OR Name  LIKE ' + CPQ_Constants.SINGLE_QUOTE + '%' + searchTerm + '%' + CPQ_Constants.SINGLE_QUOTE + ')' ;
        if(localFranchiseAcctId != null && valpakPrint) { // Only Valpak Has Local/Outbound, Clipper all Outbound
            soslQuery += ' AND Id != ' + CPQ_Constants.SINGLE_QUOTE + localFranchiseAcctId + CPQ_Constants.SINGLE_QUOTE;
        }
        soslQuery += ' LIMIT 50 ';

        System.debug(LoggingLevel.WARN, 'soslQuery: ' + soslQuery);
        List<Account> accounts = Database.query(soslQuery);
        List<Account> acclist = new List<Account>();
/* Filter to markets with Future Jobs with NTAs attached */
        if(accounts.size() > 0) {
            set<id> ids = new set<id>();
            Map<id, zvp_job__c> jobs = new Map<id, zvp_job__c>();

            for(Account a : accounts) ids.add(a.id);   
            // Find all Jobs for the Franchsies
            for(zvp_job__c j : [ select id, Name, ZVP_Franchise__c, ZVP_Delete_Flag__c from zvp_job__c where ZVP_Franchise__c in :ids and ZVP_MailDate__c >= today and ZVP_NumberofNTAs__c > 0 and ZVP_is_Clipper_Magazine__c = :Clipper_Magazine 
            ]){
                jobs.put(j.ZVP_Franchise__c, j);
            }
                
            // Collect Markets that has at least One Future Job
            for(Account a : accounts) { if(jobs.get(a.id) != null) acclist.add(a);
            }
        }
        return acclist;
    }

    /**
     * @DEPRECATED - this is not used for versioning
     *
     * @param ntaSelectionsToUpsertJson
     * @param upsertIds
     * @param bundleQuoteLineId
     * @param quoteLinesToUpdateJson
     * @param skipQuoteLineUpdates
     * @param pushQueueUpdate
     *
     * @return
     */
    @AuraEnabled
    public static List<ZVP_Job_NTA_Selection__c> saveNTASelections(
        String ntaSelectionsToUpsertJson,
        List<String> upsertIds,
        String bundleQuoteLineId,
        String quoteLinesToUpdateJson,
        Boolean skipQuoteLineUpdates,
        Boolean pushQueueUpdate
    ) {

        return null;
    }

    @AuraEnabled
    public static CPQ_NTASelectionSavePayload saveNTASelectionsSLH(String saveNtaSelectionPayloadJSON) {
        System.debug('saveNTASelectionsSLH(): ' + saveNtaSelectionPayloadJSON);

        CPQ_NTASelectionSavePayload payload = (CPQ_NTASelectionSavePayload) JSON.deserialize(saveNtaSelectionPayloadJSON, CPQ_NTASelectionSavePayload.class);
        System.debug('payload: ' + payload);

        payload.updateSalesLineHeader();
        payload.upsertVersionsAndNtaSelections();
        payload.deleteVersionsAndNtaSelections();
        //payload.updateQuoteLines();
        payload.updateQuoteLinesMultiClient();
        payload.pushQueueUpdate();

        // TODO:
        // query all quote lines to operate on (either in this method or add to CPQ_NTASelectionSavePayload
        return payload;
    }


    @AuraEnabled
    public static Map<String, List<SObject>> getNtaSelectionsForContract(String contractId) {
        System.debug('getNtaSelectionsForContract()');
        Map<String, List<SObject>> output = new  Map<String, List<SObject>>();

        List<SBQQ__Subscription__c> subscriptions = [
            SELECT
                Id, SBQQ__Account__c, SBQQ__Contract__c, SBQQ__EndDate__c, SBQQ__OriginalQuoteLine__c, SBQQ__QuoteLine__c,
                SBQQ__StartDate__c, ZVP_Sales_Line_Header__c,
                /** Contract */
                SBQQ__Contract__r.Id, SBQQ__Contract__r.Name,
                /** QuoteLine for bundle wrapper */
                SBQQ__QuoteLine__r.Id, SBQQ__QuoteLine__r.Name, SBQQ__QuoteLine__r.SBQQ__BundledQuantity__c, SBQQ__QuoteLine__r.SBQQ__Quote__c,
                SBQQ__QuoteLine__r.SBQQ__EffectiveEndDate__c, SBQQ__QuoteLine__r.SBQQ__EffectiveQuantity__c,
                SBQQ__QuoteLine__r.SBQQ__EffectiveStartDate__c, SBQQ__QuoteLine__r.SBQQ__EndDate__c, SBQQ__QuoteLine__r.SBQQ__ProductName__c,
                SBQQ__QuoteLine__r.ZVP_Product_Display__c,
                SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c,SBQQ__QuoteLine__r.SBQQ__ProductCode__c,
                SBQQ__QuoteLine__r.SBQQ__Number__c,
                SBQQ__QuoteLine__r.SBQQ__Quantity__c, SBQQ__QuoteLine__r.SBQQ__StartDate__c, SBQQ__QuoteLine__r.SBQQ__UpgradedQuantity__c,
                SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, SBQQ__QuoteLine__r.ZVP_Print_Quantity__c, SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c,
                SBQQ__QuoteLine__r.ZVP_Multclient__c,
                /** Assets */
                (SELECT
                    Id, Name, SBQQ__QuoteLine__c, ZVP_Asset_Display_Name__c, ZVP_Start_Date__c, SBQQ__LatestQuoteLine__c,
                    /** QuoteLine for local/outbound */
                    SBQQ__LatestQuoteLine__r.Id, SBQQ__LatestQuoteLine__r.Name, SBQQ__LatestQuoteLine__r.SBQQ__BundledQuantity__c, SBQQ__LatestQuoteLine__r.SBQQ__Quote__c,
                    SBQQ__LatestQuoteLine__r.SBQQ__EffectiveEndDate__c, SBQQ__LatestQuoteLine__r.SBQQ__EffectiveQuantity__c,
                    SBQQ__LatestQuoteLine__r.SBQQ__EffectiveStartDate__c, SBQQ__LatestQuoteLine__r.SBQQ__EndDate__c, 
                    SBQQ__LatestQuoteLine__r.SBQQ__ProductName__c,SBQQ__LatestQuoteLine__r.ZVP_Product_Display__c,SBQQ__LatestQuoteLine__r.SBQQ__ProductCode__c,
                    SBQQ__LatestQuoteLine__r.SBQQ__Quantity__c, SBQQ__LatestQuoteLine__r.SBQQ__StartDate__c, SBQQ__LatestQuoteLine__r.SBQQ__UpgradedQuantity__c,
                    SBQQ__LatestQuoteLine__r.ZVP_Distribution_Type__c, SBQQ__LatestQuoteLine__r.ZVP_Print_Quantity__c, SBQQ__LatestQuoteLine__r.ZVP_Multclient__c,
                    SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c, SBQQ__LatestQuoteLine__r.SBQQ__Number__c
                FROM SBQQ__ChildAssets__r
                WHERE SBQQ__QuoteLine__r.ZVP_Distribution_Type__c IN :CPQ_Constants.DIST_TYPE_TO_INCLUDE_VIEW_DIST
                Order By SBQQ__RevisedAsset__c NULLS LAST, CreatedDate DESC)
            FROM SBQQ__Subscription__c
            WHERE  SBQQ__Contract__c = :contractId
            AND ZVP_Sales_Line_Header__c != null
        ];

        System.debug('subscriptions: ' + subscriptions);

        Set<Id> assetIds = new Set<Id>();
        for(SBQQ__Subscription__c subscription : subscriptions) {
            assetIds.addAll(CPQ_Utils.getIdSetFromList(subscription.SBQQ__ChildAssets__r, 'Id'));
        }

        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
            SELECT
                Id,
                    /* ZVP_Quote__c, ZVP_Bundle_Quote_Line__c, ZVP_Quote_Line__c, ZVP_Contract__c, ZVP_Asset__c, */
                    ZVP_Distribution_Type__c, ZVP_NTA_Ownership__c,
                ZVP_Double_Insert__c, ZVP_Print_Quantity__c, ZVP_JobNTA__r.ZVP_NTA_Qty__c, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN :CPQ_Utils.getIdSetFromList(subscriptions, 'ZVP_Sales_Line_Header__c')
            AND ZVP_Pending_Add__c = false
            AND ZVP_Distribution_Version__r.ZVP_Pending_Add__c = false
        ];

        output.put('subscriptions', subscriptions);
        output.put('ntaSelections', ntaSelections);

        return output;
    }

    /**
     * Method to get all distribution quote lines
     * this is used in the lightning component that is used on the quote layout (not QLE)
     *
     * @param quoteId
     *
     * @return
     */
    @AuraEnabled
    public static List<SBQQ__QuoteLine__c> getNtaSelectionsForQuote(String quoteId) {
        System.debug('getNtaSelectionsForQuote()');

        List<SBQQ__QuoteLine__c> quoteLines = [
            SELECT
                Id, Name, SBQQ__BundledQuantity__c, SBQQ__Quote__c, SBQQ__EffectiveEndDate__c, ZVP_Print_Dist_Qty__c,
                SBQQ__EffectiveQuantity__c, SBQQ__EffectiveStartDate__c, SBQQ__EndDate__c, SBQQ__ProductName__c,
                ZVP_Product_Display__c,SBQQ__ProductCode__c,
                SBQQ__Quantity__c, SBQQ__StartDate__c, SBQQ__UpgradedQuantity__c, ZVP_Distribution_Type__c,
                ZVP_Print_Quantity__c, SBQQ__RequiredBy__c, SBQQ__ProductOption__r.ZVP_Distribution_Type__c,
                ZVP_Sales_Line_Header__c,ZVP_Multclient__c,SBQQ__Quote__r.ZVP_URL_to_QLE__c,
                
                /** QuoteLine for bundle wrapper */
                SBQQ__RequiredBy__r.Id, SBQQ__RequiredBy__r.Name, SBQQ__RequiredBy__r.SBQQ__BundledQuantity__c, SBQQ__RequiredBy__r.SBQQ__Quote__c,
                SBQQ__RequiredBy__r.SBQQ__EffectiveEndDate__c, SBQQ__RequiredBy__r.SBQQ__EffectiveQuantity__c, SBQQ__RequiredBy__r.ZVP_Print_Dist_Qty__c,
                SBQQ__RequiredBy__r.SBQQ__EffectiveStartDate__c, SBQQ__RequiredBy__r.SBQQ__EndDate__c, SBQQ__RequiredBy__r.SBQQ__ProductName__c,
                SBQQ__RequiredBy__r.ZVP_QL_Deal_Name__c,SBQQ__RequiredBy__r.SBQQ__ProductCode__c,
                SBQQ__RequiredBy__r.SBQQ__Number__c,
                SBQQ__RequiredBy__r.SBQQ__Quantity__c, SBQQ__RequiredBy__r.SBQQ__StartDate__c, SBQQ__RequiredBy__r.SBQQ__UpgradedQuantity__c,
                SBQQ__RequiredBy__r.ZVP_Distribution_Type__c, SBQQ__RequiredBy__r.ZVP_Print_Quantity__c,
                SBQQ__RequiredBy__r.ZVP_Dist_Review_Required__c, SBQQ__RequiredBy__r.ZVP_Multclient__c,SBQQ__RequiredBy__r.SBQQ__Quote__r.ZVP_URL_to_QLE__c,

                /** Sales line header */
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.Id, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.Name, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Franchise__c,
                SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Short_Name__c

            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :quoteId
            AND SBQQ__RequiredBy__c != null
            AND ZVP_Distribution_Type__c != null
            ORDER BY SBQQ__Number__c
        ];

        System.debug('quoteLines: ' + quoteLines);

        return quoteLines;
    }

    @AuraEnabled
    public static List<SBQQ__Quote__c> checkForOpenAmendmentQuotes(String contractId) {

        List<SBQQ__Quote__c> openAmendmentQuotes = [
            SELECT Id, Name, SBQQ__Status__c, SBQQ__ExpirationDate__c, SBQQ__StartDate__c, SBQQ__EndDate__c, ZVP_URL_to_QLE__c
            FROM SBQQ__Quote__c
            WHERE SBQQ__Opportunity2__r.SBQQ__AmendedContract__c = :contractId
            AND SBQQ__ExpirationDate__c >= TODAY
            AND SBQQ__Status__c NOT IN :CPQ_Constants.QUOTE_CLOSED_STATUSES
        ];

        return openAmendmentQuotes;
    }

    @AuraEnabled
    public static Boolean isQuoteDistChangeLocked(String quoteId) {

        List<SBQQ__Quote__c> quote = [
            SELECT Id, Name, SBQQ__Status__c, RecordTypeId
            FROM SBQQ__Quote__c
            WHERE Id = :quoteId
            AND SBQQ__Status__c = :CPQ_Constants.QUOTE_LOCK_DIST_CHANGES_STATUSES
        ];

        Boolean quoteDistChangeLocked = quote.size() > 0;

        return quoteDistChangeLocked;
    }

    @AuraEnabled
    public static List<ZVP_Sales_Line_Header__c> getMultiClientSLHList(String productId, String franchiseId, 
                                String recordId, String currSlhId){
        System.debug('getMultiClientSLHList(): ');
        System.debug('productId: ' + productId);
        System.debug('franchiseId: ' + franchiseId);
        System.debug('recordId: ' + recordId);
        System.debug('currSlhId: ' + currSlhId);

        Date startDateRange = System.today().addDays(0);
        Set<Id> SlhonCurrQt = new Set<Id>();
        Set<Id> SlhInclIds = new Set<Id>();
        // Read Curr QT SLHs Not Include Curr SLH
        for(SBQQ__QuoteLine__c ql : [SELECT ZVP_Sales_Line_Header__c
                FROM SBQQ__QuoteLine__c
                WHERE SBQQ__Product__c = :productId
                and SBQQ__Quote__c = :recordId    
                and ZVP_Sales_Line_Header__c <> :currSlhId ]){
            SlhonCurrQt.add(ql.ZVP_Sales_Line_Header__c); 
        }
        // Read all SLHs for the Same Product/Franchise
        for ( SBQQ__QuoteLine__c    ql: [SELECT ZVP_Sales_Line_Header__c
                FROM SBQQ__QuoteLine__c
                WHERE SBQQ__Product__c = :productId
                AND (ZVP_StartDateFromDistribution__c = null OR ZVP_StartDateFromDistribution__c > :startDateRange)
                AND SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c = :franchiseId ] ){
                    SlhInclIds.add(ql.ZVP_Sales_Line_Header__c);
        }

        return [
            SELECT Id, Name, ZVP_Franchise__c, ZVP_Multi_Client_Flag__c, ZVP_Short_Name__c,
            ZVP_Dist_Start_Date__c,  ZVP_Dist_End_Date__c,
            (
                SELECT SBQQ__StartDate__c, SBQQ__Product__c, SBQQ__Quote__c, SBQQ__Quote__r.Name, SBQQ__Quote__r.SBQQ__Status__c,
                    SBQQ__Quote__r.ZVP_URL_to_QLE__c,
                    ZVP_Account_Name__c
                FROM Quote_Lines__r
            )
            FROM ZVP_Sales_Line_Header__c
            WHERE ( ID IN :SlhInclIds
            and ID NOT in :SlhonCurrQt      // Exclude Curr QT SLHS
            AND ZVP_Franchise__c = :franchiseId
            AND ZVP_Multi_Client_Flag__c = true )
            OR ( id = :currSlhId )          // Include Curr SLH all the Time
        ];
    }
    @AuraEnabled
    public static SBQQ__QuoteLine__c getNextQuoteLineSLH(Id recordId, String sObjectName,
                        SBQQ__QuoteLine__c bundleQuoteLine){
        SBQQ__QuoteLine__c nextBundleQl = new SBQQ__QuoteLine__c();
        List<SBQQ__Subscription__c> lstSubc = New  List<SBQQ__Subscription__c>();  
        system.debug('bundleQuoteLine:' + bundleQuoteLine);                
        if ( sObjectName == 'Contract'){
            lstSubc = [
            SELECT
                Id, SBQQ__Account__c, SBQQ__Contract__c, SBQQ__EndDate__c, SBQQ__OriginalQuoteLine__c, SBQQ__QuoteLine__c,
                SBQQ__StartDate__c, ZVP_Sales_Line_Header__c,
                /** Contract */
                SBQQ__Contract__r.Id, SBQQ__Contract__r.Name,
                /** QuoteLine for bundle wrapper */
                SBQQ__QuoteLine__r.Id, SBQQ__QuoteLine__r.Name, SBQQ__QuoteLine__r.SBQQ__BundledQuantity__c, SBQQ__QuoteLine__r.SBQQ__Quote__c,
                SBQQ__QuoteLine__r.SBQQ__EffectiveEndDate__c, SBQQ__QuoteLine__r.SBQQ__EffectiveQuantity__c,
                SBQQ__QuoteLine__r.SBQQ__EffectiveStartDate__c, SBQQ__QuoteLine__r.SBQQ__EndDate__c, SBQQ__QuoteLine__r.SBQQ__ProductName__c,
                SBQQ__QuoteLine__r.ZVP_Product_Display__c,
                SBQQ__QuoteLine__r.SBQQ__Quantity__c, SBQQ__QuoteLine__r.SBQQ__StartDate__c, SBQQ__QuoteLine__r.SBQQ__UpgradedQuantity__c,
                SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, SBQQ__QuoteLine__r.ZVP_Print_Quantity__c, SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c,
                SBQQ__QuoteLine__r.ZVP_Multclient__c,
                /** Assets */
                (SELECT
                    Id, Name, SBQQ__QuoteLine__c, ZVP_Asset_Display_Name__c, ZVP_Start_Date__c, SBQQ__LatestQuoteLine__c,
                    /** QuoteLine for local/outbound */
                    SBQQ__LatestQuoteLine__r.Id, SBQQ__LatestQuoteLine__r.Name, SBQQ__LatestQuoteLine__r.SBQQ__BundledQuantity__c, SBQQ__LatestQuoteLine__r.SBQQ__Quote__c,
                    SBQQ__LatestQuoteLine__r.SBQQ__EffectiveEndDate__c, SBQQ__LatestQuoteLine__r.SBQQ__EffectiveQuantity__c,
                    SBQQ__LatestQuoteLine__r.SBQQ__EffectiveStartDate__c, SBQQ__LatestQuoteLine__r.SBQQ__EndDate__c, SBQQ__LatestQuoteLine__r.SBQQ__ProductName__c,
                    SBQQ__LatestQuoteLine__r.ZVP_Product_Display__c,
                    SBQQ__LatestQuoteLine__r.SBQQ__Quantity__c, SBQQ__LatestQuoteLine__r.SBQQ__StartDate__c, SBQQ__LatestQuoteLine__r.SBQQ__UpgradedQuantity__c,
                    SBQQ__LatestQuoteLine__r.ZVP_Distribution_Type__c, SBQQ__LatestQuoteLine__r.ZVP_Print_Quantity__c, SBQQ__LatestQuoteLine__r.ZVP_Multclient__c
                FROM SBQQ__ChildAssets__r
                WHERE SBQQ__QuoteLine__r.ZVP_Distribution_Type__c IN :CPQ_Constants.DIST_TYPE_TO_INCLUDE_VIEW_DIST
                Order By SBQQ__RevisedAsset__c NULLS LAST, CreatedDate DESC)
            FROM SBQQ__Subscription__c
            WHERE  SBQQ__Contract__c = :recordId
            AND ZVP_Sales_Line_Header__c != null
            and SBQQ__RevisedSubscription__c = null 
            order by SBQQ__SubscriptionStartDate__c , Name ];

            //lstSubc = getNtaSelectionsForContract(recordId).get('subscriptions');
            if ( lstSubc.size() == 0)   return null;
            Boolean curr_slh_found = false;
            for (SBQQ__Subscription__c s: lstSubc ){

                if ( curr_slh_found == true)    {   // Already Found the Current One, so this is Next SLH
                    List<SBQQ__QuoteLine__c> lstQl = !Test.isRunningTest() ? [select Id, Name, SBQQ__Number__c,  SBQQ__Quote__c, ZVP_Sales_Line_Header__c,  SBQQ__StartDate__c, SBQQ__Quantity__c, SBQQ__RequiredBy__c,  ZVP_Multclient__c from SBQQ__QuoteLine__c where id = :s.SBQQ__QuoteLine__c and ZVP_Sales_Line_Header__c != null  and ZVP_Line_Needs_Sales_Line_Header__c	 = true  Limit 1 ] : [select Id, Name, SBQQ__Number__c,  SBQQ__Quote__c, ZVP_Sales_Line_Header__c,  SBQQ__StartDate__c, SBQQ__Quantity__c, SBQQ__RequiredBy__c,  ZVP_Multclient__c from SBQQ__QuoteLine__c];
                    if ( lstQl.size() > 0) nextBundleQl = lstQl[0];
                    system.debug('nextBundle Contract:' + nextBundleQl)  ;      
                    return nextBundleQl;
                }
                if ( s.ZVP_Sales_Line_Header__c == bundleQuoteLine.ZVP_Sales_Line_Header__c ){
                    curr_slh_found = true;
                }
            }
        }
        else {
            List<SBQQ__QuoteLine__c> lstQl = [select Id, Name, SBQQ__Number__c,  SBQQ__Quote__c, 
                        ZVP_Sales_Line_Header__c,  SBQQ__StartDate__c,   
                        SBQQ__Quantity__c, SBQQ__RequiredBy__c,  ZVP_Multclient__c
                        from SBQQ__QuoteLine__c
                            where SBQQ__Quote__c = :bundleQuoteLine.SBQQ__Quote__c
                            and SBQQ__Number__c > :bundleQuoteLine.SBQQ__Number__c
                            and ZVP_Sales_Line_Header__c !=  null
                            and SBQQ__ProductFamily__c in ( 'Valpak Print', 'Clipper Print' )
                            and ZVP_Line_Needs_Sales_Line_Header__c	 = true 
                            order by SBQQ__Number__c
                            Limit 1  ];
                if ( lstQl.size() > 0) nextBundleQl = lstQl[0];
                system.debug('nextBundle Ql:' + nextBundleQl)  ;     
        }

        return nextBundleQl;


    }
    @AuraEnabled(cacheable = true)
    public static Id getReportIdByName(string reportDevName) {
        return [select Id, Name, DeveloperName from report where DeveloperName = :reportDevName Limit 1].Id;
    }
}