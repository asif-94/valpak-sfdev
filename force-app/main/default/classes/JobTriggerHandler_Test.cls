/**
 * Created by akantipu on 6/1/2020.
 */
@IsTest
private class JobTriggerHandler_Test {
@TestSetup
static void setup() {
    Test.startTest();

    QuoteLineTriggerHandler.SaveFromDistribution = true;

    CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

    testData.createQuoteData();
    testData.createNTAData(2);
    testData.createNtaSelectionsForQuote();


    testData.manuallyCreateOrder();
    testData.activateOrder();


    // force contract creation
    testData.order.SBQQ__Contracted__c = false;
    update testData.order;
    testData.order.SBQQ__Contracted__c = true;
    update testData.order;


    Test.stopTest();
}

@IsTest
static void testMDChange() {
    List<zvp_job__c> jobs = [select Id, ZVP_MailDate__c
                    from zvp_job__c limit 1];
    for ( zvp_job__c j: jobs){
        j.ZVP_MailDate__c = j.ZVP_MailDate__c.addDays(1);
    }
    update jobs;


}
@IsTest
static void testMDChangeContEmail() {
    // Create a Contract and Subscription
    List<zvp_job__c> jobs = [select Id, ZVP_MailDate__c
                    from zvp_job__c limit 1];
    for ( zvp_job__c j: jobs){
        j.ZVP_MailDate__c = j.ZVP_MailDate__c.addDays(2);
    }
    update jobs;


}
    @IsTest
    static void testbatchDist() {
        List<SBQQ__QuoteLine__c> lstql = [ select id, SBQQ__Quote__c , ZVP_Sales_Line_Header__c
                        from SBQQ__QuoteLine__c];
        Set<ID> qtIds = CPQ_Utils.getIdSetFromList(lstql,'SBQQ__Quote__c');
        Set<ID> slhIds = CPQ_Utils.getIdSetFromList(lstql,'ZVP_Sales_Line_Header__c');
        BatchUpdate_Quotes_Distribution bProcess = new BatchUpdate_Quotes_Distribution('Change Mail Date(s)',
                qtIds, slhIds);
        Database.executeBatch(bProcess,1);

    }

}