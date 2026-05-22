public with sharing class CaseChatterMentionService {
    
    // Test hook
    public static Boolean allowInTest = false;

    @InvocableMethod(label='Post Chatter With Mentions')
    public static void postChatter(List<Request> requests) {
               
        if (Test.isRunningTest() && !allowInTest) {
            return; // skip for all tests except CaseChatterMentionSerivceTest
        }
        
        for (Request req : requests) {
            if (req == null || req.recordId == null || String.isBlank(req.postBody)) {
                continue;
            }
            
            ConnectApi.FeedItemInput input = new ConnectApi.FeedItemInput();
            input.subjectId = String.valueOf(req.recordId);
            input.body = new ConnectApi.MessageBodyInput();
            
            List<ConnectApi.MessageSegmentInput> segments = new List<ConnectApi.MessageSegmentInput>();
            
            List<String> validMentionIds = new List<String>();
            if (req.mentionedIds != null) {
                for (String userIdText : req.mentionedIds) {
                    if (!String.isBlank(userIdText)) {
                        validMentionIds.add(userIdText.trim());
                    }
                }
            }
            
            // Add mentions first
            for (Integer i = 0; i < validMentionIds.size(); i++) {
                ConnectApi.MentionSegmentInput mentionSegment = new ConnectApi.MentionSegmentInput();
                mentionSegment.id = validMentionIds[i];
                segments.add(mentionSegment);
                
                // Add comma and space between mentions
                if (i < validMentionIds.size() - 1) {
                    ConnectApi.TextSegmentInput commaSegment = new ConnectApi.TextSegmentInput();
                    commaSegment.text = ', ';
                    segments.add(commaSegment);
                }
            }
            
            // Add separator only if mentions exist
            if (!validMentionIds.isEmpty()) {
                ConnectApi.TextSegmentInput dashSegment = new ConnectApi.TextSegmentInput();
                dashSegment.text = ' - ';
                segments.add(dashSegment);
            }
            
            // Add message text last
            ConnectApi.TextSegmentInput textSegment = new ConnectApi.TextSegmentInput();
            textSegment.text = req.postBody;
            segments.add(textSegment);
            
            input.body.messageSegments = segments;
            
            ConnectApi.ChatterFeeds.postFeedElement(
                null,
                input
            );
        }
        
    }

    public class Request {
        @InvocableVariable(required=true)
        public Id recordId;

        @InvocableVariable(required=true)
        public String postBody;

        @InvocableVariable
        public List<String> mentionedIds;
    }
}