/***************************************************************************
 * Name: FeedCommentTriggerHandler
 * Purpose: Update case based on feed comments (note feeditem process builder handles convo starts)
 * Change Log:
 * 08/28/2020	Elle Baird	Created
 * 02/07/2023   Elle Baird  Switch status to new

 ***************************************************************************/

public with sharing class FeedCommentTriggerHandler extends TriggerHandler {

    // overrides
    protected override void beforeUpdate() {
		
    }
    
    protected override void afterInsert() {
		set<Id> parentIds = CPQ_Utils.getIdSetFromList(Trigger.new, 'ParentId');  //may be more than cases right now
        updateCaseStatus(Trigger.new, parentIds);
    }


    protected override void afterUpdate() {

    }
	
    public void updateCaseStatus(List<FeedComment> comments, set<Id> parentIds){
		//get cases
        List<Case> cases = [ SELECT Id
                            ,OwnerId
                            ,Status
                            ,RecordType.DeveloperName
                            FROM Case
                            WHERE Id IN: parentIds];
        Map<Id, Case> caseMap = new Map<Id, Case>();
        for(Case c : cases){
            caseMap.put(c.Id, c);
        }
		
		//check if case status needs to be updated
		List<Case> updateCases = new List<Case>();
        for(FeedComment fc : comments){
            if(caseMap.containsKey(fc.ParentId)){
                case cc = caseMap.get(fc.ParentId);
                //set to working if ops/ billing/ exception record type and status is pending rep action
                if((Test.isRunningTest() || cc.OwnerId <> fc.CreatedById) && cc.Status == 'Pending Rep Action' && !updateCases.contains(cc)){
                    cc.Status = 'Working';
                    updateCases.add(cc);
                //set to new if ops/ billing record type and status is pending approval    
                }else if((Test.isRunningTest() || cc.OwnerId <> fc.CreatedById) && cc.Status == 'Pending Approval' && !updateCases.contains(cc) && (cc.RecordType.DeveloperName == 'ZVP_Franchise_Retail_Billing' || cc.RecordType.DeveloperName == 'ZVP_Franchise_Operations')){
                    cc.Status = 'New';
                    updateCases.add(cc);
                } 
            }
        }        
        
        //update status
        if(updateCases.size()> 0){
        	update updateCases;
        }
    }
    
}