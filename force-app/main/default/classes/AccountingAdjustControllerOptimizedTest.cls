@IsTest
public class AccountingAdjustControllerOptimizedTest {

    private class TestDataBundle {
        Id franchiseId;
        Id accountId;
        Id invoiceId;
        Id invoiceLineId;
        Id creditNoteId;
        Id creditNoteLineId;
        Id debitNoteId;
        Id debitNoteLineId;
    }

    @TestSetup
    static void setup() {
        TestDataBundle data = createMinimalAdjustmentData();
    }

    private static TestDataBundle createMinimalAdjustmentData() {
        TestDataBundle data = new TestDataBundle();

        // Minimal product used by note line generation / custom settings
        Product2 prod = new Product2(
            Name = 'Test Product',
            IsActive = true
        );
        insert prod;

        // Org defaults used by billing/note posting logic in current org
        
        ensureValpakSettings(prod.Id);
        
        Account franchise = new Account(
            Name = 'Test Franchise',
            Type = 'Franchise',
            RecordTypeId = util.getRecordType('VP_Franchise'),
            AccountNumber = '9001',
            BillingStreet = '123 Main St',
            BillingCity = 'St. Petersburg',
            BillingState = 'FL',
            BillingPostalCode = '33701',
            BillingCountry = 'US',
            ZVP_Status__c = 'Active',
            ZVP_Account_Status__c = 'Active Business',
            ZVP_Franchise_Status__c = 'Others',
            ZVP_Quote_Price_Book__c = Test.getStandardPricebookId(),
            ZVP_Ops_Rep_Assigned__c = UserInfo.getUserId(),
            ZVP_AR_Rep_Assigned__c = UserInfo.getUserId(),
            ZVP_Franchise_Using_Billing__c = true
        );
        insert franchise;
        
        ZVP_Account_Control__c acctControl = new ZVP_Account_Control__c(
            ZVP_Account__c = franchise.Id,
            ZVP_External_ID__c = 'AC-1001',
            ZVP_NTA_Presentation_Type__c = 'Show NTA Abbreviation',
            ZVP_Invoice_Delivery_Method__c = 'Do Not Send',
            ZVP_Payment_Consent_Start_Date__c = Date.today(),
            ZVP_Payment_Consent_Template__c = 'ZVP_Payment_Consent_wo_AutoPay'
        );
        insert acctControl;
        
        franchise.ZVP_Account_Control__c = acctControl.Id;
        update franchise;
        
        Account client = new Account(
            Name = 'Test Client',
            Type = 'Client',
            ZVP_Franchise__c = franchise.Id,
            ZVP_External_ID__c = 'EXT-1001',
            BillingStreet = '456 Market St',
            BillingCity = 'St. Petersburg',
            BillingState = 'FL',
            BillingPostalCode = '33702',
            BillingCountry = 'US',
            ZVP_Status__c = 'Active',
            ZVP_Account_Status__c = 'Active Business',
            ZVP_Franchise_Status__c = 'Others'
        );
        insert client;
        data.accountId = client.Id;

        // Invoice + line
        blng__Invoice__c inv = new blng__Invoice__c(
            blng__Account__c = client.Id,
            blng__InvoiceDate__c = Date.today(),
            blng__InvoiceStatus__c = 'Posted'
        );
        insert inv;
        data.invoiceId = inv.Id;

        blng__InvoiceLine__c invLine = new blng__InvoiceLine__c(
            blng__Invoice__c = inv.Id,
            blng__Product__c = prod.Id,
            blng__TotalAmount__c = 100
        );
        insert invLine;
        data.invoiceLineId = invLine.Id;

        // Credit note + line
        blng__CreditNote__c cn = new blng__CreditNote__c(
            blng__Account__c = client.Id,
            blng__CreditNoteDate__c = Date.today(),
            ZVP_Amount__c = 30,
            ZVP_Credit_Adjustment_Type__c = 'Bad Debt Write-Off',
            blng__Status__c = 'Draft'
        );
        insert cn;
        data.creditNoteId = cn.Id;
        
        blng__CreditNoteLine__c cnLine = new blng__CreditNoteLine__c(
            blng__CreditNote__c = cn.Id,
            blng__Product__c = prod.Id,
            blng__Subtotal__c = 30
        );
        insert cnLine;
        data.creditNoteLineId = cnLine.Id;

        // Two CN allocations so controller aggregation path is exercised
        List<blng__CreditNoteAllocation__c> cnAllocs = new List<blng__CreditNoteAllocation__c>{
            new blng__CreditNoteAllocation__c(
                blng__CreditNoteLine__c = cnLine.Id,
                blng__InvoiceLine__c = invLine.Id,
                blng__Amount__c = 10,
                ZVP_Allocation_Date__c = System.now()
            ),
            new blng__CreditNoteAllocation__c(
                blng__CreditNoteLine__c = cnLine.Id,
                blng__InvoiceLine__c = invLine.Id,
                blng__Amount__c = 9.99,
                ZVP_Allocation_Date__c = System.now()
            )
        };
        insert cnAllocs;

        // Debit note + line
        blng__DebitNote__c dn = new blng__DebitNote__c(
            blng__Account__c = client.Id,
            blng__DebitNoteDate__c = Date.today(),
            ZVP_Amount__c = 30,
            ZVP_Debit_Adjustment_Type__c = 'Bad Debt Collection',
            blng__Status__c = 'Draft'
        );
        insert dn;
        data.debitNoteId = cn.Id;
        
        blng__DebitNoteLine__c dnLine = new blng__DebitNoteLine__c(
            blng__DebitNote__c = dn.Id,
            blng__Product__c = prod.Id,
            blng__Subtotal__c = 30,
            ZVP_Effective_Date__c = Date.today()
        );
        insert dnLine;
        data.debitNoteLineId = dnLine.Id;

        // Two DN allocations so debit aggregation path is exercised
        List<blng__DebitNoteAllocation__c> dnAllocs = new List<blng__DebitNoteAllocation__c>{
            new blng__DebitNoteAllocation__c(
                blng__DebitNoteLine__c = dnLine.Id,
                blng__InvoiceLine__c = invLine.Id,
                blng__Amount__c = 10,
                ZVP_Allocation_Date__c = System.now()
            ),
            new blng__DebitNoteAllocation__c(
                blng__DebitNoteLine__c = dnLine.Id,
                blng__InvoiceLine__c = invLine.Id,
                blng__Amount__c = 9.99,
                ZVP_Allocation_Date__c = System.now()
            )
        };
        insert dnAllocs;

        // DN -> CN allocation branch
        blng__DebitNoteAllocationCreditNoteLine__c dnToCn = new blng__DebitNoteAllocationCreditNoteLine__c(
            blng__DebitNote__c = dn.Id,
            blng__DebitNoteLine__c = dnLine.Id,
            blng__CreditNoteLine__c = cnLine.Id,
            blng__Amount__c = 1,
            ZVP_Allocation_Date__c = System.now()
        );
        insert dnToCn;

        return data;
    }
    
