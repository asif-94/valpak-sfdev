@isTest
public class CommissionComponentTriggerHandlerTest {
    
    @TestSetup
    static void setup() {
        Test.startTest();
		
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        ZVP_UserStaff__c userStaff = testData.zVPUserStaff;
        testData.createQuoteData();

        //Account f = TestFactory.CreateFranchiseAccount('9000');

        //f.ZVP_Franchise_Using_Billing__c =  true;
        //update f;
        Test.stopTest();
    }
    @IsTest
    static void test_compcalcUpdate1() {

        List<ZVP_Commission_Component__c> plans = [select ZVP_Account_Control__c,  ZVP_Account__c , ZVP_User_Staff__c , ZVP_Commission_Percentage__c, 
        ZVP_Commission_Group__c , ZVP_Plan_Type__c, 
        ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Effective_End_Date__c 
        from ZVP_Commission_Component__c
            where ZVP_Commission_Group__c = 'Valpak Local' and ZVP_Plan_Type__c = 'Flat Sale' and ZVP_Account__c <> null
                                                ];
        Test.startTest();
        for ( ZVP_Commission_Component__c cc: plans){
            cc.ZVP_Commission_Percentage__c = 5.5;
        }
        update plans;
        Test.stopTest();              
    }
@IsTest
    static void test_compcalcUpdate2() {
        delete [ select id from ZVP_Commission_Component__c];       // All Plans
        Account fran = [select id, Name, ZVP_Account_Control__c from account where type = 'Franchise' limit 1];
        Test.startTest();
        ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
        cc.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
        cc.ZVP_Account__c = fran.id;
        cc.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc.ZVP_Active__c = true;
        cc.ZVP_Start_Date__c = system.today().addDays(-10);
        cc.ZVP_Plan_Type__c = 'Flat Sale';
        cc.ZVP_Commission_Group__c = 'Valpak Local';
        cc.ZVP_Commission_Percentage__c = 5;
        insert cc;
        cc.ZVP_Commission_Percentage__c = 10;
        cc.ZVP_End_Date__c = date.today();
        update cc;

        ZVP_Commission_Component__c cc2 = new ZVP_Commission_Component__c();
        cc2.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
        cc2.ZVP_Account__c = fran.id;
        cc2.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc2.ZVP_Active__c = true;
        cc2.ZVP_Start_Date__c = system.today().addDays(1);
        cc2.ZVP_Plan_Type__c = 'Flat Sale';
        cc2.ZVP_Commission_Group__c = 'Valpak Local';
        cc2.ZVP_Commission_Percentage__c = 9;
        insert cc2;

        Test.stopTest();   


    }
    
