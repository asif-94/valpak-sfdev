public without sharing class bkgjobTransferOwner implements Database.batchable<SObject>, Database.RaisesPlatformEvents  {

    public String query;
    public string parentRelation;
    public string objName;

    public bkgjobTransferOwner() {
        query =   null;          
    }

    public bkgjobTransferOwner(String bkgjobKey) {

        ZVP_Background_Job__c bkjob = [select Id, Name, Background_Job_Key__c, 
                ZVP_Str_Param_1__c, ZVP_Str_Param_2__c,
                ZVP_Query_to_Archive__c, ZVP_Active__c, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c 
            where  Background_Job_Key__c =  :bkgjobKey];
        this.objName = bkjob.ZVP_Str_Param_1__c.trim();
        this.parentRelation = bkjob.ZVP_Str_Param_2__c.trim();

        query =  'select id,  ownerid, ' + 
                this.parentRelation +    '.OwnerId  '   +
                ' From  ' + this.objName +
                ' where ZVP_is_Parent_Owner_Same__c = false ';
        if ( bkjob.ZVP_Query_to_Archive__c <> null) {
            query += ' ' + bkjob.ZVP_Query_to_Archive__c ;
        }
        query += ' LIMIT 10000  ';        // Read Max 10000 Records
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    
    public void execute(Database.BatchableContext BC, List<Sobject> lstdata ) {
    
        for(SObject s: lstdata){
            SObject parentObj = (SObject)s.getSobject(this.parentRelation);
            s.put('ownerid', parentObj.get('OwnerId'));
        }
        update lstdata;
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');

    }
    

/* Run Following to Execute Once
	Database.executeBatch(new bkgjobTransferOwner(), 1);
*/
    
}