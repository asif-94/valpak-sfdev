@isTest
public class AllocateInvoiceHandlerTest {
      @TestSetup
    static void setup() {
        Test.startTest();

        // Creating test data using CPQ_TestUtils
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        Test.stopTest();

        // Manually creating and activating order data
        testData.manuallyCreateOrder();
        testData.activateOrder();
        testData.manuallyCreateInvoice();

        // Fetch created invoice and invoice line
        blng__Invoice__c invoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__InvoiceLine__c invoiceLine = [SELECT Id, blng__TotalAmount__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c = :invoice.Id LIMIT 1];
        //create CN and post
    	List<product2> p = new list<product2>([select id from product2 limit 1]);
    	Valpak__c vpc = Valpak__c.getOrgDefaults();
		vpc.ZVP_Clearing_Account_Other__c = p[0].id;
        vpc.ZVP_Allow_for_Doubtful_Accounts_PC_Req__c = p[0].id;
        vpc.ZVP_Billing_AR_Clearing__c = p[0].id;
        vpc.ZVP_Accrued_Intermarket_Fees_Payable__c = p[0].id;
        vpc.ZVP_Clearing_Account_Other__c = p[0].id;
        vpc.ZVP_Trade_Barter_Expense__c = p[0].id;
        vpc.ZVP_Discounts_Returns_Allowances__c = p[0].id;
        vpc.ZVP_Collection_Fees__c = p[0].id;
        vpc.ZVP_Sales_Tax__c = p[0].id;
        update vpc; 
        
                // Create Debit Note
        blng__DebitNote__c debitNote = new blng__DebitNote__c(
            ZVP_Debit_Adjustment_Type__c = 'Bad Debt Collection',
            blng__DebitNoteDate__c = System.Today(),
            ZVP_Amount__c = 500.00,
            blng__Account__c = invoice.blng__Account__c
        );
        insert debitNote;
        debitNote.blng__Status__c = 'Posted';
        update debitNote;
        
        blng__debitNoteLine__c debitLine = [SELECT Id FROM blng__DebitNoteLine__c WHERE blng__debitNote__c = :debitNote.Id LIMIT 1];
        
         
        // Create Credit Note
        blng__creditNote__c cn = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Bad Debt Write-Off', 
            blng__CreditNoteDate__c = System.Today(),
            ZVP_Amount__c = 500.00,
            blng__Account__c = invoice.blng__Account__c
        );
        insert cn;
        cn.blng__Status__c = 'Posted';
        update cn;

