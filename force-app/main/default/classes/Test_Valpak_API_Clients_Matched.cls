@isTest
private class Test_Valpak_API_Clients_Matched {

    public static Account f = TestFactory.CreateFranchiseAccount('9999');
    public static Account c = TestFactory.CreateFranchiseProspectAccount(f,true);
    
// Test1: Get Client Info   
  static testMethod void testGetClientInfo() {
               
     Account c1 = SelectClientController.getAccount(c.id);
     system.debug('test1/f:' + f);
     system.debug('test1/c1:' + c1);
    test.startTest();
    Valpak_API_Clients_Matched.client newVO = new Valpak_API_Clients_Matched.client();
        newVO = Valpak_API_Clients_Matched.getClientInfo(c1);
        system.assert( newVO != null );
        system.debug('test1:' + newVO);
        test.stopTest();
  }
   
  
// Test 2: Find Matching Clients  
 static testMethod void testFindMatchingClients() { 
    Account c1 = SelectClientController.getAccount(c.id);
     system.debug('test2/c1:' + c1);
  List<Valpak_API_Clients_Matched.client>   voList = Valpak_API_Clients_Matched.findMatchingClients(c1);
  system.assert( voList.size() > 0 );
 }
 
// Test 3: Create Client 
 static testMethod void testCreateClient() { 
    Account c1 = SelectClientController.getAccount(c.id);
     system.debug('test3/c1:' + c1);
  Valpak_API_Clients_Matched.client CurrClnt = new Valpak_API_Clients_Matched.client();
    CurrClnt = Valpak_API_Clients_Matched.getClientInfo(c1);
     system.debug('test3/cc:' + CurrClnt);
    Valpak_API_Clients_Matched.client newVO2 = Valpak_API_Clients_Matched.createUpdateClient(c1,CurrClnt);
  system.assert( newVO2 != null );
  system.debug('test3/new c:' + newVO2);
 }
 
 
// Test 4: Create Client 
 static testMethod void testCreateClient2() { 
    Contact con1 = TestFactory.CreateFranchiseContact(c,true);
    zvp_UserStaff__c us = TestFactory.CreateFranchiseUserStaff(f, '0002', true);
    Account c1 = SelectClientController.getAccount(c.id);
     system.debug('test4/c1:' + c1);
     
  Valpak_API_Clients_Matched.client CurrClnt = new Valpak_API_Clients_Matched.client();
    CurrClnt = Valpak_API_Clients_Matched.getClientInfo(c1);
     system.debug('test4/cc:' + CurrClnt);
     
    Valpak_API_Clients_Matched.client newVO2 = Valpak_API_Clients_Matched.createUpdateClient(c1,CurrClnt);
  system.assert( newVO2 != null );
  system.debug('test4/new c:' + newVO2);
 } 
 
// Test 5: Update Client with Selecting Existing Org/Client
 static testMethod void testUpdateClient() { 
// Create Contact and Assign User Saff in Account   
    Contact con1 = TestFactory.CreateFranchiseContact(c,true);
    zvp_UserStaff__c us = TestFactory.CreateFranchiseUserStaff(f, '0002', true);
    c.ZVP_VPO_STAFF_ID__c = us.Name;
    update c;
    
    Account c1 = SelectClientController.getAccount(c.id);
     system.debug('test5/c1:' + c1);
  Valpak_API_Clients_Matched.client CurrClnt = new Valpak_API_Clients_Matched.client();
    CurrClnt = Valpak_API_Clients_Matched.getClientInfo(c1);
     system.debug('test5/cc:' + CurrClnt);

    
  CurrClnt.organizationId = 1234;           // Set Some org to Test Update
    Valpak_API_Clients_Matched.client newVO2 = Valpak_API_Clients_Matched.createUpdateClient(c1,CurrClnt);
  system.assert( newVO2 != null );
  system.debug('test5/new c:' + newVO2);
 } 
  
}