public with sharing class CommissionCalculator_Batch  implements Database.Batchable<sObject> {
    Set<ID> sshids = new Set<ID>();
    String callActions;
    String callSource;
    Set<ID> ids = new Set<ID>();

    public String query = 'select Id , Name  from ZVP_Staff_Sales_Header__c  where id in :sshids ' ;

    public CommissionCalculator_Batch(Set<Id> sshids, String Actions, String Source, Set<Id> ids){
        this.sshids = sshids ;
        this.callActions    = Actions;
        this.callSource = Source;
        this.ids = ids;
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<ZVP_Staff_Sales_Header__c> lstssh) {
        Set<Id> locsshids = CPQ_Utils.getIdSetFromList(lstssh, 'Id');
        if ( locsshids.size() > 0 ){
            for ( String action: callActions.split(','))
                CommissionCalculator.CalculateCommissions( locsshids, action, callSource, ids);
        }
            
    }
    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');
    }



}