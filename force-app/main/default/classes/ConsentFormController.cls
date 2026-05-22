public without sharing class ConsentFormController {
 
    //WIP: empty lists

/***************************************************************************************************************
* Created by Elle Baird
* 9/3/2019
* Purpose: Controller for Payment Consent Form process - Wizard for entering payment data and providing consent
* History:
* 01/14/2020 Elle Baird Changed estimated amount to pull from payment request instead of chargent order and contract end date
* 02/03/2020 Elle Baird Valpak email check now case insensitive
* 04/24/2020 Elle Baird Update for payment request flow setting recurrence selection
* 04/27/2020 Elle Baird Added exception handling
* 06/05/2020 Elle Baird Added failMessage
* 11/20/2020 Chargent developer	Fixed req url encoding
* 08/15/2022 Elle Baird Create consent outqueue instead of direct record
*
* Notes:
* if set with sharing then guest user can't insert consent form record.  
**************************************************************************************************************/     

    /***************************************************************************************************************
    * Variables & Properties
    **************************************************************************************************************/     
   
    /*Used on VF page*/
    public string helpText; 
    public string termsText;
    public string failMessage {get; set;}
    public string errorMessage2 {get; set;}
    public string methodDetails {get; set;}
    public string paymentNickname {get; set;}
    public list<SelectOption> availablePaymentMethodsPicklist;    
    public list<SelectOption> availableRecurrencePicklist;
    public list<SelectOption> availableBillingDates;
    public list<SelectOption> availableBillingDays;
    public list<SelectOption> gatewayTypes;
    public string billingAddress; 
    public string userIPAddress;    
    public string selectedPaymentMethod {get; set;}
    public string selectedGatewayType {get; set;}
    public string receiptEmail {get; set;}
    public string billingDocEmail {get;set;}
    public datetime latestOrder {get;set;}
    public string latestOrderDate {get;set;}
    public double latitude {get;set;}
    public double longitude {get;set;}
    public boolean checkConsent {get;set;}
    public string submitName {get;set;}
    public string cancelURL {get;set;}
    public string successURL {get;set;}
    public string failURL {get;set;}
    public string gatewayParam {get;set;}
    public decimal estimatedAmount {get;set;}
    public string todayPretty {get;set;}
    public datetime todayDT {get;set;}
    public string termsTextWithoutBreak {get;set;}
    public string recurrSummary {get;set;}
    public string franLogoUrl {get;set;}
    public string billingBrand {get;set;}
    
    
    /*SF Records*/
    public ChargentOrders__Payment_Request__c payrequest; 
    public account client;
    public ZVP_Account_Control__c accountControl;
    public ChargentOrders__ChargentOrder__c order;
    public ChargentOrders__ChargentOrder__c origOrder; 
    public ZVP_Payment_Consent__c paymentConsent;
    public ZVP_Payment_Consent_Template__mdt custMeta;
    
    /*Navigation*/
    public pageReference cancel;
    public pageReference step1;
    public pageReference step2;
    public pageReference step4;
    
    /*Drives field visibility on VF page*/   
    public boolean nextButtonVisibility {get; set;}    
    public boolean submitButtonVisibility {get; set;}
    
    /* used within apex controller */
    public boolean updatePR;
    public string req;
    public string result;
    public string prev;
    public string orderId;
    public string reqClean {get;set;}
    public string custMetaApiName;
    public string fixedRecurringMonthlyDynamicTerms;
    public string fixedRecurringOtherDynamicTerms;
    public string fixedRecurringWeeklyDynamicTerms;
    public string oneTimeDynamicTerms;
    public string variableRecurringDynamicTerms;
    public string ZVP_Flat_Amount_Recurring_Dynamic_Terms;
    public string termsSection1;
    public string termsSection2;
    public string selectedDynamicTerms;
    public list<ChargentOrders__ChargentOrder__c> availableChargentOrders;
    public list<ChargentBase__Gateway__c> availableGateways;
    public map<string, ChargentOrders__ChargentOrder__c> availablePaymentMethods;
    public map<string, ChargentBase__Gateway__c> availableGatewaysMap;
    public boolean achAuthorization;
    public integer existingPaymentMethodCount;
    public PageReference p;
    public string rec;
    public datetime prevHour;
    public boolean consentInserted = false;
    public string url;
    public boolean runTestAsNew = false;
    
 
   /***************************************************************************************************************
    * Constructor
    **************************************************************************************************************/ 
    public ConsentFormController() {
        req = ApexPages.currentPage().getParameters().get('req'); //not working if + in param
       
        url = ApexPages.currentPage().getUrl();
        result = ApexPages.currentPage().getParameters().get('result');
        system.debug('EMB Url: ' + url);
        
        if(url.contains('req=')){
            req = EncodingUtil.urlEncode(req,'UTF-8'); //reencode to put the '+' back so they can be replaced with %2B
/**
            if(result <> null){
                req = url.substringBetween('req=', '&');
            } else {
                req = url.substringAfter('req=')               
            }
**/            
            req = req.replace('/', '%2F');
            req = req.replace('+', '%2B');
            req = req.replace('=', '%3D');
            reqClean = EncodingUtil.urlDecode(req, 'UTF-8');
            /*  if(Test.isRunningTest()){
                reqClean = EncodingUtil.urlDecode(req, 'UTF-8');
            } else{
                reqClean = req;
            }
*/
        } else{
            req = null;        
        }        
        system.debug('EMB req: ' + req);
        system.debug('EMB reqClean returned: ' + reqClean); 
        
        
        todayDT = system.today();
        todayPretty = todayDT.format('MM/dd/yyyy');
                  
        //prev present indicates coming from chargent PR component aka NEW
        if(result=='success'){
            //system.debug('selectedPaymentMethod' + selectedPaymentMethod);
            
            getPayRequest(); 
            getClient(); 
            getAccountControl(); 
            getOrigOrder(); 
            getPaymentConsent(); 
            getCustMeta(); 
            selectedPaymentMethod = origOrder.ZVP_Payment_Method_Nickname__c + ': ' + origOrder.ZVP_Payment_Method_Details__c;
            getAvailablePaymentMethodsPicklist();
            getOrder();
            paymentNickname = origOrder.ZVP_Payment_Method_Nickname__c;
            
        }   
        //set method screen load    
        else if(req <> null){
 
            //Load underlying data       
            getselectedPaymentMethod();
            getPayRequest(); 
            getClient(); 
            getAccountControl(); 
            getOrigOrder(); 
            getPaymentConsent(); 
            getSelectedGatewayType(); 
            requestSetup(); 
            if(accountControl.ZVP_Payment_Consent_Configured__c <> FALSE) getCustMeta(); 
            
        }
    }

 
    
    /***************************************************************************************************************
    * Method checks
    **************************************************************************************************************/   
    public PageReference methodLoad(){
        PageReference p = null;
        
        if(req == null){
            p = Page.ConsentForm_Expired;
            p.setRedirect(true);
        } else{            
            if(accountControl.ZVP_Payment_Consent_Configured__c == FALSE){
                //system.debug('METHODLOAD ZVP_Payment_Consent_Configured__c: '+ accountControl.ZVP_Payment_Consent_Configured__c);
                p = new PageReference('/PaymentRequestBasic?req=' + reqClean);
                p.setRedirect(true);

            }else if(payrequest.ChargentOrders__Status__c == 'Paid' || payrequest.ChargentOrders__Status__c == 'Canceled' || payrequest.ZVP_Link_Expiration_Date__c < system.now()){
             //   system.debug('expired');
                p = Page.ConsentForm_Expired;
            }
        }
        
        //system.debug('LOAD p: '+p);
        return p;    
    }
    
    
    
    /***************************************************************************************************************
    * Get selectedPaymentMethod
    **************************************************************************************************************/    
    public string getSelectedPaymentMethod(){
       if(selectedPaymentMethod == NULL) selectedPaymentMethod = 'New';
       return selectedPaymentMethod;
    }


    /***************************************************************************************************************
    * Get selectedGatewayType
    **************************************************************************************************************/        
    public string getSelectedGatewayType(){
        //system.debug('selectedGatewayType ' + selectedGatewayType);
        if(selectedGatewayType == NULL) selectedGatewayType = getGatewayTypes().get(0).getValue();
        return selectedGatewayType;
    }
    
    
   /***************************************************************************************************************
    * Get Pay request
    **************************************************************************************************************/    
    public ChargentOrders__Payment_Request__c getPayRequest(){     

        //get payment request, account, chargent order, account control needed fields for process
        //have to check both req and reqclean and Chargent package now controls param some of the time
        payrequest = [SELECT 
                      Id 
                      ,ChargentOrders__Payment_Request_Transaction_Type__c
                      ,ChargentOrders__Status__c
                      ,ZVP_Contract__c
                      ,ZVP_Contract_End_Date__c
                      ,ZVP_Frequency__c
                      ,ChargentOrders__Notes__c
                      ,Name
                      ,ZVP_One_Time_Charge_Amount__c
                      ,ZVP_Payment_Recurrence__c
                      ,ZVP_Requested_Recurrence_Summary__c
                      ,ZVP_Recurring_Charge_Amount__c
                      ,ZVP_Link_Expiration_Date__c
                      ,ZVP_Combine_Same_Month_Contract_Charges__c
                      ,Account__r.Id
                      ,Account__r.blng__BillToContact__r.Email
                      ,Account__r.Name
                      ,Account__r.ZVP_Billing_Brand__c
                      ,Account__r.ZVP_Franchise__r.Name
                      ,Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.Id
                      ,Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Notes__c
                      ,Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Template__c
                      ,Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Consent_Configured__c
                      ,Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Franchise_Logo_URL__c
                      ,Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Logo__c
                      ,ChargentOrders__ChargentOrder__r.Id 
                      ,ChargentOrders__ChargentOrder__r.ChargentOrders__Billing_Email__c
                      ,ChargentOrders__ChargentOrder__r.ChargentOrders__Charge_Amount__c 
                      ,ChargentOrders__ChargentOrder__r.ChargentOrders__Payment_Start_Date__c
                      ,ChargentOrders__ChargentOrder__r.ChargentOrders__Payment_End_Date__c
                      ,ChargentOrders__ChargentOrder__r.ChargentOrders__Next_Transaction_Date__c
                      ,ChargentOrders__ChargentOrder__r.OwnerId
                      ,ChargentOrders__ChargentOrder__r.ChargentOrders__Tokenization__c
                      ,ChargentOrders__ChargentOrder__r.ZVP_Payment_Method_Details__c
                      ,ChargentOrders__ChargentOrder__r.ZVP_Payment_Method_Nickname__c
                      ,(Select Id, blng__Balance__c FROM Invoices__r LIMIT 1)
                      FROM 
                      ChargentOrders__Payment_Request__c 
                      WHERE 
                      ZVP_req__c =:reqClean or ZVP_req__c = :req 
                      LIMIT 1];   
        
        if(payrequest.Invoices__r.size()>0){
            system.debug('invoice PR');
            estimatedAmount = payrequest.Invoices__r[0].blng__Balance__c;
            system.debug('invoice balance: ' + estimatedAmount);
            system.debug('PR one time: ' + payrequest.ZVP_One_Time_Charge_Amount__c);
            /*if(payrequest.ZVP_One_Time_Charge_Amount__c <> estimatedAmount){
                system.debug('update PR with invoice balance: ' + estimatedAmount);
                payrequest.ZVP_One_Time_Charge_Amount__c = estimatedAmount;
            }
            */
            
        }
        else if(payrequest.ZVP_One_Time_Charge_Amount__c <> NULL) {
            estimatedAmount = payrequest.ZVP_One_Time_Charge_Amount__c;
        } else if(payrequest.ZVP_Recurring_Charge_Amount__c <> NULL){
            estimatedAmount = payrequest.ZVP_Recurring_Charge_Amount__c; 
        } else{
            estimatedAmount = 1;
            //this should really redirect to error screen as consent is missing amount
        }   
        system.debug('estimatedAmount: '+ estimatedAmount);

        recurrSummary = payrequest.ZVP_Requested_Recurrence_Summary__c;  
        latestOrder = payrequest.ZVP_Contract_End_Date__c;
        if(latestOrder < system.today() || latestOrder == null) latestOrder = system.today().addYears(1);
        if(latestOrder <> null) latestOrderDate = latestOrder.format('MM/dd/yyyy');
        latestOrderDate = latestOrder.format('MM/dd/yyyy');
        String baseUrl = System.URL.getOrgDomainURL().toExternalForm();
       
        franLogoUrl = baseUrl + '/servlet/servlet.FileDownload?file=' + payrequest.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Logo__c;
        system.debug('franLogoUrl: ' + franLogoUrl);
        
       // system.debug('AR ChargentOrders__Payment_Request_Transaction_Type__c: ' + payrequest.ChargentOrders__Payment_Request_Transaction_Type__c);
        return payrequest;
    } 
    
    
   /***************************************************************************************************************
    * Get client account and set consent end date
    * Should be using CPQ and will have a latest order date
    * If not, expire 1 year from today
    **************************************************************************************************************/       
    public Account getClient(){
        if(client == NULL) {
            client = payrequest.Account__r;
            billingDocEmail = client.blng__BillToContact__r.Email;
            billingBrand = client.ZVP_Billing_Brand__c;

        }
        return client;
    }
    
   /***************************************************************************************************************
    * Get Account Control
    **************************************************************************************************************/       
    public ZVP_Account_Control__c getAccountControl(){
        if(accountControl == NULL) accountControl = payrequest.Account__r.ZVP_Franchise__r.ZVP_Account_Control__r;
        return accountControl;
    }

   /***************************************************************************************************************
    * Get original Chargent Order
    **************************************************************************************************************/       
    public ChargentOrders__ChargentOrder__c getOrigOrder(){
        if(origOrder == NULL) {            
            origOrder = payrequest.ChargentOrders__ChargentOrder__r;
            //system.debug('GETORIGORDER:'+ origOrder.ChargentOrders__Charge_Amount__c);          
        }
        return origOrder;
    }    

    /***************************************************************************************************************
    * Get Chargent Order record
    * May be existing or create new
    * NOTE: Gateway and payment method not guaranteed to be in sync if prep trans. Chargent updates payment method after charge.
    **************************************************************************************************************/         
    public ChargentOrders__ChargentOrder__c getOrder() {
        if(Test.isRunningTest() & runTestAsNew == false){
            selectedPaymentMethod = availableChargentOrders.get(0).ZVP_Payment_Method_Nickname__c + ': ' + availableChargentOrders.get(0).ZVP_Payment_Method_Details__c;
        }    
        if(selectedPaymentMethod <> 'New'){
                order = availablePaymentMethods.get(selectedPaymentMethod); 
                methodDetails = order.ZVP_Payment_Method_Details__c;
                //system.debug('existing order payment method: ' + order.ChargentOrders__Payment_Method__c);
                //gateway type
                if(order.ChargentOrders__Payment_Method__c == 'Check' || order.ChargentOrders__Payment_Method__c == 'Bank Account'){
                    selectedGatewayType = 'Bank Account';
                } else if(order.ChargentOrders__Payment_Method__c == 'Credit Card'){
                    selectedGatewayType = 'Credit Card';
                }
                paymentNickname = order.ZVP_Payment_Method_Nickname__c;
                updatePR = FALSE;
            }
            //elseif PR's order is nontoken (aka unused Chargent order) and return that
            else if(String.isBlank(origOrder.ChargentOrders__Tokenization__c)){
                methodDetails = 'New';
                order = origOrder;
                updatePR = TRUE;
            }
            //else create new manual (other) new order and return that
            else{
                methodDetails = 'New';
                order = new ChargentOrders__ChargentOrder__c();
                updatePR = TRUE;
            }
        
        receiptEmail = order.ChargentOrders__Billing_Email__c;
        
        return order;
    }    
    
    /***************************************************************************************************************
    * Get billing address
    **************************************************************************************************************/    
    public string getBillingAddress(){
        if(selectedPaymentMethod <> 'New'){
            if(string.isblank(order.ChargentOrders__Billing_Address_Line_2__c)) {
                billingAddress = order.ChargentOrders__Billing_Address__c + '<br/>'
                    + order.ChargentOrders__Billing_City__c + ', ' 
                    + order.ChargentOrders__Billing_State__c + ' '
                    + order.ChargentOrders__Billing_Zip_Postal__c;    
            } else{
                billingAddress = order.ChargentOrders__Billing_Address__c + '<br/>'
                    + order.ChargentOrders__Billing_Address_Line_2__c + '<br/>'
                    + order.ChargentOrders__Billing_City__c + ', ' 
                    + order.ChargentOrders__Billing_State__c + ' '
                    + order.ChargentOrders__Billing_Zip_Postal__c;
            }
        } else{
            billingAddress = 'Not Set Yet';
        } 
            
        return billingAddress;
    }
    
    /***************************************************************************************************************
    * Get consent record
    **************************************************************************************************************/     
    public ZVP_Payment_Consent__c getPaymentConsent() {
        if(paymentConsent == NULL) {
            paymentConsent = new ZVP_Payment_Consent__c();
           // paymentConsent.ZVP_Account__c = client.Id;
            paymentConsent.ZVP_Effective_Start_Date__c = system.today();
            paymentConsent.ZVP_Effective_End_Date__c = latestOrder.date();
            paymentConsent.ZVP_IP_Address__c = getUserIPAddress();
            paymentConsent.ZVP_Submit_Date__c = system.now();
            paymentConsent.ZVP_Consent_Status__c = 'Created';
            paymentConsent.ZVP_Payment_Request__c = payrequest.Id;
            paymentConsent.ZVP_Contract__c = payrequest.ZVP_Contract__c;
            paymentConsent.ZVP_Combine_Same_Month_Contract_Charges__c = payrequest.ZVP_Combine_Same_Month_Contract_Charges__c;
        }
        
        return paymentConsent;
    }    

    /***************************************************************************************************************
    * Get available payment methods for client 
    * Chargent Orders that are active + have token
    **************************************************************************************************************/      
    public list<SelectOption> getAvailablePaymentMethodsPicklist(){
        if(availablePaymentMethodsPicklist == NULL){
            
            availableChargentOrders = new list<ChargentOrders__ChargentOrder__c>();
            availablePaymentMethods = new map<string, ChargentOrders__ChargentOrder__c>();
            availablePaymentMethodsPicklist = new list<SelectOption>();
            
            availableChargentOrders = [SELECT 
                                        Id
                                        ,Name
                                        ,ZVP_Payment_Method_Nickname__c 
                                        ,ZVP_Payment_Method_Details__c
                                        ,ChargentOrders__Payment_Method__c
                                        ,ChargentOrders__Billing_Address__c
                                        ,ChargentOrders__Billing_Address_Line_2__c                                     
                                        ,ChargentOrders__Billing_City__c 
                                        ,ChargentOrders__Billing_State__c
                                        ,ChargentOrders__Billing_Zip_Postal__c
                                        ,ChargentOrders__Billing_Email__c
                                        ,ChargentOrders__Charge_Amount__c
                                        ,ZVP_ACH_PR_Original_Charge_Amount__c
                                       FROM 
                                        ChargentOrders__ChargentOrder__c 
                                       WHERE 
                                        ChargentOrders__Account__c =:client.ID 
                                        AND ZVP_Active_Gateway__c = TRUE
                                        AND ZVP_Active_Payment_Method__c = TRUE
                                        AND ChargentOrders__Tokenization__c <> ''];
              
        availablePaymentMethodsPicklist.add(new SelectOption('New', 'New'));
        for(ChargentOrders__ChargentOrder__c co : availableChargentOrders){    
           // system.debug('ZVP_Payment_Method_Details__c ' + co.ZVP_Payment_Method_Details__c);
            availablePaymentMethodsPicklist.add(new SelectOption(co.ZVP_Payment_Method_Nickname__c + ': ' + co.ZVP_Payment_Method_Details__c, co.ZVP_Payment_Method_Nickname__c + ': ' + co.ZVP_Payment_Method_Details__c));
            availablePaymentMethods.put(co.ZVP_Payment_Method_Nickname__c + ': ' + co.ZVP_Payment_Method_Details__c, co);
            }
        
        existingPaymentMethodCount = availablePaymentMethodsPicklist.size();
       // system.debug('existingPaymentMethodCount ' + existingPaymentMethodCount );
        
        }
        
        return availablePaymentMethodsPicklist;
    }

    /***************************************************************************************************************
    * Get available gateway types
    * Chargent gateways that are active for franchise
    * Guaranteed at least one as PR requires active gateway. EB confirm? expect 2
    **************************************************************************************************************/   
    public list<SelectOption> getGatewayTypes(){   
       // system.debug('gatewayTypes' + gatewayTypes);
        if(gatewayTypes == NULL){
           // system.debug('gatewayTypes is null code ran');
            availableGateways = new list<ChargentBase__Gateway__c>();
            availableGatewaysMap = new map<string, ChargentBase__Gateway__c>();
            gatewayTypes = new list<SelectOption>();
            
            availableGateways = [SELECT
                                    Id
                                    ,ACH__c
                                    ,Credit_Card__c
                                FROM
                                    ChargentBase__Gateway__c
                                WHERE
                                    ChargentBase__Active__c = TRUE
                                    AND ZVP_Franchise__c = :client.ZVP_Franchise__c];  
            
            //build available gateway (ACH/ CC)
            for(ChargentBase__Gateway__c gate : availableGateways){
                if(gate.Credit_Card__c == TRUE && !gatewayTypes.contains(new SelectOption('Credit Card', 'Credit Card'))){
                    gatewayTypes.add(new SelectOption('Credit Card', 'Credit Card'));
                    availableGatewaysMap.put('Credit Card', gate);
                }
                if(gate.ACH__c == TRUE && !gatewayTypes.contains(new SelectOption('Bank Account', 'Bank Account'))){
                    gatewayTypes.add(new SelectOption('Bank Account', 'Bank Account'));  
                    availableGatewaysMap.put('Bank Account', gate);
                }
            }
            //default gateway type
            system.debug('default gateway type: ' + paymentConsent.ZVP_Gateway_Type__c);
        }
        
        return gatewayTypes;
    }    
 
    
    /***************************************************************************************************************
    * Get IP Address
    **************************************************************************************************************/         
    public String getUserIPAddress() {
        userIPAddress = ApexPages.currentPage().getHeaders().get('True-Client-IP');
        if (userIPAddress == NULL) {
            userIPAddress = ApexPages.currentPage().getHeaders().get('X-Salesforce-SIP');
        } // get IP address when no caching (sandbox, dev, secure urls)
        
        //system.debug('USER IP ADDRESS: ' + userIPAddress);
        return userIPAddress;
    } 

    /***************************************************************************************************************
    * get Custom Metadata
    **************************************************************************************************************/       
    public ZVP_Payment_Consent_Template__mdt getCustMeta(){
        if(custMeta == NULL){
            custMetaApiName = accountControl.ZVP_Payment_Consent_Template__c;
            ZVP_Payment_Consent_Template__mdt custMeta = [SELECT 
                                                                        ZVP_Fixed_Recurring_Monthly_Dynamic_Term__c
                                                                       // ,ZVP_Fixed_Recurring_Monthly_Help_Text__c
                                                                        ,ZVP_Fixed_Recurring_Other_Dynamic_Terms__c
                                                                       // ,ZVP_Fixed_Recurring_Other_Help_Text__c
                                                                        ,ZVP_Fixed_Recurring_Weekly_Dynamic_Terms__c
                                                                       // ,ZVP_Fixed_Recurring_Weekly_Help_Text__c
                                                                        ,ZVP_One_Time_Dynamic_Terms__c
                                                                       // ,ZVP_One_Time_Help_Text__c
                                                                        ,ZVP_Terms_of_Use_Section_1__c
                                                                        ,ZVP_Terms_of_Use_Section_2__c
                                                                        ,ZVP_Variable_Recurring_Dynamic_Terms__c
                                                                      //  ,ZVP_Variable_Recurring_Help_Text__c
                                                                        ,ZVP_Flat_Amount_Recurring_Dynamic_Terms__c
                                                                     FROM 
                                                                        ZVP_Payment_Consent_Template__mdt 
                                                                     WHERE 
                                                                        QualifiedApiName =: custMetaApiName];
            
            //store dynamic terms to be used in terms text block
            fixedRecurringMonthlyDynamicTerms = custMeta.ZVP_Fixed_Recurring_Monthly_Dynamic_Term__c;
            fixedRecurringOtherDynamicTerms = custMeta.ZVP_Fixed_Recurring_Other_Dynamic_Terms__c;
            fixedRecurringWeeklyDynamicTerms = custMeta.ZVP_Fixed_Recurring_Weekly_Dynamic_Terms__c;
            oneTimeDynamicTerms = custMeta.ZVP_One_Time_Dynamic_Terms__c;
            variableRecurringDynamicTerms = custMeta.ZVP_Variable_Recurring_Dynamic_Terms__c;
            ZVP_Flat_Amount_Recurring_Dynamic_Terms = custMeta.ZVP_Flat_Amount_Recurring_Dynamic_Terms__c;
            termsSection1 = custMeta.ZVP_Terms_of_Use_Section_1__c;
            termsSection2 = custMeta.ZVP_Terms_of_Use_Section_2__c;
 
            if(payrequest.ZVP_Payment_Recurrence__c == 'One Time'){
                selectedDynamicTerms = oneTimeDynamicTerms;
            }else if(payrequest.ZVP_Payment_Recurrence__c == 'Fixed Recurring' && payrequest.ZVP_Frequency__c == 'Weekly'){
                selectedDynamicTerms = fixedRecurringWeeklyDynamicTerms;
            }else if(payrequest.ZVP_Payment_Recurrence__c == 'Fixed Recurring' && payrequest.ZVP_Frequency__c == 'Monthly'){
                selectedDynamicTerms = fixedRecurringMonthlyDynamicTerms;
            }else if(payrequest.ZVP_Payment_Recurrence__c == 'One Time + Fixed Recurring' && payrequest.ZVP_Frequency__c == 'Weekly'){
                selectedDynamicTerms = oneTimeDynamicTerms + ' ' + fixedRecurringWeeklyDynamicTerms;
            }else if(payrequest.ZVP_Payment_Recurrence__c == 'One Time + Fixed Recurring' && payrequest.ZVP_Frequency__c == 'Monthly'){
                selectedDynamicTerms = oneTimeDynamicTerms + ' ' + fixedRecurringMonthlyDynamicTerms;
            }else if(payrequest.ZVP_Payment_Recurrence__c == 'Flat Amount Recurring'){
                selectedDynamicTerms = ZVP_Flat_Amount_Recurring_Dynamic_Terms;
            }
        
        }
        
        
        return custMeta;
    }


    /***************************************************************************************************************
    * get Terms of Use
    **************************************************************************************************************/      
    public string getTermsText(){
        termsText = termsSection1 
            + selectedDynamicTerms 
            + termsSection2;  
      //  system.debug('termsText '+termsText);
        termsTextWithoutBreak = termsText.replace('<br/>', '');
        return termsText;
    }

    /***************************************************************************************************************
    * Payment Request Nickname Update Chargent Order
    **************************************************************************************************************/        
    public PageReference OrderPaymentNickname() {
        system.debug('set order payment nickname method');
        system.debug('paymentNickname: ' + paymentNickname);
        if(!string.isBlank(paymentNickname)){
            //system.debug('PR: ' + payrequest.Id + ' origOrder: ' + origOrder.Id);
            origOrder.ZVP_Payment_Method_Nickname__c = paymentNickname;
            try{
                update origOrder;
            } catch(Exception e){
                //apex page messages will display fail reason
                system.debug('Failed order nickname update');
                system.debug(e.getMessage());
                ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.INFO,'')); //add new line for better visibility

       
                return null;

            } 

        }
        return null;
    }
    
    
    /***************************************************************************************************************
    * Step1 AKA ConsentForm_ChooseMethod load
    * Display appropriate fields
    **************************************************************************************************************/  
    public PageReference getStep1() {
        pageReference pr = new PageReference('/?req=' + reqClean);        
        return pr;
    }

    /***************************************************************************************************************
    * Step2 AKA ConsentForm_SetRecurrence OR ConsentForm_SetRecurrenceWeekly or ConsentForm_PaymentRequest load
    * update PR if invoice balance is different than one time amount
    * Validate nickname entered if new
    * Set order record based on payment method selected
    * Determine if weekly recurrence path selected
    **************************************************************************************************************/      
    public PageReference getStep2() {
        
       // system.debug('STEP 2 selectedPaymentMethod '+ selectedPaymentMethod);
        //system.debug('STEP 2 selectedGatewayType '+ selectedGatewayType);

        if(payrequest.Invoices__r.size()>0){
            system.debug('invoice PR');
            estimatedAmount = payrequest.Invoices__r[0].blng__Balance__c;
            system.debug('invoice balance: ' + estimatedAmount);
            system.debug('PR one time amount: ' + payrequest.ZVP_One_Time_Charge_Amount__c);
            if(payrequest.ZVP_One_Time_Charge_Amount__c <> estimatedAmount){
                payrequest.ZVP_One_Time_Charge_Amount__c = estimatedAmount;
                try{
                    update payrequest;
                    getPayRequest(); //requery
                    system.debug('update PR with invoice balance: ' + estimatedAmount);
                }catch(Exception e) {
                    failMessage = 'Internal Error: System failed to get invoice balance. Please retry.';
                    system.debug('failed pr one time amount update to invoice balance');
                    system.debug(e.getMessage());
                    sendErrorEmail(e, payrequest.Id, 'failed pr one time amount update to invoice balance');
                    return Page.ConsentForm_Fail; 
                }
            }
        }
        
        
        //set Order to correct Chargent Order
        getOrder();

        //set order fields if new payment method
        if(selectedPaymentMethod == 'New'){
            //set payment consent forms
            paymentConsent.ZVP_Gateway_Type__c = selectedGatewayType;
            
            //update order fields
            order.ChargentOrders__Tax__c = 0;
            order.ChargentOrders__Shipping__c = 0;   
            order.ChargentOrders__Status__c ='Initiated';
            order.ChargentOrders__Account__c = client.Id;
            order.ChargentOrders__Payment_Start_Date__c = origOrder.ChargentOrders__Payment_Start_Date__c;
            order.ChargentOrders__Payment_End_Date__c = origOrder.ChargentOrders__Payment_End_Date__c;
            order.ChargentOrders__Next_Transaction_Date__c = origOrder.ChargentOrders__Next_Transaction_Date__c;
            order.ownerid = origOrder.ownerId;        
            order.ZVP_Payment_Collection_Type__c = CPQ_Constants.PMT_COLL_TYPE_OTHER;          
            order.ChargentOrders__Manual_Charge__c = TRUE;
            
            if(paymentConsent.ZVP_Gateway_Type__c == 'Bank Account'){
                order.ChargentOrders__Payment_Method__c = 'Bank Account';
                order.ChargentOrders__Gateway__c = availableGatewaysMap.get('Bank Account').Id;
                order.ChargentOrders__Charge_Amount__c = 0.01;
                order.ZVP_ACH_PR_Original_Charge_Amount__c = estimatedAmount;
                order.ChargentOrders__Subtotal__c = estimatedAmount;
            }else {
                order.ChargentOrders__Payment_Method__c = 'Credit Card';
                order.ChargentOrders__Gateway__c = availableGatewaysMap.get('Credit Card').Id;
                order.ChargentOrders__Charge_Amount__c = estimatedAmount;
                order.ChargentOrders__Subtotal__c = estimatedAmount;
            }
        
         
            //insert order
            if(order.Id == NULL){
                try{
                    insert order;
                    system.debug('STEP 2new order id: ' + order.id);
                }catch(Exception e) {
                    failMessage = 'Internal Error: System failed to create Chargent Order to store new payment method. Please retry.';
                    system.debug('failed chargent order insert');
                    system.debug(e.getMessage());
                    sendErrorEmail(e, payrequest.Id, 'failed chargent order insert');
                    return Page.ConsentForm_Fail; 
                }
            //update order    
            } else {
                try{
                    update order;
                    system.debug('STEP 2 updated order id: ' + order.id);
                }catch(Exception e) {
                    failMessage = 'Internal Error: System failed to update Chargent Order to store new payment method. Please retry.';
                    system.debug('failed chargent order update');
                    system.debug(e.getMessage());
                    sendErrorEmail(e, payrequest.Id, 'failed chargent order update');
                    return Page.ConsentForm_Fail; 
                }

            }
            
            if(selectedGatewayType == 'Bank Account'){
                payrequest.ChargentOrders__Payment_Request_Transaction_Type__c = 'Charge Full Amount';
                updatePR = TRUE;
            } 
            else if (selectedGatewayType == 'Credit Card' && payrequest.ChargentOrders__Payment_Request_Transaction_Type__c <> 'Authorize Minimum Amount'){
                payrequest.ChargentOrders__Payment_Request_Transaction_Type__c = 'Authorize Minimum Amount'; //need for back and forth navigation
                updatePR = TRUE;                
            }
            
            //updated PR
            if(updatePR == TRUE){
                try{
                    payrequest.ChargentOrders__ChargentOrder__c = order.id;
                    update payrequest;
                }catch(Exception e){
                    failMessage = 'Internal Error: System failed to update Payment Request for new payment method transaction type. Please retry.';
                    system.debug('failed payment request update 1');
                    return Page.ConsentForm_Fail;   
                }
            }
        }                  
               
        
        if(selectedPaymentMethod == 'New'){  
            if(selectedGatewayType == 'Credit Card'){
                gatewayParam = 'CC';
            }else if(selectedGatewayType == 'Bank Account'){
                gatewayParam = 'ACH';
            }
            else{
                gatewayParam = '';
            }
            pageReference pr = new PageReference('/ConsentForm_PaymentRequest?req=' + reqClean + '&gate=' + gatewayParam );
            pr.setRedirect(true);
            return pr;   
        }else {
            errorMessage2 = '';
            return Page.ConsentForm_ProvideConsent;
        }
 
    }

    
    /***************************************************************************************************************
    * Step3 AKA ConsentForm_Success load
    **************************************************************************************************************/        
    public PageReference getStep4() {
        
        //unit test running
        if(test.isRunningTest()){ 
            checkConsent = true;    
        }               
        else if(checkConsent == FALSE || string.isBlank(receiptEmail) || string.isBlank(billingDocEmail)  || string.isBlank(submitName) ){
            errorMessage2 = 'Please complete required fields';
            return null; 
        }else if(receiptEmail.containsIgnoreCase('Valpak') || billingDocEmail.containsIgnoreCase('Valpak') ){
            errorMessage2 = 'Emails cannot contain Valpak';
            return null;
        }
        
      //  paymentConsent.ZVP_Chargent_Order__c = order.Id;
        paymentConsent.ZVP_Original_Chargent_Order_Id__c = order.Id;
        paymentConsent.ZVP_Terms_of_Use__c = termsTextWithoutBreak;
        paymentConsent.ZVP_Gateway_Type__c = selectedGatewayType;
        paymentConsent.ZVP_Payment_Method_Details__c = order.ZVP_Payment_Method_Details__c; 
        paymentConsent.ZVP_Payment_Method_Nickname__c = paymentNickname;
        paymentConsent.ZVP_Transaction_Receipt_Email__c = receiptEmail;
        paymentConsent.ZVP_Billing_Documentation_Email__c = billingDocEmail;
        paymentConsent.ZVP_Geolocation__Latitude__s = latitude;
        paymentConsent.ZVP_Geolocation__Longitude__s = longitude;
        
        paymentConsent.ZVP_Read_and_Agree_to_Terms_of_Use__c = checkConsent;
        paymentConsent.ZVP_Submit_Name__c = submitName; 
             
        try{          
            //insert consent record
            if(consentInserted == false) insert paymentConsent; 
            consentInserted = true;
            system.debug('consent: '+ paymentConsent.Id);
        }catch(Exception e) {
            failMessage = 'Internal Error: System failed to save consent. Please retry. If you entered a new payment method, check for it as an existing one during retry.';
            system.debug('failed consent insert');
            system.debug(e.getMessage());
            sendErrorEmail(e, payrequest.Id, 'failed consent insert');
            return Page.ConsentForm_Fail; 
        }

        //save PDF to record
       saveAsPdf(paymentConsent.Id); 
        
        try{
            payrequest.ChargentOrders__Status__c = 'Paid';
            update payrequest;           
            return Page.ConsentForm_Success;
        } catch(Exception e){
            failMessage = 'Internal Error: System failed to update Payment Request as complete.  Consent successfully captured.  No action needed.';
            system.debug('failed payment request update 2');
            sendErrorEmail(e, payrequest.Id, 'failed payment request update 2');
            return Page.ConsentForm_Fail;    
        }
            
        
    }     
    
   /***************************************************************************************************************
    * This method cancels the wizard and sends user to Cancel Payment page
    **************************************************************************************************************/    
    public PageReference getCancel(){
        //system.debug('cancel ran');
        return Page.Cancel; 
    }   

   /***************************************************************************************************************
    * Set component URLs
    **************************************************************************************************************/      
    public PageReference requestSetup(){
        errorMessage2 = '';

        //component redirects
        failURL = 'ConsentForm_Fail';
        cancelURL = null;
        successURL =  'ConsentForm_ProvideConsent';
        
        return null; //same page

    }

   /***************************************************************************************************************
    * Fail Page - get latest transaction with error message 
    * check for token 
    * check latest transaction
    * check PR status if able to reuse
    * auto redirect to existing summary screen if get a token??
    **************************************************************************************************************/   
    public PageReference failLoad(){
        PageReference p = null; //same page

        //prev page was payment request vs DML error 
        if(result == 'fail'){
            prevHour = system.now();
            prevHour = prevHour.addHours(-1);
            string failedOrderId = payrequest.ChargentOrders__ChargentOrder__r.Id;
            system.debug('Failed order id: ' + failedOrderId ); //is this the right one?? any risk?
            List<ChargentOrders__Transaction__c> trans = [SELECT Id
                                                    ,ChargentOrders__Order__r.ChargentOrders__Tokenization__c
                                                    ,ChargentOrders__Response_Status__c
                                                    ,ZVP_Reason_Code_Details__c
                                                    ,ChargentOrders__Gateway_Response__c
                                                    FROM ChargentOrders__Transaction__c 
                                                    WHERE ChargentOrders__Order__c = :failedOrderId 
                                                          AND CreatedDate > :prevHour
                                                          AND ChargentOrders__Response_Status__c <> 'Approved'
                                                    ORDER BY CreatedDate DESC 
                                                    LIMIT 1];
            
            
            /*        
            //if chargent order tokenized - do you get a token even if error???
            if(trans.ChargentOrders__Order__r.ChargentOrders__Tokenization__c <> null ){
                //error prob dupe charge etc. redirect to summary screen
                p = new PageReference('/ConsentForm_ProvideConsent?req=' + reqClean + '&prev=pr'); 
            }else if(trans.ZVP_Reason_Code_Details__c <> null){
                failMessage = 'Payment method failed to tokenize. ' + trans.ZVP_Reason_Code_Details__c + '.';
            }else{
                failMessage = 'Payment method failed to tokenize.';
            }
            */
            
            //if chargent order tokenized - do you get a token even if error??? testing yes
            if(trans.size() >0){
                system.debug('failed transid: ' + trans[0].id);
                if(trans[0].ZVP_Reason_Code_Details__c <> null){
                    failMessage = 'Payment method failed to tokenize for request ' + payrequest.Name + ': ' + trans[0].ZVP_Reason_Code_Details__c;
                }else{
                    failMessage = 'Payment method failed to tokenize for request ' + payrequest.Name + '.';
                }
            }else {
                failMessage = 'No error details available.';
            }
        }
        return p;    
    }
    
    
    /***************************************************************************************************************
    * Render as PDF
    **************************************************************************************************************/  
     public void saveAsPdf(Id recordId){
         
        // Create PDF
        PageReference vfPage = Page.ConsentForm_Summary;

        Blob consentSummaryPdf;  
        try {
            consentSummaryPdf = vfPage.getContentAsPdf();
        }
        catch (Exception e) {
            failMessage = 'Internal Error: System failed to save PDF copy. Consent successfully captured and copy will be sent to provided emailed.  No action needed.';
            system.debug('failed to create summary PDF');
            system.debug(e.getMessage());
            consentSummaryPdf = Blob.valueOf(e.getMessage());
            sendErrorEmail(e, payrequest.Id, 'failed to create summary PDF');
        }
         
        ContentVersion conVer = new ContentVersion();
        conVer.ContentLocation = 'S'; // S specify this document is in SF, use E for external files
        conVer.PathOnClient = 'Consent Summary ' + todayPretty + ' for ' + client.name  + '.pdf'; // The files name, extension is very important here which will help the file in preview.
        conVer.Title = 'Consent Summary ' + todayPretty + ' for ' + client.name; // Display name of the files
        conVer.VersionData = consentSummaryPdf; // Blob
        insert conVer;
            
        // First get the content document Id from ContentVersion
        Id conDoc = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:conVer.Id].ContentDocumentId;
         
        //Create ContentDocumentLink
        ContentDocumentLink cDe = new ContentDocumentLink();
        cDe.ContentDocumentId = conDoc;
        cDe.LinkedEntityId = recordId; // you can use objectId,GroupId etc
        cDe.ShareType = 'V'; // Inferred permission, checkout description of ContentDocumentLink object for more details
        cDe.Visibility = 'AllUsers';
        insert cDe;
            

    } 

    /***************************************************************************************************************
    * Send error email
    * String errorMessage
    **************************************************************************************************************/  
    public static void sendErrorEmail(Exception e, Id prId, string customMessage){              
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        String[] toAddresses = new String[] {'salesforcecrm@valpak.com'};
        mail.setToAddresses(toAddresses);
        mail.setReplyTo('noreply@salesforce.com');  
        mail.setSenderDisplayName('Consent Apex Error');
        mail.setSubject('Payment Consent Wizard Error');
        string body ='Payment Request: ' + prId + '<br/>'
            + 'Controller Debug Message: ' + customMessage + '<br/>'
            + 'Exception Type: ' + e.getTypeName()  + '<br/>'
            + 'Exception Message: ' + e.getMessage() + '<br/>'
            + 'Cause: ' + e.getCause() + '<br/>'
            + 'Line number: ' + e.getLineNumber() + '<br/>'
            + 'Stack trace: ' + e.getStackTraceString();
        mail.setHtmlBody(body);
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
    }
    
}