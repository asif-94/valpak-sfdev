public with sharing class toDoListController {
  public class MessageWrapper {
        @AuraEnabled public String text { get; set; }
        @AuraEnabled public String url { get; set; }

        public MessageWrapper(String textValue, String urlValue) {
            this.text = textValue;
            this.url = urlValue;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<MessageWrapper> getUserMessages() {
        Id userId = UserInfo.getUserId();
        String userName = [SELECT Name FROM User WHERE Id = :userId].Name;

        List<MessageWrapper> messages = new List<MessageWrapper>();

        messages.add(new MessageWrapper('Hello ' + userName , null));
        messages.add(new MessageWrapper('View your pending approvals', '/lightning/o/Approval__c/list'));
        messages.add(new MessageWrapper('Salesforce Release Notes', 'https://releasenotes.salesforce.com'));
        messages.add(new MessageWrapper('Performance Dashboard', '/lightning/o/Dashboard/home'));
        messages.add(new MessageWrapper('Upcoming Meeting - View Details', '/lightning/o/Event/list'));

        return messages;
    }
}