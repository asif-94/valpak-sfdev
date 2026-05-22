@IsTest
public class FeedCommentTriggerHandlerTest {
	@TestSetup
    static void setup() {
        //create feed item on case
        
        // This code runs as the system user
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        Account a = testData.account;
        Id recordtype = [SELECT Id FROM RecordType WHERE sobjecttype = 'Case' AND developername = 'ZVP_Franchise_Operations'][0].Id;
        //create case      
        case c = new case();
        c.AccountId = a.Id;
        c.subject = 'Test Case';
        c.RecordTypeid = recordtype;
        c.status = 'Pending Rep Action';
        c.ZVP_Requestor_User__c =  UserInfo.getUserId();
        insert c;
        system.debug('New case Id: ' + c.Id);
        
        FeedItem fi = new FeedItem();
        fi.parentId = c.Id;
        fi.body = 'Test message';
        insert fi;
        system.debug('New feed item id: ' + fi.Id);
    }
    
    @IsTest
    static void test_insertNewFeedComment() {
        Id caseId = [SELECT Id FROM Case WHERE subject = 'Test Case'][0].Id;
        Id feedItemId = [SELECT Id FROM FeedItem WHERE parentId =: caseId][0].Id;

        FeedComment fm = new FeedComment();
        fm.CommentBody = 'Test reply';
        fm.FeedItemId = feedItemId;
        insert fm;
        
        case c = [SELECT Id, Status FROM Case WHERE Id =: caseId][0];
        system.assertEquals('Working', c.Status);
    }
}