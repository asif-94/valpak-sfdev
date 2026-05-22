//CCO AR account payments are CN are split out into separate batch jobs
public with sharing class AccountBalanceCalculator {


    public static void calculateAccountBalance(List<Account> lstacct){

        set<Id> actIds = new set<Id>();
        for(Account a : lstacct){
            actIds.add(a.Id);
        }

        //need to be aggregates to avoid SOQL limits for CCO AR account
        map<Id, AggregateResult> acctInvoiceBalMap = new map<Id, AggregateResult>();
        map<Id, AggregateResult> acctCnBalMap = new map<Id, AggregateResult>();
        map<Id, AggregateResult> acctDnBalMap = new map<Id, AggregateResult>();
        map<Id, AggregateResult> acctPaymentBalMap = new map<Id, AggregateResult>();

        //get invoices
        AggregateResult[] invGroupedResults = [ SELECT blng__Account__c, 
                                                    SUM(ZVP_Current_Balance__c) ZVP_Current_Balance__c, 
                                                    SUM(ZVP_1_30_Days_Balance__c) ZVP_1_30_Days_Balance__c, 
                                                    SUM(ZVP_31_60_Days_Balance__c) ZVP_31_60_Days_Balance__c, 
                                                    SUM(ZVP_61_90_Days_Balance__c) ZVP_61_90_Days_Balance__c, 
                                                    SUM(ZVP_90_Days_Balance__c) ZVP_90_Days_Balance__c
                                                FROM blng__Invoice__c 
                                                WHERE blng__InvoiceStatus__c = 'Posted' and blng__Balance__c <> 0 and blng__Account__c IN :actIds
                                                GROUP BY blng__Account__c];
        //add to map                                        
        for (AggregateResult ar : invGroupedResults)  {
            acctInvoiceBalMap.put((Id)ar.get('blng__Account__c'), ar); 
        }

        //get CN
        AggregateResult[] cnGroupedResults = [ SELECT blng__Account__c, 
                                                    SUM(ZVP_Current_Balance__c) ZVP_Current_Balance__c, 
                                                    SUM(ZVP_1_30_Days_Balance__c) ZVP_1_30_Days_Balance__c, 
                                                    SUM(ZVP_31_60_Days_Balance__c) ZVP_31_60_Days_Balance__c, 
                                                    SUM(ZVP_61_90_Days_Balance__c) ZVP_61_90_Days_Balance__c, 
                                                    SUM(ZVP_91_Days_Balance__c) ZVP_91_Days_Balance__c
                                                FROM blng__CreditNote__c  
                                                WHERE blng__Status__c  = 'Posted' and blng__Balance__c <> 0 and blng__Account__c IN :actIds
                                                AND blng__Account__r.Name <> 'CCO Accounts Receivable' //sep batch
                                                GROUP BY blng__Account__c];
        //add to map
        for (AggregateResult ar : cnGroupedResults)  {
            acctCnBalMap.put((Id)ar.get('blng__Account__c'), ar);
        }

        //get DN
        AggregateResult[] dnGroupedResults = [ SELECT blng__Account__c, 
                                                    SUM(ZVP_Current_Balance__c) ZVP_Current_Balance__c, 
                                                    SUM(ZVP_1_30_Days_Balance__c) ZVP_1_30_Days_Balance__c, 
                                                    SUM(ZVP_31_60_Days_Balance__c) ZVP_31_60_Days_Balance__c, 
                                                    SUM(ZVP_61_90_Days_Balance__c) ZVP_61_90_Days_Balance__c, 
                                                    SUM(ZVP_91_Days_Balance__c) ZVP_91_Days_Balance__c
                                                FROM blng__DebitNote__c   
                                                WHERE blng__Status__c  = 'Posted' and blng__TotalAvailableForAllocation__c <> 0 and blng__Account__c IN :actIds
                                                GROUP BY blng__Account__c];
        //add to map
        for (AggregateResult ar : dnGroupedResults)  {
            acctDnBalMap.put((Id)ar.get('blng__Account__c'), ar);
        }


        //get payments
        AggregateResult[] payGroupedResults = [ SELECT blng__Account__c, 
                                                    SUM(ZVP_Current_Balance__c) ZVP_Current_Balance__c, 
                                                    SUM(ZVP_1_30_Days_Balance__c) ZVP_1_30_Days_Balance__c, 
                                                    SUM(ZVP_31_60_Days_Balance__c) ZVP_31_60_Days_Balance__c, 
                                                    SUM(ZVP_61_90_Days_Balance__c) ZVP_61_90_Days_Balance__c, 
                                                    SUM(ZVP_91_Days_Balance__c) ZVP_91_Days_Balance__c
                                                FROM blng__Payment__c   
                                                WHERE blng__Status__c  = 'Posted' and blng__Balance__c <> 0 and blng__Account__c IN :actIds
                                                AND blng__Account__r.Name <> 'CCO Accounts Receivable' //sep batch
                                                GROUP BY blng__Account__c];
        //add to map
        for (AggregateResult ar : payGroupedResults)  {
            acctPaymentBalMap.put((Id)ar.get('blng__Account__c'), ar);
        }

        list<Account> updateAccts = new list<Account>();
        for(Account act : lstacct){
            System.debug('***Account Balance Calculator: Account=' + act.Id);

            Decimal currBal = 0;
            Decimal sum1to30 = 0;
            Decimal sum31to60 = 0;
            Decimal sum61to90 = 0;
            Decimal sum91plus = 0;

            //add invoices
            if(acctInvoiceBalMap.containsKey(act.Id)){
                system.debug('getting invoice balances');
                AggregateResult agg = acctInvoiceBalMap.get(act.Id);
                currBal += (Decimal)agg.get('ZVP_Current_Balance__c');
                sum1to30 += (Decimal)agg.get('ZVP_1_30_Days_Balance__c');
                sum31to60 += (Decimal)agg.get('ZVP_31_60_Days_Balance__c');
                sum61to90 += (Decimal)agg.get('ZVP_61_90_Days_Balance__c');
                sum91plus += (Decimal)agg.get('ZVP_90_Days_Balance__c');
            }

            //subtract credit notes
            if(acctCnBalMap.containsKey(act.Id)){
                system.debug('getting credit note balances');
                AggregateResult agg = acctCnBalMap.get(act.Id);
                currBal -= (Decimal)agg.get('ZVP_Current_Balance__c');
                sum1to30 -= (Decimal)agg.get('ZVP_1_30_Days_Balance__c');
                sum31to60 -= (Decimal)agg.get('ZVP_31_60_Days_Balance__c');
                sum61to90 -= (Decimal)agg.get('ZVP_61_90_Days_Balance__c');
                sum91plus -= (Decimal)agg.get('ZVP_91_Days_Balance__c');
            }

            //add debit notes
            if(acctDnBalMap.containsKey(act.Id)){
                system.debug('getting debit note balances');
                AggregateResult agg = acctDnBalMap.get(act.Id);
                currBal += (Decimal)agg.get('ZVP_Current_Balance__c');
                sum1to30 += (Decimal)agg.get('ZVP_1_30_Days_Balance__c');
                sum31to60 += (Decimal)agg.get('ZVP_31_60_Days_Balance__c');
                sum61to90 += (Decimal)agg.get('ZVP_61_90_Days_Balance__c');
                sum91plus += (Decimal)agg.get('ZVP_91_Days_Balance__c');
            }

            //subtract payments
            if(acctPaymentBalMap.containsKey(act.Id)){
                system.debug('getting payment balances');
                AggregateResult agg = acctPaymentBalMap.get(act.Id);
                currBal -= (Decimal)agg.get('ZVP_Current_Balance__c');
                sum1to30 -= (Decimal)agg.get('ZVP_1_30_Days_Balance__c');
                sum31to60 -= (Decimal)agg.get('ZVP_31_60_Days_Balance__c');
                sum61to90 -= (Decimal)agg.get('ZVP_61_90_Days_Balance__c');
                sum91plus -= (Decimal)agg.get('ZVP_91_Days_Balance__c');
            }

            //check if account needs update
            if(act.ZVP_Current_Balance__c <> currBal || act.ZVP_1_30_Days_Balance__c <> sum1to30 || act.ZVP_31_60_Days_Balance__c <> sum31to60 || act.ZVP_61_90_Days_Balance__c <> sum61to90 || act.ZVP_90_Days_Balance__c <> sum91plus){
                act.ZVP_Current_Balance__c = currBal;
                act.ZVP_1_30_Days_Balance__c = sum1to30;
                act.ZVP_31_60_Days_Balance__c = sum31to60;
                act.ZVP_61_90_Days_Balance__c = sum61to90;
                act.ZVP_90_Days_Balance__c = sum91plus;
                updateAccts.add(act);
            }     

        }   //end account loop
           

        if(updateAccts.size()>0){
            update updateAccts;
        }
            
    }
}