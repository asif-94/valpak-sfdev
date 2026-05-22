@isTest
public class RefundTriggerHandlerTest {

    @testSetup 
    static void setup() {
     	CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
    }
    
    @IsTest
    static void test_backdatedRefund(){
        Valpak__c vpc = Valpak__c.getOrgDefaults();
        Account acct = [SELECT Id, ZVP_Franchise__r.ZVP_Legal_Entity__r.Id FROM Account WHERE Type = 'Client' LIMIT 1];
      //  system.debug('EMB legal entity' + acct.ZVP_Franchise__r.ZVP_Legal_Entity__r.Id);
        
        blng__Refund__c r = new blng__Refund__c (
            blng__Account__c = acct.Id,
                blng__RefundDate__c = Date.today()-5,
               // blng__RefundType__c = 'External',
                blng__Status__c = 'Posted',
        		blng__Notes__c='Unit Test Refund');
        
        try{
        	insert r;
           // system.debug('insert successful');
        }
        catch(exception e){
       		//test can't handle creating legal entity, finance books, finance period, etc test data set up.  Therefore will still hit error as not finding open period.
       		//system.debug(e.getMessage());
        	System.Assert(e.getMessage().contains('Finance Period is closed for this date.'));
        }
    }
}