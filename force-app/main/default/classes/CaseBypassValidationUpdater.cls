public class CaseBypassValidationUpdater {

    @InvocableMethod(label='Cancel Child Cases with Validation Bypass')
    public static void updateChildCases(List<Id> parentCaseIds) {
        if (parentCaseIds == null || parentCaseIds.isEmpty()) return;
system.debug('case id from RTAS Quote Line flow...'+parentCaseIds);
        List<Case> childCasesToUpdate = [
            SELECT Id, Status
            FROM Case
            WHERE ParentId IN :parentCaseIds
            AND Status != 'Canceled'
            AND Status != 'Completed'
        ];

        for (Case child : childCasesToUpdate) {
            child.Status = 'Canceled';
            child.ZVP_Cancel_Status_Flow__c = True;
        }

        if (!childCasesToUpdate.isEmpty()) {
            Database.update(childCasesToUpdate, false); 
        }
    }
}