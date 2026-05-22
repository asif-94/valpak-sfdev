public without sharing class bkjob_Batch_ClippOrdDist_to_SAP_OutQueue  implements Database.batchable<SOBject>, Database.AllowsCallouts,  Database.Stateful{
// Batch job to identify eligible Clipper Job NTAs and generate SAP outbound queue records for Order 
// and Distribution processing while preventing duplicates and supporting reprocessing.    
    Set<Id> jnIds = new Set<Id>();

    public bkjob_Batch_ClippOrdDist_to_SAP_OutQueue() {
 
    }


    public bkjob_Batch_ClippOrdDist_to_SAP_OutQueue(Set<Id> jnIds) {
        this.jnIds = jnIds;
    }

public Database.QueryLocator Start(Database.BatchableContext bc){
    // Read All Future Job NTAs that Not Processed to send to SAP and NTA Level Print Deadline reached.
    // Main NTAs (On-Page) should Proces after Set Pages Count, for Sub-NTAs Process After Print Deadline passed 
    // Note: ZVP_Processed_Time_Dist_to_SAP__c will be Reset to Null when Book Closed, Ad Status Changed, Dist Changed etc, Set Pages Count 
    //      so it can be Picked up by Batch Job Again to Send Update to SAP
    String query = 'SELECT Id, Name, ZVP_Job__r.ZVP_MailDate__c, ZVP_is_Sub_NTA__c, ' +
    ' ZVP_Job__r.ZVP_OPP_LEGACY_PRN_DLN__c, ZVP_Job__r.ZVP_OPP_DIGEST_PRN_DLN__c, ZVP_Job__r.ZVP_ONPAGE_LEGACY_PRN_DLN__c, ' +
    ' ZVP_Job__r.ZVP_ONPAGE_DIGEST_PRN_DLN__c, ZVP_Job__r.ZVP_ONPAGE_INTG_PRN_DLN__c ' + 
    ' FROM ZVP_JobNTA__c  ' + 
    ' where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true ' + 
    ' and ZVP_Delete_Flag__c = false' + 
    ' and ZVP_Job__r.ZVP_MailDate__c >= TODAY  ' + 
    ' and ZVP_Processed_Time_Dist_to_SAP__c = null ' + 
    ' AND ( ( ZVP_is_Sub_NTA__c = true and ZVP_Clipp_Print_Deadline__c < TODAY ) OR ( ZVP_is_Sub_NTA__c = false AND ZVP_Set_Pages__c > 0 ) ) ' ;


    if ( jnIds.size() > 0 ) {
         query = query + ' and Id in :jnIds ';
    }   
    system.debug('Query: ' + query);
    return Database.getQueryLocator(query); 
}

public void Execute(Database.BatchableContext bc, List<ZVP_JobNTA__c> lstJobNTA ){
   
    processJObNTA(lstJobNTA);
    
}

public void processJObNTA(List<ZVP_JobNTA__c> lstJobNTA ){
    // Find Each Job NTA to Validate the Process by Each Product Groups
    List<ZVP_QO_INTERFACE__c> lstOutQueueDist = new List<ZVP_QO_INTERFACE__c>();
     List<ZVP_QO_INTERFACE__c> lstOutQueueOrd = new List<ZVP_QO_INTERFACE__c>();
    List<ZVP_JobNTA__c>  lstJNUpdate = new List<ZVP_JobNTA__c>();
 


    // Read Queue Related Records that in Process, so We Can Skip Other Set of Records
    Set<String> outQueIds = new Set<String>();
    for ( ZVP_QO_INTERFACE__c oq: [SELECT Id, Name, ZVP_Related_Record_Id__c, ZVP_Data_Param_1__c
                FROM ZVP_QO_INTERFACE__c 
                where ZVP_Queue_Type__c in ( 'Clipp Distribution' ,  'Clipp Order'  )
                and Status__c in ( 'REPROCESS' , 'NEW'  ) ]){
                    outQueIds.add(oq.ZVP_Related_Record_Id__c);
                    if ( oq.ZVP_Data_Param_1__c != null )
                        outQueIds.add(oq.ZVP_Data_Param_1__c);
                }
    // Prepare Out Queue for Each NTA and Each Group            
    for ( ZVP_JobNTA__c jn: lstJobNTA){


            jn.ZVP_Processed_Time_Dist_to_SAP__c = system.now();
            lstJNUpdate.add(jn);

            If ( outQueIds.contains(jn.Id) ){
                continue;       // Already in Queue - Skip this OPS 
                }
            lstOutQueueDist.add( newOutQueue('Clipp Distribution', 'Approved',jn.Id , '') );
         

    }   // All NTAs
    // Udpate Data 
    Set<Id> OPSIds = new Set<Id>();
    Map<Id,Id> mapOpsCont = new Map<Id,Id>();
    if ( lstJNUpdate.size() > 0){
        Set<Id> jnIds = CPQ_Utils.getIdSetFromList(lstJNUpdate, 'Id');
       

        // Now Read All the OPS Records for all the Value
        for ( ZVP_Sales_Distribution__c sd: [SELECT Id, Name, ZVP_Order_Product_Summary__c,
                    ZVP_Order_Product_Summary__r.ZVP_Product_Code__c,ZVP_Contract__c,ZVP_Contract__r.Account.Name, Ad_Req_Case__c ,
                    ZVP_Order_Product_Summary__r.ZVP_Start_Date__c, 
                    ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Brands_Allowed__c, 
                    ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Group2__c, 
                    ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name ,
                    ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job_NTA_Info_Display__c
                    from ZVP_Sales_Distribution__c 
                    where  ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c >= today
                       and ZVP_Order_Product_Summary__r.ZVP_ATF_Status__c = 'Approved' 
                       and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jnIds]){
                    OPSIds.add(sd.ZVP_Order_Product_Summary__c);
                    mapOpsCont.put(sd.ZVP_Order_Product_Summary__c, sd.ZVP_Contract__c);
        }   // For ALl SD
        // Now Create Out Queue Records for Each Unique OPS Clipp Order Queue
        if ( OPSIds.size() > 0 ){
            for ( Id opsid: OPSIds){
                If ( outQueIds.contains(opsid) ){
                continue;       // Already in Queue - Skip this OPS 
                }
                lstOutQueueOrd.add( newOutQueue('Clipp Order', 'Approved', mapOpsCont.get(opsid) ,opsid) );
            }
        }

    }   // JNs

    if ( lstOutQueueOrd.size() > 0)
        insert lstOutQueueOrd;      // Insert Clipp Orders First 
    if ( lstOutQueueDist.size() > 0)
        insert lstOutQueueDist;     /// Insert Clipp Dist 
    if ( lstJNUpdate.size() > 0)
        update lstJNUpdate;

}

public Static ZVP_QO_INTERFACE__c newOutQueue(string Queue_Type, string action_type, 
                                           string Related_Record_Id, 
                                           string Data_Param_1){
                                              
            ZVP_QO_INTERFACE__c oq = new ZVP_QO_INTERFACE__c();
                                                
            oq.ZVP_Queue_Type__c =  Queue_Type;
            oq.ZVP_Action_Type__c = action_type;
            oq.ZVP_Related_Record_Id__c = Related_Record_Id;
            oq.ZVP_Data_Param_1__c = Data_Param_1;
            oq.Status__c = 'NEW';
            return oq;
}


public void Finish(Database.BatchableContext bc) {



}

//Database.executeBatch(new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue(), 200);
//Database.executeBatch(new bkjob_Batch_ClippOrdDist_to_SAP_OutQueue('a51O300000JW58lIAD'), 200);




}