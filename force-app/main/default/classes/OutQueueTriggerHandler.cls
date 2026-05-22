/**
 * Created by akantipu on 9/16/2020.
 */

public without sharing class  OutQueueTriggerHandler extends TriggerHandler{

    //------------------ Constructor---------------------------------------------//
        public OutQueueTriggerHandler() {
    
        }
    
    
    //------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('OutQueueTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);
    
    
        }
    
    
    //------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('OutQueueTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('OutQueueTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }
    
    
    
    //------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('OutQueueTriggerHandler afterinsert() Trigger.old: ' + Trigger.new);
            //send_OutQueue_Interface(Trigger.new);
        }
    
    //------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('OutQueueTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('OutQueueTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
            //send_OutQueue_Interface(Trigger.new);
            create_vpo_automation_NewContract(Trigger.new, Trigger.oldMap);
            create_vpo_automation_DistChanges(Trigger.new, Trigger.oldMap );
            create_vpo_automation_Amendments(Trigger.new, Trigger.oldMap );
        }
    /*
        //------------------------------------------------------------------------------------------------------------//
        public static void send_OutQueue_Interface(List<ZVP_QO_INTERFACE__c> lstOq){
    
            Set<Id> oqIds = new Set<Id>();
    
    
            for (ZVP_QO_INTERFACE__c oq : lstOq) {
                if ( ( oq.ZVP_Queue_Type__c == 'Contract' || oq.ZVP_Queue_Type__c == 'Chargent Transaction' ) &&
                        ( oq.Status__c == 'NEW' || oq.Status__c == 'REPROCESS')  ){
                    oqIds.add(oq.id);
                }
            }
            if ( oqIds.size() > 0 ){
                ID jobID = System.enqueueJob(new ZVP_External_Interfaces_Queueable(oqIds));
                System.debug('Out Queue Intf jobID'+jobID);
            }
        }
    
    */
    //---------------------------------------------------------------------------//
    
    
    
        //------------------------------------------------------------------------------------------------------------//
        public static void create_vpo_automation_NewContract(List<ZVP_QO_INTERFACE__c> lstOq, Map<Id, SObject> oldMap){
    
            // Up on Success of New Contract Create record Send to VPO Worklist
            // Create new Out Queue Record for VPO Automation
            Set<Id> ContIds = new Set<Id>();
            Map<Id, SBQQ__Subscription__c> mapSubc = new map<Id,SBQQ__Subscription__c>();
    
            if ( util.getInterfaceisActive('SF_VPO_Auto_Order_Interface') == false) return; // Intf Not Active
    
            List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
            for (ZVP_QO_INTERFACE__c oq: lstoq ){
                ZVP_QO_INTERFACE__c oldLine = (ZVP_QO_INTERFACE__c)oldMap.get(oq.id);
                if ( oq.ZVP_Queue_Type__c == 'Contract' && 
                    oq.ZVP_Action_Type__c ==  'New Contract' &&
                    oldLine.Status__c <> 'SUCCESS' && 
                    oq.Status__c == 'SUCCESS'){
                    ID ContractId = oq.ZVP_Related_Record_Id__c;
                    ContIds.add(ContractId);
                } 
            }   // Out Queue Records
    
            Set<String> UnqSlhIds = new Set<String>();
            // Now Find all SLH Ids and Insert 1 Out Queue for Each SLH w/ Franchise VPO Automation is Active
            for ( SBQQ__Subscription__c s: [select Id, Name, SBQQ__Product__r.Name, CreatedDate, 
                                                SBQQ__SubscriptionStartDate__c, SBQQ__Contract__c,
                                                ZVP_Sales_Line_Header__c, 
                                                SBQQ__Quantity__c    
                                    from SBQQ__Subscription__c 
                                    where SBQQ__Contract__c in:ContIds
                                        and SBQQ__Contract__r.Account.ZVP_External_ID__c <> null    // VPO Client
                                        and SBQQ__Contract__r.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c = true 
                                        and ( NOT SBQQ__Product__r.ProductCode  like 'CL-%' )   // Skip Clipper Bundles
                                        ]){
                UnqSlhIds.add( (s.ZVP_Sales_Line_Header__c ==  null) ? 'NONE' : s.ZVP_Sales_Line_Header__c);
                mapSubc.put(s.ZVP_Sales_Line_Header__c, s);
            }
            for ( String slhkey: UnqSlhIds ){
                        if ( slhkey == 'NONE')  Continue;           // Skip for Non-SLH for now
                        if ( mapSubc.get(slhkey) == null) Continue; // Skip When VPO Order Automation Not Active
                    queueRecords.add(new ZVP_QO_INTERFACE__c(
                        Status__c = ( util.getInterfaceisHold('SF_VPO_Auto_Order_Interface') ) ? 'HOLD' : 'NEW'  , 
                        ZVP_Queue_Type__c = 'Contract Auto',
                        ZVP_Action_Type__c = 'New Contract',
                        ZVP_Related_Record_Id__c = ( mapSubc.get(slhkey) == null) ? UserInfo.getUserId(): mapSubc.get(slhkey).SBQQ__Contract__c,
                        ZVP_Data_Param_1__c = slhkey
                    ));
            }   // all SLH
    
            if ( queueRecords.size() > 0){
                insert queueRecords;
            }
    
    
        }
    
        //------------------------------------------------------------------------------------------------------------//
        public static void create_vpo_automation_DistChanges(List<ZVP_QO_INTERFACE__c> lstOq, Map<Id, SObject> oldMap){
    
            // Up on Success of Updated Distribution Create record Send to VPO Worklist
            // Create new Out Queue Record for VPO Automation
            Set<Id> OpIds = new Set<Id>();
            Map<Id, OrderItem> mapOp = new map<Id,OrderItem >();
    
            if ( util.getInterfaceisActive('SF_VPO_Auto_Dist_Update_Intf') == false) return; // Intf Not Active
    
            // Upon Status Change to Success only
            List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
            for (ZVP_QO_INTERFACE__c oq: lstoq ){
                ZVP_QO_INTERFACE__c oldLine = (ZVP_QO_INTERFACE__c)oldMap.get(oq.id);
                if ( oq.ZVP_Queue_Type__c == 'Contract' && 
                    oq.ZVP_Action_Type__c ==  'Updated Distribution' &&
                    oldLine.Status__c <> 'SUCCESS' &&
                    oq.Status__c == 'SUCCESS'){
                    ID OpId = oq.ZVP_Related_Record_Id__c;
                    OpIds.add(OpId);
                } 
            }   // Out Queue Records
            system.debug('VPO Auto Dist Change Queue:' + OpIds);
            if ( OpIds.size() == 0) return;
    
            // Now Find all Order Items with SLH w/ Franchise VPO Automation is Active
            for ( OrderItem oi: [select Id, OrderItemNumber,  ZVP_Sales_Line_Header__c, Order.ZVP_Contract__c
                        from OrderItem where Id in :OpIds
                        and ZVP_Sales_Line_Header__c != null
                        and Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c = true ]){
                mapOp.put(oi.id, oi);
            }
            system.debug('VPO Auto Dist Change Oi Map:' + mapOp);
            for (ZVP_QO_INTERFACE__c oq: lstoq ){
                ID OpId = oq.ZVP_Related_Record_Id__c;
                OrderItem oi = mapOp.get(OpId);
                if ( oi == null) Continue; // Skip When Order Product Not Valid to Send
                queueRecords.add(new ZVP_QO_INTERFACE__c(
                        Status__c = ( util.getInterfaceisHold('SF_VPO_Auto_Dist_Update_Intf') ) ? 'HOLD' : 'NEW'  , 
                        ZVP_Queue_Type__c = 'Contract Auto',
                        ZVP_Action_Type__c = 'Updated Distribution',
                        ZVP_Related_Record_Id__c = oi.Order.ZVP_Contract__c,
                        ZVP_Data_Param_1__c = oi.ZVP_Sales_Line_Header__c
                    ));
            }   // all Out Queue
    
            if ( queueRecords.size() > 0){
                insert queueRecords;
            }
    
    
        }
    //------------------------------------------------------------------------------------------------------------//
    public static void create_vpo_automation_Amendments(List<ZVP_QO_INTERFACE__c> lstOq, Map<Id, SObject> oldMap){
    
    // Up on Success of Amendment record Send to VPO Worklist
    // Create new Out Queue Record for VPO Automation
        Set<Id> OrdIds = new Set<Id>();
        Set<Id> slhIds = new Set<Id>();
    
        if ( util.getInterfaceisActive('SF_VPO_Auto_Amendment_Intf') == false) return; // Intf Not Active
    
    // Upon Status Change to Success only
        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        for (ZVP_QO_INTERFACE__c oq: lstoq ){
            ZVP_QO_INTERFACE__c oldLine = (ZVP_QO_INTERFACE__c)oldMap.get(oq.id);
            if ( oq.ZVP_Queue_Type__c == 'Contract' && 
                oq.ZVP_Action_Type__c ==  'Amended Contract' && oldLine.Status__c <> 'SUCCESS' &&
                oq.Status__c == 'SUCCESS'){
                ID OrdId = oq.ZVP_Related_Record_Id__c;
                OrdIds.add(OrdId);
            } 
        }   // Out Queue Records
        system.debug('VPO Auto Amendments Queue:' + OrdIds);
        if ( OrdIds.size() == 0) return;
    
    // Now Find all Order Items with SLH w/ Franchise VPO Automation is Active
        List<OrderItem> lstOis = [select Id, OrderItemNumber,  ZVP_Sales_Line_Header__c, 
                    SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                    Order.ZVP_Contract__c,
                    SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c, SBQQ__QuoteLine__r.SBQQ__Source__c,
                    SBQQ__QuoteLine__c, SBQQ__QuoteLine__r.SBQQ__RequiredBy__c,
                    SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c ,
                    SBQQ__QuoteLine__r.SBQQ__Quote__c
                    from OrderItem 
                    where OrderId  in :OrdIds
                    //and ( ZVP_Sales_Line_Header__c != null Or 
                    //    SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null ) 
                    and Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c = true
                    and (Not Product2.ProductCode like 'Wrapper_%' )
                    order by OrderItemNumber ];
        // Collect All SLH Ids by QT Line level/Bundle Level to Link to OP
        Set<Id> QtIds = New Set<Id>();
        Map<Id, ID> mapQlSLH = new Map<Id, ID>();
        for ( OrderItem oi:lstOis){
            QtIds.add(oi.SBQQ__QuoteLine__r.SBQQ__Quote__c);
        }
        for ( SBQQ__QuoteLine__c ql: [ select id, Name,SBQQ__RequiredBy__c,
                        ZVP_Sales_Line_Header__c
                        from SBQQ__QuoteLine__c
                            where SBQQ__Quote__c in :QtIds 
                            and ZVP_Sales_Line_Header__c <> null]){
            mapQlSLH.put(ql.id, ql.ZVP_Sales_Line_Header__c)  ;         // QL -> SLH
            if ( ql.SBQQ__RequiredBy__c <> null )       // QL Parent -> SLH
                mapQlSLH.put(ql.SBQQ__RequiredBy__c, ql.ZVP_Sales_Line_Header__c)  ; 
        }
        // for Each Order Item Find SLH and then Send to Out Queue Once
        for ( OrderItem oi:lstOis){
        system.debug('Order Item:' + oi.id);
        Id currentSlhid = ( oi.ZVP_Sales_Line_Header__c != null ? oi.ZVP_Sales_Line_Header__c :  
                                                oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c );
        if ( currentSlhid == null ){    // Find SLH Based on QL Lines  w/ Bundles
            if ( oi.SBQQ__QuoteLine__c  <> null && mapQlSLH.get(oi.SBQQ__QuoteLine__c) <> null )
                currentSlhid = mapQlSLH.get(oi.SBQQ__QuoteLine__c);            
            if ( oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__c  <> null  && mapQlSLH.get(oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__c) <> null )
                currentSlhid = mapQlSLH.get(oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__c);
            if ( oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c  <> null  && mapQlSLH.get(oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c) <> null )
                currentSlhid = mapQlSLH.get(oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c);
        }
        system.debug('SLH Found:' + currentSlhid);
        if ( currentSlhid == null)  continue;       // No SLH Found
        if ( slhIds.contains(currentSlhid)) continue;    // Already Queue SLH
        String Action_Type = 'Amended Contract';

        // For Amendment Added a New Bundle w/o Replace then Change Action Type
        if (oi.SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c == 'New' &&
            oi.ZVP_Sales_Line_Header__c <> null &&              // SLH Product Bundle
            oi.SBQQ__QuoteLine__r.SBQQ__Source__c == null ){
                Action_Type = 'Amended New Bundle';
            }


        queueRecords.add(new ZVP_QO_INTERFACE__c(
                Status__c = ( util.getInterfaceisHold('SF_VPO_Auto_Amendment_Intf') ) ? 'HOLD' : 'NEW'  , 
                ZVP_Queue_Type__c = 'Contract Auto',
                ZVP_Action_Type__c = Action_Type,
                ZVP_Related_Record_Id__c = oi.Order.ZVP_Contract__c,
                ZVP_Data_Param_1__c = currentSlhid
            ));
        slhIds.add(currentSlhid);
                        
        }   // all OP Lines
    
    if ( queueRecords.size() > 0){
        insert queueRecords;
    }
    
    
    }    
    //---------------------------------------------------------------------------//
    
    }   // Oppt Trigger Handler