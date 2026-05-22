/**
 * Created by akantipu on 1/8/2020.
 */
@IsTest
private class FranchiseBillingTransition_Test {
    @TestSetup
    static void setup() {

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        Test.startTest();
            testData.createQuoteData();
        Test.stopTest();
                
        testData.manuallyCreateOrder();
        testData.activateOrder();

        testData.manuallyCreateInvoice();
    }


    @IsTest
    static void testGetFranList() {
        Test.startTest();
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        FranchiseBillingTransitionData data = new FranchiseBillingTransitionData();
        data = FranchiseBillingTransition.getFranchiseData(lstFran[0].id,null,null);
        Test.stopTest();
    }

    @IsTest
    static void testUpdateContacts() {
        Test.startTest();
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franid = lstFran[0].Id;

        Account pa = TestFactory.CreateFranchiseProspectAccount( lstFran[0], false);
        pa.Name += '-1';
        pa.ZVP_Email__c += '-1';
        pa.BillingStreet += '-1';
        insert pa;
        
        pa.type = 'Client';
        pa.zvp_external_Id__c = '999901235';
        update pa;

        Account pa2 = TestFactory.CreateFranchiseProspectAccount( lstFran[0], false);
        pa2.Name += '-2';
        pa2.ZVP_Email__c += '-2';
        pa2.BillingStreet += '-2';
        insert pa2;

        pa2.type = 'Client';
        pa2.zvp_external_Id__c = '999901236';
        update pa2;
        Contact c2 = TestFactory.CreateFranchiseContact(pa2,true);


        List<List<String>> contactsData = new List<List<String>>();

        List<FranchiseBillingTransition.contactInfo> test1 = new List<FranchiseBillingTransition.contactInfo>();

        contactsData.add(('FRANCHISE_ID,CLIENT_ID,ACCT_EXT_ID,BUSINESS_NAME,SALUTATION,CON_FIRST_NAME,CON_LAST_NAME,BILLING_STREET,CITY,STATE_PROVINCE,POSTAL_CODE,COUNTRY,EMAIL_ADDRESS,PHONE,INVOICE_DELIVERY_METHOD').split(','));
        contactsData.add(('9999,1234,999901234, Test2,,Test,Contact,1111 Main St,Largo,FL,33773,US,testcontact@test.com,800-222-3333,Postal Mail').split(','));
        contactsData.add(('9999,1235,999901235, TestPros5,,Test3,Contact222,2222 Main St,Largo,FL,33773,US,testcontact@test.com,800-222-2222,Postal Mail').split(','));
        contactsData.add(('9999,1236,999901236, TestPros6,,Test4,Contact1236,1236 Main St,Largo,FL,33773,US,abcd@yaya.com,800-222-1236,Postal Mail').split(','));
        FranchiseBillingTransition.updateContactsData(franid,'ContactsUpdate', 'UpsertContacts', contactsData);

      //  FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','AssignBillingContact',null,null,null);
       // FranchiseBillingTransition.perform_AssignBillingContact(franid);
        Test.stopTest();
        
        
    }

    @IsTest
    static void testUpdateBillToContact() {
        Test.startTest();
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franid = lstFran[0].Id;

        Account pa = TestFactory.CreateFranchiseProspectAccount( lstFran[0], false);
        pa.Name += '-1';
        pa.ZVP_Email__c += '-1';
        pa.BillingStreet += '-1';
        insert pa;
        
        Contact c2 = TestFactory.CreateFranchiseContact(pa,true);
        c2.ZVP_Billing_Contact__c = true;
        update c2;
        
        
        pa.type = 'Client';
        pa.zvp_external_Id__c = '999901235';
        update pa;
        
        list<account> updateAccounts = new list<Account>([select Id, Name, Type, blng__BillToContact__c, ZVP_BillToContact__c, ZVP_Franchise__c, 
                 ( select id, name, LastModifiedDate from contacts 
                 where ZVP_Billing_Contact__c = true order by LastModifiedDate desc ) 
                 from account 
                 where ZVP_Franchise__c = :franid 
                 and blng__BillToContact__c <> null
                 limit 1
                 ]);
        for(account a : updateAccounts){
            system.debug('account returned: ' + a);
            a.blng__BillToContact__c = null;
            a.ZVP_BillToContact__c = null;
        }
        
        update updateAccounts;
        FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','AssignBillingContact',null,null,null);
        
        
    }

