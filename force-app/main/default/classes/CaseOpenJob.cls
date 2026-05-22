/***************************************************************************
 * Name: CaseOpenJob
 * Purpose: Process cases with type open job.  Called by case follow up actions process builder.
 * Change Log:
 * 5/2/2023	Elle Baird	Created
 * Notes:
 * Cannot use ConnectAPI while running in test therefore code coverage will be lower
 ***************************************************************************/
public with sharing class CaseOpenJob {

    @InvocableMethod(label='Process Open Job Case' description='Pass caseID to at mention approvers')
    public static void processOpenJobCase(List<Id> caseIdList){
       /*******************************************************************************************
         * Post chatter to GM and set status to pending approval
        /******************************************************************************************/
        system.debug('Process Open Job Case called');
        list<Case> casesUpdate = new list<Case>();

            
        casesUpdate = [SELECT Id, Type, Status, ZVP_Requestor_Name__c, Account.Name, Account.ZVP_Franchise__r.ZVP_Regional_Leader__c, Account.ZVP_Franchise__r.Name
                       FROM Case 
                       WHERE Id IN: caseIdList];
        
        for(case c : casesUpdate){
            //chatter GM and set status to pending approval
            if(c.Account.ZVP_Franchise__r.ZVP_Regional_Leader__c <> null){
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
                    
                    mentionSegmentInput.id = c.Account.ZVP_Franchise__r.ZVP_Regional_Leader__c; 
                    messageBodyInput.messageSegments.add(mentionSegmentInput);
                    
                    textSegmentInput.text = ' ⚠️ ' + c.ZVP_Requestor_Name__c + ' wants to open job for market ' 
                        + c.Account.ZVP_Franchise__r.Name + '. Review and reply to this email with APPROVE or REJECT for use with account ' + c.Account.Name ;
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