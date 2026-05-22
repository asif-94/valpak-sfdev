@RestResource(urlMapping='/ProjectionsDeleteServiceInterface/*')
global with sharing class  sfRest_ProjectionsDeleteServiceInterface {
 //------------------------------------------------------------------------------
/*                          Class Document
1. SAP->SF Projections Job, JobNTA Delete Interface Service

/*                          Class History
SP153 - Create New Class to Set Delete on Job, JobNTA

*/
//------------------------------------------------------------------------------
	
 @HttpPost
 global static List<JobNTA> IntfPost(List<JobNTA> intfd) {

	 if ( intfd == null) {
		// intfd = new List<JobNTA>();
		// intfd.add(new JobNTA());
		 return intfd;
	 }
	 // Read all Jobs and JObs NTAs before Delete
	Set<String> jobset = new Set<String>();
	for (JobNTA jnd: intfd ){
		jobset.add(String.valueOf(jnd.job));
	}
	Set<String> jobExists = new Set<String>();
	for ( ZVP_Job__c j: [select id, Name from ZVP_Job__c where name in :jobset]){
		jobExists.add(j.Name);
	}
	for ( ZVP_JobNTA__c jn: [select id, Name from ZVP_JobNTA__c where ZVP_Job__r.Name in :jobset]){
		jobExists.add(jn.Name);
	}

	List<ZVP_Job__c> jobs = New List<ZVP_Job__c>();
	List<ZVP_JobNTA__c> jobntas = New List<ZVP_JobNTA__c>();
	for (JobNTA jnd: intfd ){
		if ( jnd.nta == null)	{	// Delete job
		ZVP_Job__c j = new ZVP_Job__c();
		j.Name = String.valueOf(jnd.job);
		j.ZVP_Delete_Flag__c = true;		// Delete Set
		if ( ! jobExists.contains(j.name) ) continue;	// Job Not Exists Skip Delete
		jobs.add(j);
		}
		else {		// Delete Job NTA
			ZVP_JobNTA__c jn = new ZVP_JobNTA__c();
			jn.Name = jnd.job + '-' + jnd.nta;
			jn.ZVP_Delete_Flag__c = true;		// Delete Set
			if ( ! jobExists.contains(jn.Name) ) continue;	// Job NTA Not Exists Skip Delete
			jobntas.add(jn);
		}
	}

	system.debug('Job Delete' + jobs);
	Integer i = -1;
	if ( jobs.size() > 0 ){
		Database.UpsertResult[] upsertResult = Database.upsert(jobs, ZVP_Job__c.Fields.Name, false);
	
		system.debug('upsertResult:' + upsertResult);
		
		for ( Database.UpsertResult ur: upsertResult){
			i++;
			if (!ur.isSuccess() ){
				intfd[i].Returncode = 9;
				intfd[i].ReturnMessage = ur.getErrors()[0].getMessage();
			}
		}		// Job Upsert Results
	}

 	system.debug('Job NTAss:' + jobntas);
	Integer j = i;
	if ( jobntas.size() > 0 ){ 
		Database.UpsertResult[] upsertResult2 = Database.upsert(jobntas, ZVP_JobNTA__c.Fields.Name, false);
		system.debug('JN upsertResult:' + upsertResult2);
		
		for ( Database.UpsertResult ur: upsertResult2){
			j++;
			if (!ur.isSuccess() ){
				intfd[j].Returncode = 9;
				intfd[j].ReturnMessage = ur.getErrors()[0].getMessage();
			}

		}		// Job NTA Upsert Results
	}

		return intfd;				// Return Final Results Back

 }

// Global Structure
  global class JobNTA {
	  global  Integer Job;
	  global  String nta;

	  global Integer Returncode	;
	  global String ReturnMessage	;    
  }

}