public class lwcJobNTAPicklistController {
	
    @AuraEnabled(cacheable=true)
    public static List<ZVP_JobNTA__c> getJobNTAs(Id jobId){
        system.debug('jobId: ' + jobId);
        list<ZVP_JobNTA__c> JobNTAlist = [SELECT Id, ZVP_NTA__c FROM ZVP_JobNTA__c WHERE ZVP_Delete_Flag__c = FALSE AND ZVP_Job__c =: jobId ORDER BY ZVP_NTA__c];

       	return JobNTAlist;
    }
 //a53q0000000AZVEAA4 test id   
}