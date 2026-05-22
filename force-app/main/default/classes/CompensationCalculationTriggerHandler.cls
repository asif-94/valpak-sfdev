/*
* CompensationCalculationTriggerHandler 
* Created 9/18/24 by Elle Baird
*
*/

public with sharing class CompensationCalculationTriggerHandler extends TriggerHandler  {

    public CompensationCalculationTriggerHandler() {

    }

    protected override void beforeInsert() {
        //set owner to userstaff user
        updateOwner(Trigger.New);

    }

    protected override void afterInsert() {
        
    }

    protected override void beforeUpdate(){
        //set owner to userstaff user
        updateOwner(Trigger.New);
      
    }

    protected override void afterUpdate() {
       

    }

    static void updateOwner(List<ZVP_Compensation_Calculations__c> compList){
        //update owner to userstaff user for visibility
        //cannot set owner to inactive user so skip update

        //get active users
        Set<Id> usIds = new set<Id>();
        for(ZVP_Compensation_Calculations__c comp : compList){
            usIds.add(comp.ZVP_User_Staff__c);
        }
        
       // system.debug('usIds size: ' + usIds.size());

        Map<Id, ZVP_UserStaff__c> usUserMap = new map<Id, ZVP_UserStaff__c>([
            SELECT Id, ZVP_User__c
            FROM ZVP_UserStaff__c 
            WHERE ZVP_User__r.IsActive = true
            AND Id IN :usIds
        ]);
      //  system.debug('usUserMap size: ' + usUserMap.size());

        for(ZVP_Compensation_Calculations__c cc : compList){

           // system.debug('cc userstaff: ' + cc.ZVP_User_Staff__c);
           // system.debug('us in map: ' + usUserMap.containsKey(cc.ZVP_User_Staff__c));

            if(usUserMap.containsKey(cc.ZVP_User_Staff__c)){
                Id newOwner = usUserMap.get(cc.ZVP_User_Staff__c).ZVP_User__c;
                system.debug('current owner: ' + cc.ownerId);
                system.debug('new owner: ' + newOwner);

                if(cc.OwnerId <> newOwner || cc.OwnerId == null) cc.OwnerId = newOwner;
            }
        }
        

    }

    

}