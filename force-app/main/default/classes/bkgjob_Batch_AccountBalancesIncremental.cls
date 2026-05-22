//excludes CCO AR account.  Daily job handles
public without sharing class bkgjob_Batch_AccountBalancesIncremental implements Database.batchable<SObject> {
    
    public string query;
    public datetime last_run_Datetime;
    public Datetime  current_datetime;
    public string query1 = 'select Id, ZVP_Current_Balance__c, ZVP_1_30_Days_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c ' +
            ' from Account ' +
            ' where Id IN (select AccountId from FinanceTransaction where CreatedDate >= :paddedLastRun )' +
            ' and Account.Name <> \'CCO Accounts Receivable\' ' +
            ' order by CreatedDate  ' ;
    
    public bkgjob_Batch_AccountBalancesIncremental() {
        current_datetime = datetime.now(); // Keep Current Time

        query = query1;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        last_run_Datetime = (DateTime) (Valpak__c.getOrgDefaults().get(Valpak__c.ZVP_Account_Balances_Incremental_lastrun__c));   
        datetime paddedLastRun = last_run_Datetime.addHours(-2);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Account> lstacct ) {
        system.debug('Call account balance calculator');
        AccountBalanceCalculator.CalculateAccountBalance(lstacct);
    }

    public void finish(Database.BatchableContext BC) {
        Valpak__c vpConfig;
        vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
        vpConfig.ZVP_Account_Balances_Incremental_lastrun__c = current_datetime;
        upsert vpConfig;
        System.debug('Finish process Started');
    }

}