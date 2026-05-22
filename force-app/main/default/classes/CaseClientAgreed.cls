/***************************************************************************
 * Name: CaseClientAgreed
 * Purpose: Process cases with type client agreed.  Called by case follow up actions process builder.
 * Change Log:
 * 12/2/2020	Elle Baird	Created
 * Notes:
 * Cannot use ConnectAPI while running in test therefore code coverage will be lower
 ***************************************************************************/
public with sharing class CaseClientAgreed {

    @InvocableMethod(label='Process Client Agreed Case' description='Pass caseID to at mention approvers')
    public static void processClientAgreedCase(List<Id> caseIdList){
       /*******************************************************************************************
         * Post chatter to quote approvers and set status to pending approval
        /******************************************************************************************/
        list<Case> casesUpdate = new list<Case>();
      
        casesUpdate = [SELECT Id, ZVP_Quote__r.OwnerId, ZVP_Quote__r.Owner.Name, ZVP_Quote__r.Name, ZVP_Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Regional_Sales_Associate__c, ZVP_Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Default_Owner__c , Type, Status,  Account.Name
                       FROM Case 
                       WHERE Id IN: caseIdList];
        
        for(case c : casesUpdate){
            //Skip if no RSA assigned to franchise (low risk)
            if(c.ZVP_Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Regional_Sales_Associate__c == null) continue;
                       
            //chatter approver and set status to pending approval

            //connectAPI doesn't work in tests
            if(!Test.isRunningTest()){
                system.debug('case feed section hit');
                //create case feed post
                ConnectApi.FeedItemInput feedItemInput = new ConnectApi.FeedItemInput();
                ConnectApi.MentionSegmentInput mentionSegmentInput = new ConnectApi.MentionSegmentInput();
                ConnectApi.MentionSegmentInput mentionSegmentInput2 = new ConnectApi.MentionSegmentInput();
                ConnectApi.MessageBodyInput messageBodyInput = new ConnectApi.MessageBodyInput();
                ConnectApi.TextSegmentInput textSegmentInput = new ConnectApi.TextSegmentInput();
                
                messageBodyInput.messageSegments = new List<ConnectApi.MessageSegmentInput>();
                
                mentionSegmentInput.id = c.ZVP_Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Regional_Sales_Associate__c; 
                messageBodyInput.messageSegments.add(mentionSegmentInput);
                
                textSegmentInput.text = ' ⚠️ ' + c.ZVP_Quote__r.Owner.Name + ' wants to use Client Agreed. Review the contract file(s) uploaded to the case, then reply to this email with APPROVE or REJECT for use on quote ' 
                    + c.ZVP_Quote__r.Name + ' for account ' + c.Account.Name ;
                messageBodyInput.messageSegments.add(textSegmentInput);
                
                
                feedItemInput.body = messageBodyInput;
                feedItemInput.feedElementType = ConnectApi.FeedElementType.FeedItem;
                feedItemInput.subjectId = c.Id;
                
                ConnectApi.FeedElement feedElement = ConnectApi.ChatterFeeds.postFeedElement(Network.getNetworkId(), feedItemInput);
            }
            //update status to pending Approval (can't do before otherwise post will set to working)
            c.Status = 'Pending Approval';
            
            
 
        }
        
        //update statuses
		update casesUpdate;
         
    }
    
}