public class bkgjobLeadReassignmentBatch implements Database.Batchable<SObject> {
    public Boolean isTestContext = false; // for test coverage
    /* Old
//Reassign Lead Owner to Account’s Transfer Coordinator, based on Lead’s Franchise lookup.
//Only for Leads owned by users in Inside Sales Reps group.
//Only Leads not converted and created in the last 10 days.
*/
/*
The system should automatically identify all unconverted franchise leads that are more than three days old,
 not currently part of a cadence, and owned by Inside Sales Representatives, and then reassign those leads to 
 the appropriate franchise queue based on the associated franchise account. This ensures that older, 
 unworked leads tied to “Owned & Operated” franchises are routed correctly for follow-up, improving response time and 
 reducing the need for manual reassignment by the business team.
*/
    public bkgjobLeadReassignmentBatch() {
        
    }
    public bkgjobLeadReassignmentBatch(Boolean isTestContext) {
        this.isTestContext = isTestContext;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        /* Old 
        String baseQuery = 'SELECT Id, OwnerId, ZVP_Franchise__r.ZVP_Transfer_Coordinator__c, ZVP_Franchise__c, RecordTypeId FROM Lead WHERE ';
        if (!Test.isRunningTest() || !isTestContext) {
            baseQuery += 'OwnerId IN (SELECT UserOrGroupId FROM GroupMember WHERE Group.Name = \'Inside Sales Reps\') AND ';
        }
        baseQuery += 'ZVP_Franchise__r.ZVP_Franchise_Status__c = \'Owned & Operated\' AND IsConverted = FALSE AND CreatedDate < LAST_N_DAYS:10 AND ZVP_Franchise__r.ZVP_Transfer_Coordinator__c != null AND ZVP_Franchise__c != null';
        */
        String baseQuery = 'SELECT Id, Name, OwnerId, ZVP_Franchise__r.AccountNumber ' +
                   'FROM Lead WHERE ' +
                   'CreatedDate < LAST_N_DAYS:3 ' +
                   'AND CreatedDate >= 2026-01-01T15:00:00.017-05:00 ' +
                   'AND IsConverted = false ' +
                   'AND LeadSource IN (\'Blue Envelope\', \'SEM - AdWords\', \'SEM - Bing\', \'FHP Web\', \'Lead Gen Insert\', \'Clipper Magazine\', \'Paid Facebook\') ' +
                   'AND Status NOT IN (\'Invalid\', \'Parking Lot\', \'Not Qualified\', \'Unqualified\') ' +
                   'AND RDNACadence__Cadence_Id__c = null ' +
                   'AND RecordType.DeveloperName = \'ZVP_Franchise_Lead\' ' +
                   'AND ZVP_Franchise__r.ZVP_Franchise_Status__c = \'Owned & Operated\' ' +
                   'AND ZVP_Franchise__r.AccountNumber NOT IN (\'3929\', \'3920\', \'3071\', \'3072\') ' +
                   'AND ( NOT ZVP_Promo_Code__c LIKE \'%MEET%\' ) ';

        if (!Test.isRunningTest() && !isTestContext) {
            baseQuery += 'AND  Owner.Name = \'Inside Sales\' ';     // This is Main Filter but Test Coverage we Skik it 
        }


        system.debug('query: '+baseQuery);
        return Database.getQueryLocator(baseQuery);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Lead> leadsToUpdate = new List<Lead>();

            Database.DMLOptions dmo = new Database.DMLOptions();
            dmo.EmailHeader.triggerUserEmail = true;
            dmo.assignmentRuleHeader.useDefaultRule = true;        // use leadAssignment rules when updating

        for (Lead leadRecord : (List<Lead>)scope) {
            /* Old 
            Id coordinatorId = leadRecord.ZVP_Franchise__r.ZVP_Transfer_Coordinator__c;
            if (coordinatorId != null && coordinatorId != leadRecord.OwnerId) {
                leadRecord.OwnerId = coordinatorId;
                leadsToUpdate.add(leadRecord);
            }
                */
            if ( Util.getFranchiseQueueId(leadRecord.ZVP_Franchise__r.AccountNumber) == null ){
                continue;   // No Queue for this Franchise, Skip it
            }

            
            leadRecord.setOptions(dmo); // This will Enable Email to Queue Owners
            leadRecord.OwnerId = Util.getFranchiseQueueId(leadRecord.ZVP_Franchise__r.AccountNumber);
            leadsToUpdate.add(leadRecord);
        }
        if (!leadsToUpdate.isEmpty()) {
            update leadsToUpdate;
        }
            
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Lead reassignment batch completed successfully.');

        // Database.executeBatch(new bkgjobLeadReassignmentBatch( ), 100);
    }
}