@isTest
public class DebitNoteTriggerHandlerTest {
/* -----------------------------------------------------------------------------------------  

* Author: Jessi Waldon  

* Created: 2019  

* Purpose: To Test the Debit Note Trigger Handler  

* Change Log:  

*  

*   
*  
-----------------------------------------------------------------------------------------  


*/  

    @TestSetup
    static void setup() {
		CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        List<product2> p = new list<product2>([select id from product2 limit 1]);
        
        //Valpak__c vpc = new Valpak__c();
        //vpc = CPQ_TestUtils.createValpakCustomSettings();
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
        vpc.ZVP_No_Revenue_Adjustment__c = p[0].id;
        update vpc; 
        
        //CPQ_TestUtils.createAccount(CPQ_TestUtils.createFranchiseAccount(True), True);
        
        /*Account a = new Account (Name = 'TestFranchise', Type = 'Franchise');
        insert a;
        Account b = new Account (Name = 'Test', ZVP_Franchise__c = a.Id, Type = 'Client');
        insert b;*/
        }
     //Creating a Debit Note and assigning it an Adjustment Type (Done for each adjustment type) 
    //and Debit Note Date and Amount. Then testing to make sure a Debit Note Line is created. 
    @IsTest public static void testDebitNoteLineCreation() {
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'NSF Remove Payment', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d;
        List<blng__debitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d.Id ];
       System.Assert(debitNoteLines.size()==1);
        
        }//End of Test One
   
    @Istest
    public static void testDebitNoteLineCreation2(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d1 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Refunds - Payment', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d1;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d1.Id ];
       System.Assert(debitNoteLines.size()==1);
        
        }//End of Test Two
    	
   		@Istest
    	public static void testDebitNoteLineCreation3(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d2 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Misc Debit', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d2;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d2.Id ];
       System.Assert(debitNoteLines.size()==1);
    	}//End of Test Three 
     
      @Istest
      public static void testDebitNoteLineCreation4(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d4 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Remove Payment', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d4;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d4.Id ];
       System.Assert(debitNoteLines.size()==1);
    }//End of Test Four
    
      @Istest
      public static void testDebitNoteLineCreation5(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d5 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Go-Live Balance Increase', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d5;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d5.Id ];
       System.Assert(debitNoteLines.size()==1);
    }//End of Test Five
      
      @Istest
    	public static void testDebitNoteLineCreation6(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d6 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Finance Charge (DB)', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d6;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__DebitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d6.Id ];
       System.Assert(debitNoteLines.size()==1);
    }//End of Test Six
    
    /*  @Istest
    	public static void testDebitNoteLineCreation7(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d6 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'VBC Debit', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d6;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__DebitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d6.Id ];
       System.Assert(debitNoteLines.size()==1);
    }//End of Test Seven*/
    
      @Istest
    	static void testDebitNoteLineCreation8(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d7 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Sales Price Increase', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d7;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__DebitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d7.Id ];
       System.Assert(debitNoteLines.size()==1);
    }//End of Test Eight 

      @Istest
   	 public static void testDebitNoteLineCreation9(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d8 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Collection Agency Fee Added', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d8;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__DebitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d8.Id ];
       System.Assert(debitNoteLines.size()==1);
    }//End of Test Nine
    
      @Istest
    public static void testDebitNoteLineCreation10(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d9 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Bad Debt Collection', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d9;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d9.Id ];
        System.Assert(debitNoteLines.size()==1);
    }//End of Test Ten 
   
  /*  @Istest  
    public static void testDebitNoteLineCreation11(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c d10 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Exchange Rate - Increase Amount Received', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d10;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__debitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d10.Id ];
        System.Assert(debitNoteLines.size()==1);
    }//End of Test Eleven */
  
  /*  @Istest  
    public static void testDebitNoteLineCreation12(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
       blng__debitNote__c d11 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Intercompany Credit', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d11;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__DebitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d11.Id ];
         System.Assert(debitNoteLines.size()==1);
    }//End of Test Twelve */
    
    @Istest  
    public static void testDebitNoteLineCreation13(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
       blng__debitNote__c d12 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Sales Tax Increase', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert d12;
        List<blng__DebitNoteLine__c> debitNoteLines = [SELECT Id, blng__debitNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__DebitNoteLine__c 
                                                         WHERE blng__debitNote__c = :d12.Id ];
         System.Assert(debitNoteLines.size()==1);
    }//End of Test Thirteen 
   
    @Istest
    public static void testDebitNoteLineUpdate() {
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__debitNote__c c = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'NSF Remove Payment', 
        	blng__DebitNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c;
        c.ZVP_Amount__c = 6.00;
        c.ZVP_Debit_Adjustment_Type__c = 'Go-Live Balance Increase';
        
        update c;
        
    }//End of Second Test
    
    @Istest
    public static void testDebitNoteBackdate(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id, ZVP_Franchise__r.ZVP_Legal_Entity__r.Id FROM Account WHERE Type = 'Client' LIMIT 1];
       // system.debug('EMB legal entity' + acct.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id);
        
        blng__debitNote__c c2 = new blng__debitNote__c (
            ZVP_Debit_Adjustment_Type__c = 'Bad Debt Collection', 
        	blng__DebitNoteDate__c = System.Today()-5,
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        
        try{
        	insert c2;
        }
        catch(exception e){
       		//test can't handle creating legal entity, finance books, finance period, etc test data set up.  Therefore will still hit error as not finding open period.
        	System.Assert(e.getMessage().contains('Finance Period is closed for this date.'));
        }
    }
}//End Class