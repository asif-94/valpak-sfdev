@isTest
private class Test_FranchiseNTARollupSummary {
public static Account f1 = TestFactory.CreateFranchiseAccount('9999');

    static testMethod void myUnitTest1() {
       
// Prepare Franchsie NTAs
        ZVP_FranchiseNTA__c fn1 = TestFactory.CreateFranchsieNTA(f1, 'AA', true);
        ZVP_FranchiseNTA__c fn2 = TestFactory.CreateFranchsieNTA(f1, 'AB', true);
        
       test.startTest();    
        FranchiseNTARollupSummary fns = new FranchiseNTARollupSummary();      
         
        String hour = String.valueOf(Datetime.now().hour() + 1);
        //String min = String.valueOf(Datetime.now().minute() ); 
        //String ss = String.valueOf(Datetime.now().second());
        String min = '0';
        String ss = '0';

        String nextFireTime = ss + ' ' + min + ' ' + hour + ' * * ?';
        //String sch = '0 0 1 * * ?';
         String chron = '0 0 23 * * ?'; 
        System.schedule('Job Started At ' + String.valueOf(Datetime.now()), chron, fns);
        test.stopTest();
        
    }
}