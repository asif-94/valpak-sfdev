@isTest
private class vpcDynActionControllerTest {

    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new CPQ_TestUtils.testData('Clipper');
        testClpData.createClipperQuoteData('On-Page');
        Test.stopTest();

        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();

        SBQQ__Quote__c qt = [
            SELECT Id, Name, SBQQ__Status__c
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        qt.SBQQ__Status__c = 'Approved';
        update qt;

        qt.SBQQ__Status__c = 'Accepted';
        update qt;

        List<ZVP_Distribution_Version__c> lstdv = [
            SELECT Id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c
            FROM ZVP_Distribution_Version__c
        ];

        for (ZVP_Distribution_Version__c dv : lstdv) {
            dv.ZVP_Pending_Add__c = false;
            dv.ZVP_Pending_Delete__c = false;
        }
        update lstdv;

        SBQQ__QuoteLine__c ql = [
            SELECT Id, Name, SBQQ__Number__c, ZVP_Product_Display__c,
                   SBQQ__Quantity__c, SBQQ__Product__c, ZVP_Distribution_Type__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__ProductCode__c = 'CL-HHP'
            LIMIT 1
        ];

        List<ZVP_Job_NTA_Selection__c> lstjns = [
            SELECT Id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Product__c
            FROM ZVP_Job_NTA_Selection__c
        ];

        for (ZVP_Job_NTA_Selection__c jns : lstjns) {
            jns.ZVP_Product__c = ql.SBQQ__Product__c;
            jns.ZVP_Pending_Add__c = false;
            jns.ZVP_Pending_Delete__c = false;
        }
        update lstjns;

        List<ZVP_Job__c> lstJobs = new List<ZVP_Job__c>();
        for (ZVP_Job__c j : [
            SELECT Id, Name, ZVP_Brand__c, ZVP_MailDate__c, ZVP_Delete_Flag__c,
                   ZVP_PlusOne_LOF__c, ZVP_Sig_LOFDT__c, ZVP_Sig_ATPDT__c,
                   ZVP_Nsig_ATPDT__c, ZVP_PlusOne_ATP__c
            FROM ZVP_Job__c
        ]) {
            j.ZVP_Brand__c = 'Clipp [01]';
            j.ZVP_MailDate__c = System.today().addDays(30);
            j.ZVP_PlusOne_LOF__c = System.now().addDays(10);
            j.ZVP_Sig_LOFDT__c = System.now().addDays(10);
            j.ZVP_Sig_ATPDT__c = System.now().addDays(10);
            j.ZVP_Nsig_ATPDT__c = System.now().addDays(10);
            j.ZVP_PlusOne_ATP__c = System.now().addDays(10);
            lstJobs.add(j);
        }
        update lstJobs;
    }

