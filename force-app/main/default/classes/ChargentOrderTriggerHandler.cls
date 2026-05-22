/* -----------------------------------------------------------------------------------------
 * Author: Tim Barsotti
 * Created: May 3 2018
 * Purpose: 
 * Validation to ensure there is only one primary order per account
 * Logic to set first Chargent Order on account to standard payment collection type
 * Logic to set Bank Account Last 4 if ACH
 * 
 * Change Log:
 * 05/31/2019	Elle Baird	Added logic for no primary order - if first for account then check else error
 * 07/15/2019   Elle Baird  Added logic for first Chargent Order on account default to standard payment collection type.  Can only have 1 active on account.
 * 					temp commented out as not tested but need other updates for bug fix
 * 08/02/2019	Elle Baird	Uncommented standardPaymentValidation
 -----------------------------------------------------------------------------------------
 */
public without sharing class ChargentOrderTriggerHandler extends TriggerHandler {

    //Use to store original records that fired trigger for use when have nested iterations of before triggers
    public static List<sObject> origTriggerNew = new List<sObject>((List<sObject>)Trigger.new);

    protected override void beforeInsert() {
        //for testing
       /* for(ChargentOrders__ChargentOrder__c order: (List<ChargentOrders__ChargentOrder__c>)origTriggerNew) {
            system.debug('orig Trigger Orders: ' + order.name);
        }*/
        primaryValidation();
        standardPaymentValidation(); //run after primaryValidation       
    }
    
    protected override void beforeUpdate() {
        //for testing
       /* for(ChargentOrders__ChargentOrder__c order: (List<ChargentOrders__ChargentOrder__c>)origTriggerNew) {
            system.debug('orig Trigger Orders: ' + order.name);
        }*/
        primaryValidation();
    }
  
    //method to ensure there is exactly one primary order per account
    private void primaryValidation() {
        
        //use for newly checked primary field (insert or update)
        Set<Id> accountsNeedingValidation = new Set<Id>(); 
        
        //use for newly unchecked primary field (insert or update)
        Set<Id> accountsNeedingValidationUncheck = new Set<Id>(); 
        set<Id> accountsWithOrders = new set<Id>();
        set<Id> accountsWithPrimary = new set<Id>();
        ChargentOrders__ChargentOrder__c oldOrder;     
        List<ChargentOrders__ChargentOrder__c> ordersUnchecked = new List<ChargentOrders__ChargentOrder__c>(); 
        
        //loop through orders 
        for(ChargentOrders__ChargentOrder__c order: (List<ChargentOrders__ChargentOrder__c>)Trigger.new) {
            
            //for testing
        	//system.debug('curr Trigger Order: ' + order.name);
	    
            
            //get old version of order if before update
            if(Trigger.isBefore && Trigger.isUpdate) oldOrder = (ChargentOrders__ChargentOrder__c)Trigger.oldmap.get(order.Id); 
            
            //primary order (first instance for account - research other orders for account)         
            if(order.ZVP_Primary__c == true && order.ChargentOrders__Account__c != null && !accountsNeedingValidation.contains(order.ChargentOrders__Account__c)) { 
                accountsNeedingValidation.add(order.ChargentOrders__Account__c);
            //primary order (additional instance for account - bad)
            } else if(order.ZVP_Primary__c == true && order.ChargentOrders__Account__c != null && accountsNeedingValidation.contains(order.ChargentOrders__Account__c)) { 
                //accountsNeedingValidation.add(order.ChargentOrders__Account__c); //unnecessary as dupe
                order.addError('Only one primary order allowed per account');
            //unchecked order (previously primary or creating unchecked order - research other orders for account)
            } else if(order.ZVP_Primary__c == false && order.ChargentOrders__Account__c != null  && (oldOrder == NULL || oldOrder.ZVP_Primary__c == true)){
            	accountsNeedingValidationUncheck.add(order.ChargentOrders__Account__c);
                ordersUnchecked.add(order);
            }
        }
		
        //if no primary order for account: if creating first order for account then check else error
        if(!accountsNeedingValidationUncheck.isEmpty()) {
        	List<ChargentOrders__ChargentOrder__c> orderList = [SELECT Id, ChargentOrders__Account__c, ZVP_Primary__c
                                                                        FROM ChargentOrders__ChargentOrder__c 
                                                                        WHERE ChargentOrders__Account__c IN: accountsNeedingValidationUncheck
                                                                        AND Id NOT IN: ordersUnchecked];
            
             
            for(ChargentOrders__ChargentOrder__c order: orderList) {
                //create set of accounts that have at least one chargent order
                accountsWithOrders.add(order.ChargentOrders__Account__c);
                //create set of accounts that have a primary order
                if (order.ZVP_Primary__c == True) {
                    accountsWithPrimary.add(order.ChargentOrders__Account__c);
                }
            }
                                  
            //also need to add uncommitted new primary orders
            for(ChargentOrders__ChargentOrder__c origTrigger: (List<ChargentOrders__ChargentOrder__c>)origTriggerNew){
                if(origTrigger.ZVP_Primary__c == true) {
                	accountsWithPrimary.add(origTrigger.ChargentOrders__Account__c);
                    accountsWithOrders.add(origTrigger.ChargentOrders__Account__c);
                }
            }
            
            //check if unchecked order's account is in accounts with primary set. if not present then error
            for(ChargentOrders__ChargentOrder__c unchecked: ordersUnchecked){
                if(!accountsWithOrders.contains(unchecked.ChargentOrders__Account__c)){ 
                    unchecked.ZVP_Primary__c = true; //first chargent order for account
                } else if (!accountsWithPrimary.contains(unchecked.ChargentOrders__Account__c)) {
                    unchecked.addError('Account needs a primary Chargent order. To change, check Primary field on desired primary order.');
                }
            } //end for loop
           // update ordersUnchecked; //do i need this step??
        }
        
        //if check new primary order then uncheck previous primary order
        if(!accountsNeedingValidation.isEmpty()) {
            Set<Id> filterOut = Trigger.isBefore && Trigger.isInsert ? new Set<Id>() : Trigger.newMap.keySet(); 
            List<ChargentOrders__ChargentOrder__c> orderList = [SELECT Id, ChargentOrders__Account__c, ChargentOrders__Gateway__c
                                                                FROM ChargentOrders__ChargentOrder__c 
                                                                WHERE ZVP_Primary__c = true 
                                                                AND ChargentOrders__Account__c IN: accountsNeedingValidation
                                                                AND Id NOT IN: filterOut];
            for(ChargentOrders__ChargentOrder__c order: orderList) {
                Order.ZVP_Primary__c = false;
            }
            update orderList;
        } 
    } 
    
    //method to default first chargent order on account to standard payment.  Validate only 1 Chargent order per account is standard payment (0-1 allowed).  Must be on primary C.O. which is enforced by validation rule.
    private void standardPaymentValidation(){

        //loop through orders
        for(ChargentOrders__ChargentOrder__c order: (List<ChargentOrders__ChargentOrder__c>)Trigger.new) {

            if(Trigger.isBefore && Trigger.isInsert && order.ZVP_Primary__c == true && order.ZVP_Payment_Collection_Type__c <> CPQ_Constants.PMT_COLL_TYPE_STANDARD && order.ChargentOrders__Account__c != null ){
                order.ZVP_Payment_Collection_Type__c = CPQ_Constants.PMT_COLL_TYPE_STANDARD;
            }
        } //end for



    } //end standardPaymentValidation()
    
    
}