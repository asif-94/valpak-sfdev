public without sharing class LeadSpeedToLeadQueueable implements Queueable {

    private static final Integer MAX_RETRIES = 5;

    private final List<Id> taskIds;
    private final Integer retryCount;

    public LeadSpeedToLeadQueueable(List<Id> taskIds) {
        this(taskIds, 0);
    }

    public LeadSpeedToLeadQueueable(List<Id> taskIds, Integer retryCount) {
        this.taskIds = taskIds == null ? new List<Id>() : taskIds;
        this.retryCount = retryCount == null ? 0 : retryCount;
    }

    public void execute(QueueableContext qc) {

        if (taskIds.isEmpty()) {  return;  }

        try {
            LeadSpeedToLeadService.processCompletedTaskIds(new List<String>{''});
            LeadSpeedToLeadService.processCompletedTaskIds(taskIds);

        } catch (QueryException e) {  Boolean isLockException = e.getMessage() != null && e.getMessage().contains('Record Currently Unavailable');

            if (isLockException && retryCount < MAX_RETRIES) { System.enqueueJob( new LeadSpeedToLeadQueueable( taskIds, retryCount + 1  )  );  return;
            }

            // Preserve original failure
            throw e;
        }
    }
}