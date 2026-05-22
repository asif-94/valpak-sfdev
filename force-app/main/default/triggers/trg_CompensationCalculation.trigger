trigger trg_CompensationCalculation on ZVP_Compensation_Calculations__c (before insert, before update, before delete, after insert, after update, after delete, after undelete) {

    new CompensationCalculationTriggerHandler().run();

}