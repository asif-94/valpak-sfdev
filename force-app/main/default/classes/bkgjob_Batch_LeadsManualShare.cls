/*
This Program Will Run Leads W/o Activity Since 60 Days and Add Manual Sharing thru Apex Sharing Process
so Franchise Users Can View Leads
* This Cod Filter Lead Owner Profile SDR Profile
*/
public without sharing class bkgjob_Batch_LeadsManualShare implements Database.batchable<SObject> {

	public string query;
    public String last_actvity_days_str = '60';
    public bkgjob_Batch_LeadsManualShare() {
        ZVP_Background_Job__c bkjob = [SELECT Id, ZVP_Str_Param_1__c, ZVP_Last_Run_Data_Processed__c
                FROM ZVP_Background_Job__c 
                WHERE ZVP_Apex_Class_Name__c = 'bkgjob_Batch_LeadsManualShare' 
                LIMIT 1][0];
        if(bkjob <> null && bkjob.ZVP_Str_Param_1__c <> null){
            last_actvity_days_str = bkjob.ZVP_Str_Param_1__c;
        }
        query = 'select Id, Name , LastActivityDate , Owner.Name, owner.Profile.Name,' +
                ' ZVP_Franchise__r.Name , ZVP_Franchise__r.AccountNumber ' +
                ' from Lead where RecordType.DeveloperName = \'ZVP_Franchise_Lead\' ' +
                ' and owner.Profile.Name like \'%SDR%ISR%\' ' +
                ' and IsConverted = false and LastActivityDate <> null ' +
                ' and ZVP_Franchise__r.ZVP_Franchise_Default_Owner__c <>  null' +
                ' and ZVP_Franchise__r.ZVP_Franchise_Status__c = \'Owned & Operated\' ' +
                ' and LastActivityDate <= LAST_N_DAYS:' +  last_actvity_days_str ;
           system.debug('query:' + query);     
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<Lead> lstlead) {

        run_LeadsManualShare(lstlead);
    }

    public static void run_LeadsManualShare( List<Lead> lstlead) {
        // Now For Each Leads Find the Franchise Group and Share with that Group
        List<shareObjectManuallytoUser.objectShareRequest> lstreq = new List<shareObjectManuallytoUser.objectShareRequest>();

   
        for (Lead l: lstlead){
            String grpName = l.ZVP_Franchise__r.AccountNumber + '-Programmatic Share';
            system.debug('Grp Name:' + grpName);
            Group g = Util.getGrpbyName(grpName);
            System.debug('Group:' + g);
            System.debug('Group:' + Util.mapGrpbyName.get(grpName));
            
            if ( g == null) continue;      // Skip If No Program Group

            shareObjectManuallytoUser.objectShareRequest req = new shareObjectManuallytoUser.objectShareRequest();
            req.shareObjectName = 'LeadShare';
            req.recordId = l.id;
            req.userId = g.id;
            req.accesslevel = 'Edit';
            req.parentIdFieldName = 'LeadId';
            req.accesslevelFieldName = 'LeadaccessLevel';
            lstreq.add(req);
             
        }
        if ( lstreq.size() > 0)
            shareObjectManuallytoUser.shareObjectManuallytoUsers(lstreq);

    }    

    public void finish(Database.BatchableContext BC) {
    }
    
}