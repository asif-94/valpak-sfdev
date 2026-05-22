/*
Ends prior commission plan (if exists) and creates new plans
Templates are saved to Clipper of Home Office account control

Elle Baird
Created 12/10/2024

TEST CLASS HANDLED BY USERSTAFFTRIGGERHANDLER

*/

public with sharing class AssignCommissionPlans {

    public static void AssignCommissionPlans(set<Id> recordIds, string objectName){

        list<ZVP_Commission_Component__c> endPlansList = new list<ZVP_Commission_Component__c>();
        set<string> assignSet = new set<string>();
        Map<String, List<ZVP_Commission_Component__c>> assignTemplatesMap = new map<String, List<ZVP_Commission_Component__c>>();
        List<ZVP_Commission_Component__c> lstcc = new List<ZVP_Commission_Component__c>();
        List<ZVP_Commission_Component_Details__c> lstccd = new List<ZVP_Commission_Component_Details__c>();
        Id recordTypeId = Util.getRecordType('ZVP_Franchise_User_Commission');
        Integer counter = 0;
        
        // Read Templates
        Id accountControlId;
        if(test.isRunningTest()){
            list<ZVP_Account_Control__c> ac = new list<ZVP_Account_Control__c>([SELECT Id FROM ZVP_Account_Control__c WHERE Id IN (SELECT ZVP_Account_Control__c FROM ZVP_Commission_Component__c )]);
            if(ac.size()>0) accountControlId = ac[0].Id; //stores O&O templates and user level plans
        } else{
            list<ZVP_Account_Control__c> ac = new list<ZVP_Account_Control__c>([SELECT Id FROM ZVP_Account_Control__c WHERE ZVP_Account_Name__c = 'Clipper of Home Office']);
            if(ac.size()>0) accountControlId = ac[0].Id; //stores O&O templates and user level plans
        }
        system.debug('accountControlId: ' + accountControlId);

        List<ZVP_Commission_Component__c> lstAllTemplates = [ select Id, Name, ZVP_Account__c, ZVP_Account_Control__c, ZVP_Active__c,
                ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Plan_Type__c, ZVP_Plan_Version__c, ZVP_Assignment_Type__c,
                ZVP_Commission_Group__c, ZVP_Commission_Percentage__c,
                    ( select Id, Name, ZVP_Aging_Days_From__c, ZVP_Aging_Days_To__c, ZVP_MarkUpDown_From_Percentage__c,
                            ZVP_MarkUpDown_To_Percentage__c, ZVP_Commission_Percentage__c, ZVP_Discount_Promotion__c from Commission_Component_Details__r)
            from ZVP_Commission_Component__c 
            where ZVP_Account_Control__c = :accountControlId
                and ZVP_User__c = null
                and ZVP_User_Staff__c = null
                and ZVP_End_Date__c = null
                ];

        system.debug('lstAllTemplates.size(): ' + lstAllTemplates.size());
        if(lstAllTemplates.size() == 0) return;

        for(ZVP_Commission_Component__c cc : lstAllTemplates){
            system.debug(cc.Id + '-' + cc.ZVP_Assignment_Type__c);
            List<ZVP_Commission_Component__c> tempList = new List<ZVP_Commission_Component__c>();
            if(assignTemplatesMap.containsKey(cc.ZVP_Assignment_Type__c)){
                tempList = assignTemplatesMap.get(cc.ZVP_Assignment_Type__c);
            }
            tempList.add(cc);
            assignTemplatesMap.put(cc.ZVP_Assignment_Type__c, tempList);
        }

        //Get userstaff/ user information
        system.debug('object name: ' + objectName);
        if(objectName == 'ZVP_UserStaff__c'){
            //get userstaffs
            map<Id, ZVP_UserStaff__c> userStaffMap = new map<Id, ZVP_UserStaff__c>([ SELECT Id, ZVP_User__c, ZVP_Override_Commission_Plan_Assignment__c, ZVP_Override_Commission_Plan_EffectDate__c, ZVP_Account_Control__c
                                                                                FROM ZVP_UserStaff__c 
                                                                                WHERE Id IN :recordIds
                                                                                ]);

            //get active commission plans
            endPlansList = [SELECT Id, ZVP_User_Staff__c, ZVP_End_Date__c 
                            FROM ZVP_Commission_Component__c 
                            WHERE ZVP_End_Date__c = null
                            AND ZVP_User_Staff__c IN :recordIds];

            //end active plan
            system.debug('endPlansList.size(): '+ endPlansList.size());
            if(endPlansList.size()>0){
                for(ZVP_Commission_Component__c cc : endPlansList){
                    //validation on object and trigger to confirm have a date
                    date prevDate = userStaffMap.get(cc.ZVP_User_Staff__c).ZVP_Override_Commission_Plan_EffectDate__c.addDays(-1);
                    system.debug('new end date: ' + cc.Id + ' ' + prevDate);
                    cc.ZVP_End_Date__c = prevDate;
                }
            }

            //build plans for insert
            // For Each user Staff Insert a Copy from Franchise Template
            for ( ZVP_UserStaff__c us: userStaffMap.values() ){
                system.debug('userstaff: ' + us.Id);
                List<ZVP_Commission_Component__c> templateList = assignTemplatesMap.get(us.ZVP_Override_Commission_Plan_Assignment__c);

                for ( ZVP_Commission_Component__c cct: templateList){
                    system.debug('userstaff template: ' + cct.Id);
                    counter++;

                    ZVP_Commission_Component__c ccnew = New ZVP_Commission_Component__c();
                    ccnew.ZVP_User_Staff__c = us.id;
                    ccnew.ZVP_User__c = us.ZVP_User__c;
                    ccnew.ZVP_Account_Control__c = us.ZVP_Account_Control__c;
                    ccnew.ZVP_Start_Date__c = us.ZVP_Override_Commission_Plan_EffectDate__c;
                    ccnew.ZVP_Assignment_Type__c = us.ZVP_Override_Commission_Plan_Assignment__c;

                    ccnew.recordtypeid = recordTypeId;
                    ccnew.ZVP_Active__c = cct.ZVP_Active__c;
                    ccnew.ZVP_End_Date__c = null;
                    ccnew.ZVP_Plan_Type__c = cct.ZVP_Plan_Type__c;
                    ccnew.ZVP_Plan_Version__c = cct.ZVP_Plan_Version__c;
                    ccnew.ZVP_Commission_Group__c = cct.ZVP_Commission_Group__c;
                    ccnew.ZVP_Commission_Percentage__c = cct.ZVP_Commission_Percentage__c;
                    String parentKey = ccnew.ZVP_User_Staff__c + ccnew.ZVP_Commission_Group__c + String.Valueof(counter) + ccnew.ZVP_Start_Date__c.format(); //plan type instead of counter?
                    ccnew.ZVP_Clone_Id_Key__c = parentKey;
                    lstcc.add(ccnew);

                    for ( ZVP_Commission_Component_Details__c det: cct.Commission_Component_Details__r){
                        system.debug('userstaff template detail: ' + det.Id);
                        ZVP_Commission_Component_Details__c ccd = new ZVP_Commission_Component_Details__c();

                        ccd.ZVP_Commission_Component__r = new ZVP_Commission_Component__c(ZVP_Clone_Id_Key__c = parentKey);

                        ccd.ZVP_MarkUpDown_From_Percentage__c =  det.ZVP_MarkUpDown_From_Percentage__c;
                        ccd.ZVP_MarkUpDown_To_Percentage__c =   det.ZVP_MarkUpDown_To_Percentage__c;
                        ccd.ZVP_Aging_Days_From__c =   det.ZVP_Aging_Days_From__c;
                        ccd.ZVP_Aging_Days_To__c =   det.ZVP_Aging_Days_To__c;
                        ccd.ZVP_Commission_Percentage__c =  det.ZVP_Commission_Percentage__c;
                        ccd.ZVP_Discount_Promotion__c = det.ZVP_Discount_Promotion__c;

                        lstccd.add(ccd);
                    }

                }// Fran Lvl CC 
            } // All New STaff



        } else{
            //get users
            map<Id, User> userMap = new map<Id, User>([ SELECT Id, ZVP_Commission_Plan_Assignment__c, ZVP_Commission_Plan_Effective_Date__c    
                                                    FROM User
                                                    WHERE Id IN :recordIds 
                                                    ]);

            //keep userstaff plans in place
            endPlansList = [SELECT Id, ZVP_User__c, ZVP_End_Date__c 
                            FROM ZVP_Commission_Component__c 
                            WHERE ZVP_End_Date__c = null
                            AND ZVP_User_Staff__c = null
                            AND ZVP_User__c IN :recordIds];

            //end active plan
            system.debug('endPlansList.size(): '+ endPlansList.size());
            if(endPlansList.size()>0){
                for(ZVP_Commission_Component__c cc : endPlansList){
                    //validation on object and trigger to confirm have a date
                    date prevDate = userMap.get(cc.ZVP_User__c).ZVP_Commission_Plan_Effective_Date__c.addDays(-1);
                    cc.ZVP_End_Date__c = prevDate;
                }
            }


            //build plans for insert
            // For Each user Insert a Copy from Franchise Template
            for ( User u: userMap.values() ){
                system.debug('user: ' + u.Id);
                List<ZVP_Commission_Component__c> templateList = assignTemplatesMap.get(u.ZVP_Commission_Plan_Assignment__c);

                for ( ZVP_Commission_Component__c cct: templateList){
                    system.debug('user template: ' + cct.Id);    
                    counter++;

                    ZVP_Commission_Component__c ccnew = New ZVP_Commission_Component__c();
                    ccnew.ZVP_User_Staff__c = null;
                    ccnew.ZVP_User__c = u.Id;
                    ccnew.ZVP_Account_Control__c = accountControlId; //put on Clipper of Home Office
                    ccnew.ZVP_Start_Date__c = u.ZVP_Commission_Plan_Effective_Date__c;
                    ccnew.ZVP_Assignment_Type__c = u.ZVP_Commission_Plan_Assignment__c;

                    ccnew.recordtypeid = recordTypeId;
                    ccnew.ZVP_Active__c = cct.ZVP_Active__c;
                    ccnew.ZVP_End_Date__c = null;
                    ccnew.ZVP_Plan_Type__c = cct.ZVP_Plan_Type__c;
                    ccnew.ZVP_Plan_Version__c = cct.ZVP_Plan_Version__c;
                    ccnew.ZVP_Commission_Group__c = cct.ZVP_Commission_Group__c;
                    ccnew.ZVP_Commission_Percentage__c = cct.ZVP_Commission_Percentage__c;
                    String parentKey = ccnew.ZVP_User__c + ccnew.ZVP_Commission_Group__c + String.Valueof(counter) + ccnew.ZVP_Start_Date__c.format(); //plan type instead of counter?
                    ccnew.ZVP_Clone_Id_Key__c = parentKey;
                    lstcc.add(ccnew);

                    for ( ZVP_Commission_Component_Details__c det: cct.Commission_Component_Details__r){
                        system.debug('user template detail: ' + det.Id);
                        ZVP_Commission_Component_Details__c ccd = new ZVP_Commission_Component_Details__c();

                        ccd.ZVP_Commission_Component__r = new ZVP_Commission_Component__c(ZVP_Clone_Id_Key__c = parentKey);

                        ccd.ZVP_MarkUpDown_From_Percentage__c =  det.ZVP_MarkUpDown_From_Percentage__c;
                        ccd.ZVP_MarkUpDown_To_Percentage__c =   det.ZVP_MarkUpDown_To_Percentage__c;
                        ccd.ZVP_Aging_Days_From__c =   det.ZVP_Aging_Days_From__c;
                        ccd.ZVP_Aging_Days_To__c =   det.ZVP_Aging_Days_To__c;
                        ccd.ZVP_Commission_Percentage__c =  det.ZVP_Commission_Percentage__c;
                        ccd.ZVP_Discount_Promotion__c = det.ZVP_Discount_Promotion__c;

                        lstccd.add(ccd);
                    }

                }// Fran Lvl CC 
            } // All users

        }


        //end active plans
        if( endPlansList.size()>0){ 
            system.debug('update endPlansList');
            update endPlansList;
        }

        //insert new commission components
        if ( lstcc.size()> 0){
            system.debug('insert lstcc');
            insert lstcc;
        }

        //insert new commission component details
        if ( lstccd.size() > 0 ){    
            system.debug('insert lstccd');
            insert lstccd;
        }

    }


    



/*

    public static list<ZVP_Commission_Component__c> setPlanEndDate(list<ZVP_Commission_Component__c> compPlans, date endDate){
        
        if(endDate <> null){
            for(ZVP_Commission_Component__c cc : compPlans){
                cc.ZVP_End_Date__c = endDate;
            }
        }
        
        return compPlans;
    }
  */  
    
}