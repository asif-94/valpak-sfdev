@IsTest
public with sharing class LifeEventZipsControllerTest {
    @TestSetup
    static void setup() {
        
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        ZVP_Zip_Code__c zip = new ZVP_Zip_Code__c();
        zip.Name = '11111';
        zip.ZVP_CBSA__c = 'Springfield, MA';
        zip.ZVP_City__c = 'CHESTER';
        zip.ZVP_County_Name__c = 'WORCESTER';
        zip.ZVP_State__c = 'FL';
        zip.ZVP_DMA_Name__c = 'Springfield-Holyoke, MA';
        zip.ZVP_Franchise__c = testData.franchiseAccount.Id;
        insert zip;

        system.debug('zip Id: ' + zip.Id);
    }


    @IsTest
    static void testDma() {
        List<sObject> lst = LifeEventZipsController.getDmaOptions();
        system.assertEquals(1, lst.size());
    }
    
    @IsTest
    static void testState() {
        List<sObject> lst = LifeEventZipsController.getStateOptions();
        system.assertEquals(1, lst.size());
    }
    
    @IsTest
    static void testFranchise() {
        List<LifeEventZipsController.Franchise> lst = LifeEventZipsController.getFranchiseOptions();
        system.assertEquals(1, lst.size());
    }
    
    @IsTest
    static void testCbsa() {
        List<sObject> lst = LifeEventZipsController.getCbsaOptions();
        system.assertEquals(1, lst.size());
    }

    @IsTest
    static void testCity() {
        List<String> stateList = new List<String>();
        stateList.add('FL');
        List<sObject> lst = LifeEventZipsController.getCityOptions(stateList);
        system.assertEquals(1, lst.size());
    }

    @IsTest
    static void testCounty() {
        List<String> stateList = new List<String>();
        stateList.add('FL');
        List<sObject> lst = LifeEventZipsController.getCountyOptions(stateList);
        system.assertEquals(1, lst.size());
    }
    
    @IsTest
    static void testgetUpdateDate() {
        LifeEventZipsController.getUpdateDate();
    }
}