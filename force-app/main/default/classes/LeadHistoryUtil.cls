public class LeadHistoryUtil {

    /**
     * Returns: LeadId -> latest Datetime when OwnerId changed (CreatedDate of LeadHistory where Field='Owner')
     *
     */
    public static Map<Id, Datetime> getLatestOwnerAssignmentTime(Set<Id> leadIds) {
        Map<Id, Datetime> result = new Map<Id, Datetime>();
        if (leadIds == null || leadIds.isEmpty()) return result;

        // Query leads to get current owner ( match LeadHistory.NewValue to that owner)
        Map<Id, Lead> leads = new Map<Id, Lead>([
            SELECT Id, OwnerId
            FROM Lead
            WHERE Id IN :leadIds
        ]);

        // Pull recent owner history (order by CreatedDate desc so first match is "latest")
        List<LeadHistory> hist = [
            SELECT LeadId, Field, NewValue, CreatedDate
            FROM LeadHistory
            WHERE LeadId IN :leadIds
              AND Field = 'Owner'
            ORDER BY CreatedDate DESC
        ];

        Set<Id> remaining = new Set<Id>(leadIds);

        for (LeadHistory h : hist) {
            if (!remaining.contains(h.LeadId)) continue; Lead ld = leads.get(h.LeadId); if (ld == null || ld.OwnerId == null) continue;

            if (String.valueOf(ld.OwnerId) == String.valueOf(h.NewValue)) {
                result.put(h.LeadId, h.CreatedDate); remaining.remove(h.LeadId); if (remaining.isEmpty()) break;
            }
        }
        return result;
    }
}