    @IsTest
    static void testLoadARBalance() {
        Test.startTest();
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franid = lstFran[0].Id;

       //
        List<List<String>> arbalanceLines = new List<List<String>>();
        arbalanceLines.add(('FRANCHISE_ID, CLIENT_ID, ACCT_EXT_ID, DUE_DATE, BALANCE, INVOICE_NO, INVOICE_COMMENT, STAFF_ID, RESP_PCT, OVERRIDE_RATE, INVOICE_DATE, BUSINESS_NAME, STAFF_NAME, COMMISSION_DUE').split(','));
        arbalanceLines.add(('9999,1234,999901234,1/1/2019,100.00,555,Pas Invoice 555,99990001,100.00,11.11,1/1/2019,Test,Joe,20.20').split(','));
        FranchiseBillingTransition.loadpast_arbalance(franid,'PastARBalance', 'CreateQuote', arbalanceLines);
        Test.stopTest();

        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','ApproveQuotes',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        }
        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','AcceptQuotes',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        }
        
    }
    @IsTest
    static void testLoadInvs() {
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franid = lstFran[0].Id;

        List<SBQQ__Quote__c> lstQt = [select id, ZVP_External_Id__c from SBQQ__Quote__c ];
        for ( SBQQ__Quote__c qt: lstQt){
            qt.ZVP_External_Id__c = 'Test';
        }
        update lstQt;

        Test.startTest();

        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','CreateInvoices',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        }
        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','UpdateInvoice',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        }
        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','PostInvoice',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        }
        Test.stopTest();
    }

    @IsTest
    static void testAcctControlBillFlag() {
        Test.startTest();
        Account a = TestFactory.CreateFranchiseAccount('3333');

        FranchiseBillingTransition.process_apex_step(a.Id,'PastARBalance','AccountControlBillingFlag',null,null,null);

        Test.stopTest();
    }
    
        @IsTest
    static void testTreatments() {
        Test.startTest();
        
        Account franAcct = [select id, ZVP_Franchise_Using_Billing__c  from account where type = 'Franchise' limit 1];
		franAcct.ZVP_Franchise_Using_Billing__c = true;
        FranchiseBillingTransition.process_apex_step(franAcct.Id,'PreSteps','loadTaxTreatments',null,null,null);
    	FranchiseBillingTransition.process_apex_step(franAcct.Id,'PreSteps','loadGLTreatments',null,null,null);
        FranchiseBillingTransition.process_apex_step(franAcct.Id,'PreSteps','loadBillingTreatments',null,null,null);
        FranchiseBillingTransition.process_apex_step(franAcct.Id,'PreSteps','loadRevRecTreatments',null,null,null);
        Test.stopTest();
    }

    @IsTest
    static void testassignQtStaff() {
        Test.startTest();
        //Account a = TestFactory.CreateFranchiseAccount('3333');
        Account f = [Select Id, Name from Account where type = 'Franchise'];
        List<SBQQ__QuoteLine__c> lstQl = [select id, ZVP_Staff_Sales_Header__c from SBQQ__QuoteLine__c ];
        for ( SBQQ__QuoteLine__c ql: lstQl){
            ql.ZVP_Staff_Sales_Header__c = null;
        }
        update lstQl;
        system.debug('Test Assign Stf:' + lstQl);
        FranchiseBillingTransition.process_apex_step(f.Id,'FinalSteps','AssignStafftoQts',null,null,null);

        Test.stopTest();
    }
    @IsTest
    static void testUpdFutureOp() {
        
        Test.startTest();
        Account f = [Select Id, Name from Account where type = 'Franchise'];
        List<OrderItem> lstop = [
            select Id , blng__InvoiceRunProcessingStatus__c 
                from OrderItem ];
        for( OrderItem op: lstop){
            op.blng__InvoiceRunProcessingStatus__c = 'Will Not Invoice';
            
        }
        update lstop;
        system.debug('Test Future Org Upd:' + lstop);
        FranchiseBillingTransition.process_apex_step(f.Id,'FinalSteps','FutureOrderBillable', date.today().addDays(1),date.today().addDays(2),null);

        Test.stopTest();
    }
    
      @IsTest
    static void testUpdFutureOpOutbound() {
        //fake outbound only bundle
        Test.startTest();
        Account f = [Select Id, Name from Account where type = 'Franchise'];
        List<OrderItem> lstop = [
            select Id , blng__InvoiceRunProcessingStatus__c 
                from OrderItem 
        where ZVP_Product_Code__c  <> 'CP44_Local'];
        for( OrderItem op: lstop){
            op.blng__InvoiceRunProcessingStatus__c = 'Will Not Invoice';
            
        }
        update lstop;
        system.debug('Test Future Org Upd:' + lstop);
        FranchiseBillingTransition.process_apex_step(f.Id,'FinalSteps','FutureOrderBillable', date.today().addDays(1),date.today().addDays(2),null);

        Test.stopTest();
    }
    
