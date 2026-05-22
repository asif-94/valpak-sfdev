@isTest
public class ChargentOrderTriggerHandlerTest {
    @isTest
    static void testPrimary() {
        //create franchise
        Account franchise = CPQ_TestUtils.createFranchiseAccount();
        Account franchiseTwo = CPQ_TestUtils.createFranchiseAccount();
        Account franchiseThree = CPQ_TestUtils.createFranchiseAccount();
        ChargentOrders__ChargentOrder__c order;
        //two primary orders for account1 - should fail on second record
        ChargentOrders__ChargentOrder__c orderOne = new ChargentOrders__ChargentOrder__c(ChargentOrders__Account__c = franchise.Id, ZVP_Primary__c = true);
        ChargentOrders__ChargentOrder__c orderTwo = new ChargentOrders__ChargentOrder__c(ChargentOrders__Account__c = franchise.Id, ZVP_Primary__c = true);
		//one primary order for account2 - pass
        ChargentOrders__ChargentOrder__c orderThree = new ChargentOrders__ChargentOrder__c(ChargentOrders__Account__c = franchiseTwo.Id, ZVP_Primary__c = true);
        //zero primary orders for account3 - fail
        ChargentOrders__ChargentOrder__c orderFour = new ChargentOrders__ChargentOrder__c(ChargentOrders__Account__c = franchiseThree.Id, ZVP_Primary__c = false);
        
        Database.insert(new List<ChargentOrders__ChargentOrder__c>{orderOne, orderTwo, orderThree, orderFour}, false);
/*
        System.assert(orderOne.Id != null);
        System.assert(orderTwo.Id == null);
        System.assert(orderThree.Id != null);
        System.assert(orderFour.Id == null);
        orderTwo.ZVP_Primary__c = true;
        insert orderTwo;
        System.assert(orderTwo.Id != null);
        order = [SELECT ZVP_Primary__c FROM ChargentOrders__ChargentOrder__c WHERE ZVP_Primary__c = true AND ChargentOrders__Account__c =: franchise.Id];
        System.assert(order.Id == orderTwo.Id);
*/
    }
}