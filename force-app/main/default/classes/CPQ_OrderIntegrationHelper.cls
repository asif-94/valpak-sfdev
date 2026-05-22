/**
 * Created by austinturner on 5/15/18.
 */

public without sharing class CPQ_OrderIntegrationHelper {

    public static final String STATUS_NEW = 'NEW';
    public static final String STATUS_HOLD = 'HOLD';
    public static final String STATUS_NOCLIENT = 'NO CLIENT';

    public static final String QUEUE_TYPE_CONTRACT = 'Contract';

    public static final String ACTION_TYPE_NEW_CONTRACT = 'New Contract';
    public static final String ACTION_TYPE_AMEND_CONTRACT = 'Amended Contract';
    public static final String ACTION_TYPE_UPDATE_DIST = 'Updated Distribution';

    /**
     * Add new contract to order queue
     *
     * @param contracts
     */
    public static void addContractsToIntegrationQueue(List<Contract> contracts) {
        System.debug('addContractsToIntegrationQueue() - ' + contracts);

        if ( util.getInterfaceisActive('SF_VPO_Worklist_Order_Interface') == false) return; // Intf Not Active

        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        Set<Id> existingQueueRecIds = getDuplicateQueueRecIds(contracts);
        List<Case> lstCases = new List<Case>();

        Set<Id> acctsIds = CPQ_Utils.getIdSetFromList(contracts,'AccountId' );
        map<ID,Account> mapAccts = New map<ID,Account> ([select Id, Name, ZVP_External_ID__c, type,OwnerId, 
                        ZVP_Franchise__r.ZVP_Hold_Contract_without_Client__c  
                            from Account where Id in :acctsIds]);

        Set<Id> contIds = CPQ_Utils.getIdSetFromList(contracts,'Id' );
        map<ID,Contract> mapContracts = New map<ID,Contract> ([select Id, ContractNumber, 
            ( Select id from SBQQ__Subscriptions__r where SBQQ__Product__r.ZVP_Send_to_VPO__c = true ),
            ( select Id from Assets__r where Product2.ZVP_Send_to_VPO__c = true ) 
                from Contract where  Id in :contIds]);
                    

                            
        for(Contract contract : Contracts) {
            // Skip Contract Id Both Subscritions or Assets have 0 Lines to send to VPO
            // So For Solo Contract it will be Skipped full Contract to Out Queue
            Contract c = mapContracts.get(contract.Id);
            if ( c.SBQQ__Subscriptions__r.size() == 0 && c.Assets__r.size() == 0)   continue;

            if(!existingQueueRecIds.contains(contract.Id)) {
                
        // New Case For this Account for No-Client On-Behalf is Account's Owner and 
        // Set Out Queue as NO CLIENT when Franchise has Hold Contract w/o Client
        // So this Contract/Order Info will Not Flow Untill Client Created

                String Status;
                account a = mapAccts.get(contract.AccountId);
                if ( a.ZVP_Franchise__r.ZVP_Hold_Contract_without_Client__c == true &&
                    a.ZVP_External_ID__c == null){
                        Status = STATUS_NOCLIENT;

                       // lstCases.add( getNewVPOClientCase(a) );

                    }
                    else {
                        Status = ( util.getInterfaceisHold('SF_VPO_Worklist_Order_Interface') ) ? STATUS_HOLD : STATUS_NEW ;
                    }

                queueRecords.add(new ZVP_QO_INTERFACE__c(
                    Status__c =   Status, 
                    ZVP_Action_Type__c = ACTION_TYPE_NEW_CONTRACT,
                    ZVP_Queue_Type__c = QUEUE_TYPE_CONTRACT,
                    ZVP_Related_Record_Id__c = contract.Id
                ));
            } else {
                System.debug('Record already in queue, skipping - ' + contract);
            }



        }

        System.debug('Adding newly activated contracts to queue: ' + queueRecords);
        insert queueRecords;
        if ( lstCases.size() > 0)    insert lstCases;    // Add Support Cases

    }

    /**
     * Add amendment order to integration queue
     * only orders that are activated and of type amendment should be passed to this method
     *
     * @param orders
     */
    public static void addAmendmentOrderToIntegrationQueue(List<Order> orders) {
        System.debug('addAmendmentOrderToIntegrationQueue() - ' + orders);

        if ( util.getInterfaceisActive('SF_VPO_Worklist_Order_Interface') == false) return; // Intf Not Active

        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        Set<Id> existingQueueRecIds = getDuplicateQueueRecIds(orders);

        List<Case> lstCases = new List<Case>();

        Set<Id> acctsIds = CPQ_Utils.getIdSetFromList(orders,'AccountId' );
        map<ID,Account> mapAccts = New map<ID,Account> ([select Id, Name, ZVP_External_ID__c, type,OwnerId, 
                        ZVP_Franchise__r.ZVP_Hold_Contract_without_Client__c  
                            from Account where Id in :acctsIds]);

        Set<Id> ordIds = CPQ_Utils.getIdSetFromList(orders,'Id' );
        map<ID,Order> mapOrders = New map<ID,Order> ([select Id, OrderNumber, 
                            (select Id from OrderItems where Product2.ZVP_Send_to_VPO__c = true ) 
                            from Order where Id in :ordIds]);

        for(Order order : orders) {

            // Skip Order Id that have 0 Lines to send to VPO
            // So For Solo Order it will be Skipped full Order on Amendment to Out Queue
            Order o = mapOrders.get(order.Id);
            if ( o.OrderItems.size() == 0 )   continue;

            if(!existingQueueRecIds.contains(order.Id)) {

                String Status;
                account a = mapAccts.get(order.AccountId);
                if ( a.ZVP_Franchise__r.ZVP_Hold_Contract_without_Client__c == true &&
                    a.ZVP_External_ID__c == null){
                        Status = STATUS_NOCLIENT;

                       // lstCases.add( getNewVPOClientCase(a) );

                    }
                    else {
                        Status = ( util.getInterfaceisHold('SF_VPO_Worklist_Order_Interface') ) ? STATUS_HOLD : STATUS_NEW ;
                    }

                queueRecords.add(new ZVP_QO_INTERFACE__c(
                    Status__c =   Status ,   
                    ZVP_Action_Type__c = ACTION_TYPE_AMEND_CONTRACT,
                    ZVP_Queue_Type__c = QUEUE_TYPE_CONTRACT,
                    ZVP_Related_Record_Id__c = order.Id
                ));
            } else {
                System.debug('Record already in queue, skipping - ' + order);
            }


        }

        System.debug('Adding newly activated amendment orders to queue: ' + queueRecords);
        insert queueRecords;
        if ( lstCases.size() > 0)    insert lstCases;    // Add Support Cases

    }

    /**
     * Add distribution updates to the queue
     *
     * @param orderItems
     */
    public static void addDistUpdateToQueue(List<OrderItem> orderItems) {
        System.debug('addDistUpdateToQueue() - ' + orderItems);

        if ( util.getInterfaceisActive('SF_VPO_Worklist_Order_Interface') == false) return; // Intf Not Active

        List<ZVP_QO_INTERFACE__c> queueRecords = new List<ZVP_QO_INTERFACE__c>();
        List<Case> lstCases = new List<Case>();
        Set<Id> existingQueueRecIds = getDuplicateQueueRecIds(orderItems);

        Set<Id> acctsIds = CPQ_Utils.getIdSetFromList(orderItems,'Order.AccountId' );
        map<ID,Account> mapAccts = New map<ID,Account> ([select Id, Name, ZVP_External_ID__c, type, OwnerId , 
                        ZVP_Franchise__r.ZVP_Hold_Contract_without_Client__c  
                            from Account where Id in :acctsIds]);

        for(OrderItem orderItem : orderItems) {
            if ( orderItem.Product2.Family == 'Valpak Print'){
            if(!existingQueueRecIds.contains(orderItem.id)) {
                String Status;
                account a = mapAccts.get(orderItem.Order.AccountId);
                if ( a.ZVP_Franchise__r.ZVP_Hold_Contract_without_Client__c == true &&
                    a.ZVP_External_ID__c == null){
                        Status = STATUS_NOCLIENT;
                        //lstCases.add( getNewVPOClientCase(a) );
                    }
                    else {
                        Status = ( util.getInterfaceisHold('SF_VPO_Worklist_Order_Interface') ) ? STATUS_HOLD : STATUS_NEW  ;
                    }

                queueRecords.add(new ZVP_QO_INTERFACE__c(
                    Status__c =  Status , 
                    ZVP_Action_Type__c = ACTION_TYPE_UPDATE_DIST,
                    ZVP_Queue_Type__c = QUEUE_TYPE_CONTRACT,
                    ZVP_Related_Record_Id__c = orderItem.id 
                ));

            } else {
                System.debug('Record already in queue, skipping - ' + orderItem);
            }
        }   // Valpak Print 
        }   
        
        // Find the Order Product Summary for Parent Line for a Print Product and Send to ESP Order
            Set<Id> opIds = CPQ_Utils.getIdSetFromList(orderItems,'Id' );
            for ( ZVP_Order_Product_Summary__c ops: [SELECT Id, Name, ZVP_Start_Date__c, ZVP_Contract__c, 
                ZVP_Contract__r.ContractNumber 
                FROM ZVP_Order_Product_Summary__c 
                where ZVP_Latest_Order_Product__r.SBQQ__RequiredBy__c  in :opIds
                and ZVP_Latest_Order_Product__r.Product2.Family = 'Clipper Print'
                and ( not ZVP_Product_Code__c like '%Postage' )]){
                    queueRecords.add(new ZVP_QO_INTERFACE__c(
                        Status__c =  'New' , 
                        ZVP_Action_Type__c = 'Approved',
                        ZVP_Queue_Type__c = 'ESPOrder',
                        ZVP_Related_Record_Id__c = ops.ZVP_Contract__c,
                        ZVP_Data_Param_1__c = ops.id 
                    ));
            }   // Clipper OPS 

    
        System.debug('Adding dist updates to queue: ' + queueRecords);
        insert queueRecords;
        if ( lstCases.size() > 0)    insert lstCases;    // Add Support Cases

    }
/*
    private static Case getNewVPOClientCase(Account a) {
        return new Case ( AccountId = a.id ,
            Subject = 'Create VPO Client for ' + a.Name,
            Priority = 'High',
            RecordTypeId = util.getRecordType('ZVP_Franchise_Operations') ,
            Type = 'VPO Client',
            Status = 'New',
            ZVP_On_Behalf_Of__c = a.OwnerId ,
            ZVP_Requestor_User__c = a.OwnerId);
    }
    */
    /**
     * Get a set with all the id's that are unprocessed in the queue to ensure that we are not
     * adding duplicate records to the queue.  This set can be compared agains the record id to determine
     * if there is a duplicate
     *
     * @param sobjects
     *
     * @return
     */
    @TestVisible
    private static Set<Id> getDuplicateQueueRecIds(List<SObject> sobjects) {
        return getDuplicateQueueRecIds(CPQ_Utils.getIdSetFromList(sobjects, 'Id'));
    }

    @TestVisible
    private static Set<Id> getDuplicateQueueRecIds(Set<Id> recordIds) {

        // TODO: what about a record that is in retry? I would think we do not want to add a new record.
        // TODO: What about something like an update where another record (e.x. new contract) are in the queue or failed?
        /*
        List<ZVP_QO_INTERFACE__c> existingQueueRecs = [
            SELECT Id, ZVP_Related_Record_Id__c
            FROM ZVP_QO_INTERFACE__c
            WHERE ZVP_Related_Record_Id__c IN :recordIds
            and Status__c = :STATUS_NEW  
        ];

        return CPQ_Utils.getIdSetFromList(existingQueueRecs, 'ZVP_Related_Record_Id__c');
        */
        Set<Id> ids = new Set<Id> ();
        return ids;    // Commented to Return Null Values so No Salesforce Error.
    }

}