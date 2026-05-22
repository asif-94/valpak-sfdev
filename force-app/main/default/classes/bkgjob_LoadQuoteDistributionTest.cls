@IsTest
private class     bkgjob_LoadQuoteDistributionTest {

 
    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();

        
        CPQ_TestUtils.testData testClpData = new  CPQ_TestUtils.testData('Clipper');

        testClpData.createClipperQuoteData('On-Page');
        //CPQ_TestUtils.createJobsWithNtas(testClpData.franchiseAccount, 10, date.today(), 200);

        Test.stopTest();
        testClpData.createNTAData(2);

    }
    @IsTest
    static void testLoadQtDist() {
        Map<String,Map<String,List<String>>> mapLineVerJobNTAs = new Map<String,Map<String,List<String>>>();
	
       // Id accountId = [select id from Account where Type != 'Franchise' limit 1]?.id;
        
       // SimpleQuoteController.createQuoteandBundleNow(accountId, accountId, 'I will Choose Later', null, null, 1, false, 0, 0, 1);
     
        Id quoteId = [SELECT Id FROM SBQQ__Quote__c LIMIT 1].Id;
      
        Test.startTest();

        system.debug('Prod Opt:' + [SELECT Id, Name,SBQQ__OptionalSKU__c,  SBQQ__OptionalSKU__r.ProductCode , 
                SBQQ__ConfiguredSKU__r.ProductCode, SBQQ__OptionalSKU__r.ZVP_Product_Group2__c
                FROM SBQQ__ProductOption__c ]);
        Set<String> setProdCodes = new Set<String>();
        setProdCodes.add('CL-HHP');

        Map<String,List<String>> VerNTAs = New Map<String,List<String>>();
        for ( ZVP_JobNTA__c jobNta :[SELECT Id, Name, ZVP_NTA_Desc__c
                from ZVP_JobNTA__c ]){
                    List<String> lstNta = new List<String>();
                    lstNta.add(jobNta.Id + ',');
                    VerNTAs.put('V1-' + jobNta.ZVP_NTA_Desc__c, lstNta);
                }
        mapLineVerJobNTAs.put('CL-HHP', VerNTAs);
        bkgjob_LoadQuoteDistribution batch = new bkgjob_LoadQuoteDistribution(quoteId, setProdCodes, false, mapLineVerJobNTAs);
        Database.executeBatch(batch, 1); 

        Test.stopTest();

    }
   
}