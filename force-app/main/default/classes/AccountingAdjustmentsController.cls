public with sharing class AccountingAdjustmentsController {

    @AuraEnabled(cacheable=true)
    public static List<Adjustment> getAdjustments(Date fromDate, Date toDate, ID franId){
        
        //system.debug('getAdjustments called');
        system.debug('from date: '+ fromDate);
        system.debug('to date: '+ toDate);
        system.debug('franId: ' + franId);

        //variables
        List<Adjustment> adjustmentList = new List<Adjustment>();     
        List<blng__CreditNoteAllocation__c > cnAllocList = new list<blng__CreditNoteAllocation__c >();
        List<blng__CreditNote__c > cnConvertList = new list<blng__CreditNote__c >();
        List<blng__DebitNoteAllocation__c> dnAllocList = new List<blng__DebitNoteAllocation__c>();
        List<blng__DebitNoteAllocationCreditNoteLine__c> dnCnAllocList = new list<blng__DebitNoteAllocationCreditNoteLine__c>();
        string dynQueryCN;
        string dynQueryConvert;
        string dynQueryDNINV;
        string dynQueryDNCN;
        datetime toDateTime;
        datetime fromDateTime;
        string curAdjustKey;
        map<string, Adjustment> keyAdjustmentMap = new map<string, Adjustment>();
        Adjustment tempAdjust = new Adjustment();
        date createdate;

        //created date is a datetime so need to compensate 
        if(fromDate==null){
            fromDate = date.today();
        }
        if(toDate==null) {
            toDate = date.today();
        }

        fromDateTime = datetime.newInstance(fromDate.year(), fromDate.month(), fromDate.day(), 00, 00, 00);
		//add a day so query datetime less than midnight next day
        toDate = toDate.addDays(1);
        toDateTime = datetime.newInstance(toDate.year(), toDate.month(), toDate.day(), 00, 00, 00);
        system.debug('todatetime: ' + toDateTime);

        // credit note allocations
		dynQueryCN =  'SELECT Id '+
                        ',CreatedDate ' + 
                        ',ZVP_Allocation_Date__c ' +
                        ',blng__InvoiceLine__c ' +
                        ',blng__CreditNoteLine__c ' +
                        ',blng__InvoiceLine__r.blng__Invoice__c ' +
                        ',blng__InvoiceLine__r.blng__Invoice__r.Name ' +
                        ',blng__Amount__c ' + 
                        ',ZVP_Effective_Amount__c ' +
                        ',blng__ImpactAmount__c ' +
                        ',blng__Type__c ' +
                        ',blng__Unallocated__c ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__c ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.Name ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Impacts_Commissions__c  '+
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__CreditNoteSourceAction__c ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__CreditNoteDate__c ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__c ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.Name ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.Owner.Name ' +
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_External_ID__c ' + 
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_Franchise__r.Name ' + 
                        ',blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber ' +
                    'FROM blng__CreditNoteAllocation__c ' +
                    'WHERE ZVP_Allocation_Date__c >= :fromDateTime ' +
                    'AND ZVP_Allocation_Date__c < :toDateTime ' +
                    'AND blng__Amount__c <> 0 '; //ignore zeros autocreated from cancel and rebills


        //limit franchises if not null
        if(franId <> NULL){ 
            dynQueryCN = dynQueryCN + ' AND blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_Franchise__c = :franId ';
        }

        //add sort
        dynQueryCN = dynQueryCN + ' ORDER BY blng__CreditNoteLine__r.blng__CreditNote__c, CreatedDate DESC ';

        //system.debug('dynQueryCN:' + dynQueryCN);

        //get list of CN allocations
        cnAllocList = Database.query(dynQueryCN);    
        system.debug('cnAllocList size: ' + cnAllocList.size());
        
        //Convert Negative Lines CN
		dynQueryConvert =  'SELECT Id ' +
                            ',CreatedDate ' +
                            ',Name ' +
                            ',blng__CreditNoteSourceAction__c ' +
                            ',ZVP_Credit_Adjustment_Type__c ' +
                            ',blng__CreditNoteDate__c ' +
                            ',blng__TotalAmount__c ' +
                            ',blng__Account__c ' +
                            ',blng__Account__r.Name ' +
                            ',blng__Account__r.Owner.Name ' +
                            ',blng__Account__r.ZVP_External_ID__c ' +
                            ',blng__Account__r.ZVP_Franchise__r.Name ' +
                            ',blng__Account__r.ZVP_Franchise__r.AccountNumber ' +
                            ',blng__RelatedInvoice__c ' +
                            ',blng__RelatedInvoice__r.Name ' +
                            'FROM blng__CreditNote__c ' +
                        'WHERE CreatedDate >= :fromDateTime ' +
                            'AND CreatedDate < :toDateTime ' +
                            'AND blng__CreditNoteSourceAction__c = \'Negative Lines Conversion\' ';


        //limit franchises if not null
        if(franId <> NULL){ 
            dynQueryConvert = dynQueryConvert + ' AND blng__Account__r.ZVP_Franchise__c = :franId ';
        }

        //add sort
        dynQueryConvert = dynQueryConvert + ' ORDER BY CreatedDate ';

        //system.debug('dynQueryConvert:' + dynQueryConvert);

        //get list of CN allocations
        cnConvertList = Database.query(dynQueryConvert);    
        system.debug('cnConvertList size: ' + cnConvertList.size());

        //debit note allocations  
        //build SOQL query based on input
        dynQueryDNINV = 'SELECT Id ' +
                        ',CreatedDate ' +
                        ',ZVP_Allocation_Date__c ' +
                        ',blng__InvoiceLine__c ' +  
                        ',blng__DebitNoteLine__c ' +  
                        ',blng__InvoiceLine__r.blng__Invoice__c ' +
                        ',blng__InvoiceLine__r.blng__Invoice__r.Name ' +  
                        ',blng__Amount__c ' +   
                        ',ZVP_Effective_Amount__c ' +  
                        ',blng__ImpactAmount__c ' +  
                        ',blng__Type__c ' +  
                        ',blng__Unallocated__c ' + 
                        ',blng__DebitNoteLine__r.blng__DebitNote__c ' +
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.Name ' +
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Impacts_Commissions__c ' +  
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c ' +  
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.blng__DebitNoteDate__c ' +  
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__c ' +  
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.Name ' +  
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.Owner.Name ' +
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_External_ID__c ' +   
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.Name ' +   
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber ' +  
                    'FROM blng__DebitNoteAllocation__c ' +  
                    'WHERE ZVP_Allocation_Date__c >= :fromDateTime ' +
                    'AND ZVP_Allocation_Date__c < :toDateTime ' +
                    'AND blng__Amount__c <> 0 ';

        //limit franchises if not null
        if(franId <> NULL){ 
            dynQueryDNINV = dynQueryDNINV + ' AND blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__c = :franId ';
        }

        //add sort
        dynQueryDNINV = dynQueryDNINV + ' ORDER BY blng__DebitNoteLine__r.blng__DebitNote__c, CreatedDate DESC ';
        
        //get list of DN allocations
        dnAllocList = Database.query(dynQueryDNINV);
        system.debug('dnInvAllocList size: ' + dnAllocList.size());
        
        //get DN to CN allocations (exclude if just to cancel each other out)
        dynQueryDNCN = 'SELECT id ' +
                            ',Name ' +
                            ',CreatedDate ' +
                            ',ZVP_Allocation_Date__c ' +
                            ',blng__Amount__c ' +
                            ',blng__ImpactAmount__c ' +
                            ',ZVP_Effective_Amount__c ' +
                            ',blng__Type__c ' +
                            ',blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c ' +
                            ',blng__DebitNote__c ' +
                            ',blng__DebitNote__r.Name ' +
                            ',blng__DebitNote__r.blng__DebitNoteDate__c ' +
                            ',blng__DebitNote__r.blng__Account__c ' +
                            ',blng__DebitNote__r.blng__Account__r.Name ' +
                            ',blng__DebitNote__r.blng__Account__r.Owner.Name ' +
                            ',blng__DebitNote__r.blng__Account__r.ZVP_External_ID__c ' +
                            ',blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.Name ' +
                            ',blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber ' +
                            ',blng__DebitNote__r.blng__Account__r.ZVP_Franchise__c ' +
                            ',blng__CreditNoteLine__c ' +
                            ',blng__CreditNoteLine__r.blng__CreditNote__c ' +
                            ',blng__CreditNoteLine__r.blng__CreditNote__r.Name ' +
                        'FROM blng__DebitNoteAllocationCreditNoteLine__c ' +  
                        'WHERE ZVP_Allocation_Date__c >= :fromDateTime ' +
                        'AND ZVP_Allocation_Date__c < :toDateTime ' +
                        'AND blng__Amount__c <> 0 ';

        //if not unit test limit net allocations (test runs too fast for rollups)
        if(!test.isRunningTest()){
            dynQueryDNCN = dynQueryDNCN + 'AND blng__CreditNoteLine__r.blng__CreditNote__r.blng__NetAllocations__c <> 0 ';
        }
        
        //limit franchises if not null
        if(franId <> NULL){ 
            dynQueryDNCN = dynQueryDNCN + ' AND blng__DebitNote__r.blng__Account__r.ZVP_Franchise__c = :franId ';
        }

        //add sort
        dynQueryDNCN = dynQueryDNCN + ' ORDER BY blng__DebitNote__c, CreatedDate DESC ';

        //system.debug('dynQueryDNCN:' + dynQueryDNCN);

        //get list of DN to CN allocations
        dnCnAllocList = Database.query(dynQueryDNCN);    
        system.debug('dncnAllocList size: ' + dnCnAllocList.size());




//aggregate to source note + target object + createddate
        //loop CN to invoice line
        for(blng__CreditNoteAllocation__c cna : cnAllocList){
            createDate = cna.ZVP_Allocation_Date__c.date();
            curAdjustKey = (string)cna.blng__CreditNoteLine__r.blng__CreditNote__c + (string)cna.blng__InvoiceLine__r.blng__Invoice__c + createDate.format();
            //check if already in map
            if(keyAdjustmentMap.containsKey(curAdjustKey)){
                //aggregate
                tempAdjust = keyAdjustmentMap.get(curAdjustKey);
                tempAdjust.Total = tempAdjust.Total + cna.ZVP_Effective_Amount__c;
                if(cna.blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c == 'Bad Debt Write-Off'){
                    tempAdjust.WriteOff = tempAdjust.WriteOff + cna.ZVP_Effective_Amount__c;
                }else {
                    tempAdjust.NonWriteOff = tempAdjust.NonWriteOff + cna.ZVP_Effective_Amount__c;  
                }
                keyAdjustmentMap.put(curAdjustKey, tempAdjust);
            } else {
                //insert
                tempAdjust = new Adjustment();
                tempAdjust.AdjustKey = curAdjustKey;
                tempAdjust.AccountId = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__c;
                tempAdjust.AccountName = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.Name;
                tempAdjust.AccountOwner = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.Owner.Name;
                if(cna.blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c == null){
                    tempAdjust.AdjustmentType = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__CreditNoteSourceAction__c; 
                    tempAdjust.WriteOff = 0;
                    tempAdjust.NonWriteOff = cna.ZVP_Effective_Amount__c;  
                }else if(cna.blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c == 'Bad Debt Write-Off'){
                    tempAdjust.AdjustmentType = cna.blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c; 
                    tempAdjust.WriteOff = cna.ZVP_Effective_Amount__c;
                    tempAdjust.NonWriteOff = 0;
                }else {
                    tempAdjust.AdjustmentType = cna.blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c;
                    tempAdjust.WriteOff = 0;
                    tempAdjust.NonWriteOff = cna.ZVP_Effective_Amount__c;  
                }
                tempAdjust.Total = cna.ZVP_Effective_Amount__c;  
                tempAdjust.ClientExtId = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_External_ID__c;
                tempAdjust.Franchise = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_Franchise__r.Name;
                tempAdjust.TargetName = cna.blng__InvoiceLine__r.blng__Invoice__r.Name;
                tempAdjust.InvoiceId = cna.blng__InvoiceLine__r.blng__Invoice__c;
                tempAdjust.MarketId = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                tempAdjust.NoteName = cna.blng__CreditNoteLine__r.blng__CreditNote__r.Name;
                tempAdjust.NoteType = 'CN';
                tempAdjust.PostingDate = cna.blng__CreditNoteLine__r.blng__CreditNote__r.blng__CreditNoteDate__c;
                tempAdjust.AllocationDate = createDate;
                keyAdjustmentMap.put(curAdjustKey, tempAdjust);
            }
        }

        //loop convert neg lines CN
        for(blng__CreditNote__c cn : cnConvertList){
            createDate = cn.CreatedDate.date();
            curAdjustKey = (string)cn.Id + (string)cn.blng__RelatedInvoice__c + createDate.format();
            tempAdjust = new Adjustment();
                tempAdjust.AdjustKey = curAdjustKey;
                tempAdjust.AccountId = cn.blng__Account__c;
                tempAdjust.AccountName = cn.blng__Account__r.Name;
                tempAdjust.AccountOwner = cn.blng__Account__r.Owner.Name;
                tempAdjust.AdjustmentType = cn.blng__CreditNoteSourceAction__c; 
                tempAdjust.WriteOff = 0;
                tempAdjust.NonWriteOff = cn.blng__TotalAmount__c;  
                tempAdjust.Total = cn.blng__TotalAmount__c;  
                tempAdjust.ClientExtId = cn.blng__Account__r.ZVP_External_ID__c;
                tempAdjust.Franchise = cn.blng__Account__r.ZVP_Franchise__r.Name;
                tempAdjust.TargetName = cn.blng__RelatedInvoice__r.Name;
                tempAdjust.InvoiceId = cn.blng__RelatedInvoice__c;
                tempAdjust.MarketId = cn.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                tempAdjust.NoteName = cn.Name;
                tempAdjust.NoteType = 'CN';
                tempAdjust.PostingDate = cn.blng__CreditNoteDate__c;
                tempAdjust.AllocationDate = createDate;
                keyAdjustmentMap.put(curAdjustKey, tempAdjust);
        }

        //loop DN to invoice line
        for(blng__DebitNoteAllocation__c dna : dnAllocList){
            createDate = dna.ZVP_Allocation_Date__c.date();
            curAdjustKey = (string)dna.blng__DebitNoteLine__r.blng__DebitNote__c + (string)dna.blng__InvoiceLine__r.blng__Invoice__c + createDate.format();
            //check if already in map
            if(keyAdjustmentMap.containsKey(curAdjustKey)){
                //aggregate
                tempAdjust = keyAdjustmentMap.get(curAdjustKey);
                tempAdjust.Total = tempAdjust.Total + dna.ZVP_Effective_Amount__c;
                if(dna.blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c == 'Bad Debt Collection'){
                    tempAdjust.WriteOff = tempAdjust.WriteOff + dna.ZVP_Effective_Amount__c;
                }else {
                    tempAdjust.NonWriteOff = tempAdjust.NonWriteOff + dna.ZVP_Effective_Amount__c;  
                }
                keyAdjustmentMap.put(curAdjustKey, tempAdjust);
            } else {
                //insert
                tempAdjust = new Adjustment();
                tempAdjust.AdjustKey = curAdjustKey;
                tempAdjust.AccountId = dna.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__c;
                tempAdjust.AccountName = dna.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.Name;
                tempAdjust.AccountOwner = dna.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.Owner.Name;
                tempAdjust.AdjustmentType = dna.blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c;
                tempAdjust.Total = dna.ZVP_Effective_Amount__c;  
                if(dna.blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c == 'Bad Debt Collection'){
                    tempAdjust.WriteOff = dna.ZVP_Effective_Amount__c;
                    tempAdjust.NonWriteOff = 0;
                }else {
                    tempAdjust.WriteOff = 0;
                    tempAdjust.NonWriteOff = dna.ZVP_Effective_Amount__c;  
                }
                tempAdjust.ClientExtId = dna.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_External_ID__c;
                tempAdjust.Franchise = dna.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.Name;
                tempAdjust.TargetName = dna.blng__InvoiceLine__r.blng__Invoice__r.Name;
                tempAdjust.InvoiceId = dna.blng__InvoiceLine__r.blng__Invoice__c;
                tempAdjust.MarketId = dna.blng__DebitNoteLine__r.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                tempAdjust.NoteName = dna.blng__DebitNoteLine__r.blng__DebitNote__r.Name;
                tempAdjust.NoteType = 'DN';
                tempAdjust.PostingDate = dna.blng__DebitNoteLine__r.blng__DebitNote__r.blng__DebitNoteDate__c;
                tempAdjust.AllocationDate = createDate;
                keyAdjustmentMap.put(curAdjustKey, tempAdjust);
            }
        }

        //loop DN to CN
        for(blng__DebitNoteAllocationCreditNoteLine__c dnacn : dnCnAllocList){
            createDate = dnacn.ZVP_Allocation_Date__c.date();
            curAdjustKey = (string)dnacn.blng__DebitNote__c + (string)dnacn.blng__CreditNoteLine__r.blng__CreditNote__c + createDate.format();
            //check if already in map
            if(keyAdjustmentMap.containsKey(curAdjustKey)){
                //aggregate
                tempAdjust = keyAdjustmentMap.get(curAdjustKey);
                tempAdjust.Total = tempAdjust.Total + dnacn.ZVP_Effective_Amount__c;
                if(dnacn.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c == 'Bad Debt Collection'){
                    tempAdjust.WriteOff = tempAdjust.WriteOff + dnacn.ZVP_Effective_Amount__c;
                }else {
                    tempAdjust.NonWriteOff = tempAdjust.NonWriteOff + dnacn.ZVP_Effective_Amount__c;  
                }
                keyAdjustmentMap.put(curAdjustKey, tempAdjust);
            } else {
                //insert
                tempAdjust = new Adjustment();
                tempAdjust.AdjustKey = curAdjustKey;
                tempAdjust.AccountId = dnacn.blng__DebitNote__r.blng__Account__c;
                tempAdjust.AccountName = dnacn.blng__DebitNote__r.blng__Account__r.Name;
                tempAdjust.AccountOwner = dnacn.blng__DebitNote__r.blng__Account__r.Owner.Name;
                tempAdjust.AdjustmentType = dnacn.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c;
                tempAdjust.Total = dnacn.ZVP_Effective_Amount__c;  
                if(dnacn.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c == 'Bad Debt Collection'){
                    tempAdjust.WriteOff = dnacn.ZVP_Effective_Amount__c;
                    tempAdjust.NonWriteOff = 0;
                }else {
                    tempAdjust.WriteOff = 0;
                    tempAdjust.NonWriteOff = dnacn.ZVP_Effective_Amount__c;  
                }
                tempAdjust.ClientExtId = dnacn.blng__DebitNote__r.blng__Account__r.ZVP_External_ID__c;
                tempAdjust.Franchise = dnacn.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.Name;
                tempAdjust.TargetName = dnacn.blng__CreditNoteLine__r.blng__CreditNote__r.Name;
                tempAdjust.MarketId = dnacn.blng__DebitNote__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                tempAdjust.NoteName = dnacn.blng__DebitNote__r.Name;
                tempAdjust.NoteType = 'DN';
                tempAdjust.PostingDate = dnacn.blng__DebitNote__r.blng__DebitNoteDate__c;
                tempAdjust.AllocationDate = createDate;
                keyAdjustmentMap.put(curAdjustKey, tempAdjust);
            }
        }


        //build list from map.  exclude if net is zero
        for(Adjustment a : keyAdjustmentMap.values()){
            if(a.Total <> 0){
                adjustmentList.add(a);
            }
        }
        return adjustmentList;
    }

    //custom object - combines CN and DN adjustments with invoice data
    public class Adjustment {
        @AuraEnabled public String AdjustKey {get; set;} //source note id + target note/ invoice + alloc date
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String MarketId { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public String AccountOwner { get; set; }
        @AuraEnabled public String Franchise { get; set; }
        @AuraEnabled public Id InvoiceId { get; set; }
        @AuraEnabled public String TargetName { get; set; }
        @AuraEnabled public String NoteName { get; set; }
        @AuraEnabled public String NoteType {get; set;}
        @AuraEnabled public String AdjustmentType { get; set; }
        @AuraEnabled public Date PostingDate { get; set; }
        @AuraEnabled public Date AllocationDate {get; set;}
        @AuraEnabled public Decimal Total { get; set; }
        @AuraEnabled public Decimal WriteOff { get; set; }
        @AuraEnabled public Decimal NonWriteOff { get; set; }

        
    }

}