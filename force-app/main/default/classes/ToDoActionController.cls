public with sharing class ToDoActionController {
    @AuraEnabled(cacheable=true)
    public static List<ToDoItem> getToDoItems(Id accountId) {
        List<ToDoItem> result = new List<ToDoItem>();

        // Tasks
        for (Task t : [
            SELECT Id, Subject, ActivityDate 
            FROM Task 
            WHERE WhatId = :accountId
        ]) {
            result.add(new ToDoItem(
                t.Id,
                'Task',
                'Task: ' + t.Subject,
                t.ActivityDate,
                '/' + t.Id
            ));
        }

        // Events
        for (Event e : [
            SELECT Id, Subject, StartDateTime 
            FROM Event 
            WHERE WhatId = :accountId
        ]) {
            result.add(new ToDoItem(
                e.Id,
                'Event',
                'Meeting: ' + e.Subject,
                e.StartDateTime,
                '/' + e.Id
            ));
        }

        // Cases
        for (Case c : [
            SELECT Id, Subject, CreatedDate , LastModifiedDate, ZVP_Earliest_Service_Date__c,  Status
            FROM Case 
            WHERE AccountId = :accountId
            and  ( not Status in ( 'Canceled' , 'Completed' ) )
            and ZVP_Record_Type__c = 'AD Request'
            and ZVP_Earliest_Service_Date__c >= TODAY 
            and ZVP_Earliest_Service_Date__c = NEXT_N_DAYS:30 
        ]) {
            result.add(new ToDoItem(
                c.Id,
                'Case',
                c.Status + ': ' + c.Subject,
                c.LastModifiedDate,
                '/' + c.Id
            ));
        }

        // Quotes
        for (SBQQ__Quote__c q : [
            SELECT Id, Name,SBQQ__StartDate__c,  SBQQ__ExpirationDate__c , SBQQ__Status__c, SBQQ__Type__c
            FROM SBQQ__Quote__c 
            WHERE SBQQ__Account__c = :accountId
            and   ( not SBQQ__Status__c in ( 'Accepted', 'Cancelled') )
            and SBQQ__StartDate__c >= TODAY 
            and SBQQ__StartDate__c = NEXT_N_DAYS:60

        ]) {
            result.add(new ToDoItem(
                q.Id,
                'Quote',
                q.SBQQ__Status__c + ' ' + q.SBQQ__Type__c + ': ' + q.Name,
                q.SBQQ__StartDate__c,
                '/' + q.Id
            ));
        }
        /*
        // Consents
        for (PaymentConsent__c pc : [
            SELECT Id, Name, Consent_Expiration__c 
            FROM PaymentConsent__c 
            WHERE Account__c = :accountId
        ]) {
            result.add(new ToDoItem(
                pc.Id,
                'Consent',
                'Consent: ' + pc.Name,
                pc.Consent_Expiration__c,
                '/' + pc.Id
            ));
        }
        */
        return result;
    }

    public class ToDoItem {
        @AuraEnabled public String key;
        @AuraEnabled public String type;
        @AuraEnabled public String action;
        @AuraEnabled public Datetime dueTime;
        @AuraEnabled public String actionLink;

        public ToDoItem(String key, String type, String action, Datetime dueTime, String actionLink) {
            this.key = key;
            this.type = type;
            this.action = action;
            this.dueTime = dueTime;
            this.actionLink = actionLink;
        }
    }
}