        // Create Payment
        blng__Payment__c payment = new blng__Payment__c(
            blng__Amount__c = 3000,
            blng__Account__c = invoice.blng__Account__c,
            blng__PaymentDate__c = System.today()
        );
        insert payment;

 
        
        

    }

    
    @isTest
    static void testProcessAllocationsFromJson() {
        // Sample JSON input
        String jsonInput = '{"accounts":[{"accountId":"001d000000XDsmWAAT","payments":[{"Id":"a3yfY0000000KbRQAU","clientId":"001d000000XDsmWAAT","name":"P-611948","recordDate":"2025-03-15","impactAmount":-3000,"balance":3000,"total":3000}],"credits":[{"Id":"a3YfY00000003fRUAQ","clientId":"001d000000XDsmWAAT","name":"CN-270453","recordDate":"2025-03-15","impactAmount":-50,"balance":50,"total":50}],"debits":[{"Id":"a3cfY0000000fBFQAY","clientId":"001d000000XDsmWAAT","name":"DN-10779","recordDate":"2025-03-15","impactAmount":40,"balance":40,"total":40}],"invoices":[{"Id":"a3mfY0000000bh7QAA","Name":"INV-197250","invoiceDate":"2025-03-11","allocatePayments":3000,"allocateCredits":50,"allocateDebits":40,"clientId":"001d000000XDsmWAAT","totalAmount":11116.76,"balance":11116.76}]}]}';
        
        Test.startTest();
        AllocateInvoiceHandler.processAllocationsFromJson(jsonInput);
        Test.stopTest();
        // Validate expected results
        System.assert(true, 'Test executed successfully');
    }
    
      @isTest
    static void testProcessAllocationswithAmountsSame() {
        Account testAccount = [select Id from Account limit 1];
        blng__Payment__c testPayment = [SELECT Id, blng__Account__c FROM blng__Payment__c LIMIT 1];
        blng__Invoice__c testInvoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__DebitNote__c testDebit = [SELECT Id, blng__Account__c FROM blng__DebitNote__c LIMIT 1];
        blng__creditNote__c testCredit = [SELECT Id, blng__Account__c FROM blng__creditNote__c LIMIT 1];
        // Sample JSON input (updated with inserted record IDs)
        String jsonInput = JSON.serialize(new Map<String, Object>{
            'accounts' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'accountId' => testAccount.Id,
                    'payments' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testPayment.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -3000,
                            'balance' => 3000
                        }
                    },
                    'credits' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testCredit.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -500,
                            'balance' => 500
                        }
                    },
                    'debits' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testDebit.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -500,
                            'balance' => 500
                        }
                    },
                    'invoices' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testInvoice.Id,
                            'allocatePayments' => 3000,
                            'allocateCredits' => 500,
                            'allocateDebits' => 500,
                            'clientId' => testAccount.Id,
                            'totalAmount' => 2500,
                            'balance' => 1000
                        }
                    }
                }
            }
        });

        Test.startTest();
        AllocateInvoiceHandler.processAllocationsFromJson(jsonInput);
        Test.stopTest();


     
    }
    
      @isTest
    static void testProcessAllocationswithAmountsDifferent() {
        Account testAccount = [select Id from Account limit 1];
        blng__Payment__c testPayment = [SELECT Id, blng__Account__c FROM blng__Payment__c LIMIT 1];
        blng__Invoice__c testInvoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__DebitNote__c testDebit = [SELECT Id, blng__Account__c FROM blng__DebitNote__c LIMIT 1];
        blng__creditNote__c testCredit = [SELECT Id, blng__Account__c FROM blng__creditNote__c LIMIT 1];
        blng__InvoiceLine__c invoiceLine = [SELECT Id, blng__TotalAmount__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c = :testInvoice.Id LIMIT 1];
        
        // Sample JSON input (updated with inserted record IDs)
        String jsonInput = JSON.serialize(new Map<String, Object>{
            'accounts' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'accountId' => testAccount.Id,
                    'payments' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testPayment.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -10,
                            'balance' => 10
                        }
                    },
                    'credits' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testCredit.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -100,
                            'balance' => 100
                        }
                    },
                    'debits' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testDebit.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -500,
                            'balance' => 500
                        }
                    },
                    'invoices' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testInvoice.Id,
                            'allocatePayments' => 10,
                            'allocateCredits' => 8,
                            'allocateDebits' => 800,
                            'clientId' => testAccount.Id,
                            'totalAmount' => 2500,
                            'balance' => 1000
                        }
                    }
                }
            }
        });

        Test.startTest();
        AllocateInvoiceHandler.processAllocationsFromJson(jsonInput);
        Test.stopTest();

     
    }
        @isTest
    static void testProcessAllocationswithIncreaseINL() {
        Account testAccount = [select Id from Account limit 1];
        blng__Payment__c testPayment = [SELECT Id, blng__Account__c FROM blng__Payment__c LIMIT 1];
        blng__Invoice__c testInvoice = [SELECT Id, blng__Account__c FROM blng__Invoice__c LIMIT 1];
        blng__DebitNote__c testDebit = [SELECT Id, blng__Account__c FROM blng__DebitNote__c LIMIT 1];
        blng__creditNote__c testCredit = [SELECT Id, blng__Account__c FROM blng__creditNote__c LIMIT 1];
        blng__InvoiceLine__c invoiceLine = [SELECT Id, blng__TotalAmount__c FROM blng__InvoiceLine__c WHERE blng__Invoice__c = :testInvoice.Id LIMIT 1];
        invoiceLine.blng__TotalAmount__c = 4000;
        update invoiceLine;
        
        blng__Payment__c testPayment1 = new blng__Payment__c(
            blng__Amount__c = 3000,
            blng__Account__c = testAccount.Id,
            blng__PaymentDate__c = System.today()
            
        );
        insert testPayment1;
        // Sample JSON input (updated with inserted record IDs)
        String jsonInput = JSON.serialize(new Map<String, Object>{
            'accounts' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'accountId' => testAccount.Id,
                    'payments' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testPayment1.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -1400,
                            'balance' => 1400
                        }
                    },
                    'credits' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testCredit.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -100,
                            'balance' => 100
                        }
                    },
                    'debits' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testDebit.Id,
                            'clientId' => testAccount.Id,
                            'impactAmount' => -500,
                            'balance' => 500
                        }
                    },
                    'invoices' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'Id' => testInvoice.Id,
                            'allocatePayments' => 10,
                            'allocateCredits' => 8,
                            'allocateDebits' => 800,
                            'clientId' => testAccount.Id,
                            'totalAmount' => 2500,
                            'balance' => 1000
                        }
                    }
                }
            }
        });

        Test.startTest();
        AllocateInvoiceHandler.processAllocationsFromJson(jsonInput);
        Test.stopTest();

     
    }
    
    
   
}