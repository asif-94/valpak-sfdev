/**
 * Created by pmelech on 10/17/2019.
 * 
 */

 public without sharing class InvoiceDocumentController {

    public Set<Id> InvoiceIds;
    public List<blng__Invoice__c> Invoices {get;set;} 
    public Map<Id, List<ZVP_Distribution_Version__c>> VersionsBySalesLineHeaderId;
    public Map<Id, List<ZVP_Job_NTA_Selection__c>> NTAsByVersionId;
    public Map<Id, Boolean> mapInvIsDigital {get;set;}

    public String RenderType {get; set;}
    public Boolean displayWatermark {get; set;}

    public String CurrentDate {
        get{
            return System.today().format();
        }
    }
 
    public Map<Id, List<InvoiceLineWrapper>> InvoiceLineWrappersByInvoiceId {get;set;}
    public Map<Id, Decimal> InvoiceDepositsByInvoiceId {get;set;}
    public Map<Id, Decimal> InvoiceTotalsByInvoiceId {get;set;}
    public Map<Id, string> InvLineDealNameMap {get; set;}

    public InvoiceDocumentController(){
        GetURLParams();
        QueryRelatedRecords();
        CalculateDepositsAndTotals();
        InvoiceLineWrappersByInvoiceId = CreateInvoiceLineWrappers(Invoices, InvLineDealNameMap);
        //System.debug('InvoiceLineWrappersByInvoiceId: ' + JSON.serialize(InvoiceLineWrappersByInvoiceId));
    }

    public InvoiceDocumentController(Set<Id> invIds){
        InvoiceIds = invIds;
        RenderType = 'pdf';
        QueryRelatedRecords();
        CalculateDepositsAndTotals();
        InvoiceLineWrappersByInvoiceId = CreateInvoiceLineWrappers(Invoices, InvLineDealNameMap);
    }

    private void GetURLParams(){
        InvoiceIds = new Set<Id>();
        String strIds = ApexPages.currentPage().getParameters().get('Ids');
        if(strIds != null){
            InvoiceIds.addAll( (List<id>) JSON.deserialize(strIds, List<Id>.class) );
        }


        String rType = ApexPages.currentPage().getParameters().get('renderType');
        if ( rType != null ){
            RenderType = rType ;
        }

    }

    private void QueryRelatedRecords(){

        Invoices = [SELECT Id, Name, blng__InvoiceDate__c, blng__Balance__c, blng__TaxAmount__c, blng__Subtotal__c, ZVP_Invoice_Deposits__c, blng__DueDate__c, ZVP_Invoice_Comment__c, blng__InvoiceStatus__c,
                    blng__Account__c, blng__Account__r.Id, blng__Account__r.Name, blng__Account__r.ZVP_External_ID__c, blng__TotalAmount__c, blng__Debits__c,
                    ZVP_Billing_Period_Comment__c, ZVP_Invoice_Posting_Date__c,ZVP_Current_Balance__c, ZVP_Processing_Status__c,
                    
                    ZVP_Payment_Request__c, ZVP_Payment_Request__r.ChargentOrders__Pay_Link__c, ZVP_Payment_Request__r.ZVP_Request_Status__c,

                    blng__Account__r.BillingStreet, blng__Account__r.BillingCity, blng__Account__r.BillingState, blng__Account__r.BillingPostalCode, blng__Account__r.Owner.Name, blng__Account__r.Owner.Phone,
                    blng__Account__r.ZVP_31_60_Days_Balance__c, blng__Account__r.ZVP_61_90_Days_Balance__c, blng__Account__r.ZVP_90_Days_Balance__c, blng__Account__r.ZVP_Total_Balance_Due__c,
                    blng__Account__r.blng__BillToContact__r.Name, blng__Account__r.ZVP_Billing_Document_Lines_Display__c, blng__Account__r.ZVP_NTA_Presentation_Type__c,

                    blng__Account__r.ZVP_Franchise__r.Name, blng__Account__r.ZVP_Franchise__r.BillingStreet, blng__Account__r.ZVP_Franchise__r.BillingCity, blng__Account__r.ZVP_Franchise__r.BillingState,
                    blng__Account__r.ZVP_Franchise__r.BillingPostalCode, blng__Account__r.ZVP_Franchise__r.Phone, blng__Account__r.ZVP_Payment_Term__c,

                    blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Logo__c, blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Global_Invoice_Comment__c,blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Marketing_Message__c,
                    blng__Account__r.ZVP_AR_Contact_Phone_Number__c, blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Client_Presentation_Name__c,
                    blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_Street__c, blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_City__c,
                    blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_State__c, blng__Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Remittance_Zip_Postal_Code__c,
                    
                        (SELECT Id, Name, blng__Quantity__c, blng__TotalAmount__c, blng__Subtotal__c, blng__TaxAmount__c, blng__StartDate__c, blng__Invoice__r.blng__Account__c,
                                blng__OrderProduct__c, blng__OrderProduct__r.SBQQ__RequiredBy__c, blng__OrderProduct__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                                blng__OrderProduct__r.ZVP_Sales_Line_Header__c, ZVP_Print_Quantity__c, blng__OrderProduct__r.Product2.Family, ZVP_Product_Code__c, 
                                blng__OrderProduct__r.Product2.ZVP_Product_Type__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Bundle_Deal_Name__c, blng__OrderProduct__r.CreatedDate, 
                                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Aggregated_Quantity__c, blng__OrderProduct__r.Product2.ZVP_is_Clipper__c
                        FROM blng__InvoiceInvoiceLines__r
                        WHERE ZVP_Suppress_Invoice_Line__c = FALSE
                        ORDER BY blng__StartDate__c, blng__OrderProduct__r.SBQQ__RequiredBy__c, blng__OrderProduct__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c)
                    FROM blng__Invoice__c
                    WHERE Id = :InvoiceIds];

        //get sub inv lines to determine deal name
        list<blng__SubInvoiceLine__c> subInvLines = [   SELECT id, blng__InvoiceLine__c, blng__OrderProduct__c, blng__OrderProduct__r.CreatedDate, blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Bundle_Deal_Name__c
                    FROM blng__SubInvoiceLine__c
                    WHERE blng__InvoiceLine__r.blng__Invoice__c IN :InvoiceIds
                    ORDER BY blng__InvoiceLine__c, blng__OrderProduct__r.CreatedDate]; 

        InvLineDealNameMap = new map<Id, string>();
        for(blng__SubInvoiceLine__c sub : subInvLines){
            //sorted oldest to newest so should end up with latest OP deal name
            InvLineDealNameMap.put(sub.blng__InvoiceLine__c, sub.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Bundle_Deal_Name__c);
        }     
   
        // Query Versions by Sales Line Header Id
        Set<Id> headerIds = new Set<Id>();

        //prep map invoice to is digital invoice
        mapInvIsDigital = new map<Id, Boolean>();
        for(Id invId : InvoiceIds){
            mapInvIsDigital.put(invId, false);
        }

        for(blng__Invoice__c inv : Invoices){
            for(blng__InvoiceLine__c invLine : inv.blng__InvoiceInvoiceLines__r){
                headerIds.add(invLine.blng__OrderProduct__r.ZVP_Sales_Line_Header__c);

                //add inv line deal name if not already in map from sub inv lines
                if(InvLineDealNameMap.isEmpty() || !InvLineDealNameMap.containsKey(invLine.Id)) InvLineDealNameMap.put(invLine.Id, invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Bundle_Deal_Name__c);
                //determine if Valpak digital product invoice (always separate inv)
                if(invLine.blng__OrderProduct__r.Product2.ZVP_Product_Type__c == 'DigitalProducts[6]' && !invLine.blng__OrderProduct__r.Product2.ZVP_is_Clipper__c) mapInvIsDigital.put(inv.Id, true);
            }
            
        }

        List<ZVP_Distribution_Version__c> versions = [  SELECT Id, ZVP_Pending_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c
                                                        FROM ZVP_Distribution_Version__c
                                                        WHERE ZVP_Sales_Line_Header__c in :headerIds
                                                        AND ZVP_Pending_Delete__c = FALSE
                                                        ORDER BY ZVP_Sales_Line_Header__c, ZVP_Pending_Short_Name__c];
        //System.debug('Versions: ' + JSON.serialize(versions));

        Set<Id> versionIds = new Set<Id>();
        Id currHeader = null;
        VersionsBySalesLineHeaderId = new Map<Id, List<ZVP_Distribution_Version__c>>();
        for(ZVP_Distribution_Version__c vers : versions){
            versionIds.add(vers.Id);
            if(currHeader == vers.ZVP_Sales_Line_Header__c){
                VersionsBySalesLineHeaderId.get(vers.ZVP_Sales_Line_Header__c).add(vers);
            }else{
                VersionsBySalesLineHeaderId.put(vers.ZVP_Sales_Line_Header__c, new List<ZVP_Distribution_Version__c> {vers});
                currHeader = vers.ZVP_Sales_Line_Header__c;
            }
        }
        //System.debug('VersionsBySalesLineHeaderId: ' + JSON.serialize(VersionsBySalesLineHeaderId));

        // Query current NTAs by Version Id
        List<ZVP_Job_NTA_Selection__c> ntas = [ SELECT id, Name, ZVP_JOBNTA__c, ZVP_Distribution_Version__c, ZVP_Double_Insert__c,
                                                        ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c,
                                                        ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c,
                                                        ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                                                        ZVP_JOBNTA__r.ZVP_Job__r.Name,
                                                        ZVP_JobNTA__r.ZVP_NTA_Desc__c,
                                                        ZVP_JOBNTA__r.ZVP_NTA__c, 
                                                        ZVP_NTA_Ownership__c
                                                FROM ZVP_Job_NTA_Selection__c
                                                WHERE ZVP_Distribution_Version__c in :versionIds
                                                AND ZVP_Is_Deleted__c = false
                                                AND ZVP_Pending_Delete__c = FALSE
                                                ORDER BY ZVP_Distribution_Version__c, ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c, ZVP_JOBNTA__r.ZVP_Job__r.Name, ZVP_JOBNTA__r.Name];
        System.debug('NTAs: ' + JSON.serialize(ntas));

        Id currVers = null;

        NTAsByVersionId = new Map<Id, List<ZVP_Job_NTA_Selection__c>>();
        for(ZVP_Job_NTA_Selection__c nta : ntas){
            if(currVers == nta.ZVP_Distribution_Version__c){
                NTAsByVersionId.get(nta.ZVP_Distribution_Version__c).add(nta);
            }else{
                NTAsByVersionId.put(nta.ZVP_Distribution_Version__c, new List<ZVP_Job_NTA_Selection__c>{nta});
                currVers = nta.ZVP_Distribution_Version__c;
            }
        }
        System.debug('NTAsByVersionId: ' + JSON.serialize(NTAsByVersionId));
    }


    private void CalculateDepositsAndTotals(){
    /*    List<AggregateResult> paymentAllocs = [ SELECT SUM(blng__Amount__c) NetAmount, blng__InvoiceLine__r.blng__Invoice__c
                                                FROM blng__PaymentAllocationInvoiceLine__c
                                                WHERE blng__InvoiceLine__r.blng__Invoice__c IN :InvoiceIds
                                               // AND ZVP_Initial_Deposit__c = TRUE
                                                GROUP BY blng__InvoiceLine__r.blng__Invoice__c];
*/
        /*List<AggregateResult> creditNoteAllocs = [  SELECT SUM(blng__Amount__c) NetAmount, blng__InvoiceLine__r.blng__Invoice__c
                                                    FROM blng__CreditNoteAllocation__c
                                                    WHERE blng__InvoiceLine__r.blng__Invoice__c IN :InvoiceIds
                                                    GROUP BY blng__InvoiceLine__r.blng__Invoice__c];

        List<AggregateResult> debitNoteAllocs = [SELECT SUM(blng__Amount__c) NetAmount, blng__InvoiceLine__r.blng__Invoice__c
                                                FROM blng__DebitNoteAllocation__c
                                                WHERE blng__InvoiceLine__r.blng__Invoice__c IN :InvoiceIds
                                                GROUP BY blng__InvoiceLine__r.blng__Invoice__c];*/

        InvoiceDepositsByInvoiceId = new Map<Id, Decimal>();
        for(blng__Invoice__c invoice : Invoices){
            
         //  InvoiceDepositsByInvoiceId.put(invoice.Id, invoice.blng__TotalAmount__c - invoice.blng__Balance__c);
         InvoiceDepositsByInvoiceId.put(invoice.Id, invoice.ZVP_Invoice_Deposits__c);
        }

      /*  for(AggregateResult paymentAlloc : paymentAllocs){
            Decimal deposit = InvoiceDepositsByInvoiceId.remove((Id)paymentAlloc.get('blng__Invoice__c'));
            deposit += (decimal)paymentAlloc.get('NetAmount');
            InvoiceDepositsByInvoiceId.put((Id)paymentAlloc.get('blng__Invoice__c'), deposit);
        } */
        /*for(AggregateResult creditNoteAlloc : creditNoteAllocs){
            Decimal deposit = InvoiceDepositsByInvoiceId.remove((Id)creditNoteAlloc.get('blng__InvoiceLine__r.blng__Invoice__c'));
            deposit += (decimal)creditNoteAlloc.get('NetAmount');
            InvoiceDepositsByInvoiceId.put((Id)creditNoteAlloc.get('blng__InvoiceLine__r.blng__Invoice__c'), deposit);
        }
        for(AggregateResult debitNoteAlloc : debitNoteAllocs){
            Decimal deposit = InvoiceDepositsByInvoiceId.remove((Id)debitNoteAlloc.get('blng__InvoiceLine__r.blng__Invoice__c'));
            deposit += (decimal)debitNoteAlloc.get('NetAmount');
            InvoiceDepositsByInvoiceId.put((Id)debitNoteAlloc.get('blng__InvoiceLine__r.blng__Invoice__c'), deposit);
        }*/

        InvoiceTotalsByInvoiceId = new Map<Id, Decimal>();
        for(blng__Invoice__c invoice : Invoices){
            Decimal deposit = InvoiceDepositsByInvoiceId.get(invoice.Id); 
            InvoiceTotalsByInvoiceId.put(invoice.Id, invoice.blng__TotalAmount__c - deposit);
        }
    }

    private Map<Id, List<InvoiceLineWrapper>> CreateInvoiceLineWrappers(List<blng__Invoice__c> invs, map<Id, string> dealNameMap){
        Map<Id, List<InvoiceLineWrapper>> results = new Map<Id, List<InvoiceLineWrapper>>();

        for(blng__Invoice__c invoice : invs){
            Map<Id, InvoiceLineWrapper> invoiceLineWrappersById = new Map<Id, InvoiceLineWrapper>();
            Map<Id, blng__InvoiceLine__c> invoiceLineByOrderProductId = new Map <Id, blng__InvoiceLine__c>();


            for(blng__InvoiceLine__c invoiceLine : invoice.blng__InvoiceInvoiceLines__r){
                invoiceLineByOrderProductId.put(invoiceLine.blng__OrderProduct__c, invoiceLine);
                String dealName = dealNameMap.get(invoiceLine.Id);
               // system.debug('createinvlinewrapper deal name: ' + dealName);

                if(invoiceLine.blng__OrderProduct__r.SBQQ__RequiredBy__c == null){
                    InvoiceLineWrapper wrapper = new InvoiceLineWrapper(invoiceLine, VersionsBySalesLineHeaderId, NTAsByVersionId, invoice.blng__Account__r.ZVP_NTA_Presentation_Type__c, dealName);
                    invoiceLineWrappersById.put(invoiceLine.Id, wrapper);
                }else if(invoiceLine.blng__OrderProduct__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c == null){
                    blng__InvoiceLine__c parentInvoiceLine = invoiceLineByOrderProductId.get(invoiceLine.blng__OrderProduct__r.SBQQ__RequiredBy__c);
                    if ( parentInvoiceLine <> null){
                    InvoiceLineWrapper headerWrapper = invoiceLineWrappersById.get(parentInvoiceLine.Id);
                    if(parentInvoiceLine != null){
                        headerWrapper.ChildLines.add(new InvoiceLineWrapper(invoiceLine, VersionsBySalesLineHeaderId, NTAsByVersionId, invoice.blng__Account__r.ZVP_NTA_Presentation_Type__c, dealName));
                    }else{
                        InvoiceLineWrapper wrapper = new InvoiceLineWrapper(invoiceLine, VersionsBySalesLineHeaderId, NTAsByVersionId, invoice.blng__Account__r.ZVP_NTA_Presentation_Type__c, dealName);
                        invoiceLineWrappersById.put(invoiceLine.Id, wrapper);
                    } 
                }
                else {  // No OP Parent Line use Dummy Wrapper Line
                    InvoiceLineWrapper wrapper = new InvoiceLineWrapper(invoiceLine, VersionsBySalesLineHeaderId, NTAsByVersionId, invoice.blng__Account__r.ZVP_NTA_Presentation_Type__c, dealName);
                    invoiceLineWrappersById.put(invoiceLine.Id, wrapper);
                }
                }else{
                    blng__InvoiceLine__c parentInvoiceLine = invoiceLineByOrderProductId.get(invoiceLine.blng__OrderProduct__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c);
                    if ( parentInvoiceLine <> null){
                    InvoiceLineWrapper headerWrapper = invoiceLineWrappersById.get(parentInvoiceLine.Id);
                    blng__InvoiceLine__c middleLine = invoiceLineByOrderProductId.get(invoiceLine.blng__OrderProduct__r.SBQQ__RequiredBy__c);
                    if(middleLine != null){
                        for(InvoiceLineWrapper middleWrapper : headerWrapper.ChildLines){
                            if(middleWrapper.InvoiceLine.Id == middleLine.Id){
                                middleWrapper.ChildLines.add(new InvoiceLineWrapper(invoiceLine, VersionsBySalesLineHeaderId, NTAsByVersionId, invoice.blng__Account__r.ZVP_NTA_Presentation_Type__c, dealName));
                            }
                        }
                    }else{
                        InvoiceLineWrapper wrapper = new InvoiceLineWrapper(invoiceLine, VersionsBySalesLineHeaderId, NTAsByVersionId, invoice.blng__Account__r.ZVP_NTA_Presentation_Type__c, dealName);
                        invoiceLineWrappersById.put(invoiceLine.Id, wrapper);
                    }
                    }
                    else { // No OP Parent Line use Dummy Wrapper Line
                        InvoiceLineWrapper wrapper = new InvoiceLineWrapper(invoiceLine, VersionsBySalesLineHeaderId, NTAsByVersionId, invoice.blng__Account__r.ZVP_NTA_Presentation_Type__c, dealName);
                        invoiceLineWrappersById.put(invoiceLine.Id, wrapper);
                    }
                }
            }

            results.put(invoice.Id, invoiceLineWrappersById.values());
        }

        return results;
    }

    public class InvoiceLineWrapper{

        public blng__InvoiceLine__c InvoiceLine {get;set;}
        public List<InvoiceLineWrapper> ChildLines {get;set;}
        public List<DistributionDisplayController.VersionWrapper> Versions {get;set;}
        public string InvLineDealName {get;set;}

        public Decimal RolledUpSubTotal {
            get{
                Decimal amount = InvoiceLine.blng__Subtotal__c;
                for (InvoiceLineWrapper topLineWrapper : ChildLines){
                    amount += topLineWrapper.InvoiceLine.blng__Subtotal__c;

                    for(InvoiceLineWrapper secondLine : topLineWrapper.ChildLines){
                        amount += secondLine.InvoiceLine.blng__Subtotal__c;

                        for(InvoiceLineWrapper thridLine : secondLine.ChildLines){
                            amount += thridLine.InvoiceLine.blng__Subtotal__c;
                        }
                    }
                }
                return amount;
            }
        }
        public Decimal RolledUpTax {
            get{
                Decimal amount = 0;
                if(InvoiceLine.blng__TaxAmount__c <> null) amount = InvoiceLine.blng__TaxAmount__c;
               
                for (InvoiceLineWrapper topLineWrapper : ChildLines){
                    if(topLineWrapper.InvoiceLine.blng__TaxAmount__c <> null) amount += topLineWrapper.InvoiceLine.blng__TaxAmount__c;

                    for(InvoiceLineWrapper secondLine : topLineWrapper.ChildLines){
                        if(secondLine.InvoiceLine.blng__TaxAmount__c<>null) amount += secondLine.InvoiceLine.blng__TaxAmount__c;

                        for(InvoiceLineWrapper thridLine : secondLine.ChildLines){
                            if(thridLine.InvoiceLine.blng__TaxAmount__c<>null) amount += thridLine.InvoiceLine.blng__TaxAmount__c;
                        }
                    }
                }
                return amount;
            }
        }
        public Decimal RolledUpTotal {
            get{
                Decimal amount = InvoiceLine.blng__TotalAmount__c;
                for (InvoiceLineWrapper topLineWrapper : ChildLines){
                    amount += topLineWrapper.InvoiceLine.blng__TotalAmount__c;

                    for(InvoiceLineWrapper secondLine : topLineWrapper.ChildLines){
                        amount += secondLine.InvoiceLine.blng__TotalAmount__c;

                        for(InvoiceLineWrapper thridLine : secondLine.ChildLines){
                            amount += thridLine.InvoiceLine.blng__TotalAmount__c;
                        }
                    }
                }
                return amount;
            }
        }

        public Decimal Quantity {
            get{
                Decimal qty = InvoiceLine.ZVP_Print_Quantity__c;
                //solo uses postcard + bulk to match PA
                if(InvoiceLine.ZVP_Product_Code__c=='Wrapper_SOLO') qty = null;
                //digital gets cleared out
                if(InvoiceLine.ZVP_Product_Code__c.startsWith('Wrapper') && InvoiceLine.blng__OrderProduct__r.Product2.ZVP_Product_Type__c=='DigitalProducts[6]') qty = null;
                return qty;
            }
        }

        public Boolean HasChildLines {
            get{
                return ChildLines.size() > 0;
            }
        }

        public String StartDateDisplay {
            get{
                return InvoiceLine.blng__StartDate__c.format();
            }
        }

        public String ProductName {
            get{
                string productName;
                productName = InvoiceLine.Name;
               // system.debug('productName deal name: ' + InvLineDealName);
                if(InvLineDealName <> null) productName += ' - ' + InvLineDealName;
               // system.debug('productname: ' + productName);
                return productName;
            }
        }

        public Boolean IsPrint {
            get{
                return InvoiceLine.blng__OrderProduct__r.Product2.Family.contains('Print');
            }
        }

        public Boolean IsSurcharge {
            get{
                return InvoiceLine.ZVP_Product_Code__c == 'Surcharge';
            }
        }

        public Boolean IsTradeBarter{
            get{ 
                return InvoiceLine.ZVP_Product_Code__c == 'TradeBarter';
            }
        }
        
        public Boolean ShowAsDistribution {
            get{
                return IsPrint && Versions != null && (Versions.size() > 0);
                //return true;
            }
        }

        public Boolean ShowExpandedDistribution {get;set;}

        public InvoiceLineWrapper(blng__InvoiceLine__c il, Map<Id, List<ZVP_Distribution_Version__c>> versionsBySalesLineHeaderId, Map<Id, List<ZVP_Job_NTA_Selection__c>> NTAsByVersionId, String ntaPresentationType, String DealName){
            InvoiceLine = il;
            ChildLines = new List<InvoiceLineWrapper>();
            Versions = new List<DistributionDisplayController.VersionWrapper>();
            ShowExpandedDistribution = ntaPresentationType == 'Show Full NTA Name';
            InvLineDealName = dealName;
           // system.debug('InvoiceLineWrapper dealname: ' + dealName);
            
            //limit NTA selections to only those this invoice's client owns (multi client)
            Id accountId = il.blng__Invoice__r.blng__Account__c;
            
            //for loop here
            for(Id ver : NTAsByVersionId.keyset()){
                List<ZVP_Job_NTA_Selection__c> allNTAs = NTAsByVersionId.get(ver);
                List<ZVP_Job_NTA_Selection__c> ownedNTAs = new List<ZVP_Job_NTA_Selection__c>();
                for(ZVP_Job_NTA_Selection__c nta : allNTAs){
                    if(nta.ZVP_NTA_Ownership__c == null){
                        ownedNTAs.add(nta);
                    } else if(nta.ZVP_NTA_Ownership__c.contains(accountId)) {
                        ownedNTAs.add(nta);
                    }
                }
                //replace list with owned list
                NTAsByVersionId.put(ver, ownedNTAs);

            }
            //pull map's values and replace

            List<ZVP_Distribution_Version__c> versionsList = versionsBySalesLineHeaderId.get(il.blng__OrderProduct__r.ZVP_Sales_Line_Header__c);
            if(versionsList != null && IsPrint){
                for(ZVP_Distribution_Version__c version : versionsList){
                    Versions.add(new DistributionDisplayController.VersionWrapper(version, NTAsByVersionId.get(version.Id), ShowExpandedDistribution));
                }
                //System.debug('Invoice Line: ' + il.Id + ' Versions: ' + JSON.serialize(Versions));
            }
        }
    }


}