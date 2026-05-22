public with sharing class bkgjob_SetOpptOrderedFlag implements Database.Batchable<sObject> {

    // This Will Set Oppt Ordered Flag to True , so CPQ Order Created.
    Set<Id> OpptIds = new Set<ID>();
    public String query = 'select Id , Name, SBQQ__Ordered__c  from Opportunity where id in :OpptIds and StageName = \'Closed Won\'  and SBQQ__PrimaryQuote__c <> null and SBQQ__Ordered__c = false ' ;
    
//----------------------------------------------------------------------------------------//
    //Invocable Method
    @InvocableMethod(label='Ordered Select on Opportunity')
    public static void orderedSelectonOppt(List<Id> pOpptIds) {
        Set<Id> OpptIds = new Set<ID>();
        OpptIds.addall(pOpptIds);

        if (System.isFuture() == false && System.isBatch() == false) {
            set_ordered_flag_future(OpptIds);
        }
        else {
            set_ordered_flag_now(OpptIds);
        }

    }
//----------------------------------------------------------------------------------------//
  

    public bkgjob_SetOpptOrderedFlag() {

    }
    public bkgjob_SetOpptOrderedFlag(Set<Id> pOpptIds) {
        this.OpptIds = pOpptIds;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }
    public void execute(Database.BatchableContext BC, List<Opportunity> lstOppts) {
        set_ordered_flag(lstOppts);
    }

    //----------------------------------------------------------------------------------------//    
    @future
    public static void set_ordered_flag_future(Set<Id> pOpptIds) {
        set_ordered_flag_Now(pOpptIds);
    }

    public static void set_ordered_flag_Now(Set<Id> pOpptIds) {

        set_ordered_flag([select Id, Name, SBQQ__Ordered__c
                        from Opportunity 
                        where Id in :pOpptIds 
                        and SBQQ__Ordered__c = False
                        and StageName = 'Closed Won'  
                        and SBQQ__PrimaryQuote__c <> null]);


    }

    public static void set_ordered_flag( List<Opportunity> lstOppts ){
        if (lstOppts.size() == 0)   return;

        for ( Opportunity o: lstOppts) {
            system.debug('Oppt Ordered:' + o.id);
            o.SBQQ__Ordered__c = true;
        }
        update lstOppts;
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');
    }


}