    @IsTest
    static void testCreateCredits() {
        Test.startTest();
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franid = lstFran[0].Id;

       // Create CN Product and Update Config
        Product2 claProduct = new Product2(Name = 'Clearing Account Other',
                                        ProductCode = 'ADJ_Clearing_Acc_Oth',
                                        IsActive = true);
        insert claProduct;
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        vpc.ZVP_Clearing_Account_Other__c = claProduct.id;
        upsert vpc;

        List<List<String>> futurePay = new List<List<String>>();
        futurePay.add(('FRANCHISE_ID, CLIENT_ID, ACCT_EXT_ID, ACCOUNT_NAME, INVOICE_NO, INVOICE_DATE, DUE_DATE, BALANCE, PAY_ADJ, INVOICE_COMMENT, STAFF_ID, STAFF_NAME, RESP_PCT, COMMISSION_DUE, OVERRIDE_RATE, ADJUSTMENT_COMMENT').split(','));
        futurePay.add(('9999,1234,999901234,Test,121,1/1/2019,1/1/2019,100.00,55.75,Test Comments,0001,Rep,100,1/1/2019,1/1/2019,Adjustments').split(','));
        
        try{
            FranchiseBillingTransition.loadfuturePayCredits(franid,'PastARBalance', 'CreateCredit',futurePay );
        }
        catch (Exception e){
            system.debug(e.getMessage());
        }

        FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','PostCredit', null,null,null);


        Test.stopTest();

    }
 
    @IsTest
    static void testInvFlags() {
        
        

        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franchiseid = lstFran[0].Id;

        //Account a1 = TestFactory.CreateFranchiseProspectAccount(lstFran[0], true);
        Test.startTest();
        FranchiseBillingTransition.process_apex_step(franchiseid,'PastARBalance','AccountCopyInvoiceFlags', null,null,null);

       // Database.executeBatch(new FranchiseBillingTransition_InvFlags_b(franchiseid, 'PastARBalance', 'AccountCopyInvoiceFlags'), 1);

        Test.stopTest();

    }
    @IsTest
    static void testAcceptQuotes() {
        
        
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franchiseid = lstFran[0].Id;
        Test.startTest();
        FranchiseBillingTransition.process_apex_step(franchiseid,'PastARBalance','AcceptQuotes', null,null,null);
 
        Test.stopTest();

    }
    @IsTest
    static void testLoadStfCommDef() {
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franid = lstFran[0].Id;

        Test.startTest();

        FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','SetUserStaffCommissionPlan', null,null,null);

       //
        List<List<String>> stfCommDefs = new List<List<String>>();
        stfCommDefs.add(('STAFF_ID,PLAN_GROUP,COMMISSION_PERCENTAGE').split(','));
        stfCommDefs.add(('9999,Valpak Local,10.00').split(','));
        try {
            FranchiseBillingTransition.load_userstaff_def_comm(franid,'PastARBalance', 'SetUserStaffCommissionPlan', stfCommDefs);            
        } catch (Exception e) {
            
        }
        Test.stopTest();
 
    }

    @IsTest
    static void testLoadARBalance2() {
        Test.startTest();
        List<Account> lstFran =  FranchiseBillingTransition.getAccountList();
        Id franid = lstFran[0].Id;

       //
        List<List<String>> arbalanceLines = new List<List<String>>();
        arbalanceLines.add(('FRANCHISE_ID, CLIENT_ID, ACCT_EXT_ID, DUE_DATE, BALANCE, INVOICE_NO, INVOICE_COMMENT, STAFF_ID, RESP_PCT, OVERRIDE_RATE, INVOICE_DATE, BUSINESS_NAME, STAFF_NAME, COMMISSION_DUE').split(','));
        arbalanceLines.add(('9999,1234,999901234,1/1/2019,100.00,555,Pas Invoice 555,99990001,100.00,11.11,1/1/2019,Test,Joe,20.20').split(','));
        FranchiseBillingTransition.loadpast_arbalance(franid,'PastARBalance', 'CreateQuote', arbalanceLines);
        Test.stopTest();

        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','ApproveQuotes',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        }
        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','AcceptQuotes',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        }
        try {
            FranchiseBillingTransition.process_apex_step(franid,'PastARBalance','CreateInvoices',null,null,null);

        } catch (Exception e) {
            system.debug(e )  ;
        } 
    }

}