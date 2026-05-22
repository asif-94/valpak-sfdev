@isTest
public class lwcJobNTAPicklistControllerTest {
	
    @testSetup
    static void createData(){
		CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();
        testData.createNTAData(1);
    }
    
    
    @isTest
    static void testJobNTA() {
        Id jobId = [SELECT Id FROM ZVP_Job__c LIMIT 1][0].Id;
        List<ZVP_JobNTA__c> ntaList = [SELECT Id FROM ZVP_JobNTA__c WHERE ZVP_Delete_Flag__c = FALSE AND ZVP_Job__c =: jobId];
        
        List<ZVP_JobNTA__c> ntaListTest = lwcJobNTAPicklistController.getJobNTAs(jobId);
        system.assertEquals(ntaList.size(), ntaListTest.size());
    }
}