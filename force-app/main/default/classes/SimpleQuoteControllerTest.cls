@isTest
private class SimpleQuoteControllerTest {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');
        testClpData.createClipperQuoteData('On-Page');

        Test.stopTest();
        testClpData.createNTAData(2);
        testClpData.createNtaSelectionsForQuote();

        delete [ select id from ZVP_Category_Confidence__c ];   // Delete First and Create New
        ZVP_Category_Confidence__c cc = new ZVP_Category_Confidence__c();
        cc.ZVP_Category__c = 'Auto / Transportation [1]';
        cc.ZVP_Sub_Category__c = 'Auto Repair [12]';
        cc.ZVP_Frequency__c = 1;
        cc.ZVP_Quantity__c = 1;
        cc.ZVP_Valid_From__c = System.today().addDays(-100);
        cc.ZVP_Valid_To__c = System.today().addDays(100);
        insert cc;

        List<ZVP_Job__c> lstJobs = new List<ZVP_Job__c>();
        for ( ZVP_Job__c j: [select id, Name, ZVP_Brand__c, ZVP_MailDate__c, ZVP_Delete_Flag__c from ZVP_Job__c]){
            j.ZVP_Brand__c = 'Clipp [01]';
            j.ZVP_MailDate__c = system.today().addDays(30);
            j.ZVP_Delete_Flag__c = false;
            lstJobs.add(j);
        }
        update lstJobs;
    }
    @IsTest
    static void DefaultsTest() { 
        
        Account account = [SELECT Id, Name,Type, ZVP_Record_Type_Name__c, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber,
                ZVP_Franchise__r.ZVP_Account_Control__c, 
                ZVP_Franchise__r.ZVP_Quote_Price_Book__c, ZVP_Franchise__r.ZVP_Quote_Price_Book__r.Name 
                FROM Account 
                WHERE ZVP_Franchise__c != null and Type != 'Franchise' LIMIT 1];
        Test.startTest();
        SimpleQuoteController.SimpleQuoteDefaults defaults = SimpleQuoteController.getDefaults(account.Id);
        Test.stopTest();
        //System.assertEquals(*.ZVP_Franchise__r.ZVP_Quote_Price_Book__c, defaults.account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c);
     
    }

    @IsTest
    static void getMailingTest() { 
        
        SBQQ__ProductOption__c productOption = [SELECT Id, Name, SBQQ__OptionalSKU__c FROM SBQQ__ProductOption__c  
                WHERE SBQQ__OptionalSKU__r.ProductCode = 'CL-HHP'];
        Product2 prod = [select id, Name , ZVP_Brands_Allowed__c from product2 where Id = :productOption.SBQQ__OptionalSKU__c ];
        prod.ZVP_Brands_Allowed__c = 'Clipp [01]';
        update prod;
             

        for ( ZVP_Job__c j: [SELECT Id, Name,ZVP_MailDate__c,  ZVP_Mail_Date_Formatted__c,ZVP_Brand__c,ZVP_Delete_Flag__c,
        ZVP_Franchise__c, ZVP_Franchise_ID__c,  ZVP_Job_Franchise_Display_Name__c,
        ZVP_MP_YEAR__c, ZVP_MP_MONTH__c, ZVP_MP_CYCLE__c, ZVP_Sig_LOFDT__c, ZVP_PlusOne_LOF__c 
        from ZVP_Job__c   ]){
                system.debug('Test Job:' + j.Name + ' - ' + j.ZVP_Mail_Date_Formatted__c + '-' + j.ZVP_Delete_Flag__c + '-' + j.ZVP_Brand__c );
            }

        Test.startTest();
        SimpleQuoteController.SimpleQuoteMailingJobs mailJobsData = SimpleQuoteController.getMailingJobs('Test Group', productOption.Id);

         
        Test.stopTest();
        //System.assertEquals(*.ZVP_Franchise__r.ZVP_Quote_Price_Book__c, defaults.account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c);

     
    }

    @IsTest
    static void createQuoteBundleTest() { 
        Account account = [SELECT Id, Name,Type, ZVP_Record_Type_Name__c, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber,
                ZVP_Franchise__r.ZVP_Account_Control__c, ZVP_VIC_Category1__c, ZVP_VIC_Category2__c,
                ZVP_Franchise__r.ZVP_Quote_Price_Book__c, ZVP_Franchise__r.ZVP_Quote_Price_Book__r.Name 
                FROM Account 
                WHERE ZVP_Franchise__c != null and Type != 'Franchise' LIMIT 1];

                account.ZVP_VIC_Category1__c = 'Auto / Transportation [1]';
                account.ZVP_VIC_Category2__c = 'Auto Repair [12]';
                update account;

        SBQQ__ProductOption__c productOption = [SELECT Id FROM SBQQ__ProductOption__c  
                WHERE SBQQ__OptionalSKU__r.ProductCode = 'CL-HHP'];
        Test.startTest();
        

        Datetime testdt = SimpleQuoteController.createQuoteBundle(account.Id, account.Id, 'Test', productOption.Id, null, 3, true, 5.0, 10.99, 0, 1);
        Test.stopTest();
        //System.assertEquals(*.ZVP_Franchise__r.ZVP_Quote_Price_Book__c, defaults.account.ZVP_Franchise__r.ZVP_Quote_Price_Book__c);

     
    }

    @IsTest
    static void testAddDist() {
        
        Account account = [SELECT Id, Name,Type, ZVP_Record_Type_Name__c, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber,
                ZVP_Franchise__r.ZVP_Account_Control__c, ZVP_VIC_Category1__c, ZVP_VIC_Category2__c,
                ZVP_Franchise__r.ZVP_Quote_Price_Book__c, ZVP_Franchise__r.ZVP_Quote_Price_Book__r.Name 
                FROM Account 
                WHERE ZVP_Franchise__c != null and Type != 'Franchise' LIMIT 1];

                account.ZVP_VIC_Category1__c = 'Auto / Transportation [1]';
                account.ZVP_VIC_Category2__c = 'Auto Repair [12]';
                update account;

        SBQQ__ProductOption__c productOption = [SELECT Id FROM SBQQ__ProductOption__c  
                WHERE SBQQ__OptionalSKU__r.ProductCode = 'CL-HHP'];
        Test.startTest();
        

        Datetime testdt = SimpleQuoteController.createQuoteBundle(account.Id, account.Id, 'Test', productOption.Id, null, 3, true, 5.0, 10.99,0, 1);
        

        SBQQ__Quote__c quote  = [SELECT Id, SBQQ__Account__c, ZVP_Franchise_Account_Number__c  FROM SBQQ__Quote__c LIMIT 1];
        Id BundleId ;
        for (SBQQ__QuoteLine__c ql: [ Select Id, Name from SBQQ__QuoteLine__c
                                        where SBQQ__Quote__c = :quote.Id
                                        and ZVP_Line_Needs_Sales_Line_Header__c = true
                                        and SBQQ__ProductFamily__c like '%Print'  ] ){
            BundleId = ql.id;                          
        }

        List<verJobNTA> distData = new List<verJobNTA>();
       
        for ( ZVP_JobNTA__c jn: [select Id, Name, ZVP_Job_Franchise_Display_Name__c, 
                    ZVP_Job__r.Name,ZVP_NTA__c, ZVP_Job__r.ZVP_Franchise__r.AccountNumber 
                    from ZVP_JobNTA__c Limit 1]){
                        verJobNTA vjn = new verJobNTA();
                        vjn.Id = jn.Id;
                        vjn.Name = jn.Name;
                        vjn.Version = 'V1';

                distData.add(vjn);
        }

        SBQQ__Quote__c Qt =    SimpleQuoteController.addDistribution(quote.SBQQ__Account__c,'Test', distData, system.now().addMinutes(-30), 1);

        /*
        Set<String> dt = new Set<String>();
        dt.add('Local');

        System.enqueueJob(new SimpleQuoteController(quote.Id, 'DeleteUnusedQL', dt), 1);
        */
        Test.stopTest();

    }

    public class verJobNTA {
        String Version;
        String Name;
        ID Id;
    }

}