@isTest
public class CreditNoteTriggerHandlerTest {
    
/* -----------------------------------------------------------------------------------------  

* Author: Jessi Waldon  

* Created: 2019  

* Purpose: To Test the Credit Note Trigger Handler  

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
        vpc.ZVP_No_Revenue_Adjustment__c  = p[0].id;
        update vpc; 
        
        //CPQ_TestUtils.createAccount(CPQ_TestUtils.createFranchiseAccount(True), True);
        
        /*Account a = new Account (Name = 'TestFranchise', Type = 'Franchise');
        insert a;
        Account b = new Account (Name = 'Test', ZVP_Franchise__c = a.Id, Type = 'Client');
        insert b;*/
        }
     //Creating a Credit Note and assigning it an Adjustment Type (Done for each adjustment type) 
    //and Credit Note Date and Amount. Then testing to make sure a Credit Note Line is created.
    @IsTest
    public static void testCreditNoteLineCreation() {
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Add Payment', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c.Id ];
       System.Assert(creditNoteLines.size()==1);
        
        }//End of Test One
   
    @Istest
    public static void testCreditNoteLineCreation2(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c1 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'NSF Add Payment', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c1;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c1.Id ];
       System.Assert(creditNoteLines.size()==1);
        
        }//End of Test Two
    	
   		@Istest
    	public static void testCreditNoteLineCreation3(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c2 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Bad Debt Write-Off', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c2;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c2.Id ];
       System.Assert(creditNoteLines.size()==1);
    	}//End of Test Three 
     
     /* @Istest
      public static void testCreditNoteLineCreation4(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c3 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Exchange Rate - Reduce Amount Received', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c3;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c3.Id ];
       System.Assert(creditNoteLines.size()==1);
    }//End of Test Four*/
    
     /* @Istest
      public static void testCreditNoteLineCreation5(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c4 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Intercompany Credit', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c4;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c4.Id ];
       System.Assert(creditNoteLines.size()==1);
    }//End of Test Five*/
      
      @Istest
    	public static void testCreditNoteLineCreation6(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c5 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Misc Credit', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c5;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c5.Id ];
       System.Assert(creditNoteLines.size()==1);
    }//End of Test Six
    
      @Istest
    	public static void testCreditNoteLineCreation7(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c6 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Barter/Direct Trade', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c6;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c6.Id ];
       System.Assert(creditNoteLines.size()==1);
    }//End of Test Seven
    
     /* @Istest
    	static void testCreditNoteLineCreation8(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c7 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Coupon/Discount', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c7;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c7.Id ];
       System.Assert(creditNoteLines.size()==1);
    }//End of Test Eight */

      @Istest
   	 public static void testCreditNoteLineCreation9(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c8 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Sales Price Decrease', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c8;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c8.Id ];
       System.Assert(creditNoteLines.size()==1);
    }//End of Test Nine
    
    /*  @Istest
    public static void testCreditNoteLineCreation10(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c9 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Refunds - Invoice', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c9;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c9.Id ];
        System.Assert(creditNoteLines.size()==1);
    }//End of Test Ten */
   
    @Istest  
    public static void testCreditNoteLineCreation11(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c10 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Go-Live Balance Reduction', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c10;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c10.Id ];
        System.Assert(creditNoteLines.size()==1);
    }//End of Test Eleven 
  
    @Istest  
    public static void testCreditNoteLineCreation12(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
       blng__creditNote__c c11 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Collection Agency Fee Removed', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c11;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c11.Id ];
         System.Assert(creditNoteLines.size()==1);
    }//End of Test Twelve 
    
    @Istest  
    public static void testCreditNoteLineCreation13(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
       blng__creditNote__c c12 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Sales Tax Decrease', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        insert c12;
        List<blng__CreditNoteLine__c> creditNoteLines = [SELECT Id, blng__creditNote__c, blng__Product__c, blng__Subtotal__c FROM  blng__CreditNoteLine__c 
                                                         WHERE blng__creditNote__c = :c12.Id ];
         System.Assert(creditNoteLines.size()==1);
    }//End of Test Thirteen 
   
    @Istest
    public static void testCreditNoteLineUpdate() {
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id FROM Account WHERE Type = 'Client' LIMIT 1];
        blng__creditNote__c c = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Add Payment', 
        	blng__CreditNoteDate__c = System.Today(),
        	ZVP_Amount__c = 5.00,
        	blng__Account__c = acct.Id);
        Test.startTest();
        insert c;
        Test.stopTest();
        c.ZVP_Amount__c = 6.00;
        c.ZVP_Credit_Adjustment_Type__c = 'Barter/Direct Trade';
        
        update c;
        
    }//End of Second Test
    
    @Istest
    public static void testCreditNoteBackdate(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id, ZVP_Franchise__r.ZVP_Legal_Entity__r.Id FROM Account WHERE Type = 'Client' LIMIT 1];
      //  system.debug('EMB legal entity' + acct.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id);
        
        blng__creditNote__c c2 = new blng__creditNote__c (
            ZVP_Credit_Adjustment_Type__c = 'Bad Debt Write-Off', 
        	blng__CreditNoteDate__c = System.Today()-5,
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