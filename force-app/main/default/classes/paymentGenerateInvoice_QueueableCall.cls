public class paymentGenerateInvoice_QueueableCall implements Queueable,Database.AllowsCallouts {
    List<blng__Payment__c> postedPayments = new List<blng__Payment__c>();

    public paymentGenerateInvoice_QueueableCall(List<blng__Payment__c> postedPayments){
        this.postedPayments = postedPayments ;
    }

    public void execute(QueueableContext context) {
            paymentGenerateInvoice.createInvoices(postedPayments);
 
    }
    
}