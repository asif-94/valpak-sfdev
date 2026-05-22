/**
 * Created by akantipu on 6/18/2020.
 */

public with sharing class AssignCasesUsingAssignmentRules {

    @InvocableMethod
    public static void CaseAssign(List<Id> CaseIds)
    {

        AssignmentRule AR = new AssignmentRule();
        AR = [select id from AssignmentRule where SobjectType = 'Case' and Active = true limit 1];

        Database.DMLOptions dmlOpts = new Database.DMLOptions();
        dmlOpts.assignmentRuleHeader.assignmentRuleId= AR.id;
           

        //Database.DMLOptions dmo = new Database.DMLOptions();
        //dmo.assignmentRuleHeader.useDefaultRule = true;
        LIst<Case> lstCase = [select id from Case where id in :CaseIds];
        for ( Case cs: lstCase)
            cs.setOptions(dmlOpts);
        system.debug('Assign Cases Using Assignment Rules:' + lstCase);
        update lstCase;
    }

}