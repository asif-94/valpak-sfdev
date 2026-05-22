@RestResource(urlMapping='/ClippDistSAPInterface/*')
global with sharing class sfRest_ClippDistSAPInterface {
// SF->SAP Dist Data by Job NTA for Main/Sub-NTAs

    @HttpPost
    global static List<DistData> getdistData(Id jobNTAId, String prodGroup){

        List<DistData> lstData = new List<DistData>();

        List<ZVP_JobNTA__c> lstJNTA = [Select Id, Name, ZVP_NTA__c, ZVP_Job__r.Name
                             from ZVP_JobNTA__c where Id = :jobNTAId];

        String soql = 'SELECT Id, Name,ZVP_Product_Code__c, ZVP_Order_Product_Summary__c, ZVP_Order_Product_Summary__r.ZVP_Contract__c ' + 
                ' ,ZVP_Order_Product_Summary__r.Name , ZVP_Order_Product_Summary__r.ZVP_Root_QL_Number_1__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.Name ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA__c ' + 
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Set_Pages__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Clipper_Book_Closing_Status__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__r.Name '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name' + 
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Client_Name_on_Artwork__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Customer_Order_Number__c ' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where  ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c = :jobNTAId ' +
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true ' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_ATF_Status__c = \'Approved\' ' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null ' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0 '  ;                       
 
        soql += ' Limit 50000 ';
        System.debug('##### soql=' + soql);
        
        Transient list<ZVP_Sales_Distribution__c> lstSlsDist =  Database.query(soql);

        // Prepare the Final Results
        if ( lstSlsDist.size() > 0 ){
            for ( ZVP_Sales_Distribution__c sd: lstSlsDist){

            DistData sdist = new DistData(sd);
            lstData.add(sdist);
            }
        }
        else {  // No Pcs for this JOB NTA, so Send 1 Line w/ Blank Order Product Summary
            DistData d0 = new DistData();

            d0.Job = 'J' +  lstJNTA[0].ZVP_Job__r.Name;
            d0.NTA = lstJNTA[0].ZVP_NTA__c;
            d0.OPSName = '';        // This Blank Indicate that No Pcs in this Job NTA
            

            lstData.add(d0);

        }
        
        
        return lstData;
    }

    
    global class DistData{

        public String Job {get; set;}
        public String NTA { get; set; }
        public String OPSName { get; set; }
        public String SLHName { get; set; }
        public String DVName { get; set; }
        public String versionName { get; set; }
        public String Page_Position { get; set; }
        public String RootQLNumber { get; set; }
        public Id CaseId { get; set; }
        public String CaseNumber { get; set; }
        public String AdNumber { get; set; }
        public String CaseStatus { get; set; }
        public String CaseSubject { get; set; }
        
        public String extGgraphicId { get; set; }
        public String graphicLinks { get; set; }
        public String ClientNameonArtwork { get; set; }
        public Integer Set_Pages { get; set; }
        public String Closing_Status { get; set; }
        
        public DistData(){

        }
        public DistData(ZVP_Sales_Distribution__c  slsdist){
           
            Job = 'J' + slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.Name;
            NTA = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA__c;
            OPSName = slsdist.ZVP_Order_Product_Summary__r.Name;
            RootQLNumber = slsdist.ZVP_Order_Product_Summary__r.ZVP_Root_QL_Number_1__c;
            versionName = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c;
            CaseId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c;
            CaseNumber = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber;
            if ( slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c != null)
                AdNumber = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            else 
                AdNumber = CaseNumber;

            CaseStatus = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status;
            CaseSubject = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject;
           
            extGgraphicId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            graphicLinks = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c;
            ClientNameonArtwork = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Client_Name_on_Artwork__c;
            SLHName = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__r.Name;
            DVName = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name;
            if ( slsdist.ZVP_Product_Code__c.contains('CL-CSI')) {
                AdNumber = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Customer_Order_Number__c;
            }
            Set_Pages = (Integer) slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Set_Pages__c;
            Closing_Status = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Clipper_Book_Closing_Status__c;

            }   // Constructor
    }
}