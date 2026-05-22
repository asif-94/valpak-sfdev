/**
 * Created by akantipu on 6/29/2020. 
 */
@IsTest
private class SalesBoardCtrl_Test {
    @TestSetup
    static void setup() {
        
        Test.startTest();
        QuoteLineTriggerHandler.SaveFromDistribution = true;

        CPQ_TestUtils.TestData testData = new CPQ_TestUtils.TestData();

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
    static void testgetJobs() {
        Account f = [select Id, Name from Account where type = 'Franchise'];
        List<SalesBoardCtrl.jobsList> jobs = SalesBoardCtrl.getjobs(f.id,null);

    }

    @IsTest
    static void testgetworkingSales() {
        ZVP_Job__c j = [select Id, Name from ZVP_Job__c Limit 1];
        List<SalesBoardCtrl.cpqSale> acts = SalesBoardCtrl.getSales(j.id,null, 'in Progress','All');
    }

    @IsTest
    static void testgetAcceptedSales() {
        ZVP_Job__c j = [select Id, Name from ZVP_Job__c Limit 1];
        List<SalesBoardCtrl.acceptedSale> acts = SalesBoardCtrl.getacceptedSales(j.id, null ,'All');
        system.debug('acts:' + JSON.serialize(acts));

    }
    @IsTest
    static void testgetpipeline() {
        ZVP_Job__c j = [select Id, Name from ZVP_Job__c Limit 1];
        List<Opportunity> pips = SalesBoardCtrl.getinPipeline(j.Id, null,'All');
        system.debug('pips:' + JSON.serialize(pips));

    }
    @IsTest
    static void testgetPotential() {
        ZVP_Job__c j = [select Id, Name from ZVP_Job__c Limit 1];
        List<SalesBoardCtrl.acceptedSale> pots = SalesBoardCtrl.getPotentialSales(j.id, null,'All');
        system.debug('pots:' + JSON.serialize(pots));

    }

    @IsTest
    static void testgeneral() {
       // ZVP_Job__c j = [select Id, Name from ZVP_Job__c Limit 1];
        SalesBoardCtrl.acceptedSale sale = new SalesBoardCtrl.acceptedSale();
        sale.index = 0;
        sale.accountName = 'Test';
        }
@IsTest
    static void testgetVpoOrders() {
        Account a = [select Id, Name from Account where Type = 'Client' Limit 1];
        Order__c o1 = new Order__c();
        o1.ZVP_Account__c = a.id;
        o1.ZVP_Print_Account__c = a.id;
        o1.ZVP_Product__c = 'CP44';
        o1.ZVP_Earliest_Delivery_Date__c = System.today();
        o1.ZVP_Order_Class__c = 'VI';
        insert o1;

        List<Order__c> vpoOrds = SalesBoardCtrl.getvpoOrders(a.id, System.today(),
                        System.today(), 'CP44');


        }
        @IsTest
        static void testgetSLHVpoOrders() {
            ZVP_Job__c j = [select Id, Name from ZVP_Job__c Limit 1];
            Account a = [select Id, Name from Account where Type = 'Client' Limit 1];
            Order__c o1 = new Order__c();
            o1.ZVP_Account__c = a.id;
            o1.ZVP_Print_Account__c = a.id;
            o1.ZVP_Product__c = 'CP44';
            o1.ZVP_Earliest_Delivery_Date__c = System.today();
            o1.ZVP_Order_Class__c = 'VI';
            insert o1;
    
            List<SalesBoardCtrl.vpoOrder> vpoOrders = SalesBoardCtrl.getSLHvpoOrders(j.id, null, 'All');
    
            }
    
    
    
}