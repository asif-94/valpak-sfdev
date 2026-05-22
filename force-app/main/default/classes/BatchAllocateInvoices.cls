public class BatchAllocateInvoices implements Database.Batchable<SObject> {
  private String jsonInput;

    public BatchAllocateInvoices(String jsonInput) {
        this.jsonInput = jsonInput;
        System.debug('JSON Data in Batch Class:'+jsonInput);
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // No query needed because JSON has all data
        return Database.getQueryLocator([SELECT Id FROM Account LIMIT 1]); // Dummy query to start batch
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        System.debug('JSON Data in Batch Class Execute:'+jsonInput);
        AllocateInvoiceHandler.processAllocationsFromJson(jsonInput);
    }

    public void finish(Database.BatchableContext bc) {
       String subject = 'Allocation Invoice Batch Completed';
        String body = 'The batch process for allocating invoices has been completed successfully.';
       //Util.sendMail('salesforceCRM@valpak.com', subject, body);
    }
}