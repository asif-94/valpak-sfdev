public without sharing class bkgjob_Batch_FinanceLoggingController implements Database.batchable<SObject>, Database.Stateful {
    
    public string query;
    public datetime asOfDateTime;
    public date stateAsOfDate; 
    public string stateView; 
    public string stateUseDate;
    public string statefranId;

    public map<Id, Decimal> recordBalMap = new map<Id, Decimal>();

    public bkgjob_Batch_FinanceLoggingController(Date asOfDate, ID franId, String view, String useDate) {
        
        If(asOfDate==null) {
            asOfDate = date.today();
        }

        stateView = view;
        stateAsOfDate = asOfDate;
        stateUseDate = useDate;
        statefranId = franId;

        //effective & transaction date is a datetime so need to compensate
		asOfDateTime = datetime.newInstance(asOfDate.year(), asOfDate.month(), asOfDate.day(), 23, 59, 59);       
        system.debug('asofdatetime: ' + asOfDateTime);

        query = 'SELECT Id '+
                ',ReferenceEntityId '+
                ',EffectiveDate '+
                ',DueDate ' +
                ',ReferenceEntity.Name '+ 
                ',ReferenceEntityType '+
                ',EventAction ' + 
                ',ImpactAmount ' +
                ',TotalAmountWithTax ' +
                ',AccountId ' +
                ',Account.Name '+
                ',Account.ZVP_External_ID__c ' +
                ',Account.ZVP_Franchise__r.Name '+
                ',Account.ZVP_Franchise__r.AccountNumber '+
                ',Account.Owner.Name '+
                ',FinanceTransactionNumber '+
                ',ZVP_Destination_Invoice__c ' +
                ',SourceEntityId ' +
                ',DestinationEntityId ' +
            'FROM FinanceTransaction '+
            'WHERE EffectiveDate <= :asOfDateTime ' +
            ' AND ZVP_Delete_Flag__c = False ' + 
            ' AND ( ' +
            ' (EventType =\'Posted\' and ReferenceEntityType in (\'Invoice\', \'Payment\', \'Credit memo\',  \'Debit memo\'))  ' +
            ' OR (ReferenceEntityType IN ( \'Debit memo line credit memo line application\', ' +
            ' \'Refund payment application\', ' + 
            ' \'Credit memo line invoice line application\', ' + 
            ' \'Debit memo line invoice line application\', ' + 
            ' \'Payment debit memo line application\', ' + 
            ' \'Payment invoice line application\' ))) ';


        //limit franchises if not null
        if(statefranId <> NULL){ 
            query = query + ' AND Account.ZVP_Franchise__c = :statefranId ';
        }

        //add sort
        //note autoallocate will have exact same ref id, sort order, effectivedate 
        query = query + ' ORDER BY ReferenceEntityId, TransactionDate, EffectiveDate, ResultingBalance  ';

    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<FinanceTransaction> batchTransList) {
        //build parent record maps
        decimal newBalance;
        
        set<Id> cnLineIds = new Set<Id>();
        set<Id> dnLineIds = new set<Id>();
    
        //get ids for additional SOQL
        for(FinanceTransaction ft : batchTransList){

            //credit/ Debit note lines
            if(ft.ReferenceEntityType == 'Credit memo line invoice line application'){
                cnLineIds.add(ft.SourceEntityId);
            } else if(ft.ReferenceEntityType=='Debit memo line credit memo line application'){
                dnLineIds.add(ft.SourceEntityId);
                cnLineIds.add(ft.DestinationEntityId);
            } else if(ft.ReferenceEntityType == 'Debit memo line invoice line application'){
                dnLineIds.add(ft.SourceEntityId);
            } else if(ft.ReferenceEntityType == 'Payment debit memo line application'){
                dnLineIds.add(ft.DestinationEntityId);
            } 
        }

            //get credit data via lines 
            map<Id, blng__CreditNoteLine__c> cnlMap = new map<Id, blng__CreditNoteLine__c>([
                SELECT id
                ,blng__CreditNote__c
                ,blng__CreditNote__r.Name 
                ,blng__CreditNote__r.blng__CreditNoteDate__c
                ,blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c
                ,blng__CreditNote__r.blng__TotalAmount__c
                FROM blng__CreditNoteLine__c
                WHERE id in :cnLineIds
            ]);

            //get debit data via lines 
            map<Id, blng__DebitNoteLine__c> dnlMap = new map<Id, blng__DebitNoteLine__c>([
                SELECT id
                ,blng__DebitNote__c
                ,blng__DebitNote__r.Name 
                ,blng__DebitNote__r.blng__DebitNoteDate__c
                ,blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c
                ,blng__DebitNote__r.blng__TotalAmount__c
                FROM blng__DebitNoteLine__c
                WHERE id in :dnLineIds
            ]);

        


        For(FinanceTransaction fintran : batchTransList){
            system.debug('trans: ' + fintran.FinanceTransactionNumber + ' refid: ' + fintran.ReferenceEntityId + ' type: ' + fintran.ReferenceEntityType + ' action: ' + fintran.EventAction + ' srcid: ' + fintran.SourceEntityId + ' destid: ' + fintran.DestinationEntityId + ' destinvoice: ' + fintran.ZVP_Destination_Invoice__c + ' impact: ' + fintran.ImpactAmount + ' total: ' + fintran.TotalAmountWithTax);

            switch on fintran.ReferenceEntityType {

                when 'Invoice', 'Payment', 'Debit memo' {
                    
                    //skip convert neg lines as handled by credit note section
                    if(fintran.EventAction== 'Convert negative invoice lines') continue;

                  //  list<FinanceTransaction> ftlist = new list<FinanceTransaction>();         
                    newBalance = finTran.TotalAmountWithTax;
                    if(recordBalMap.containsKey(fintran.ReferenceEntityId)){
                        newBalance = recordBalMap.get(fintran.ReferenceEntityId) + newBalance; 
                    }
                    recordBalMap.put(fintran.ReferenceEntityId, newBalance);
                    system.debug('recordBalMap key: ' + fintran.ReferenceEntityId);
                }

                when 'Credit memo'{
                    //add to credit map
                   // list<FinanceTransaction> ftlist = new list<FinanceTransaction>();         
                    newBalance = finTran.TotalAmountWithTax;
                    if(recordBalMap.containsKey(fintran.ReferenceEntityId)){
                        newBalance = recordBalMap.get(fintran.ReferenceEntityId) + newBalance;
                    }
                    recordBalMap.put(fintran.ReferenceEntityId, newBalance);
                    system.debug('recordBalMap key: ' + fintran.ReferenceEntityId);

                    //add to invoice if convert neg lines
                    if(fintran.EventAction=='Convert negative invoice lines'){
                      //  list<FinanceTransaction> ftlist2 = new list<FinanceTransaction>();         
                        newBalance = finTran.TotalAmountWithTax;
                        if(recordBalMap.containsKey(fintran.ZVP_Destination_Invoice__c)){
                            newBalance = recordBalMap.get(fintran.ZVP_Destination_Invoice__c) + newBalance;
                        }
                        recordBalMap.put(fintran.ZVP_Destination_Invoice__c, newBalance);
                        system.debug('recordBalMap key: ' + fintran.ZVP_Destination_Invoice__c);

                    }
                    
                }

                when 'Payment invoice line application'{
                    //add to payment map
                   // list<FinanceTransaction> ftlist = new list<FinanceTransaction>();         
                    newBalance = finTran.ImpactAmount;
                    if(recordBalMap.containsKey(fintran.SourceEntityId)){
                        newBalance = recordBalMap.get(fintran.SourceEntityId) + newBalance;
                    }
                    recordBalMap.put(fintran.SourceEntityId, newBalance);
                    system.debug('recordBalMap key: ' + fintran.SourceEntityId);

                    //add to invoice map
                 //   list<FinanceTransaction> ftlist2 = new list<FinanceTransaction>();         
                    newBalance = finTran.ImpactAmount;
                    if(recordBalMap.containsKey(fintran.ZVP_Destination_Invoice__c)){
                        newBalance = recordBalMap.get(fintran.ZVP_Destination_Invoice__c) + newBalance;
                    }
                    recordBalMap.put(fintran.ZVP_Destination_Invoice__c, newBalance);
                    system.debug('recordBalMap key: ' + fintran.ZVP_Destination_Invoice__c);
                    

                }
                when 'Payment debit memo line application'{
                    //add to payment map
                  //  list<FinanceTransaction> ftlist = new list<FinanceTransaction>();         
                    newBalance = finTran.ImpactAmount;
                    if(recordBalMap.containsKey(fintran.SourceEntityId)){
                        newBalance = recordBalMap.get(fintran.SourceEntityId) + newBalance;
                    }
                    recordBalMap.put(fintran.SourceEntityId, newBalance);
                    system.debug('recordBalMap key: ' + fintran.SourceEntityId);

                    //add to invoice map
                  //  list<FinanceTransaction> ftlist2 = new list<FinanceTransaction>();         
                    newBalance = finTran.ImpactAmount;
                    if(recordBalMap.containsKey(fintran.ZVP_Destination_Invoice__c)){
                        newBalance = recordBalMap.get(fintran.ZVP_Destination_Invoice__c) + newBalance;
                    }
                    recordBalMap.put(fintran.ZVP_Destination_Invoice__c, newBalance);
                    system.debug('recordBalMap key: ' + fintran.ZVP_Destination_Invoice__c);

                    //add to debit map - only if direct payment to debit 
                    if(fintran.ZVP_Destination_Invoice__c == null){
                      //  list<FinanceTransaction> ftlist3 = new list<FinanceTransaction>();  
                        Id debitNote = dnlMap.get(finTran.DestinationEntityId).blng__DebitNote__c;       
                        newBalance = finTran.ImpactAmount;
                        if(recordBalMap.containsKey(debitNote)){
                            newBalance = recordBalMap.get(debitNote) + newBalance;
                        }
                        recordBalMap.put(debitNote, newBalance);
                        system.debug('recordBalMap key: ' + debitNote);
                    }
                    
                }
                when 'Credit memo line invoice line application'{
                    //add to credit map
                  //  list<FinanceTransaction> ftlist = new list<FinanceTransaction>();    
                    Id creditNote = cnlMap.get(finTran.SourceEntityId).blng__CreditNote__c;   
                    newBalance = finTran.ImpactAmount;
                    if(recordBalMap.containsKey(creditNote)){
                        newBalance = recordBalMap.get(creditNote) + newBalance;
                    }
                    recordBalMap.put(creditNote, newBalance);
                    system.debug('recordBalMap key: ' + creditNote);

                    //add to invoice map
                  //  list<FinanceTransaction> ftlist2 = new list<FinanceTransaction>();         
                    newBalance = finTran.ImpactAmount;
                    if(recordBalMap.containsKey(fintran.ZVP_Destination_Invoice__c)){
                        newBalance = recordBalMap.get(fintran.ZVP_Destination_Invoice__c) + newBalance;
                    }
                    recordBalMap.put(fintran.ZVP_Destination_Invoice__c, newBalance);
                    system.debug('recordBalMap key: ' + fintran.ZVP_Destination_Invoice__c);

                }
                when 'Debit memo line invoice line application'{
                    //add to debit map
                   // list<FinanceTransaction> ftlist = new list<FinanceTransaction>();    
                    Id debitNote = dnlMap.get(finTran.SourceEntityId).blng__DebitNote__c;       
                    newBalance = -1*finTran.ImpactAmount;
                    if(recordBalMap.containsKey(debitNote)){
                        newBalance = recordBalMap.get(debitNote) + newBalance;
                    }
                    recordBalMap.put(debitNote, newBalance);
                    system.debug('recordBalMap key: ' + debitNote);


                    //add to invoice map
                  //  list<FinanceTransaction> ftlist2 = new list<FinanceTransaction>();         
                    newBalance = finTran.ImpactAmount;
                    if(recordBalMap.containsKey(fintran.ZVP_Destination_Invoice__c)){
                        newBalance = recordBalMap.get(fintran.ZVP_Destination_Invoice__c) + newBalance;
                    }
                    recordBalMap.put(fintran.ZVP_Destination_Invoice__c, newBalance);
                    system.debug('recordBalMap key: ' + fintran.ZVP_Destination_Invoice__c);
                    
                }
                when 'Debit memo line credit memo line application'{
                    //add to debit map
                    
                     //   list<FinanceTransaction> ftlist = new list<FinanceTransaction>();  
                        if(finTran.SourceEntityId <> null){  
                            Id debitNote = dnlMap.get(finTran.SourceEntityId).blng__DebitNote__c;      
                            newBalance = -1*finTran.ImpactAmount;
                            if(recordBalMap.containsKey(debitNote)){
                                newBalance = recordBalMap.get(debitNote) + newBalance;
                            }
                            recordBalMap.put(debitNote, newBalance);
                            system.debug('recordBalMap key: ' + debitNote);
                        }

                    //add to credit map
                  //  list<FinanceTransaction> ftlist2 = new list<FinanceTransaction>();    
                    if(fintran.DestinationEntityId <> null){
                        Id creditNote = cnlMap.get(finTran.DestinationEntityId).blng__CreditNote__c;       
                        newBalance = -1*finTran.ImpactAmount;
                        if(recordBalMap.containsKey(creditNote)){
                            newBalance = recordBalMap.get(creditNote) + newBalance;
                        }
                        recordBalMap.put(creditNote, newBalance);
                        system.debug('recordBalMap key: ' + creditNote);
                    } 
                    
                }
                when 'Refund payment application'{
                    //add to payment map
                 //   list<FinanceTransaction> ftlist = new list<FinanceTransaction>();    
                    newBalance = -1*finTran.ImpactAmount;
                    if(recordBalMap.containsKey(finTran.DestinationEntityId)){
                        newBalance = recordBalMap.get(finTran.DestinationEntityId) + newBalance;
                    }
                    recordBalMap.put(finTran.DestinationEntityId, newBalance);
                    system.debug('recordBalMap key: ' + finTran.DestinationEntityId);
                }


            } //end switch
        } //end loop

    }


    public void finish(Database.BatchableContext BC) {
        List<FinanceTransaction> nonZeroBalanceList = new List<FinanceTransaction>();
        list<FinanceTran> asOfTranList = new list<FinanceTran>();
        set<Id> invIds = new set<Id>();
        set<Id> finTranIds = new set<Id>();

        for(id val : recordBalMap.keySet()){
            //keep non zero balance records
            if(recordBalMap.get(val)<>0){
                system.debug('id: ' + val + ' balance: ' + recordBalMap.get(val));
                finTranIds.add(val);
                
            }
        }

        //get finance transactions for non zero records.  requery so don't need stateful list which can hit limits
        nonZeroBalanceList = [
            SELECT Id
                ,ReferenceEntityId 
                ,EffectiveDate 
                ,DueDate  
                ,ReferenceEntity.Name  
                ,ReferenceEntityType 
                ,EventAction   
                ,ImpactAmount  
                ,TotalAmountWithTax  
                ,AccountId  
                ,Account.Name 
                ,Account.ZVP_External_ID__c  
                ,Account.ZVP_Franchise__r.Name 
                ,Account.ZVP_Franchise__r.AccountNumber 
                ,Account.Owner.Name 
                ,FinanceTransactionNumber 
                ,ZVP_Destination_Invoice__c  
                ,SourceEntityId  
                ,DestinationEntityId  
            FROM FinanceTransaction
            WHERE ReferenceEntityId IN :finTranIds
            AND EventType = 'Posted'
            AND ZVP_Delete_Flag__c = False
        ];

        system.debug('nonZeroBalanceList.size(): ' + nonZeroBalanceList.size());
        
        if(nonZeroBalanceList.size() > 0){      
            
            //get invoice Ids
            for(FinanceTransaction ft : nonZeroBalanceList){
                if(ft.ReferenceEntityType== 'Invoice'){
                    invIds.add(ft.ReferenceEntityId);
                } else if(ft.ZVP_Destination_Invoice__c<>null){
                    invIds.add(ft.ZVP_Destination_Invoice__c);
                }
            }

            //get invoice data
            Map<Id, blng__Invoice__c> invMap = new Map<Id,blng__Invoice__c>([
                SELECT Id
                ,blng__InvoiceDate__c
                ,blng__InvoiceStatus__c
                ,blng__DueDate__c
                ,blng__InvoicePostedDate__c
                ,blng__TotalAmount__c
                FROM blng__Invoice__c
                WHERE Id IN: invIds
            ]);

            //build return data
            Integer daysOld;
            system.debug('nonZero list size: ' + nonZeroBalanceList.size());
            for(FinanceTransaction mft : nonZeroBalanceList){
                system.debug('mft id: ' + mft.Id);
                
                decimal resultingBalance = recordBalMap.get(mft.ReferenceEntityId);
                //think in terms of impact to client balance.  credit and payment balances should be negative.  switch here
                if(mft.ReferenceEntityType=='Credit memo' || mft.ReferenceEntityType=='Payment') resultingBalance = -1* resultingBalance;
                financeTran fTran = new financeTran();
                fTran.actId = mft.AccountId;
                fTran.act = mft.Account.Name;
                fTran.extId = mft.Account.ZVP_External_ID__c;
                fTran.mId = mft.Account.ZVP_Franchise__r.AccountNumber;
                fTran.own = mft.Account.Owner.Name;
                fTran.Key = mft.Id; //key in data table 
                fTran.fran = mft.Account.ZVP_Franchise__r.Name;
                fTran.name = mft.ReferenceEntity.Name;
                fTran.tot = mft.TotalAmountWithTax;

                fTran.rDate = date.newInstance(mft.EffectiveDate.year(), mft.EffectiveDate.month(), mft.EffectiveDate.day()) ;
                if(mft.ReferenceEntityType=='Invoice'){
                    fTran.dDate = invMap.get(mft.ReferenceEntityId).blng__DueDate__c ;
                } else{
                    fTran.dDate = fTran.rDate ;
                }
                
                if(stateUseDate=='Record Date'){
                    daysOld = fTran.rDate.daysBetween(stateAsOfDate);
                } else{
                    daysOld = fTran.dDate.daysBetween(stateAsOfDate);
                }
                
                if(daysOld<1){
                    fTran.bal = resultingBalance;
                    fTran.curr = resultingBalance;
                    fTran.x1 = 0;
                    fTran.x31 = 0;
                    fTran.x61 = 0;
                    fTran.x91 = 0;
                    fTran.x121 = 0;
                } else if(daysOld<31){
                    fTran.bal = resultingBalance;
                    fTran.curr = 0;
                    fTran.x1 = resultingBalance;
                    fTran.x31 = 0;
                    fTran.x61 = 0;
                    fTran.x91 = 0;
                    fTran.x121 = 0;
                } else if(daysOld<61){
                    fTran.bal = resultingBalance;
                    fTran.curr = 0;
                    fTran.x1 = 0;
                    fTran.x31 = resultingBalance;
                    fTran.x61 = 0;
                    fTran.x91 = 0;
                    fTran.x121 = 0;
                } else if(daysOld<91){
                    fTran.bal = resultingBalance;
                    fTran.curr = 0;
                    fTran.x1 = 0;
                    fTran.x31 = 0;
                    fTran.x61 = resultingBalance;
                    fTran.x91 = 0;
                    fTran.x121 = 0;
                } else if(daysOld<121){
                    fTran.bal = resultingBalance;
                    fTran.curr = 0;
                    fTran.x1 = 0;
                    fTran.x31 = 0;
                    fTran.x61 = 0;
                    fTran.x91 = resultingBalance;
                    fTran.x121 = 0;
                }else{
                    fTran.bal = resultingBalance;
                    fTran.curr = 0;
                    fTran.x1 = 0;
                    fTran.x31 = 0;
                    fTran.x61 = 0;
                    fTran.x91 = 0;
                    fTran.x121 = resultingBalance;
                }
                
                asOfTranList.add(fTran);
            }
            
            if(stateView=='Client Summary'){
                //aggregate to account
                map<Id, FinanceTran> acctIdFinTran = new map<Id, FinanceTran>();
                FinanceTran tempFinTran = new FinanceTran();
                
                for(FinanceTran ft : asOfTranList){
                    //check if map has account
                    if(acctIdFinTran.containsKey(ft.actId)){
                        //aggregate
                        tempFinTran = acctIdFinTran.get(ft.actId);
                        tempFinTran.bal = tempFinTran.bal + ft.bal;
                        tempFinTran.curr = tempFinTran.curr + ft.curr;
                        tempFinTran.x1 = tempFinTran.x1 + ft.x1;
                        tempFinTran.x31 = tempFinTran.x31 + ft.x31;
                        tempFinTran.x61 = tempFinTran.x61 + ft.x61;
                        tempFinTran.x91 = tempFinTran.x91 + ft.x91;
                        tempFinTran.x121 = tempFinTran.x121 + ft.x121;
                        tempFinTran.name = NULL;
                        tempFinTran.rDate = NULL;
                        tempFinTran.dDate = NULL;
                        tempFinTran.Key = ft.actId; //key in data table
                        acctIdFinTran.put(ft.actId, tempFinTran);
                    } else{
                        //insert
                        ft.name = NULL;
                        ft.rDate = NULL;
                        ft.dDate = NULL;
                        ft.Key = ft.actId; //key in data table
                        acctIdFinTran.put(ft.actId, ft);
                    }
                }
                
                //build new tran list to send
                list<FinanceTran> asOfSummaryList = new list<financeTran>();
                asOfSummaryList = acctIdFinTran.values();
              
                //publish platform event
                system.debug('publish asofsummary list');
                ZVP_Finance_Logging_Aging_Result__e event = (ZVP_Finance_Logging_Aging_Result__e)ZVP_Finance_Logging_Aging_Result__e.sObjectType.newSObject(null, true);
                if(json.serialize(asOfSummaryList).length()>131072){
                    asOfSummaryList = aggregateToFranchise(asOfSummaryList);
                }    
                event.ZVP_Finance_Transaction_List__c = json.serialize(asOfSummaryList);          
                event.ZVP_Batch_ID__c = bc.getJobId();
                EventBus.publish(event);
            } else {
                //publish platform event
                system.debug('publish asoftran list');
                ZVP_Finance_Logging_Aging_Result__e event = (ZVP_Finance_Logging_Aging_Result__e)ZVP_Finance_Logging_Aging_Result__e.sObjectType.newSObject(null, true);
                if(json.serialize(asOfTranList).length()>131072){
                    asOfTranList = aggregateToFranchise(asOfTranList);
                }
                event.ZVP_Finance_Transaction_List__c = json.serialize(asOfTranList);
                event.ZVP_Batch_ID__c = bc.getJobId();
                EventBus.publish(event);
            }
        }    
        
    }
    
    public list<FinanceTran> aggregateToFranchise(list<FinanceTran> asOfTranList){

        //aggregate to franchise
        map<string, FinanceTran> mapFranFinTran = new map<string, FinanceTran>();
        FinanceTran tempFinTran = new FinanceTran();
        
        for(FinanceTran ft : asOfTranList){
            //check if map has franchise
            if(mapFranFinTran.containsKey(ft.fran)){
                //aggregate
                tempFinTran = mapFranFinTran.get(ft.fran);
                tempFinTran.bal = tempFinTran.bal + ft.bal;
                tempFinTran.curr = tempFinTran.curr + ft.curr;
                tempFinTran.x1 = tempFinTran.x1 + ft.x1;
                tempFinTran.x31 = tempFinTran.x31 + ft.x31;
                tempFinTran.x61 = tempFinTran.x61 + ft.x61;
                tempFinTran.x91 = tempFinTran.x91 + ft.x91;
                tempFinTran.x121 = tempFinTran.x121 + ft.x121;
              //  tempFinTran.name = NULL;
              //  tempFinTran.rDate = NULL;
              //  tempFinTran.dDate = NULL;
              //  tempFinTran.Key = ft.key; //key in data table - just needs to be unique
                mapFranFinTran.put(ft.fran, tempFinTran);
            } else{
                //insert
                tempFinTran = new FinanceTran();
                tempFinTran.bal = ft.bal;
                tempFinTran.curr = ft.curr;
                tempFinTran.x1 = ft.x1;
                tempFinTran.x31 = ft.x31;
                tempFinTran.x61 = ft.x61;
                tempFinTran.x91 = ft.x91;
                tempFinTran.x121 = ft.x121;
                tempFinTran.fran = ft.fran;
                tempFinTran.Key = ft.key; //key in data table - just needs to be unique
                mapFranFinTran.put(ft.fran, tempFinTran);
            }
        }
        
        //build new tran list to send
        list<FinanceTran> franList = new list<FinanceTran>();
        franList = mapFranFinTran.values();
        return franList;

    }
    //custom object - combines finance transactions with invoice data
    //need as short as names as possible to minimize json string
    public class FinanceTran {
        @AuraEnabled public Id actId { get; set; } //AccountId
        @AuraEnabled public String act { get; set; } //AccountName
        @AuraEnabled public String mId { get; set; } //MarketId
        @AuraEnabled public String extId { get; set; } //ClientExtId
        @AuraEnabled public String own { get; set; } //AccountOwner
        @AuraEnabled public String fran { get; set; } //Franchise
        @AuraEnabled public Id Key { get; set; } //FinanceTransactionId
   //     @AuraEnabled public String FinanceTransactionName { get; set; } //FinanceTransactionName
//        @AuraEnabled public Id InvoiceId { get; set; } //InvoiceId
        @AuraEnabled public String name { get; set; } //RecordName
        @AuraEnabled public Date rDate { get; set; } //RecordDate
        @AuraEnabled public Date dDate { get; set; } //DueDate
   //     @AuraEnabled public Integer DaysOutstanding {get; set;} 
        @AuraEnabled public Decimal bal { get; set; } //BalanceDue
        @AuraEnabled public Decimal tot {get; set;} //totalAmount
        @AuraEnabled public Decimal curr { get; set; } //CurrentBucket
        @AuraEnabled public Decimal x1 { get; set; } //x1to30Bucket
        @AuraEnabled public Decimal x31 { get; set; } //x31to60Bucket
        @AuraEnabled public Decimal x61 { get; set; } //x61to90Bucket
        @AuraEnabled public Decimal x91 { get; set; } //x91to120Bucket
        @AuraEnabled public Decimal x121 { get; set; } //x120plusBucket

    }

}