public with sharing class bkgjob_AutoERepeate_AdRequests implements Database.Batchable<SObject>,Database.Stateful,  Database.AllowsCallouts {
    
    // Instance variables for stateful processing
    public  List<String> emailBodies = new List<String>();
    public  Integer processedCount = 0;
    public  Integer skippedCount = 0;
    public  Integer errorCount = 0;
    
    public String query =  'SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c, ' +
        'ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c  ' +
        'FROM ZVP_Job__c ' +
        'WHERE ZVP_MailDate__c >= Today' +
        ' AND ZVP_Sig_ATPDT__c != null ' + 
        ' AND ZVP_Delete_Flag__c = false' ;
//-------------------------------------------------------------------------------------------------------------//    
    // Constructors
    public bkgjob_AutoERepeate_AdRequests() {
        /*
        emailBodies = new List<String>();
        processedCount = 0;
        skippedCount = 0;
        errorCount = 0;
        */
        // Process Jobs Art Deadline in Next 30 Days
        this.query += ' AND ZVP_Sig_ATPDT__c = NEXT_N_DAYS:30 ';
    }
    
    public bkgjob_AutoERepeate_AdRequests(Id jobId) {
        //this();
        this.query += ' AND Id = \'' + jobId + '\'';
    }
    
    // Batch interface methods
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<ZVP_Job__c> scope) {
        for (ZVP_Job__c currentJob : scope) {
            try {
                processAutoERepeatJob(currentJob);
            } catch (Exception e) {
                errorCount++;
                logError('Job Processing Error', currentJob.Name, e.getMessage());
            }
        }
    }
    
    public void finish(Database.BatchableContext bc) {
        sendSummaryEmail();
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Main processing method
    public void processAutoERepeatJob(ZVP_Job__c currentJob) {
        System.debug('Processing Current Job: ' + currentJob.Name + ' | Franchise: ' + 
                     currentJob.ZVP_Job_Franchise_Display_Name__c + ' | Mail Date: ' + currentJob.ZVP_MailDate__c);
        
        // Step 1: Find previous job
        ZVP_Job__c previousJob = findPreviousJob(currentJob);
        if (previousJob == null) {
            System.debug('No previous job found for: ' + currentJob.Name);
            return;
        }
        
        // Step 2: Validate ATP deadline
        if (validateATPDeadline(currentJob, previousJob) == false) {
            System.debug('ATP deadline not met for: ' + previousJob.Name);
            return;
        }
        
        // Step 3: Get completed cases from previous job
        Set<Id> completedCaseIds = getCompletedCaseIds(previousJob);
        if (completedCaseIds.isEmpty()) {
            emailBodies.add('\n' + currentJob.Name + ' ' + currentJob.ZVP_Job_Franchise_Display_Name__c +
              ' Previous job: ' + previousJob.Name + ' 0 Completed Cases, so Process Skipped ' );
            System.debug('No completed cases found for previous job: ' + previousJob.Name);
            return;
        }
        
        System.debug('Previous job qualified: ' + previousJob.Name + ' | Completed Cases: ' + completedCaseIds.size());
        emailBodies.add('\n' + currentJob.Name + ' ' + currentJob.ZVP_Job_Franchise_Display_Name__c +
          ' Previous job: ' + previousJob.Name + ' #of Completed Cases: ' + completedCaseIds.size());

         // Step 4: Process auto e-repeat
        processAutoERepeat(currentJob, completedCaseIds);
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Find the previous job for the same franchise and brand
    @testvisible
    public static  ZVP_Job__c findPreviousJob(ZVP_Job__c currentJob) {
        List<ZVP_Job__c> previousJobs = [
            SELECT Id, Name, ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Job_Franchise_Display_Name__c,
                   ZVP_is_Clipper_Magazine__c, ZVP_Brand__c, ZVP_SIG_APPR_PRFDT__c
            FROM ZVP_Job__c
            WHERE ZVP_Franchise__c = :currentJob.ZVP_Franchise__c
                AND ZVP_Brand__c = :currentJob.ZVP_Brand__c
                AND ZVP_MailDate__c < :currentJob.ZVP_MailDate__c
                AND ZVP_Delete_Flag__c = false
            ORDER BY ZVP_MailDate__c DESC
            LIMIT 1
        ];
        
        return previousJobs.isEmpty() ? null : previousJobs[0];
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Validate ATP deadline + 3 business days has passed
    @testvisible
    public  Boolean validateATPDeadline(ZVP_Job__c currentJob, ZVP_Job__c previousJob) {
        if (previousJob.ZVP_SIG_APPR_PRFDT__c == null) {
            return false;
        }
        
        Datetime atpPlus3 = Util.addBusinessDays(previousJob.ZVP_SIG_APPR_PRFDT__c, 3);
        System.debug('Previous Job: ' + previousJob.Name + ' | ATP: ' + 
                     previousJob.ZVP_SIG_APPR_PRFDT__c + ' | ATP+3: ' + atpPlus3);
        if ( atpPlus3 > System.Now() ){
        emailBodies.add('\n' + currentJob.Name + ' ' + currentJob.ZVP_Job_Franchise_Display_Name__c +
          ' Previous job: ' + previousJob.Name + ' ATP+3 Days: ' + atpPlus3.format() + ' Future, so Process Skipped');            
        return false;
        }
        
        return true;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Get completed case IDs from previous job distributions
    @TestVisible
    public static Set<Id> getCompletedCaseIds(ZVP_Job__c previousJob) {
        Set<Id> completedCaseIds = new Set<Id>();
        
        List<ZVP_Job_NTA_Selection__c> distributions = [
            SELECT Id, Name,
                   ZVP_Distribution_Version__r.ZVP_Ad_Request__c,
                   ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_JobNTA__r.ZVP_Job__c = :previousJob.Id
                AND ZVP_JobNTA__r.ZVP_is_Sub_NTA__c = false
                AND ZVP_Is_Deleted__c = false
                AND ZVP_Pending_Add__c = false
                AND ZVP_Pending_Delete__c = false
                AND ZVP_Distribution_Version__r.ZVP_Pending_Delete__c = false
                AND ZVP_Distribution_Version__r.ZVP_Ad_Request__c != null
                AND ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status = 'Completed'
                AND (NOT ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Material_Codes__c LIKE 'SOLO%')
                AND (NOT ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Material_Codes__c LIKE 'CIR%')
                AND (NOT ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Material_Codes__c LIKE 'C2P%')
        ];
        
        Boolean allCompleted = true;
        for (ZVP_Job_NTA_Selection__c dist : distributions) {
            completedCaseIds.add(dist.ZVP_Distribution_Version__r.ZVP_Ad_Request__c);
        }
        
        return completedCaseIds ;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Main processing logic for auto e-repeat
    @testvisible
    public void processAutoERepeat(ZVP_Job__c currentJob, Set<Id> completedCaseIds) {
     
        // Get open case IDs from current job
        Set<Id> openCaseIds = getOpenCaseIds(currentJob);
        if ( openCaseIds == null  ) { 
            System.debug('No open cases found for current job: ' + currentJob.Name);
            return;
        }
        
        emailBodies.add( '\n' + currentJob.Name + ' ' + currentJob.ZVP_Job_Franchise_Display_Name__c + ' Auto E-Repeat Process Started.... : '  );
        system.debug('emailBodies:' +   String.join(emailBodies, '\n'));

        // Query open cases with all required data
        List<Case> openCases = queryOpenCases(openCaseIds);
        if (openCases ==  null ) {
            System.debug('No eligible open cases after filtering');
            return;
        }
        
        // Query completed cases with all required data
        List<Case> completedCases = queryCompletedCases(completedCaseIds);
        if (completedCases == null ) {
            System.debug('No completed cases data found');
            return;
        }
        
        // Build maps for efficient lookups
        Map<Id, List<Case>> accountToCompletedCasesMap = buildAccountCaseMap(completedCases);
        Set<Id> salesLineHeaderIds = extractSalesLineHeaderIds(completedCases);
        Map<Id, Order__c> vpoMap = queryVPOOrders(salesLineHeaderIds);
        
        // Process each open case
        List<Case> casesToUpdate = new List<Case>();
        List<Case> skippedCases = new List<Case>();
        
        for (Case openCase : openCases) {
            try {
                Case matchedCase = findMatchingCompletedCase(openCase, accountToCompletedCasesMap, vpoMap);
                
                if (matchedCase != null) {
                     updateCaseForERepeat(openCase, matchedCase, vpoMap);
                            
                            casesToUpdate.add(openCase);
                            processedCount++;
                }
                else {
                    openCase.ZVP_Auto_E_Repeat__c = 'Skipped';
                    skippedCases.add(openCase);
                    skippedCount++;
                } 
            } catch (Exception e) {
                errorCount++;
                logError('Case Processing Error', openCase.CaseNumber, e.getMessage());
            }
        }
//---------------------UPDATE Data------------------//         
        // Perform bulk DML operations
        updateCasesInBulk(skippedCases, 'Skipped');
        updateCasesInBulk(casesToUpdate, 'E-Repeated');
        
        // Send to outbound queue
        if (!casesToUpdate.isEmpty()) {
            sendToOutboundQueue(casesToUpdate);
        }
        
        update currentJob;
//--------------------------------------------------------------------------//
        
        emailBodies.add( '\n' + currentJob.Name + ' ' + currentJob.ZVP_Job_Franchise_Display_Name__c  + ' Auto E-Repeat Process Completed. ' );


    }   // Auto E-Repeat
//-------------------------------------------------------------------------------------------------------------//    
    // Get open case IDs from current job distributions
    @testvisible
    public  Set<Id> getOpenCaseIds(ZVP_Job__c currentJob) {
        Set<Id> openCaseIds = new Set<Id>();
        
        List<ZVP_Job_NTA_Selection__c> distributions = [
            SELECT ZVP_Distribution_Version__r.ZVP_Ad_Request__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_JobNTA__r.ZVP_Job__c = :currentJob.Id
                AND ZVP_JobNTA__r.ZVP_is_Sub_NTA__c = false
                AND ZVP_Is_Deleted__c = false
                AND ZVP_Pending_Add__c = false
                AND ZVP_Pending_Delete__c = false
                AND ZVP_Distribution_Version__r.ZVP_Pending_Delete__c = false
                AND ZVP_Distribution_Version__r.ZVP_Ad_Request__c != null
                AND ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status = 'Pending Rep Action' 
        ];
        
        for (ZVP_Job_NTA_Selection__c dist : distributions) {
            openCaseIds.add(dist.ZVP_Distribution_Version__r.ZVP_Ad_Request__c);
        }
        
        return openCaseIds;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Query open cases with all required fields
    @testvisible
    public  List<Case> queryOpenCases(Set<Id> caseIds) {
        return [
            SELECT Id, CaseNumber, Status, Priority, AccountId, Account.Name,
                   ZVP_Material_Codes__c, ZVP_Earliest_Service_Date__c,
                   Account.ZVP_Franchise__r.AccountNumber,
                   Account.ZVP_Override_Expiration_Date_Option__c,
                   ZVP_Art_Deadline__c, ZVP_Material_Brand__c,
                   ZVP_CCO_Quote_Line__r.ZVP_Discount_Promotion__c,
                   ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c,
                   ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c,
                   ZVP_Quote_Line__r.SBQQ__RequiredBy__r.SBQQ__ProductCode__c,
                   ZVP_VPO_Reference_Ad__c,
                   (SELECT ZVP_Sales_Line_Header__c,
                           (SELECT ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name
                            FROM Job_NTA_Selections__r
                            ORDER BY ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name)
                    FROM Distribution_Versions__r)
            FROM Case
            WHERE Id IN :caseIds
                AND ZVP_Record_Type__c = 'AD Request'
                AND Status = 'Pending Rep Action'
                AND ZVP_Auto_E_Repeat__c = NULL
                AND ZVP_Quote__c != NULL
                AND Account.ZVP_E_Repeat_Opt_Out_Reason__c = NULL
                AND (NOT ZVP_Material_Codes__c LIKE 'SOLO%')
                AND (NOT ZVP_Material_Codes__c LIKE 'CIR%')
                AND ZVP_Quote_Line__r.SBQQ__RequiredBy__r.SBQQ__ProductCode__c != 'CL-LDPP'
                AND ZVP_Quote_Line__r.SBQQ__RequiredBy__r.SBQQ__ProductCode__c != 'CL-OFFPAGE'
                AND ZVP_Earliest_Service_Date__c >= TODAY
                AND ZVP_Earliest_Service_Date__c != NULL
                AND ZVP_Date_Time_Working__c = NULL
        ];
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Query completed cases with all required fields
    @testvisible
    public  List<Case> queryCompletedCases(Set<Id> caseIds) {
        return [
            SELECT Id, CaseNumber, Status, Priority, AccountId, Account.Name,
                   ZVP_Material_Codes__c, ZVP_Earliest_Service_Date__c,
                   ZVP_Art_Deadline__c, ZVP_External_Graphic_ID__c,
                   ZVP_CCO_Quote_Line__r.ZVP_Discount_Promotion__c,
                   ZVP_VPO_Reference_Ad__c,
                   (SELECT ZVP_Sales_Line_Header__c,
                           (SELECT ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name
                            FROM Job_NTA_Selections__r
                            ORDER BY ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.Name)
                    FROM Distribution_Versions__r)
            FROM Case
            WHERE Id IN :caseIds
                AND ZVP_Record_Type__c = 'AD Request'
                AND Status = 'Completed'
                AND ZVP_Quote__c != NULL
                AND ZVP_External_Graphic_ID__c != NULL
                AND ZVP_is_DPS_Ad__c = false
                AND ZVP_Earliest_Service_Date__c != NULL
            ORDER BY AccountId, ZVP_Earliest_Service_Date__c DESC
        ];
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Build map of account to completed cases
    @testvisible
    public static  Map<Id, List<Case>> buildAccountCaseMap(List<Case> completedCases) {
        Map<Id, List<Case>> accountCaseMap = new Map<Id, List<Case>>();
        
        for (Case completedCase : completedCases) {
            if (!accountCaseMap.containsKey(completedCase.AccountId)) {
                accountCaseMap.put(completedCase.AccountId, new List<Case>());
            }
            accountCaseMap.get(completedCase.AccountId).add(completedCase);
        }
        
        return accountCaseMap;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Extract sales line header IDs from completed cases
    @testvisible
    public static  Set<Id> extractSalesLineHeaderIds(List<Case> completedCases) {
        Set<Id> slhIds = new Set<Id>();
        
        for (Case completedCase : completedCases) {
            if (completedCase.Distribution_Versions__r != null) {
                for (ZVP_Distribution_Version__c dv : completedCase.Distribution_Versions__r) {
                    if (dv.ZVP_Sales_Line_Header__c != null) {
                        slhIds.add(dv.ZVP_Sales_Line_Header__c);
                    }
                }
            }
        }
        
        return slhIds;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Query VPO orders for sales line headers
    @testvisible
    public  Map<Id, Order__c> queryVPOOrders(Set<Id> salesLineHeaderIds) {
        Map<Id, Order__c> vpoMap = new Map<Id, Order__c>();
        
        if (salesLineHeaderIds == null ) {
            return vpoMap;
        }
        
        for (Order__c vpo : [
            SELECT Id, Name, ZVP_Sales_Line_Header__c, ZVP_Distribution_Version__c,
                   ZVP_Order_Status__c, ZVP_Graphic_Status__c  
            FROM Order__c
            WHERE ZVP_Sales_Line_Header__c IN :salesLineHeaderIds
                AND ZVP_Graphic_Status__c = 'RFO'
        ]) {
            vpoMap.put(vpo.ZVP_Sales_Line_Header__c, vpo);
            if (vpo.ZVP_Distribution_Version__c != null) {
                vpoMap.put(vpo.ZVP_Distribution_Version__c, vpo);
            }
        }
        
        return vpoMap;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Find matching completed case for an open case
    @testvisible
    public  Case findMatchingCompletedCase(Case openCase, Map<Id, List<Case>> accountCaseMap, Map<Id, Order__c> vpoMap) {
        
        if (!accountCaseMap.containsKey(openCase.AccountId)) {
            logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, null, 
                      openCase.AccountId + ' did not have completed cases in Previous Job');
            openCase.ZVP_Auto_E_Repeat_Notes__c = 'Account did not have completed cases in Previous Job';
            return null;
        }
        
        List<Case> completedCases = accountCaseMap.get(openCase.AccountId);
        Set<String> openCaseNTAs = extractNTANames(openCase);
        
        for (Case completedCase : completedCases) {
            
            // Check material codes match
            if (completedCase.ZVP_Material_Codes__c != openCase.ZVP_Material_Codes__c) {
                logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, 
                          completedCase.CaseNumber, 
                          'Product not matched: ' + completedCase.ZVP_Material_Codes__c);
                openCase.ZVP_Auto_E_Repeat_Notes__c = completedCase.CaseNumber + 
                          ' Product not matched: ' + completedCase.ZVP_Material_Codes__c;                          
                continue;
            }
            
            // Check CCO promotion match
            if (openCase.ZVP_CCO_Quote_Line__r?.ZVP_Discount_Promotion__c == 'CCO' &&
                completedCase.ZVP_CCO_Quote_Line__r?.ZVP_Discount_Promotion__c != 'CCO') {
                logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, 
                          completedCase.CaseNumber, 
                          ' Not matched: CCO not allowed with Non-CCO');
                openCase.ZVP_Auto_E_Repeat_Notes__c = completedCase.CaseNumber + 
                          ' Not matched: CCO not allowed with Non-CCO';                          
                continue;
            }
            
            // Check distribution/NTA match
            Set<String> completedCaseNTAs = extractNTANames(completedCase);
            if (!openCaseNTAs.equals(completedCaseNTAs)) {
                logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, 
                          completedCase.CaseNumber, 
                          ' Distribution not matched: ' + openCaseNTAs + ' vs ' + completedCaseNTAs);
                openCase.ZVP_Auto_E_Repeat_Notes__c = completedCase.CaseNumber + 
                          ' Distribution not matched: ' + openCaseNTAs + ' vs ' + completedCaseNTAs; 
                openCase.ZVP_Auto_E_Repeat_Notes__c = openCase.ZVP_Auto_E_Repeat_Notes__c.left(255);                           
                continue;
            }
            
            // Match found
            logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, 
                      completedCase.CaseNumber, 
                      ' Account Product Dist Matched: ' + completedCase.ZVP_External_Graphic_ID__c);
            openCase.ZVP_Auto_E_Repeat_Notes__c = completedCase.CaseNumber + 
                          ' Account Product Dist Matched: ' + completedCase.ZVP_External_Graphic_ID__c;   
                
            // Find Completed Case has VPO Order + RFO
            if (openCase.ZVP_Material_Brand__c == 'Valpak') {
              Boolean  referenceFound = setValpakReference(openCase, completedCase, vpoMap); 
              if ( referenceFound == false) return null;
            }                         

            return completedCase;
        }
        
        return null;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Extract NTA names from case distributions
    @testvisible
    public static  Set<String> extractNTANames(Case caseRecord) {

        Set<String> ntaNames = new Set<String>();

        if (caseRecord.Distribution_Versions__r == null) return ntaNames;

        for (ZVP_Distribution_Version__c dv : caseRecord.Distribution_Versions__r) {
            if (dv.Job_NTA_Selections__r == null) continue;

            for (ZVP_Job_NTA_Selection__c jns : dv.Job_NTA_Selections__r) {
                String name = jns.ZVP_JobNTA__r?.ZVP_FranchiseNTA_Lookup__r?.Name;
                if (name != null) {
                    ntaNames.add(name);
                }   // Job NTA Selection 
            }
        }   // Dist Ver

        return ntaNames;

    }
//-------------------------------------------------------------------------------------------------------------//    
    // Update case for e-repeat
    @testvisible
    public void  updateCaseForERepeat(Case openCase, Case matchedCase, Map<Id, Order__c> vpoMap) {
       
        // Calculate expiration date
        Date expirationDate = calculateExpirationDate(openCase);
        
        // Set common fields
        openCase.Status = 'Working';
        openCase.ZVP_Artwork_Options__c = 'Auto E-Repeat';
        openCase.ZVP_E_Repeat_Ad_Request__c = true;
        openCase.ZVP_New_Expiration_Date__c = expirationDate;
        openCase.ZVP_Expiration_Date_Option__c = 'Custom Date';
        openCase.ZVP_Auto_E_Repeat__c = 'E-Repeated';
        
        // Set reference based on material brand
        if (openCase.ZVP_Material_Brand__c == 'Valpak') {
            setValpakReference(openCase, matchedCase, vpoMap);
        } else {
            
            openCase.ZVP_Reference_Ad_Request_Case__c = matchedCase.Id;
            logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, 
                      matchedCase.CaseNumber, 
                      'Auto E-Repeated with Ref Case: ' + matchedCase.CaseNumber);
        }
      
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Calculate expiration date based on account settings
    @testvisible
    public  Date calculateExpirationDate(Case openCase) {
        Date expirationDate;
        
        switch on openCase.Account.ZVP_Override_Expiration_Date_Option__c {
            when '30 days after ESD' {
                expirationDate = openCase.ZVP_Earliest_Service_Date__c.addDays(30);
            }
            when '45 days after ESD' {
                expirationDate = openCase.ZVP_Earliest_Service_Date__c.addDays(45);
            }
            when '60 days after ESD' {
                expirationDate = openCase.ZVP_Earliest_Service_Date__c.addDays(60);
            }
            when 'End of Next Month after ESD' {
                expirationDate = Util.getEndOfNextMonth(openCase.ZVP_Earliest_Service_Date__c);
            }
            when else {
                // Use quote line expiration dates or default
                if (openCase.ZVP_Quote_Line__r?.SBQQ__RequiredBy__r?.ZVP_Sales_Line_Header__r?.ZVP_Earliest_Exp_Date__c != null) {
                    expirationDate = openCase.ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c;
                } else if (openCase.ZVP_Quote_Line__r?.ZVP_Sales_Line_Header__r?.ZVP_Earliest_Exp_Date__c != null) {
                    expirationDate = openCase.ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c;
                } else {
                    expirationDate = openCase.ZVP_Earliest_Service_Date__c.addDays(56);
                }
            }
        }
        
        return expirationDate;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Set Valpak reference VPO order
    @testvisible
    public  Boolean setValpakReference(Case openCase, Case matchedCase, Map<Id, Order__c> vpoMap) {
        Boolean vpoFound = false;
        
        if (matchedCase.Distribution_Versions__r != null) {
            for (ZVP_Distribution_Version__c dv : matchedCase.Distribution_Versions__r) {
                Order__c vpo = null;
                
                // Try to find VPO by distribution version ID first
                if (dv.Id != null && vpoMap.containsKey(dv.Id)) {
                    vpo = vpoMap.get(dv.Id);
                } else if (dv.ZVP_Sales_Line_Header__c != null && vpoMap.containsKey(dv.ZVP_Sales_Line_Header__c)) {
                    vpo = vpoMap.get(dv.ZVP_Sales_Line_Header__c);
                }
                
                if (vpo != null && openCase.ZVP_VPO_Reference_Ad__c == null) {
                    openCase.ZVP_VPO_Reference_Ad__c = vpo.Id;
                    logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, 
                              matchedCase.CaseNumber, 
                              'Auto E-Repeated: ' + vpo.Name);
                    openCase.ZVP_Auto_E_Repeat_Notes__c = matchedCase.CaseNumber + ' Auto E-Repeated: ' + vpo.Name ;                             
                    vpoFound = true;
                    break;
                }
            }
        }
        
        if (openCase.ZVP_VPO_Reference_Ad__c == null ) {
            logMessage(openCase.CaseNumber, openCase.ZVP_Material_Codes__c, 
                      matchedCase.CaseNumber, 
                      ' No VPO Order Found w/ RFO');
             openCase.ZVP_Auto_E_Repeat_Notes__c = matchedCase.CaseNumber + 
                           ' No VPO Order Found w/ RFO';                        
        }
        return vpoFound;
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Bulk update cases
    @testvisible
    public   void updateCasesInBulk(List<Case> casesToUpdate, String updateType) {
        if (casesToUpdate == null ) {
            return;
        }
        
        Database.SaveResult[] results = Database.update(casesToUpdate, false);
        
        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult sr = results[i];
            if (!sr.isSuccess()) {
                errorCount++;
                for (Database.Error err : sr.getErrors()) {
                    logError('Error ' + updateType + ' Case', 
                            casesToUpdate[i].CaseNumber, 
                            err.getMessage());
                }
            }
        }
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Send cases to outbound queue
    @testvisible
    public  void sendToOutboundQueue(List<Case> casesToSend) {
        try {
            List<Case> caseIds = new List<Case>();
            for (Case c : casesToSend) {
                caseIds.add(new Case(Id = c.Id));
            }
            CaseTriggerHandler.createOutQueueForAdRequests(caseIds, null);
        } catch (Exception e) {
            errorCount++;
            logError('Outbound Queue Error', 'Batch', e.getMessage());
        }
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Logging methods
    @testvisible
    public   void logMessage(String caseNumber, String materialCode, String completedCaseNumber, String message) {
        String logEntry = caseNumber + '\t' + materialCode + '\t' + 
                         (completedCaseNumber != null ? completedCaseNumber : '') + '\t' + message;
        emailBodies.add(logEntry);
    }
    
    @testvisible
    public   void logError(String errorType, String identifier, String errorMessage) {
        String logEntry = 'ERROR: ' + errorType + '\t' + identifier + '\t' + errorMessage;
        emailBodies.add(logEntry);
        System.debug(logEntry);
    }
//-------------------------------------------------------------------------------------------------------------//    
    // Send summary email
    @testvisible
    public  void sendSummaryEmail() {
        if (emailBodies == null || emailBodies.size() == 0) {
            return;
        }
        
        String emailBody = 'Auto E-Repeat Ad Request Process Summary\n\n' +
                          'Statistics:\n' +
                          '- Processed (E-Repeated): ' + processedCount + '\n' +
                          '- Skipped: ' + skippedCount + '\n' +
                          '- Errors: ' + errorCount + '\n\n' +
                          'Details:\n' +
                          'Ad Request\tProduct\tCompleted Case\tMessage\n' +
                          '--------------------------------------------------------------------\n' +
                          String.join(emailBodies, '\n');
        
        Util.sendMail(UserInfo.getUserEmail(), 
                     'Auto E-Repeat Ad Requests Process Completed', 
                     emailBody);
    }
//-------------------------------------------------------------------------------------------------------------//    
}