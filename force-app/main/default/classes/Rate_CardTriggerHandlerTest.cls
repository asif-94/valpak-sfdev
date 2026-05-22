@isTest
public class Rate_CardTriggerHandlerTest {

    @TestSetup
    static void setup() {

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        Test.startTest();

        List<Product2> lstProd = [ select id, Name from Product2 ];
        Account Fran = [select id, Name from Account WHERE type = 'Franchise' Limit 1];
        List<ZVP_Rate_Card__c> lstrcs = New List<ZVP_Rate_Card__c>();
        Integer index = 0;
        for ( Product2 p: lstProd){
            lstrcs.add( new ZVP_Rate_Card__c( Name = 'RC-' + index++ , ZVP_Franchise_Account__c = fran.id,
                            ZVP_Product__c = p.id, ZVP_Discount_Promo__c = 'Standard', 
                            ZVP_From_Quantity__c = 1, ZVP_To_Quantity__c = 100,
                            ZVP_From_Frequency__c = 1, ZVP_To_Frequency__c = 1,
                            ZVP_Start_Date__c = system.today().addDays(-100), ZVP_End_Date__c = Date.valueOf('2099-12-31'),
                            ZVP_Rate__c = 225 )   );

        }

        insert lstrcs;
        Test.stopTest();
    }

    @IsTest
    public static void testRateCardNew() {
        Test.startTest();

        // Add New Rates from Next month Onwards
        List<Product2> lstProd = [ select id, Name from Product2 ];
        Account Fran = [select id, Name from Account WHERE type = 'Franchise' Limit 1];
        List<ZVP_Rate_Card__c> lstrcs = New List<ZVP_Rate_Card__c>();
        Integer index = 0;
        for ( Product2 p: lstProd){
            lstrcs.add( new ZVP_Rate_Card__c( Name = 'RCN-' + index++ , ZVP_Franchise_Account__c = fran.id,
                            ZVP_Product__c = p.id, ZVP_Discount_Promo__c = 'Standard', 
                            ZVP_From_Quantity__c = 1, ZVP_To_Quantity__c = 1000,
                            ZVP_From_Frequency__c = 1, ZVP_To_Frequency__c = 3,
                            ZVP_Start_Date__c = system.today(), ZVP_End_Date__c = Date.valueOf('2099-12-31'),
                            ZVP_Rate__c = 333 )   );

        }

        insert lstrcs;

        Test.stopTest();

    }
}