    @IsTest
    static void test_compcalcUpdate3BadData() {
        delete [ select id from ZVP_Commission_Component__c];       // All Plans
        Account fran = [select id, Name, ZVP_Account_Control__c from account where type = 'Franchise' limit 1];
        Test.startTest();
        ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
        cc.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
        cc.ZVP_Account__c = fran.id;
        cc.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc.ZVP_Active__c = true;
        cc.ZVP_Start_Date__c = system.today().addDays(-10);
        cc.ZVP_Plan_Type__c = 'Flat Sale';
        cc.ZVP_Commission_Group__c = 'Valpak Local';
        cc.ZVP_Commission_Percentage__c = 5;
        insert cc;
        cc.ZVP_End_Date__c = system.today().addDays(-1);
        update cc;
        cc.ZVP_Commission_Percentage__c = 8;
                
        try{
        	update cc;
        }catch(DmlException e){
            System.debug('The following exception has occurred: ' + e.getMessage());
        }

        ZVP_Commission_Component__c cc2 = new ZVP_Commission_Component__c();
        cc2.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
        cc2.ZVP_Account__c = fran.id;
        cc2.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc2.ZVP_Active__c = true;
        cc2.ZVP_Start_Date__c = system.today().addDays(-1);
        cc2.ZVP_Plan_Type__c = 'Flat Sale';
        cc2.ZVP_Commission_Group__c = 'Valpak Local';
        cc2.ZVP_Commission_Percentage__c = 9;
        
        try{
        	insert cc2;
        }catch(DmlException e){
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
        
        
        ZVP_Commission_Component__c cc3 = new ZVP_Commission_Component__c();
        cc3.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
        cc3.ZVP_Account__c = fran.id;
        cc3.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc3.ZVP_Active__c = true;
        cc3.ZVP_Start_Date__c = system.today().addDays(-1);
        cc3.ZVP_End_Date__c = system.today().addDays(-5);
        cc3.ZVP_Plan_Type__c = 'Flat Sale';
        cc3.ZVP_Commission_Group__c = 'Valpak Local';
        cc3.ZVP_Commission_Percentage__c = 9;
        
        try{
        	insert cc3;
        }catch(DmlException e){
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
        Test.stopTest();   

    }
     
    @IsTest
    static void test_ccplanchange() {
        Test.startTest();

        Id userstfid = [ select id from ZVP_UserStaff__c limit 1].id;

        ZVP_Compensation_Calculations__c ccalc = new ZVP_Compensation_Calculations__c();
        ccalc.ZVP_User_Staff__c = userstfid;
        ccalc.ZVP_Staff_Sales_Header__c = [select ZVP_Staff_Sales_Header__c 
                    from SBQQ__QuoteLine__c where ZVP_Staff_Sales_Header__c <> null limit 1]?.ZVP_Staff_Sales_Header__c;
        ccalc.ZVP_Compensation_Status__c = 'Draft';
        ccalc.ZVP_Compensation_Type__c = 'Sales';
    
        ccalc.ZVP_Calculated_Compensation_Amount__c = 100.00;
        ccalc.ZVP_Compensation_Date__c = system.today();
        ccalc.RecordTypeId = Util.getRecordType('ZVP_System_Comp_Calculation') ;
        
        insert ccalc;
    
        List<ZVP_Compensation_Calculations__c> ccalcs = [ select id, ZVP_Staff_Sales_Header__c, ZVP_User_Staff__c
            from ZVP_Compensation_Calculations__c];
        System.debug('ccalcs:' + ccalcs);

        
        List<ZVP_Commission_Component__c> plans = [select ZVP_Account_Control__c,  ZVP_Account__c , ZVP_User_Staff__c , ZVP_Commission_Percentage__c, 
        ZVP_Commission_Group__c , ZVP_Plan_Type__c, 
        ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Effective_End_Date__c 
        from ZVP_Commission_Component__c
            where ZVP_Account__c = null
            and ZVP_Plan_Type__c = 'Flat Sale' 
            and ZVP_User_Staff__c = :userstfid ];
    
        for ( ZVP_Commission_Component__c cc: plans){
            cc.ZVP_Commission_Percentage__c = 5.5;
        }
        update plans;
                

        Test.stopTest();
    }
    
    @IsTest
    static void test_compcalcUpdateSkip() {
        delete [ select id from ZVP_Commission_Component__c];       // All Plans
        Account fran = [select id, Name, ZVP_Account_Control__c from account where type = 'Franchise' limit 1];
        Test.startTest();
        ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
        cc.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
        cc.ZVP_Account__c = fran.id;
        cc.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc.ZVP_Active__c = true;
        cc.ZVP_Start_Date__c = system.today().addDays(-10);
        cc.ZVP_Plan_Type__c = 'Flat Sale';
        cc.ZVP_Commission_Group__c = 'Valpak Local';
        cc.ZVP_Commission_Percentage__c = 5;
        insert cc;
        
        cc.ZVP_Commission_Percentage__c = 10;
        cc.ZVP_Skip_Recalc__c = TRUE;
        update cc;


        Test.stopTest();   


    }
    
        @IsTest
    static void test_compcalcUpdate1User() {

        ZVP_UserStaff__c userstf = [ select id, ZVP_User__c from ZVP_UserStaff__c limit 1];
        
        Account fran = [select id, Name, ZVP_Account_Control__c from account where type = 'Franchise' limit 1];
        Test.startTest();
        ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
        cc.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
   
        cc.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc.ZVP_Active__c = true;
        cc.ZVP_Start_Date__c = system.today().addDays(-10);
        cc.ZVP_Plan_Type__c = 'Flat Sale';
        cc.ZVP_Commission_Group__c = 'Valpak Local';
        cc.ZVP_Commission_Percentage__c = 5;
        cc.ZVP_User__c = userstf.ZVP_User__c;
        cc.ZVP_User_Staff__c = userstf.Id;
        insert cc;
        
        
        List<ZVP_Commission_Component__c> plans = [select ZVP_Account_Control__c,  ZVP_Account__c , ZVP_User_Staff__c ,ZVP_User_Staff__r.ZVP_User__c,  ZVP_Commission_Percentage__c, 
        ZVP_Commission_Group__c , ZVP_Plan_Type__c, 
        ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Effective_End_Date__c 
        from ZVP_Commission_Component__c
            where ZVP_Commission_Group__c = 'Valpak Local' and ZVP_Plan_Type__c = 'Flat Sale'  
                                                ];
        
        for ( ZVP_Commission_Component__c cc2: plans){
            cc2.ZVP_Commission_Percentage__c = 10;

        }
        update plans;
        
        ZVP_Commission_Component__c ccoverlap = plans[0].clone();
        insert ccoverlap;
        
        
        Test.stopTest();   
        
        
    }
    
        @IsTest
    static void test_compcalcUpdateUserGap() {

        ZVP_UserStaff__c userstf = [ select id, ZVP_User__c from ZVP_UserStaff__c limit 1];
        
        Account fran = [select id, Name, ZVP_Account_Control__c from account where type = 'Franchise' limit 1];
        Test.startTest();
        ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
        cc.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
   
        cc.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc.ZVP_Active__c = true;
        cc.ZVP_Start_Date__c = system.today().addDays(-10);
        cc.ZVP_End_Date__c = system.today();
        cc.ZVP_Plan_Type__c = 'Flat Sale';
        cc.ZVP_Commission_Group__c = 'Valpak Local';
        cc.ZVP_Commission_Percentage__c = 5;
        cc.ZVP_User__c = userstf.ZVP_User__c;

        insert cc;
        
        ZVP_Commission_Component__c cc2 = new ZVP_Commission_Component__c();
        cc2.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
   
        cc2.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc2.ZVP_Active__c = true;
        cc2.ZVP_Start_Date__c = system.today().addDays(10);
        cc2.ZVP_Plan_Type__c = 'Flat Sale';
        cc2.ZVP_Commission_Group__c = 'Valpak Local';
        cc2.ZVP_Commission_Percentage__c = 5;
        cc2.ZVP_User__c = userstf.ZVP_User__c;


        try{
        	insert cc2;
        }catch(DmlException e){
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
        
        Test.stopTest();   
        
        
    }
    
         @IsTest
    static void test_compcalcUpdateUserOverlap() {

        ZVP_UserStaff__c userstf = [ select id, ZVP_User__c from ZVP_UserStaff__c limit 1];
        
        Account fran = [select id, Name, ZVP_Account_Control__c from account where type = 'Franchise' limit 1];
        Test.startTest();
        ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
        cc.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
   
        cc.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc.ZVP_Active__c = true;
        cc.ZVP_Start_Date__c = system.today().addDays(-10);
        cc.ZVP_End_Date__c = system.today();
        cc.ZVP_Plan_Type__c = 'Flat Sale';
        cc.ZVP_Commission_Group__c = 'Valpak Local';
        cc.ZVP_Commission_Percentage__c = 5;
        cc.ZVP_User__c = userstf.ZVP_User__c;

        insert cc;
        
        ZVP_Commission_Component__c cc2 = new ZVP_Commission_Component__c();
        cc2.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
   
        cc2.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc2.ZVP_Active__c = true;
        cc2.ZVP_Start_Date__c = system.today().addDays(-5);
        cc2.ZVP_Plan_Type__c = 'Flat Sale';
        cc2.ZVP_Commission_Group__c = 'Valpak Local';
        cc2.ZVP_Commission_Percentage__c = 5;
        cc2.ZVP_User__c = userstf.ZVP_User__c;


        try{
        	insert cc2;
        }catch(DmlException e){
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
        
        Test.stopTest();   
        
        
    }
    
    
            @IsTest
    static void test_compcalcDelete() {

        Account fran = [select id, Name, ZVP_Account_Control__c from account where type = 'Franchise' limit 1];
        Test.startTest();
        ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
        cc.recordtypeid = Util.getRecordType('ZVP_Franchise_Template_Commission');
   
        cc.ZVP_Account_Control__c = fran.ZVP_Account_Control__c;
        cc.ZVP_Active__c = true;
        cc.ZVP_Start_Date__c = system.today().addDays(-10);
        cc.ZVP_Plan_Type__c = 'Flat Sale';
        cc.ZVP_Commission_Group__c = 'Valpak Local';
        cc.ZVP_Commission_Percentage__c = 5;
        insert cc;
        
   
        delete cc;
        Test.stopTest();              
    }
    
}