/**
 * Created by akantipu on 5/8/2020.
 */
@IsTest
private class OpportunityTriggerHandler_Test {
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        Account clnt1 = TestFactory.CreateFranchiseProspectAccount(f1, true );

        Contract c1 = New Contract();
        c1.AccountId = clnt1.id;
        c1.name = 'Test Contract 1';
        c1.StartDate = system.today();
        insert c1;

        Opportunity o1 = New Opportunity();
        o1.AccountId = clnt1.id;
        o1.Name = 'Test 1 Oppt';
        o1.SBQQ__AmendedContract__c = c1.id;
        o1.CloseDate = system.today() + 30;
        o1.StageName = 'Planning';
        insert o1;

        TestFactory.Setup_NS_TestData();        // NS Data Setup
        Test.stopTest();
    }

    @IsTest
    static void testValidate_CPQAmendment() {
        Test.startTest();
        Account clnt1 = [select Id, Name from Account where type = 'Prospect' Limit 1];
        Contract c1 = New Contract();
        c1.AccountId = clnt1.id;
        c1.name = 'Test Contract 1';
        c1.StartDate = system.today();
        insert c1;

        Opportunity o1 = New Opportunity();
        o1.AccountId = clnt1.id;
        o1.Name = 'Test 1 Oppt';
        o1.SBQQ__AmendedContract__c = c1.id;
        o1.CloseDate = system.today() + 30;
        o1.StageName = 'Planning';
        insert o1;

        try {
            Opportunity o2 = New Opportunity();
            o2.AccountId = clnt1.id;
            o2.Name = 'Test 1 Oppt';
            o2.SBQQ__AmendedContract__c = c1.id;
            o2.CloseDate = system.today() + 30;
            o2.StageName = 'Closed Won';
            insert o2;
        }
        catch(Exception e) {
            System.Assert(e.getMessage().contains('FIELD_CUSTOM_VALIDATION_EXCEPTION'));
            System.Assert(e.getMessage().contains('Amendment'));
            //System.Assert(e.getMessage().contains('My Error Message'));
        }


        Test.stopTest();

    }
/*
    static testMethod void validate_NSAutoNumber() {


        Opportunity o1 = [select id, Name,StageName, Probability from Opportunity
                        where account.type = 'Sold-to Party'
                    Limit 1 ];

        Test.startTest();

        o1.StageName = 'Prospecting';
        o1.Probability = 15;
        o1.ZVP_Opportunity_Number__c = null;
        update o1;

        Test.stopTest();
    }
*/

    static testMethod void validate_Create_optrectype() {

        Account a1 = [select id, Name from account where type = 'Sold-to Party' Limit 1];

        Opportunity o1 = [select id, Name,StageName, Probability from Opportunity
                            where accountid = :a1.id     Limit 1 ];

        a1.ZVP_Lead_Original_Record_Type__c = 'ZVP_National_Sales_Lead';
        update a1;

        Test.startTest();

        Opportunity o2 = New Opportunity();
        o2.Name = 'NS Oppt Test 2';
        //o2.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Opportunity');
        o2.AccountId = a1.id;
        o2.StageName = 'Planning';
        o2.CloseDate =  date.valueof(datetime.now());
        o2.ZVP_Opp_Sales_Org__c = '470';
        insert o2;

        Test.stopTest();
    }


    static testMethod void create_new_NSOppt() {

        Test.startTest();


        Account f = [select id, Name from account where type = 'Franchise' Limit 1];

        Account a1 = [select id, Name from account where type = 'Sold-to Party' Limit 1];


        List<AccountPartner> lst_act_Partner = new List<AccountPartner>();
        lst_act_Partner.add(new AccountPartner(ACCOUNTFROMID = a1.id,role='Referral Franchise',
                OPPORTUNITYID = null, ACCOUNTTOID=f.id));
        lst_act_Partner.add(new AccountPartner(ACCOUNTFROMID = a1.id,role='Territory FEE Franchise',
                OPPORTUNITYID = null, ACCOUNTTOID=f.id));
        insert lst_act_Partner;

        Opportunity o1 = New Opportunity();
        o1.Name = 'NS Oppt Test 2';
        o1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Opportunity');
        o1.AccountId = a1.id;
        o1.StageName = 'Planning';
        o1.CloseDate =  date.valueof(datetime.now());
        o1.ZVP_Opp_Sales_Org__c = '470';
        insert o1;

        Test.stopTest();


    }


}