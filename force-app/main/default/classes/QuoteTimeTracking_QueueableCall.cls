public without sharing class QuoteTimeTracking_QueueableCall implements Queueable{
    
    list<SBQQ__Quote__c> quoteList = new list<SBQQ__Quote__c>();
    public QuoteTimeTracking_QueueableCall(list<SBQQ__Quote__c> quoteList) {
        this.quoteList = quoteList;
    }

    public void execute(QueueableContext context){

        set<Id> qIds = CPQ_Utils.getIdSetFromList(quoteList, 'Id');
        
        //get quote lines - sep call as child subquery max 200 lines for apex - Make sure Ordered
        list<SBQQ__QuoteLine__c> quoteLines = new list<SBQQ__QuoteLine__c>([
            SELECT Id, SBQQ__Quote__c, CreatedDate, ZVP_Sales_Line_Header__c, CreatedById 
            FROM SBQQ__QuoteLine__c 
            WHERE SBQQ__Quote__c IN :qIds
            ORDER BY CreatedDate 
        ]);

        //map of quote to quote lines
        //map of quote to SLH
        map<Id, list<SBQQ__QuoteLine__c>> quoteIdLinesMap = new map<Id, list<SBQQ__QuoteLine__c>>();
        map<Id, set<Id>> quoteIdSlhIdMap = new map<Id, set<Id>>();
        for(SBQQ__QuoteLine__c ql : quoteLines){
            //quote to quote lines
            list<SBQQ__QuoteLine__c> qls = new list<SBQQ__QuoteLine__c>();
            if(quoteIdLinesMap.containsKey(ql.SBQQ__Quote__c)){
                qls = quoteIdLinesMap.get(ql.SBQQ__Quote__c);
            }  
            qls.add(ql);
            quoteIdLinesMap.put(ql.SBQQ__Quote__c, qls);

            //quote to slhs
            if(ql.ZVP_Sales_Line_Header__c <> null){
                set<Id> slhIds = new set<Id>();
                if(quoteIdSlhIdMap.containsKey(ql.SBQQ__Quote__c)){
                    slhIds = quoteIdSlhIdMap.get(ql.SBQQ__Quote__c);
                }  
                slhIds.add(ql.ZVP_Sales_Line_Header__c);
                quoteIdSlhIdMap.put(ql.SBQQ__Quote__c, slhIds);
            }
        }

        //get quote distribution selections via line sales line header - Make sure Ordered
        //will need to loop to check date created due to amendments
        set<Id> slhIds = CPQ_Utils.getIdSetFromList(quoteLines, 'ZVP_Sales_Line_Header__c');
        List<ZVP_Job_NTA_Selection__c> NtaSelections = new List<ZVP_Job_NTA_Selection__c>([
        SELECT ZVP_Sales_Line_Header__c, CreatedDate, CreatedById 
        FROM ZVP_Job_NTA_Selection__c
        WHERE ZVP_Sales_Line_Header__c IN :slhIds
        ORDER BY ZVP_Sales_Line_Header__c, CreatedDate
        ]);

        //map of line sales line header to quote distribution selection
        map<Id, list<ZVP_Job_NTA_Selection__c>> slhIdNtaSelectionsMap = new map<Id, list<ZVP_Job_NTA_Selection__c>>();
        for(ZVP_Job_NTA_Selection__c nta : NtaSelections){
            list<ZVP_Job_NTA_Selection__c> ntas = new list<ZVP_Job_NTA_Selection__c>();
            if(slhIdNtaSelectionsMap.containsKey(nta.ZVP_Sales_Line_Header__c)){
                ntas = slhIdNtaSelectionsMap.get(nta.ZVP_Sales_Line_Header__c);
            }  
            ntas.add(nta);
            slhIdNtaSelectionsMap.put(nta.ZVP_Sales_Line_Header__c, ntas);
        }



        //build map of quote to ALL job nta selections - not validating dates yet
        map<Id, list<ZVP_Job_NTA_Selection__c>> quoteIdNtaSelectionsMap = new map<Id, list<ZVP_Job_NTA_Selection__c>>();
        //loop quotes with slhs
        for(Id quoteId : quoteIdSlhIdMap.keySet()){
            //loop slh Ids
            for(Id slhId : quoteIdSlhIdMap.get(quoteId)){
                //if slh has distribution
                if(slhIdNtaSelectionsMap.containsKey(slhId)){
                    list<ZVP_Job_NTA_Selection__c> ntas = new list<ZVP_Job_NTA_Selection__c>();
                    if(quoteIdNtaSelectionsMap.containsKey(quoteId)){
                        ntas = quoteIdNtaSelectionsMap.get(quoteId);
                    }
                    ntas.AddAll(slhIdNtaSelectionsMap.get(slhId));
                    quoteIdNtaSelectionsMap.put(quoteId, ntas);
                }
            }
        }
                   

        //loop quotes to set date times
        //job nta selections needs to be between quote created date and quote last submit for approval date time
        for(SBQQ__Quote__c q : quoteList){
            if(quoteIdLinesMap.containsKey(q.Id)){
                //loop lines to find earliest and latest date
                for(SBQQ__QuoteLine__c ql : quoteIdLinesMap.get(q.Id)){
                    //set first add
                    if(q.ZVP_First_Quote_Line_Added_Datetime__c == null){
                        q.ZVP_First_Quote_Line_Added_By__c = ql.CreatedById;
                        q.ZVP_First_Quote_Line_Added_Datetime__c = ql.CreatedDate;
                    }
                    //set last add - ordered so keep overwriting with latest
                    q.ZVP_Last_Quote_Line_Added_By__c = ql.CreatedById;
                    q.ZVP_Last_Quote_Line_Added_Datetime__c = ql.CreatedDate;

                }

                //check if distribution records
                //in order by SLH so need to compare datetimes
                if(quoteIdNtaSelectionsMap.containsKey(q.Id)) {
                    //loop nta selections for this quote
                    for(ZVP_Job_NTA_Selection__c nta : quoteIdNtaSelectionsMap.get(q.Id)){
                        //check dates are between quote and last submitted for approval
                        if(  q.CreatedDate <= nta.CreatedDate && nta.CreatedDate <= q.ZVP_Last_Submit_for_Approval_DateTime__c){
                            //set first distribution
                            if(q.ZVP_First_Distribution_Added_Datetime__c == null){
                                q.ZVP_First_Distribution_Added_By__c = nta.CreatedById;
                                q.ZVP_First_Distribution_Added_Datetime__c = nta.CreatedDate;
                            } else if(nta.CreatedDate < q.ZVP_First_Distribution_Added_Datetime__c){
                                q.ZVP_First_Distribution_Added_By__c = nta.CreatedById;
                                q.ZVP_First_Distribution_Added_Datetime__c = nta.CreatedDate;
                            }

                            //set last distribution
                            if(q.ZVP_Last_Distribution_Added_Datetime__c == null){
                                q.ZVP_Last_Distribution_Added_By__c = nta.CreatedById;
                                q.ZVP_Last_Distribution_Added_Datetime__c = nta.CreatedDate;
                            } else if(q.ZVP_Last_Distribution_Added_Datetime__c < nta.CreatedDate){
                                q.ZVP_Last_Distribution_Added_By__c = nta.CreatedById;
                                q.ZVP_Last_Distribution_Added_Datetime__c = nta.CreatedDate;
                            }
                        }
                    }
                }

            } //else no quote lines
     
            
        }

        update quoteList;



    }



}