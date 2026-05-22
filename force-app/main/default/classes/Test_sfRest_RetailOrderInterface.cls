@isTest
private class Test_sfRest_RetailOrderInterface {

Public Static Account f1 = TestFactory.CreateFranchiseAccount('9999');
Public Static Account c1 = TestFactory.CreateFranchiseProspectAccount(f1, true);

    static testMethod void myUnitTest1() {
       
      List<sfRest_RetailOrderInterface.ROOrderChgs> osin = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      List<sfRest_RetailOrderInterface.ROOrderChgs> osout = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      
      sfRest_RetailOrderInterface.ROOrderChgs os = new sfRest_RetailOrderInterface.ROOrderChgs();
      
      c1.type = 'Client';
      c1.zvp_external_ID__c = '999901234';
      update c1;

      os.FranchiseClientID = c1.zvp_external_ID__c;
      os.RetailOrderID = 800001;
      os.WholesaleProductID = 130003;
      os.Product = 'Essential';
      os.OrderStartDate = system.today();
      os.OrderEndDate = system.today() + 30;
      os.ChargeID = 1234;
      os.ChargeDescription = 'Dig pack';
      os.ChargeCategory = 'Monthly';
      os.ChargeAmount = 100;
      os.RateType = 'Cash';
      os.ChargeStartDate = system.today();
      os.ChargeEndDate = system.today() + 30;
      os.CampaignName = 'Test';
      os.CurrencyCode = 'CD';

 
        
      osin.add(os);
      osout = sfRest_RetailOrderInterface.IntfPost(osin);  
    }
    
     static testMethod void myUnitTest2() {
       
      List<sfRest_RetailOrderInterface.ROOrderChgs> osin = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      List<sfRest_RetailOrderInterface.ROOrderChgs> osout = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      
      sfRest_RetailOrderInterface.ROOrderChgs os = new sfRest_RetailOrderInterface.ROOrderChgs();
      
      c1.type = 'Client';
      c1.zvp_external_ID__c = '999901234';
      update c1;

      os.FranchiseClientID = c1.zvp_external_ID__c;
      os.RetailOrderID = 800001;
      os.WholesaleProductID = 0;
      os.Product = 'Essential';
      os.OrderStartDate = system.today();
      os.OrderEndDate = system.today() + 30;
      os.ChargeID = 1234;
      os.ChargeDescription = 'Dig pack';
      os.ChargeCategory = 'Monthly';
      os.ChargeAmount = 100;
      os.RateType = 'Cash';
      os.ChargeStartDate = system.today();
      os.ChargeEndDate = system.today() + 30;
      os.CampaignName = 'Test';
      os.CurrencyCode = 'USD';

 
        
      osin.add(os);
      osout = sfRest_RetailOrderInterface.IntfPost(osin);  
      osout = sfRest_RetailOrderInterface.IntfPost(osin);           // Call for Update
      
    }
    static testMethod void myUnitTest3() {
       
      List<sfRest_RetailOrderInterface.ROOrderChgs> osin = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      List<sfRest_RetailOrderInterface.ROOrderChgs> osout = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      
      sfRest_RetailOrderInterface.ROOrderChgs os = new sfRest_RetailOrderInterface.ROOrderChgs();
 
      os.FranchiseClientID = '999901111';
      os.RetailOrderID = 800001;
      os.WholesaleProductID = 130003;
      os.ChargeDescription = 'Test Charge';
      os.ChargeID = 1234;
 
      osin.add(os);
      osout = sfRest_RetailOrderInterface.IntfPost(osin);  
    }
    
    static testMethod void Post_DeletedCharge() {
       
      List<sfRest_RetailOrderInterface.ROOrderChgs> osin = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      List<sfRest_RetailOrderInterface.ROOrderChgs> osout = New List<sfRest_RetailOrderInterface.ROOrderChgs>();
      
      sfRest_RetailOrderInterface.ROOrderChgs os = new sfRest_RetailOrderInterface.ROOrderChgs();
 
      os.FranchiseClientID = '999901111';
      os.RetailOrderID = 800001;
      os.WholesaleProductID = 130003;
      os.ChargeDescription = 'Test Charge';
      os.ChargeID = 1234;
        os.Status = 'D';
 
      osin.add(os);
      osout = sfRest_RetailOrderInterface.IntfPost(osin);  
    }
    
    static testMethod void RemoveDeletedChargesFromList_2DeletedCharges_2NewCharges(){
        sfRest_RetailOrderInterface.ROOrderChgs new1 = new sfRest_RetailOrderInterface.ROOrderChgs();
        new1.Status = 'A';
        new1.ChargeID = 1000;
        sfRest_RetailOrderInterface.ROOrderChgs new2 = new sfRest_RetailOrderInterface.ROOrderChgs();
        new2.Status = 'A';
        new2.ChargeID = 1002;
        sfRest_RetailOrderInterface.ROOrderChgs delete1 = new sfRest_RetailOrderInterface.ROOrderChgs();
        delete1.Status = 'D';
        delete1.ChargeID = 1001;
        sfRest_RetailOrderInterface.ROOrderChgs delete2 = new sfRest_RetailOrderInterface.ROOrderChgs();
        delete2.Status = 'D';
        delete2.ChargeID = 1003;
        List<sfRest_RetailOrderInterface.ROOrderChgs> input = new List<sfRest_RetailOrderInterface.ROOrderChgs>();
        input.add(new1);
        input.add(delete1);
        input.add(new2);
        input.add(delete2);
        
        List<sfRest_RetailOrderInterface.ROOrderChgs> result = sfRest_RetailOrderInterface.RemoveDeletedChargesFromList(input);
        
        System.assertEquals(2, result.size());
        System.assertEquals(2, input.size());
        System.assert(result.get(0).ChargeID == 1001 || result.get(0).ChargeID == 1003);
        System.assert(result.get(1).ChargeID == 1001 || result.get(1).ChargeID == 1003);
        System.assert(input.get(0).ChargeID == 1000 || input.get(0).ChargeID == 1002);
        System.assert(input.get(1).ChargeID == 1000 || input.get(1).ChargeID == 1002);
    }
    
    
}