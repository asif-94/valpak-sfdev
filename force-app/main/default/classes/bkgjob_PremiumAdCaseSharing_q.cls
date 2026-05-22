public with sharing class bkgjob_PremiumAdCaseSharing_q implements  Queueable,  Database.AllowsCallouts {
    private List<Id> recordIds;
    Integer Records_per_Queue;
    public bkgjob_PremiumAdCaseSharing_q( List<Id> recordIds, Integer Records_per_Queue) {
        this.recordIds = recordIds;
        this.Records_per_Queue = Records_per_Queue;
    }

    public void execute(QueueableContext context) {
        if (recordIds == null || recordIds.isEmpty()) return;
        if ( Records_per_Queue == 0 ) Records_per_Queue = 1;
        // Find the First Set of Records and Remove them recordIds
        List<Id> firstIds = Util.splitIds(recordIds,Records_per_Queue);

        // Process the first records
        System.debug('Processing Record: ' + firstIds);
        Set<Id> CIds = New Set<Id>( firstIds);
        bkgjob_PremiumAdCaseSharing.calcPremiumCaseSharing(CIds) ; // Main Logic 
        
        
        // Chain the next job if there are more records
        if (!recordIds.isEmpty()) {
            System.enqueueJob(new bkgjob_PremiumAdCaseSharing_q( recordIds, Records_per_Queue));
        }
    }

}