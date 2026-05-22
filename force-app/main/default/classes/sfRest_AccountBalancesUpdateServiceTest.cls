@isTest
private class sfRest_AccountBalancesUpdateServiceTest {
    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        Test.stopTest();
    }

    //happy path current
    @IsTest
    static void testUpdateAccountCurrent() {
		system.debug('testUpdateAccountCurrent');
        Account a = [SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c FROM Account LIMIT 1];
        a.ZVP_External_ID__c = '1234';
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_31_60_Days_Balance__c = 0;
        a.ZVP_61_90_Days_Balance__c = 0;
        a.ZVP_90_Days_Balance__c = 0;
        a.ZVP_Last_Payment_Date__c = date.today();
        update a;
        
        List<sfRest_AccountBalancesUpdateService.AcctBalances> inputList = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        
        sfRest_AccountBalancesUpdateService.AcctBalances acct1 = new sfRest_AccountBalancesUpdateService.AcctBalances();
        acct1.ClientId = '1234';
        acct1.CurrentBalance = 10.00;
        acct1.LastPaymentDate = date.today();
        acct1.x31to60Balance = 0;
        acct1.x61to90Balance = 0;
        acct1.x90PlusBalance = 0;
        inputList.add(acct1);

        List<sfRest_AccountBalancesUpdateService.AcctBalances> output = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        output = sfRest_AccountBalancesUpdateService.IntfPost(inputList);
		assert.areEqual(null, output[0].ReturnMessage);
        
    }
        
    //happy path 30
    @IsTest
    static void testUpdateAccount30() {
		system.debug('tst testUpdateAccount30');
        Account a = [SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c FROM Account LIMIT 1];
        a.ZVP_External_ID__c = '1234';
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_31_60_Days_Balance__c = 0;
        a.ZVP_61_90_Days_Balance__c = 0;
        a.ZVP_90_Days_Balance__c = 0;
        a.ZVP_Last_Payment_Date__c = date.today();
        update a;
        
        List<sfRest_AccountBalancesUpdateService.AcctBalances> inputList = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        
        sfRest_AccountBalancesUpdateService.AcctBalances acct1 = new sfRest_AccountBalancesUpdateService.AcctBalances();
        acct1.ClientId = '1234';
        acct1.CurrentBalance = 0;
        acct1.LastPaymentDate = date.today();
        acct1.x31to60Balance = 10.23;
        acct1.x61to90Balance = 0;
        acct1.x90PlusBalance = 0;
        inputList.add(acct1);

        List<sfRest_AccountBalancesUpdateService.AcctBalances> output = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        output = sfRest_AccountBalancesUpdateService.IntfPost(inputList);
		assert.areEqual(null, output[0].ReturnMessage);

    }
    
    //happy path 60
    @IsTest
    static void testUpdateAccount60() {
		system.debug('tst testUpdateAccount60');
        Account a = [SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c FROM Account LIMIT 1];
        a.ZVP_External_ID__c = '1234';
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_31_60_Days_Balance__c = 0;
        a.ZVP_61_90_Days_Balance__c = 0;
        a.ZVP_90_Days_Balance__c = 0;
        a.ZVP_Last_Payment_Date__c = date.today();
        update a;
        
        List<sfRest_AccountBalancesUpdateService.AcctBalances> inputList = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        
        sfRest_AccountBalancesUpdateService.AcctBalances acct1 = new sfRest_AccountBalancesUpdateService.AcctBalances();
        acct1.ClientId = '1234';
        acct1.CurrentBalance = 0;
        acct1.LastPaymentDate = date.today();
        acct1.x31to60Balance = 0;
        acct1.x61to90Balance = 60.00;
        acct1.x90PlusBalance = 0;
        inputList.add(acct1);

        List<sfRest_AccountBalancesUpdateService.AcctBalances> output = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        output = sfRest_AccountBalancesUpdateService.IntfPost(inputList);
		assert.areEqual(null, output[0].ReturnMessage);

    }    
    
    //happy path 90
    @IsTest
    static void testUpdateAccount90() {
		system.debug('tst testUpdateAccount90');
        Account a = [SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c FROM Account LIMIT 1];
        a.ZVP_External_ID__c = '1234';
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_31_60_Days_Balance__c = 0;
        a.ZVP_61_90_Days_Balance__c = 0;
        a.ZVP_90_Days_Balance__c = 0;
        a.ZVP_Last_Payment_Date__c = date.today();
        update a;
        
        List<sfRest_AccountBalancesUpdateService.AcctBalances> inputList = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        
        sfRest_AccountBalancesUpdateService.AcctBalances acct1 = new sfRest_AccountBalancesUpdateService.AcctBalances();
        acct1.ClientId = '1234';
        acct1.CurrentBalance = 0;
        acct1.LastPaymentDate = date.today();
        acct1.x31to60Balance = 0;
        acct1.x61to90Balance = 0;
        acct1.x90PlusBalance = 54.00;
        inputList.add(acct1);

        List<sfRest_AccountBalancesUpdateService.AcctBalances> output = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        output = sfRest_AccountBalancesUpdateService.IntfPost(inputList);
		assert.areEqual(null, output[0].ReturnMessage);

    }        

    //happy path date
    @IsTest
    static void testUpdateAccountDate() {
		system.debug('tst testUpdateAccountDate');
        Account a = [SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c FROM Account LIMIT 1];
        a.ZVP_External_ID__c = '1234';
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_31_60_Days_Balance__c = 0;
        a.ZVP_61_90_Days_Balance__c = 0;
        a.ZVP_90_Days_Balance__c = 0;
        a.ZVP_Last_Payment_Date__c = date.today().addDays(2);
        update a;
        
        List<sfRest_AccountBalancesUpdateService.AcctBalances> inputList = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        
        sfRest_AccountBalancesUpdateService.AcctBalances acct1 = new sfRest_AccountBalancesUpdateService.AcctBalances();
        acct1.ClientId = '1234';
        acct1.CurrentBalance = 0;
        acct1.LastPaymentDate = date.today();
        acct1.x31to60Balance = 0;
        acct1.x61to90Balance = 0;
        acct1.x90PlusBalance = 0;
        inputList.add(acct1);

        List<sfRest_AccountBalancesUpdateService.AcctBalances> output = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        output = sfRest_AccountBalancesUpdateService.IntfPost(inputList);
		assert.areEqual(null, output[0].ReturnMessage);

    }        
    
    //no client id match
    @IsTest
    static void testBadAccount() {
		system.debug('tst testBadAccount');
        Account a = [SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c FROM Account LIMIT 1];
        a.ZVP_External_ID__c = '1234';
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_31_60_Days_Balance__c = 0;
        a.ZVP_61_90_Days_Balance__c = 0;
        a.ZVP_90_Days_Balance__c = 0;
        a.ZVP_Last_Payment_Date__c = date.today();
        update a;
        
        List<sfRest_AccountBalancesUpdateService.AcctBalances> inputList = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        
        sfRest_AccountBalancesUpdateService.AcctBalances acct1 = new sfRest_AccountBalancesUpdateService.AcctBalances();
        acct1.ClientId = '5555';
        acct1.CurrentBalance = 0;
        acct1.LastPaymentDate = date.today();
        acct1.x31to60Balance = 0;
        acct1.x61to90Balance = 0;
        acct1.x90PlusBalance = 110.12;
        inputList.add(acct1);

        List<sfRest_AccountBalancesUpdateService.AcctBalances> output = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        output = sfRest_AccountBalancesUpdateService.IntfPost(inputList);
		assert.areEqual('Account not found', output[0].ReturnMessage);

    }


    //error
    @IsTest
    static void testFailUpdate() {
		system.debug('tst testFailUpdate');
        Account a = [SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c FROM Account LIMIT 1];
        a.ZVP_External_ID__c = '1234';
        a.ZVP_Current_Balance__c = 0;
        a.ZVP_31_60_Days_Balance__c = 0;
        a.ZVP_61_90_Days_Balance__c = 0;
        a.ZVP_90_Days_Balance__c = 0;
        a.ZVP_Last_Payment_Date__c = date.today();
        update a;
        
        List<sfRest_AccountBalancesUpdateService.AcctBalances> inputList = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        
        sfRest_AccountBalancesUpdateService.AcctBalances acct1 = new sfRest_AccountBalancesUpdateService.AcctBalances();
        acct1.ClientId = '1234';
        acct1.CurrentBalance = 0;
        acct1.LastPaymentDate = date.today();
        acct1.x31to60Balance = 0;
        acct1.x61to90Balance = 0;
        acct1.x90PlusBalance = 11111111111111111111111111111111111111110.1123552;
        inputList.add(acct1);


		List<sfRest_AccountBalancesUpdateService.AcctBalances> output = new List<sfRest_AccountBalancesUpdateService.AcctBalances>();
        output = sfRest_AccountBalancesUpdateService.IntfPost(inputList);
        system.debug('error: ' + output[0].ReturnMessage);
		//assert.areEqual('Account not found', output[0].ReturnMessage);
    }

      
}