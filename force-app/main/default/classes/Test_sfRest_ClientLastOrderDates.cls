@isTest
private class Test_sfRest_ClientLastOrderDates {

    static testMethod void myUnitTest1() {
  Account f1 = TestFactory.CreateFranchiseAccount('9999');

  ZVP_NAIC__c n1 = new ZVP_NAIC__c();
    n1.Name = 'Test NAIC';
    n1.NAIC__c = '999999';
    insert n1;
      

   Account a = new Account(Name = 'Test Account 1');
   a.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
   a.BillingStreet = '1234 Main Rd';
   a.BillingCity = 'Largo';
   a.BillingState = 'FL';
   a.BillingPostalCode = '33773';
   a.BillingCountry = 'US';
   a.Phone = '7773993001';
     a.type = 'Client';
     a.ZVP_External_ID__c = '999901234';
     a.ZVP_Franchise__c = f1.id;
     a.ZVP_NAIC__c = n1.id;
   insert a;

Account a2 = new Account(Name = 'Test Account 2');
   a2.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
   a2.BillingStreet = '1234 Main Rd';
   a2.BillingCity = 'Largo';
   a2.BillingState = 'FL';
   a2.BillingPostalCode = '33773';
   a2.BillingCountry = 'US';
   a2.Phone = '7773993002';
     a2.type = 'Client';
     a2.ZVP_External_ID__c = '999901235';
     a2.ZVP_Franchise__c = f1.id;
     a2.ZVP_NAIC__c = n1.id;
   insert a2;
      
List<sfRest_ClientLastOrderDates.ClientDates_intf> lstci = new List<sfRest_ClientLastOrderDates.ClientDates_intf>{};

sfRest_ClientLastOrderDates.ClientDates_intf ci = new sfRest_ClientLastOrderDates.ClientDates_intf();
ci.ClientId = a.ZVP_External_ID__c;
ci.PrintDate = system.today().addDays( 1  );
ci.DigDate = system.today().addDays( -1  );
lstci.add(ci);

sfRest_ClientLastOrderDates.ClientDates_intf ci1 = new sfRest_ClientLastOrderDates.ClientDates_intf();
ci1.ClientId = a2.ZVP_External_ID__c;
ci1.PrintDate = null; //Date.newInstance(1900, 01, 01);
ci1.DigDate = Date.newInstance(1900, 01, 01);
lstci.add(ci1);


sfRest_ClientLastOrderDates.ClientDates_intf ci2 = new sfRest_ClientLastOrderDates.ClientDates_intf();
ci2.ClientId = '123456789';
ci2.PrintDate = Date.newInstance(1900, 01, 01);
ci2.DigDate = Date.newInstance(1900, 01, 01);
lstci.add(ci2);

List<sfRest_ClientLastOrderDates.ClientDates_intf> lstco = new List<sfRest_ClientLastOrderDates.ClientDates_intf>{};
 lstco = sfRest_ClientLastOrderDates.updateClientDate(lstci);

//system.assert(stas.get('isSuccess')==true);//Similarly assert rest as well

         
    }
    
static testMethod void myUnitTest2() {
        
    Account f1 = TestFactory.CreateFranchiseAccount('9999');

    
       ZVP_NAIC__c n1 = new ZVP_NAIC__c();
         n1.Name = 'Test NAIC';
         n1.NAIC__c = '999999';
         insert n1;
         
 
   Account a = new Account(Name = 'Test Account 1');
   a.recordtypeId = Util.getRecordType('ZVP_Franchise_Business_Account');
   a.BillingStreet = '1234 Main Rd';
   a.BillingCity = 'Largo';
   a.BillingState = 'FL';
   a.BillingPostalCode = '33773';
   a.BillingCountry = 'US';
   a.Phone = '7773993001';
     a.type = 'Client';
     a.ZVP_External_ID__c = '999901234';
     a.ZVP_Franchise__c = f1.id;
     a.ZVP_NAIC__c = n1.id;
   insert a;
        
        RestRequest req = new RestRequest();
    RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/ClientLatestOrderDates' + '?ClientId=999901234';  //Request URL
        req.httpMethod = 'GET';//HTTP Request Type
        RestContext.request = req;
        RestContext.response= res;
        
        List<Account> clntAccts = sfRest_ClientLastOrderDates.getClient();
        

    } 
    
}