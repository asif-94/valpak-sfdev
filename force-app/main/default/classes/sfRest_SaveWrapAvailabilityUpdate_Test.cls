@isTest
public class sfRest_SaveWrapAvailabilityUpdate_Test
{
	
    @TestSetup
    static void setup() {
        Test.startTest();
        CPQ_TestUtils.TestData ClptestData = new  CPQ_TestUtils.TestData('Clipper'); //creates Test Data w/ Clipper Products

			ZVP_Zip_Code__c z1 = new ZVP_Zip_Code__c(); 
			z1.Name = '33761';
			z1.ZVP_State__c = 'FL';
			Z1.ZVP_City__c = 'Largo';
			z1.ZVP_Franchise__c = ClptestData.franchiseAccount.Id;
			insert z1;

			ZVP_FranchiseNTA__c nta1 = new ZVP_FranchiseNTA__c();
			nta1.ZVP_Franchise__c = ClptestData.franchiseAccount.Id;
			nta1.ZVP_NTA__c = '001';
			nta1.ZVP_Active__c = true;
			nta1.ZVP_PrimaryZip__c = '33761';
			nta1.ZVP_NTA_Name__c = 'Test AA Largo';
			insert nta1;

            ZVP_Job__c job = new ZVP_Job__c();
            job.Name = '661166';
            job.ZVP_MailDate__c = system.today().addDays(20);
            job.ZVP_Franchise__c = ClptestData.franchiseAccount.Id;
            insert job;

            ZVP_JobNTA__c jobnta = new ZVP_JobNTA__c();
            jobnta.Name = '661166-001';
            jobnta.ZVP_Job__c = job.id;
            insert jobnta;

        Test.stopTest();
    }
    public static testMethod void test1(){
        Test.startTest();

        List<sfRest_SaveWrapAvailabilityUpdate.WrapStatus> lstIntfd = new List<sfRest_SaveWrapAvailabilityUpdate.WrapStatus>();
        sfRest_SaveWrapAvailabilityUpdate.WrapStatus intfd = new sfRest_SaveWrapAvailabilityUpdate.WrapStatus();
        intfd.job = '661166';
        intfd.NTA = '001';
        intfd.Status_Indicator = '1,2,3,4';
        lstIntfd.add(intfd);

        sfRest_SaveWrapAvailabilityUpdate.IntfPost(lstIntfd);

        Test.stopTest();
    }
}