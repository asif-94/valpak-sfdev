public without sharing class bkjobLastTransaction_to_Account implements Database.batchable<SObject> {
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public String query;

public bkjobLastTransaction_to_Account() {

    current_datetime = datetime.now(); // Keep Cuurent Time

    List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
        from ZVP_Background_Job__c
    where Background_Job_Key__c  = 'RunLastTransaction_toAccount'];
    if ( bkgjobs.size() > 0) {
        last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
    }
    query = 'SELECT Id, Name,ChargentOrders__Account__c, CreatedDate ' + 
            ' FROM ChargentOrders__Transaction__c ' +
            ' WHERE CreatedDate >= :last_success_Datetime ' +
            ' Order by CreatedDate  '  ;
            
}

public Database.QueryLocator start(Database.BatchableContext BC) {
    system.debug('Query' + query);
    return Database.getQueryLocator(query);
}

public void execute(Database.BatchableContext BC, List<ChargentOrders__Transaction__c> lstchgTran ) {
    Set<id> acctsIds = CPQ_Utils.getIdSetFromList(lstchgTran, 'ChargentOrders__Account__c');
    Map<Id, Account> actMap = new Map<Id, Account> ([Select Id, Name, ZVP_Last_Transaction__c
                            from Account
                            where id in :acctsIds]);

    for( ChargentOrders__Transaction__c t: lstchgTran){
        Account a = actMap.get(t.ChargentOrders__Account__c) ;
        a.ZVP_Last_Transaction__c = t.id;
    }
    update actMap.values();  // Update All Accounts 
}    
                    
public void finish(Database.BatchableContext BC) {
     // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
     List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunLastTransaction_toAccount'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;

    System.debug('Finish process Started');
}

}