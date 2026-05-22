public with sharing class BatchApexErrorEventTestbkgjob implements Database.Batchable<sObject>, Database.RaisesPlatformEvents {
// This Class is to Test Batc APex Error for Batch Jobs Failed for Test Class Code Coverage
    public Database.QueryLocator start(Database.BatchableContext BC){
        String query = 'SELECT Id FROM Account';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<SObject> scope){
        Integer i = 1 / 0;
    }

    public void finish(Database.BatchableContext BC){ }
}