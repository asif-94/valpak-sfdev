/* Author: Tim Barsotti
 * Created: May 3 2018
 * Purpose: Primary validation to ensure there is only one gateway that is marked as primary per for ACH or CC 
 * per franchise account 
 * Updated Dec 18 2018 by Rich Beliveau - Updated API Names for Credit Card, Is Primary, ACH
 * Updated Jan 29 2019 by Rich Beliveau - Restore API Names for Credit Card, Is Primary, ACH
 */
public class ChargentGatewayTriggerHandler extends TriggerHandler {
    protected override void beforeInsert() {
        primaryValidation();
    }
    protected override void beforeUpdate() {
        primaryValidation();
    }

    //method to ensure there is only one primary order per account
    private void primaryValidation() {
        Set<Id> accountsNeedingValidation = new Set<Id>();
        Set<Id> ccPrimaryAccounts = new Set<Id>();
        Set<Id> achPrimaryAccounts = new Set<Id>();
        for(ChargentBase__Gateway__c gateway: (List<ChargentBase__Gateway__c>)Trigger.new) {
            if(gateway.Is_Primary__c == true && gateway.ZVP_Franchise__c != null) { //first primary in the trigger for this account
                if(gateway.Credit_Card__c) {
                    if(ccPrimaryAccounts.contains(gateway.ZVP_Franchise__c)) {
                        //throw error - already one primary in context for this account in context
                        gateway.addError('Only one primary Credit Card gateway allowed per franchise account');
                    } else {
                        ccPrimaryAccounts.add(gateway.ZVP_Franchise__c);    
                    }
                }
                if(gateway.ACH__c) { 
                    if(achPrimaryAccounts.contains(gateway.ZVP_Franchise__c)) {
                        gateway.addError('Only one primary ACH gateway allowed per franchise account');
                    } else { 
                        achPrimaryAccounts.add(gateway.ZVP_Franchise__c);
                    }
                }
            }
        }  
        accountsNeedingValidation.addAll(ccPrimaryAccounts);
        accountsNeedingValidation.addAll(achPrimaryAccounts);

       if(!accountsNeedingValidation.isEmpty()) {
            Set<Id> filterOut = Trigger.isBefore && Trigger.isInsert ? new Set<Id>() : Trigger.newMap.keySet();
            List<ChargentBase__Gateway__c> gatewayList = [SELECT Id, ZVP_Franchise__c, Credit_Card__c, ACH__c
                                                                FROM ChargentBase__Gateway__c 
                                                                WHERE Is_Primary__c = true  
                                                                AND ZVP_Franchise__c IN: accountsNeedingValidation
                                                                AND Id NOT IN: filterOut];
            //loop through and clear existing records primary flag
            for(ChargentBase__Gateway__c gateway: gatewayList) {
                if(gateway.Credit_Card__c) {
                    if(ccPrimaryAccounts.contains(gateway.ZVP_Franchise__c)) {
                        gateway.Is_Primary__c = false;      
                    }
                }
                if(gateway.ACH__c) { 
                    if(achPrimaryAccounts.contains(gateway.ZVP_Franchise__c)) {
                        gateway.Is_Primary__c = false;      
                    }
                }
            }
            update gatewayList;
        } 
    }
}