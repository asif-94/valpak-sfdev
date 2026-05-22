/*
 * Created by Elle Baird 8/12/2022
 * 
 * Code will batch process quotes modified since last run
 * 
 * 8/18/22	E Baird	query to exclude if accepted before 8/17/22 go live
 * 8/19/22	E Baird	query to exlucde if lastmodified by ops.  Amendments are created by SFINT
 * 8/22/22	E Baird	query to exclude if 
 */
public without sharing class bkgjob_Batch_QuoteInternalNotesCase implements Database.batchable<SObject> {
	public string query;
	public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public Date pastDate;
    
    public bkgjob_Batch_QuoteInternalNotesCase() {
        current_datetime = datetime.now(); // Keep Current Time
       // system.debug('current date time: ' + current_datetime);
        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
                    from ZVP_Background_Job__c
                    where Background_Job_Key__c  = 'RunQuoteInternalNotesCase'];
        if ( bkgjobs.size() > 0) {
            last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
         //   system.debug('last success: ' + last_success_Datetime);
        }
		
        pastDate = Date.today().addDays(-3);
        query = 'SELECT Id, ZVP_Internal_Notes__c, Name, SBQQ__Account__r.OwnerId, SBQQ__Opportunity2__r.CloseDate, CreatedById, LastModifiedById  ' +
				'FROM SBQQ__Quote__c  ' +
				'WHERE SBQQ__Status__c  = \'Accepted\' '+ 
            	' AND CreatedBy.Profile.Name <> \'0001c - Franchise Operations\' ' +
            	' AND ZVP_Last_Submit_for_Approval_By__r.Profile.Name <> \'0001c - Franchise Operations\' ' +
                ' AND LastModifiedBy.Profile.Name <> \'0001c - Franchise Operations\' ' +
             	' AND SBQQ__Account__r.ZVP_Franchise__r.ZVP_Automatic_Cases__c = TRUE ' +
            	' AND SBQQ__Opportunity2__r.CloseDate >= :pastDate ' +
                ' AND ZVP_External_Id__c = null ' +
            	' AND Id NOT IN (SELECT ZVP_Quote__c FROM Case WHERE Subject LIKE \'Q%Internal Notes\' ) '
            	 ;
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        //system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC, List<SBQQ__Quote__c> lstQuotes) {
        List<Case> lstCase = new List<Case>();
        Id CaseRecordTypeId = [SELECT Id FROM Recordtype WHERE DeveloperName = 'ZVP_Franchise_Operations'][0].Id;
      //  system.debug('record type ' + CaseRecordTypeId);
      //  system.debug('Quote list size: ' + lstQuotes.size());
        for(SBQQ__Quote__c q : lstQuotes){
            //checks that SOQL can't handle
            if(q.ZVP_Internal_Notes__c <> NULL){
                Case c = new case();
                c.Description = q.Name + ' Internal Notes';
                c.Subject = q.Name + ' Internal Notes';
                c.Type = 'Orders - Internal Notes';
                c.ZVP_Details__c = q.ZVP_Internal_Notes__c;
                c.ZVP_On_Behalf_Of__c = q.SBQQ__Account__r.OwnerId;
                c.ZVP_Requestor_User__c = q.SBQQ__Account__r.OwnerId;
                c.ZVP_Quote__c = q.Id;
                c.RecordTypeId = CaseRecordTypeId;
                lstCase.add(c);
            }
        }
        
        if(lstCase.size() > 0){
        	insert lstCase;
        }
    }    
                      
    public void finish(Database.BatchableContext BC) {
        // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
        if ( current_datetime != null) {
            List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunQuoteInternalNotesCase'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
         //   system.debug('last run updated');
            }
        update bkgjobs;
        }
        System.debug('Finished processing');
    }
}