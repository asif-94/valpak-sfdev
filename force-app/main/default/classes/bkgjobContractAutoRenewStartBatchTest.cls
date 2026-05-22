@IsTest
public class bkgjobContractAutoRenewStartBatchTest {
   @TestSetup
    static void setup() {
        
        Test.startTest();
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.createQuoteData();
        Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise'][0];
       system.debug('Franchise Id'+franchise.Id);
        // Create Sales Line Header with a deadline
        ZVP_Sales_Line_Header__c header = new ZVP_Sales_Line_Header__c(
         ZVP_Franchise__c = franchise.Id,
            ZVP_Earliest_Order_Deadline__c = Date.today().addDays(7)
        );
        insert header;
      list<ZVP_Sales_Line_Header__c>  lstslh = [select id,ZVP_Earliest_Order_Deadline__c from ZVP_Sales_Line_Header__c where ZVP_Franchise__c =: franchise.Id];
        system.debug('Saleslineheaders'+lstslh);
           for (ZVP_Sales_Line_Header__c slh:lstslh)
           {
               slh.ZVP_Earliest_Order_Deadline__c = Date.today();
           }
        update lstslh;
        system.debug('SaleslineHeader:'+lstslh);
       
        
        id LocalProductId = [select id from Product2 where name = 'Local' limit 1].id;
        List<SBQQ__QuoteLine__c> lstQl = [select id, Name,SBQQ__ProductCode__c, ZVP_Distribution_Type__c from SBQQ__QuoteLine__c];
        for (SBQQ__QuoteLine__c ql: lstQl) {
            if ( ql.SBQQ__ProductCode__c.contains('Local'))
            {
                ql.ZVP_Distribution_Type__c = 'Local';
                ql.ZVP_Sales_Line_Header__c = header.Id;}
            
        } 
        update lstQl;
        
         List<SBQQ__QuoteLine__c> allqles = [select id, Name,SBQQ__ProductCode__c, ZVP_Distribution_Type__c,ZVP_Sales_Line_Header__c from SBQQ__QuoteLine__c];
        for (SBQQ__QuoteLine__c ql: allqles) {
            
            system.debug('QLEs:'+ ql.ZVP_Sales_Line_Header__c);
            
        }
     

        Test.stopTest();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();

        List<ZVP_Distribution_Version__c> lstdv = [select id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c from ZVP_Distribution_Version__c];
        for ( ZVP_Distribution_Version__c dv : lstdv) {
               dv.ZVP_Pending_Add__c = false;
               dv.ZVP_Pending_Delete__c = false;    

        }
        update lstdv;

        List<ZVP_Job_NTA_Selection__c> lstJNS = [select id, Name, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Product__c
             from ZVP_Job_NTA_Selection__c];
        for ( ZVP_Job_NTA_Selection__c jns : lstJNS) {
               jns.ZVP_Pending_Add__c = false;
               jns.ZVP_Pending_Delete__c = false;
               jns.ZVP_Product__c = LocalProductId;
        }
        update lstJNS;

        testData.manuallyCreateOrder();
        testData.activateOrder();

        // force contract creation
        testData.order.SBQQ__Contracted__c = false;
        update testData.order;
        testData.order.SBQQ__Contracted__c = true;
        update testData.order;
    }

    
     @IsTest
    static void autoRenewContractUpdate() {
        
        // Create RSA User
        User rsaUser = [SELECT Id, Email FROM User WHERE Email != null LIMIT 1];
        rsaUser.Email = 'rsa_user@valpak.com';
        update rsaUser;
         Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];
        
        franchise.ZVP_Regional_Sales_Associate__c = rsaUser.Id;
        update franchise;
        
        Contract contract = [Select id,Status,EndDate, ZVP_Auto_Renew__c, ZVP_Number_of_Bundles__c,
                   SBQQ__RenewalQuoted__c, ZVP_Renewal_Option__c from Contract limit 1 ];
        contract.ZVP_Auto_Renew__c = True;
        contract.ZVP_Number_of_Bundles__c = 2;
        contract.ZVP_Renewal_Option__c = 'Renew without Distribution';
        contract.ZVP_Auto_Renewal_Date__c = Date.today().addDays(60); 
        contract.ZVP_Auto_Renew_Reminder_Sent__c = false;
        update contract;
        Set<Id> CIds = New Set<Id>();
        CIds.add(contract.id);
        Datetime lrun = System.now() - 10000;
        
