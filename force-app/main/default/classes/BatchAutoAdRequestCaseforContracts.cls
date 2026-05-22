public class BatchAutoAdRequestCaseforContracts  implements Database.Batchable<sObject>,  Database.Stateful {
    Set<String> contNums = New Set<String>();
    Set<String> franNums = New Set<String>();

    public BatchAutoAdRequestCaseforContracts() {

    }
    public BatchAutoAdRequestCaseforContracts(String cont, String franNum) {
       if ( cont != null) this.contNums.add(cont);
       if ( franNum != null) this.franNums.add(franNum);
        
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Name, SBQQ__StartDate__c,ZVP_Sales_Line_Header__c, SBQQ__Product__r.ProductCode, ' +
            'SBQQ__Contract__r.Account.Owner.IsActive, SBQQ__Contract__r.Account.OwnerId, SBQQ__Contract__r.AccountId, ' +
            'SBQQ__Contract__r.ContractNumber, ZVP_Ad_Request__c, ZVP_Ad_Request__r.ZVP_Record_Type__c, ' +
            'SBQQ__OrderProduct__r.ZVP_Ad_Request__c, SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Ad_Request__c, ' +
            'SBQQ__OrderProduct__c, SBQQ__OrderProduct__r.SBQQ__QuoteLine__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Discount_Promotion__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Ad_Req_Material_Code__c, ' +
            'SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Product_Display__c ' +
            ' FROM SBQQ__Subscription__c ' +
            ' WHERE SBQQ__Product__c IN (SELECT Product2Id FROM PricebookEntry ' +
                ' WHERE  ZVP_Auto_Ad_Request_Case__c = TRUE) ' +
            ' AND SBQQ__StartDate__c > TODAY ' +
            ' AND SBQQ__TerminatedDate__c = NULL ' +
            ' AND SBQQ__RevisedSubscription__c = NULL ' +
            ' AND ZVP_Ad_Request__c = NULL ';
        if ( this.contNums.size() > 0 ) {
            query += ' AND SBQQ__Contract__r.ContractNumber in :contNums ';
        }
        if ( this.franNums.size() > 0 ) {
            query += ' AND SBQQ__Contract__r.Account.ZVP_Franchise__r.AccountNumber in :franNums ';
        }
            

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<SBQQ__Subscription__c> subscriptions) {
        createAdReqCases(subscriptions);
    }

    public static void createAdReqCases(List<SBQQ__Subscription__c> subscriptions) {
        List<Case> parentCases = new List<Case>();
        List<SBQQ__QuoteLine__c> quoteLinesUpd = new List<SBQQ__QuoteLine__c>();
        List<OrderItem> orderItemsUpd = new List<OrderItem>();
        List<ZVP_Distribution_Version__c> distVersUpd = new List<ZVP_Distribution_Version__c>();
        
        List<Case> AdReqCases = new List<Case>();

        Set<Id> QLids = CPQ_Utils.getIdSetFromList(subscriptions, 'SBQQ__OrderProduct__r.SBQQ__QuoteLine__c');
        Set<Id> OPIds = CPQ_Utils.getIdSetFromList(subscriptions, 'SBQQ__OrderProduct__c');
        Set<Id> SLHIds = CPQ_Utils.getIdSetFromList(subscriptions, 'ZVP_Sales_Line_Header__c');

        // Full QL fields so we can reuse QuoteTriggerHandler.fill_CaseFields on child cases
        Map<String, SObject> mapQL = CPQ_Utils.getMapByProp([
            SELECT Id, ZVP_Ad_Request__c, SBQQ__Quote__c,
                   SBQQ__Quote__r.SBQQ__Account__c,
                   SBQQ__Quote__r.SBQQ__Account__r.OwnerId,
                   SBQQ__Quote__r.SBQQ__Account__r.Owner.Email,
                   SBQQ__Quote__r.SBQQ__Account__r.Owner.Phone,
                   SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Full_Name__c,
                   SBQQ__Quote__r.SBQQ__Account__r.Owner.IsActive,
                   SBQQ__Quote__r.SBQQ__Account__r.ZVP_Override_Expiration_Date_Option__c,
                   SBQQ__Quote__r.ZVP_Client_Name_on_Artwork__c,
                   SBQQ__StartDate__c, SBQQ__ProductCode__c,
                   ZVP_Ad_Req_Material_Code__c, ZVP_Discount_Promotion__c,
                   ZVP_Desoto_Scenario__c, SBQQ__RequiredBy__c,
                   SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c,
                   SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Issue_Code__c,
                   SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c
            FROM SBQQ__QuoteLine__c WHERE Id IN :QLids
        ], 'Id');

        Map<String, SObject> mapOP = CPQ_Utils.getMapByProp([
            SELECT Id, ZVP_Ad_Request__c FROM OrderItem WHERE Id IN :OPIds
        ], 'Id');

        // Build MapCCODeadlQl from CL-CCODEAL sibling QLs on the same quotes (mirrors QuoteTriggerHandler logic)
        Set<Id> quoteIds = new Set<Id>();
        for (SObject qlObj : mapQL.values()) {
            Id qid = (Id) qlObj.get('SBQQ__Quote__c');
            if (qid != null) quoteIds.add(qid);
        }
        Map<Id, Id> MapCCODeadlQl = new Map<Id, Id>();
        for (SBQQ__QuoteLine__c qlCCO : [
            SELECT Id, SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c
            FROM SBQQ__QuoteLine__c
            WHERE SBQQ__Quote__c IN :quoteIds
            AND SBQQ__ProductCode__c = 'CL-CCODEAL'
        ]) {
            if (qlCCO.SBQQ__RequiredBy__c != null) {
                MapCCODeadlQl.put(qlCCO.SBQQ__RequiredBy__c, qlCCO.Id);
                if (qlCCO.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c != null) {
                    MapCCODeadlQl.put(qlCCO.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, qlCCO.Id);
                }
            }
        }

        /// Collec ALl Dvs by SLH
        Map<String,List<Sobject>> mapSLH = CPQ_Utils.getMapWithListFromSObjectListPropAny([select id,Name,ZVP_Sales_Line_Header__c,
                            ZVP_Ad_Request__c, ZVP_Short_Name__c,ZVP_Pending_Short_Name__c,
                            ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c,
                                    ( select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Job__c, ZVP_Mail_Date__c, ZVP_Approved_Prf_Deadline__c,
                                            ZVP_JobNTA__r.ZVP_Legacy_Issue__c
                                        from Job_NTA_Selections__r
                                        where  ZVP_Pending_Delete__c = false
                                        order by ZVP_Approved_Prf_Deadline__c, ZVP_Mail_Date__c  )
                          from ZVP_Distribution_Version__c
                          where ZVP_Sales_Line_Header__c IN :SLHIds
                          and ZVP_Ad_Request__c = null
                        and ZVP_Pending_Add__c = false
                        and ZVP_Pending_Delete__c = false], 'ZVP_Sales_Line_Header__c');
       
        // Prepare Parent Ad Req Cases for Each Subsciption
        for (SBQQ__Subscription__c sub : subscriptions) {
            Case pc = new Case();
            if (sub.SBQQ__Contract__r.Account.Owner.IsActive) {
                pc.OwnerId = sub.SBQQ__Contract__r.Account.OwnerId;
            }
            pc.Subject = 'Ads Parent ' + sub.SBQQ__Product__r.ProductCode;
            pc.Type = 'Artwork - Ad Request';
            pc.AccountId = sub.SBQQ__Contract__r.AccountId;
            pc.ZVP_Quote__c = sub.SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c;
            pc.ZVP_Material_Codes__c = sub.SBQQ__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Ad_Req_Material_Code__c;
            pc.RecordTypeId = Util.getRecordType('ZVP_AD_Request_Parent');
            parentCases.add(pc);

            quoteLinesUpd.add((SBQQ__QuoteLine__c) mapQL.get(sub.SBQQ__OrderProduct__r.SBQQ__QuoteLine__c));
            orderItemsUpd.add((OrderItem) mapOP.get(sub.SBQQ__OrderProduct__c));
        }

        insert parentCases; // Create Parent Ad Req Cases 

        // Assign Parent Ad Req to Sub + Prepare to Create Child Ads Req Cases
        Integer index = -1;
        for (SBQQ__Subscription__c sub : subscriptions) {
            index++;
            Id parentId = parentCases[index].Id;
            sub.ZVP_Ad_Request__c = parentId;       // Assign Parent Ad Req to Subcription

            // Now Create a Child Ad Req Case for Each Dist Version
            List<Sobject> dvs = mapSLH.get(sub.ZVP_Sales_Line_Header__c);
            if (dvs != null && dvs.size() > 0) {
                SBQQ__QuoteLine__c qlFull = (SBQQ__QuoteLine__c) mapQL.get(sub.SBQQ__OrderProduct__r.SBQQ__QuoteLine__c);
                if (qlFull != null) qlFull.ZVP_Ad_Request__c = parentId; // so fill_CaseFields sets ParentId to the new parent
                for (Sobject sobj : dvs) {

                    ZVP_Distribution_Version__c dv = (ZVP_Distribution_Version__c) sobj;

                    Case childCase = new Case();
                    childCase = QuoteTriggerHandler.fill_CaseFields(
                        childCase, qlFull, dv, MapCCODeadlQl,
                        new Map<Id, String>(), new Set<Id>()
                    );
                    childCase.Status = 'Pending Rep Action';
                    AdReqCases.add(childCase);
                    distVersUpd.add(dv);
                }   // dvs
        	}   // atleast one DV
        }   // for all Subs
        // assign Parent Ad to OP
        index = -1;
        for (OrderItem op : orderItemsUpd) {
            index++;
            if (op != null) {
                op.put('ZVP_Ad_Request__c', parentCases[index].Id);
            }
        }

        // Assign Parent Ad Req To QL
        index = -1;
        for (SBQQ__QuoteLine__c ql : quoteLinesUpd) {
            index++;
            if (ql != null) {
                ql.put('ZVP_Ad_Request__c', parentCases[index].Id);
            }
        }

        SBQQ.TriggerControl.disable();
        update subscriptions;
        update orderItemsUpd;
        update quoteLinesUpd;
        insert AdReqCases;  // Insert All Ad Req Cases for Each DVs

        // Now Assign Child Ad Req Cases for Each Dist Version and Save 
        index = -1;
        for (ZVP_Distribution_Version__c dv : distVersUpd) {
            index++;
            if (dv != null) {
                dv.put('ZVP_Ad_Request__c', AdReqCases[index].Id);
            }
        }

        update distVersUpd; // Linking DV with Ad Req Case 

        SBQQ.TriggerControl.enable();
    }

    public void finish(Database.BatchableContext bc) {
        // Add notification or logging here if needed
    }
    
    

   // Database.executeBatch(new BatchAutoAdRequestCaseforContracts('00230142', null), 1);	
  // Database.executeBatch(new BatchAutoAdRequestCaseforContracts( null, '3271'), 1);	
}