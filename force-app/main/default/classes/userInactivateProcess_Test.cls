/**
 * Created by akantipu on 4/14/2020.
 */

@IsTest
private class userInactivateProcess_Test {
    @IsTest
    static void testInactiveUser() {
        List<Id> uids = new List<Id>();
        uids.add(UserInfo.getUserId());
        userInactivateProcess.userInactivateProcess(uids);
    }
}