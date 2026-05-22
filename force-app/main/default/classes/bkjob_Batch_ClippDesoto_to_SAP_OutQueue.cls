public without sharing class bkjob_Batch_ClippDesoto_to_SAP_OutQueue  implements Database.batchable<SOBject>, Database.AllowsCallouts,  Database.Stateful{
    Set<Id> jnIds = new Set<Id>();

    public bkjob_Batch_ClippDesoto_to_SAP_OutQueue() {
 
    }

    public bkjob_Batch_ClippDesoto_to_SAP_OutQueue(Set<Id> jnIds) {
        this.jnIds = jnIds;
    }

public Database.QueryLocator Start(Database.BatchableContext bc){
    // Read All Future Job NTAs (Main NTAs , NOT Sub NTAs) that Not Processed Desoto send to SAP and JOb Level Print OPP Deadline Reached.
    // This is Special Query Procss the Main NTAs W/ Mail Date to Collect All Desoto Sales as per Off-Page Print Deadline
    String query = 'SELECT Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_is_Sub_NTA__c, ' +
    ' ZVP_Job__r.ZVP_OPP_LEGACY_PRN_DLN__c, ZVP_Job__r.ZVP_OPP_DIGEST_PRN_DLN__c, ZVP_Job__r.ZVP_ONPAGE_LEGACY_PRN_DLN__c, ' +
    ' ZVP_Job__r.ZVP_ONPAGE_DIGEST_PRN_DLN__c, ZVP_Job__r.ZVP_ONPAGE_INTG_PRN_DLN__c ' + 
    ' FROM ZVP_JobNTA__c  ' + 
    ' where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true ' + 
    ' and ZVP_Delete_Flag__c = false' + 
    ' and ZVP_Job__r.ZVP_MailDate__c >= TODAY  ' + 
    ' and ZVP_Processed_Time_Desoto_to_SAP__c = null ' + 
    ' and ZVP_Job__r.ZVP_OPP_LEGACY_PRN_DLN__c   < TODAY ' +
    ' and ZVP_is_Sub_NTA__c = false ' ;
    
    if ( jnIds.size() > 0 ) {
         query = query + ' and Id in :jnIds ';
    }   
    system.debug('Query: ' + query);
    return Database.getQueryLocator(query); 
}

public void Execute(Database.BatchableContext bc, List<ZVP_JobNTA__c> lstJobNTA ){
   
    processJObNTA(lstJobNTA);
    
}

public static void  processJObNTA(List<ZVP_JobNTA__c> lstJobNTA ){
    
   
    List<ZVP_QO_INTERFACE__c> lstOutQueueOrd = new List<ZVP_QO_INTERFACE__c>();
    List<ZVP_JobNTA__c>  lstJNUpdate = new List<ZVP_JobNTA__c>();
 


    // Read Queue Related Records that in Process, so We Can Skip Other Set of Records
    Set<String> outQueIds = new Set<String>();
    Set<Date> mailDts = new Set<Date>();
    for ( ZVP_QO_INTERFACE__c oq: [SELECT Id, Name, ZVP_Related_Record_Id__c, ZVP_Data_Param_1__c
                FROM ZVP_QO_INTERFACE__c 
                where ZVP_Queue_Type__c in ( 'Clipp Order'  )
                and Status__c in ( 'REPROCESS' , 'NEW'  ) ]){ outQueIds.add(oq.ZVP_Related_Record_Id__c); if ( oq.ZVP_Data_Param_1__c != null ) outQueIds.add(oq.ZVP_Data_Param_1__c);
    }
    // Prepare Out Queue for Each NTA          
    for ( ZVP_JobNTA__c jn: lstJobNTA){
            mailDts.add(jn.ZVP_Job__r.ZVP_MailDate__c);
            jn.ZVP_Processed_Time_Desoto_to_SAP__c = system.now();
            lstJNUpdate.add(jn);


    }   // All NTAs

    // Udpate Data 
    Set<Id> OPSIds = new Set<Id>();
    Map<Id,Id> mapOpsCont = new Map<Id,Id>();
    if ( lstJNUpdate.size() > 0){
       
       

        // Now Read All the OPS Records Desoto did not Send to SAP Yet and Approved for the Mail Dates
        // This will Collect all Integrated Desotos w/ Issue Code exists in SAP and Valassis Inserts w/o Issue code in SAP
        for ( ZVP_Order_Product_Summary__c ops: [select Id, Name, ZVP_Start_Date__c, ZVP_Product_Code__c, ZVP_Quantity__c, ZVP_Contract__c    
            from ZVP_Order_Product_Summary__c 
                where ZVP_Start_Date__c in :mailDts
                and ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c != null
                and ZVP_ATF_Status__c = 'Approved' 
                and ZVP_Quantity__c > 0
                and ZVP_Sent_Time_to_SAP__c  = null ]){ If ( outQueIds.contains(ops.id) ){ continue;       // Already in Queue - Skip this OPS 
                }
                lstOutQueueOrd.add( bkjob_Batch_ClippOrdDist_to_SAP_OutQueue.newOutQueue('Clipp Order', 'Approved', ops.ZVP_Contract__c ,ops.Id) );
            }   // OPS
    }   // All NTAs


    if ( lstOutQueueOrd.size() > 0) insert lstOutQueueOrd;      // Insert Clipp Orders First 
    
    if ( lstJNUpdate.size() > 0)
        update lstJNUpdate;

}


public void Finish(Database.BatchableContext bc) {



}

//Database.executeBatch(new bkjob_Batch_ClippDesoto_to_SAP_OutQueue(), 200);
//Database.executeBatch(new bkjob_Batch_ClippDesoto_to_SAP_OutQueue('a51O300000JW58lIAD'), 200);




}