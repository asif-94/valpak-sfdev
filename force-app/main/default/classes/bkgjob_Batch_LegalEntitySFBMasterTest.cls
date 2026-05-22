@IsTest 
public with sharing class bkgjob_Batch_LegalEntitySFBMasterTest {
    
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        Account testFran = testData.franchiseAccount;
        testFran.ZVP_Franchise_Status__c = 'Owned & Operated';
        testFran.AccountNumber = '3873';
        update testFran;
        
        system.debug('testFran: ' + testFran.Id + ' ' + testFran.ZVP_Franchise_Status__c);
        
        //update legal entity name to 3873 and set franchise
        blng__LegalEntity__c le = [SELECT Id, Name, ZVP_Franchise__r.Name, ZVP_Franchise__c, ZVP_Franchise__r.ZVP_Franchise_Status__c FROM blng__LegalEntity__c LIMIT 1];
        le.Name = '3873';
        le.ZVP_Franchise__c = testFran.Id;
        update le; 
        
        blng__FinanceBook__c finBook = new blng__FinanceBook__c(
            	Name = 'Valpak Clipp (3873) Accounting - Fiscal',
                blng__PeriodType__c = 'Accounting',
                blng__FinancePeriodDuration__c = 'Custom',
                blng__Active__c = True
            );
       	insert finBook;
        
        blng__FinanceBook__c finBook2 = new blng__FinanceBook__c(
            	Name = 'Valpak Clipp (3873) Revenue - Fiscal',
                blng__PeriodType__c = 'Revenue',
                blng__FinancePeriodDuration__c = 'Custom',
                blng__Active__c = True
            );
       	insert finBook2;
        
        blng__FinancePeriod__c finPer = new blng__FinancePeriod__c(
            	Name = 'Finance Period',
                blng__FinanceBook__c = finBook2.Id,
                blng__PeriodStartDate__c = Date.today(),
                blng__PeriodEndDate__c = Date.newInstance(3000,12,31),
                blng__PeriodStatus__c = 'Open',
                blng__LegalEntity__c = le.Id
            );
            insert finPer;
        

    }

    @IsTest
    static void test_execute() {
	
        //testing
        list<blng__LegalEntity__c> leList = [SELECT Name, ZVP_Franchise__r.AccountNumber, ZVP_Franchise__r.Name, ZVP_Franchise__c, ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c 
                FROM blng__LegalEntity__c  
                WHERE ZVP_Franchise__r.ZVP_Franchise_Status__c = 'Owned & Operated' 
                AND ZVP_Franchise__r.ZVP_Primary_Franchise__c = null];
	
        system.debug('le size: ' + leList.size());
        for(blng__LegalEntity__c le : leList){
            System.debug('Legal Entity: ' + le.Name + ' Franchise: ' + le.ZVP_Franchise__r.Name);
        }
        
        Test.startTest();
        Database.executeBatch(new bkgjob_Batch_LegalEntitySFBMasterData(), 1);
        Test.stopTest();    
    }


}