public without sharing class TaskTriggerHandler extends TriggerHandler {
    //constructors
    public TaskTriggerHandler() {

    }

    //overrides
    protected override void beforeInsert(){
        System.debug('TaskTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);

		

    }

    protected override void beforeUpdate(){
        System.debug('TaskTriggerHandler beforeUpdate() Trigger.old: ' + Trigger.old);
        System.debug('TaskTriggerHandler beforeUpdate() Trigger.new: ' + Trigger.new);

		
       
    }

    protected override void afterInsert() {
        System.debug('TaskTriggerHandler afterInsert() Trigger.new: ' + Trigger.new);

        // Speed to Lead - Handle Task  
        //LeadSpeedToLeadService.handleTasks((List<Task>) Trigger.new, (Map<Id, Task>) Trigger.oldMap);
        LeadSpeedToLeadService.helper((List<Task>)Trigger.new, (Map<Id, Task>)Trigger.oldMap);
    
    }

    protected override void afterUpdate() {
        System.debug('TaskTriggerHandler afterUpdate() Trigger.old: ' + Trigger.old);
        System.debug('TaskTriggerHandler afterUpdate() Trigger.new: ' + Trigger.new);

        // Speed to Lead - Handle Task
        //LeadSpeedToLeadService.handleTasks((List<Task>) Trigger.new, (Map<Id, Task>) Trigger.oldMap);
        LeadSpeedToLeadService.helper((List<Task>)Trigger.new, (Map<Id, Task>)Trigger.oldMap);
        
    }
    //before delete
    protected override void beforedelete() {

         
    }
//------------------------------------------------------------------------------------------------------------//    
}