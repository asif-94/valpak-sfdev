/***************************************************************************
 * Name: CasePostalIncrease
 * Purpose: Process cases with type postal increase.  Called by case follow up actions process builder.
 * Change Log:
 * 11/11/22	Elle Baird	Created
 * Notes:
 * Cannot use ConnectAPI while running in test therefore code coverage will be lower
 ***************************************************************************/
public class CasePostalIncrease {

    @InvocableMethod(label='Process Postal Increase Case' description='Pass caseID to at mention regional leader')
    public static void processPostalIncreaseCase(List<Id> caseIdList){
       /*******************************************************************************************
         * Post chatter to regional leader and set status to pending approval
        /******************************************************************************************/
        list<Case> casesUpdate = new list<Case>();
        Id approver;
            
        casesUpdate = [SELECT Id, Account.ZVP_Franchise__r.ZVP_Regional_Leader__c, Account.Owner.Name,
                       Type, Status, Account.Name, ZVP_Contract__r.ContractNumber
                       FROM Case 
                       WHERE Id IN: caseIdList];
        
        for(case c : casesUpdate){
            //get assigned approvers
            approver = c.Account.ZVP_Franchise__r.ZVP_Regional_Leader__c;
            system.debug('regional leader: ' + approver);            
            //chatter approver and set status to pending approval
            if(approver <> null){
                //connectAPI doesn't work in tests
                if(!Test.isRunningTest()){
                    system.debug('case feed section hit');
                    //create case feed post
                    ConnectApi.FeedItemInput feedItemInput = new ConnectApi.FeedItemInput();
                    ConnectApi.MentionSegmentInput mentionSegmentInput = new ConnectApi.MentionSegmentInput();
                    ConnectApi.MessageBodyInput messageBodyInput = new ConnectApi.MessageBodyInput();
                    ConnectApi.TextSegmentInput textSegmentInput = new ConnectApi.TextSegmentInput();
                    
                    messageBodyInput.messageSegments = new List<ConnectApi.MessageSegmentInput>();
                    mentionSegmentInput.id = approver; 
                    messageBodyInput.messageSegments.add(mentionSegmentInput);
                   
                    
                    textSegmentInput.text = ' ⚠️ ' + c.Account.Owner.Name + ' wants to adjust postal increase. Review the case, then reply to this email/ comment with APPROVE or REJECT for use on contract ' 
                        + c.ZVP_Contract__r.ContractNumber + ' for account ' + c.Account.Name ;
                    messageBodyInput.messageSegments.add(textSegmentInput);
                    
                    
                    feedItemInput.body = messageBodyInput;
                    feedItemInput.feedElementType = ConnectApi.FeedElementType.FeedItem;
                    feedItemInput.subjectId = c.Id;
                    
                    ConnectApi.FeedElement feedElement = ConnectApi.ChatterFeeds.postFeedElement(Network.getNetworkId(), feedItemInput);
                }
                //update status to pending Approval (can't do before otherwise post will set to working)
                c.Status = 'Pending Approval';
             
            }
 
        }
        
        //update statuses
		update casesUpdate;
         
    }
    
}