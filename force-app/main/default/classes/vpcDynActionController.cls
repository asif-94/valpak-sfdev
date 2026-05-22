public with sharing class vpcDynActionController {

    @AuraEnabled
    public static String submitActioin(String Key, Id recordId, String pastedData) {
        System.debug('Key: ' + Key);
        System.debug('Record Id: ' + recordId);
        System.debug('Pasted Data: ' + pastedData);

        List<List<String>> parsedData = new List<List<String>>();

        try {
            if (String.isBlank(pastedData)) {
                return 'No data received';
            }

            // Split by new lines
            List<String> rows = pastedData.split('\n');

            

            for (String row : rows) {
                row = row.trim();
                if (String.isBlank(row)) {
                    continue; // skip empty lines
                }

                // Split each row by tab (\t)
                List<String> fields = row.split('\\t');

                // Debug each row
                System.debug('Row fields: ' + fields);

                parsedData.add(fields);

                
            }
           
        } catch (Exception e) {
            throw new AuraHandledException('Error Parsing data: ' + e.getMessage());
        }

         if ( Key == 'Save Wrap Distribution'){
                return saveWrapDistValidateData(key, recordId, parsedData);
         }


            if (Key == 'LoadProductsDistribution') {
                 return loadProductsDistributionValidateData(Key, recordId, parsedData);
            }
        return 'Processed ' + parsedData.size() + ' rows for record ' + recordId;

    }   // Submit Action

    public static String saveWrapDistValidateData(String key, Id recordId, List<List<String>> parsedData) {
        Id jobId ;
        Map<String,sObject> mapJN = New Map<String,sObject>();
        //List<qtDistData> lstqtD = New List<qtDistData>();
        Date maildate;
        string NTADesc = '';
        String sObjectType = recordId.getSObjectType().getDescribe().getName();
        System.debug('Processing for object: ' + sObjectType);
        // Map<ProductCode,Map<VersionName,List<Comma Seperated JobNTAId,...>>>
        Map<String,Map<String,List<String>>> mapLineVerJobNTAs = new Map<String,Map<String,List<String>>>();
        
        Set<String> setProdCodes = new Set<String>();
        try {
            // Example: you can check the SObject type dynamically
            
            Integer rowNumber = 0;
            for ( List<String> row : parsedData ) {
                System.debug('Row: ' + rowNumber + '->' + row);
                rowNumber++;

               // qtDistData qtD = New qtDistData();
               // qtD.rowNumber = rowNumber;

                Integer colNumber = 0;
                for (String cell : row) {
                    
                    System.debug( colNumber + ': ' + cell);
                    colNumber++;
                    if ( rowNumber == 1 && colNumber == 1 && cell != 'Wrap Name'){
                        util.raiseError('First row first column must be "Wrap Name"',null);
                    } // R1 C1
                    if ( rowNumber == 1 && colNumber == 2 ){
                       maildate = Util.string_to_Date( util.cleanupString(cell));
                       if ( maildate == null ){
                            util.raiseError('First row second column must be a valid date',null);
                        }
                        else {

                            System.debug('Mail Date: ' + maildate);
                            jobId = [select Id, Name from ZVP_Job__c 
                                        where ZVP_Job_Franchise_Display_Name__c Like '%4645%'
                                        and ZVP_MailDate__c = :maildate
                                        limit 1]?.Id;
                            if ( jobId == null ){
                                 util.raiseError('No Jobs found for the Save Wrap Market:' + maildate,null);
                            }
                            else {
                               mapJN = CPQ_Utils.getMapByProp([select Id, Name,ZVP_NTA__c , ZVP_NTA_Desc__c , ZVP_Wrap_Available_Status__c  , ZVP_Job__r.ZVP_MailDate__c,  
                                                    ZVP_Job__r.ZVP_Franchise__r.AccountNumber, ZVP_Job__r.Name 
                                                from ZVP_JobNTA__c 
                                                where ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c Like '%4645%'
                                                and ZVP_Job__c = :jobId
                                                and ZVP_Delete_Flag__c = false], 'ZVP_NTA_Desc__c');
                                }
                        }
                    } // R1 C2
                    if ( rowNumber >= 2 && colNumber == 1 ){
                        NTADesc = Util.cleanupString(cell);
                    }
                    if ( rowNumber >= 2 && colNumber == 2 && util.cleanupString(cell) == null ) continue;   // Skip Not Selected Page
                    String pageNum = Util.cleanupString(cell).trim();    
                    if ( rowNumber >= 2 && colNumber == 2 && pageNum != null ){
                        if ( mapJN.get(NTADesc) == null ){
                            util.raiseError('Line:' + rowNumber + ' No Job NTA found for the Save Wrap Market:' + NTADesc,null);
                        } 

                        //qtD.jobId = jobId;
                        ZVP_JobNTA__c jobNTA = (ZVP_JobNTA__c) mapJN.get(NTADesc);
                        //qtD.ntaDesc = NTADesc;
                        //qtD.mailDate = maildate; 
                        if ( jobNTA.ZVP_Wrap_Available_Status__c  .contains('SOLD') || !jobNTA.ZVP_Wrap_Available_Status__c  .contains(pageNum) ){
                            util.raiseError('Line:' + rowNumber + ' Page:' + pageNum + ' is Not available in NTA:' + NTADesc + ' Available:' + jobNTA.ZVP_Wrap_Available_Status__c  ,null);
                        } 
                        String ProdCode;
                        switch on pageNum {
                            when '1' {
                               ProdCode = 'CL-WFC'; 
                            }
                            when '2' {
                               ProdCode = 'CL-WP02'; 
                            }
                            when '3' {
                               ProdCode = 'CL-WP03'; 
                            }
                            when '4' {
                               ProdCode = 'CL-WBC'; 
                            }
                            when else {
                                util.raiseError('Line:' + rowNumber + ' Invalid Page Number in 2nd Column :' + pageNum,null);
                            }
                        }
                        
                        setProdCodes.add(ProdCode);
                        // Add Extra V1 Infront so Later Upload from File Program will Take Value after First "-" 
                        String VerKey = 'V1-' + 'V' + jobNTA.ZVP_NTA__c + ':' + jobNTA.ZVP_NTA_Desc__c;
                        VerKey = VerKey.left(30);

                        if ( mapLineVerJobNTAs.get(ProdCode) == null)
                            mapLineVerJobNTAs.put(ProdCode, new Map<String,List<String>>() );
                        Map<String,List<String>> mapVerJobNTAs = mapLineVerJobNTAs.get(ProdCode);

                        if ( mapVerJobNTAs.get(VerKey) == null)
                                mapVerJobNTAs.put(VerKey,new List<String>() );
                        List<String> lstJobNTAs =  mapVerJobNTAs.get(VerKey);
                        lstJobNTAs.add(jobNTA.Id + ',');    // Job NTA Id, ...
                        mapVerJobNTAs.put(VerKey,lstJobNTAs);
                        mapLineVerJobNTAs.put(ProdCode,mapVerJobNTAs);

                        //lstqtD.add(qtD);    // add Each Row of the Data
                    }
            }   // row
            
            
        }   // Parse Data
            
        } catch (Exception e) {
            throw new AuraHandledException('Error: ' + e.getMessage());
        }
       
        bkgjob_LoadQuoteDistribution batch = new bkgjob_LoadQuoteDistribution(recordId, setProdCodes, false, mapLineVerJobNTAs);
        Database.executeBatch(batch, 1); 

        return 'Data Submitted to Process. Wait for 5 minutes and Refresh Quote:  '  + recordId;

    }   // Save Wrap Dist Validate 


 public static String loadProductsDistributionValidateData(String key, Id recordId, List<List<String>> parsedData) {
    try {
        if (parsedData == null || parsedData.isEmpty()) {
            util.raiseError('No data found to process.', null);
        }

        Map<String, PricingAppController.productCart> groupedMap = new Map<String, PricingAppController.productCart>();
        Set<String> prodCodes = new Set<String>();
       // Set<String> uploadedJobOrIssueValues = new Set<String>();
        Set<String> franchiseNTASet = new Set<String>();
        Set<Date> mailDateSet = new Set<Date>();
        Map<String, String> bundleToProductCode = new Map<String, String>();

        Integer rowNumber = 0;

        // headers + required + bundle validation
        for (List<String> row : parsedData) {
            rowNumber++;

            if (row == null || row.isEmpty()) {
                continue;
            }

            String bundleNumber  = row.size() > 0 ? Util.cleanupString(row[0]) : null;
            String productCode   = row.size() > 1 ? Util.cleanupString(row[1]) : null;
            String version       = row.size() > 2 ? Util.cleanupString(row[2]) : null;
           // String jobNTAOrIssue = row.size() > 3 ? Util.cleanupString(row[3]) : null;
            String franchiseNTA = row.size() > 3 ? Util.cleanupString(row[3]) : null;
            String mailDateStr  = row.size() > 4 ? Util.cleanupString(row[4]) : null;
            Date mailDate = String.isNotBlank(mailDateStr) ? util.string_to_Date(mailDateStr) : null;

            // Header validation
            if (rowNumber == 1) {
                if (bundleNumber != 'Bundle Number') {
                    util.raiseError('First row first column must be "Bundle Number"', null);
                }
                if (productCode != 'Product Code') {
                    util.raiseError('First row second column must be "Product Code"', null);
                }
                if (version != 'Version') {
                    util.raiseError('First row third column must be "Version"', null);
                }
                if (franchiseNTA != 'FranchiseNTA') {
                    util.raiseError('First row fourth column must be "FranchiseNTA"', null);
                }
                if (mailDateStr != 'Mail Date') {
                    util.raiseError('First row fifth column must be "Mail Date"', null);
                }
                continue;
            }

            // Skip blank rows
                if (String.isBlank(bundleNumber) &&
                String.isBlank(productCode) &&
                String.isBlank(version) &&
                String.isBlank(franchiseNTA) &&
                String.isBlank(mailDateStr)) {
                continue;
                }
           if (String.isBlank(bundleNumber)) {
                util.raiseError('Line ' + rowNumber + ': Bundle Number is required.', null);
            }
            if (String.isBlank(productCode)) {
                util.raiseError('Line ' + rowNumber + ': Product Code is required.', null);
            }
            if (String.isBlank(version)) {
                util.raiseError('Line ' + rowNumber + ': Version is required.', null);
            }
            
            if (version != null && version.length() > 30) {
                util.raiseError(
                    'Line ' + rowNumber + ': Version cannot exceed 30 characters.',
                    null
                );
            }
            if (String.isBlank(franchiseNTA)) {
              util.raiseError('Line ' + rowNumber + ': FranchiseNTA is required.', null);
            }

            if (String.isBlank(mailDateStr)) {
               util.raiseError('Line ' + rowNumber + ': Mail Date is required.', null);
            }

            if (mailDate == null) {
               util.raiseError('Line ' + rowNumber + ': Invalid Mail Date format "' + mailDateStr + '".', null);
            }

            if (!Pattern.matches('^[0-9]+$', bundleNumber)) {
                util.raiseError('Line ' + rowNumber + ': Bundle Number must be numeric.', null);
            }

            // Validate that each bundle has the same Product Code
            if (!bundleToProductCode.containsKey(bundleNumber)) {
                bundleToProductCode.put(bundleNumber, productCode);
            } else if (bundleToProductCode.get(bundleNumber) != productCode) {
                util.raiseError(
                    'Line ' + rowNumber + ': Bundle Number ' + bundleNumber +
                    ' is already used for Product Code ' + bundleToProductCode.get(bundleNumber) +
                    '. Same Bundle Number cannot be used for different Product Codes.',
                    null
                );
            }

            prodCodes.add(productCode);
           // uploadedJobOrIssueValues.add(jobNTAOrIssue);
            franchiseNTASet.add(franchiseNTA);
            mailDateSet.add(mailDate);
        }

        // Validate Product Codes
        Map<String, Product2> prodMap = new Map<String, Product2>();
        for (Product2 p : [
            SELECT Id,
                   ProductCode,
                   Family,
                   ZVP_Product_Group2__c,
                   ZVP_is_Desoto_Scenario_Req__c,
                   ZVP_Brands_Allowed__c,
                   ZVP_Deadline_Type__c,ZVP_Line_Needs_Sales_Line_Header__c
            FROM Product2
            WHERE ProductCode IN :prodCodes
            AND IsActive = true
        ]) {
            prodMap.put(p.ProductCode, p);
        }

        for (String code : prodCodes) {
            if (!prodMap.containsKey(code)) {
                util.raiseError('Invalid Product Code: ' + code, null);
            }
        }

       
            Map<String, ZVP_JobNTA__c> jobNTAByFranchiseAndMailDate = new Map<String, ZVP_JobNTA__c>();

            for (ZVP_JobNTA__c jn : [
            SELECT Id,
            Name,
            ZVP_Franchise_NTA__c,
            ZVP_is_Sub_NTA__c,
            ZVP_Job__r.Name,
            ZVP_Job__r.ZVP_MailDate__c,
            ZVP_Job__r.ZVP_Brand__c,
            ZVP_Job__r.ZVP_is_Clipper_Magazine__c,
            ZVP_Job__r.ZVP_PlusOne_LOF__c,
            ZVP_Job__r.ZVP_Sig_LOFDT__c,
            ZVP_Job__r.ZVP_Sig_ATPDT__c,
            ZVP_Job__r.ZVP_Nsig_ATPDT__c,
            ZVP_Job__r.ZVP_PlusOne_ATP__c
            FROM ZVP_JobNTA__c
            WHERE ZVP_Franchise_NTA__c IN :franchiseNTASet
            AND ZVP_Job__r.ZVP_MailDate__c IN :mailDateSet
            AND ZVP_Delete_Flag__c = false
            ]) {
            String keyVal = jn.ZVP_Franchise_NTA__c + '###' + String.valueOf(jn.ZVP_Job__r.ZVP_MailDate__c);

            if (!jobNTAByFranchiseAndMailDate.containsKey(keyVal)) {
                 jobNTAByFranchiseAndMailDate.put(keyVal, jn);
            } else {
            util.raiseError(
              'Multiple JobNTA records found for FranchiseNTA ' + jn.ZVP_Franchise_NTA__c +
              ' and Mail Date ' + String.valueOf(jn.ZVP_Job__r.ZVP_MailDate__c) + '.',
              null
            );
            }
            }



        // Second validations + build carts
        rowNumber = 0;

        for (List<String> row : parsedData) {
            rowNumber++;

            if (row == null || row.isEmpty()) {
                continue;
            }

            String bundleNumber  = row.size() > 0 ? Util.cleanupString(row[0]) : null;
            String productCode   = row.size() > 1 ? Util.cleanupString(row[1]) : null;
            String version       = row.size() > 2 ? Util.cleanupString(row[2]) : null;
            String franchiseNTA = row.size() > 3 ? Util.cleanupString(row[3]) : null;
            String mailDateStr  = row.size() > 4 ? Util.cleanupString(row[4]) : null;
            Date mailDate       = String.isNotBlank(mailDateStr) ? util.string_to_Date(mailDateStr) : null;

            if (rowNumber == 1) {
                continue;
            }
            
        if (String.isBlank(bundleNumber) &&
        String.isBlank(productCode) &&
        String.isBlank(version) &&
        String.isBlank(franchiseNTA) &&
        String.isBlank(mailDateStr)) {
           continue;
        }
            Product2 prod = prodMap.get(productCode);
            String jobNTAKey = franchiseNTA + '###' + String.valueOf(mailDate);
            ZVP_JobNTA__c resolvedJobNTA = jobNTAByFranchiseAndMailDate.get(jobNTAKey);

            if (resolvedJobNTA == null) {
                util.raiseError(
                   'Line ' + rowNumber + ': No JobNTA found for FranchiseNTA "' + franchiseNTA +
                   '" and Mail Date "' + mailDateStr + '".',
                    null
                );
            }

            // Validation 1
            if (prod.ZVP_is_Desoto_Scenario_Req__c == true) {
                util.raiseError(
                    'V1 - Line ' + rowNumber + ': Desoto Product Not allowed.',
                    null
                );
            }

            // Validation 2
            if (prod.Family == 'Valpak Print' &&
                resolvedJobNTA.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == true) {
                util.raiseError(
                    'V2 - Line ' + rowNumber + ': Invalid Job for Print Product.',
                    null
                );
            }

            // Validation 3
            if (prod.Family == 'Clipper Print' &&
                resolvedJobNTA.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == false) {
                util.raiseError(
                    'V3 - Line ' + rowNumber + ': Invalid Job for Print Product.',
                    null
                );
            }
                
            // Validation 4 - Valpak product should not require Sales Line Header
            if (resolvedJobNTA.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == false &&
                prod.ZVP_Line_Needs_Sales_Line_Header__c == false) {
                    util.raiseError(
                        'V4 - Line ' + rowNumber + ': Valpak Product is Not Allowed to Distribution.',
                        null
                    );
                }
            
            // Validation 5 - Clipper distribution only allows Clipper Print products
            if (resolvedJobNTA.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == true &&
                (prod.ZVP_Line_Needs_Sales_Line_Header__c == true ||
                 prod.Family != 'Clipper Print')) {
                     util.raiseError(
                         'V5 - Line ' + rowNumber + ': Clipper Product is Not Allowed to Distribution.',
                         null
                     );
                 }

            // Validation 6
            if (resolvedJobNTA.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == true &&
                (prod.ZVP_Product_Group2__c == 'Clipp OffPage' ||
                 prod.ZVP_Product_Group2__c == 'Clipp LDP') &&
                resolvedJobNTA.ZVP_is_Sub_NTA__c == false) {
                util.raiseError(
                    'V6 - Line ' + rowNumber + ': Clipp Off-Page should book Sub NTA.',
                    null
                );
            }

            // Validation 7
            if (resolvedJobNTA.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == true &&
                prod.ZVP_Product_Group2__c == 'Clipp OnPage' &&
                resolvedJobNTA.ZVP_is_Sub_NTA__c == true) {
                util.raiseError(
                    'V7 - Line ' + rowNumber + ': Clipp On-Page should NOT allowed to book Sub NTA.',
                    null
                );
            }
            
            // Validation 8
            if (resolvedJobNTA.ZVP_Job__r.ZVP_is_Clipper_Magazine__c == true) {
                String jobBrand = Util.cleanupString(String.valueOf(resolvedJobNTA.ZVP_Job__r.ZVP_Brand__c));
                String allowedBrandsRaw = Util.cleanupString(String.valueOf(prod.ZVP_Brands_Allowed__c));
                
                if (String.isNotBlank(jobBrand)) {
                    Boolean isMatch = false;
                    
                    if (String.isNotBlank(allowedBrandsRaw)) {
                        // avoid partial match issues
                        String normalizedAllowed = ',' + allowedBrandsRaw.replace(' ', '') + ',';
                        String target = ',' + jobBrand.replace(' ', '') + ',';
                        
                        isMatch = normalizedAllowed.contains(target);
                    }
                    
                    if (!isMatch) {
                        util.raiseError(
                            'V8 - Line ' + rowNumber +
                            ': Product is Not allowed to book into Job, Brands Not Matched. ' +
                            '(Job Brand: ' + jobBrand + ', Allowed: ' + allowedBrandsRaw + ')',
                            null
                        );
                    }
                }
            }
            // Validation 9 - Deadline validation
            Datetime deadlineTime;
            
        
            if (resolvedJobNTA.ZVP_Job__r.ZVP_Brand__c == 'Save [16]') {
                deadlineTime = resolvedJobNTA.ZVP_Job__r.ZVP_PlusOne_LOF__c;
            }
            else if (prod.ZVP_Deadline_Type__c == 'OffPage') {
                deadlineTime = resolvedJobNTA.ZVP_Job__r.ZVP_PlusOne_LOF__c;
            }
            else if (prod.ZVP_Deadline_Type__c == 'OnPage') {
                deadlineTime = resolvedJobNTA.ZVP_Job__r.ZVP_Sig_LOFDT__c;
            }
            else if (prod.ZVP_Deadline_Type__c == 'Signature') {
                deadlineTime = resolvedJobNTA.ZVP_Job__r.ZVP_Sig_ATPDT__c;
            }
            else if (prod.ZVP_Deadline_Type__c == 'Non-Signature') {
                deadlineTime = resolvedJobNTA.ZVP_Job__r.ZVP_Nsig_ATPDT__c;
            }
            else if (prod.ZVP_Deadline_Type__c == 'PlusOne') {
                deadlineTime = resolvedJobNTA.ZVP_Job__r.ZVP_PlusOne_ATP__c;
            }
            else {
                deadlineTime = resolvedJobNTA.ZVP_Job__r.ZVP_Sig_ATPDT__c;
            }
                
                if(UserInfo.getName() != 'SFINT') 
            {


            if (deadlineTime != null && deadlineTime <= System.now()) {
                util.raiseError(
                    'V9 - Line ' + rowNumber + ': Deadline passed for Product Code ' + productCode +
                    ' for FranchiseNTA "' + franchiseNTA + '" and Mail Date "' + mailDateStr + '".',
                    null
                );
            }
          }

            String groupKey = bundleNumber + '###' + productCode;

            if (!groupedMap.containsKey(groupKey)) {
                PricingAppController.productCart pc = new PricingAppController.productCart();
                pc.index = Integer.valueOf(bundleNumber);
                pc.productCode = productCode;
                pc.quantity = 1;
                pc.distribution = new List<PricingAppController.distverJobNTA>();
                groupedMap.put(groupKey, pc);
            }

            PricingAppController.productCart existing = groupedMap.get(groupKey);

            PricingAppController.distverJobNTA dist = new PricingAppController.distverJobNTA();
            dist.Version = version;
            dist.jobNTAName = resolvedJobNTA.Name;

            existing.distribution.add(dist);
        }

        List<PricingAppController.productCart> cartItems = new List<PricingAppController.productCart>();
        cartItems.addAll(groupedMap.values());

        if (cartItems.isEmpty()) {
            util.raiseError('No valid cart items created.', null);
        }

        System.debug('Final Cart JSON: ' + JSON.serializePretty(cartItems));

        Database.executeBatch(
            new bkjob_PricingAppQuote(JSON.serialize(cartItems), recordId, 'CreateBundles'),
            1
        );
        return 'Your draft quote is being built. Please give it a moment to complete, then review and submit for approval.';

    } catch (Exception e) {
        throw new AuraHandledException('Error: ' + e.getMessage());
    }
}
}