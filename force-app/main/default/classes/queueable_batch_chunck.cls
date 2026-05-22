public class queueable_batch_chunck implements Queueable,  Database.AllowsCallouts {
    private List<Id> recordIds;
    String currentAction;
    public queueable_batch_chunck( String action , List<Id> recordIds) {
        this.recordIds = recordIds;
        this.currentAction = action;
    }

    public void execute(QueueableContext context) {
        if (recordIds == null || recordIds.isEmpty()) return;

        // Process the first record
        Id currentId = recordIds[0];
        System.debug('Processing Record: ' + currentId);
        Set<Id> CIds = New Set<Id>();
        CIds.add(currentId);
     
        // Do a Process for Single record
        
        // Remove the processed record
        recordIds.remove(0);

        // Chain the next job if there are more records
        if (!recordIds.isEmpty()) {
            System.enqueueJob(new queueable_batch_chunck(currentAction, recordIds));
        }
    }
}