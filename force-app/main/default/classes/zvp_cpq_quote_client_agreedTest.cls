@isTest
public class zvp_cpq_quote_client_agreedTest {
@TestSetup
    static void setup() {

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        User CurrentUser = [Select Id from User where id = :UserInfo.getUserId()];
        Test.startTest();
        
        System.runAs(CurrentUser){
            user uadm = TestFactory.getUser(Util.c_Sys_Admin_Profile,true);
            User u = [select Id,  Name,  ManagerId,  Manager.Name, Manager.Email
                from User
            where Id = :UserInfo.getUserId() ];
            u.ManagerId = uadm.id;
            update u;
        }

        testData.createQuoteData();
        Test.stopTest();
    }
    
    @isTest
    public static void testClientAgreedError() {


        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];
        
        quote.SBQQ__Status__c = 'Approved';
        update quote;



        Test.startTest();

            Test.setCurrentPageReference(new PageReference('Page.zvp_cpq_quote_client_agreed'));  
            System.currentPageReference().getParameters().put('id', quote.id); 
            
         ApexPages.StandardController sc = new ApexPages.StandardController(quote);
        
            zvp_cpq_quote_client_agreedController clntagr = new zvp_cpq_quote_client_agreedController(sc);
            clntagr.doInit();
        
        Test.stopTest();
    }

    @isTest
    public static void testClientAgreedPermission() {

        Account Fran = [SELECT Id, Name, ZVP_Franchise_Status__c, AccountNumber
            FROM Account where type = 'Franchise'];

        fran.ZVP_Franchise_Status__c = 'Owned & Operated';
        update Fran;

        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];

        quote.SBQQ__Status__c = 'Approved';
        update quote;


        Test.startTest();

        Test.setCurrentPageReference(new PageReference('Page.zvp_cpq_quote_client_agreed'));
        System.currentPageReference().getParameters().put('id', quote.id);

        User u = [select Id, Name , ManagerId, Manager.Email , Manager.Name
            from User where Id = :UserInfo.getUserId() ];

       // ZVP_UserStaff__c us = TestFactory.CreateFranchiseUserStaff(Fran,'0002', true);

        ApexPages.StandardController sc = new ApexPages.StandardController(quote);

        zvp_cpq_quote_client_agreedController clntagr = new zvp_cpq_quote_client_agreedController(sc);
        clntagr.user = u;
        
        clntagr.doInit();

        Test.stopTest();
    }

    @isTest
    public static void testClientAgreedSuccess() {


        Opportunity opportunity = [SELECT Id FROM Opportunity];
        SBQQ__Quote__c quote = [SELECT Id, SBQQ__Account__c FROM SBQQ__Quote__c];

        quote.SBQQ__Status__c = 'Approved';
        update quote;



        Test.startTest();

        Test.setCurrentPageReference(new PageReference('Page.zvp_cpq_quote_client_agreed'));
        System.currentPageReference().getParameters().put('id', quote.id);

        ApexPages.StandardController sc = new ApexPages.StandardController(quote);

        zvp_cpq_quote_client_agreedController clntagr = new zvp_cpq_quote_client_agreedController(sc);
        clntagr.AllowedToClick = true;
        clntagr.AlreadyAccepted = false;
        clntagr.Uncalculated = false;
        clntagr.AccountEditable = true;
        clntagr.doInit();

        Test.stopTest();
    }


}