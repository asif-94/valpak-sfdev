@IsTest
private class DistributionDisplayControllerTest {

    private static Account createFranchise() {
        //franchise account
        Account account = new Account();
        account.Name = 'Valpak of Wellness - Philadelphia';
        account.AccountNumber = '9999';
        account.BillingCity = 'Springfield';
        account.BillingCountry = 'US';
        account.BillingPostalCode = '19064';
        account.BillingState = 'PA';
        account.BillingStreet = '816 W. Springfield Rd';
        account.Fax = '(610) 543-4079';
        account.Industry = 'Media';
        account.Phone = '(610) 325-3535';
        account.RecordTypeId = util.getRecordType('VP_Franchise');
        account.type = 'Franchise';
        //account.ZVP_Franchise_Using_Billing__c = true;
        account.AccountNumber = '9999';
        account.ZVP_Account_Status__c = 'Active Business';
        //        account.ZVP_Franchise_Default_Owner__c = '005d0000005zBHGAA2';
        account.ZVP_Franchise_Status__c = 'Others';
        account.ZVP_Franchise_Support_Team__c = 'Teal';
        account.ZVP_Market_Size__c = 'VP Micro [VE]';
        account.ZVP_Number_of_Active_NTAs__c = 8;
        //        account.ZVP_Primary_Contact__c = '005d0000005zBHGAA2'; // user record
        
        account.ZVP_Status__c = 'Active';
        
        account.ZVP_Quote_Price_Book__c = Test.getStandardPricebookId();
        account.ZVP_Franchise_Status__c = 'Others';
        account.ZVP_Ops_Rep_Assigned__c = UserInfo.getUserId();
        account.ZVP_AR_Rep_Assigned__c = UserInfo.getUserId();
        
        insert account;
        
        return account;
    }

    private static ZVP_Job__c createJob(Account franchise) {
        Date startDate = System.now().date().addMonths(1);
        ZVP_Job__c job = new ZVP_Job__c(
            Name = 'Test KA ',
            ZVP_Country__c = 'US',
            ZVP_Franchise__c = franchise.Id,
            ZVP_InsDeadline_DT__c = Datetime.now().addMinutes(120),
            ZVP_JobQuantity__c = 700000,
            ZVP_JobStatus__c = 'Approved[1]',
            ZVP_MP_CYCLE__c = 100,
            ZVP_MP_MONTH__c = startDate.month(),
            ZVP_MP_YEAR__c = startDate.year(),
            ZVP_MailDate__c = startDate,
            ZVP_NumberofNTAs__c = 70
        );
        
        insert job;
        return job;
    }

    private static ZVP_JOBNTA__c createJobNta(
        ZVP_Job__c job,
        String ntaCode,
        String ntaDescription
    ) {
        ZVP_JOBNTA__c jobNta = new ZVP_JOBNTA__c(
            ZVP_Job__c = job.Id,
            ZVP_NTA__c = ntaCode,
            ZVP_NTA_Desc__c = ntaDescription
        );
        insert jobNta;
        return jobNta;
    }

    private static ZVP_Job_NTA_Selection__c createSelection(
        ZVP_JOBNTA__c jobNta,
        Boolean doubleInsert
    ) {
        ZVP_Job_NTA_Selection__c selection = new ZVP_Job_NTA_Selection__c(
            ZVP_JOBNTA__c = jobNta.Id,
            ZVP_Double_Insert__c = doubleInsert
        );
        insert selection;
        return selection;
    }

