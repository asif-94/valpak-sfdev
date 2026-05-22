@IsTest
private class sfRest_NSOpportunityInterface_Test {
    @TestSetup
    static void setup() {

        System.runAs(new User(Id = UserInfo.getUserId())) { 
            User u1 = TestFactory.getUser(Util.c_NS_AE_Profile, true);
            User u2 = TestFactory.getUser(Util.c_NS_Manager_Profile, true);
        }
        Test.startTest();
        Account f1 = TestFactory.CreateFranchiseAccount('9999');
        

        Valpak__c   vpConfig;
        vpConfig = Valpak__c.getOrgDefaults() ;  
        vpConfig.Valpak_Server_URL__c = 'url Test';
        vpConfig.Web_Service_Username__c = 'vpo';
        vpConfig.Web_Service_Password__c = 'pwd';
        vpConfig.Web_Service_TimeOut__c = 999999;
        vpConfig.NS_Oppt_Interface_Start_Date__c = datetime.now();
        upsert vpConfig;

        Test.stopTest();
        
    }

    
static testMethod void NSOpptIntfTest() {



    Test.startTest();
            
    Account f1 = [select Id, Name from Account where type = 'Franchise' Limit 1];
    User u = [ Select Id, name, AccountId from User where IsActive = True
                                and Alias = 'SFINT'
                            Limit 1];
    User u1 = [ Select Id, name, AccountId from User where IsActive = True
                        and Profile_Name__c = :Util.c_NS_AE_Profile 
                        Limit 1];
    User u2 = [ Select Id, name, AccountId from User where IsActive = True
                        and Profile_Name__c = :Util.c_NS_Manager_Profile 
                        Limit 1];

    

    Account a1 = New Account();
        a1.Name = 'NS Sold to Cust1';
        a1.AccountNumber = '10001';
        a1.ZVP_External_ID__c = '00100001';
        a1.Type = 'Sold-to Party';
        a1.Description = 'This is Web Service Test Case 1';
        a1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
        a1.BillingStreet  = 'BS1';
        a1.BillingCity = 'BC1';
        a1.BillingState = 'Bsa';
        a1.BillingPostalCode = 'BPC1';
        a1.BillingCountry  = 'BCo';
        a1.ZVP_Acct_Sales_District__c = 'PROMO';
        a1.ZVP_Acct_Sales_Org_470__c = true;
        insert a1;
        System.debug('Account ID:' + a1.id);
        
    Account a2 = New Account();
        a2.Name = 'NS End Advt Cust1';
        a2.AccountNumber = '1002';
        a2.ZVP_External_ID__c = '00100002';
        a2.Type = 'End Advertiser';
        a2.Description = 'This is Web Service Test Case 2';
        a2.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
        a2.BillingStreet  = 'BS1';
        a2.BillingCity = 'BC1';
        a2.BillingState = 'Bsa';
        a2.BillingPostalCode = 'BPC1';
        a2.BillingCountry  = 'BCo';
        a2.ZVP_Acct_Sales_District__c = 'PROMO';
        a2.ZVP_Acct_Sales_Org_470__c = true;
        insert a2;
        System.debug('Account ID:' + a2.id);    
                
      Opportunity o1 = new Opportunity();
      o1.name  = 'Oppt Test 1';
      o1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Opportunity');
      o1.CloseDate = date.today();
      o1.AccountId = a1.id;
      o1.StageName = 'Prospecting';
      o1.Probability = 0;
      o1.CurrencyIsoCode = 'USD';
      o1.ZVP_Opp_Sales_Org__c = '470';
      insert o1;
      

// Add NS franchise Acc Account

        Account af = TestFactory.CreateFranchiseAccount('3061');
         

        ZVP_UserStaff__c aus = new ZVP_UserStaff__c();
        aus.ZVP_Account__c = af.id;
        aus.ZVP_User__c = u1.id;
        aus.Name = '777';
        insert aus;
        
        ZVP_UserStaff__c aus2 = new ZVP_UserStaff__c();
        aus2.ZVP_Account__c = af.id;
        aus2.ZVP_User__c = u2.id;
        aus2.Name = '444';
        insert aus2;        
                
// Add Oppt team Data        
        OpportunityTeamMember ot1 = new OpportunityTeamMember( 
                                    UserId = u1.id,
                                    Opportunityid = o1.id ,
                                    TeamMemberRole = 'Account Executive')   ;
        insert ot1;     
            
                                            
        OpportunityTeamMember ot2 = new OpportunityTeamMember( 
                                    UserId = u2.id,
                                    Opportunityid = o1.id,
                                    TeamMemberRole = 'Account Manager' )    ;
        insert ot2;
        
        
// Add Partners Data  
            
       Partner op1 = new Partner(
          OpportunityId = o1.Id,
          AccountToId = f1.Id,
         Role = 'Territory FEE Franchise');
        insert op1;
                          
        Partner op2 = new Partner(
          OpportunityId = o1.Id,
          AccountToId = a2.Id,
         Role = 'NS End Advertiser');
        insert op2;
 

       Partner op3 = new Partner(
          OpportunityId = o1.Id,
          AccountToId = f1.Id,
         Role = 'Referral Franchise');
        insert op3;

// First, set up test price book entries.
        // Insert a test product.
        Product2 prod = new Product2(Name = 'Cpn', 
            Family = 'Coupon' , CanUseQuantitySchedule = true,
                CanUseRevenueSchedule = true );
        insert prod;
        
        // Get standard price book ID.
        // This is available irrespective of the state of SeeAllData.
        Id pricebookId = Test.getStandardPricebookId();
        
        // 1. Insert a price book entry for the standard price book.
        // Standard price book entries require the standard price book ID we got earlier.
        PricebookEntry standardPrice = new PricebookEntry(
            Pricebook2Id = pricebookId, Product2Id = prod.Id,
            UnitPrice = 10000, IsActive = true);
        insert standardPrice;
        
        // Create a custom price book
        Pricebook2 customPB = new Pricebook2(
            Name= 'Valpak National Sales Product Price Book', 
            isActive=true);
        insert customPB;
        
        // 2. Insert a price book entry with a custom price.
        PricebookEntry customPrice = new PricebookEntry(
            Pricebook2Id = customPB.Id, Product2Id = prod.Id,
            UnitPrice = 12000, IsActive = true);
        insert customPrice;

// Add Oppt Line Item

            OpportunityLineItem o1L1 = new OpportunityLineItem(
                                                OpportunityId = o1.Id,
                                                Quantity=1, 
                                                ZVP_UoM__c = '/M',
                                                TotalPrice = 0,
                                                ZVP_Print_Price__c = 3,
                                                ZVP_Insert_Price__c = 2, 
                                                ZVP_On_Pak_Price__c = 1,
                                                ZVP_Selective_Targeting_Price__c = 0,
                                                PriceBookEntryId = [Select Id from PriceBookEntry p
                                                                                where p.CurrencyIsoCode  = 'USD'
                                                                                and isActive   = true
                                                                                and p.Pricebook2.Name = 'Valpak National Sales Product Price Book'
                                                                    LIMIT 1].Id);
            insert o1L1;

 // Add Oppt Sch Lines       
        OpportunityLineItemSchedule o1Lsc1 = new OpportunityLineItemSchedule( 
                                                OpportunityLineItemId = o1l1.id,
                                                ScheduleDate = date.today(),
                                                Quantity = 100,
                                                Revenue = 50,
                                                Type = 'Both');
        insert o1Lsc1;
        
        o1.StageName = 'Planning';
        o1.Probability = 15;
        update o1;

        system.debug('NS:' +  JSON.serialize(sfRest_NSOpportunityInterface.getOpportunityData() ));

        

    Test.StopTest();
        
    } // NS Oppt Intf Test    
 
    
static testMethod void NSOpptIntfTest2() {


Test.startTest();

    Account f1 = [select Id, Name from Account where type = 'Franchise' Limit 1];
    User u1 = [ Select Id, name, AccountId from User where IsActive = True
                and Profile_Name__c = :Util.c_NS_AE_Profile 
                Limit 1];
    User u2 = [ Select Id, name, AccountId from User where IsActive = True
                and Profile_Name__c = :Util.c_NS_Manager_Profile 
                Limit 1];

  // system.runAs(u) {

    Account a1 = New Account();
        a1.Name = 'NS Sold to Cust2';
        a1.AccountNumber = '10001';
        a1.ZVP_External_ID__c = '00100001';
        a1.Type = 'Sold-to Party';
        a1.Description = 'This is Web Service Test Case 1';
        a1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
        a1.BillingStreet  = 'BS1';
        a1.BillingCity = 'BC1';
        a1.BillingState = 'Bsa';
        a1.BillingPostalCode = 'BPC1';
        a1.BillingCountry  = 'BCo';
        a1.ZVP_Acct_Sales_District__c = 'PROMO';
        a1.ZVP_Acct_Sales_Org_470__c = true;
        a1.ZVP_Broker_Fee__c = 1;
        a1.ZVP_Misc_Fee__c = 2;
        a1.ZVP_Referral_Fee__c = 3;
        a1.ZVP_Misc_Fee_Amount_1000__c = 100;
        a1.ZVP_Broker_Fee_Amount_1000__c = 333.33;
        a1.ZVP_Referral_ID__c = '1234';
        a1.ZVP_Broker_Fee_ID__c = '12345';
        insert a1;
        System.debug('Account ID2:' + a1.id);
     
    Account a2 = New Account();
        a2.Name = 'NS End Advt Cust2';
        a2.AccountNumber = '1002';
        a2.ZVP_External_ID__c = '00100002';
        a2.Type = 'End Advertiser';
        a2.Description = 'This is Web Service Test Case 2';
        a2.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Business_Account');
        a2.BillingStreet  = 'BS1';
        a2.BillingCity = 'BC1';
        a2.BillingState = 'Bsa';
        a2.BillingPostalCode = 'BPC1';
        a2.BillingCountry  = 'BCo';
        a2.ZVP_Acct_Sales_District__c = 'PROMO';
        a2.ZVP_Acct_Sales_Org_470__c = true;
        insert a2;
        System.debug('End Adv ID2:' + a2.id);    
          
      Opportunity o1 = new Opportunity();
      o1.name  = 'Oppt Test 2';
      o1.RecordTypeId = Util.getRecordType('ZVP_National_Sales_Opportunity');
      o1.CloseDate = date.today();
      o1.AccountId = a1.id;     // Sold-to
      o1.StageName = 'Prospecting';
      o1.Probability = 0;
      o1.CurrencyIsoCode = 'USD';
      o1.ZVP_Opp_Sales_Org__c = '470';
      insert o1;
      system.debug('Oppt    ID2:' + o1.id);
 
        
// Add Partners Data  
                  
        Partner opp = new Partner(opportunityID = o1.Id,
          AccountToId = a2.Id,              // End Advt
         Role = 'NS End Advertiser');
        insert opp;
        
 
 
        Account af = TestFactory.CreateFranchiseAccount('3061');
        

                         
        ZVP_UserStaff__c aus = new ZVP_UserStaff__c();
        aus.ZVP_Account__c = af.id;
        aus.ZVP_User__c = u1.id;
        aus.Name = '777';
        insert aus;
        
        ZVP_UserStaff__c aus2 = new ZVP_UserStaff__c();
        aus2.ZVP_Account__c = af.id;
        aus2.ZVP_User__c = u2.id;
        aus2.Name = '444';
        insert aus2;        

                
// Add Oppt team Data        
        OpportunityTeamMember ot1 = new OpportunityTeamMember( 
                                    UserId = u1.id,
                                    Opportunityid = o1.id ,
                                    TeamMemberRole = 'Account Executive')   ;
        insert ot1;     
            
                                            
        OpportunityTeamMember ot2 = new OpportunityTeamMember( 
                                    UserId = u2.id,
                                    Opportunityid = o1.id,
                                    TeamMemberRole = 'Account Manager' )    ;
        insert ot2;
        

// Add Oppt Line Item


// First, set up test price book entries.
        // Insert a test product.
        Product2 prod = new Product2(Name = 'Cpn', 
            Family = 'Coupon' , CanUseQuantitySchedule = true,
                CanUseRevenueSchedule = true );
        insert prod;
        
        // Get standard price book ID.
        // This is available irrespective of the state of SeeAllData.
        Id pricebookId = Test.getStandardPricebookId();
        
        // 1. Insert a price book entry for the standard price book.
        // Standard price book entries require the standard price book ID we got earlier.
        PricebookEntry standardPrice = new PricebookEntry(
            Pricebook2Id = pricebookId, Product2Id = prod.Id,
            UnitPrice = 10000, IsActive = true);
        insert standardPrice;
        
        // Create a custom price book
        Pricebook2 customPB = new Pricebook2(
            Name= 'Valpak National Sales Product Price Book', 
            isActive=true);
        insert customPB;
        
        // 2. Insert a price book entry with a custom price.
        PricebookEntry customPrice = new PricebookEntry(
            Pricebook2Id = customPB.Id, Product2Id = prod.Id,
            UnitPrice = 12000, IsActive = true);
        insert customPrice;


            OpportunityLineItem o1L1 = new OpportunityLineItem(
                                                OpportunityId = o1.Id,
                                                Quantity=1, 
                                                ZVP_UoM__c = '/M',
                                                TotalPrice = 0,
                                                ZVP_Print_Price__c = 3,
                                                ZVP_Insert_Price__c = 2,
                                                ZVP_On_Pak_Price__c = 1, 
                                                ZVP_Selective_Targeting_Price__c = 1,
                                                PriceBookEntryId = [Select Id from PriceBookEntry p
                                                                                where p.CurrencyIsoCode  = 'USD'
                                                                                and isActive   = true
                                                                                and p.Pricebook2.Name = 'Valpak National Sales Product Price Book'
                                                    LIMIT 1].Id);
            insert o1L1;

 // Add Oppt Sch Lines       
    OpportunityLineItemSchedule o1Lsc1 = new OpportunityLineItemSchedule( 
                                                OpportunityLineItemId = o1l1.id,
                                                ScheduleDate = date.today(),
                                                Quantity = 100,
                                                Revenue = 50,
                                                Type = 'Both');
        insert o1Lsc1;
    
        o1.StageName = 'Planning';
        o1.Probability = 15;
        update o1;

        system.debug('NS:' +  JSON.serialize(sfRest_NSOpportunityInterface.getOpportunityData() ));



    Test.StopTest();
        
    } // NS Oppt Intf Test   

    
    public static testMethod void test1(){

        Test.startTest();

        Test.StopTest();
    }

}