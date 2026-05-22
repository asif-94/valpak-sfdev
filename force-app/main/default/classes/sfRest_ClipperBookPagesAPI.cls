@RestResource(urlMapping='/ClipperBookPages/*')
global with sharing class sfRest_ClipperBookPagesAPI {
// SF->Pagination APplciation to get All Pages of a Single Issue and Flag Job/NTA Pagination Prcess Started

    @HttpPost
    global static List<BookData> getBookPages(String issueCode){

        List<BookData> lstData = new List<BookData>();

        List<ZVP_JobNTA__c> lstjn = [select id, Name, ZVP_Legacy_Issue__c , ZVP_Job__r.Name, ZVP_Job__r.ZVP_MailDate__c ,
                                            ZVP_Clipper_Book_Pagination_Status__c
                                        from ZVP_JobNTA__c 
                                        where ZVP_Legacy_Issue__c != null
                                        and ZVP_Delete_Flag__c = false
                                        and ZVP_Legacy_Issue__c = :issueCode
                                        and ZVP_is_Sub_NTA__c = false];
        Id jobNTAId ;
        ZVP_JobNTA__c jn;
        if(lstjn.size() == 0){
            return lstData;     // null
            //throw New Exception('Invalid Issue Code:' + issueCode   );
        }
        jn = lstjn[0];
        jobNTAId = jn.Id;


        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_NAIC__r.NAIC__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_NAIC__r.Name  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_NAIC__r.ZVP_Category_Brand__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_VIC_Category1__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_VIC_Category2__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_VIC_Category3__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Page_Preference__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Page_Position_Preference__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Page_Side_Preference__c ' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_PageNum_Preference__c ' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Pagination_Notes__c ' +
                ' , ZVP_Mail_Date__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Magazine_Sold_Pages__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Magazine_Need_Pages__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Scheduled_Pages__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Procure_Vendor__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_List_Vendor__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Off_Page_Printer__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_is_Valassis_Printing__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Clipper_Book_Closing_Status__c ' + 
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Legacy_Id__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where  ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c = :jobNTAId ' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                   ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0'  ;                       // Show Non-Canclled Items
                  // ' and ZVP_Order_Product_Summary__r.ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__c != null' ; // Skip Parent Bundle Lines 
        

        soql += ' LIMIT 50000';
        Transient list<ZVP_Sales_Distribution__c> lstSlsDist =  Database.query(soql);

        // Prepare the Final Results
        for ( ZVP_Sales_Distribution__c sd: lstSlsDist){

            BookData sdist = new BookData(sd);
            lstData.add(sdist);
        }
        // First Time Read then Change the Pagination Status to Started
        if ( jn.ZVP_Clipper_Book_Pagination_Status__c == null){
            jn.ZVP_Clipper_Book_Pagination_Status__c = 'Started';
            update jn;
        }
        return lstData;
    }

    
    global class BookData{
        
        public String issueCode;
        public Id IsssueId { get; set; }
        public String issueName { get; set; }
        public String BookId { get; set; }
        public Id Id { get; set; }
        public Id AccountId { get; set; }
        public String AccountName { get; set; }
        public String Franchise { get; set; }
        public String FranchiseNum { get; set; }
        public String ClientExtId { get; set; }
        public Decimal churnScore { get; set;}
        public ID ContractId { get; set; }
        public String ContractNumber { get; set; }
        public String ContractOwnerName { get; set; }
        public String ProductName { get; set; }
        public String ProductCode { get; set; }
        public String DealName { get; set; }
        public Decimal Quantity { get; set; }
        public Decimal TotalPrice { get; set; }
        public String Discount_Promotion { get; set; }
        public Date StartDate { get; set; }
        public Id CaseId { get; set; }
        public String CaseNumber { get; set; }
        public String AdNumber { get; set; }
        public String Status { get; set; }
        public String Subject { get; set; }
        public String extGgraphicId { get; set; }
        public String graphicLinks { get; set; }
        public String jobNTA { get; set; }
        public String dvShortName { get; set; }
        public String NTADesc { get; set; }
        public Date MailDate { get; set; }
        public String Mailer { get; set; }
        
        public Decimal projecetdQty { get; set; }
        public Decimal PageCount { get; set; }
        public String NAICCode;
        public String NAICDesc;
        public String Category1;
        public String Category2;
        public String Category3;
        public String CategoryBrand;

        public String Page_Preference { get; set; }
        public String Page_Position_Preference { get; set; }
        public String Page_Side_Preference { get; set; }
        public Decimal PageNum_Preference { get; set; }
        public String Pagination_Notes { get; set; }

        public Decimal SoldPages { get; set; }
        public Decimal needPages { get; set; }
        public Decimal ScheduledPages { get; set; }
        public String ProcureVendor { get; set; }
        public String ListVendor { get; set; }
        public String OffPagePrinter { get; set; }
        public Boolean isValassisPrinting { get; set; }
        public String bookClosingStatus {get;set;}

        
        public BookData(ZVP_Sales_Distribution__c  slsdist){
            Id = slsdist.Id;
            AccountId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId;
            AccountName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name;
            ClientExtId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c + '/' + slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c;
            ClientExtId = ClientExtId.replace('null/', '').replace('null', '');
            Franchise = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
            FranchiseNum = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber;
            churnScore = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c;
            ContractId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__c;
            ContractNumber = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber;
            ContractOwnerName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name;
            ProductName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name;
            ProductCode = slsdist.ZVP_Order_Product_Summary__r.ZVP_Product_Code__c;
            DealName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c;
            Discount_Promotion = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c;
            StartDate = slsdist.ZVP_Order_Product_Summary__r.ZVP_Start_Date__c;
            Quantity = slsdist.ZVP_Order_Product_Summary__r.ZVP_Quantity__c;
            TotalPrice = slsdist.ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c;
            if ( slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c == true)
                ProductCode += ' [Desoto ' + slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c + ']';

            CaseId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c;
            CaseNumber = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber;
            if ( slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c != null)
                AdNumber = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            else 
                AdNumber = CaseNumber;

            Status = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status;
            Subject = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject;
            extGgraphicId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            graphicLinks = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c;

            MailDate = slsdist.ZVP_Mail_Date__c;
            jobNTA = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name;
            NTADesc = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c;
            Mailer = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c;
            issueCode = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            issueName = NTADesc + ' (' + issueCode + ')';
            IsssueId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c;
            BookId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Legacy_Id__c;
            projecetdQty = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c;
            dvShortName = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c;
            PageCount = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c;
            SoldPages = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Magazine_Sold_Pages__c;
            needPages = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Magazine_Need_Pages__c;
            ScheduledPages = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Scheduled_Pages__c;
            ProcureVendor = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Procure_Vendor__c;
            ListVendor = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_List_Vendor__c;
            OffPagePrinter = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Off_Page_Printer__c;
            isValassisPrinting = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_is_Valassis_Printing__c;
            bookClosingStatus = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Clipper_Book_Closing_Status__c ;

            NAICCode = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_NAIC__r.NAIC__c;
            NAICDesc = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_NAIC__r.Name;
            Category1 = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_VIC_Category1__c;
            Category2 = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_VIC_Category2__c;
            Category3 = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_VIC_Category3__c;
            CategoryBrand = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_NAIC__r.ZVP_Category_Brand__c;

            Page_Preference = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Page_Preference__c;
            Page_Position_Preference = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Page_Position_Preference__c;
            Page_Side_Preference = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Page_Side_Preference__c ; 
            PageNum_Preference = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_PageNum_Preference__c;
            Pagination_Notes = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Pagination_Notes__c;
            }   // Constructor
    }
}