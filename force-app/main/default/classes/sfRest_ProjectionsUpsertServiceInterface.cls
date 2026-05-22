@RestResource(urlMapping='/ProjectionsUpsertServiceInterface/*')
global with sharing class  sfRest_ProjectionsUpsertServiceInterface {
 //------------------------------------------------------------------------------
/*                          Class Document
1. SAP->SF Projections Job, JobNTA Job Deadlines Upsert Interface Service

/*                          Class History
SP153 - Create New Class to Set Update/Insert on Job, JobNTA, Job Deadlines
SP195 - Add Clipper Fileds
*/
//------------------------------------------------------------------------------
	
@HttpPost
global static projdata IntfPost(projdata intfd) {
	Schema.SObjectField jobkeyField = ZVP_Job__c.Fields.Name;
	Schema.SObjectField jobNTAkeyField = ZVP_JobNTA__c.Fields.Name;
	Schema.SObjectField jobDeadlinekeyField = ZVP_JobDeadline__c.Fields.Name;

	if ( intfd == null ) {
		return intfd;
	}
	
	Set<Id> franIds = New Set<Id>();

// 1. Fill Jobs and Upsert First
List<ZVP_Job__c> jobs = New List<ZVP_Job__c>();
	for (jobdata jd: intfd.jobs ){
		ZVP_Job__c j = new ZVP_Job__c();
		j.Name = jd.job;
		j.ZVP_MailDate__c = jd.maildate;
		j.ZVP_Franchise__c	 = util.getFranbyExtId(jd.franchise).id;
		j.ZVP_NumberofNTAs__c	 = jd.number_of_ntas;
		j.ZVP_JobQuantity__c	 = jd.job_quantity;
		j.ZVP_Country__c	 = jd.country;
		j.ZVP_MP_YEAR__c	 = jd.mp_year;
		j.ZVP_MP_MONTH__c	 = jd.mp_month;
		j.ZVP_MP_CYCLE__c	 = jd.mp_cycle;
		j.ZVP_InhomeDt1__c	 = jd.inhomedt1;
		j.ZVP_inhomedt2__c	 = jd.inhomedt2;
		j.ZVP_inhomedt3__c	 = jd.inhomedt3;
		j.ZVP_inhomedt4__c	 = jd.inhomedt4;
		j.ZVP_inhomedt5__c	 = jd.inhomedt5;
		j.ZVP_oop_plndt__c	 = jd.oop_plndt;
		j.ZVP_oop_actdt__c	 = jd.oop_actdt;
		j.ZVP_iw_flag__c = (jd.iw_flag == 'X') ? true : false;
		j.ZVP_unique_ver__c	 = (jd.unique_ver == 'X') ? true : false;
		j.ZVP_IW_Sponsor__c	 = jd.iw_sponsor ;
		j.ZVP_JobStatus__c	 = jd.job_status;
		j.ZVP_InsDeadline_DT__c	 = Util.StringtoDateTime(jd.ins_deadline);
		j.ZVP_sig_lofdt__c	 =  Util.StringtoDateTime(jd.sig_lofdt);
		j.ZVP_sig_npnlofdt__c	 =  Util.StringtoDateTime(jd.sig_npnlofdt);
		j.ZVP_sig_atpdt__c	 =  Util.StringtoDateTime(jd.sig_atpdt);
		j.ZVP_nsig_lofdt__c	 =  Util.StringtoDateTime(jd.nsig_lofdt);
		j.ZVP_nsig_npnlofdt__c	 =  Util.StringtoDateTime(jd.nsig_npnlofdt);
		j.ZVP_nsig_atpdt__c	 =  Util.StringtoDateTime(jd.nsig_atpdt);
		j.ZVP_si_lofdt__c	 =  Util.StringtoDateTime(jd.si_lofdt);
		j.ZVP_si_atpdt__c	 =  Util.StringtoDateTime(jd.si_atpdt);
		j.ZVP_mrcimp_lofdt__c	 =  Util.StringtoDateTime(jd.mrcimp_lofdt);
		j.ZVP_mrcimp_npnlofdt__c	 = Util.StringtoDateTime(jd.mrcimp_npnlofdt);
		j.ZVP_mrcimp_atpdt__c	 =  Util.StringtoDateTime(jd.mrcimp_atpdt);
		j.ZVP_ncfccir_lofdt__c	 =  Util.StringtoDateTime(jd.ncfccir_lofdt);
		j.ZVP_ncfccir_npnlofdt__c	 =  Util.StringtoDateTime(jd.ncfccir_npnlofdt);
		j.ZVP_ncfccir_atpdt__c	 =  Util.StringtoDateTime(jd.ncfccir_atpdt);
		j.ZVP_onpak_lofdt__c	 =  Util.StringtoDateTime(jd.onpak_lofdt);
		j.ZZVP_ONPAK_NPNLOFDT__c	 =  Util.StringtoDateTime(jd.onpak_npnlofdt);
		j.ZVP_onpak_atpdt__c	 =  Util.StringtoDateTime(jd.onpak_atpdt);

		j.ZVP_PlusOne_LOF__c	 =  Util.StringtoDateTime(jd.plusone_lofdt);
		j.ZVP_PlusOne_NPN_LOF__c	 =  Util.StringtoDateTime(jd.plusone_npnlofdt);
		j.ZVP_PlusOne_ATP__c	 =  Util.StringtoDateTime(jd.plusone_atpdt);
		j.ZVP_Brand__c			= util.cleanupString(jd.brand);
		j.ZVP_Description__c = util.cleanupString(jd.description);

		j.ZVP_ONPAK_APPR_PRFDT__c	 =  Util.StringtoDateTime(jd.ONPAK_APPR_PRFDT);
		j.ZVP_NSIG_APPR_PRFDT__c	 =  Util.StringtoDateTime(jd.NSIG_APPR_PRFDT);
		j.ZVP_SIG_APPR_PRFDT__c	 =  Util.StringtoDateTime(jd.SIG_APPR_PRFDT);
		j.ZVP_PLUSONE_APPR_PRFDT__c	 =  Util.StringtoDateTime(jd.PLUSONE_APPR_PRFDT);
		j.ZVP_NCFCCIR_APPR_PRFDT__c	 =  Util.StringtoDateTime(jd.NCFCCIR_APPR_PRFDT);

		j.ZVP_OPP_LEGACY_PRN_DLN__c	 = jd.OPP_LEGACY_PRN_DLN;
		j.ZVP_OPP_DIGEST_PRN_DLN__c	 = jd.OPP_DIGEST_PRN_DLN;
		j.ZVP_ONPAGE_LEGACY_PRN_DLN__c	 = jd.ONPAGE_LEGACY_PRN_DLN;
		j.ZVP_ONPAGE_DIGEST_PRN_DLN__c	 = jd.ONPAGE_DIGEST_PRN_DLN;
		j.ZVP_ONPAGE_INTG_PRN_DLN__c	 = jd.ONPAGE_INTG_PRN_DLN;

		j.ZVP_Delete_Flag__c = false;	// Remove Delete if any
		jobs.add(j);
		franIds.add(j.ZVP_Franchise__c);
	}
	// Read all Franchise NTA, so Each Job NTA can assign Franchise NTA Lookup
	Map<String,ZVP_FranchiseNTA__c> franNTAs = new Map<String,ZVP_FranchiseNTA__c>();
	for ( SObject s: [ Select Id,  Name,ZVP_Franchise__c , ZVP_NTA__c From ZVP_FranchiseNTA__c WHERE ZVP_Franchise__c in :franIds ] ){
		ZVP_FranchiseNTA__c fn = (ZVP_FranchiseNTA__c) s;
		franNTAs.put(fn.ZVP_Franchise__c + '-' + fn.ZVP_NTA__c, fn); 	// Franchsie 18 dig Id - NTA

	}

	map<String, ZVP_Job__c> jobmap = new Map<String, ZVP_Job__c>();
	Database.UpsertResult[] upsertResult = Database.upsert(jobs, jobkeyField, false);
	system.debug('Jobs:' + jobs);
	system.debug('upsertResult:' + upsertResult);
	Integer i = -1;
	for ( Database.UpsertResult ur: upsertResult){
		i++;
		if (!ur.isSuccess() ){
			intfd.jobs[i].Returncode = 9;
			intfd.jobs[i].ReturnMessage = ur.getErrors()[0].getMessage();
		}
		else
			jobmap.put( jobs[i].Name, jobs[i] );
	}		// Job Upsert Results
// 2. Fill Job NTAs and Upsert with Job Id Link
	List<ZVP_JobNTA__c> jobntas = New List<ZVP_JobNTA__c>();
	for (jobntadata jnd: intfd.jobntas ){
		ZVP_JobNTA__c jn = new ZVP_JobNTA__c();
		jn.Name = jnd.jobnta;
		jn.ZVP_Job__c = jobmap.get(jnd.job).Id;
		jn.ZVP_NTA__c = jnd.nta;
		jn.ZVP_NTA_Desc__c = jnd.nta_desc;
		jn.ZVP_NTA_Qty__c = jnd.nta_qty;
		jn.ZVP_JOBNTA_Status__c = jnd.job_nta_status;
		jn.ZVP_Env_MATNR__c = jnd.env_matnr;
		jn.ZVP_PlusOne_OptOut__c = jnd.plusone_optout == 'X';
		jn.ZVP_Legacy_Issue__c	= util.cleanupString(jnd.legacy_issue_num);
		jn.ZVP_Number_of_Pages__c = jnd.num_pages;
		jn.ZVP_Number_of_Off_Page_allowed__c = jnd.num_off_allowed;
		jn.ZVP_Number_of_DML_allowed__c = jnd.num_dml_allowed;
		jn.ZVP_Projected_Quantity__c = jnd.projected_qty;
		jn.ZVP_Actual_Quantity__c = jnd.actual_qty;

		jn.ZVP_Number_of_Scheduled_Pages__c = jnd.SCH_PAGES;
		jn.ZVP_Number_of_Actual_Pages__c = jnd.ACT_PAGES;
		jn.ZVP_Default_Exp_Date__c = jnd.DEFAULT_EXPDATE;
		jn.ZVP_Issue_Link__c = jnd.ISSUE_LINK;
		jn.ZVP_Requested_Drop_Date__c = jnd.REQ_DROPDATE;
		jn.ZVP_UV_Cover__c = (jnd.UVCOVER == 'X') ? true :false;
		jn.ZVP_Insert_Facility__c = jnd.INSERT_FACILITY;
		jn.ZVP_Off_Page_Printer__c = jnd.OFFPAGE_PRINTER;
		jn.ZVP_Compiler__c = jnd.COMPILER;
		jn.ZVP_Final_Drop__c = jnd.FINAL_DROP;
		jn.ZVP_Notes__c = jnd.CLIPPNOTES;
		jn.ZVP_Procure_Vendor__c = jnd.VENDOR;
		jn.ZVP_List_Vendor__c = jnd.LIST_VENDOR;
		jn.ZVP_Not_Addressed__c = jnd.NOT_ADDRESSED;


		String key = jobmap.get(jnd.job).ZVP_Franchise__c + '-' + jnd.NTA;
		jn.ZVP_FranchiseNTA_Lookup__c = (franNTAs.get(key) != null ) ? franNTAs.get(key).id : null;
		
		jn.ZVP_Delete_Flag__c = false;		// Remove Delete if any
		jobntas.add(jn);
	}
	Database.UpsertResult[] upsertResult2 = Database.upsert(jobntas, jobNTAkeyField, false);
	system.debug('Job NTAss:' + jobntas);
	system.debug('JN upsertResult:' + upsertResult2);
	Integer j = -1;
	for ( Database.UpsertResult ur: upsertResult2){
		j++;
		if (!ur.isSuccess() ){
			intfd.jobntas[j].Returncode = 9;
			intfd.jobntas[j].ReturnMessage = ur.getErrors()[0].getMessage();
		}

	}		// Job NTA Upsert Results


// 3. Fill Job Deadlines and Upsert with Job Id Link
	List<ZVP_JobDeadline__c> jobdlns = New List<ZVP_JobDeadline__c>();
	for (jobdeadlinedata jdd: intfd.jobdlns ){
		ZVP_JobDeadline__c jd = new ZVP_JobDeadline__c();
		jd.Name = jdd.job_dlnid;
		jd.ZVP_Job__c = jobmap.get(jdd.job).id;
		jd.ZVP_Dln_DT__c = Util.StringtoDateTime( jdd.dln_dttime);
		jd.ZVP_Dln_Days__c = jdd.dln_days;
		jd.ZVP_Deadline_Desc__c = jdd.deadline_desc;
		jd.ZVP_Group__c = jdd.dln_group;
		jd.ZVP_DLN_ID__c = jdd.dln_id;
		jd.ZVP_Type__c = jdd.dln_type;

		jobdlns.add(jd);
	}
	Database.UpsertResult[] upsertResult3 = Database.upsert(jobdlns, jobDeadlinekeyField, false);
	system.debug('Job DLNs:' + jobdlns);
	system.debug('JD upsertResult:' + upsertResult3);
	Integer k = -1;
	for ( Database.UpsertResult ur: upsertResult3){
		k++;
		if (!ur.isSuccess() ){
			intfd.jobdlns[k].Returncode = 9;
			intfd.jobdlns[k].ReturnMessage = ur.getErrors()[0].getMessage();
		}

	}		// Job DLN Upsert Results


	return intfd;				// Return Final Results Back


}
//------------------------------------------------------------------------------

// Global Structure
global class projdata {
	global List<jobdata> jobs = new List<jobdata>();
	global List<jobntadata> jobntas = new List<jobntadata>();
	global List<jobdeadlinedata> jobdlns = new List<jobdeadlinedata>();

    
	}
//------------------------------------------------------------------------------

global class jobdata {
	global  	String	job	;
	global  	String	franchise	;
	global  	Date	maildate	;
	global  	Integer	number_of_ntas	;
	global  	Integer	job_quantity	;
	global  	String	country	;
	global  	Integer	mp_year	;
	global  	Integer	mp_month	;
	global  	Integer	mp_cycle	;
	global  	Date	inhomedt1	;
	global  	Date	inhomedt2	;
	global  	Date	inhomedt3	;
	global  	Date	inhomedt4	;
	global  	Date	inhomedt5	;
	global  	Date	oop_plndt	;
	global  	Date	oop_actdt	;
	global  	String	iw_flag	;
	global  	String	unique_ver	;
	global  	String	iw_sponsor	;
	global  	String	job_status	;
	global  	String	ins_deadline	;
	global  	String	sig_lofdt	;
	global  	String	sig_npnlofdt	;
	global  	String	sig_atpdt	;
	global  	String	nsig_lofdt	;
	global  	String	nsig_npnlofdt	;
	global  	String	nsig_atpdt	;
	global  	String	si_lofdt	;
	global  	String	si_atpdt	;
	global  	String	mrcimp_lofdt	;
	global  	String	mrcimp_npnlofdt	;
	global  	String	mrcimp_atpdt	;
	global  	String	ncfccir_lofdt	;
	global  	String	ncfccir_npnlofdt	;
	global  	String	ncfccir_atpdt	;
	global  	String	onpak_lofdt	;
	global  	String	onpak_npnlofdt	;
	global  	String	onpak_atpdt	;
	global  	String	plusone_atpdt	;
	global  	String	plusone_lofdt	;
	global  	String	plusone_npnlofdt	;
	global  	String	brand	;
	global  	String	description	;

	global  	String	ONPAK_APPR_PRFDT;
	global  	String	NSIG_APPR_PRFDT;
	global  	String	SIG_APPR_PRFDT;
	global  	String	PLUSONE_APPR_PRFDT;
	global  	String	NCFCCIR_APPR_PRFDT;

	global  	Date	OPP_LEGACY_PRN_DLN;
	global  	Date	OPP_DIGEST_PRN_DLN;
	global  	Date	ONPAGE_LEGACY_PRN_DLN;
	global  	Date	ONPAGE_DIGEST_PRN_DLN;
	global  	Date	ONPAGE_INTG_PRN_DLN;

	global Integer Returncode	;
	global String ReturnMessage	;	
	}
global class jobntadata {
	global  	String	jobnta	;
	global  	String	job	;
	global  	String	nta	;
	global  	String	nta_desc	;
	global  	String	job_nta_status	;
	global  	Integer	nta_qty	;
	global  	String	env_matnr	;
	global		String plusone_optout;
	global		String legacy_issue_num;
	global		Integer num_pages;
	global		Integer num_off_allowed;
	global		Integer num_dml_allowed;
	global		Integer projected_qty;
	global		Integer actual_qty;
	global		Integer SCH_PAGES;
	global 		Integer ACT_PAGES;
	global		Date 	DEFAULT_EXPDATE;
	global  	String	ISSUE_LINK;
	global  	Date	REQ_DROPDATE;
	global  	String	UVCOVER;
	global  	String	INSERT_FACILITY;
	global  	String	OFFPAGE_PRINTER;
	global  	String	COMPILER;
	global  	String	FINAL_DROP;
	global  	String	CLIPPNOTES;
	global  	String	VENDOR;
	global  	String	NOT_ADDRESSED;
	global  	String	LIST_VENDOR;

	global Integer Returncode	;
	global String ReturnMessage	;	
 
  }
global class jobdeadlinedata {
	global  	String	job_dlnid	;
	global  	String	job	;
	global  	String	dln_id	;
	global  	String	deadline_desc	;
	global  	String	dln_dttime	;
	global  	Integer	dln_days	;
	global  	Integer	revis_cnt	;
	global  	Integer	dln_rank	;
	global  	String	dln_group	;
	global  	String	dln_type	;

	  global Integer Returncode	;
	  global String ReturnMessage	;	
  } 
//------------------------------------------------------------------------------
   
}  // End of Class
//------------------------------------------------------------------------------