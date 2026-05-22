@isTest
private class Test_ScrambleEmail_Contact {

    static testMethod void myUnitTest() {
            Test.startTest();
            
         Account f1 = New Account();
        f1.Name = 'Valpak Of Test Franchise';
        f1.AccountNumber = '9999';
        f1.ZVP_External_ID__c = '0000009999';
        f1.BillingCountry='US';
        f1.Type = 'Franchise';
        insert f1;

            contact t1 = new contact();
            t1.LastName = 'TestEmail';
            t1.Email = 'test@abcd.com';
            t1.AccountId = f1.Id;
            insert t1;
/*  
       ScrambleEmail_Contact b = new ScrambleEmail_Contact();
       Datetime dt = Datetime.now(); //.addMinutes(1);
        String sch = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month()+ ' '+' ? ' + dt.year();
        
       System.schedule('Schedule', sch, b);
*/       
       test.stoptest();

    }
}