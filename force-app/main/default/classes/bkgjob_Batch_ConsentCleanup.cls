/*
 * Created by Elle Baird 09/28/2020
 * 
 * Code will batch process payment consents created in duplicate due to multiple clicks.  Cannot find a way to prevent.
 * Run every 5 minutes
 * 
 * 09-28-2020 Elle Baird Created class
 * 
 */
public without sharing class bkgjob_Batch_ConsentCleanup implements Database.batchable<sObject> {

	public string query;
    public datetime last_run_datetime;
    public datetime  current_datetime;

    public bkgjob_Batch_ConsentCleanup() {
        ZVP_Background_Job__c bkjob = [SELECT Id, ZVP_Last_Run_Data_Processed__c FROM ZVP_Background_Job__c WHERE ZVP_Apex_Class_Name__c = 'bkgjob_Batch_ConsentCleanup' LIMIT 1][0];
        if(bkjob <> null){    
            if(bkjob.ZVP_Last_Run_Data_Processed__c == null){
                last_run_datetime = date.today().addDays(-1);
            }else {
                last_run_datetime = bkjob.ZVP_Last_Run_Data_Processed__c;
            }  
        }
        current_datetime = datetime.now();
        //system.debug('EMB last_run_datetime: ' + last_run_datetime);
        
        query = 'SELECT Id, ZVP_Payment_Request__c ' +
            	'FROM ZVP_Payment_Consent__c ' +
            	'WHERE CreatedDate >= :last_run_datetime ' +
                'ORDER BY CreatedDate ' +  
            	'LIMIT 10000' ;
				
                
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

	public void execute(Database.BatchableContext BC,  list<ZVP_Payment_Consent__c> createdConsents) {
		
        
        
        //build list of Payment requests with duplicates
        set<Id> prIdsToCheck = CPQ_Utils.getIdSetFromList(createdConsents, 'ZVP_Payment_Request__c');
        list<AggregateResult> groupedResults = [SELECT ZVP_Payment_Request__c, COUNT(Id) ConsentCount 
            									FROM ZVP_Payment_Consent__c 
                                                WHERE ZVP_Payment_Request__c IN: prIdsToCheck
            									GROUP BY ZVP_Payment_Request__c 
            									HAVING COUNT(Id)> 1];
        
        
        set<Id> prIds = new set<Id>();
        for(AggregateResult ar : groupedResults){
            //system.debug('EMB Pr in agg result: ' + ar.get('ZVP_Payment_Request__c'));
            prIds.add((Id)ar.get('ZVP_Payment_Request__c'));        
        }
        
        //get payment consents
        list<ZVP_Payment_Consent__c> consents = new list<ZVP_Payment_Consent__c>();
        consents = [SELECT Id, ZVP_Payment_Request__c, Name, CreatedDate FROM ZVP_Payment_Consent__c WHERE ZVP_Payment_Request__c IN: prIds ORDER BY  ZVP_Payment_Request__c, Name];
        
        //track additional instances of consent for a payment request
        set<Id> prProcessed = new set<Id>();
        list<ZVP_Payment_Consent__c> consentsDel = new list<ZVP_Payment_Consent__c>();
        set<Id> consentsDelIds = new set<Id>();
        for(ZVP_Payment_Consent__c pc : consents){
            system.debug('EMB Payment Request: ' + pc.ZVP_Payment_Request__c + ' Consent: ' + pc.Name);
            if(prProcessed.contains(pc.ZVP_Payment_Request__c)){
                consentsDel.add(pc);
                consentsDelIds.add(pc.Id);
            } else{
                prProcessed.add(pc.ZVP_Payment_Request__c);
            }
        }
        
        //system.debug('EMB consentsDelIds size: ' + consentsDelIds.size());
        if(consentsDelIds.size() > 0){
            //get files for consents to be deleted
            list<ContentDocumentLink> docLinks = new list<ContentDocumentLink>();
            set<Id> fileIds = new set<Id>();
            list<ContentDocument> fileList = new list<ContentDocument>();
            docLinks = [SELECT Id, ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId IN: consentsDelIds];
            fileIds = CPQ_Utils.getIdSetFromList(docLinks, 'ContentDocumentId');
            fileList = [SELECT Id, Title FROM ContentDocument WHERE Id IN: fileIds];
            
            //delete duplicate files
        	if(fileList.size() > 0) Delete fileList;
            
            //delete duplicate consents
            if(consentsDel.size() > 0) Delete consentsDel;
        	
        }
    }    
                        
    public void finish(Database.BatchableContext BC) {
        ZVP_Background_Job__c job = [SELECT Id, ZVP_Last_Run_Data_Processed__c FROM ZVP_Background_Job__c WHERE ZVP_Apex_Class_Name__c = 'bkgjob_Batch_ConsentCleanup' LIMIT 1][0];
        if( job <> null){
        	job.ZVP_Last_Run_Data_Processed__c = current_datetime;
        	update job;
        }
        System.debug('Finish process Started');
    }
    
}