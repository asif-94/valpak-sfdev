/**
 * Created by austinturner on 10/4/18.
 */
/**
 * Used with DataService abstract lightning component
 * Any component tree that extends the DataService will use methods within this class
 */
public with sharing class ZVP_LightningDataServiceController {

    @AuraEnabled
    public static Boolean isLoggingEnabled() {
        return getNtaDistCustomSettings().ZVP_NTA_Distribution_Debug_Logging__c;
    }

    @AuraEnabled
    public static Valpak_NTA_Distribution__c getNtaDistCustomSettings() {
        return Valpak_NTA_Distribution__c.getInstance();
    }

 
    @AuraEnabled
    public static List<OrderItem> getOrderItems(Id orderId) {
        List<OrderItem> orderItems = [
            SELECT Id, ServiceDate, EndDate, SBQQ__TerminatedDate__c, SBQQ__RequiredBy__c, TotalPrice,
                blng__NextBillingDate__c, blng__OverrideNextBillingDate__c, blng__BillThroughDateOverride__c,
                Product2.Name, SBQQ__ChargeType__c, ZVP_Estimated_Next_Charge_Amount__c, OrderItemNumber, SBQQ__TaxAmount__c,
                ZVP_Total_Amount_With_Tax__c
            FROM OrderItem
            WHERE OrderId = :orderId
        ];
        System.debug('orderItems: ' + orderItems);
        return orderItems;
    }

    /**
     * Given an order or contract id, build bundle of all lines
     *
     * The logic for this is stored separately to allow for mocking the data in a unit test
     * and test the logic without the DB data dependency
     *
     * @param orderOrContractId
     * @param idType 'order' or 'contract' or 'account'
     *
     * @return
     */
    @AuraEnabled
    public static Map<Id, List<OrderItem>> getCombinedBundles(Id orderOrContractId, String idType, Id accountId) {
        Id contractId = orderOrContractId;
        List<OrderItem> allOrderItemsOnContract;
        List<Contract> activeContracts;
        Set<Id> contractIds;

        if(idType.toLowerCase() == 'order') {
            List<Order> orders = [SELECT ZVP_Contract__c FROM Order WHERE Id = :orderOrContractId];
            if(orders.size() == 1) {
                contractId = orders[0].ZVP_Contract__c;
            } else {
                contractId = null;
            }
        }

        if(accountId <> null) {
            //get active contracts on account
            activeContracts = getContractsForAccount(accountId);
            contractIds = CPQ_Utils.getIdSetFromList(activeContracts, 'Id');
            system.debug('contractIds set size: ' + contractIds.size());
            
            allOrderItemsOnContract = [
                SELECT Id, OrderId, Product2.Name, ServiceDate, EndDate, SBQQ__TerminatedDate__c, SBQQ__RequiredBy__c, TotalPrice,
                    blng__NextBillingDate__c, blng__OverrideNextBillingDate__c, blng__BillThroughDateOverride__c,
                    SBQQ__RevisedOrderProduct__c, SBQQ__ContractAction__c, SBQQ__OrderedQuantity__c , Order.Type, OrderItemNumber,
                    blng__InvoiceRunProcessingStatus__c, ZVP_Contract_Number__c,SBQQ__ChargeType__c, ZVP_Estimated_Next_Charge_Amount__c,
                    SBQQ__TaxAmount__c, ZVP_Total_Amount_With_Tax__c,Order.ZVP_Contract__c
                    /*
                    (
                        SELECT Id, Name, blng__ARStatus__c, blng__InvoiceLineStatus__c
                        FROM blng__OrderProductInvoiceLines__r
                        WHERE blng__InvoiceLineStatus__c = :CPQ_Constants.INVOICE_STATUS_POSTED
                    )
                    */
                FROM OrderItem
                WHERE Order.ZVP_Contract__c IN :contractIds
                AND ZVP_Discount_Promotion__c <> 'CCO'
                ORDER BY ServiceDate, SBQQ__RevisedOrderProduct__c NULLS FIRST, OrderItemNumber
            ];
        } else {
            allOrderItemsOnContract = [
                SELECT Id, OrderId, Product2.Name, ServiceDate, EndDate, SBQQ__TerminatedDate__c, SBQQ__RequiredBy__c, TotalPrice,
                    blng__NextBillingDate__c, blng__OverrideNextBillingDate__c, blng__BillThroughDateOverride__c,
                    SBQQ__RevisedOrderProduct__c, SBQQ__ContractAction__c, SBQQ__OrderedQuantity__c , Order.Type, OrderItemNumber,
                    blng__InvoiceRunProcessingStatus__c, ZVP_Contract_Number__c, SBQQ__ChargeType__c, ZVP_Estimated_Next_Charge_Amount__c,
                    SBQQ__TaxAmount__c, ZVP_Total_Amount_With_Tax__c,Order.ZVP_Contract__c
                    /*
                    (
                        SELECT Id, Name, blng__ARStatus__c, blng__InvoiceLineStatus__c
                        FROM blng__OrderProductInvoiceLines__r
                        WHERE blng__InvoiceLineStatus__c = :CPQ_Constants.INVOICE_STATUS_POSTED
                    )
                    */
                FROM OrderItem
                WHERE Order.ZVP_Contract__c = :contractId
                AND ZVP_Discount_Promotion__c <> 'CCO'
                ORDER BY ServiceDate, SBQQ__RevisedOrderProduct__c NULLS FIRST, OrderItemNumber
            ];
        }
        return getCombinedBundlesLogic(allOrderItemsOnContract);
    }
    /**
     * LOGIC FOR getCombinedBundles()
     */
    @TestVisible
    private static Map<Id, List<OrderItem>> getCombinedBundlesLogic(List<OrderItem> allOrderItemsOnContract) {
        Map<Id, List<OrderItem>> bundles = (Map<Id, List<OrderItem>>) CPQ_Utils.groupByTopLevelBundle(allOrderItemsOnContract, 'SBQQ__RequiredBy__c');

        
        // Loop through bundle and add all revised order items to original bundle
        Set<Id> keysToRemove = new Set<Id>();
        Map<Id, Id> keyMap = new Map<Id, Id>();
        for(String bundleParentId : bundles.keySet()) {
            System.debug('Current bundleParentId ' + bundleParentId);
            Id relatedParentBundleId = null;
            Boolean needToRemoveKey = false;
            for(OrderItem orderItem :  bundles.get(bundleParentId)) {
                System.debug('Current orderItem ' + orderItem);
                if(needToRemoveKey) { break; }
                if(orderItem.SBQQ__RevisedOrderProduct__c != null) {
                    System.debug('Record has revised order product: ' + orderItem.SBQQ__RevisedOrderProduct__c);
                    // go find which bundle this belongs to
                    if(bundles.containsKey(orderItem.SBQQ__RevisedOrderProduct__c)) {
                        System.debug('orderItem was amended, combining new and old bundles');
                        // if revised order product is top level bundle, then we don't need to continue looking
                        relatedParentBundleId = orderItem.SBQQ__RevisedOrderProduct__c;
                        needToRemoveKey = true;
                        System.debug('related to other top level bundle - relatedParentBundleId: ' + relatedParentBundleId);
                        break;

                    } else if(keyMap.containsKey(orderItem.SBQQ__RevisedOrderProduct__c)) {
                        // If there is already a map containing the original order product, we don't need to continue looking
                        relatedParentBundleId = keyMap.get(orderItem.SBQQ__RevisedOrderProduct__c);
                        needToRemoveKey = true;
                        System.debug('Related to bundle already processed - relatedParentBundleId: ' + relatedParentBundleId);
                        break;

                    } else {
                        System.debug('Looping all lines to look for order product');
                        // We need to look through all other bundles to find out which bundle amended line belongs to
                        Boolean foundParent = false;
                        for(String origBundleParentId : bundles.keySet()) {
                            if(foundParent) { break; }
                            // if current bundleParentId, skip
                            if(bundleParentId == origBundleParentId) { continue; }
                            // Find the original order product
                            for(OrderItem origOrderItem :  bundles.get(origBundleParentId)) {
                                System.debug('Checking if revised order product equals: ' + origOrderItem.Id);
                                if(origOrderItem.Id == orderItem.SBQQ__RevisedOrderProduct__c) {
                                    relatedParentBundleId = origBundleParentId;
                                    needToRemoveKey = true;
                                    foundParent = true;
                                    System.debug('Looped and found related parent record - relatedParentBundleId: ' + relatedParentBundleId);
                                    break;
                                }
                            }
                        }
                    }
                }
            }
            // Flag key for removal and add all order items keys with new parent key
            if(needToRemoveKey) {
                System.debug('Combining bundles and flagging the bundle for removal: ' + bundleParentId);
                System.debug('Current top level parent: ' + bundleParentId);
                System.debug('New top level parent: ' + relatedParentBundleId);
                // Add lines to original bundle lines
                // if parent is going to be removed, we need to add the bundle the the grandparent
                if(keysToRemove.contains(relatedParentBundleId)) {
                    System.debug('Parent is flagged for removal, adding bundle to parents top level bundle instead');
                    bundles.get(keyMap.get(relatedParentBundleId)).addAll(bundles.get(bundleParentId));
                } else {
                    bundles.get(relatedParentBundleId).addAll(bundles.get(bundleParentId));
                }
                for(OrderItem orderItem : bundles.get(bundleParentId)) {
                    keysToRemove.add(bundleParentId);
                    keyMap.put(orderItem.Id, relatedParentBundleId);
                }
            }
        }

        System.debug('bundles before removals:' + bundles);
        System.debug('removing keys from bundle obj:' + keysToRemove);
        // remove all bundles that were combined
        for(Id key : keysToRemove) {
            bundles.remove(key);
        }

        return bundles;
    }


    @AuraEnabled
    public static void saveOrderItems(String orderItemListJson) {
        List<OrderItem> orderItems = (List<OrderItem>) JSON.deserialize(orderItemListJson, List<OrderItem>.class);
        System.debug('orderItems: ' + orderItems);
        update orderItems;
    }

    @AuraEnabled
    public static Map<String, Object> processRefund(Id transactionId, Decimal amount) {
        try {
            System.debug('processRefund() - ' + transactionId);
            String params = JSON.serialize(new Map<String, Object>{
                'ObjectId' => transactionId,
                'Amount' => amount,
                'CustomTransactionType' => 'PartialRefund'
            });
            System.debug('params - ' + params);
            ChargentBase.TChargentOperations.TChargentResult result = ChargentBase.TChargentOperations.RefundTransaction_ClickJSON(params);
            System.debug('result - ' + result);

            if(result.Status == 'OK' && result.TransactID != null) {
                update new ChargentOrders__Transaction__c(
                    Id = result.TransactID,
                    ZVP_Original_Transaction__c = transactionId
                );
            }

            return new Map<String, Object>{
                'Message' => result.Message,
                'Status' => result.Status,
                'TransactID' => result.TransactID
            };
        } catch(Exception ex) {
            return new Map<String, Object>{
                'Message' => ex.getMessage(),
                'Status' => 'FAILURE',
                'exception' => true,
                'TransactID' => null
            };
        }
    }

    @AuraEnabled
    public static void markOrderAsPrimary(String accountId, String orderId) {
        List<ChargentOrders__ChargentOrder__c> orders = [
            SELECT Id, ZVP_Primary__c, ChargentOrders__Account__c
            FROM ChargentOrders__ChargentOrder__c
            WHERE ChargentOrders__Account__c = :accountId
        ];
        for(ChargentOrders__ChargentOrder__c order : orders) {
            order.ZVP_Primary__c = order.Id == orderId;
        }
        update orders;
        System.debug('orders: ' + orders);
    }

    @AuraEnabled
    public static List<Contract> getContractsForAccount(String accountId) {
        //get all contracts that have something to bill still + ended in last 6 months
        date sixMonthsAgo = Date.today().addMonths(-6);
        List<OrderItem> lstop = [select Order.ZVP_Contract__c   
                                from OrderItem 
                                where Order.AccountId = :accountId
                                and (blng__InvoiceRunProcessingStatus__c = 'Pending Billing'
                                    or Order.ZVP_Contract__r.EndDate > :sixMonthsAgo)];
        Set<Id> contIds = CPQ_Utils.getIdSetFromList(lstop, 'Order.ZVP_Contract__c');
        List<Contract> contracts = [
            SELECT Id, ContractNumber, AccountId, EndDate, SBQQ__AmendmentStartDate__c, StartDate,
                    ZVP_Latest_Subscription_End_Date__c, ZVP_Max_QL_End_Date__c
            FROM Contract
            WHERE Id in :contIds
           // WHERE  AccountId = :accountId
            ORDER BY StartDate
        ];
        return contracts;
    }

    @AuraEnabled
    public static Boolean isOverRideBillingDatesAllowed() {
        //return true;
        return FeatureManagement.checkPermission('Invoice_Management');
    }
    @AuraEnabled
    public static Boolean InvoiceNow(Id recordId) {
        System.debug('recordId:' + recordId);
        date todayDate = date.today();
        //get Pending Billing order items and set Order Invoice Batch
        List<OrderItem> oiList = new List<OrderItem>([  SELECT Id, OrderId
                                                        FROM OrderItem 
                                                        WHERE blng__InvoiceRunProcessingStatus__c = 'Pending Billing'
                                                        AND blng__OverrideNextBillingDate__c <= :todayDate
                                                        AND (Order.AccountId = :recordId OR Order.ZVP_Contract__c = :recordId)]);
        //system.debug('oilist size: ' + oiList.size());
        if(oiList.size()>0){
            set<Id> orderIds = CPQ_Utils.getIdSetFromList(oiList, 'OrderId');
            //system.debug('orderId size: ' + orderIds.size());
            List<Order> batchOrders = new list<Order>([SELECT Id, blng__InvoiceBatch__c, Name FROM Order WHERE Id IN: orderIds]);
            //system.debug('batchOrders size: ' + batchOrders.size());
            for(Order o : batchOrders){
                system.debug('Order: ' + o.Name);
                o.blng__InvoiceBatch__c = 'ZVP Batch';
            }
            update batchOrders;
        }

        //trigger batch invoice scheduler to run in next 2 min
        datetime schDateTime = system.now().addMinutes(2);
        Date myDate = date.newinstance(schDateTime.year(), schDateTime.month(), schDateTime.day());


        blng__InvoiceScheduler__c invsch = [select Id, Name, blng__StartDateTime__c, blng__TargetDate__c, blng__InvoiceDate__c
                                                from blng__InvoiceScheduler__c
                                                where Name like '%ADHOC%'
                                                limit 1];
            if ( invsch <> null ) {
                system.debug('desired startdatetime: ' + schDateTime);
                system.debug('now: ' + system.now());
                
                if(system.now() < invsch.blng__StartDateTime__c && invsch.blng__StartDateTime__c < schDateTime){ 
                    system.debug('already set to run in less than 2 min');
                } else{
                
                    invsch.blng__StartDateTime__c = schDateTime;        // 2 Min Later
                    invsch.blng__TargetDate__c = myDate;
                    invsch.blng__InvoiceDate__c = myDate;
                               
                    try {
                        update invsch;
                    } catch(DmlException e) {
                        System.debug('Failed to Schdule Invoice Scheduler: ' + e.getMessage());
                        return false;
                    }
                }
                
            }
            else {
                return false;
            }
            

        return true;
    }
    
      // new code 
      @AuraEnabled(cacheable=true)
    public static List<ContractConsentWrapper> getPaymentConsents(Id recordId, String sObjectName) {

        // List to hold results
        List<ContractConsentWrapper> results = new List<ContractConsentWrapper>();

        // Prepare contracts to fetch
        List<Contract> contracts;

        if (sObjectName == 'Account') {
            // All contracts under this account
            contracts = [
                SELECT Id, Name
                FROM Contract
                WHERE AccountId = :recordId
               
            ];
        } else if (sObjectName == 'Contract') {
            contracts = [SELECT Id, Name FROM Contract WHERE Id = :recordId];
        } else {
            return results; // empty
        }

        if (contracts.isEmpty()) return results;

        // Fetch consents for all contracts
        Map<Id, List<ZVP_Payment_Consent__c>> contractConsentsMap = new Map<Id, List<ZVP_Payment_Consent__c>>();

        List<ZVP_Payment_Consent__c> consents = [
            SELECT Id, Name, ZVP_Contract__c, ZVP_Payment_Recurrence__c, ZVP_Chargent_Order__c, ZVP_Account__c
            FROM ZVP_Payment_Consent__c
            WHERE ZVP_Contract__c IN :contracts
            AND ZVP_Consent_Status__c NOT IN ('Canceled', 'Completed')
        ];

        for (ZVP_Payment_Consent__c pc : consents) {
            if (!contractConsentsMap.containsKey(pc.ZVP_Contract__c)) {
                contractConsentsMap.put(pc.ZVP_Contract__c, new List<ZVP_Payment_Consent__c>());
            }
            contractConsentsMap.get(pc.ZVP_Contract__c).add(pc);
        }

        // Build wrapper for each contract
        for (Contract c : contracts) {
            results.add(new ContractConsentWrapper(
                c.Id,
                c.Name,
                contractConsentsMap.containsKey(c.Id) ? contractConsentsMap.get(c.Id) : new List<ZVP_Payment_Consent__c>()
            ));
        }
system.debug('Contract Consents:...'+results);
        return results;
    }

    // Wrapper class to return contract + consents
    public class ContractConsentWrapper {
        @AuraEnabled public Id contractId;
        @AuraEnabled public String contractName;
        @AuraEnabled public List<ZVP_Payment_Consent__c> consents;

        public ContractConsentWrapper(Id contractId, String contractName, List<ZVP_Payment_Consent__c> consents) {
            this.contractId = contractId;
            this.contractName = contractName;
            this.consents = consents;
        }
    }
    
}