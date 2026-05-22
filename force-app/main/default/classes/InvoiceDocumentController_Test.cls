/**
 * Created by pmelech on 11/8/2019.
 * 
 */
@IsTest
public with sharing class InvoiceDocumentController_Test {
 
    @TestSetup
    static void setup() {
        test.startTest();

        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
        testData.SetBillToContact();
        CPQ_TestUtils.createChargentOrder(testData.account, testData.chargentGateway, testData.contact);
        testData.createQuoteData();
        testData.createNTAData(2);
        testData.createNtaSelectionsForQuote();
        test.stopTest();
        
        testData.manuallyCreateOrder();
        testData.activateOrder();

        testData.manuallyCreateInvoice();

        System.debug('testData: ' + JSON.serialize(testData));


    }

    static testMethod void Test1(){
        blng__Invoice__c invoice = [SELECT Id FROM blng__Invoice__c LIMIT 1];
        invoice.ZVP_Mass_Action_Process__c = 'Email';
        update invoice;

        test.startTest();

        InvoiceDocumentController target = new InvoiceDocumentController(new Set<Id> {invoice.Id});
        blng__Invoice__c inv = target.Invoices[0];
        List<InvoiceDocumentController.InvoiceLineWrapper> wrappers = target.InvoiceLineWrappersByInvoiceId.get(inv.Id);
        Decimal val1 = wrappers[0].RolledUpSubTotal;
        Decimal val2 = wrappers[0].RolledUpTotal;
        Decimal val8 = wrappers[0].RolledUpTax;
        Boolean val3 = wrappers[0].HasChildLines;
        String val4 = wrappers[0].StartDateDisplay;
        String val5 = target.CurrentDate;
        Boolean val6 = target.displayWatermark;

        Boolean val7 = wrappers[0].isPrint;
        Boolean sb = wrappers[0].IsSurcharge;
        Boolean sd =    wrappers[0].ShowAsDistribution;
        

        test.stopTest();

    }
    
        static testMethod void Test2(){

        test.startTest();
		//initialize empty controller
        InvoiceDocumentController target = new InvoiceDocumentController();
        
        test.stopTest();

    }
    static testMethod void Test3(){

        test.startTest();
		//initialize empty controller

        List<DistributionDisplayController.VersionWrapper> Versions = new List<DistributionDisplayController.VersionWrapper>();
        for(ZVP_Distribution_Version__c version : [
            select Id, Name  , ZVP_Pending_Short_Name__c, 
                (select Id, Name, ZVP_JOBNTA__r.Name,
                ZVP_JOBNTA__r.ZVP_Job__r.Name,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_MailDate__c
                from Job_NTA_Selections__r)  from ZVP_Distribution_Version__c ]){
            Versions.add(new DistributionDisplayController.VersionWrapper(version, version.Job_NTA_Selections__r, true));
        }

        test.stopTest();

    } 

}