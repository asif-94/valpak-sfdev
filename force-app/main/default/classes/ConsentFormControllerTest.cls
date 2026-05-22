@IsTest
public class ConsentFormControllerTest {
//75% coverage
//https://developer.salesforce.com/docs/atlas.en-us.pages.meta/pages/pages_controller_error_handling.htm
//

    @TestSetup
    static void setup() {
		CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();
		testData.createChargentData();
        
		//account control - will need to update payment consent setting field
		ZVP_Account_Control__c ac = testData.accountControl;
        ac.ZVP_Payment_Consent_Start_Date__c = system.today();
        ac.ZVP_Franchise_Payment_Request_Notes__c = 'Welcome';
        ac.ZVP_Payment_Consent_Template__c = 'ZVP_Payment_Consent_wo_AutoPay';
        update ac;

        //chargent orders - will need to add nickname and token
        ChargentOrders__ChargentOrder__c co = testData.chargentOrder;
		co.ZVP_Payment_Method_Nickname__c = 'Unlimited Black';
        co.ChargentOrders__Tokenization__c = 'zzzzzzz';
        co.ZVP_Active_Payment_Method__c = TRUE;
        co.ChargentOrders__Billing_Address__c = '123 Sesame';
        co.ChargentOrders__Billing_City__c = 'Largo'; 
        co.ChargentOrders__Billing_State__c = 'FL';
        co.ChargentOrders__Billing_Zip_Postal__c = '33773';  
        update co;
    }

	@IsTest
    static void test_testNavigation() {
		ChargentOrders__Payment_Request__c pr = [SELECT Id, ZVP_req__c FROM ChargentOrders__Payment_Request__c LIMIT 1];
        String fakeReq = pr.ZVP_req__c;
       // system.debug('EMB test req: ' + fakeReq);
        
        Test.startTest();
        	PageReference pageRef = Page.ConsentForm_ChooseMethod;
        	Test.setCurrentPage(pageRef);
        	ConsentFormController controller = new ConsentFormController();
        	String nextPage = controller.methodLoad().getUrl();
        	//system.debug('EMB nextpage: ' + nextPage);	
        
            // Verify that page fails without parameters
            System.assertEquals('/apex/consentform_expired', nextPage); 
     
            // Add parameters to page URL
            ApexPages.currentPage().getParameters().put('req', fakeReq);
        	string url = ApexPages.currentPage().getUrl();	
        	//system.debug('EMB test url: ' + url);  	
        
            // Instantiate a new controller with all parameters in the page
            controller = new ConsentFormController(); 
        	
        	controller.getStep1();
       		controller.getAvailablePaymentMethodsPicklist(); 
        	controller.getTermsText(); 
        	controller.getAvailablePaymentMethodsPicklist(); 
			controller.getSelectedPaymentMethod();	
        	controller.getStep2();
        	controller.paymentNickname = 'llc';
        	controller.OrderPaymentNickname();
        	controller.getBillingAddress(); 
        //	controller.getStep3();
            nextPage = controller.getStep4().getUrl();
    
            // Verify that the success page displays
            System.assertEquals('/apex/consentform_success', nextPage);
        
            ZVP_Payment_Consent__c[] consent = [select id, ZVP_Gateway_Type__c from ZVP_Payment_Consent__c where ZVP_Effective_Start_Date__c =: system.today()];
            System.assertEquals('Credit Card', consent[0].ZVP_Gateway_Type__c); 
			        
        //fail
        	controller.result = 'Fail';
        	controller.failLoad();
        Test.stopTest();
    }  

    
    	@IsTest
    static void test_testNew() {
		ChargentOrders__Payment_Request__c pr = [SELECT Id, ZVP_req__c FROM ChargentOrders__Payment_Request__c LIMIT 1];
        String fakeReq = pr.ZVP_req__c;
       // system.debug('EMB test req: ' + fakeReq);
        
        Test.startTest();
        	PageReference pageRef = Page.ConsentForm_ChooseMethod;
        	Test.setCurrentPage(pageRef);
        	ConsentFormController controller = new ConsentFormController();
        	String nextPage = controller.methodLoad().getUrl();
        	//system.debug('EMB nextpage: ' + nextPage);	
        
            // Verify that page fails without parameters
            System.assertEquals('/apex/consentform_expired', nextPage); 
     
            // Add parameters to page URL
            ApexPages.currentPage().getParameters().put('req', fakeReq);
        	string url = ApexPages.currentPage().getUrl();	
        	//system.debug('EMB test url: ' + url);  	
        
            // Instantiate a new controller with all parameters in the page
            controller = new ConsentFormController(); 
        	//run as new
        	controller.runTestAsNew = true;
        	controller.getOrder();
        
        	controller.getStep1();
       		controller.getAvailablePaymentMethodsPicklist(); 
        	controller.getTermsText(); 
        	controller.getAvailablePaymentMethodsPicklist(); 
			controller.getSelectedPaymentMethod();	
        	controller.getStep2();
        	controller.paymentNickname = 'llc';
        	controller.OrderPaymentNickname();
        	controller.getBillingAddress(); 
        //	controller.getStep3();
            nextPage = controller.getStep4().getUrl();
    
            // Verify that the success page displays
            System.assertEquals('/apex/consentform_success', nextPage);
        
            ZVP_Payment_Consent__c[] consent = [select id, ZVP_Gateway_Type__c from ZVP_Payment_Consent__c where ZVP_Effective_Start_Date__c =: system.today()];
            System.assertEquals('Credit Card', consent[0].ZVP_Gateway_Type__c); 
			
    
      

        Test.stopTest();
    }  
    
}