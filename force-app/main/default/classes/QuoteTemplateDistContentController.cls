// Was specifically made 'without sharing' so that franchise name would show for outbound mailing
public without sharing class QuoteTemplateDistContentController {
    
    /*public Id QuoteId;
    public SBQQ__Quote__c quote {get; set;} 
    public List<SBQQ__QuoteLine__c> QuoteLiness{get; set;} 
    public List<QuoteLineWrapper> QuoteLineDist {get; set;} 
    
    public boolean distFound {get; set;} 
    public List<string> DisplayLines = New List<string>();
    
    public QuoteTemplateDistContentController(ApexPages.StandardController controller) {
        //get the current quote Id for this page
        QuoteId = (Id)ApexPages.currentPage().getParameters().get('qid'); 
        ProcessQuoteTemplate();
    }        
    
    public QuoteTemplateDistContentController(Id quoteIdParam) {
        QuoteId = quoteIdParam;  
        ProcessQuoteTemplate(); 
    } 
    
    private void ProcessQuoteTemplate(){
        distFound = false;
        QuoteLineDist = new List<QuoteLineWrapper>();
        
        System.debug('QuoteId ----> '+ QuoteId);
        if ( QuoteId == null ) return;
        
        quote = [SELECT Id, Name, SBQQ__SalesRep__r.Name, SBQQ__StartDate__c
                 FROM SBQQ__Quote__c
                 WHERE Id =: QuoteId];
        
        QuoteLiness =  [
            SELECT Id, Name, SBQQ__BillingFrequency__c, SBQQ__BillingType__c, SBQQ__ChargeType__c, SBQQ__EffectiveQuantity__c,
            SBQQ__NetPrice__c, SBQQ__NetTotal__c, SBQQ__PriorQuantity__c, SBQQ__Quantity__c, SBQQ__UpgradedQuantity__c,
            SBQQ__Number__c, SBQQ__ProductName__c, ZVP_Distribution_Type__c,
            SBQQ__ProductFamily__c, SBQQ__EffectiveStartDate__c, SBQQ__StartDate__c,
            // Quote Fields 
            SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.Name, SBQQ__Quote__r.ZVP_Account_Name__c,
            SBQQ__Quote__r.ZVP_Description__c,
            // Used to get parent  
            SBQQ__RequiredBy__c,
            SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
            SBQQ__RequiredBy__r.SBQQ__ProductName__c,
            (
                SELECT id, Name, ZVP_JOBNTA__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c,
                ZVP_JOBNTA__r.ZVP_Job__r.Name,
                ZVP_JOBNTA__r.ZVP_NTA__c
                FROM Job_NTA_Selections__r
                where ZVP_Is_Deleted__c = false         // Non-Delete Req
                ORDER BY ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c, ZVP_JOBNTA__r.ZVP_Job__r.Name
            )
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c = :QuoteId   
            //and SBQQ__Product__r.ZVP_Distribution_Selection__c = TRUE  
            order by SBQQ__StartDate__c  
            
              
        ];
        
        system.debug('Query result: ' + QuoteLiness);
        
        //QuoteLineDist = New List<QuoteLineWrapper>();
        for(SBQQ__QuoteLine__c ql : QuoteLiness){
         if ( ql.SBQQ__StartDate__c != null )
            QuoteLineDist.add(new QuoteLineWrapper(ql));          
        }
        
       for ( QuoteLineWrapper qld: QuoteLineDist )
        if ( qld.Jobs.size() > 0 )
             distFound = true;
             
        system.debug('Quote Lines:' + QuoteLineDist);
    }
    
    
    public class QuoteLineWrapper{
        public Id QuoteId;
        public Date StartDate {get; set;}
        public List<JobWrapper> Jobs {get; set;}
        public string QuoteLineDisplay {
            get{
                string s = '' + StartDate + ' ';
                for(JobWrapper job : Jobs){
                    s += job.Market + ' ' + Job;
                }
                return s;
            }
        }
        
        public QuoteLineWrapper(SBQQ__QuoteLine__c quoteLine){
            QuoteId = quoteLine.Id;
            StartDate = quoteLine.SBQQ__StartDate__c;
            Jobs = new List<JobWrapper>();
            
            List<List<ZVP_Job_NTA_Selection__c>> tempJobs = new List<List<ZVP_Job_NTA_Selection__c>>(); 
            
            string currJobName = '';
            
            for (ZVP_Job_NTA_Selection__c jobNta : quoteLine.Job_NTA_Selections__r){
                if(currJobName != jobNta.ZVP_JOBNTA__r.ZVP_Job__r.Name){
                    tempJobs.add(new List<ZVP_Job_NTA_Selection__c>());
                    currJobName = jobNta.ZVP_JOBNTA__r.ZVP_Job__r.Name;
                }
                tempJobs[tempJobs.size() - 1].add(jobNta);
            }
            
            System.debug('List of list of ntas: ' + tempJobs);
            for (List<ZVP_Job_NTA_Selection__c> job : tempJobs){
                Jobs.add(new JobWrapper(job));                    
            }
        }
    }
    
    public class JobWrapper{
        public string Market {get; set;}
        public string JobName {get; set;}
        public Date MailDate {get; set;}
        public List<ZVP_Job_NTA_Selection__c> SelectedNTAs;
        public string NTAsDisplay {
            get{
                List<string> ntas = new List<string>();
                for(ZVP_Job_NTA_Selection__c nta : SelectedNTAs){
                    ntas.add(nta.ZVP_JOBNTA__r.ZVP_NTA__c);
                }
                return String.join(ntas, ', ');                
            }
        }
        
        public JobWrapper(List<ZVP_Job_NTA_Selection__c> job){
            SelectedNTAs = new List<ZVP_Job_NTA_Selection__c>();
            for (ZVP_Job_NTA_Selection__c nta : job){
                Market = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c;
                JobName = nta.ZVP_JOBNTA__r.ZVP_Job__r.Name;
                MailDate = nta.ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c;
                SelectedNTAs.add(nta);
            }
        }
    }
    
    
    */
}