@isTest
private class Test_sfRest_ProjectionsUpsertService
{
	@TestSetup
    static void setup() {
        Test.startTest();
			Account f1 = TestFactory.CreateFranchiseAccount('9999');

			ZVP_Zip_Code__c z1 = new ZVP_Zip_Code__c(); 
			z1.Name = '33761';
			z1.ZVP_State__c = 'FL';
			Z1.ZVP_City__c = 'Largo';
			z1.ZVP_Franchise__c = f1.id;
			insert z1;

			ZVP_FranchiseNTA__c nta1 = new ZVP_FranchiseNTA__c();
			nta1.ZVP_Franchise__c = f1.id;
			nta1.ZVP_NTA__c = 'AA';
			nta1.ZVP_Active__c = true;
			nta1.ZVP_PrimaryZip__c = '33761';
			nta1.ZVP_NTA_Name__c = 'Test AA Largo';
			insert nta1;

		Test.stopTest();
	}

	@isTest
	static void  CreeateProjTest1()
	{
	sfRest_ProjectionsUpsertServiceInterface.projdata pjdata = new sfRest_ProjectionsUpsertServiceInterface.projdata();
		pjdata.jobs = new List<sfRest_ProjectionsUpsertServiceInterface.jobdata>();
		sfRest_ProjectionsUpsertServiceInterface.jobdata j = new sfRest_ProjectionsUpsertServiceInterface.jobdata( );
		j.job = '666666';
		j.franchise = '0000009999';
		pjdata.jobs.add(j);
		pjdata.jobntas = new List<sfRest_ProjectionsUpsertServiceInterface.jobntadata>();
		sfRest_ProjectionsUpsertServiceInterface.jobntadata jn = new sfRest_ProjectionsUpsertServiceInterface.jobntadata();
		jn.job = j.job;
		jn.nta = 'AA';
		jn.jobnta = '666666-AA';
		pjdata.jobntas.add(jn);
		pjdata.jobdlns = new List<sfRest_ProjectionsUpsertServiceInterface.jobdeadlinedata>();
		sfRest_ProjectionsUpsertServiceInterface.jobdeadlinedata jd = new sfRest_ProjectionsUpsertServiceInterface.jobdeadlinedata();
		jd.job =  j.job;
		jd.job_dlnid = '666666-30';
		pjdata.jobdlns.add(jd);

		sfRest_ProjectionsUpsertServiceInterface.IntfPost(pjdata );

	}
}