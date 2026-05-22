@IsTest
public with sharing class bkgjobBatchArchiveDataTest {
    @TestSetup
    static void setup() {
        Test.startTest();

            Task t = New Task();
            t.Subject  = 'Test Archive';
            t.type = 'Other';
            insert t;

        Test.stopTest();
    }
    @IsTest
    public static void testSchSelf() {
        Test.startTest();

        Database.executeBatch(new bkgjobBatchArchiveData('Select Id from Task'), 1);

        Test.stopTest();
    }

}