public class bkgjobHandlerSample1 implements bkgjobHandlerInterface {

    public void ProcessData (){
        system.debug('bkgjobHandlerSample1-Start');
     // Process Data for Sample 1 Job.
        /*
        ZVP_Background_Job__c bkh  = [SELECT Id, Name
                                 FROM ZVP_Background_Job__c 
                                 where ZVP_Active__c = true
                                	and ZVP_Apex_Class_Name__c = 'bkgjobHandlerSample1'];
	
*/
        
        // Real Business Logic to Process as Needed
        // 
       // Database.executeBatch(new bkgjob_Batch_RollUp_Call('Billing_Contacts_To_Account'), 200);
       // ZVP_Call_Custom_RollUp.Bulk_RollUp_Call('Billing_Contacts_To_Account');

        system.debug('bkgjobHandlerSample1-End');
    }
    public void ProcessData (String Pkey){
     //   ZVP_Call_Custom_RollUp.Bulk_RollUp_Call(Rkey);
    }
}