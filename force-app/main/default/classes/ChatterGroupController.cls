public with sharing class ChatterGroupController {
    @AuraEnabled(cacheable=true)
    public static String getGroupIdByName(String groupName) {
        CollaborationGroup colgroup = [SELECT Id FROM CollaborationGroup WHERE Name = :groupName LIMIT 1];
        return colgroup != null ? colgroup.Id : null;
    }
}