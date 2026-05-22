/**
 * Created by aturner on 4/23/18.
 */

public without sharing class SubscriptionTriggerHandler extends TriggerHandler {

/**
 * TRIGGER HELPER METHODS
 */

    protected override void afterInsert() {
        updateContractWithLatestEndDate(Trigger.new);
    }

    protected override void afterUpdate() {

        // contract was not initially set on insertino of records
        List<SBQQ__Subscription__c> recsWithContractAdded = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'SBQQ__Contract__c');
        if(recsWithContractAdded.size() > 0) {
            updateContractWithLatestEndDate(recsWithContractAdded);
        }
    }

    /**
     * TRIGGER BUSINESS LOGIC
     */

    private void updateContractWithLatestEndDate(List<SBQQ__Subscription__c> subscriptions) {
        System.debug('updateContractWithLatestEndDate()');
        Set<Id> contractIds = CPQ_Utils.getIdSetFromList(subscriptions, 'SBQQ__Contract__c');

        List<Contract> contracts = [
            SELECT Id, ZVP_Latest_Subscription_End_Date__c,
                (SELECT Id, SBQQ__EndDate__c FROM SBQQ__Subscriptions__r ORDER BY SBQQ__EndDate__c DESC LIMIT 1)
            FROM Contract
            WHERE Id IN :contractIds
        ];
        System.debug('contracts: ' + contracts);

        for(Contract contract : contracts) {
            if(contract.SBQQ__Subscriptions__r.size() > 0) {
                contract.ZVP_Latest_Subscription_End_Date__c = contract.SBQQ__Subscriptions__r[0].SBQQ__EndDate__c;
            } else {
                contract.ZVP_Latest_Subscription_End_Date__c = contract.EndDate;
            }
        }

        update contracts;

    }


}