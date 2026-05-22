@isTest
private class sfClsPostChatterCallTest {
	@TestSetup
    static void setup() {

        test.startTest();
		CollaborationGroup group1 = new CollaborationGroup(Name = 'Test1', CollaborationType = 'Private');
        insert group1;
        test.stopTest();

    }

	@isTest static void test_method_one() {
		test.startTest();
		List<sfClsPostChatterCall.ChatterPostReq> requests = new List<sfClsPostChatterCall.ChatterPostReq>();
		sfClsPostChatterCall.ChatterPostReq request = new sfClsPostChatterCall.ChatterPostReq();
		request.ChatterBody = 'Chatter Post Test1';
		request.RecordId = UserInfo.getUserId();
		request.mentionedIds = (String) UserInfo.getUserId();
		request.groupName = '';
		requests.add(request);
		sfClsPostChatterCall.CallChatterPostService(requests);
		test.stopTest();
	}
	@isTest static void test_method_groupPost() {
		CollaborationGroup group1 = [Select Id, Name from CollaborationGroup Limit 1];

		test.startTest();
		List<sfClsPostChatterCall.ChatterPostReq> requests = new List<sfClsPostChatterCall.ChatterPostReq>();
		sfClsPostChatterCall.ChatterPostReq request = new sfClsPostChatterCall.ChatterPostReq();
		request.ChatterBody = 'Chatter Post Test1';
		request.RecordId = UserInfo.getUserId();
		request.mentionedIds = (String) UserInfo.getUserId();
		request.groupName = group1.Name;
		requests.add(request);
		sfClsPostChatterCall.CallChatterPostService(requests);
		
		test.stopTest();
	}
}