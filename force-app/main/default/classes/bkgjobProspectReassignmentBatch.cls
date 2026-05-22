public class bkgjobProspectReassignmentBatch implements Database.Batchable<SObject> {
    public Boolean isTestContext = false; // for test coverage
//Transfer Prospect accounts that were created over 10 days ago and have never had an ACCEPTED quote, regardless of when the quote was created
    public bkgjobProspectReassignmentBatch() {}
    public bkgjobProspectReassignmentBatch(Boolean isTestContext) {
        this.isTestContext = isTestContext;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        String baseQuery = 'SELECT Id, Name, OwnerId, ZVP_Franchise__r.ZVP_Transfer_Coordinator__c, ZVP_Franchise__c ' +
                           'FROM Account ' +
                           'WHERE Type = \'Prospect\' AND ZVP_Franchise__r.ZVP_Franchise_s_Status__c= \'Owned & Operated\' ' +
                           'AND CreatedDate < LAST_N_DAYS:10 ' +
                           'AND ZVP_Franchise__r.ZVP_Transfer_Coordinator__c != null ' +
                           'AND ZVP_Franchise__c != null ';

        if (!Test.isRunningTest() || !isTestContext) {
            baseQuery += 'AND OwnerId IN (SELECT UserOrGroupId FROM GroupMember WHERE Group.Name = \'Inside Sales Reps\') ';
        }

        baseQuery += 'AND Id NOT IN (SELECT SBQQ__Account__c FROM SBQQ__Quote__c WHERE SBQQ__Status__c = \'Accepted\')';

        return Database.getQueryLocator(baseQuery);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Account> accountsToUpdate = new List<Account>();
        for (Account acct : (List<Account>)scope) {
            Id coordinatorId = acct.ZVP_Franchise__r.ZVP_Transfer_Coordinator__c;
            if (coordinatorId != null && coordinatorId != acct.OwnerId) {
                acct.OwnerId = coordinatorId;
                accountsToUpdate.add(acct);
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Prospect reassignment batch completed successfully.');
    }
}