        system.debug('contract from bkgjobContractAutoRenewStartBatchTest:' + contract);
        //List<Order> orders = [SELECT Id, ZVP_Contract__c FROM Order];
        ZVP_Background_Job__c bkg1 = new ZVP_Background_Job__c (
            Background_Job_Key__c  = 'RunJobNTA_Summary',
            ZVP_Apex_Class_Name__c = 'bkgjob_JobNTA_Summary',
            ZVP_Active__c = true,
            zvp_job_type__c = 'Batch',
            ZVP_Frequency__c = 'Minutes' ,
            ZVP_Minutes_Frequency__c = 5,
            ZVP_Last_Run__c =  system.now(),
            ZVP_Last_Run_Data_Processed__c = lrun,
            ZVP_Start_Date__c = Date.today(),
            ZVP_End_Date__c = Date.Today(),
            ZVP_Batch_Size__c   = 200,
            ZVP_Select_Rows_Limit__c = 1000,
            ZVP_Records_per_Queue__c = 100     
            );
        insert bkg1;
        bkgjob_OrderProduct_Summary.OrderProduct_Summary(CIds);
        
 // Make sure there is at least one OPS record with a deadline
        List<ZVP_Order_Product_Summary__c> summaries = [
            SELECT Id, ZVP_Contract__c,
            ZVP_Quantity__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Earliest_Order_Deadline__c
            FROM ZVP_Order_Product_Summary__c
            WHERE ZVP_Contract__c = :contract.Id
        ];
        System.debug('Order Product Summry'+summaries);
        if (summaries.isEmpty()) {
            // Create a dummy OPS if job didn’t create one
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c(
                ZVP_Contract__c = contract.Id,
                ZVP_Quantity__c = 1
            );
            insert ops;
        } else {
            // quantity and deadline for the batch to pick up
            for (ZVP_Order_Product_Summary__c ops : summaries) {
                ops.ZVP_Quantity__c = 1;
            
            }
            update summaries;
        }
        
        Test.startTest();
   
        bkgjobContractAutoRenewStartBatch batch1 = new bkgjobContractAutoRenewStartBatch();
        Database.executeBatch(batch1,50); 
       
   
        bkgjobContractAutoRenewStartBatch batch2 = new bkgjobContractAutoRenewStartBatch(2);
        Database.executeBatch(batch2,50); 
        Test.stopTest();
        
    }
    
    @IsTest
static void coverFinishReminderEmailBlock() {
    User rsaUser = [SELECT Id, Email FROM User WHERE Email != null LIMIT 1];

    Account franchise = [SELECT Id FROM Account WHERE Type = 'Franchise' LIMIT 1];
    franchise.ZVP_Regional_Sales_Associate__c = rsaUser.Id;
    update franchise;

    Contract c = [
        SELECT Id, AccountId
        FROM Contract
        LIMIT 1
    ];

    Account contractAccount = [
        SELECT Id, ZVP_Franchise__c
        FROM Account
        WHERE Id = :c.AccountId
    ];

    contractAccount.ZVP_Franchise__c = franchise.Id;
    contractAccount.ZVP_External_ID__c = 'TEST123';
    update contractAccount;

    c.ZVP_Auto_Renew__c = true;
    c.ZVP_Auto_Renewal_Date__c = Date.today().addDays(60);
    c.ZVP_Auto_Renew_Reminder_Sent__c = false;
    c.ZVP_Number_of_Bundles__c = 2;
    c.SBQQ__RenewalQuoted__c = false;
    c.ZVP_Renewal_Option__c = 'Renew without Distribution';
    update c;

    Test.startTest();
    bkgjobContractAutoRenewStartBatch batchObj =
        new bkgjobContractAutoRenewStartBatch(2);

    batchObj.finish(null);
    Test.stopTest();

    Contract updatedContract = [
        SELECT ZVP_Auto_Renew_Reminder_Sent__c
        FROM Contract
        WHERE Id = :c.Id
    ];

    System.assertEquals(
        true,
        updatedContract.ZVP_Auto_Renew_Reminder_Sent__c,
        'Reminder sent checkbox should be updated'
    );
}
}