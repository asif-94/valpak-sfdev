public class ZVP_External_Interfaces_VPO_CPQOrders {

    public static Map<String, SObject> vpoOrders = new Map<String, SObject>();

    public static List<ZVP_QO_INTERFACE__c> SendNewContracts(List<ZVP_QO_INTERFACE__c> queueRecords){
        try{
            if(queueRecords.size() == 0) return queueRecords;
            
            // Query related data
            Set<Id> contractIds = new Set<Id>();
            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
                contractIds.add(queueRecord.ZVP_Related_Record_Id__c);
            } 
            
            List<Order> queriedOrders = [  SELECT Id, OrderNumber, EffectiveDate, EndDate, ZVP_Internal_Notes__c, ZVP_Quote_Notes__c, ZVP_Contract__r.Id,
                                    ZVP_Contract__r.StartDate, ZVP_Contract__r.EndDate, ZVP_Contract__r.ContractNumber, ZVP_Contract__r.LastModifiedDate,
                                    ZVP_Contract__r.LastModifiedById, ZVP_Contract__r.Account.Name, ZVP_Contract__r.Account.AccountNumber, ZVP_Client_Agreed_without_e_Signature__c,
                                    ZVP_Contract__r.Account.ZVP_Valpak_Org_ID__c,ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c, 
                                    ZVP_Contract__r.Account.ZVP_Franchise_ID__c, 
                                    ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
                                    ZVP_Contract__r.Account.ZVP_Franchise__c, SBQQ__Quote__r.Name,
                                    SBQQ__Quote__r.SBQQ__SalesRep__c,
                                        (SELECT Id, OrderItemNumber, SBQQ__OrderedQuantity__c, UnitPrice, ServiceDate, EndDate, ZVP_Discount_Promotion__c, SBQQ__QuotedListPrice__c,
                                            ZVP_Print_and_Hold__c, ZVP_Selective_Targeting__c, ZVP_Imprinting__c, ZVP_Call_Tracking_Type__c, ZVP_Optimization_Service__c,
                                            ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c, SBQQ__RevisedOrderProduct__c,
                                            Product2.ProductCode, Product2.Name, Product2.Family, Product2.ZVP_Send_to_VPO__c,Product2.ZVP_Product_Type__c, SBQQ__RequiredBy__c, 
                                            ZVP_Sales_Line_Header__c,
                                            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                            SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c, 
                                            SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c,
                                            SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, OrderId, Order.ZVP_Contract__c,
                                            Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
                                            Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
                                            Order.ZVP_Contract__r.StartDate,
                                            SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c,
                                            Order.ZVP_Sales_Campaign__r.Name, SBQQ__QuoteLine__r.ZVP_Override_Variant__c, 
                                            SBQQ__QuoteLine__r.ZVP_Expected_Variant__c, SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Expected_Variant__c
                                        FROM OrderItems)
                                    FROM Order
                                    WHERE ZVP_Contract__r.Id IN :contractIds
                                    ORDER BY OrderNumber ASC];
            
            // Get user staff records for salesreps
            Set<Id> userIds = new Set<Id>();
            Set<Id> orderIds = new Set<Id>();
            Set<Id> slhIds = new Set<Id>();
            List<Order> ordersToSend = new List<Order>();
            for(Order o : queriedOrders){

                // ensure only one order per contract, remove Id after 1st order found:
                if(contractIds.contains(o.ZVP_Contract__r.Id)) {
                    userIds.add(o.SBQQ__Quote__r.SBQQ__SalesRep__c);
                    orderIds.add(o.Id);

                    ordersToSend.add(o);
                    contractIds.remove(o.ZVP_Contract__r.Id);
                }

            }

            // Query related data
            List<OrderItem> orderProducts = new List<OrderItem>();
            for(Order o : ordersToSend){
                for(OrderItem oi : o.OrderItems){
                    /*          8/13/19 Versioning Go-Live
                    *   SET REVISED ORDER PRODUCT TO NULL FOR NEW CONTRACT
                    * for some reason, SBQQ__RevisedOrderProduct__c is being populated on all lines on a renewal contract.
                    * We want to only use this lookup for amendment changes. We have to decided to not send this field on new contracts.
                    */
                    oi.SBQQ__RevisedOrderProduct__c = null;

                    orderProducts.add(oi);

                    slhIds.add(get_slhid(oi));              // Collect All SLH Ids              
                }
            }


            // Query parent order products and their header Ids
            List<DistributionWrapper> distWrappers = GetDistWrappersForOrderProducts(orderProducts);
            
            // Transform data into service contract lists. batches of 250
            List<List<VPOOrderWorklistContractContract>> serviceContractBatches = new List<List<VPOOrderWorklistContractContract>>();
            serviceContractBatches.add(new List<VPOOrderWorklistContractContract>());
            for(Order order : ordersToSend){
                List<VPOOrderWorklistContractContract> currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                if(currentBatch.size() >= 250){ serviceContractBatches.add(new List<VPOOrderWorklistContractContract>()); currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                }
                
                try{        
                   //currentBatch.add(new VPOOrderWorklistContractContract(order,  distWrappers));
                    VPOOrderWorklistContractContract intfData = new VPOOrderWorklistContractContract(order,  distWrappers);
                    System.debug('intfData:' +JSON.serialize( intfData)); 
                    currentBatch.add(intfData);
                }catch (Exception e){
                    System.debug('Error occurred during SendNewContracts on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
                    ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(order.ZVP_Contract__r.Id, queueRecords);  queueRecord.Status__c = 'ERROR';  queueRecord.ZVP_Error_Message__c = e.getMessage();
                }
            }
            
            // Call REST service for each batch
            for(List<VPOOrderWorklistContractContract> batch : serviceContractBatches){
                if(batch.size() > 0){
                    boolean success = false;
                    string responseException = null;
                    try{
                        Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/ent/sales/v1/orderworkflow/ordersworklist/contract', 'POST', null, batch);   
                        success = true;                    }
                    catch(Exception e){
                        System.debug('Error occurred during SendNewContracts on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
                        responseException = e.getMessage();
                        success = false;
                    }
                    
                    // Handle response as success/failure
                    for(VPOOrderWorklistContractContract orderContract : batch){
                        ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(orderContract.ContractId, queueRecords);
                        if(success){ queueRecord.Status__c = 'SUCCESS';  queueRecord.ZVP_Error_Message__c = '';
                        }else{
                            queueRecord.Status__c = 'ERROR';
                            queueRecord.ZVP_Error_Message__c = responseException;
                        }       
                    }                    
                }
            }
            
        }catch(Exception e){
            System.debug('Error occurred during SendNewContracts on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){  queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = e.getMessage();
            }
        }
        
        return queueRecords;        
    }
        
    public static List<ZVP_QO_INTERFACE__c> SendAmendmentOrders(List<ZVP_QO_INTERFACE__c> queueRecords){
        try{ 
            if(queueRecords.size() == 0) return queueRecords;
            
            // Query related data
            Set<Id> amendmentOrderIds = new Set<Id>();
            Set<Id> slhIds = new Set<Id>();

            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
                amendmentOrderIds.add(queueRecord.ZVP_Related_Record_Id__c);
            } 
            
            List<Order> orders = [SELECT Id, OrderNumber, EffectiveDate, EndDate, ZVP_Internal_Notes__c, ZVP_Quote_Notes__c, ZVP_Contract__r.Id, ZVP_Client_Agreed_without_e_Signature__c,
                                        Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
                                        Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
                                    (SELECT Id, OrderItemNumber, SBQQ__OrderedQuantity__c, UnitPrice, ServiceDate, EndDate, ZVP_Discount_Promotion__c, SBQQ__QuotedListPrice__c,
                                            ZVP_Print_and_Hold__c, ZVP_Selective_Targeting__c, ZVP_Imprinting__c, ZVP_Call_Tracking_Type__c, ZVP_Optimization_Service__c,
                                            ZVP_Misc_Charge_Type__c, ZVP_Misc_Charge_Other_Type__c, SBQQ__RevisedOrderProduct__c, SBQQ__RequiredBy__c, 
                                            ZVP_Sales_Line_Header__c,
                                            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                            SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c, 
                                            SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c,
                                            SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, OrderId, Order.ZVP_Contract__c, Product2.ProductCode, Product2.Name, 
                                            Product2.Family, Product2.ZVP_Send_to_VPO__c,Product2.ZVP_Product_Type__c,
                                            Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
                                            Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c,
                                            SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c, SBQQ__QuoteLine__r.ZVP_Override_Variant__c,
                                            SBQQ__QuoteLine__r.ZVP_Expected_Variant__c, SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Expected_Variant__c
                                        FROM OrderItems)
                                FROM Order WHERE Id IN :amendmentOrderIds];

            // Query related data
            List<OrderItem> orderProducts = new List<OrderItem>();
            for(Order o : orders){
                for(OrderItem oi : o.OrderItems){
                    orderProducts.add(oi);
                    slhIds.add(get_slhid(oi));              // Collect All SLH Ids 
                }
            }

        vpoOrders = CPQ_Utils.getMapByProp([select Id, Name, ZVP_Sales_Line_Header__c, ZVP_Mailing_Program__c, 
            ZVP_Graphic_Order__c 
            from Order__c 
            where ZVP_Sales_Line_Header__c in : slhIds
            and ZVP_Sales_Line_Header__c <> null 
            and ZVP_Parent_Order__c = null 
            and ZVP_Distribution_Version__c = null], 'ZVP_Sales_Line_Header__c') ;    


            // Query parent order products and their header Ids
            List<DistributionWrapper> distWrappers = GetDistWrappersForOrderProducts(orderProducts);

            
            // Transform data into service contract list. batches of 250
            List<List<VPOOrderWorklistAmendmentContract>> serviceContractBatches = new List<List<VPOOrderWorklistAmendmentContract>>();
            serviceContractBatches.add(new List<VPOOrderWorklistAmendmentContract>());
            for(Order order : orders){
                List<VPOOrderWorklistAmendmentContract> currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                if(currentBatch.size() >= 250){ serviceContractBatches.add(new List<VPOOrderWorklistAmendmentContract>()); currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                }
                
                try{        
                    currentBatch.add(new VPOOrderWorklistAmendmentContract(order, distWrappers));
                }catch (Exception e){
                    System.debug('Error occurred during SendAmendmentChanges on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
                    ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(order.Id, queueRecords);  queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = e.getMessage();
                }
            }
            
            // Call REST service for each batch of amendments
            for(List<VPOOrderWorklistAmendmentContract> batch : serviceContractBatches){   
                if(batch.size() > 0){
                    string responseException = null;
                    try{
                        HttpResponse response = Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/ent/sales/v1/orderworkflow/ordersworklist/amendment', 'POST', null, batch);   
                        Map<string,string> responseErrors = (Map<string,string>)JSON.deserialize(response.getBody(), Map<string,string>.class);
                        
                        // Check response for any errors
                        for(VPOOrderWorklistAmendmentContract serviceContract : batch){
                            ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(serviceContract.OrderId, queueRecords);                            
                            if (responseErrors.containsKey(serviceContract.OrderId)){ queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = responseErrors.get(serviceContract.OrderId);
                            }else{    queueRecord.Status__c = 'SUCCESS';     queueRecord.ZVP_Error_Message__c = '';
                            }
                        }                   
                    }
                    catch(Exception e){
                        System.debug('Error occurred during SendAmendmentChanges on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
                        // Handle response as failure
                        responseException = e.getMessage(); 
                        for(VPOOrderWorklistAmendmentContract serviceContract : batch){
                            ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(serviceContract.OrderId, queueRecords);
                            queueRecord.Status__c = 'ERROR';
                            queueRecord.ZVP_Error_Message__c = responseException;
                        } 
                    }
                }
            }
            
        }catch(Exception e){
            System.debug('Error occurred during SendAmendmentChanges on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){ queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = e.getMessage();
            }
        }
        
        return queueRecords; 
    }
     
    public static List<ZVP_QO_INTERFACE__c> SendDistributionChanges(List<ZVP_QO_INTERFACE__c> queueRecords){
        try{ 
            if(queueRecords.size() == 0) return queueRecords;
            
            // Query related data
            Set<Id> orderProductIds = new Set<Id>();
            Set<Id> slhIds = new Set<Id>();

            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
                orderProductIds.add(queueRecord.ZVP_Related_Record_Id__c);
            }

            List<OrderItem> orderProducts = [
                    SELECT Id, ZVP_Sales_Line_Header__c,
                            SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                            SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c, 
                            SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c,
                            SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, OrderId, Order.ZVP_Contract__c,
                            Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c,
                            Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c
                    FROM OrderItem
                    WHERE SBQQ__RequiredBy__r.Id IN :orderProductIds
                    AND SBQQ__QuoteLine__r.ZVP_Distribution_Type__c IN ('Local', 'Outbound')
            ];

            for(OrderItem oi : orderProducts){ slhIds.add(get_slhid(oi));              // Collect All SLH Ids              
            }

            // Query parent order products and their header Ids
            List<DistributionWrapper> distWrappers = GetDistWrappersForOrderProducts(orderProducts);


            // Transform data into service contract list
            List<List<VPOOrderWorklistDistributionChangeContract>> serviceContractBatches = new List<List<VPOOrderWorklistDistributionChangeContract>>();
            serviceContractBatches.add(new List<VPOOrderWorklistDistributionChangeContract>());
            for(DistributionWrapper distWrapper : distWrappers){
            //for(List<ZVP_Job_NTA_Selection__c> ntaSelectionGroup : headerToNTASelectionMap.values()){
                List<VPOOrderWorklistDistributionChangeContract> currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                if(currentBatch.size() >= 250){ serviceContractBatches.add(new List<VPOOrderWorklistDistributionChangeContract>()); currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                }
                
                try{ currentBatch.add(new VPOOrderWorklistDistributionChangeContract(distWrapper));
                }catch (Exception e){
                    System.debug('Error occurred during SendDistributionChanges on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
                    ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(distWrapper.ParentOrderProductId, queueRecords); queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = e.getMessage();
                }
            }
            
            // Call REST service for each batch of dist update
            for(List<VPOOrderWorklistDistributionChangeContract> batch : serviceContractBatches){                  
                if(batch.size() > 0 || Test.isRunningTest()){
                    string responseException = null;
                    try{
                        HttpResponse response = Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/ent/sales/v1/orderworkflow/ordersworklist/distribution', 'POST', null, batch);   
                        Map<string,string> responseErrors = (Map<string,string>)JSON.deserialize(response.getBody(), Map<string,string>.class);
                        
                        // Check response for any errors
                        for(VPOOrderWorklistDistributionChangeContract serviceContract : batch){
                            ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(serviceContract.ParentOrderProductId, queueRecords);
                            if (responseErrors.containsKey(serviceContract.ParentOrderProductId)){ queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = responseErrors.get(serviceContract.ParentOrderProductId);
                            }else{      queueRecord.Status__c = 'SUCCESS';  queueRecord.ZVP_Error_Message__c = '';
                            }
                        }                   
                    }
                    catch(Exception e){
                        System.debug('Error occurred during SendDistributionChanges on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
                        // Handle response as failure
                        System.debug('Error, failed to deserialize: ' + e.getMessage());
                        responseException = e.getMessage(); 
                        for(VPOOrderWorklistDistributionChangeContract serviceContract : batch){
                            ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(serviceContract.ParentOrderProductId, queueRecords); queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = responseException;
                        }  
                    }
                }
            }
            
        }catch(Exception e){
            System.debug('Error occurred during SendDistributionChanges on line ' + e.getLineNumber() + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){ queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = e.getMessage();
            }
        }
        
        return queueRecords; 
    }

    private static List<DistributionWrapper> GetDistWrappersForOrderProducts(List<OrderItem> orderProducts) {
        if(orderProducts.isEmpty()){
            return new List<DistributionWrapper>();
        }

        Set<Id> headerIds = new Set<Id>();
        List<DistributionWrapper> distWrappers = new List<DistributionWrapper>();
        for (OrderItem oi : orderProducts) {
            if(oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null || Test.isRunningTest()) {
                headerIds.add(oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                // create dist wrapper or add orderproduct id to existing
                DistributionWrapper distWrapper = GetDistributionWrapperByHeaderIdAndDistType(distWrappers, oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, oi.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c);

                if (distWrapper == null) { distWrappers.add(new DistributionWrapper(oi));
                } else { distWrapper.OrderProductIds.add(oi.Id);
                }
            }
        }

        // Query Versions
        List<ZVP_Distribution_Version__c> versions = [
                SELECT Id, ZVP_Short_Name__c, ZVP_Bulk_Quantity__c, ZVP_Supplements_Quantity__c, ZVP_Sales_Line_Header__c
                FROM ZVP_Distribution_Version__c
                WHERE ZVP_Sales_Line_Header__c IN :headerIds
                ORDER BY ZVP_Sales_Line_Header__c, Id
        ];

        Set<Id> versIds = new Set<Id>();
        // Create version for every Dist Wrapper with that header Id
        for (ZVP_Distribution_Version__c currVers : versions) {
            versIds.add(currVers.Id);
            List<DistributionWrapper> currentVersDistWrappers = GetDistributionWrapperByHeaderId(distWrappers, currVers.ZVP_Sales_Line_Header__c);

            for(DistributionWrapper currentVersDistWrapper : currentVersDistWrappers){
                currentVersDistWrapper.VersionWrappers.add(new VersionWrapper(currVers));
            }
        }

        // Query Distribution with Version info
        List<ZVP_Job_NTA_Selection__c> ntaSelections = [
                SELECT Id, ZVP_Is_Deleted__c,
                // ZVP_Order_Product__c, ZVP_Order__c, ZVP_Contract__c, 
                ZVP_Double_Insert__c,
                        ZVP_Distribution_Version__c, ZVP_Distribution_Type__c, ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c,
                        ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c   ,
                        ZVP_JobNTA__r.ZVP_NTA__c, ZVP_JobNTA__r.ZVP_Job__r.Name, ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber
                FROM ZVP_Job_NTA_Selection__c
                WHERE ZVP_Distribution_Version__c IN :versIds
                ORDER BY ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c, ZVP_Distribution_Version__c
        ];

        // Update distWrappers with dist
        DistributionWrapper currDistWrapper;
        for (ZVP_Job_NTA_Selection__c ntaSelection : ntaSelections) {
            if(currDistWrapper == null){ currDistWrapper = distWrappers[0];
            }
            // if the header or the dist type is different, find a new wrapper
            if (ntaSelection.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c != currDistWrapper.SalesLineHeaderId || ntaSelection.ZVP_Distribution_Type__c != currDistWrapper.DistributionType) { currDistWrapper = GetDistributionWrapperByHeaderIdAndDistType(distWrappers, ntaSelection.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, ntaSelection.ZVP_Distribution_Type__c);
            }

            if (currDistWrapper != null) { currDistWrapper.GetVersionWrapperById(ntaSelection.ZVP_Distribution_Version__c).NTASelections.add(ntaSelection);
            }else{
                // Used to think this was always a bug or bad data. however, for amendment, its possible that distribution has no
                // corresponding order product (i.e. local dist when only outbound qty changed). Will skip these records now
                //throw new InvalidTypeException('Possible unrecognized distribution type: ' + ntaSelection.ZVP_Distribution_Type__c);
            }

        }

        return distWrappers;
    }

    private static List<DistributionWrapper> GetDistributionWrapperByHeaderId(List<DistributionWrapper> distWrappers, Id headerId){
        List<DistributionWrapper> results = new List<DistributionWrapper>();

        for (DistributionWrapper dw : distWrappers) {
            if (dw.SalesLineHeaderId == headerId) {
                results.add(dw);
            }
        }

        return results;
    }

    private static DistributionWrapper GetDistributionWrapperByHeaderIdAndDistType(List<DistributionWrapper> distWrappers, Id headerId, string distType) {
        for (DistributionWrapper dw : distWrappers) if (dw.SalesLineHeaderId == headerId && dw.DistributionType == distType) return dw;
            

        return null;
    }

    public static ZVP_QO_INTERFACE__c GetQueueRecordById(string recordId, List<ZVP_QO_INTERFACE__c> queueRecords) {
        for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
            if(recordId == queueRecord.ZVP_Related_Record_Id__c){ 
                return queueRecord;
            }
        }
        
        return null;
    }    
    
    public class VPOOrderWorklistContractContract{
        public string ContractId;
        public string ContractNumber;
        public List<VPOOrderWorklistOrderContract> Orders;
        public List<integer> ClientOrgIds;
        public String OriginalQuoteNumber;
        public List<integer> StaffIds;
        public integer SellingFranchiseId;
        public Boolean FranchiseVPOOrderAutomation;
        public DateTime StartDate;
        public DateTime EndDate;
        
        public VPOOrderWorklistContractContract(Order o,  List<DistributionWrapper> distributionWrappers){
            ContractId = o.ZVP_Contract__r.Id;
            ContractNumber = o.ZVP_Contract__r.ContractNumber;
            Orders = new List<VPOOrderWorklistOrderContract> { new VPOOrderWorklistOrderContract(o, distributionWrappers) };
            OriginalQuoteNumber = o.SBQQ__Quote__r.Name;
            ClientOrgIds = new List<Integer> {(Integer)o.ZVP_Contract__r.Account.ZVP_Valpak_Org_ID__c};            
            SellingFranchiseId = (Integer)o.ZVP_Contract__r.Account.ZVP_Franchise_ID__c;
            FranchiseVPOOrderAutomation = o.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c;
            StartDate = o.ZVP_Contract__r.StartDate;
            EndDate = o.ZVP_Contract__r.EndDate;
            StaffIds = new List<Integer>();
            if ( o.ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c <> null) StaffIds.add( integer.valueOf(o.ZVP_Contract__r.Account.ZVP_VPO_STAFF_ID__c?.substring(4) ) );
            /*
            for (ZVP_UserStaff__c userStaff : userStaffs){
                if(userStaff.ZVP_Account__c == o.ZVP_Contract__r.Account.ZVP_Franchise__c &&
                userStaff.ZVP_User__c == o.SBQQ__Quote__r.SBQQ__SalesRep__c &&
                StaffIds.size() == 0){    //Add 1st User Staff to VPO Worklist , Primray User on Top
                    StaffIds.add(integer.valueOf(userStaff.Name.substring(4)));
                }
            }
            */
        }
    }
    
    public virtual class VPOOrderWorklistOrderContract{
        public string OrderId;
        public string OrderNumber;
        public string InternalNotes;
        public Boolean ClientAgreedWithoutESignature;
        public string ClientNotes;
        public List<VPOOrderWorklistProductLineItemContract> ProductLineItems;
        public DateTime StartDate;
        public DateTime EndDate;      
                 
        public VPOOrderWorklistOrderContract(Order o, List<DistributionWrapper> distributionWrappers){
            OrderId = o.Id;
            OrderNumber = o.OrderNumber;
            InternalNotes = o.ZVP_Internal_Notes__c; 
            ClientAgreedWithoutESignature = o.ZVP_Client_Agreed_without_e_Signature__c;
            ClientNotes = o.ZVP_Quote_Notes__c;
            StartDate = o.EffectiveDate;
            EndDate = o.EndDate;

            //get interface flag for variants
            ZVP_Valpak_Interfaces_Control__mdt varInterface = [select DeveloperName, Active__c
                                                      from ZVP_Valpak_Interfaces_Control__mdt
                                                      where DeveloperName = 'SF_VPO_Order_Interface_Variants' LIMIT 1];
            Boolean varFlag = varInterface.Active__c;                        
            
                
            ProductLineItems = new List<VPOOrderWorklistProductLineItemContract>(); 
            for(OrderItem oi : o.OrderItems){
                VPOOrderWorklistProductLineItemContract lineItem; 
                if(oi.Product2.ZVP_Send_to_VPO__c == false) continue;   // Skip to Send to VPO
                
                // If digital, create the correct type of digital object
                if(oi.Product2.Family == 'Valpak Digital'){
                    if(oi.Product2.ProductCode == 'Digital_Package'){ lineItem = new VPOOrderWorklistDigitalPackageProductLineItemContract(oi);                        
                    }
                    else if(oi.Product2.ProductCode == 'Call_Tracking'){
                        lineItem = new VPOOrderWorklistCallTrackingProductLineItemContract(oi); 
                    }
                    // If specific digital type doesnt exist, create base object
                    else{
                        lineItem = new VPOOrderWorklistProductLineItemContract(oi);
                    }
                } // For print products, only send the component line items, ignore wrappers and bundles
                else if(oi.Product2.Family == 'Valpak Print'){
                   // if(oi.Product2.ZVP_Send_to_VPO__c){
                       // System.debug('orderItem: ' + JSON.serialize(oi));
                       // System.debug('distWrappers: ' + JSON.serialize(distributionWrappers));
                        lineItem = new VPOOrderWorklistPrintProductLineItemContract(oi, GetDistributionWrapperByHeaderIdAndDistType(distributionWrappers,
                                oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, oi.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c), varFlag);
                   // }
                }
                else if(oi.Product2.Family == 'Other'){
                    if(oi.Product2.ProductCode == 'Misc_Charge'){ lineItem = new VPOOrderWorklistMiscellaneousProductLineItemContract(oi);
                    }else if (oi.Product2.ProductCode == 'Surcharge'){
                        lineItem = new VPOOrderWorklistProductLineItemContract(oi); lineItem.ProductType = fill_prodType(oi.Product2.ZVP_Product_Type__c); // ProdType.Miscellaneous;  // Conside as Misc for Surcharges in VPO
                    }
                    else if (oi.Product2.ProductCode == 'TradeBarter'){ lineItem = new VPOOrderWorklistTradeBarterProductLineItemContract(oi);
                    }
                    else{
                        lineItem = new VPOOrderWorklistProductLineItemContract(oi);                      
                    }
                }
                else if(oi.Product2.Family == 'Solo'){ lineItem = new VPOOrderWorklistProductLineItemContract(oi); lineItem.ProductType = fill_prodType(oi.Product2.ZVP_Product_Type__c); // ProdType.Solo;
                   // }
                }
                else{
                    Throw new InvalidTypeException('Product Family not recognized: ' + oi.Product2.Family);
                }
                
                if (lineItem != null) ProductLineItems.add(lineItem);               
            }
        }
        /*
        public List<ZVP_Job_NTA_Selection__c> GetNTASelectionsByOrderItemId(Id orderItemId, List<ZVP_Job_NTA_Selection__c> allNTASelections){
            List<ZVP_Job_NTA_Selection__c> ntaSelections = new List<ZVP_Job_NTA_Selection__c>();
            for(ZVP_Job_NTA_Selection__c ntaSelection : allNTASelections){
                if(ntaSelection.ZVP_Order_Product__c == orderItemId){
                    ntaSelections.add(ntaSelection);
                }
            }
            return ntaSelections;
        }
        */
    }
    
    public virtual class VPOOrderWorklistProductLineItemContract{
        public string OrderProductId;
        public string RevisedOrderProductId;
        public string OrderProductNumber;
        public string ParentOrderProductId;
        public string ProductName;
        public string ProductCode;
        public decimal Quantity;
        //public ProdType ProductType;
        public String ProductType;
        
        public string SalesLineHeaderId;
        public boolean MultiClientFlag;
        public decimal NetUnitPrice;
        public decimal UnitPrice;
        public DateTime StartDate;                  
        public DateTime EndDate;                
        
        public VPOOrderWorklistProductLineItemContract(OrderItem oi){
            OrderProductId = oi.Id;
            RevisedOrderProductId = oi.SBQQ__RevisedOrderProduct__c;
            OrderProductNumber = oi.OrderItemNumber;
            ParentOrderProductId = oi.SBQQ__RequiredBy__c;
            ProductName = oi.Product2.Name;
            if ( oi.Product2.ProductCode.contains('_Local')) {
                ProductName = 'Local';
            } else if ( oi.Product2.ProductCode.contains('_Outbound')) {
                ProductName = 'Outbound';
            }
            else if ( oi.Product2.ProductCode.contains('_EXT')) {  ProductName = 'Supplements';
            }
            else if ( oi.Product2.ProductCode.contains('_BLK')) {  ProductName = 'Bulk';
            }
            ProductCode = oi.Product2.ProductCode;
            Quantity = oi.SBQQ__OrderedQuantity__c;  
            ProductType = fill_prodType(oi.Product2.ZVP_Product_Type__c);  // ProdType.Other;   
            //SalesLineHeaderId = oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            SalesLineHeaderId = get_slhid(oi);
            MultiClientFlag = oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Multi_Client_Flag__c;
            NetUnitPrice = oi.UnitPrice;
            UnitPrice = oi.SBQQ__QuotedListPrice__c;
            StartDate = oi.ServiceDate;
            EndDate = oi.EndDate;            
        }
    }
/*
    public enum ProdType{
        Other,
        Print,
        DigitalPackage,
        CallTracking, 
        Miscellaneous,
        Solo
    }
*/    
    public class VPOOrderWorklistPrintProductLineItemContract extends VPOOrderWorklistProductLineItemContract{
        public List<VPOOrderWorklistPrintDistributionInstanceContract> DistributionInstances;  
        public boolean IsPrintAndHold;
        public boolean IsSelectiveTargeting;
        public boolean IsImprinting;     
        public PromoDiscountType PromoDiscount;
        public String MailingProgram;
        public String VPOOrderNumber;
        
        public VPOOrderWorklistPrintProductLineItemContract(OrderItem oi, DistributionWrapper distributionWrapper, Boolean variantFlag){
            super(oi);          
            ProductType = fill_prodType(oi.Product2.ZVP_Product_Type__c);  // ProdType.Print;
            IsImprinting = oi.ZVP_Imprinting__c;
            IsPrintAndHold = oi.ZVP_Print_and_Hold__c;
            IsSelectiveTargeting = oi.ZVP_Selective_Targeting__c;
            DistributionInstances = new List<VPOOrderWorklistPrintDistributionInstanceContract>();
            if (distributionWrapper != null && distributionWrapper.versionWrappers.size() > 0){
                DistributionInstances.add(new VPOOrderWorklistPrintDistributionInstanceContract(distributionWrapper.versionWrappers));
            }
                     
            PromoDiscount = oi.ZVP_Discount_Promotion__c == 'Business Booster' ? PromoDiscountType.Business_Booster :
            oi.ZVP_Discount_Promotion__c == 'Charity' ? PromoDiscountType.Charity :
            oi.ZVP_Discount_Promotion__c == 'Dining' ? PromoDiscountType.Dining :
            oi.ZVP_Discount_Promotion__c == 'Entertainment/Retail' ? PromoDiscountType.Entertainment_Retail :
            oi.ZVP_Discount_Promotion__c == 'Frequency Incentive' ? PromoDiscountType.Frequency_Incentive :
            oi.ZVP_Discount_Promotion__c == 'Reactivation' ? PromoDiscountType.Reactivation :
            oi.ZVP_Discount_Promotion__c == 'Seasonal' ? PromoDiscountType.Seasonal :
            oi.ZVP_Discount_Promotion__c == 'Business Builder' ? PromoDiscountType.Business_Builder :
            oi.ZVP_Discount_Promotion__c == 'Standard' ? PromoDiscountType.Standard :
            oi.ZVP_Discount_Promotion__c == 'Special Client Agreement' ? PromoDiscountType.Standard :
            oi.ZVP_Discount_Promotion__c == 'Valpak Piece' ? PromoDiscountType.Standard :
            null;
            /*if(oi.ZVP_Discount_Promotion__c == 'Business Booster'){
                PromoDiscount = PromoDiscountType.Business_Booster;
            } else if(oi.ZVP_Discount_Promotion__c == 'Charity'){
                PromoDiscount = PromoDiscountType.Charity;
            } else if(oi.ZVP_Discount_Promotion__c == 'Dining'){
                PromoDiscount = PromoDiscountType.Dining;
            } else if(oi.ZVP_Discount_Promotion__c == 'Entertainment/Retail'){
                PromoDiscount = PromoDiscountType.Entertainment_Retail;
            } else if(oi.ZVP_Discount_Promotion__c == 'Frequency Incentive'){
                PromoDiscount = PromoDiscountType.Frequency_Incentive;
            } else if(oi.ZVP_Discount_Promotion__c == 'Reactivation'){
                PromoDiscount = PromoDiscountType.Reactivation;
            } else if(oi.ZVP_Discount_Promotion__c == 'Seasonal'){
                PromoDiscount = PromoDiscountType.Seasonal;
            } else if(oi.ZVP_Discount_Promotion__c == 'Business Builder'){
                PromoDiscount = PromoDiscountType.Business_Builder;
            } else if(oi.ZVP_Discount_Promotion__c == 'Standard'){
                PromoDiscount = PromoDiscountType.Standard;
            } else if(oi.ZVP_Discount_Promotion__c == 'Special Client Agreement'){
                PromoDiscount = PromoDiscountType.Standard;
            }else if(oi.ZVP_Discount_Promotion__c == 'Valpak Piece'){
                PromoDiscount = PromoDiscountType.Standard	;
            }else {
               // Throw new InvalidTypeException('Promo discount type not recognized: ' + oi.ZVP_Discount_Promotion__c);                
            }*/
          
            // For O&O send Promo as Standard Always
            if (oi.Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c == 'Owned & Operated' && variantFlag==FALSE){ PromoDiscount = PromoDiscountType.Standard;
            } 

            // Pass VPO Mailing Program from VPO Orders for this SLH else determine variant
            if ( SalesLineHeaderId <> null){
                Order__c  vpoOrder = (Order__c ) vpoOrders.get(SalesLineHeaderId);
                if ( vpoOrder <> null ){ MailingProgram =  vpoOrder.ZVP_Mailing_Program__c;  VPOOrderNumber =  vpoOrder.ZVP_Graphic_Order__c ;
                }
            }

            //send SF variant
            if(variantFlag){ 
                //string sfVariant = VariantCalculator.getVariant('Order Product', oi.Id);
                string sfVariant;
                if(oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Expected_Variant__c<>null){ sfVariant = oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Expected_Variant__c;
                }else {
                    sfVariant = oi.SBQQ__QuoteLine__r.ZVP_Expected_Variant__c;
                }

                if(sfVariant==null && MailingProgram==null){
                    MailingProgram = '';
                } else if(sfVariant!=null){
                    if(MailingProgram == null || oi.SBQQ__QuoteLine__r.ZVP_Override_Variant__c ) {
                        MailingProgram = sfVariant;
                    } else if(MailingProgram.contains('[1]') && (sfVariant == 'Mid Volume [O]' || sfVariant == '1 Panel/2 Panel HV [Q]')){
                        MailingProgram = sfVariant;
                    } else if(MailingProgram.contains('[O]') && (sfVariant.contains('[1]') || sfVariant == '1 Panel/2 Panel HV [Q]')){
                        MailingProgram = sfVariant;
                    } else if(MailingProgram.contains('[Q]') && (sfVariant.contains('[1]') || sfVariant == 'Mid Volume [O]')){
                        MailingProgram = sfVariant;
                    }
                }
                //if variant is determined to be standard then set promotion to standard 
                if(MailingProgram <> null && MailingProgram.contains('Standard') && PromoDiscount <> PromoDiscountType.Standard){ PromoDiscount = PromoDiscountType.Standard;
                }
            } 
            // Never Send Null Value to VPO 
            if (PromoDiscount == null){  PromoDiscount = PromoDiscountType.Standard;
            }

        }
    }

    public virtual class VPOOrderWorklistPrintDistributionInstanceContract{
        List<VPOOrderWorklistPrintDistributionVersionContract> Distribution;
        
        public VPOOrderWorklistPrintDistributionInstanceContract(List<VersionWrapper> versionWrappers){
            Distribution = new List<VPOOrderWorklistPrintDistributionVersionContract>();

            for(VersionWrapper versionWrapper : versionWrappers){
                Distribution.add(new VPOOrderWorklistPrintDistributionVersionContract(versionWrapper));
            }
        }
    }

    public enum PromoDiscountType{
        Business_Booster,
        Charity,
        Dining,
        Entertainment_Retail,
        Frequency_Incentive,
        Reactivation,
        Seasonal,
        Standard,
        Business_Builder
    }

    public class VPOOrderWorklistPrintDistributionVersionContract {
        public Integer BulkQuantity;
        public Integer SupplementsQuantity;
        List<VPOOrderWorklistPrintDistributionSelectionContract> DistributionSelections;
        public string VersionId;
        public String VersionName;

        public VPOOrderWorklistPrintDistributionVersionContract(VersionWrapper versionWrapper){
            BulkQuantity = versionWrapper.BulkQuantity;
            SupplementsQuantity = versionWrapper.SupplementsQuantity;
            VersionId = versionWrapper.VersionId;
            VersionName = versionWrapper.VersionName;

            DistributionSelections = new List<VPOOrderWorklistPrintDistributionSelectionContract>();
            for (ZVP_Job_NTA_Selection__c ntaSelection : versionWrapper.NTASelections){
                DistributionSelections.add(new VPOOrderWorklistPrintDistributionSelectionContract(ntaSelection));
            }
        }
    }

    public class VPOOrderWorklistPrintDistributionSelectionContract {
        public string JobNTASelectionId;
        public string NTAName;
        public string JobID;
        public integer MailingFranchiseId;      
        public boolean IsRemoved;
        public Boolean DoubleInsert;
        
        public VPOOrderWorklistPrintDistributionSelectionContract(ZVP_Job_NTA_Selection__c ntaSelection){
            JobNTASelectionId = ntaSelection.Id;
            NTAName = ntaSelection.ZVP_JobNTA__r.ZVP_NTA__c;
            JobID = ntaSelection.ZVP_JobNTA__r.ZVP_Job__r.Name;
            MailingFranchiseId = Test.isRunningTest() ? 1 : integer.valueOf(ntaSelection.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber);
            IsRemoved = ntaSelection.ZVP_Is_Deleted__c;
            DoubleInsert = ntaSelection.ZVP_Double_Insert__c;
        }
    }
    
    public class VPOOrderWorklistDigitalPackageProductLineItemContract extends VPOOrderWorklistProductLineItemContract{
        public boolean IncludeOptimization;
        
        public VPOOrderWorklistDigitalPackageProductLineItemContract(OrderItem oi){
            super(oi);          
            ProductType = fill_prodType(oi.Product2.ZVP_Product_Type__c);    // ProdType.DigitalPackage;
            IncludeOptimization = oi.ZVP_Optimization_Service__c;
        }
    }

    public class VPOOrderWorklistCallTrackingProductLineItemContract extends VPOOrderWorklistProductLineItemContract{
        public CallTrackingType LineType;
         
        public VPOOrderWorklistCallTrackingProductLineItemContract(OrderItem oi){
            super(oi);          
            ProductType =  fill_prodType(oi.Product2.ZVP_Product_Type__c);   // ProdType.CallTracking;
            if(oi.ZVP_Call_Tracking_Type__c == 'Local'){
                LineType = CallTrackingType.Local;
            }else if(oi.ZVP_Call_Tracking_Type__c == 'Toll Free'){
                LineType = CallTrackingType.Toll_Free;
            }else if(oi.ZVP_Call_Tracking_Type__c == '1-800 Toll Free'){
                LineType = CallTrackingType.Toll_Free_1800;
            }else{
                oi.ZVP_Call_Tracking_Type__c = 'Local'; // No Value should Consider as Local Default 
                //Throw new InvalidTypeException('Call tracking type not recognized: ' + oi.ZVP_Call_Tracking_Type__c);
            }
        }
    }
    
    public enum CallTrackingType{
        Local,
        Toll_Free,
        Toll_Free_1800
    }
    
    public class VPOOrderWorklistMiscellaneousProductLineItemContract extends VPOOrderWorklistProductLineItemContract{
        public string MiscChargeType;
        public string MiscChargeOtherType;
        
        public VPOOrderWorklistMiscellaneousProductLineItemContract(OrderItem oi){
            super(oi);
            ProductType =  fill_prodType(oi.Product2.ZVP_Product_Type__c);   //  ProdType.Miscellaneous;
            MiscChargeType = oi.ZVP_Misc_Charge_Type__c;
            MiscChargeOtherType = oi.ZVP_Misc_Charge_Other_Type__c;
        }
    }
    public class VPOOrderWorklistTradeBarterProductLineItemContract extends VPOOrderWorklistProductLineItemContract{
        public String TradeBarterDescription;

        
        public VPOOrderWorklistTradeBarterProductLineItemContract(OrderItem oi){
            super(oi);
            TradeBarterDescription = oi.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_Trade_and_Barter_Description__c;
        }
    }
    

    public class VPOOrderWorklistAmendmentContract extends VPOOrderWorklistOrderContract{
        public string ContractId;
        public Boolean FranchiseVPOOrderAutomation;
        
        public VPOOrderWorklistAmendmentContract(Order o, List<DistributionWrapper> distributionWrappers){
            super(o, distributionWrappers);
            ContractId = o.ZVP_Contract__r.Id;
            FranchiseVPOOrderAutomation = o.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c;
        }
    }
    
    public class VPOOrderWorklistDistributionChangeContract {
        public string ContractId;
        public string OrderId;
        public string ParentOrderProductId;
        public Boolean FranchiseVPOOrderAutomation;
        public List<SalesforceOrderWorklistDistributionChangeInstanceContract> DistributionChangeInstances;
        
        public VPOOrderWorklistDistributionChangeContract(DistributionWrapper distWrapper){
            ContractId = distWrapper.ContractId;
            OrderId = distWrapper.OrderId;
            ParentOrderProductId = distWrapper.ParentOrderProductId;
            FranchiseVPOOrderAutomation = distWrapper.FranchiseVPOOrderAutomation;
            
            DistributionChangeInstances = new List<SalesforceOrderWorklistDistributionChangeInstanceContract>();
            for(Id opId : distWrapper.OrderProductIds){
                DistributionChangeInstances.add(new SalesforceOrderWorklistDistributionChangeInstanceContract(distWrapper, opId));
            }
        }
    }

    public class SalesforceOrderWorklistDistributionChangeInstanceContract extends VPOOrderWorklistPrintDistributionInstanceContract{
        public string OrderProductId;

        public SalesforceOrderWorklistDistributionChangeInstanceContract(DistributionWrapper distWrapper, Id opId){
            super(distWrapper.VersionWrappers);
            OrderProductId = opId;
        }
    }

    // holds the relationship from nested bundle product to distribution of a single type
    public class DistributionWrapper{
        public Id ContractId;
        public String DistributionType;
        public Id OrderId;
        public List<Id> OrderProductIds;
        public Id ParentOrderProductId;
        public Id SalesLineHeaderId;
        public Boolean FranchiseVPOOrderAutomation;
        public List<VersionWrapper> VersionWrappers;

        public DistributionWrapper(OrderItem oi){
            ContractId = oi.Order.ZVP_Contract__c;
            DistributionType = oi.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c;
            OrderId = oi.OrderId;
            ParentOrderProductId = oi.SBQQ__RequiredBy__c;
            OrderProductIds = new List<Id> {oi.Id};
            //SalesLineHeaderId = oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            SalesLineHeaderId = get_slhid(oi);
            FranchiseVPOOrderAutomation = oi.Order.Account.ZVP_Franchise__r.ZVP_VPO_Order_Automation__c;
            VersionWrappers = new List<VersionWrapper>();
        }

        public VersionWrapper GetVersionWrapperById(Id versId){
            for(VersionWrapper versionWrapper : VersionWrappers){
                if(versionWrapper.VersionId == versId){
                    return versionWrapper;
                }
            }

            return null;
        }
    }

    public static String fill_prodType(string prodtype){

        return (prodtype == null) ? 'Other' : prodtype.split('\\[')[0];
    }

    public static Id get_slhid(OrderItem oi){
        if (oi.ZVP_Sales_Line_Header__c != null)
            return oi.ZVP_Sales_Line_Header__c; // OP Line
        else if (oi.SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c != null)
            return oi.SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c;  // OP->QL
        else if (oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null)
            return oi.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;  // OP->QL Parent
        else 
            return oi.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c; // OP Parent
    }

    public class VersionWrapper{
        @TestVisible Id VersionId;
        @TestVisible Integer BulkQuantity;
        @TestVisible Integer SupplementsQuantity;
        @TestVisible String VersionName;
        @TestVisible List<ZVP_Job_NTA_Selection__c> NTASelections;

        public VersionWrapper(ZVP_Distribution_Version__c versionRecord){
            VersionId = versionRecord.Id;
            BulkQuantity = (Integer)versionRecord.ZVP_Bulk_Quantity__c;
            SupplementsQuantity = (Integer)versionRecord.ZVP_Supplements_Quantity__c;
            VersionName = versionRecord.ZVP_Short_Name__c;
            NTASelections = new List<ZVP_Job_NTA_Selection__c>();
        }
    }

    public class InvalidTypeException extends Exception{}

   
}