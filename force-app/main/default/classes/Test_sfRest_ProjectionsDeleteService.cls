@isTest
private class Test_sfRest_ProjectionsDeleteService
{
	public static Account f1 = TestFactory.CreateFranchiseAccount('9999');

	@isTest
	static void deletejobsTest1()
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

		 List<sfRest_ProjectionsDeleteServiceInterface.JobNTA> intfd = new List<sfRest_ProjectionsDeleteServiceInterface.JobNTA>();
		 sfRest_ProjectionsDeleteServiceInterface.JobNTA jn1 = new sfRest_ProjectionsDeleteServiceInterface.JobNTA();
		 jn1.job = 666666;
		 jn1.nta = 'AA';
		 intfd.add(jn1);
		 sfRest_ProjectionsDeleteServiceInterface.JobNTA jn2 = new sfRest_ProjectionsDeleteServiceInterface.JobNTA();
		 jn2.job = 666666;
		 intfd.add(jn2);		 
		 sfRest_ProjectionsDeleteServiceInterface.IntfPost(intfd);
		
	}
	
}