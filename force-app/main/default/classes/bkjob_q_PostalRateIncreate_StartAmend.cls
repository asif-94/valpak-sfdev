public class bkjob_q_PostalRateIncreate_StartAmend implements Queueable,  Database.AllowsCallouts {
    private List<Id> recordIds;
    String currentStep;
    public bkjob_q_PostalRateIncreate_StartAmend( String step , List<Id> recordIds) {
        this.recordIds = recordIds;
        this.currentStep = step;
    }

    public void execute(QueueableContext context) {
        if (recordIds == null || recordIds.isEmpty()) return;

        // Process the first record
        Id currentId = recordIds[0];
        System.debug('Processing Record: ' + currentId);
        Set<Id> CIds = New Set<Id>();
        CIds.add(currentId);
     

        if ( currentStep == 'Start') {
           bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_Start(CIds);
        }
        if ( currentStep == 'PostAmend') {
          bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_PostAmend(CIds, bkgjob_Contract_PostalRate_Increase.rate_increase_st_date);
         
        }
        if ( currentStep == 'Approval') {
            bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_Approval(CIds);
        }
        if ( currentStep == 'ClientAgreed') {
            bkgjob_Contract_PostalRate_Increase.Contract_PostalRate_Increase_ClientAgreed(CIds);
        }

        
        // Remove the processed record
        recordIds.remove(0);

        // Chain the next job if there are more records
        if (!recordIds.isEmpty()) {
            System.enqueueJob(new bkjob_q_PostalRateIncreate_StartAmend(currentStep, recordIds));
        }
    }
}