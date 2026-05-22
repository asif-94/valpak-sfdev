public without sharing class bkgjob_Sales_Distribution implements  Database.batchable<SObject>, Database.Stateful,  Database.AllowsCallouts  {

    Set<Id> ContIds = new Set<ID>();

    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public Integer rowsLimit;
    public Integer Records_per_Queue;
    public String query = 'select Id, Name from Contract where id in :ContIds ' ;

    public void init(String key){
        System.debug('Inside init method: Key: '+key+'..... ');
    }

    public bkgjob_Sales_Distribution() {
        current_datetime = datetime.now(); // Keep Current Time
        
        ZVP_Background_Job__c bk = new ZVP_Background_Job__c();
        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c,
            ZVP_Select_Rows_Limit__c, ZVP_Records_per_Queue__c 
            from ZVP_Background_Job__c
        where Background_Job_Key__c  = 'RunSFDC_Sales_Distribution'];
            if ( bkgjobs.size() > 0) {
        last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        bk = bkgjobs[0];
        }
        rowsLimit = (Integer) bk.ZVP_Select_Rows_Limit__c;
        Records_per_Queue = (Integer) bk.ZVP_Records_per_Queue__c;

        List<ZVP_Order_Product_Summary__c> lstOps = [SELECT Id, ZVP_Contract__c , LastModifiedDate
                                    from ZVP_Order_Product_Summary__c 
                                    where LastModifiedDate > :last_success_Datetime 
                                    and ZVP_Contract__c <> null 
                                    and ZVP_Latest_Order_Product__c <> null 
                                    order by LastModifiedDate 
                                    limit :rowsLimit];

        if ( lstOps.size() > 0){
        this.ContIds = CPQ_Utils.getIdSetFromList(lstOps, 'ZVP_Contract__c');
        
        Integer records = lstOps.size() - 1;
        if (records >= 0 ) {
            current_datetime = lstOps[records].LastModifiedDate;
            }
        }// OPS Read
       

    }
    

    public bkgjob_Sales_Distribution(Set<Id> ContractIds) {
        this.ContIds = ContractIds;
    }
    public bkgjob_Sales_Distribution(Id ContractId) {
        this.ContIds.add(ContractId);
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<Contract> lstCont) {
       // Set<Id> CIds = CPQ_Utils.getIdSetFromList(lstCont, 'Id');
       // AlljobNTAIds.addAll(OrderProduct_Summary(CIds));
       List<Id> scopeRecordIds = new List<Id>();
       for (Contract con : lstCont) {
        scopeRecordIds.add(con.Id);
       }
       
        System.enqueueJob(new bkgjob_Sales_Distribution_q(scopeRecordIds, Records_per_Queue ));

         
    }   // Batch Execute End
    
    public static Void OrderProduct_Summary(Set<Id> CIds) {
        //List<Id> jobNTAIds = new List<Id>();
        // Delete if any Job NTA Sel is Null (These are Deleted Job NTA Sel Data )
                delete [SELECT Id, ZVP_Contract__c, ZVP_Job_NTA_Selection__c
                from ZVP_Sales_Distribution__c 
                where ZVP_Contract__c in :CIds
                and ZVP_Job_NTA_Selection__c = null];
        Set<Id> jobNTAIdsResend = new Set<Id>();

        List<ZVP_Order_Product_Summary__c> lstOps = [select Id, Name, ZVP_Start_Date__c,
            ZVP_Product_Code__c, ZVP_Quantity__c, ZVP_End_Date__c, ZVP_Contract__c,
            ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c,  
            ZVP_Sales_Line_Header__c
        from ZVP_Order_Product_Summary__c 
        where ZVP_Contract__c in :CIds
        and ZVP_Latest_Order_Product__r.Product2.Family like '%Print'
 //       and ZVP_Latest_Order_Product__r.SBQQ__RequiredBy__c != null
        and ZVP_Quantity__c > 0 
        and ZVP_Sales_Line_Header__c <> null 
        and ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c in ('Local', 'Outbound' )
        limit 10000];
        Set<Id> SLHIds = CPQ_Utils.getIdSetFromList(lstOps, 'ZVP_Sales_Line_Header__c');
        
        List<ZVP_Sales_Distribution__c> lstSD_toDelete = new List<ZVP_Sales_Distribution__c>();
        List<ZVP_Sales_Distribution__c> lstSD_toInsert = new List<ZVP_Sales_Distribution__c>();


            List<ZVP_Sales_Distribution__c> lstSD = [SELECT Id, ZVP_Contract__c, 
                                    ZVP_Job_NTA_Selection__c,
                                    ZVP_Order_Product_Summary__c , 
                                    ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c, 
                                    ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c, 
                                    ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Processed_Time_Dist_to_SAP__c
                                    from ZVP_Sales_Distribution__c 
                                    where ZVP_Contract__c in :CIds limit 10000];
           // Set<Id> SDIds = CPQ_Utils.getIdSetFromList(lstSD, 'Id');


        // Read Job NTA Selection for the SLH
        List<ZVP_Job_NTA_Selection__c> lstJNSs = [ select Id, Name,
                ZVP_Distribution_Type__c,
                ZVP_Distribution_Version__c, ZVP_Sales_Line_Header__c,
                ZVP_JobNTA__c, ZVP_JobNTA__r.ZVP_Job__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c ,
                ZVP_JobNTA__r.ZVP_Processed_Time_Dist_to_SAP__c,
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c
                from ZVP_Job_NTA_Selection__c 
                    where ZVP_Sales_Line_Header__c in :SLHIds
                    and ZVP_Pending_Delete__c = false
                    and ZVP_Pending_Add__c = false 
                    and ZVP_Distribution_Version__r.ZVP_Pending_Add__c = false
                    and ZVP_Distribution_Version__r.ZVP_Pending_Delete__c = false 
                    Limit 50000 ];

        Map<String,List<SObject>> mapJNS = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstJNSs, 'ZVP_Sales_Line_Header__c');
        

        // Prepare New Data
        Set<String> newOPSJNS  = New Set<String>();
        Set<String> oldOPSJNS  = New Set<String>();
        for ( ZVP_Sales_Distribution__c sd: lstSD ){
            oldOPSJNS.add(sd.ZVP_Order_Product_Summary__c + ':' + sd.ZVP_Job_NTA_Selection__c);
        }
        for ( ZVP_Order_Product_Summary__c ops: lstOps){
            if ( mapJNS.get(ops.ZVP_Sales_Line_Header__c) == null) continue;
            for (SObject jnsSObject : mapJNS.get(ops.ZVP_Sales_Line_Header__c)){
                ZVP_Job_NTA_Selection__c jns = (ZVP_Job_NTA_Selection__c) jnsSObject;
                if ( ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c <> jns.ZVP_Distribution_Type__c )
                    continue;   // Dist Type Not Matched (Loc/Outbound)

                ZVP_Sales_Distribution__c SD = new ZVP_Sales_Distribution__c();
                sd.ZVP_Contract__c = ops.ZVP_Contract__c;
                sd.ZVP_Order_Product_Summary__c = ops.Id;
                sd.ZVP_Job_NTA_Selection__c = jns.Id;
                if ( !oldOPSJNS.contains(sd.ZVP_Order_Product_Summary__c + ':' + sd.ZVP_Job_NTA_Selection__c)){
                    lstSD_toInsert.add(SD);
                    
                    jobNTAIdsResend.add(jns.ZVP_JobNTA__c);
                  
                    
                }
                newOPSJNS.add(sd.ZVP_Order_Product_Summary__c + ':' + sd.ZVP_Job_NTA_Selection__c);
                // Collect Job Ids to Process Summaries
                //if ( jns.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c  >= system.today()   ){    // Only Future Job NTAs 
                //    jobNTAIds.add(jns.ZVP_JobNTA__c);
                //}   
                
            }   // JNS
        }   // Ops

        for ( ZVP_Sales_Distribution__c sd: lstSD ){
            if ( !newOPSJNS.contains(sd.ZVP_Order_Product_Summary__c + ':' + sd.ZVP_Job_NTA_Selection__c)){
                lstSD_toDelete.add(sd);
               
                jobNTAIdsResend.add(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c);
              
                
            }
        }
        // Delete Old Data
        if ( lstSD_toDelete.size() > 0) {
            delete lstSD_toDelete;
        }
        // Insert New Combination
        if ( lstSD_toInsert.size() > 0)  {
            insert lstSD_toInsert;
        } 
        
        // Reset Processed Date Time for Clipper NTAs
        List<ZVP_JobNTA__c> jobNTAtoResend = [select Id, Name, ZVP_Processed_Time_Dist_to_SAP__c
                            from ZVP_JobNTA__c 
                            where id in :jobNTAIdsResend
                            and ZVP_Processed_Time_Dist_to_SAP__c != null
                            and ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true ]; 
        for ( ZVP_JobNTA__c jnta : jobNTAtoResend   ){
            jnta.ZVP_Processed_Time_Dist_to_SAP__c = null;
        }
        if ( jobNTAtoResend.size() > 0)
            update jobNTAtoResend;

        
    } // Process

    public void finish(Database.BatchableContext BC) {
         // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
        if ( current_datetime != null) {
            List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunSFDC_Sales_Distribution'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;
        
        }
        /*
        if ( AlljobNTAIds.size() > 0){
            Set<Id> uniqueJobNTAIds = new Set<Id>(AlljobNTAIds);
            Database.executeBatch(new bkgjob_JobNTA_Summary(uniqueJobNTAIds), 1);
        }
            */
        System.debug('Finished processing');
       
    }

 //   Database.executeBatch(new bkgjob_Sales_Distribution('<contractId>'), 1);




}