public with sharing class AccountingBillingsController {
    @AuraEnabled(cacheable=true)
    public static List<Billing> getBillings(Date fromDate, Date toDate, ID franId){
        
        system.debug('from date: '+ fromDate);
        system.debug('to date: '+ toDate);
        system.debug('franId: ' + franId);        
        
        //variables
        List<blng__Invoice__c> invAllCreated = new list<blng__Invoice__c>();
        List<Billing> invFinal = new list<Billing>();
        List<blng__CreditNote__c> cnList = new list<blng__CreditNote__c>();
        string invQuery;
        datetime toDateTime;
        datetime fromDateTime;
        Set<Id> invSet;
        Set<Id> rebilledInvSet;

        if(fromDate==null){
            fromDate = date.today();
        }
        if(toDate==null) {
            toDate = date.today();
        }

        invQuery ='SELECT Id ' +
                    ',Name ' +
                    ',blng__TotalAmount__c ' +
                    ',blng__InvoiceDate__c ' +
                    ',blng__InvoicePostedDate__c ' +
                    ',blng__Account__c ' +
                    ',blng__Account__r.Name ' +
                    ',blng__Account__r.ZVP_External_ID__c ' +
                    ',blng__Account__r.Owner.Name ' +
                    ',blng__Account__r.ZVP_Franchise__r.Name ' +
                    ',blng__Account__r.ZVP_Franchise__r.AccountNumber ' +
                    'FROM blng__Invoice__c ' +
                    'WHERE blng__InvoicePostedDate__c >= :fromDate ' + 
                    'AND blng__InvoicePostedDate__c <= :toDate ' +
                    'AND blng__TotalAmount__c <> 0 ' ;

        //limit franchises if not null
        if(franId <> NULL){ 
            invQuery = invQuery + ' AND blng__Account__r.ZVP_Franchise__c = :franId ';
        }

        //add sort
        invQuery = invQuery + ' ORDER BY blng__Account__r.Name, CreatedDate DESC ';

        invAllCreated = Database.query(invQuery);

        /*
        //get cancel and rebills created in SAME date range to exclude from return
        invSet = CPQ_Utils.getIdSetFromList(invAllCreated, 'Id');
        cnList = [SELECT Id
                    FROM blng__CreditNote__c
                    WHERE blng__RelatedInvoice__c IN :invSet
                    AND CreatedDate >= :fromDateTime  
                    AND CreatedDate < :toDateTime ];

        rebilledInvSet = CPQ_Utils.getIdSetFromList(cnList, 'blng__RelatedInvoice__c');

        //add inv to final list if not rebilled in same date range
        */
        for(blng__Invoice__c inv : invAllCreated){
           // if(!rebilledInvSet.contains(inv.Id)) {
                Billing b = new Billing();
                b.AccountId = inv.blng__Account__c;
                b.AccountName = inv.blng__Account__r.Name;
                b.AccountOwner = inv.blng__Account__r.Owner.Name;
                b.ClientExtId = inv.blng__Account__r.ZVP_External_ID__c;
                b.Franchise = inv.blng__Account__r.ZVP_Franchise__r.Name;
                b.InvoiceDate = inv.blng__InvoiceDate__c;
                b.InvoiceId = inv.Id;
                b.InvoiceNumber = inv.Name;
                b.MarketId = inv.blng__Account__r.ZVP_Franchise__r.AccountNumber;
                b.PostedDate = inv.blng__InvoicePostedDate__c;
                b.Total = inv.blng__TotalAmount__c;
                
                invFinal.add(b);
           // }
        }

        return invFinal;

    }

        //custom object
        public class Billing {
            @AuraEnabled public Id AccountId { get; set; }
            @AuraEnabled public String AccountName { get; set; }
            @AuraEnabled public String MarketId { get; set; }
            @AuraEnabled public String ClientExtId { get; set; }
            @AuraEnabled public String AccountOwner { get; set; }
            @AuraEnabled public String Franchise { get; set; }
            @AuraEnabled public Id InvoiceId { get; set; }
            @AuraEnabled public String InvoiceNumber { get; set; }
            @AuraEnabled public Date InvoiceDate { get; set; }
            @AuraEnabled public Date PostedDate { get; set; }
            @AuraEnabled public Decimal Total { get; set; }

    
            
        }

}