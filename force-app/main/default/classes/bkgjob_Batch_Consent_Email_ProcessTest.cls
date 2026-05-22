/**
 * Created by akantipu on 4/22/2020.
 */
@IsTest
private class bkgjob_Batch_Consent_Email_ProcessTest {
    @TestSetup
    static void setup() {

        Valpak__c vpConfig;
        vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
        vpConfig.Valpak_Server_URL__c = 'test';
        vpConfig.Web_Service_Password__c = 'test';
        vpConfig.Web_Service_Username__c = 'test';
        vpConfig.ZVP_Consent_Email_Proc_lastrun__c = datetime.now();
        upsert vpConfig;

        Account fran = TestFactory.CreateFranchiseAccount('9999');

        Account pros = TestFactory.CreateFranchiseProspectAccount(fran, true);
        Contact cont = TestFactory.CreateContact(pros,true);
        pros.blng__BillToContact__c = cont.id;
        pros.ZVP_BillToContact__c = cont.id;
        update pros;

        ChargentBase__Gateway__c  gw = CPQ_TestUtils.createChargentGateway( fran);
        ChargentOrders__ChargentOrder__c co = CPQ_TestUtils.createChargentOrder(pros,gw, cont);

        //create payment request
        ChargentOrders__Payment_Request__c pr = CPQ_TestUtils.createPaymentRequest(co);

        //create payment consent
        ZVP_Payment_Consent__c pc = new ZVP_Payment_Consent__c();
        pc.ZVP_Chargent_Order__c = co.Id;
        pc.ZVP_Original_Chargent_Order_Id__c = co.Id;
        pc.ZVP_Payment_Request__c = pr.Id;
      //  pc.ZVP_Account__c = pros.Id;
        pc.ZVP_Consent_Status__c = 'Active';
        pc.ZVP_Effective_End_Date__c = date.newInstance(1950, 7, 24);
        insert pc;
    }
    @IsTest
    static void testBillEmailSame() {

        ZVP_Payment_Consent__c pc = [select id, Name, ZVP_Billing_Documentation_Email__c
                        from  ZVP_Payment_Consent__c limit 1];
        Contact c = [select id, Name, Email from Contact Limit 1];
        pc.ZVP_Billing_Documentation_Email__c = c.Email;
        update pc;

        Test.startTest();
        bkgjob_Batch_Consent_Email_Process bceProc = new bkgjob_Batch_Consent_Email_Process();
        Database.executeBatch(bceProc,1);
        Test.stopTest();

    }

    @IsTest
    static void testBilltoContEmail() {

        ZVP_Payment_Consent__c pc = [select id, Name, ZVP_Billing_Documentation_Email__c
        from  ZVP_Payment_Consent__c limit 1];
        Account pros = [SELECT id, Name from Account where type = 'Prospect'];

        Contact c = [select id, Name, Email from Contact where AccountId = :pros.id Limit 1];

        pc.ZVP_Billing_Documentation_Email__c = 'abcd@yaya.com.x';
        update pc;

        c.Email = null;
        update c;

        Test.startTest();
        bkgjob_Batch_Consent_Email_Process bceProc = new bkgjob_Batch_Consent_Email_Process();
        Database.executeBatch(bceProc,1);
        Test.stopTest();

    }

    @IsTest
    static void testExistingCont() {

        Account pros = [SELECT id, Name from Account where type = 'Prospect'];

        Contact c = new Contact();
        c.LastName = 'Test Last Name';
        c.AccountId = pros.id;
        c.Email = 'abcd123@test.com';
        insert c;

        ZVP_Payment_Consent__c pc = [select id, Name, ZVP_Billing_Documentation_Email__c
        from  ZVP_Payment_Consent__c limit 1];
        pc.ZVP_Billing_Documentation_Email__c = 'abcd123@test.com';
        update pc;


        Test.startTest();
        bkgjob_Batch_Consent_Email_Process bceProc = new bkgjob_Batch_Consent_Email_Process();
        Database.executeBatch(bceProc,1);
        Test.stopTest();

    }

    @IsTest
    static void testNewEmail() {

        ZVP_Payment_Consent__c pc = [select id, Name, ZVP_Billing_Documentation_Email__c
        from  ZVP_Payment_Consent__c limit 1];


        pc.ZVP_Billing_Documentation_Email__c = 'consentNew@test.com';
        update pc;


        Test.startTest();
        bkgjob_Batch_Consent_Email_Process bceProc = new bkgjob_Batch_Consent_Email_Process();
        Database.executeBatch(bceProc,1);
        Test.stopTest();

    }

}