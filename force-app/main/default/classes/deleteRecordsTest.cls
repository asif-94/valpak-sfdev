@IsTest
public class deleteRecordsTest {

    @IsTest
    static void testBehavior(){
        List<string> accounts = new list<string>();
        List<List<string>> forPassing = new List<List<string>>();
        Account franchise = CPQ_TestUtils.createFranchiseAccount();
        Account account = CPQ_TestUtils.createAccount(franchise);
        system.debug('account id to delete: ' + account.id);
        accounts.add(String.valueOf(account.id));
        forPassing.add(accounts);
        deleteRecords.deleteRecordsFromStringList(forPassing);
        List<account> postDelAcct = [SELECT Id FROM Account WHERE Id =: account.Id];
        system.assert(postDelAcct.size() == 0);
    }
}