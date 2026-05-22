public without sharing class bkgjobBatchRollUp implements Database.batchable<SObject>, Database.RaisesPlatformEvents {
    public String query;
    public String bkgjobKey;
    public String RollUpKey;
    public Set<id> Pids;

    public bkgjobBatchRollUp() {
        query =   'select id from User where isactive = true Limit 1';       
    }
    public bkgjobBatchRollUp(String bkgKey) {
        this.bkgjobKey = bkgKey;
        ZVP_Background_Job__c bkjob = [select Id, Name, Background_Job_Key__c, 
                ZVP_Str_Param_1__c, ZVP_Str_Param_2__c, ZVP_Last_AsyncApexJobId__c ,
                ZVP_Query_to_Archive__c, ZVP_Active__c, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c 
            where  Background_Job_Key__c =  :bkgjobKey ];

        this.RollUpKey = bkjob.ZVP_Str_Param_1__c.trim();

        List<ZVP_Rollup_Setup__c> lstsetup = new List<ZVP_Rollup_Setup__c>();
        lstsetup = [ select Id, Name, ZVP_Child_Object__c, ZVP_Child_Object_Field__c,
                ZVP_Child_Object_Filter__c, ZVP_Lookup_Field__c,  ZVP_Parent_Object__c,
                Parent_Object_Field__c, ZVP_Function__c , ZVP_RollUp_Last_Run__c,
                ZVP_Last_N_Days_Modified__c, ZVP_Row_Limit__c
        from ZVP_Rollup_Setup__c
        where ZVP_RollUp_Key__c = :this.RollUpKey 
        and ZVP_Active__c = true
        Limit 1 ];
        system.debug('lstsetup' + lstsetup);
        if ( lstsetup.size() == 0 ) return;     // Not Active Setup
        ZVP_Rollup_Setup__c setup = lstsetup[0];

        Pids =  ZVP_Call_Custom_RollUp.get_ParentIds_Rollup(this.RollUpKey);

        query =  'select id ' + 
                ' From  ' + setup.ZVP_Parent_Object__c +
                ' where Id in :Pids ';

    }  
    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    
    public void execute(Database.BatchableContext BC, List<Sobject> lstdata ) {
        Set<id> ids = new Set<id>();
        Set<id> Pids = new Set<id>();
        for(SObject s: lstdata){
            Pids.add((Id) s.get('Id'));
        }
        ZVP_Call_Custom_RollUp.callCustomRollUpNow(RollUpKey, ids, Pids);

    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');
        ZVP_Call_Custom_RollUp.update_lastRunDt(this.RollUpKey);

    }

}