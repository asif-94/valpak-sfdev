global class FranchiseNTARollupSummary implements Database.Batchable<AggregateResult>,  Schedulable { 
//------------------------------------------------------------------------------------------------------------------//  
global Iterable<AggregateResult> start(Database.BatchableContext BC){

String query = 'select ZVP_Franchise__c, count(ID) FRANNTAS , ' + 
            ' max(ZVP_Franchise__r.ZVP_Number_of_Active_NTAs__c) ACCTNTAS ' +
            ' from ZVP_FranchiseNTA__c  ' +
            ' where ZVP_Active__c = true ' +
            ' group by ZVP_Franchise__c'   ;
            
System.debug('Inside Start Method-----------'); 

List<AggregateResult> results;
 results = Database.query(query);
 return results;
} 

//------------------------------------------------------------------------------------------------------------------//  
global void execute(Database.BatchableContext BC, List<AggregateResult> scope){ 
Account[] changedAccts = new List<Account>();

System.debug('Inside Execute Method------------'); 

for(AggregateResult ar : scope){ 
    System.debug('----Aggr Results:' + ar); 
    if ( (Decimal)ar.get('FRANNTAS') <>  (Decimal)ar.get('ACCTNTAS')  ) {

        changedAccts.add(new Account(
            Id = (Id)ar.get('ZVP_Franchise__c'), 
            ZVP_Number_of_Active_NTAs__c = (Decimal)ar.get('FRANNTAS'))
                                    ); 
        
          }
    }       // End of Scope
    if(!changedAccts.isEmpty()) update changedAccts;

} // End of Execute
//------------------------------------------------------------------------------------------------------------------//  
global void execute(SchedulableContext sc) {
    
    FranchiseNTARollupSummary b = new FranchiseNTARollupSummary() ;
    database.executebatch(b , 200);
 
    }       // method Execute
//------------------------------------------------------------------------------------------------------------------//  
global void finish(Database.BatchableContext BC){ 
    System.debug('Inside Finish Method----------'); 
    AsyncApexJob a = 
        [Select Id, Status, NumberOfErrors, JobItemsProcessed,TotalJobItems,CreatedBy.Email 
                FROM AsyncApexJob WHERE Id = :BC.getJobId()]; 
    System.debug('********: ' + a.Id); 
} 
    
}