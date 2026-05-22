public with sharing class Batch_CreateValpakOrg implements Database.Batchable<sObject>, Database.AllowsCallouts {
    Set<ID> actIds = New Set<Id>();

    public Batch_CreateValpakOrg() {

    }
    public Batch_CreateValpakOrg(Set<Id> Ids) {
        this.actIds = Ids;
        

    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        System.debug('Entering Create vALPAK oRG Batch start');
        String query = 'Select Id , Name from Account where ID in :actIds ' +
                        ' and ZVP_Valpak_Org_ID__c = null';
        return Database.getQueryLocator(query);
    }
    public void execute(Database.BatchableContext BC, List<Account> accts) {
        List<Id> acctIdsToSync = new List<Id> ();
        for( Account a: accts)   acctIdsToSync.add(a.id);
        Valpak_API_Class.Store_Salesforce_Account_API( acctIdsToSync);
    }

    public void finish(Database.BatchableContext BC) {

        System.debug('Create Valpak Org Batch Finished....');
    }
}