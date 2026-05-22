/**
 * Created by pmelech on 3/26/2019.
 */
@RestResource(urlMapping='/RevenueTransactionServiceInterface/*')
global with sharing class sfRest_RevenueTransactionService {

    @HttpPost
    global static List<RevenueTransactionContract> GetRevenueTransactions( List<Integer> franchiseIds){


        // Validate Request
        if(!ValidateRequest( franchiseIds).isEmpty()){
            RestContext.response.statusCode = 400;
            return null;
        }

        // Change franchise Ids to string
        List<String> franchiseIdStrgs = new List<String>();
        for(Integer franId : franchiseIds){
            franchiseIdStrgs.add(franId + '');
        }


        List<RevenueTransactionContract> contracts = getContractsWithVersionedDistribution(franchiseIdStrgs);

        return contracts;
    }

    private static List<RevenueTransactionContract> getContractsWithVersionedDistribution( List<String> franchiseIdStrgs) {
        // Query transactions by date and franchise id
        Transient List<blng__RevenueTransaction__c> transactions =
        [SELECT Id, 
                Name, 
                CreatedDate,
                blng__RevenueAmount__c, 
                ZVP_Tax_Amount__c, 
                blng__RevenueRecognitionRule__c, 
                blng__LegalEntity__r.Name,
                ZVP_Debit_GL_Account__c, 
                ZVP_Credit_GL_Account__c, 
                ZVP_Tax_Debit_GL_Account_Number__c, 
                ZVP_Tax_Credit_GL_Account_Number__c,
                blng__InvoiceLine__c, 
                blng__InvoiceLine__r.Name, 
                blng__InvoiceLine__r.blng__StartDate__c, 
                blng__InvoiceLine__r.ZVP_Invoice_Number__c,
                blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, 
                blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber, 
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.Owner.Name, 
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_VPO_STAFF_ID__c,
                blng__InvoiceLine__r.blng__Product__r.ProductCode, 
                blng__InvoiceLine__r.blng__Product__r.Family,
                blng__InvoiceLine__r.blng__OrderProduct__r.ZVP_Discount_Promotion__c,
                blng__InvoiceLine__r.blng__OrderProduct__r.blng__InvoiceGroupId__c,
                blng__CreditNoteLine__c,
                blng__CreditNoteLine__r.blng__CreditNote__r.Name, 
                blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c, 
                blng__CreditNoteLine__r.blng__CreditNote__r.blng__Notes__c,
                blng__CreditNoteLine__r.blng__InvoiceLine__c,
                blng__CreditNoteLine__r.blng__CreditNote__r.blng__CreditNoteDate__c,
                blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber, 
                blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.Owner.Name, 
                blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_VPO_STAFF_ID__c,
                blng__CreditNoteLine__r.blng__Product__r.ProductCode, 
                blng__CreditNoteLine__r.blng__Product__r.Family,
                blng__CreditNoteLine__r.blng__InvoiceLine__r.blng__OrderProduct__r.ZVP_Discount_Promotion__c, 
                blng__DebitNoteLine__c,
                blng__DebitNoteLine__r.blng__DebitNote__r.Name,  
                blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c, 
                blng__DebitNoteLine__r.blng__DebitNote__r.blng__Notes__c, 
                blng__DebitNoteLine__r.blng__DebitNote__r.blng__DebitNoteDate__c,
                blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber, 
                blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.Owner.Name, 
                blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_VPO_STAFF_ID__c,
                blng__DebitNoteLine__r.blng__Product__r.ProductCode,
                blng__DebitNoteLine__r.blng__Product__r.Family
        FROM blng__RevenueTransaction__c
        WHERE ZVP_Sent_to_SAP__c = null     // Not Send Yet
        AND blng__LegalEntity__r.ZVP_Franchise__r.AccountNumber IN :franchiseIdStrgs
        AND blng__RevenueAmount__c != 0
        ORDER BY blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c];

        system.debug('transactions size:' + transactions.size());

        Transient List<RevenueTransactionContract> contracts = new List<RevenueTransactionContract>();
        // Get header ids for distribution
        Set<Id> headerIds = CPQ_Utils.getIdSetFromList(transactions, 'blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c');
        headerIds.remove(null);
        // Get Invoice Lines for Credit Notes
        Set<ID> InvliIds = CPQ_Utils.getIdSetFromList(transactions, 'blng__CreditNoteLine__r.blng__InvoiceLine__c');
        InvliIds.remove(null);

        List<blng__RevenueTransaction__c> lstRTbyInvli = [select Id, Name, blng__InvoiceLine__c 
                                    from blng__RevenueTransaction__c
                                    where blng__InvoiceLine__c  in :InvliIds ];
        system.debug('lstRTbyInvli:' + lstRTbyInvli);      

        Transient Map<String, List<SObject>> mapRTbyINVline = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstRTbyInvli,'blng__InvoiceLine__c');

        // Query distribution info
        Transient Map<String, Map<String, List<ZVP_Job_NTA_Selection__c>>> headerToDistTypeToDistSelectionsMap = getDistRecords(headerIds);

        for (blng__RevenueTransaction__c trans : transactions) {
            List<ZVP_Job_NTA_Selection__c> jobNTASelections;
            if(trans.blng__InvoiceLine__c != null &&
                    trans.blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null    ){
                Map<String, List<ZVP_Job_NTA_Selection__c>> distTypeToDistSelectionsMap = headerToDistTypeToDistSelectionsMap.get(trans.blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                if (distTypeToDistSelectionsMap != null & trans.blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c != null) {
                    jobNTASelections = distTypeToDistSelectionsMap.get(trans.blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c);
                }
            }   // Inv Line
            RevenueTransactionContract newRTCont = new RevenueTransactionContract(trans, jobNTASelections);
            
            blng__RevenueTransaction__c prevRt = new blng__RevenueTransaction__c();
            if ( trans.blng__CreditNoteLine__r.blng__InvoiceLine__c <> null ){
                system.debug('CR InvL:' + trans.blng__CreditNoteLine__r.blng__InvoiceLine__c);
                if ( mapRTbyINVline.get(trans.blng__CreditNoteLine__r.blng__InvoiceLine__c)?.size() > 0 ){
                    prevRt = (blng__RevenueTransaction__c) mapRTbyINVline.get(trans.blng__CreditNoteLine__r.blng__InvoiceLine__c)[0];
                }
            }
            system.debug('prevRt:' + prevRt);
            // Add This Prev Revenue Transaction as Part of Notes, Later we will Pass this as a new Column 
            if (prevRt <> Null && prevRt.Name <> null)
                newRTCont.Notes = prevRt.Name + '===>' + newRTCont.Notes;
            newRTCont.Notes = newRTCont.Notes.replace('===>null', '===>'); // Incase Null Texts
            newRTCont.Notes = newRTCont.Notes.replace('null', '');
            if ( newRTCont.Notes != null){
                //newRTCont.Notes = newRTCont.Notes.replaceAll('[^a-zA-Z0-9 \\- \\_ \\$ \\. \\, \\: \\s+]', '');
                newRTCont.Notes = newRTCont.Notes.replaceAll('\r','').replaceAll('\n','');
            }
            contracts.add(newRTCont);
        }

        return contracts;
    }

    public static Map<String, Map<String, List<ZVP_Job_NTA_Selection__c>>> getDistRecords(Set<Id> headerIds) {
        if ( headerIds?.size() == 0) return null;

        List<ZVP_Job_NTA_Selection__c> distRecords = [
                SELECT Id, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, ZVP_JobNTA__r.ZVP_Job__r.Name, ZVP_Distribution_Type__c
                FROM ZVP_Job_NTA_Selection__c
                WHERE ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN :headerIds
                ORDER BY ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c
        ];
        system.debug('distRecords size:' + distRecords.size());

        Map<String, Map<String, List<ZVP_Job_NTA_Selection__c>>> headerToDistTypeToDistSelectionsMap = new Map<String, Map<String, List<ZVP_Job_NTA_Selection__c>>>();
        for (ZVP_Job_NTA_Selection__c nta : distRecords) {
            Map<String, List<ZVP_Job_NTA_Selection__c>> distTypeToDistSelectionsMap = headerToDistTypeToDistSelectionsMap.remove(nta.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c);
            if (distTypeToDistSelectionsMap == null) {
                distTypeToDistSelectionsMap = new Map<String, List<ZVP_Job_NTA_Selection__c>>();
            }

            List<ZVP_Job_NTA_Selection__c> distSelections = distTypeToDistSelectionsMap.remove(nta.ZVP_Distribution_Type__c);
            if (distSelections == null) {
                distSelections = new List<ZVP_Job_NTA_Selection__c>();
            }

            distSelections.add(nta);
            distTypeToDistSelectionsMap.put(nta.ZVP_Distribution_Type__c, distSelections);
            headerToDistTypeToDistSelectionsMap.put(nta.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, distTypeToDistSelectionsMap);
        }

        return headerToDistTypeToDistSelectionsMap;
    }

    global static List<String> ValidateRequest(  List<Integer> franchiseIds) {
        List<String> errs = new List<String>();

        
        return errs;
    }

    
    global class RevenueTransactionContract{
        public String AdjustmentType;
        public Datetime CreateDate;
        public String CreditGLAccount;
        public String CreditTaxGLAccount;
        public String CreditNoteName;
        public Date CreditNoteDate;
        public String DebitGLAccount;
        public String DebitTaxGLAccount;
        public String DebitNoteName;
        public Date DebitNoteDate;
        public String FranchiseId;
        public Date InvoiceLineStartDate;
        public String InvoiceLineName;
        public String InvoiceName;
        public List<JobContract> Jobs;
        public String Notes;
        public Decimal RevenueAmount;
        public Id RevenueTransactionId;
        public String RevenueTransactionName;
        public Id RevRecRuleId;
        public Decimal TaxAmount;
        public String TransactionType;
        public String AccountOwnerNum;
        public String AccountOwnerName;
        public String ProductCode;
        public String ProductFamily;
        public String LegalEntity;
        public String DiscountPromotion;

        public RevenueTransactionContract(blng__RevenueTransaction__c trans, List<ZVP_Job_NTA_Selection__c> distRecords){
            System.debug('rev trans' + JSON.serialize(trans));

            RevenueTransactionId = trans.Id;
            RevenueTransactionName = trans.Name;
            CreateDate = trans.CreatedDate;
          //  FranchiseId = trans.blng__LegalEntity__r.Name;
            RevenueAmount = trans.blng__RevenueAmount__c;
            TaxAmount = trans.ZVP_Tax_Amount__c;
            CreditGLAccount = trans.ZVP_Credit_GL_Account__c;
            DebitGLAccount = trans.ZVP_Debit_GL_Account__c;
            RevRecRuleId = trans.blng__RevenueRecognitionRule__c;
            Notes = '';
            LegalEntity = trans.blng__LegalEntity__r.Name;
            if(trans.blng__InvoiceLine__c != null){
                TransactionType = 'InvoiceLine';
                InvoiceLineStartDate = trans.blng__InvoiceLine__r.blng__StartDate__c;
                InvoiceLineName = trans.blng__InvoiceLine__r.Name;
                InvoiceName = trans.blng__InvoiceLine__r.ZVP_Invoice_Number__c;
                CreditTaxGLAccount = trans.ZVP_Tax_Credit_GL_Account_Number__c;
                DebitTaxGLAccount = trans.ZVP_Tax_Debit_GL_Account_Number__c;
                FranchiseId = trans.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                AccountOwnerNum = trans.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_VPO_STAFF_ID__c;
                AccountOwnerName = trans.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.Owner.Name;
                ProductCode = trans.blng__InvoiceLine__r.blng__Product__r.ProductCode;
                ProductFamily = trans.blng__InvoiceLine__r.blng__Product__r.Family;
                DiscountPromotion = trans.blng__InvoiceLine__r.blng__OrderProduct__r.ZVP_Discount_Promotion__c;
                if(trans.blng__InvoiceLine__r.blng__OrderProduct__r.blng__InvoiceGroupId__c == 'Clipper' && trans.blng__InvoiceLine__r.blng__Product__r.ProductCode == 'Artwork_Initiation_Fee') Notes += 'Clipp'; 
            }else if(trans.blng__CreditNoteLine__c != null){
                TransactionType = 'CreditNoteLine';
                CreditNoteName = trans.blng__CreditNoteLine__r.blng__CreditNote__r.Name;
                AdjustmentType = trans.blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c;
                Notes += trans.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Notes__c;
                CreditNoteDate = trans.blng__CreditNoteLine__r.blng__CreditNote__r.blng__CreditNoteDate__c;
                CreditTaxGLAccount = trans.ZVP_Tax_Credit_GL_Account_Number__c;
                DebitTaxGLAccount = trans.ZVP_Tax_Debit_GL_Account_Number__c;
                FranchiseId = trans.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                AccountOwnerNum = trans.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_VPO_STAFF_ID__c;
                AccountOwnerName = trans.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.Owner.Name;
                ProductCode = trans.blng__CreditNoteLine__r.blng__Product__r.ProductCode;
                ProductFamily = trans.blng__CreditNoteLine__r.blng__Product__r.Family;
                DiscountPromotion = trans.blng__CreditNoteLine__r.blng__InvoiceLine__r.blng__OrderProduct__r.ZVP_Discount_Promotion__c;
            }else if(trans.blng__DebitNoteLine__c != null){
                TransactionType = 'DebitNoteLine';
                DebitNoteName = trans.blng__DebitNoteLine__r.blng__DebitNote__r.Name;
                AdjustmentType = trans.blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c;
                Notes += trans.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Notes__c;
                DebitNoteDate = trans.blng__DebitNoteLine__r.blng__DebitNote__r.blng__DebitNoteDate__c;
                FranchiseId = trans.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                AccountOwnerNum = trans.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_VPO_STAFF_ID__c;
                AccountOwnerName = trans.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.Owner.Name;
                ProductCode = trans.blng__DebitNoteLine__r.blng__Product__r.ProductCode;
                ProductFamily = trans.blng__DebitNoteLine__r.blng__Product__r.Family;
            }else{
                TransactionType = 'Unknown';
            }

            if(distRecords != null){
                Map<String, Integer> jobCounts = new Map<String, Integer>();
                for(ZVP_Job_NTA_Selection__c dist : distRecords){
                    Integer count = jobCounts.remove(dist.ZVP_JobNTA__r.ZVP_Job__r.Name);
                    if(count == null){
                        count = 0;
                    }
                    count++;
                    jobCounts.put(dist.ZVP_JobNTA__r.ZVP_Job__r.Name, count);
                }

                Jobs = new List<JobContract>();
                for(String key : jobCounts.keySet()){
                    Jobs.add(new JobContract(key, jobCounts.get(key)));
                }
            }
        }
    }

    global class JobContract{
        public string JobId;
        public Integer NTACount;

        public JobContract(String jId, Integer count){
            JobId = jId;
            NTACount = count;
        }
    }

}