    private static void ensureValpakSettings(Id productId) {
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        
        if (vpc == null) {
            vpc = new Valpak__c();
        }
        
        vpc.Valpak_Server_URL__c = 'http://test.com';
        vpc.Web_Service_Username__c = 'test';
        vpc.Web_Service_Password__c = 'test';
        
        vpc.ZVP_Clearing_Account_Other__c = productId;
        vpc.ZVP_Allow_for_Doubtful_Accounts_PC_Req__c = productId;
        vpc.ZVP_Billing_AR_Clearing__c = productId;
        vpc.ZVP_Accrued_Intermarket_Fees_Payable__c = productId;
        vpc.ZVP_Trade_Barter_Expense__c = productId;
        vpc.ZVP_Discounts_Returns_Allowances__c = productId;
        vpc.ZVP_Collection_Fees__c = productId;
        vpc.ZVP_Sales_Tax__c = productId;
        
        if (vpc.Id == null) {
            insert vpc;
        } else {
            update vpc;
        }
    }

    @IsTest
    static void testGetAdjustments_WithFranchiseFilter() {
        Account client = [
            SELECT Id, ZVP_Franchise__c
            FROM Account
            WHERE Type = 'Client'
            LIMIT 1
        ];

        Test.startTest();
        List<AccountingAdjustmentsController.Adjustment> results =
            AccountingAdjustmentsController.getAdjustments(
                Date.today(),
                Date.today(),
                client.ZVP_Franchise__c
            );
        Test.stopTest();
    }

    @IsTest
    static void testGetAdjustments_NoFranchiseFilter() {
        Test.startTest();
        List<AccountingAdjustmentsController.Adjustment> results =
            AccountingAdjustmentsController.getAdjustments(
                Date.today(),
                Date.today(),
                null
            );
        Test.stopTest();
    }

    @IsTest
    static void testGetAdjustments_NoDataOutsideDateRange() {
        Test.startTest();
        List<AccountingAdjustmentsController.Adjustment> results =
            AccountingAdjustmentsController.getAdjustments(
                Date.today().addDays(-30),
                Date.today().addDays(-20),
                null
            );
        Test.stopTest();
    }
}