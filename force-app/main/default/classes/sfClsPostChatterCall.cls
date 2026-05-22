global without sharing class sfClsPostChatterCall {
//------------------------------------------------------------------------------
/*                          Class Document
1. Post to Chatter to Group or Object/User 
*/

/*                          Class History
SP151 - Post msg to Chatter  Group  w/o any Auth checks

*/
@InvocableMethod(label='Chatter Post Call')


  global static void CallChatterPostService(List<ChatterPostReq> requests) {


    for (ChatterPostReq request : requests) {
      if ( Util.getChatterGrpbyName(request.groupName) == null ) Continue;
         
      	ConnectApi.FeedItemInput feedItemInput = new ConnectApi.FeedItemInput();
        ConnectApi.MentionSegmentInput[] mentions = new ConnectApi.MentionSegmentInput[]{};
      	ConnectApi.MessageBodyInput messageBodyInput = new ConnectApi.MessageBodyInput();
      	ConnectApi.TextSegmentInput textSegmentInput = new ConnectApi.TextSegmentInput();
      
          messageBodyInput.messageSegments = new List<ConnectApi.MessageSegmentInput>();
          
        textSegmentInput.text = request.ChatterBody + '\n\n';
      messageBodyInput.messageSegments.add(textSegmentInput);
        
        
        if ( request.mentionedIds <> null ){
                system.debug('mentionIds: ' + request.mentionedIds);
              for ( string idkey: request.mentionedIds.split(',')){
                    system.debug('idkey: ' + idkey);
                    ConnectApi.MentionSegmentInput mentionSegmentInput = new ConnectApi.MentionSegmentInput();
                    mentionSegmentInput.id = (ID) idkey;
                    messageBodyInput.messageSegments.add(mentionSegmentInput);
              
            }
          }

      

      feedItemInput.body = messageBodyInput;  
      feedItemInput.feedElementType = ConnectApi.FeedElementType.FeedItem;
      feedItemInput.subjectId = Util.getChatterGrpbyName(request.groupName).id;
      if (!Test.isRunningTest()){
        ConnectApi.FeedElement feedElement = ConnectApi.ChatterFeeds.postFeedElement(Network.getNetworkId(), feedItemInput);
      }
 

    }   // All Req
    
  }
// Input Structure with Rest Service Call Parameters
  global class ChatterPostReq {
     @InvocableVariable(description='Record Id of Current Object' required=false)
     public Id RecordId;

     @InvocableVariable(description='Group Name' required=false)
     public String  groupName;

     @InvocableVariable(description='Mentioned Ids(Comma Seperated)' required=false)
     public String  mentionedIds;

      
    @InvocableVariable(label='PostBody'  description='Input Body String ' required=false)
    public String ChatterBody;
    

   }        // Call Request Structure


  class RestServiceCallException extends Exception {}
    
}