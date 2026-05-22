public with sharing class bkgjobCreditDebitPosting implements Database.batchable<SObject>, Database.RaisesPlatformEvents {
    public String query;
    public String bkgjobKey;
    public bkgjobCreditDebitPosting() {
        query =   'SELECT id, Name, blng__Status__c  from blng__CreditNote__c' +
            ' where ZVP_Source_Inbound_Queue__c != null and blng__Status__c  = \'Draft\' Limit 10 ';   
    }


    public Database.QueryLocator start(Database.BatchableContext BC) {

        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Sobject> lstdata ) {
        Util.wait(3000);    // 3 Secs Wait to Avoid Lock Errors

        for(SObject s: lstdata){
            s.put('blng__Status__c','Posted');
        }
        
        
        try {
                update lstdata;
            } catch (Exception e) {
                // handle it properly
                System.debug('Caught exception in Posting Credit Memos: ' + e.getMessage());
                
            }

    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');
        // Change QL Tax Status to Completed when Queueed for LF Site Discounts
            List<blng__CreditNoteLine__c> CNlines = [select Id, Name,blng__TaxStatus__c,  blng__Status__c    from blng__CreditNoteLine__c 
                where blng__TaxStatus__c = 'Queued' 
                and blng__CreditNote__r.blng__Status__c = 'Draft' 
                and blng__Product__r.Name = 'LF Site Discount Adjustment' Limit 200 ];
            for ( blng__CreditNoteLine__c cnl: CNlines){
                cnl.blng__TaxStatus__c = 'Completed';
            }

            

            try {
                update CNlines;
            } catch (Exception e) {
                // handle it properly
                System.debug('Caught exception in Set Tax Status Completed: ' + e.getMessage());
                
            }


    }


}