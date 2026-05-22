public with sharing class AccountingPaymentsController {
    @AuraEnabled(cacheable=true)
    public static List<PaymentSummary> getPayments(Date fromDate, Date toDate, ID franId){
        
        list<PaymentSummary> payments = new list<PaymentSummary>();

        //system.debug('getAdjustments called');
        system.debug('from date: '+ fromDate);
        system.debug('to date: '+ toDate);
        system.debug('franId: ' + franId);
    
        //variables
        list<blng__PaymentAllocationInvoiceLine__c> paymentAllocs = new list<blng__PaymentAllocationInvoiceLine__c>();
        string paQuery;
        list<blng__PaymentAllocationDebitNoteLine__c> padnlAllocs = new list<blng__PaymentAllocationDebitNoteLine__c>();
        string dnQuery;
        datetime toDateTime;
        datetime fromDateTime;
        string curKey;
        map<string, PaymentSummary> keyPaySummMap = new map<string, PaymentSummary>();
        PaymentSummary tempPayment = new PaymentSummary();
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

        //get payment allocs to invoice lines
        paQuery  =  'SELECT Id ' +
                        ',Name ' +
                        ',CreatedDate ' +
                        ',ZVP_Allocation_Date__c ' +
                        ',blng__Amount__c ' +
                        ',ZVP_Effective_Amount__c ' +
                        ',blng__ImpactAmount__c ' +
                        ',blng__Type__c ' +
                        ',blng__Payment__c ' +
                        ',blng__Payment__r.Name ' +
                        ',blng__Payment__r.blng__PaymentDate__c ' +
                        ',blng__Payment__r.ZVP_Chargent_Transaction__c ' +
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c ' +
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Credit_Card_Type__c ' +
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Bank_Account_Type__c ' +
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Check_Number__c ' +
                        ',blng__InvoiceLine__c ' +
                        ',blng__InvoiceLine__r.blng__Invoice__c ' +
                        ',blng__InvoiceLine__r.blng__Invoice__r.Name ' +
                        ',blng__Payment__r.blng__Account__c ' +
                        ',blng__Payment__r.blng__Account__r.Name ' +
                        ',blng__Payment__r.blng__Account__r.ZVP_External_ID__c ' +
                        ',blng__Payment__r.blng__Account__r.Owner.Name ' +
                        ',blng__Payment__r.blng__Account__r.ZVP_Franchise__r.Name ' +
                        ',blng__Payment__r.blng__Account__r.ZVP_Franchise__r.AccountNumber ' +
            			',blng__Payment__r.blng__Account__r.ZVP_Franchise__c ' +
                    'FROM blng__PaymentAllocationInvoiceLine__c ' +
                    'WHERE ZVP_Allocation_Date__c >= :fromDateTime ' + 
                    'AND ZVP_Allocation_Date__c < :toDateTime ' ;

        //limit franchises if not null
        if(franId <> NULL){ 
            paQuery = paQuery + ' AND blng__Payment__r.blng__Account__r.ZVP_Franchise__c = :franId ';
        }

        //add sort
        paQuery = paQuery + ' ORDER BY blng__Payment__r.blng__Account__r.Name, CreatedDate DESC ';

        paymentAllocs = Database.query(paQuery);

        system.debug('payment Allocs size: ' + paymentAllocs.size());

        //get payment allocs to debit notes
        dnQuery =   'SELECT id ' + 
                        ',Name ' +   
                        ',CreatedDate ' +  
                        ',ZVP_Allocation_Date__c ' + 
                        ',blng__Amount__c ' +  
                        ',blng__ImpactAmount__c ' +  
                        ',ZVP_Effective_Amount__c ' +
                        ',blng__Type__c ' +  
                        ',blng__Payment__c ' +  
                        ',blng__Payment__r.Name ' +  
                        ',blng__Payment__r.blng__PaymentDate__c ' +  
                        ',blng__Payment__r.ZVP_Chargent_Transaction__c ' +  
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c ' +  
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Credit_Card_Type__c  ' +  
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Bank_Account_Type__c ' +  
                        ',blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Check_Number__c ' +  
                        ',blng__DebitNoteLine__c ' +
                        ',blng__DebitNoteLine__r.blng__DebitNote__c ' +
                        ',blng__DebitNoteLine__r.blng__DebitNote__r.Name ' + 
                        ',blng__Payment__r.blng__Account__c ' +  
            			',blng__Payment__r.blng__Account__r.Owner.Name ' +
                        ',blng__Payment__r.blng__Account__r.Name ' + 
                        ',blng__Payment__r.blng__Account__r.ZVP_Franchise__c ' +  
            			',blng__Payment__r.blng__Account__r.ZVP_External_ID__c ' +
            			',blng__Payment__r.blng__Account__r.ZVP_Franchise__r.Name ' +
            			',blng__Payment__r.blng__Account__r.ZVP_Franchise__r.AccountNumber ' +
                    'FROM blng__PaymentAllocationDebitNoteLine__c ' +
                    'WHERE ZVP_Allocation_Date__c >= :fromDateTime ' + 
                    'AND ZVP_Allocation_Date__c < :toDateTime ' ;

        //limit franchises if not null
        if(franId <> NULL){ 
            dnQuery = dnQuery + ' AND blng__Payment__r.blng__Account__r.ZVP_Franchise__c = :franId ';
        }

        //add sort
        dnQuery = dnQuery + ' ORDER BY blng__Payment__r.blng__Account__r.Name, CreatedDate DESC ';

        padnlAllocs = Database.query(dnQuery);

        system.debug('payment to DN Allocs size: ' + padnlAllocs.size());


        //aggregate to Invoice/dn + Payment + Alloc Date
        //loop payment to invoice line allocations
        for(blng__PaymentAllocationInvoiceLine__c pail : paymentAllocs){
            createDate = pail.ZVP_Allocation_Date__c.date();
            system.debug('create date: ' + createDate);
            curKey = (string)pail.blng__InvoiceLine__r.blng__Invoice__c + (string)pail.blng__Payment__c + createDate.format();
            system.debug('curKey: '+ curKey);
            //check if already in map
            if(keyPaySummMap.containsKey(curKey)){
                system.debug('contains key');
                //aggregate
                tempPayment = keyPaySummMap.get(curKey);
                tempPayment.Amount = tempPayment.Amount + pail.ZVP_Effective_Amount__c;
                keyPaySummMap.put(curKey, tempPayment);
            } else {
                //insert
                /*tempPayment = new PaymentSummary();
                tempPayment.PayKey = curKey;
                tempPayment.AccountId = pail.blng__Payment__r.blng__Account__c;
                tempPayment.AccountName = pail.blng__Payment__r.blng__Account__r.Name;
                tempPayment.AccountOwner = pail.blng__Payment__r.blng__Account__r.Owner.Name;
                tempPayment.Amount = pail.ZVP_Effective_Amount__c;  
                tempPayment.ClientExtId = pail.blng__Payment__r.blng__Account__r.ZVP_External_ID__c;
                tempPayment.Franchise = pail.blng__Payment__r.blng__Account__r.ZVP_Franchise__r.Name;
                tempPayment.TargetName = pail.blng__InvoiceLine__r.blng__Invoice__r.Name;
                tempPayment.InvoiceId = pail.blng__InvoiceLine__r.blng__Invoice__c;
                tempPayment.PaymentId = pail.blng__Payment__c;
                tempPayment.PaymentName = pail.blng__Payment__r.Name;
                tempPayment.MarketId = pail.blng__Payment__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                tempPayment.PaymentDate = pail.blng__Payment__r.blng__PaymentDate__c;
                tempPayment.AllocationDate = createDate;
                if( pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c=='Credit Card'){
                    tempPayment.PaymentMethod = pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Credit_Card_Type__c;
                }else if(pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c=='Credit Card' || pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c=='Bank Account') {
                    tempPayment.PaymentMethod = 'ACH';
                }  else {
                    tempPayment.PaymentMethod = pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c;
                }               
                tempPayment.CheckNumber = pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Check_Number__c; 
				keyPaySummMap.put(curKey, tempPayment);*/
                tempPayment = createPaymentSummary(pail, curKey, createDate);
                keyPaySummMap.put(curKey, tempPayment);
            }
        }

        //loop payment to debit note line allocations
        for(blng__PaymentAllocationDebitNoteLine__c padnl : padnlAllocs){
            createDate = padnl.ZVP_Allocation_Date__c.date();
            system.debug('create date: ' + createDate);
            curKey = (string)padnl.blng__DebitNoteLine__r.blng__DebitNote__c + (string)padnl.blng__Payment__c + createDate.format();
            system.debug('curKey: '+ curKey);
            //check if already in map
            if(keyPaySummMap.containsKey(curKey)){
                system.debug('contains key');
                //aggregate
                tempPayment = keyPaySummMap.get(curKey);
                tempPayment.Amount = tempPayment.Amount + padnl.ZVP_Effective_Amount__c; //WIP
                keyPaySummMap.put(curKey, tempPayment);
            } else {
                //insert
                tempPayment = new PaymentSummary();
                tempPayment.PayKey = curKey;
                tempPayment.AccountId = padnl.blng__Payment__r.blng__Account__c;
                tempPayment.AccountName = padnl.blng__Payment__r.blng__Account__r.Name;
                tempPayment.AccountOwner = padnl.blng__Payment__r.blng__Account__r.Owner.Name;
                tempPayment.Amount = padnl.ZVP_Effective_Amount__c;   //WIP
                tempPayment.ClientExtId = padnl.blng__Payment__r.blng__Account__r.ZVP_External_ID__c;
                tempPayment.Franchise = padnl.blng__Payment__r.blng__Account__r.ZVP_Franchise__r.Name;
                tempPayment.TargetName = padnl.blng__DebitNoteLine__r.blng__DebitNote__r.Name;
                tempPayment.DebitNoteId = padnl.blng__DebitNoteLine__r.blng__DebitNote__c;
                tempPayment.PaymentId = padnl.blng__Payment__c;
                tempPayment.PaymentName = padnl.blng__Payment__r.Name;
                tempPayment.MarketId = padnl.blng__Payment__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                tempPayment.PaymentDate = padnl.blng__Payment__r.blng__PaymentDate__c;
                tempPayment.AllocationDate = createDate;
                if( padnl.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c=='Credit Card'){
                    tempPayment.PaymentMethod = padnl.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Credit_Card_Type__c;
                }else if(padnl.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c=='Credit Card' || padnl.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c=='Bank Account') {
                    tempPayment.PaymentMethod = 'ACH';
                }  else {
                    tempPayment.PaymentMethod = padnl.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c;
                }               
                tempPayment.CheckNumber = padnl.blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Check_Number__c; 
                keyPaySummMap.put(curKey, tempPayment);
            }
        }

        //loop map values and add to final list if effective amount is not zero
        for(PaymentSummary ps : keyPaySummMap.values()){
            if(ps.Amount<> 0){
                payments.add(ps);
            }
        }
        return payments;
    
    }
    
    @TestVisible
    private static PaymentSummary createPaymentSummary(
        blng__PaymentAllocationInvoiceLine__c pail,
        String curKey,
        Date createDate
    ) {
        PaymentSummary tempPayment = new PaymentSummary();
        
        tempPayment.PayKey = curKey;
        tempPayment.AccountId = pail.blng__Payment__r.blng__Account__c;
        tempPayment.AccountName = pail.blng__Payment__r.blng__Account__r.Name;
        tempPayment.AccountOwner = pail.blng__Payment__r.blng__Account__r.Owner.Name;
        tempPayment.Amount = pail.ZVP_Effective_Amount__c;
        tempPayment.ClientExtId = pail.blng__Payment__r.blng__Account__r.ZVP_External_ID__c;
        tempPayment.Franchise = pail.blng__Payment__r.blng__Account__r.ZVP_Franchise__r.Name;
        tempPayment.TargetName = pail.blng__InvoiceLine__r.blng__Invoice__r.Name;
        tempPayment.InvoiceId = pail.blng__InvoiceLine__r.blng__Invoice__c;
        tempPayment.PaymentId = pail.blng__Payment__c;
        tempPayment.PaymentName = pail.blng__Payment__r.Name;
        tempPayment.MarketId = pail.blng__Payment__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
        tempPayment.PaymentDate = pail.blng__Payment__r.blng__PaymentDate__c;
        tempPayment.AllocationDate = createDate;
        
        if (pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c == 'Credit Card') {
            tempPayment.PaymentMethod =
                pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Credit_Card_Type__c;
            
        } else if (
            pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c == 'Credit Card' ||
            pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c == 'Bank Account'
        ) {
            tempPayment.PaymentMethod = 'ACH';
            
        } else {
            tempPayment.PaymentMethod =
                pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ChargentOrders__Payment_Method__c;
        }
        
        tempPayment.CheckNumber =
            pail.blng__Payment__r.ZVP_Chargent_Transaction__r.ZVP_Check_Number__c;
        
        return tempPayment;
    }

            //custom object 
            public class PaymentSummary {
                @AuraEnabled public string payKey {get; set; } //payment id + invoice/dn id + alloc date
                @AuraEnabled public Id AccountId { get; set; }
                @AuraEnabled public String AccountName { get; set; }
                @AuraEnabled public String MarketId { get; set; }
                @AuraEnabled public String ClientExtId { get; set; }
                @AuraEnabled public String AccountOwner { get; set; }
                @AuraEnabled public String Franchise { get; set; }
                @AuraEnabled public Id InvoiceId { get; set; }
                @AuraEnabled public String TargetName { get; set; } 
                @AuraEnabled public Id DebitNoteId { get; set; }
                @AuraEnabled public Id PaymentId { get; set; }
                @AuraEnabled public String PaymentName { get; set; } 
                @AuraEnabled public Date PaymentDate { get; set; }
                @AuraEnabled public Date AllocationDate { get; set; }
                @AuraEnabled public Decimal Amount { get; set; }
                @AuraEnabled public String PaymentMethod { get; set; } 
                @AuraEnabled public String CheckNumber { get; set; }     
    
        
                
            }

}