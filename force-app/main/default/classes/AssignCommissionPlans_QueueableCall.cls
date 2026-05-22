public with sharing class AssignCommissionPlans_QueueableCall implements Queueable {
    set<Id> recordIds = new set<Id>();
    string objectName;
    
    public AssignCommissionPlans_QueueableCall(set<Id> recordIds, string objectName) {
        //object name will either be User or ZVP_UserStaff__c
        this.recordIds = recordIds;
        this.objectName = objectName;
    }

    public void execute(QueueableContext context) {
        //call assignCommisionPlan code
        AssignCommissionPlans.AssignCommissionPlans(recordIds, objectName);

    }
}