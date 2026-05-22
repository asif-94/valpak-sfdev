public with sharing class autoAllocatePayment_QueueableCall implements Queueable,Database.AllowsCallouts {
    List<blng__Payment__c> postedPayments = new List<blng__Payment__c>();

    public autoAllocatePayment_QueueableCall(List<blng__Payment__c> postedPayments){
        this.postedPayments = postedPayments ;
    }

    public void execute(QueueableContext context) {
        Billing_PaymentUtils.autoAllocatePayments(postedPayments);

    }
}