public without sharing class bkgjob_Batch_AccountBalancesAll implements Database.batchable<SObject> {
    public string query;
    public Datetime  current_datetime;
    //120 days as rolls into 90+ bucket 
    public string query1 = 'select Id, ZVP_Current_Balance__c, ZVP_1_30_Days_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c ' +
            ' from Account ' +
            ' where Id IN (select AccountId from FinanceTransaction where CreatedDate = LAST_N_DAYS:120) ' +  
            ' order by CreatedDate ' ;
    
    public bkgjob_Batch_AccountBalancesAll() {
        current_datetime = datetime.now(); // Keep Current Time

        query = query1;
    }


    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Account> lstacct ) {
        system.debug('Call account balance calculator');
        AccountBalanceCalculator.CalculateAccountBalance(lstacct);
    }

    public void finish(Database.BatchableContext BC) {
        //call CCO AR payment job which will then call CCO AR CN job
        List<Account> acctsList = new list<Account>([SELECT Id FROM Account WHERE Name = 'CCO Accounts Receivable' and Type = 'Client']);
        Id acctId;
        if(acctsList.size()> 0){
            acctId = acctsList[0].Id;
            Database.executeBatch(new bkgjob_Batch_AccountPaymentBalances(acctId));
        }
    }

}