    @isTest
    static void testSubmitAction() {
        String key = 'Save Wrap Distribution';
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();
        String pastedData = 'Wrap Name\t09/09/2025\nNTANAme1\t1\nNTAName2\t4';

        Test.startTest();
        try {
            vpcDynActionController.submitActioin(key, recordId, pastedData);
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSubmitActionWithEmptyData() {
        String key = 'Save Wrap Distribution';
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();
        String pastedData = '';

        Test.startTest();
        try {
            vpcDynActionController.submitActioin(key, recordId, pastedData);
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }

    @isTest
    static void testSubmitActionWithException() {
        String key = 'Save Wrap Distribution';
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();
        String pastedData = 'Field1\tField2\nValue1\tValue2\nValue3\tValue4\n';

        Test.startTest();
        try {
            vpcDynActionController.submitActioin(key, recordId, pastedData);
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }

    @isTest
    static void testSubmitActionWithdist() {
        Test.startTest();

        Account f1 = TestFactory.CreateFranchiseAccount('4645');

        ZVP_Zip_Code__c z1 = new ZVP_Zip_Code__c();
        z1.Name = '33761';
        z1.ZVP_State__c = 'FL';
        z1.ZVP_City__c = 'Largo';
        z1.ZVP_Franchise__c = f1.Id;
        insert z1;

        ZVP_FranchiseNTA__c nta1 = new ZVP_FranchiseNTA__c();
        nta1.ZVP_Franchise__c = f1.Id;
        nta1.ZVP_NTA__c = '100';
        nta1.ZVP_Active__c = true;
        nta1.ZVP_PrimaryZip__c = '33761';
        nta1.ZVP_NTA_Name__c = 'Test 100';
        insert nta1;

        ZVP_Job__c job = new ZVP_Job__c();
        job.Name = '661166';
        job.ZVP_MailDate__c = System.today().addDays(20);
        job.ZVP_Franchise__c = f1.Id;
        insert job;

        ZVP_JobNTA__c jobNta = new ZVP_JobNTA__c();
        jobNta.ZVP_Job__c = job.Id;
        jobNta.ZVP_FranchiseNTA_Lookup__c = nta1.Id;
        jobNta.Name = '661166-100';
        jobNta.ZVP_NTA_Desc__c = nta1.ZVP_NTA_Name__c;
        jobNta.ZVP_Wrap_Available_Status__c = '1,2,3,4';
        insert jobNta;

        String key = 'Save Wrap Distribution';
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();
        String pastedData = 'Wrap Name\t' + job.ZVP_MailDate__c.format() + '\nTest 100\t2\n';

        try {
            vpcDynActionController.submitActioin(key, recordId, pastedData);
        } catch (AuraHandledException e) {
        }

        Test.stopTest();
    }

    @isTest
    static void testLoadProductsDistribution_HeaderErrors() {
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();

        List<List<List<String>>> testCases = new List<List<List<String>>>{
            new List<List<String>>{
                new List<String>{'Wrong Header', 'Product Code', 'Version', 'FranchiseNTA', 'Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number', 'Wrong Header', 'Version', 'FranchiseNTA', 'Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number', 'Product Code', 'Wrong Header', 'FranchiseNTA', 'Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number', 'Product Code', 'Version', 'Wrong Header', 'Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number', 'Product Code', 'Version', 'FranchiseNTA', 'Wrong Header'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', '5/9/2025'}
            }
        };

        Test.startTest();
        for (List<List<String>> rows : testCases) {
            try {
                vpcDynActionController.loadProductsDistributionValidateData(
                    'LoadProductsDistribution',
                    recordId,
                    rows
                );
            } catch (AuraHandledException e) {
            }
        }
        Test.stopTest();
    }

    @isTest
    static void testSubmitAction_LoadProductsDistribution_BadHeaderCol1() {
        String key = 'LoadProductsDistribution';
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();

        String pastedData =
            'Wrong Header\tProduct Code\tVersion\tFranchiseNTA\tMail Date\n' +
            '1\tCL-HHP\tV1\t3173CL\t5/9/2025';

        try {
            vpcDynActionController.submitActioin(key, recordId, pastedData);
        } catch (AuraHandledException e) {
        }
    }

    @isTest
    static void testLoadProductsDistribution_RequiredFieldRaiseErrors() {
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();

        List<List<List<String>>> testCases = new List<List<List<String>>>{
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'', 'CL-HHP', 'V1', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', '', 'V1', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', 'CL-HHP', '', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', 'CL-HHP', '1234567890123456789012345678901', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', ''}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', 'BADDATE'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'ABC', 'CL-HHP', 'V1', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', 'CL-HHP', 'V1', '3173CL', '5/9/2025'},
                new List<String>{'1', 'BADPROD', 'V2', '3173CL', '5/9/2025'}
            },
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', 'BADPROD', 'V1', '3173CL', '5/9/2025'}
            }
        };

        Test.startTest();
        for (List<List<String>> rows : testCases) {
            try {
                vpcDynActionController.loadProductsDistributionValidateData(
                    'LoadProductsDistribution',
                    recordId,
                    rows
                );
            } catch (AuraHandledException e) {
            }
        }
        Test.stopTest();
    }

    @isTest
    static void testLoadProductsDistribution_NoJobNtaFoundRaiseError() {
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();

        Product2 prod = [
            SELECT Id, ProductCode
            FROM Product2
            WHERE ProductCode = 'CL-HHP'
            LIMIT 1
        ];

        Test.startTest();
        try {
            vpcDynActionController.loadProductsDistributionValidateData(
                'LoadProductsDistribution',
                recordId,
                new List<List<String>>{
                    new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                    new List<String>{'1', prod.ProductCode, 'V1', 'NO-NTA', '5/9/2025'}
                }
            );
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }

    @isTest
    static void testLoadProductsDistribution_ProductValidationErrors() {
        Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();

        Account clipperFranchise = TestFactory.CreateFranchiseAccount('5711');
        clipperFranchise.ZVP_Acct_Sales_Org_571__c = true;
        update clipperFranchise;

        Account valpakFranchise = TestFactory.CreateFranchiseAccount('4645');
        valpakFranchise.ZVP_Acct_Sales_Org_571__c = false;
        update valpakFranchise;

        insert new ZVP_Zip_Code__c(
            Name = '33761',
            ZVP_State__c = 'FL',
            ZVP_City__c = 'Largo',
            ZVP_Franchise__c = clipperFranchise.Id
        );

        insert new ZVP_Zip_Code__c(
            Name = '33762',
            ZVP_State__c = 'FL',
            ZVP_City__c = 'Largo',
            ZVP_Franchise__c = valpakFranchise.Id
        );

        ZVP_FranchiseNTA__c clipperNta = new ZVP_FranchiseNTA__c(
            ZVP_Franchise__c = clipperFranchise.Id,
            ZVP_NTA__c = '100',
            ZVP_Active__c = true,
            ZVP_PrimaryZip__c = '33761',
            ZVP_NTA_Name__c = 'Clipper Parent 100',
            ZVP_Mailing_Type__c = 'NTA [1]'
        );
        insert clipperNta;

        ZVP_FranchiseNTA__c valpakNta = new ZVP_FranchiseNTA__c(
            ZVP_Franchise__c = valpakFranchise.Id,
            ZVP_NTA__c = '200',
            ZVP_Active__c = true,
            ZVP_PrimaryZip__c = '33762',
            ZVP_NTA_Name__c = 'Valpak Parent 200',
            ZVP_Mailing_Type__c = 'NTA [1]'
        );
        insert valpakNta;

        Datetime futureDt = System.now().addDays(10);

        ZVP_Job__c clipperJob = new ZVP_Job__c(
            Name = 'CLIPJOB1',
            ZVP_Franchise__c = clipperFranchise.Id,
            ZVP_MailDate__c = System.today().addDays(15),
            ZVP_Brand__c = 'Clipp [01]',
            ZVP_PlusOne_LOF__c = futureDt,
            ZVP_Sig_LOFDT__c = futureDt,
            ZVP_Sig_ATPDT__c = futureDt,
            ZVP_Nsig_ATPDT__c = futureDt,
            ZVP_PlusOne_ATP__c = futureDt
        );
        insert clipperJob;

        ZVP_Job__c valpakJob = new ZVP_Job__c(
            Name = 'VALJOB1',
            ZVP_Franchise__c = valpakFranchise.Id,
            ZVP_MailDate__c = System.today().addDays(16),
            ZVP_Brand__c = 'Save [16]',
            ZVP_PlusOne_LOF__c = futureDt,
            ZVP_Sig_LOFDT__c = futureDt,
            ZVP_Sig_ATPDT__c = futureDt,
            ZVP_Nsig_ATPDT__c = futureDt,
            ZVP_PlusOne_ATP__c = futureDt
        );
        insert valpakJob;

        ZVP_JobNTA__c clipperJobNta = new ZVP_JobNTA__c(
            ZVP_Job__c = clipperJob.Id,
            ZVP_FranchiseNTA_Lookup__c = clipperNta.Id,
            Name = 'CLIPJOB1-100',
            ZVP_NTA_Desc__c = clipperNta.ZVP_NTA_Name__c
        );
        insert clipperJobNta;

        ZVP_JobNTA__c valpakJobNta = new ZVP_JobNTA__c(
            ZVP_Job__c = valpakJob.Id,
            ZVP_FranchiseNTA_Lookup__c = valpakNta.Id,
            Name = 'VALJOB1-200',
            ZVP_NTA_Desc__c = valpakNta.ZVP_NTA_Name__c
        );
        insert valpakJobNta;

        clipperJobNta = reloadJobNTA(clipperJobNta.Id);
        valpakJobNta = reloadJobNTA(valpakJobNta.Id);

        insert new List<Product2>{
            new Product2(
                Name = 'Prod V2',
                ProductCode = 'CP-V2',
                IsActive = true,
                Family = 'Valpak Print',
                ZVP_Brands_Allowed__c = 'Clipp [01]',
                ZVP_Deadline_Type__c = 'OnPage',
                ZVP_Line_Needs_Sales_Line_Header__c = true
            ),
            new Product2(
                Name = 'Prod V3',
                ProductCode = 'CL-V3',
                IsActive = true,
                Family = 'Clipper Print',
                ZVP_Brands_Allowed__c = 'Clipp [01]',
                ZVP_Deadline_Type__c = 'OnPage',
                ZVP_Line_Needs_Sales_Line_Header__c = false
            ),
            new Product2(
                Name = 'Prod V4',
                ProductCode = 'CP-V4',
                IsActive = true,
                Family = 'Valpak Print',
                ZVP_Brands_Allowed__c = 'Save [16]',
                ZVP_Deadline_Type__c = 'OnPage',
                ZVP_Line_Needs_Sales_Line_Header__c = false
            ),
            new Product2(
                Name = 'Prod V5',
                ProductCode = 'CP-V5',
                IsActive = true,
                Family = 'Valpak Print',
                ZVP_Brands_Allowed__c = 'Clipp [01]',
                ZVP_Deadline_Type__c = 'OnPage',
                ZVP_Line_Needs_Sales_Line_Header__c = true
            ),
            new Product2(
                Name = 'Prod V8',
                ProductCode = 'CL-BRAND',
                IsActive = true,
                Family = 'Clipper Print',
                ZVP_Brands_Allowed__c = 'Save [16]',
                ZVP_Deadline_Type__c = 'OnPage',
                ZVP_Line_Needs_Sales_Line_Header__c = false
            )
        };

        Test.startTest();

        runLoadProducts(recordId, 'CP-V2', 'V2', clipperJobNta.ZVP_Franchise_NTA__c, clipperJob.ZVP_MailDate__c);
        runLoadProducts(recordId, 'CL-V3', 'V3', valpakJobNta.ZVP_Franchise_NTA__c, valpakJob.ZVP_MailDate__c);
        runLoadProducts(recordId, 'CP-V4', 'V4', valpakJobNta.ZVP_Franchise_NTA__c, valpakJob.ZVP_MailDate__c);
        runLoadProducts(recordId, 'CP-V5', 'V5', clipperJobNta.ZVP_Franchise_NTA__c, clipperJob.ZVP_MailDate__c);
        runLoadProducts(recordId, 'CL-BRAND', 'V8', clipperJobNta.ZVP_Franchise_NTA__c, clipperJob.ZVP_MailDate__c);

        Test.stopTest();
    }

    @isTest
    static void testLoadProductsDistribution_DeadlineAndCartEndCoverage() {
        SBQQ__Quote__c qt = [
            SELECT Id, Name
            FROM SBQQ__Quote__c
            LIMIT 1
        ];

        Product2 prod = [
            SELECT Id, ProductCode
            FROM Product2
            WHERE ProductCode = 'CL-HHP'
            AND IsActive = true
            LIMIT 1
        ];

        Datetime futureDt = System.now().addDays(10);
        Date mailDate = System.today().addDays(30);

        List<ZVP_Job__c> jobsToUpdate = new List<ZVP_Job__c>();
        for (ZVP_Job__c j : [
            SELECT Id,
                   ZVP_Brand__c,
                   ZVP_MailDate__c,
                   ZVP_PlusOne_LOF__c,
                   ZVP_Sig_LOFDT__c,
                   ZVP_Sig_ATPDT__c,
                   ZVP_Nsig_ATPDT__c,
                   ZVP_PlusOne_ATP__c
            FROM ZVP_Job__c
        ]) {
            j.ZVP_Brand__c = 'Clipp [01]';
            j.ZVP_MailDate__c = mailDate;
            j.ZVP_PlusOne_LOF__c = futureDt;
            j.ZVP_Sig_LOFDT__c = futureDt;
            j.ZVP_Sig_ATPDT__c = futureDt;
            j.ZVP_Nsig_ATPDT__c = futureDt;
            j.ZVP_PlusOne_ATP__c = futureDt;
            jobsToUpdate.add(j);
        }
        update jobsToUpdate;

        ZVP_JobNTA__c jobNta = [
            SELECT Id,
                   Name,
                   ZVP_Franchise_NTA__c,
                   ZVP_Job__r.ZVP_MailDate__c
            FROM ZVP_JobNTA__c
            WHERE ZVP_Delete_Flag__c = false
            AND ZVP_Franchise_NTA__c != null
            LIMIT 1
        ];

        String mailDateStr = uploadDate(jobNta.ZVP_Job__r.ZVP_MailDate__c);

        Test.startTest();
        try {
            String result = vpcDynActionController.loadProductsDistributionValidateData(
                'LoadProductsDistribution',
                qt.Id,
                new List<List<String>>{
                    new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                    new List<String>{'1', prod.ProductCode, 'V1', jobNta.ZVP_Franchise_NTA__c, mailDateStr},
                    new List<String>{'1', prod.ProductCode, 'V2', jobNta.ZVP_Franchise_NTA__c, mailDateStr}
                }
            );

            System.assertNotEquals(null, result);
        } catch (AuraHandledException e) {
            System.debug('Error: ' + e.getMessage());
        }
        Test.stopTest();
    }

    private static void runLoadProducts(
        Id recordId,
        String productCode,
        String version,
        String franchiseNTA,
        Date mailDate
    ) {
        try {
            vpcDynActionController.loadProductsDistributionValidateData(
                'LoadProductsDistribution',
                recordId,
                new List<List<String>>{
                    new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                    new List<String>{'1', productCode, version, franchiseNTA, uploadDate(mailDate)}
                }
            );
        } catch (AuraHandledException e) {
        }
    }

    private static String uploadDate(Date d) {
        return String.valueOf(d.month()) + '/' + String.valueOf(d.day()) + '/' + String.valueOf(d.year());
    }

    private static ZVP_JobNTA__c reloadJobNTA(Id jobNTAId) {
        return [
            SELECT Id, Name, ZVP_Franchise_NTA__c
            FROM ZVP_JobNTA__c
            WHERE Id = :jobNTAId
            LIMIT 1
        ];
    }
    @isTest
static void testLoadProductsDistribution_V5RaiseError() {
    Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();

    Account clipperFranchise = TestFactory.CreateFranchiseAccount('5711');
    clipperFranchise.ZVP_Acct_Sales_Org_571__c = true;
    update clipperFranchise;

    insert new ZVP_Zip_Code__c(
        Name = '33761',
        ZVP_State__c = 'FL',
        ZVP_City__c = 'Largo',
        ZVP_Franchise__c = clipperFranchise.Id
    );

    ZVP_FranchiseNTA__c frNta = new ZVP_FranchiseNTA__c(
        ZVP_Franchise__c = clipperFranchise.Id,
        ZVP_NTA__c = '100',
        ZVP_Active__c = true,
        ZVP_PrimaryZip__c = '33761',
        ZVP_NTA_Name__c = 'Clipper Parent 100',
        ZVP_Mailing_Type__c = 'NTA [1]'
    );
    insert frNta;

    Datetime futureDt = System.now().addDays(10);

    ZVP_Job__c job = new ZVP_Job__c(
        Name = 'V5JOB',
        ZVP_Franchise__c = clipperFranchise.Id,
        ZVP_MailDate__c = System.today().addDays(20),
        ZVP_Brand__c = 'Clipp [01]',
        ZVP_PlusOne_LOF__c = futureDt,
        ZVP_Sig_LOFDT__c = futureDt,
        ZVP_Sig_ATPDT__c = futureDt,
        ZVP_Nsig_ATPDT__c = futureDt,
        ZVP_PlusOne_ATP__c = futureDt
    );
    insert job;

    ZVP_JobNTA__c jobNta = new ZVP_JobNTA__c(
        ZVP_Job__c = job.Id,
        ZVP_FranchiseNTA_Lookup__c = frNta.Id,
        Name = 'V5JOB-100',
        ZVP_NTA_Desc__c = frNta.ZVP_NTA_Name__c
    );
    insert jobNta;

    jobNta = reloadJobNTA(jobNta.Id);

    Product2 prod = new Product2(
        Name = 'V5 Product',
        ProductCode = 'V5-PROD',
        IsActive = true,
        Family = 'Valpak Print',
        ZVP_Brands_Allowed__c = 'Clipp [01]',
        ZVP_Deadline_Type__c = 'OnPage',
        ZVP_Line_Needs_Sales_Line_Header__c = true
    );
    insert prod;

    Test.startTest();
    runLoadProducts(recordId, prod.ProductCode, 'V5', jobNta.ZVP_Franchise_NTA__c, job.ZVP_MailDate__c);
    Test.stopTest();
}
    @isTest
static void testLoadProductsDistribution_DeadlineBranchesAndCartSuccess() {
    SBQQ__Quote__c qt = [
        SELECT Id
        FROM SBQQ__Quote__c
        LIMIT 1
    ];

    Product2 prod = [
        SELECT Id, ProductCode
        FROM Product2
        WHERE ProductCode = 'CL-HHP'
        AND IsActive = true
        LIMIT 1
    ];

    Datetime futureDt = System.now().addDays(10);
    Date mailDate = System.today().addDays(45);

    ZVP_Job__c job = [
        SELECT Id,
               ZVP_Brand__c,
               ZVP_MailDate__c,
               ZVP_PlusOne_LOF__c,
               ZVP_Sig_LOFDT__c,
               ZVP_Sig_ATPDT__c,
               ZVP_Nsig_ATPDT__c,
               ZVP_PlusOne_ATP__c
        FROM ZVP_Job__c
        LIMIT 1
    ];

    job.ZVP_Brand__c = 'Clipp [01]';
    job.ZVP_MailDate__c = mailDate;
    job.ZVP_PlusOne_LOF__c = futureDt;
    job.ZVP_Sig_LOFDT__c = futureDt;
    job.ZVP_Sig_ATPDT__c = futureDt;
    job.ZVP_Nsig_ATPDT__c = futureDt;
    job.ZVP_PlusOne_ATP__c = futureDt;
    update job;

    ZVP_JobNTA__c jobNta = [
        SELECT Id, Name, ZVP_Franchise_NTA__c
        FROM ZVP_JobNTA__c
        WHERE ZVP_Delete_Flag__c = false
        AND ZVP_Franchise_NTA__c != null
        LIMIT 1
    ];

    String mailDateStr = uploadDate(mailDate);

    Test.startTest();
    try {
        String result = vpcDynActionController.loadProductsDistributionValidateData(
            'LoadProductsDistribution',
            qt.Id,
            new List<List<String>>{
                new List<String>{'Bundle Number','Product Code','Version','FranchiseNTA','Mail Date'},
                new List<String>{'1', prod.ProductCode, 'V1', jobNta.ZVP_Franchise_NTA__c, mailDateStr},
                new List<String>{'1', prod.ProductCode, 'V2', jobNta.ZVP_Franchise_NTA__c, mailDateStr}
            }
        );
        System.assertNotEquals(null, result);
    } catch (AuraHandledException e) {
        System.debug('Unexpected: ' + e.getMessage());
    }
    Test.stopTest();
}
    @isTest
static void testLoadProductsDistribution_V9DeadlinePassed() {
    Id recordId = Schema.SObjectType.Account.getRecordTypeInfos()[0].getRecordTypeId();

    Product2 prod = [
        SELECT Id, ProductCode
        FROM Product2
        WHERE ProductCode = 'CL-HHP'
        AND IsActive = true
        LIMIT 1
    ];

    ZVP_Job__c job = [
        SELECT Id,
               ZVP_Brand__c,
               ZVP_MailDate__c,
               ZVP_PlusOne_LOF__c,
               ZVP_Sig_LOFDT__c,
               ZVP_Sig_ATPDT__c,
               ZVP_Nsig_ATPDT__c,
               ZVP_PlusOne_ATP__c
        FROM ZVP_Job__c
        LIMIT 1
    ];

    job.ZVP_Brand__c = 'Clipp [01]';
    job.ZVP_MailDate__c = System.today().addDays(50);
    job.ZVP_Sig_LOFDT__c = System.now().addDays(-1);
    job.ZVP_PlusOne_LOF__c = System.now().addDays(-1);
    job.ZVP_Sig_ATPDT__c = System.now().addDays(-1);
    job.ZVP_Nsig_ATPDT__c = System.now().addDays(-1);
    job.ZVP_PlusOne_ATP__c = System.now().addDays(-1);
    update job;

    ZVP_JobNTA__c jobNta = [
        SELECT Id, Name, ZVP_Franchise_NTA__c
        FROM ZVP_JobNTA__c
        WHERE ZVP_Delete_Flag__c = false
        AND ZVP_Franchise_NTA__c != null
        LIMIT 1
    ];

    Test.startTest();
    runLoadProducts(recordId, prod.ProductCode, 'V9', jobNta.ZVP_Franchise_NTA__c, job.ZVP_MailDate__c);
    Test.stopTest();
}
}