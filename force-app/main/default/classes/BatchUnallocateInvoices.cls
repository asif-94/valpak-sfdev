public class BatchUnallocateInvoices implements Database.Batchable<SObject> {
    private List<Id> invoiceIds;
    private String emailAddress;

    public BatchUnallocateInvoices(List<Id> invoiceIds, String emailAddress) {
        this.invoiceIds = invoiceIds;
        this.emailAddress = emailAddress;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator([SELECT Id FROM blng__Invoice__c WHERE Id IN :invoiceIds]);
    }

    public void execute(Database.BatchableContext BC, List<SObject> scope) {
        List<Id> invoiceIdsToProcess = new List<Id>();
        for (SObject obj : scope) {
            invoiceIdsToProcess.add((Id)obj.get('Id'));
        }
        system.debug('Innvoices to Process: -- '+invoiceIdsToProcess);
        UnallocateInvoiceHandler.processInvoices(invoiceIdsToProcess, emailAddress); 
    }

    public void finish(Database.BatchableContext BC) {
        String subject = 'Unallocation Batch Completed';
        String body = 'The batch process for unallocating invoices has been completed successfully.';
       //Util.sendMail('salesforceCRM@valpak.com', subject, body);
    }
}