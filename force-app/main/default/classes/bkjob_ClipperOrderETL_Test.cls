@IsTest
public class bkjob_ClipperOrderETL_Test {
	
    @TestSetup
    static void setup() {
        Test.startTest();
            CPQ_TestUtils.TestData ClptestData = new  CPQ_TestUtils.TestData('Clipper'); //creates Test Data w/ Clipper Products
            ClptestData.createNTAData(1);

            ZVP_ClipperOrderETL__c ord0 = new ZVP_ClipperOrderETL__c();
            ord0.ZVP_Status__c = 'New';
            ord0.CustomerNum__c = '112233';
            ord0.OrderNum__c = '12344';
            ord0.BookName__c = 'Test';
            ord0.AdvertSize__c = 'Other';
            
            insert ord0;

            ZVP_ClipperOrderETL__c ord1 = new ZVP_ClipperOrderETL__c();
            ord1.ZVP_Status__c = 'New';
            ord1.CustomerNum__c = '112233';
            ord1.OrderNum__c = '12345';
            ord1.BookName__c = 'Clipper Magazine';
            ord1.PrintDate__c = System.today().addDays(10);
            ord1.MailDate__c = System.today().addDays(30);
            ord1.AdvertSize__c = 'Half';
            ord1.desiredQuantity__c = '23456';
            ord1.fd__c = 1;
            ord1.NumCerts__c = '1';
            ord1.Price__c = 100;
            ord1.LineItems__c = 10;
            ord1.DiscountAmt__c = 0;
            ord1.TradeVal__c = 0;
            ord1.IssueCode__c = '09999-12-35';
            ord1.IssueCode__c = '00023-09-24';
            insert ord1;

            ZVP_ClipperOrderETL__c ord2 = new ZVP_ClipperOrderETL__c();
            ord2.ZVP_Status__c = 'New';
            ord2.CustomerNum__c = '112233';
            ord2.OrderNum__c = '12390';
            ord2.BookName__c = 'Test';
            ord2.PrintDate__c = System.today().addDays(10);
            ord2.MailDate__c = System.today().addDays(30);
            ord2.AdvertSize__c = 'Insert';
            ord2.InsertDescription__c = 'Test CSI';
            ord2.IssueCode__c = '00023-09-24';
            insert ord2;
    
            ZVP_ClipperOrderETL__c ord3 = new ZVP_ClipperOrderETL__c();
            ord3.ZVP_Status__c = 'New';
            ord3.CustomerNum__c = '112233';
            ord3.OrderNum__c = '12391';
            ord3.BookName__c = 'Test';
            ord3.PrintDate__c = System.today().addDays(10);
            ord3.MailDate__c = System.today().addDays(30);
            ord3.AdvertSize__c = 'DAL';
            ord3.InsertDescription__c = 'LDP-D Test';
            ord3.IssueCode__c = '00023-09-24';
            insert ord3;
    
            ZVP_ClipperOrderETL__c ord4A = new ZVP_ClipperOrderETL__c();
            ord4A.ZVP_Status__c = 'New';
            ord4A.CustomerNum__c = '112233';
            ord4A.OrderNum__c = '12392';
            ord4A.BookName__c = 'Save Wrap';
            ord4A.PrintDate__c = System.today().addDays(10);
            ord4A.MailDate__c = System.today().addDays(30);
            ord4A.AdvertSize__c = '2 Pg Spread';
            ord4A.InsertDescription__c = 'Test';
            ord4A.IssueCode__c = '00023-09-24';
            insert ord4A;

            ZVP_ClipperOrderETL__c Ord4B = new ZVP_ClipperOrderETL__c();
            Ord4B.ZVP_Status__c = 'New';
            Ord4B.CustomerNum__c = '112233';
            Ord4B.OrderNum__c = '12392';
            Ord4B.BookName__c = 'Save Wrap';
            ord4B.PrintDate__c = System.today().addDays(10);
            ord4B.MailDate__c = System.today().addDays(30);
            Ord4B.AdvertSize__c = 'Full';
            Ord4B.InsertDescription__c = 'Test';
            Ord4B.PageNumber__c = '3';
            ord4B.IssueCode__c = '00023-09-24';
            insert Ord4B;

            ZVP_ClipperOrderETL__c ord5 = new ZVP_ClipperOrderETL__c();
            ord5.ZVP_Status__c = 'New';
            ord5.CustomerNum__c = '112233';
            ord5.OrderNum__c = '12393';
            ord5.BookName__c = 'Digest';
            ord5.PrintDate__c = System.today().addDays(10);
            ord5.MailDate__c = System.today().addDays(30);
            ord5.CompanyName__c = 'Get1Free';
            ord5.InsertDescription__c = 'Core';
            ord5.AdvertSize__c = 'Half';
            ord5.IssueCode__c = '00023-09-24';
            insert ord5;

            ZVP_ClipperOrderETL__c ord61 = new ZVP_ClipperOrderETL__c();
            ord61.ZVP_Status__c = 'New';
            ord61.CustomerNum__c = '112233';
            ord61.OrderNum__c = '12394';
            ord61.BookName__c = 'Core';
            ord61.PrintDate__c = System.today().addDays(10);
            ord61.MailDate__c = System.today().addDays(30);
            ord61.CompanyName__c = 'House2Home';
            ord61.InsertDescription__c = 'Test';
            ord61.AdvertSize__c = 'Half';
            ord61.IssueCode__c = '00023-09-24';
            insert ord61;

            ZVP_ClipperOrderETL__c ord6 = new ZVP_ClipperOrderETL__c();
            ord6.ZVP_Status__c = 'New';
            ord6.CustomerNum__c = '112233';
            ord6.OrderNum__c = '123995';
            ord6.BookName__c = 'Speciality';
            ord6.CompanyName__c = 'House2Home';
            ord6.PrintDate__c = System.today().addDays(10);
            ord6.MailDate__c = System.today().addDays(30);
            ord6.InsertDescription__c = 'Center Insert-8PG - Select zips';
            ord6.AdvertSize__c = 'Insert';
            ord6.IssueCode__c = '00023-09-24';
            insert ord6;

            ZVP_ClipperOrderETL__c ord7 = new ZVP_ClipperOrderETL__c();
            ord7.ZVP_Status__c = 'New';
            ord7.CustomerNum__c = '112233';
            ord7.OrderNum__c = '123996';
            ord7.BookName__c = 'Save Inserts';
            ord7.PrintDate__c = System.today().addDays(10);
            ord7.MailDate__c = System.today().addDays(30);
            ord7.AdvertSize__c = 'Insert';
            ord7.InsertDescription__c = 'Valassis Premium Sheet';
            ord7.IssueCode__c = '00023-09-24';
            insert ord7;
            ZVP_ClipperOrderETL__c ord8 = new ZVP_ClipperOrderETL__c();
            ord8.ZVP_Status__c = 'New';
            ord8.CustomerNum__c = '112233';
            ord8.OrderNum__c = '123997';
            ord8.BookName__c = 'Solo Direct Mail';
            ord8.PrintDate__c = System.today().addDays(10);
            ord8.MailDate__c = System.today().addDays(30);
            ord8.AdvertSize__c = 'Card';
            ord8.InsertDescription__c = 'Solo Postcard 11 x 6';
            ord8.IssueCode__c = '00023-09-24';
            insert ord8;

            ZVP_ClipperOrderETL__c ord9 = new ZVP_ClipperOrderETL__c();
            ord9.ZVP_Status__c = 'New';
            ord9.CustomerNum__c = '112233';
            ord9.OrderNum__c = '123998';
            ord9.BookName__c = 'Test Inserts';
            ord9.PrintDate__c = System.today().addDays(10);
            ord9.MailDate__c = System.today().addDays(30);
            ord9.AdvertSize__c = 'Insert';
            ord9.MapScenarioID__c = '12344';
            ord9.DistMethod__c = 'Integrated';
            ord9.desiredQuantity__c = '100';
            ord9.InsertDescription__c = 'Valassis Half Sheet';
            ord9.IssueCode__c = '00023-09-24';
            insert ord9;

            ZVP_ClipperOrderETL__c ord10 = new ZVP_ClipperOrderETL__c();
            ord10.ZVP_Status__c = 'New';
            ord10.CustomerNum__c = '112233';
            ord10.OrderNum__c = '123999';
            ord10.BookName__c = 'Test';
            ord10.AdvertSize__c = 'DAL';
            ord10.PrintDate__c = System.today().addDays(10);
            ord10.MailDate__c = System.today().addDays(30);
            ord10.desiredQuantity__c = '22113';
            ord10.Price__c = 100;
            ord10.LineItems__c = 10;
            ord10.DiscountAmt__c = 0;
            ord10.TradeVal__c = 0;
            ord10.InsertDescription__c = 'LDP-C Test';
            ord10.IssueCode__c = '00023-09-24';
            insert ord10;

            ZVP_ClipperOrderETL__c ord11 = new ZVP_ClipperOrderETL__c();
            ord11.ZVP_Status__c = 'New';
            ord11.CustomerNum__c = '112233';
            ord11.OrderNum__c = '124900';
            ord11.BookName__c = 'Test';
            ord11.AdvertSize__c = 'Insert';
            ord11.PrintDate__c = System.today().addDays(10);
            ord11.MailDate__c = System.today().addDays(30);
            ord11.InsertDescription__c = 'Inside Postcard Extended';
            ord11.MailingNotes__c = 'AA1,AA2,AA3,AA4,AA5';
            ord11.desiredQuantity__c = '11113';
            ord11.Price__c = 100;
            ord11.LineItems__c = 10;
            ord11.DiscountAmt__c = 0;
            ord11.TradeVal__c = 0;
            ord11.IssueCode__c = '09990-12-35';
            insert ord11;

        Test.stopTest();
    }

