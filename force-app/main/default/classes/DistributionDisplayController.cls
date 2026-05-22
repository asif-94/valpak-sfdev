/**
 * Created by pmelech on 12/4/2019.
 */

public without sharing class DistributionDisplayController {

    public class VersionWrapper{
        public List<JobWrapper> Jobs {get;set;}
        public String VersionDisplayName {get;set;}

        public VersionWrapper(ZVP_Distribution_Version__c vers, List<ZVP_Job_NTA_Selection__c> ntas, Boolean expandedDisplay){
            VersionDisplayName = vers.ZVP_Pending_Short_Name__c;
            Jobs = new List<JobWrapper>();
            List<List<ZVP_Job_NTA_Selection__c>> tempJobs = new List<List<ZVP_Job_NTA_Selection__c>>();
            string currJobName = '';
            if(ntas != null){
                System.debug('ntas was not null: ' + JSON.serialize(ntas));
                for (ZVP_Job_NTA_Selection__c jobNta : ntas){
                    if(currJobName != jobNta.ZVP_JOBNTA__r.ZVP_Job__r.Name){
                        tempJobs.add(new List<ZVP_Job_NTA_Selection__c>());
                        currJobName = jobNta.ZVP_JOBNTA__r.ZVP_Job__r.Name;
                    }
                    tempJobs[tempJobs.size() - 1].add(jobNta);
                }
                //System.debug('List of list of ntas: ' + tempJobs);
                for (List<ZVP_Job_NTA_Selection__c> job : tempJobs){
                    Jobs.add(new JobWrapper(job, expandedDisplay));
                }
            }
        }
    }

    public class JobWrapper {
        public string Market { get; set; }
        public string JobName { get; set; }
        public Date MailDate { get; set; }
        public Date InHomeDt1 { get; set; }
        public Boolean ShowExpandedDistribution;
        public String InHomeDt1Display {
            get {
                if (InHomeDt1 != null) {
                    Datetime myDateTime = Datetime.newInstance(InHomeDt1.year(), InHomeDt1.month(), InHomeDt1.day());
                    return myDateTime.format('MM/dd/yyyy');
                } else {
                    return '';
                }

            }
        }
        public List<ZVP_Job_NTA_Selection__c> SelectedNTAs {get; set;}

        public string NTAsDisplay {
            get {
                List<string> ntas = new List<string>();

                if(ShowExpandedDistribution){
                    for (ZVP_Job_NTA_Selection__c nta : SelectedNTAs) {
                        // Handle dobule inserts
                        string ntaName = nta.ZVP_Double_Insert__c ? nta.ZVP_JOBNTA__r.ZVP_NTA__c + ' - ' + nta.ZVP_JobNTA__r.ZVP_NTA_Desc__c + '(x2)' :
                                                                    nta.ZVP_JOBNTA__r.ZVP_NTA__c + ' - ' + nta.ZVP_JobNTA__r.ZVP_NTA_Desc__c;
                        ntas.add(ntaName);
                    }

                    return '<br>' + String.join(ntas, '<br>');

                }else{
                    for (ZVP_Job_NTA_Selection__c nta : SelectedNTAs) {
                        // Handle dobule inserts
                        string ntaName = nta.ZVP_Double_Insert__c ? nta.ZVP_JOBNTA__r.ZVP_NTA__c + '(x2)' : nta.ZVP_JOBNTA__r.ZVP_NTA__c;
                        ntas.add(ntaName);
                    }

                    return String.join(ntas, ', ');
                }
            }
        }

        // Constructor - Job Wrapper
        public JobWrapper(List<ZVP_Job_NTA_Selection__c> job, Boolean expandedDisplay) {
            ShowExpandedDistribution = expandedDisplay;
            SelectedNTAs = new List<ZVP_Job_NTA_Selection__c>();
            for (ZVP_Job_NTA_Selection__c nta : job) {
                Market = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c.escapeXml();
                InHomeDt1 = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c;
                JobName = nta.ZVP_JOBNTA__r.ZVP_Job__r.Name;
                MailDate = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c;
                SelectedNTAs.add(nta);
            }
        }
    }
}