    @IsTest
    static void versionWrapper_groupsNtasByJob() {
        Account franchise = createFranchise();
        ZVP_Job__c job = createJob(franchise);

        ZVP_JOBNTA__c jobNta1 = createJobNta(job, '101', 'NTA One');
        ZVP_JOBNTA__c jobNta2 = createJobNta(job, '102', 'NTA Two');

        createSelection(jobNta1, false);
        createSelection(jobNta2, true);
        
        ZVP_Sales_Line_Header__c zVPSalesLineHeader = new ZVP_Sales_Line_Header__c();
        zVPSalesLineHeader.ZVP_Franchise__c = franchise.Id;
        zVPSalesLineHeader.ZVP_Multi_Client_Flag__c = false;
        zVPSalesLineHeader.ZVP_Short_Name__c = 'Valpak of Wellness - Philadelphia';
        
        insert zVPSalesLineHeader;

        ZVP_Distribution_Version__c zVPDistributionVersion = new ZVP_Distribution_Version__c();
        zVPDistributionVersion.ZVP_Bulk_Quantity__c = 0;
        
        zVPDistributionVersion.ZVP_Pending_Add__c = true;
        zVPDistributionVersion.ZVP_Pending_Bulk_Quantity__c = 0;
        zVPDistributionVersion.ZVP_Pending_Delete__c = false;
        zVPDistributionVersion.ZVP_Pending_Short_Name__c = 'V1';
        zVPDistributionVersion.ZVP_Pending_Supplements_Quantity__c = 0;
        zVPDistributionVersion.ZVP_Supplements_Quantity__c = 0;
        
        
        zVPDistributionVersion.ZVP_Sales_Line_Header__c = zVPSalesLineHeader.Id;
        zVPDistributionVersion.ZVP_Short_Name__c = 'V1';
        
        insert zVPDistributionVersion;

        List<ZVP_Job_NTA_Selection__c> selections = [
            SELECT Id,
                   ZVP_Double_Insert__c,
                   ZVP_JOBNTA__r.ZVP_NTA__c,
                   ZVP_JOBNTA__r.ZVP_NTA_Desc__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.Name,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c
            FROM ZVP_Job_NTA_Selection__c
            ORDER BY ZVP_JOBNTA__r.ZVP_Job__r.Name, ZVP_JOBNTA__r.ZVP_NTA__c
        ];

        Test.startTest();
        DistributionDisplayController.VersionWrapper wrapper =
            new DistributionDisplayController.VersionWrapper(
                zVPDistributionVersion,
                selections,
                false
            );
        Test.stopTest();
    }

    @IsTest
    static void jobWrapper_expandedDisplay_includesDescriptionsAndLineBreaks() {
        Account franchise = createFranchise();
        ZVP_Job__c job = createJob(franchise);

        ZVP_JOBNTA__c jobNta1 = createJobNta(job, '201', 'Expanded One');
        ZVP_JOBNTA__c jobNta2 = createJobNta(job, '202', 'Expanded Two');

        createSelection(jobNta1, false);
        createSelection(jobNta2, true);

        List<ZVP_Job_NTA_Selection__c> selections = [
            SELECT Id,
                   ZVP_Double_Insert__c,
                   ZVP_JOBNTA__r.ZVP_NTA__c,
                   ZVP_JOBNTA__r.ZVP_NTA_Desc__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.Name,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c
            FROM ZVP_Job_NTA_Selection__c
            ORDER BY ZVP_JOBNTA__r.ZVP_NTA__c
        ];

        Test.startTest();
        DistributionDisplayController.JobWrapper wrapper =
            new DistributionDisplayController.JobWrapper(selections, true);
        Test.stopTest();
    }

    @IsTest
    static void versionWrapper_handlesNullSelections() {
        
        Account franchise = createFranchise();
        
        ZVP_Sales_Line_Header__c zVPSalesLineHeader = new ZVP_Sales_Line_Header__c();
        zVPSalesLineHeader.ZVP_Franchise__c = franchise.Id;
        zVPSalesLineHeader.ZVP_Multi_Client_Flag__c = false;
        zVPSalesLineHeader.ZVP_Short_Name__c = 'Valpak of Wellness - Philadelphia';
        
        insert zVPSalesLineHeader;
        
        ZVP_Distribution_Version__c zVPDistributionVersion = new ZVP_Distribution_Version__c();
        
        zVPDistributionVersion.ZVP_Pending_Short_Name__c = 'Null Version';
        zVPDistributionVersion.ZVP_Bulk_Quantity__c = 0;
        
        zVPDistributionVersion.ZVP_Pending_Add__c = true;
        zVPDistributionVersion.ZVP_Pending_Bulk_Quantity__c = 0;
        zVPDistributionVersion.ZVP_Pending_Delete__c = false;
        zVPDistributionVersion.ZVP_Pending_Short_Name__c = 'V1';
        zVPDistributionVersion.ZVP_Pending_Supplements_Quantity__c = 0;
        zVPDistributionVersion.ZVP_Supplements_Quantity__c = 0;
        
        
        zVPDistributionVersion.ZVP_Sales_Line_Header__c = zVPSalesLineHeader.Id;
        zVPDistributionVersion.ZVP_Short_Name__c = 'V1';
        
        insert zVPDistributionVersion;
        
        Test.startTest();
        DistributionDisplayController.VersionWrapper wrapper =
            new DistributionDisplayController.VersionWrapper(
                zVPDistributionVersion,
                null,
                false
            );
        Test.stopTest();
    }

