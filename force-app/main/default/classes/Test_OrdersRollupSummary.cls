@isTest
private class Test_OrdersRollupSummary {
public static Account f1 = TestFactory.CreateFranchiseAccount('9999');
public static Account c1 = TestFactory.CreateFranchiseClientAccount(f1,'999901234' ,true);

    static testMethod void Single_OrderTest() {

      
        Order__c o1 = TestFactory.CreateOrder(c1,true);
      
         test.startTest();  
         
         OrdersRollupSummary.rollupSumOrders(New Order__c[]{o1});
         
         test.stopTest();
        
    }       // Single_OrderTest
    
    static testMethod void Single_OrderTest2() {

      
        Order__c o1 = TestFactory.CreateOrder(c1,true);
      
         test.startTest();  
         
        OrdersRollupSummary batchJob = new OrdersRollupSummary();
        Database.executeBatch(batchJob);
         
         test.stopTest();
        
    }       // Single_OrderTest2
     
   static testMethod void Multi_OrderTest1() {

        List<Order__c> lstOrds = New List<Order__c>();
        
        for(Integer x=0; x<150;x++){ 
         Order__c o1 = TestFactory.CreateOrder(c1,false);
         o1.Name =  'O' + x;
         o1.ZVP_Order_Status__c = 'Approved to Print [AP]';
         o1.ZVP_Graphic_Status__c = 'RFO';
         o1.ZVP_Earliest_Delivery_Date__c = system.Today() - 80 + x;
         o1.ZVP_Bill_Date__c = system.Today() + 1;
         o1.ZVP_External_Order_ID__c = o1.name;
         o1.ZVP_Proof_URL__c = 'test' + x;
         lstOrds.add(o1);
        }
        insert lstOrds;
        
         test.startTest();  
         
        //OrdersRollupSummary batchJob = new OrdersRollupSummary();
       // Database.executeBatch(batchJob);
        OrdersRollupSummary ors = new OrdersRollupSummary();      
        String sch = '0 0 23 * * ?';
        system.schedule('Roll Up Summary Test', sch, ors);
                 
         test.stopTest();
        
    }       // Multi Orders Test
        
}