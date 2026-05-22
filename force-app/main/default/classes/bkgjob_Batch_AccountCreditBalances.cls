//will update account balance buckets with credit sums called via batches
//used for CCO AR account due to volume issues
//Called by bkgjob_Batch_AccountPaymentBalances

public without sharing class bkgjob_Batch_AccountCreditBalances implements Database.Batchable<SObject>, Database.Stateful {
    Id accountId;
    Decimal bucketCurrent = 0, bucket0_30 = 0, bucket31_60 = 0, bucket61_90 = 0, bucket90plus = 0;

    public bkgjob_Batch_AccountCreditBalances(Id acctId) {
        this.accountId = acctId;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator([
            SELECT blng__Account__c, ZVP_Current_Balance__c, ZVP_1_30_Days_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_91_Days_Balance__c
            FROM blng__CreditNote__c  
            WHERE blng__Status__c  = 'Posted' and blng__Balance__c <> 0 and blng__Account__c = :accountId
        ]);
    }

    public void execute(Database.BatchableContext BC, List<blng__CreditNote__c> cnList) {
        
        for (blng__CreditNote__c cn : cnList) {
            bucketCurrent += cn.ZVP_Current_Balance__c;
            bucket0_30 += cn.ZVP_1_30_Days_Balance__c;
            bucket31_60 += cn.ZVP_31_60_Days_Balance__c;
            bucket61_90 += cn.ZVP_61_90_Days_Balance__c;
            bucket90plus += cn.ZVP_91_Days_Balance__c;
        }
    }

 
    public void finish(Database.BatchableContext BC) {
        Account act = [SELECT Id, ZVP_Current_Balance__c, ZVP_1_30_Days_Balance__c, ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c FROM Account WHERE Id = :accountId];

        act.ZVP_Current_Balance__c -= bucketCurrent;
        act.ZVP_1_30_Days_Balance__c -= bucket0_30;
        act.ZVP_31_60_Days_Balance__c -= bucket31_60;
        act.ZVP_61_90_Days_Balance__c -= bucket61_90;
        act.ZVP_90_Days_Balance__c -= bucket90plus;
 
        update act;
    }



}