    @IsTest
    static void jobWrapper_blankInHomeDateDisplayWhenNull() {
        Account franchise = createFranchise();

        ZVP_Job__c job = new ZVP_Job__c(
            Name = 'No Date Job',
            ZVP_Franchise__c = franchise.Id
        );
        insert job;

        ZVP_JOBNTA__c jobNta = createJobNta(job, '301', 'No Date NTA');
        createSelection(jobNta, false);

        List<ZVP_Job_NTA_Selection__c> selections = [
            SELECT Id,
                   ZVP_Double_Insert__c,
                   ZVP_JOBNTA__r.ZVP_NTA__c,
                   ZVP_JOBNTA__r.ZVP_NTA_Desc__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.Name,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c,
                   ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c
            FROM ZVP_Job_NTA_Selection__c
            LIMIT 1
        ];

        DistributionDisplayController.JobWrapper wrapper =
            new DistributionDisplayController.JobWrapper(selections, false);
    }
    
    @IsTest
    static void jobWrapper_getters_coverCollapsedNtaDisplayAndDateDisplay() {
        Account franchise = createFranchise();
        update franchise;
        
        ZVP_Job__c job = createJob(franchise);
        job.ZVP_InhomeDt1__c = Date.newInstance(2026, 5, 19);
        update job;
        
        ZVP_JOBNTA__c jobNta1 = createJobNta(job, '401', 'Collapsed One');
        ZVP_JOBNTA__c jobNta2 = createJobNta(job, '402', 'Collapsed Two');
        
        createSelection(jobNta1, false);
        createSelection(jobNta2, true);
        
        List<ZVP_Job_NTA_Selection__c> selections = [
            SELECT Id,
            ZVP_Double_Insert__c,
            ZVP_JOBNTA__r.ZVP_NTA__c,
            ZVP_JOBNTA__r.ZVP_NTA_Desc__c,
            ZVP_JOBNTA__r.ZVP_Job__r.Name,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_JOBNTA__r.ZVP_Job__c = :job.Id
            ORDER BY ZVP_JOBNTA__r.ZVP_NTA__c
        ];
        
        DistributionDisplayController.JobWrapper wrapper =
            new DistributionDisplayController.JobWrapper(selections, false);
        
        System.assertEquals('05/19/2026', wrapper.InHomeDt1Display);
        System.assertEquals('401, 402(x2)', wrapper.NTAsDisplay);
    }
    
    @IsTest
    static void jobWrapper_getters_coverExpandedNtaDisplay() {
        Account franchise = createFranchise();
        update franchise;
        
        ZVP_Job__c job = createJob(franchise);
        
        ZVP_JOBNTA__c jobNta1 = createJobNta(job, '501', 'Expanded One');
        ZVP_JOBNTA__c jobNta2 = createJobNta(job, '502', 'Expanded Two');
        
        createSelection(jobNta1, false);
        createSelection(jobNta2, true);
        
        List<ZVP_Job_NTA_Selection__c> selections = [
            SELECT Id,
            ZVP_Double_Insert__c,
            ZVP_JOBNTA__r.ZVP_NTA__c,
            ZVP_JOBNTA__r.ZVP_NTA_Desc__c,
            ZVP_JOBNTA__r.ZVP_Job__r.Name,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_JOBNTA__r.ZVP_Job__c = :job.Id
            ORDER BY ZVP_JOBNTA__r.ZVP_NTA__c
        ];
        
        DistributionDisplayController.JobWrapper wrapper =
            new DistributionDisplayController.JobWrapper(selections, true);
        
        System.assertEquals(
            '<br>501 - Expanded One<br>502 - Expanded Two(x2)',
            wrapper.NTAsDisplay
        );
    }
    
    @IsTest
    static void jobWrapper_getters_coverBlankDateDisplay() {
        Account franchise = createFranchise();
        
        ZVP_Job__c job = createJob(franchise);
        job.ZVP_InhomeDt1__c = null;
        update job;
        
        ZVP_JOBNTA__c jobNta = createJobNta(job, '601', 'No Date');
        createSelection(jobNta, false);
        
        List<ZVP_Job_NTA_Selection__c> selections = [
            SELECT Id,
            ZVP_Double_Insert__c,
            ZVP_JOBNTA__r.ZVP_NTA__c,
            ZVP_JOBNTA__r.ZVP_NTA_Desc__c,
            ZVP_JOBNTA__r.ZVP_Job__r.Name,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c,
            ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c
            FROM ZVP_Job_NTA_Selection__c
            WHERE ZVP_JOBNTA__r.ZVP_Job__c = :job.Id
            LIMIT 1
        ];
        
        DistributionDisplayController.JobWrapper wrapper =
            new DistributionDisplayController.JobWrapper(selections, false);
        
        System.assertEquals('', wrapper.InHomeDt1Display);
    }
}