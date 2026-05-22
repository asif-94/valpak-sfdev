public with sharing class SovosTaxEngineQuote {
    @InvocableMethod
    public static void callQuoteTax(list<SBQQ__Quote__c> lstQuotes){
        system.debug('callQuoteTax for following quotes');
        for(SBQQ__Quote__c q : lstQuotes){
            system.debug(q.Id);
        }
        set<Id> bundleIds = new set<Id>();
        SovosTaxEngineClass.calculateQuoteTax(lstQuotes, bundleIds, null);
    }
     
}