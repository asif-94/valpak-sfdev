@IsTest
public class CaseChatterMentionServiceTest {

    private static Account getClientAccount() {
        return [
            SELECT Id
            FROM Account
            WHERE Type = 'Client' and ZVP_Account_Status__c = 'Active Business'
            LIMIT 1
        ];
    }
    

    private static Case createTestCase(String caseType, String subjectText) {
        CaseChatterMentionService.allowInTest = true;
        Account client = getClientAccount();

        Case c = new Case();
        c.Subject = subjectText;
        c.Description = 'Desc';
        c.Type = caseType;
        c.AccountId = client.Id;
        c.RecordTypeId = Util.getRecordType('ZVP_Franchise_Operations');
        c.ZVP_Requestor_User__c = UserInfo.getUserId();
        insert c;

        return c;
    }

    @IsTest(SeeAllData=true)
    static void testPostChatter_WithMention() {
        CaseChatterMentionService.allowInTest = true;
        Case c = createTestCase('Deal Issues', 'Test Chatter Mention');

        CaseChatterMentionService.Request req = new CaseChatterMentionService.Request();
        req.recordId = c.Id;
        req.postBody = 'CCO Deal Issue: Please see case Details.';
        req.mentionedIds = new List<String>{ UserInfo.getUserId() };

        Test.startTest();
        CaseChatterMentionService.postChatter(
            new List<CaseChatterMentionService.Request>{ req }
        );
        Test.stopTest();
    }

    @IsTest(SeeAllData=true)
    static void testPostChatter_WithoutMention() {
        CaseChatterMentionService.allowInTest = true;
        Case c = createTestCase('Deal Issues', 'Test Chatter No Mention');

        CaseChatterMentionService.Request req = new CaseChatterMentionService.Request();
        req.recordId = c.Id;
        req.postBody = 'Simple chatter test message';
        req.mentionedIds = null;

        Test.startTest();
        CaseChatterMentionService.postChatter(
            new List<CaseChatterMentionService.Request>{ req }
        );
        Test.stopTest();
    }

    @IsTest(SeeAllData=true)
    static void testPostChatter_BlankBodyAndNullRecordId() {
        CaseChatterMentionService.allowInTest = true;
        Case c = createTestCase('Deal Issues', 'Test Invalid Request');

        CaseChatterMentionService.Request req1 = new CaseChatterMentionService.Request();
        req1.recordId = null;
        req1.postBody = 'Should not post';
        req1.mentionedIds = new List<String>{ UserInfo.getUserId() };

        CaseChatterMentionService.Request req2 = new CaseChatterMentionService.Request();
        req2.recordId = c.Id;
        req2.postBody = '';
        req2.mentionedIds = new List<String>{ UserInfo.getUserId() };

        CaseChatterMentionService.Request req3 = new CaseChatterMentionService.Request();
        req3.recordId = c.Id;
        req3.postBody = 'Message with blank mention ids';
        req3.mentionedIds = new List<String>{ '', '   ', UserInfo.getUserId() };

        Test.startTest();
        CaseChatterMentionService.postChatter(
            new List<CaseChatterMentionService.Request>{ req1, req2, req3 }
        );
        Test.stopTest();
    }
}