    @isTest
    static void testValidate() {
        

        Test.startTest();
            Database.executeBatch(new bkjob_ClipperOrderETL('New'), 1);
            
        Test.stopTest();
    }
    @isTest
    static void testQuote() {


        Test.startTest();
        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '12345'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-HHP']?.Id;
        ord1.ZVP_Status__c = 'Validated';
        update ord1;
        
        list<PricebookEntry> pbes = [select Id, Product2.Name, ProductCode, Product2.Family, ZVP_Auto_Ad_Request_Case__c,  IsActive from PricebookEntry 
                            where  ProductCode NOT in ('CL-LDPP', 'CL-ONPAGE', 'CL-OFFPAGE' ) 
                            and Product2.Family  = 'Clipper Print'];
        for (PricebookEntry pbe: pbes ){
            pbe.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbes;

        Database.executeBatch(new bkjob_ClipperOrderETL('Validated'), 1);
        Test.stopTest();
    }

    @isTest
    static void testQuoteLDP() {


        Test.startTest();
        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '123999'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-LDPC']?.Id;
        ord1.ZVP_Status__c = 'Validated';
        update ord1;
        
        list<PricebookEntry> pbes = [select Id, Product2.Name, ProductCode, Product2.Family, ZVP_Auto_Ad_Request_Case__c,  IsActive from PricebookEntry 
                            where  ProductCode NOT in ('CL-LDPP', 'CL-ONPAGE', 'CL-OFFPAGE' ) 
                            and Product2.Family  = 'Clipper Print'];
        for (PricebookEntry pbe: pbes ){
            pbe.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbes;

        Database.executeBatch(new bkjob_ClipperOrderETL('Validated'), 1);
        Test.stopTest();
    }
    @isTest
    static void testQuoteOffPage() {


        Test.startTest();
        Set<Date> mailDates = new Set<Date>();
        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '124900'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-EIP']?.Id;
        ord1.ZVP_Status__c = 'Validated';
        List<ZVP_JobNTA__c> subntas = new List<ZVP_JobNTA__c>();
        for (ZVP_Job__c job : [select Id, Name,ZVP_MailDate__c, ZVP_Franchise__c, ZVP_Franchise__r.Name,
                ZVP_Franchise__r.AccountNumber
            from ZVP_Job__c]){
                ord1.MailDate__c = job.ZVP_MailDate__c;
                mailDates.add(job.ZVP_MailDate__c);
                subntas.addAll(CPQ_TestUtils.createZVPJobSubNTAs( job));
        }
 

        System.debug(LoggingLevel.WARN, 'subntas: ' + subntas);

        insert subntas;

        for ( ZVP_JobNTA__c jn: [SELECT Id,Name,  ZVP_Job_Franchise_Display_Name__c,
                                ZVP_Legacy_Issue__c ,ZVP_Projected_Quantity__c,
                                ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c,
                                ZVP_Job__r.ZVP_MailDate__c
                            FROM ZVP_JobNTA__c ]){
                            system.debug('JN Md:' + jn.Name + jn.ZVP_Job__r.ZVP_MailDate__c);
                            }
        
        update ord1;    // Update Job's Mail Date to Align Projections

        list<PricebookEntry> pbes = [select Id, Product2.Name, ProductCode, Product2.Family, ZVP_Auto_Ad_Request_Case__c,  IsActive from PricebookEntry 
                            where  ProductCode NOT in ('CL-LDPP', 'CL-ONPAGE', 'CL-OFFPAGE' ) 
                            and Product2.Family  = 'Clipper Print'];
        for (PricebookEntry pbe: pbes ){
            pbe.ZVP_Auto_Ad_Request_Case__c = true;
        }
        update pbes;

        Database.executeBatch(new bkjob_ClipperOrderETL('Validated'), 1);
        Test.stopTest();
    }

    @isTest
    static void testCalcQt() {

        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '12345'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-HHP']?.Id;
        ord1.ZVP_Status__c = 'Quoted';

        Test.startTest();
        SBQQ__Quote__c qt = new SBQQ__Quote__c();
        qt.SBQQ__Account__c = ord1.ZVP_Account__c;
        qt.ZVP_External_ID__c = '112233-12345';
        qt.SBQQ__SubscriptionTerm__c = 1;
        qt.SBQQ__StartDate__c = system.today();
        insert qt;

        ord1.ZVP_Quote__c = qt.id;
        update ord1;

        Database.executeBatch(new bkjob_ClipperOrderETL('Quoted'), 1);
        Test.stopTest();
    }

    @isTest
    static void testApproveQt() {

        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '12345'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-HHP']?.Id;
        ord1.ZVP_Status__c = 'Calculated';

        Test.startTest();
        SBQQ__Quote__c qt = new SBQQ__Quote__c();
        qt.SBQQ__Account__c = ord1.ZVP_Account__c;
        qt.ZVP_External_ID__c = '112233-12345';
        qt.SBQQ__SubscriptionTerm__c = 1;
        qt.SBQQ__StartDate__c = system.today();
        insert qt;

        ord1.ZVP_Quote__c = qt.id;
        update ord1;

        Database.executeBatch(new bkjob_ClipperOrderETL('Calculated'), 1);
        Test.stopTest();
    }
    @isTest
    static void testAcceptQt() {

        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '12345'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-HHP']?.Id;
        ord1.ZVP_Status__c = 'Approved';

        Test.startTest();
        SBQQ__Quote__c qt = new SBQQ__Quote__c();
        qt.SBQQ__Account__c = ord1.ZVP_Account__c;
        qt.ZVP_External_ID__c = '112233-12345';
        qt.SBQQ__SubscriptionTerm__c = 1;
        qt.SBQQ__StartDate__c = system.today();
        qt.SBQQ__Status__c = 'Approved';
        insert qt;

        ord1.ZVP_Quote__c = qt.id;
        update ord1;

        Database.executeBatch(new bkjob_ClipperOrderETL('Approved'), 1);
        Test.stopTest();
    }
    @isTest
    static void testAddtInfoQt() {

        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '12345'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-HHP']?.Id;
        ord1.ZVP_Status__c = 'Accepted';

        Test.startTest();
        SBQQ__Quote__c qt = new SBQQ__Quote__c();
        qt.SBQQ__Account__c = ord1.ZVP_Account__c;
        qt.ZVP_External_ID__c = '112233-12345';
        qt.SBQQ__SubscriptionTerm__c = 1;
        qt.SBQQ__StartDate__c = system.today();
        qt.SBQQ__Status__c = 'Accepted';
        insert qt;

        ord1.ZVP_Quote__c = qt.id;
        update ord1;

        Database.executeBatch(new bkjob_ClipperOrderETL('Accepted'), 1);
        Test.stopTest();
    }
    @isTest
    static void testEtlOrd1() {

        ZVP_ClipperOrderETL__c ord1 = [Select id, Name from ZVP_ClipperOrderETL__c
                                    where OrderNum__c = '12345'];
        ord1.ZVP_Account__c = [Select Id from Account where ZVP_Legacy_Acct_ID__c = '112233']?.Id;                                    
        ord1.ZVP_Product__c = [Select Id from Product2 where ProductCode   = 'CL-HHP']?.Id;
        ord1.ZVP_Status__c = 'Validated';

        Test.startTest();

        //Database.executeBatch(new bkjob_ClipperOrderETL('Accepted'), 1);
        Database.executeBatch(new bkjob_ClipperOrderETL('Validated', '12345', '12345'), 1);
        Test.stopTest();
    }
}