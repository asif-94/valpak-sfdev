@IsTest
public without sharing class CPQ_TestUtils {
  
    // Get fake id for mocking records
    private static Integer sObjectIdCounter = 1;
    public static String getFakeId(Schema.SobjectType sot) {
        String result = String.valueOf(sObjectIdCounter++);
        return sot.getDescribe().getKeyPrefix() + '0'.repeat(12 - result.length()) + result;
    }


    /** Create test data in object so it is easily called from outside world */
    public class TestData {
        public List<CollaborationGroup> collaborationGroups;
        public Valpak__c valpakCustomSettings;
        public blng__BillingPrefix__c billingPrefix;
        public List<blng__BillingConfig__c> billingConfigs;

        public blng__LegalEntity__c legalEntity;
        public blng__BillingRule__c billingRule;
        public blng__RevenueRecognitionRule__c revenueRecognitionRule;
        public blng__TaxRule__c taxRule;

        public ZVP_Account_Control__c accountControl;
        public ZVP_UserStaff__c zVPUserStaff;
        public Document document;
        public Account franchiseAccount;
        public Account account;
        public Contact contact;
        public AccountContactRole accountContactRole;
        public Opportunity opportunity;
        public List<Product2> products;
        public List<Product2> productsAsBundle; // not created by default
        public List<PricebookEntry> pbe;
        public Map<String, SObject> productIdToPbeMap;
        public SBQQ__Quote__c quote;
        public List<SBQQ__QuoteLine__c> quoteLines;
        public List<ZVP_Job__c> jobs;
        public List<ZVP_JobNTA__c> ntas;
        public ZVP_Sales_Line_Header__c zVPSalesLineHeader;
        public ZVP_Distribution_Version__c zVPDistributionVersion;
        public List<ZVP_Job_NTA_Selection__c> ntaSelections;

        public Opportunity updatedOpportunity;
        public SBQQ__Quote__c updatedQuote;
        public List<ZVP_Job_NTA_Selection__c> updatedNtaSelections;
        public Order order;
        public List<OrderItem> orderItems;
        public Contract contract;

        public blng__Invoice__c invoice;
        public List<blng__InvoiceLine__c> invoiceLines;

        public ChargentBase__Gateway__c chargentGateway;
        public ChargentOrders__ChargentOrder__c chargentOrder;
        public ChargentOrders__Payment_Request__c chargentPaymentRequest;
        public ChargentOrders__Transaction__c chargentTransaction;
        
        public blng__FinanceBook__c revFinanceBook;
        public blng__FinancePeriod__c revFinancePeriod;

        public TestData(Boolean skipInit) {
            if(!skipInit) {
                this();
            }
        }

        public TestData() {

            Map<String, SObject> data = new Map<String, SObject>();

              
            // collaborationGroups = createCollaborationGroups();

            valpakCustomSettings = createValpakCustomSettings();
            System.debug(LoggingLevel.WARN, 'valpakCustomSettings: ' + valpakCustomSettings);

            billingPrefix = createBillingPrefix();
            billingConfigs = createBillingConfigs();

            data = createBillingRules();

            legalEntity = (blng__LegalEntity__c) data.get('legalEntity');
            billingRule = (blng__BillingRule__c) data.get('billingRule');
            revenueRecognitionRule = (blng__RevenueRecognitionRule__c) data.get('revenueRecognitionRule');
            taxRule = (blng__TaxRule__c) data.get('taxRule');

            System.debug(LoggingLevel.WARN, 'billingRule: ' + billingRule);
            System.debug(LoggingLevel.WARN, 'revenueRecognitionRule: ' + revenueRecognitionRule);
            System.debug(LoggingLevel.WARN, 'taxRule: ' + taxRule);

            franchiseAccount = createFranchiseAccount(true);
            System.debug(LoggingLevel.WARN, 'franchiseAccount: ' + franchiseAccount);

            accountControl = createAccountControl(franchiseAccount, true);
            System.debug(LoggingLevel.WARN, 'accountControl: ' + accountControl);

            franchiseAccount.ZVP_Franchise_Using_Billing__c = true;
            update franchiseAccount;


            zVPUserStaff = createZVPUserStaff(franchiseAccount, accountControl, true);
            System.debug(LoggingLevel.WARN, 'zVPUserStaff: ' + zVPUserStaff);



            account = createAccount(franchiseAccount);
            System.debug(LoggingLevel.WARN, 'account: ' + account);

            contact = createContact(account);
            System.debug(LoggingLevel.WARN, 'contact: ' + contact);

//            accountContactRole = createAccountContactRole(account, contact);
//            System.debug(LoggingLevel.WARN, 'accountContactRole: ' + accountContactRole);

            products = createProducts(billingRule, revenueRecognitionRule, taxRule);
            System.debug(LoggingLevel.WARN, 'products: ' + products);

            pbe = createPriceBookEntries(products);
            System.debug(LoggingLevel.WARN, 'pbe: ' + pbe);

            productIdToPbeMap = CPQ_Utils.getMapByProp(pbe, 'Product2Id');
            System.debug(LoggingLevel.WARN, 'productIdToPbeMap: ' + productIdToPbeMap);

            opportunity = createOppty(account);
            System.debug(LoggingLevel.WARN, 'opportunity: ' + opportunity);

            chargentGateway = createChargentGateway(franchiseAccount);
            System.debug(LoggingLevel.WARN, 'opportunity: ' + opportunity);

               
            create_variant_masterData();

        }

        public void create_variant_masterData() {
              // Create Variant Record for Standard Promo
                ZVP_Variant__c var = new ZVP_Variant__c();
                var.ZVP_Start_Date__c = date.newInstance(2020, 01, 01);
                var.ZVP_End_Date__c = date.newInstance(2099, 12, 31);
                var.ZVP_From_Quantity__c = 1;
                var.ZVP_To_Quantity__c = 99999;
                var.ZVP_Default__c = true;
                var.ZVP_Product__c = [Select Id from Product2 limit 1]?.Id;
                var.ZVP_Promotion__c = 'Standard';
                var.ZVP_Variant__c = 'Standard Printing Price [1]';
                insert var;
        }
        // Create a New Constructor for Clipper to Create Clipper Test Data
        public TestData(String ProdGroup) {

            if ( ProdGroup != 'Clipper')    return;

            Map<String, SObject> data = new Map<String, SObject>();

            // collaborationGroups = createCollaborationGroups();

            valpakCustomSettings = createValpakCustomSettings();
            System.debug(LoggingLevel.WARN, 'valpakCustomSettings: ' + valpakCustomSettings);

            billingPrefix = createBillingPrefix();
            billingConfigs = createBillingConfigs();

            data = createBillingRules();

            legalEntity = (blng__LegalEntity__c) data.get('legalEntity');
            billingRule = (blng__BillingRule__c) data.get('billingRule');
            revenueRecognitionRule = (blng__RevenueRecognitionRule__c) data.get('revenueRecognitionRule');
            taxRule = (blng__TaxRule__c) data.get('taxRule');

            System.debug(LoggingLevel.WARN, 'billingRule: ' + billingRule);
            System.debug(LoggingLevel.WARN, 'revenueRecognitionRule: ' + revenueRecognitionRule);
            System.debug(LoggingLevel.WARN, 'taxRule: ' + taxRule);

            franchiseAccount = createFranchiseAccount(false);
            franchiseAccount.AccountNumber = '3071';
            franchiseAccount.ZVP_Acct_Sales_Org_571__c = true;
            franchiseAccount.Name = 'Clipper of Test';
            insert franchiseAccount;
            System.debug(LoggingLevel.WARN, 'franchiseAccount: ' + franchiseAccount);

            accountControl = createAccountControl(franchiseAccount, true);
            System.debug(LoggingLevel.WARN, 'accountControl: ' + accountControl);

            franchiseAccount.ZVP_Franchise_Using_Billing__c = true;
            update franchiseAccount;


            zVPUserStaff = createZVPUserStaff(franchiseAccount, accountControl, false);
            //zVPUserStaff.ZVP_Legacy_Emp_ID__c = '123';
            insert zVPUserStaff;
            System.debug(LoggingLevel.WARN, 'zVPUserStaff: ' + zVPUserStaff);



            account = createAccount(franchiseAccount);
            account.ZVP_Legacy_Acct_ID__c = '112233';
            update account;
            System.debug(LoggingLevel.WARN, 'account: ' + account);

            contact = createContact(account);
            System.debug(LoggingLevel.WARN, 'contact: ' + contact);

//            accountContactRole = createAccountContactRole(account, contact);
//            System.debug(LoggingLevel.WARN, 'accountContactRole: ' + accountContactRole);
            // Create Clipper Products and Poduct Options
            products = CPQ_TestUtils.createClipperProductsAsBundle(billingRule, revenueRecognitionRule, taxRule);

            //products = createClipperProducts(billingRule, revenueRecognitionRule, taxRule);
           // System.debug(LoggingLevel.WARN, 'products: ' + products);

            pbe = createPriceBookEntries(products);
            System.debug(LoggingLevel.WARN, 'pbe: ' + pbe);
            /*
            Pricebook2 pbCustom = New Pricebook2(Name = 'Clipper Test',
                                        ZVP_Account__c = franchiseAccount.Id);
            insert pbCustom;
            
            franchiseAccount.ZVP_Quote_Price_Book__c = pbCustom.id;
            Update franchiseAccount;

            // Now Insert PBE for Custom Price Book
            List<PricebookEntry> pbeC = new List<PricebookEntry>();
            for ( PricebookEntry  p: [Select Id, Name , Pricebook2Id, Product2Id, UnitPrice, IsActive
                                        from PricebookEntry ] ){
                PricebookEntry p2 = new PricebookEntry();
                p2.Pricebook2Id = pbCustom.id;
                p2.Product2Id = p.Product2Id;
                p2.IsActive = p.IsActive;
                p2.UnitPrice = p.UnitPrice;
                
                pbeC.add(p2);
            }
            insert pbeC;
                */

            productIdToPbeMap = CPQ_Utils.getMapByProp(pbe, 'Product2Id');
            System.debug(LoggingLevel.WARN, 'productIdToPbeMap: ' + productIdToPbeMap);

            opportunity = createOppty(account);
            System.debug(LoggingLevel.WARN, 'opportunity: ' + opportunity);

            chargentGateway = createChargentGateway(franchiseAccount);
            System.debug(LoggingLevel.WARN, 'opportunity: ' + opportunity);

             create_variant_masterData();
        }

        public List<Product2> createProductsAsBundle() {
            productsAsBundle = CPQ_TestUtils.createProductsAsBundle(billingRule, revenueRecognitionRule, taxRule);

            valpakCustomSettings.ZVP_CPQ_Quick_Quote_Product__c = productsAsBundle[0].Id;
            update valpakCustomSettings;

            return productsAsBundle;
        }

        public List<Product2> createProductsAsBundle2( ) {
            productsAsBundle = CPQ_TestUtils.createProductsAsBundle2( products);

            valpakCustomSettings.ZVP_CPQ_Quick_Quote_Product__c = Test.getStandardPricebookId();
            update valpakCustomSettings;

            return productsAsBundle;
        }


        public void createQuoteData() {
            createQuoteData(null, null);
        }
        public void createClipperQuoteData(String bundleName) {
            createClipperQuoteData(bundleName, null, null);
        }
        public void createQuoteData(Decimal quoteLineQty, Decimal quoteLineAmount) {

            quote = createQuote(opportunity, account, contact);
            if(quoteLineQty == null || quoteLineAmount == null) {
                quoteLines = createQuoteLines(quote, products, true);
            } else {
                quoteLines = createQuoteLines(quote, products, true, quoteLineQty, quoteLineAmount);
            }

            // update required by fields
            quoteLines[1].SBQQ__RequiredBy__c = quoteLines[0].Id; // single panel insert w/dig
            quoteLines[2].SBQQ__RequiredBy__c = quoteLines[1].Id; // local
            quoteLines[3].SBQQ__RequiredBy__c = quoteLines[0].Id; // call tracking
            quoteLines[4].SBQQ__RequiredBy__c = quoteLines[0].Id; // coupon
            quoteLines[5].SBQQ__RequiredBy__c = quoteLines[0].Id; // coupon

            // add PBE to quote lines
            quoteLines[0].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[0].SBQQ__Product__c).get('Id');
            quoteLines[1].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[1].SBQQ__Product__c).get('Id');
            quoteLines[2].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[2].SBQQ__Product__c).get('Id');
            quoteLines[3].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[3].SBQQ__Product__c).get('Id');
            quoteLines[4].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[4].SBQQ__Product__c).get('Id');
			quoteLines[5].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[5].SBQQ__Product__c).get('Id');
            quoteLines[6].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[6].SBQQ__Product__c).get('Id');
            quoteLines[7].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[7].SBQQ__Product__c).get('Id');

            update quoteLines;
            System.debug(LoggingLevel.WARN, 'updated quoteLines: ' + quoteLines);

            
        }

        public void createClipperQuoteData(String bundleName, Decimal quoteLineQty, Decimal quoteLineAmount) {

            quote = createQuote(opportunity, account, contact);
            
            Set<Id> idstoKeep = new Set<Id>();
            List<Product2> qlProds = new List<Product2>();
            
            String codes = '';
            switch on bundleName {
                when 'On-Page' {
                    codes = 'CL-ONPAGE, CL-HHP, CL-LOCFLAVOR, CL-CCODEAL' ;
                }
                when 'Off-Page' {
                    codes = 'CL-OFFPAGE, CL-EIP, CL-CC' ;
                }
                when 'Digital' {
                    codes = 'CL-DIGITAL, CL-CTV' ;
                }
                when 'CallTracking' {
                    codes = 'CL-DIGITAL, CL-CTCONVIRZA' ;
                }
                when 'LDP' {
                    codes = 'CL-LDPP, CL-LDPC' ;
                }
                
                when else {
                    
                }
            }
            
            for ( Product2 p: products){
                if ( codes.contains(p.ProductCode) )
                    qlProds.add(p);
            }
            if (qlProds == null){
                qlProds.addAll(products);
            }
            if(quoteLineQty == null || quoteLineAmount == null) {
                quoteLines = createQuoteLines(quote,  qlProds, true);
            } else {
                quoteLines = createQuoteLines(quote, qlProds, true, quoteLineQty, quoteLineAmount);
            }
            /*
            switch on bundleName {
                when 'On-Page' {
                    quoteLines[1].SBQQ__RequiredBy__c = quoteLines[0].Id; // On-Page

                }
                when 'Off-Page' {
                    
                }
                when 'Digital' {
                    
                }
                when else {
                    
                }
            }
            */
            // Assign Parent Links and Price Book Entries
            for ( SBQQ__QuoteLine__c ql:quoteLines ){
                if ( ql.id <> quoteLines[0].id) {   // for Not 1st Line
                    ql.SBQQ__RequiredBy__c = quoteLines[0].Id;  
                }
                ql.SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(ql.SBQQ__Product__c).get('Id');
            }
            update quoteLines;
            System.debug(LoggingLevel.WARN, 'updated quoteLines: ' + quoteLines);

            // update required by fields
            
            /*
            quoteLines[2].SBQQ__RequiredBy__c = quoteLines[1].Id; // local
            quoteLines[3].SBQQ__RequiredBy__c = quoteLines[0].Id; // call tracking
            quoteLines[4].SBQQ__RequiredBy__c = quoteLines[0].Id; // coupon
            quoteLines[5].SBQQ__RequiredBy__c = quoteLines[0].Id; // coupon
            */

            // add PBE to quote lines
           /*
            quoteLines[2].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[2].SBQQ__Product__c).get('Id');
            
            quoteLines[3].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[3].SBQQ__Product__c).get('Id');
            quoteLines[4].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[4].SBQQ__Product__c).get('Id');
			quoteLines[5].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[5].SBQQ__Product__c).get('Id');
            quoteLines[6].SBQQ__PricebookEntryId__c = (Id) productIdToPbeMap.get(quoteLines[6].SBQQ__Product__c).get('Id');
            */
            
            /* TEMPORARY */
           // Database.delete([Select Id from SBQQ__QuoteLine__c where id Not in :idstoKeep]);

        }

        public void createChargentData() {
            chargentOrder = createChargentOrder(account, chargentGateway, contact);
            chargentPaymentRequest = createPaymentRequest(chargentOrder);
            chargentTransaction = createChargentTransaction(chargentOrder, chargentGateway, chargentPaymentRequest);
        }

        public void createNTAData(Integer numJobs) {
            jobs = createJobsWithNtas(franchiseAccount, numJobs, Date.today(),666000);
            ntas = createZVPJobNTAs(jobs);
            System.debug(LoggingLevel.WARN, 'jobs: ' + jobs);
            System.debug(LoggingLevel.WARN, 'ntas: ' + ntas);
        }

        public void createNtaSelectionsForQuote() {
            for ( SBQQ__QuoteLine__c ql: quoteLines){
                if ( ql.ZVP_Line_Needs_Sales_Line_Header__c == false) continue;
            zVPSalesLineHeader = getOrCreateSalesLineHeader(account, ql);
            ql.ZVP_Sales_Line_Header__c = zVPSalesLineHeader.Id;
            zVPDistributionVersion = getOrCreateDistributionVersions(zVPSalesLineHeader);
            ntaSelections = createZVPJobNTASelection(ql, ntas, zVPDistributionVersion);
            System.debug(LoggingLevel.WARN, 'zVPSalesLineHeader ' + zVPSalesLineHeader);
            System.debug(LoggingLevel.WARN, 'zVPDistributionVersion ' + zVPDistributionVersion);
            System.debug(LoggingLevel.WARN, 'ntaSelections ' + ntaSelections);
            }
        }

        public void markQuoteAccepted() {
            if(quote == null) {
                quote = [SELECT Id, SBQQ__Status__c FROM SBQQ__Quote__c LIMIT 1];
            }
            quote.SBQQ__Status__c = 'Accepted';
            update quote;
        }

        public void SetBillToContact(){
            account.blng__BillToContact__c = contact.Id;
            account.ZVP_BillToContact__c = contact.Id;
            update account;
        }

        public void manuallyCreateOrder() {
            order = createOrder(account, opportunity, quote);
            orderItems = createOrderItems(order, quoteLines, billingRule, legalEntity, revenueRecognitionRule, taxRule);
        }

        public void activateOrder() {
            order.status = 'Activated';
            order.SBQQ__ContractingMethod__c = 'Single Contract';
            order.SBQQ__PriceCalcStatus__c = 'Not Needed';
            update order;
        }

        public void manuallyCreateInvoice() {
            invoice = createInvoice(account);
            invoiceLines = createInvoiceLines(invoice, orderItems);
        }
        
        /*
        public void createFinanceData(){
            system.debug('createFinanceData');
            revFinanceBook = createFinanceBook('Revenue');
            revFinancePeriod = createFinancePeriod(revFinanceBook, legalEntity);
        }
        
        public blng__FinanceBook__c createFinanceBook(string Type){
            blng__FinanceBook__c finBook = new blng__FinanceBook__c(
            	Name = Type + ' Finance Book',
                blng__PeriodType__c = Type,
                blng__FinancePeriodDuration__c = 'Custom',
                blng__Active__c = True
            );
            insert finBook;
            return finBook;
        }
        
        public blng__FinancePeriod__c createFinancePeriod(blng__FinanceBook__c financeBook, blng__LegalEntity__c legalEntity){
            blng__FinancePeriod__c finPer = new blng__FinancePeriod__c(
            	Name = 'Finance Period',
                blng__FinanceBook__c = financeBook.Id,
                blng__PeriodStartDate__c = Date.newInstance(1900, 1, 1),
                blng__PeriodEndDate__c = Date.newInstance(3000,12,31),
                blng__PeriodStatus__c = 'Open',
                blng__LegalEntity__c = legalEntity.Id
            );
            insert finPer;
            system.debug('FinancePeriod inserted');
            return finPer;
        }
*/
        
        public void queryUpdatedData() {

            System.debug(LoggingLevel.WARN, 'queryUpdatedData()');

            String oppQuery = 'SELECT ' + getAllFieldsForSObjAsStr('Opportunity') + ' FROM Opportunity';
            String quoteQuery = 'SELECT ' + getAllFieldsForSObjAsStr('SBQQ__Quote__c') + ' FROM SBQQ__Quote__c';
            String ntaSelectionQuery = 'SELECT ' + getAllFieldsForSObjAsStr('ZVP_Job_NTA_Selection__c') + ' FROM ZVP_Job_NTA_Selection__c';
            String orderQuery =
                'SELECT ' + getAllFieldsForSObjAsStr('Order') +
                    ', (SELECT ' + getAllFieldsForSObjAsStr('OrderItem') + ' FROM OrderItems)' +
                    ' FROM Order LIMIT 1';
            String contractQuery =
                'SELECT ' + getAllFieldsForSObjAsStr('Contract') +
                    ', (SELECT ' + getAllFieldsForSObjAsStr('SBQQ__Subscription__c') + ' FROM SBQQ__Subscriptions__r)' +
                    ', (SELECT ' + getAllFieldsForSObjAsStr('Asset') + ' FROM Assets__r)' +
                    ' FROM Contract LIMIT 1';

            System.debug('oppQuery: ' + oppQuery);
            System.debug('quoteQuery: ' + quoteQuery);
            System.debug('ntaSelectionQuery: ' + ntaSelectionQuery);
            System.debug('orderQuery: ' + orderQuery);
            System.debug('contractQuery: ' + contractQuery);

            updatedOpportunity = (Opportunity) Database.query(oppQuery)[0];
            updatedQuote = (SBQQ__Quote__c) Database.query(quoteQuery)[0];
            updatedNtaSelections = (List<ZVP_Job_NTA_Selection__c>) Database.query(ntaSelectionQuery);

            try {
                order = (Order) Database.query(orderQuery)[0];
            } catch(Exception ex) {
                System.debug('Could not query order');
            }
            try {
                contract = (Contract) Database.query(contractQuery)[0];
            } catch(Exception ex) {
                System.debug('Could not query contract');
            }

            System.debug(LoggingLevel.WARN, 'updatedOpportunity' + updatedOpportunity);
            System.debug(LoggingLevel.WARN, 'updatedQuote' + updatedQuote);
            System.debug(LoggingLevel.WARN, 'updatedNtaSelections' + updatedNtaSelections);
            System.debug(LoggingLevel.WARN, 'order' + order);
            System.debug(LoggingLevel.WARN, 'contract' + contract);
        }
    }

    public static List<CollaborationGroup> createCollaborationGroups() {

        System.debug('Existing CollaborationGroup - ' + [SELECT Id, Name FROM CollaborationGroup]);
        System.debug('Existing CollaborationGroup Ring the Bell - ' + [SELECT Id, Name FROM CollaborationGroup WHERE Name = 'Ring the Bell']);
        System.debug('Existing CollaborationGroup Owned Market Sales Group - ' + [SELECT Id, Name FROM CollaborationGroup WHERE Name = 'Owned Market Sales Group']);
        System.debug('Existing CollaborationGroup National Sales Group - ' + [SELECT Id, Name FROM CollaborationGroup WHERE Name = 'National Sales Group']);
        System.debug('Existing CollaborationGroup Test - ' + [SELECT Id, Name FROM CollaborationGroup WHERE Name = 'Test']);


        List<CollaborationGroup> collaborationGroups = new List<CollaborationGroup>();

//        collaborationGroups.add(new CollaborationGroup(
//            Name = 'All Valpak',
//            CollaborationType = 'Public',
//            IsBroadcast = false
//        ));

        collaborationGroups.add(new CollaborationGroup(
            Name = 'Ring the Bell',
            CollaborationType = 'Private',
            IsBroadcast = false
        ));

        collaborationGroups.add(new CollaborationGroup(
            Name = 'Owned Market Sales Group',
            CollaborationType = 'Private',
            IsBroadcast = true
        ));

        collaborationGroups.add(new CollaborationGroup(
            Name = 'National Sales Group',
            CollaborationType = 'Private',
            IsBroadcast = true
        ));

        collaborationGroups.add(new CollaborationGroup(
            Name = 'Test',
            CollaborationType = 'Private',
            IsBroadcast = false
        ));

        insert collaborationGroups;

        return collaborationGroups;
    }

    public static Valpak__c createValpakCustomSettings() {
        Valpak__c valpak = new Valpak__c();
//        valpak.CreatedDate = Datetime.now();
        valpak.CurrencyIsoCode = 'USD';
        valpak.Freeze_Email_cc__c = 'sfdc_admin@valpak.com';
        valpak.LastModDays_SyncTo_Pardot__c = 3;
        valpak.MapQuest_API_Key__c = 'test';
        valpak.MapQuest_URI_base__c = 'http://test.com';
        valpak.NS_Account_Interface_Start_Date__c = Datetime.now();
//        valpak.NS_Leads_Alert_Days__c = -5;
        valpak.NS_Oppt_Interface_Start_Date__c = Datetime.now();
        valpak.Pardot_Pwd__c = 'test';
        valpak.Pardot_User_Key__c = 'test';
        valpak.Pardot_User__c = 'test';
        valpak.PlatformEvent_After_Appointment_Sucess__c = Datetime.now();
        valpak.Prospect_Finder_URI__c = 'http://test.com';
        valpak.SalesforceCRM_Email__c = 'salesforcecrm@valpak.com';
//        valpak.SetupOwnerId = '00DW0000008pyX0MAI';
        valpak.Valpak_API_Key__c = 'test';
        valpak.Valpak_API_URL__c = 'https://test.com';
        valpak.Valpak_Server_URL__c = 'http://test.com';
        valpak.Web_Service_Password__c = 'test';
        valpak.Web_Service_TimeOut__c = 1;
        valpak.Web_Service_Username__c = 'test';
        valpak.YeallowPages_API_Key__c = 'test';
        //valpak.ZVP_Franchise_CPQ_Locked_Oppt_Id__c = util.getRecordType('ZVP_Franchise_Opportunity');
        //valpak.ZVP_Franchise_CPQ_Working_Oppt_Id__c = util.getRecordType('ZVP_Franchise_Opportunity');
        valpak.ZVP_Franchise_CPQ_Locked_Quote_Id__c = util.getRecordType('ZVP_Franchise_CPQ_Locked_Quote');
        valpak.ZVP_Franchise_CPQ_Working_Quote_Id__c = util.getRecordType('ZVP_Franchise_CPQ_Working_Quote');
        valpak.ZVP_CPQ_Quick_Quote_Product__c = ''; // updated later
        valpak.ZVP_CPQ_Default_Pricebook_Id__c = Test.getStandardPricebookId();
        valpak.ZVP_CPQ_Default_Sub_Term__c = 12;
        valpak.ZVP_CPQ_Quote_Expire_Days__c = 10;   // 10 Days

        insert valpak;
        return valpak;
    }

    public static blng__BillingPrefix__c createBillingPrefix() {

        blng__BillingPrefix__c billingPrefix = new blng__BillingPrefix__c();
        billingPrefix.blng__BarPrefix__c = 'blng__';
        billingPrefix.blng__DotPrefix__c = 'blng.';
        billingPrefix.blng__RawPrefix__c = 'blng';

        insert billingPrefix;
        return billingPrefix;
    }

    public static List<blng__BillingConfig__c> createBillingConfigs() {
        List<blng__BillingConfig__c> billingConfigs = new List<blng__BillingConfig__c>();

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'CARD_MAPPING',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Payment',
            blng__Description__c = 'Card Mapping',
            blng__FieldType__c = 'String',
            blng__Sequence__c = 2));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'ADVANCED_AR_APPLICATION',
            blng__BooleanValue__c = true,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Advanced AR application',
            blng__FieldType__c = 'Boolean',
            blng__Sequence__c = 2));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'TAX_CALCULATION_BASED_ON',
            blng__BooleanValue__c = false,
            blng__Category__c = 'General',
            blng__Description__c = 'Tax calculation is based on?',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'TaxcCalculationList',
            blng__Sequence__c = 3,
            blng__StringValue__c = 'Order: Account Billing Address'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'ALIGN_BILLDAYOFMONTH_TO_ORDERSTARTDATE',
            blng__BooleanValue__c = true,
            blng__Category__c = 'General',
            blng__Description__c = 'Align Billing day of month to Order start date',
            blng__FieldType__c = 'Boolean',
            blng__Sequence__c = 3));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'PRORATION_TYPE',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Proration type.',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'CalendarDaysList',
            blng__Sequence__c = 3,
            blng__StringValue__c = 'Calendar Days'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'PARTIAL_PERIOD_BILLING_PRORATION',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Partial Proration Type',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'PartialProrationTypeList',
            blng__Sequence__c = 3,
            blng__StringValue__c = 'Month + Daily'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'INVOICE_TO_BE_CHARGED_ON',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Payment',
            blng__Description__c = 'Payment Scheduler to pickup unpaid invoices on OR after',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'PaymentSchedulerList',
            blng__Sequence__c = 2,
            blng__StringValue__c = 'Due Date'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'PERIOD_PRICE_ROUNDING',
            blng__BooleanValue__c = false,
            blng__Category__c = 'General',
            blng__Description__c = 'Billable Unit Price Rounding',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'PeriodPriceRoundingList',
            blng__Sequence__c = 8,
            blng__StringValue__c = 'HALF_UP'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'USAGE_RATING_PROCESS',
            blng__BooleanValue__c = false,
            blng__Category__c = 'General',
            blng__Description__c = 'Usage Rating Process based on',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'UsageRatingProcessList',
            blng__Sequence__c = 9,
            blng__StringValue__c = 'On Trigger'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'BILLING_REMAINDER_PROCESS',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Billing Remainder Process',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'billingRemainderProcessList',
            blng__Sequence__c = 5,
            blng__StringValue__c = 'Last Period'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'REVENUE_REMAINDER_PROCESS',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Revenue Remainder Process',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'RevenueRemainderProcessList',
            blng__Sequence__c = 6,
            blng__StringValue__c = 'Last Period'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'INVOICE_BATCH_SIZE',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Invoice creation batch size',
            blng__FieldType__c = 'Number',
            blng__NumberValue__c = 2000,
            blng__Sequence__c = 7));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'TAXATION_BATCH_SIZE',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Tax processing batch size',
            blng__FieldType__c = 'Number',
            blng__NumberValue__c = 50,
            blng__Sequence__c = 8));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'INVOICE_POST_BATCH_SIZE',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Invoice',
            blng__Description__c = 'Invoice post batch size',
            blng__FieldType__c = 'Number',
            blng__NumberValue__c = 50,
            blng__Sequence__c = 9));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'PAYMENT_BATCH_SIZE',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Payment',
            blng__Description__c = 'Payment creation batch size',
            blng__FieldType__c = 'Number',
            blng__NumberValue__c = 90,
            blng__Sequence__c = 9));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'SAVE_CREDIT_CARD_ON_PAYMENT_PAGE',
            blng__BooleanValue__c = true,
            blng__Category__c = 'Payment',
            blng__Description__c = 'Save credit card details',
            blng__FieldType__c = 'Boolean',
            blng__Sequence__c = 6));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'INSERT_SAMPLE_DATA',
            blng__BooleanValue__c = true,
            blng__Description__c = 'Insert Sample Data',
            blng__FieldType__c = 'Boolean'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'AVALARA_AVATAX',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Tax',
            blng__StringValue__c = 'Avalara AvaTax'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'DISABLE_TRIGGERS',
            blng__BooleanValue__c = false,
            blng__Category__c = 'General',
            blng__Description__c = 'Disable triggers',
            blng__FieldType__c = 'Boolean'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'DO_DEBUG',
            blng__BooleanValue__c = false,
            blng__Category__c = 'General',
            blng__Description__c = 'Enable debugs',
            blng__FieldType__c = 'Boolean'));

        billingConfigs.add(new blng__BillingConfig__c(
            Name = 'PAYMENT_METHOD_DISPLAY',
            blng__BooleanValue__c = false,
            blng__Category__c = 'Payment',
            blng__Description__c = 'Payment Method Display',
            blng__FieldType__c = 'Picklist',
            blng__PicklistIndicator__c = 'PaymentMethodDisplayList',
            blng__Sequence__c = 1,
            blng__StringValue__c = 'Nickname'));

        insert billingConfigs;
        return billingConfigs;
    }

    public static Map<String, SObject> createBillingRules() {

        Map<String, SObject> data = new Map<String, SObject>();

        blng__LegalEntity__c legalEntity = new blng__LegalEntity__c(
            Name = 'Default Legal Entity',
            blng__Active__c = true
        );

        blng__BillingRule__c billingRule = new blng__BillingRule__c(
            Name = 'Combine Partial Periods',
            blng__Active__c = true,
            blng__AmendmentBillCycleDateAlignment__c = 'Do not align amended Order Product',
            blng__GenerateInvoices__c = 'Yes',
            blng__InitialBillingTrigger__c = 'Order Product Activation Date',
            blng__PartialPeriodTreatment__c = 'Combine'
        );

        blng__RevenueRecognitionRule__c revenueRecognitionRule = new blng__RevenueRecognitionRule__c(
            Name = 'Order Based.Full Recognition',
            blng__Active__c = true,
            blng__CreateRevenueSchedule__c = 'No' 
        );

        blng__TaxRule__c taxRule = new blng__TaxRule__c(
            blng__Active__c = true,
            blng__TaxableYesNo__c = 'No' //winter 22
        );

        insert legalEntity;
        insert billingRule;
        insert revenueRecognitionRule;
        insert taxRule;

        data.put('legalEntity', legalEntity);
        data.put('billingRule', billingRule);
        data.put('revenueRecognitionRule', revenueRecognitionRule);
        data.put('taxRule', taxRule);

        return data;
    }


    public static Account createFranchiseAccount() {
        return createFranchiseAccount(true);
    }
    public static Account createFranchiseAccount(Boolean doInsert) {
        //franchise account
        Account account = new Account();
        account.Name = 'Valpak of Wellness - Philadelphia';
        account.AccountNumber = '9999';
        account.BillingCity = 'Springfield';
        account.BillingCountry = 'US';
        account.BillingPostalCode = '19064';
        account.BillingState = 'PA';
        account.BillingStreet = '816 W. Springfield Rd';
        account.Fax = '(610) 543-4079';
        account.Industry = 'Media';
        account.Phone = '(610) 325-3535';
        account.RecordTypeId = util.getRecordType('VP_Franchise');
        account.type = 'Franchise';
        //account.ZVP_Franchise_Using_Billing__c = true;
        account.AccountNumber = '9999';
        account.ZVP_Account_Status__c = 'Active Business';
//        account.ZVP_Franchise_Default_Owner__c = '005d0000005zBHGAA2';
        account.ZVP_Franchise_Status__c = 'Others';
        account.ZVP_Franchise_Support_Team__c = 'Teal';
        account.ZVP_Market_Size__c = 'VP Micro [VE]';
        account.ZVP_Number_of_Active_NTAs__c = 8;
//        account.ZVP_Primary_Contact__c = '005d0000005zBHGAA2'; // user record

        account.ZVP_Status__c = 'Active';

        account.ZVP_Quote_Price_Book__c = Test.getStandardPricebookId();
        account.ZVP_Franchise_Status__c = 'Others';
        account.ZVP_Ops_Rep_Assigned__c = UserInfo.getUserId();
        account.ZVP_AR_Rep_Assigned__c = UserInfo.getUserId();
        if(doInsert) {
            insert account;
        }
        return account;
    }

    public static ZVP_Account_Control__c createAccountControl(Account franchiseAccount, Boolean doInsert) {
        ZVP_Account_Control__c zVPAccountControl = new ZVP_Account_Control__c();
        zVPAccountControl.ZVP_Account__c = franchiseAccount.Id;
        zVPAccountControl.ZVP_External_ID__c = getFakeId(Account.getSObjectType());
        zVPAccountControl.ZVP_NTA_Presentation_Type__c = 'Show NTA Abbreviation';
        zVPAccountControl.ZVP_Invoice_Delivery_Method__c = 'Do Not Send';
        zVPAccountControl.ZVP_Payment_Consent_Start_Date__c = system.today();
        zVPAccountControl.ZVP_Payment_Consent_Template__c = 'ZVP_Payment_Consent_wo_AutoPay';

        if(doInsert) {
            insert zVPAccountControl;
            franchiseAccount.ZVP_Account_Control__c = zVPAccountControl.Id;
            update franchiseAccount;
        }

        return zVPAccountControl;
    }


    public static ZVP_UserStaff__c createZVPUserStaff(Account franchiseAccount, ZVP_Account_Control__c zVPAccountControl, Boolean doInsert) {
        ZVP_UserStaff__c zVPUserStaff = new ZVP_UserStaff__c();
        zVPUserStaff.Name = '99990001';
        zVPUserStaff.ZVP_Account__c = franchiseAccount.Id;
        zVPUserStaff.ZVP_Account_Control__c = zVPAccountControl.Id;
        zVPUserStaff.ZVP_Active__c = true;
        zVPUserStaff.ZVP_Hire_Date__c = Date.newInstance(2018, 1, 1);
        zVPUserStaff.ZVP_Primary_ID__c = 'Y';
        zVPUserStaff.ZVP_Staff_Position__c = 'Sales Representative[S]';
        zVPUserStaff.ZVP_Staff_Type__c = 'Full Time[FT]';

        // Select the franchise owner as the user for this record to allow the value to be defaulted on quote creation
       // zVPUserStaff.ZVP_User__c = [SELECT Id, OwnerId FROM Account WHERE Id = :franchiseAccount.Id].OwnerId;
        zVPUserStaff.ZVP_User__c = UserInfo.getUserId();
        if(doInsert) {
            insert zVPUserStaff;
        }
        return zVPUserStaff;
    }


    public static Account createAccount(Account franchiseAccount) {
        return createAccount(franchiseAccount, true);
    }
    public static Account createAccount(Account franchiseAccount, Boolean doInsert) {

        //account
        Account account = new Account();
        account.Name = 'Test Account';
        account.ZVP_Franchise__c = franchiseAccount.Id;
        //account.AccountNumber = '4453';
        account.type = 'Client';
        account.zvp_external_id__c = '999901234';
        account.BillingCity = 'Springfield';
        account.BillingCountry = 'US';
        account.BillingPostalCode = '19064';
        account.BillingState = 'PA';
        account.BillingStreet = '816 W. Springfield Rd';
        account.Fax = '(610) 543-4079';
        account.Industry = 'Media';
        account.Owner = franchiseAccount.Owner;
        account.Phone = '(610) 325-3535';
        account.ZVP_VIC_Category1__c = 'Dining / Food / Beverage [2]';
        account.ZVP_VIC_Category2__c = 'Beer, Wine, Liquor [16]';
        account.ZVP_Status__c = 'Active';
        account.ZVP_Account_Status__c = 'Active Business';
        account.ZVP_Franchise_Status__c = 'Others';
        if(doInsert) {
            insert account;
        }
        return account;
    }

    public static Contact createContact(Account account) {
        Contact contact = new Contact();
        contact.AccountId = account.Id;
        contact.FirstName = 'Test';
        contact.LastName = 'Contact';
        contact.Email = 'testcontact@test.com';
        insert contact;
        return contact;
    }

    public static AccountContactRole createAccountContactRole(Account account, Contact contact) {
        AccountContactRole accountContactRole = new AccountContactRole();
        accountContactRole.AccountId = account.Id;
        accountContactRole.ContactId = contact.Id;
        accountContactRole.IsPrimary = true;
        accountContactRole.Role = 'Owner';

        insert accountContactRole;
        return accountContactRole;
    }


    public static ChargentBase__Gateway__c createChargentGateway(Account franchiseAccount) {
        ChargentBase__Gateway__c activeCCgateway = new ChargentBase__Gateway__c();
        activeCCgateway.Credit_Card__c = true;
        activeCCgateway.Is_Primary__c = true;
        activeCCgateway.ChargentBase__Active__c = true;
        activeCCgateway.ZVP_Franchise__c = franchiseAccount.Id;
        activeCCgateway.ChargentBase__Available_Payment_Methods__c = 'Credit Card;eCheck';
        activeCCgateway.ChargentBase__Available_PR_Transaction_Types__c = 'Authorize Minimum Amount;Charge Full Amount';
		activeCCgateway.ChargentBase__Default_Payment_Method_for_PC__c = 'Credit Card';
        activeCCgateway.ChargentBase__Default_Payment_Method_for_PR__c = 'Credit Card';
        
        insert activeCCgateway;
        return activeCCgateway;
    }

    public static ChargentOrders__ChargentOrder__c createChargentOrder(Account clientAccount, ChargentBase__Gateway__c chargentGateway, Contact contact) {
        ChargentOrders__ChargentOrder__c chargentOrder = new ChargentOrders__ChargentOrder__c();
        chargentOrder.ChargentOrders__Account__c = clientAccount.Id;
        chargentOrder.ChargentOrders__Gateway__c = chargentGateway.Id;
        chargentOrder.ChargentOrders__Card_Month_Indicator__c = '01';
        chargentOrder.ChargentOrders__Card_Year_Indicator__c = '01';
        chargentOrder.ZVP_Primary__c = true;
        chargentOrder.ZVP_Payment_Collection_Type__c = CPQ_Constants.PMT_COLL_TYPE_STANDARD;
        chargentOrder.ChargentOrders__Manual_Charge__c = true;

        insert chargentOrder;
        return chargentOrder;
    }

    public static ChargentOrders__Payment_Request__c createPaymentRequest(ChargentOrders__ChargentOrder__c order) {
        ChargentOrders__Payment_Request__c paymentRequest = new ChargentOrders__Payment_Request__c();
        paymentRequest.ChargentOrders__ChargentOrder__c = order.Id;
        paymentRequest.Account__c = order.ChargentOrders__Account__c;
//        paymentRequest.ZVP_Account__c = order.ChargentOrders__Account__c; // FIXME: name change was not completed

        insert paymentRequest;
        return paymentRequest;
    }

    public static ChargentOrders__Transaction__c createChargentTransaction(ChargentOrders__ChargentOrder__c order, ChargentBase__Gateway__c chargentGateway, ChargentOrders__Payment_Request__c paymentRequest) {
        ChargentOrders__Transaction__c chargentTransaction = new ChargentOrders__Transaction__c();
        chargentTransaction.ChargentOrders__Order__c = order.Id;
        chargentTransaction.ChargentOrders__Account__c = order.ChargentOrders__Account__c;
        chargentTransaction.ChargentOrders__Gateway__c = chargentGateway.Id;
        chargentTransaction.ChargentOrders__Payment_Request__c = paymentRequest.Id;
        chargentTransaction.ChargentOrders__Payment_Method__c = 'Credit Card';
        chargentTransaction.ChargentOrders__Credit_Card_Type__c = 'Visa';
        chargentTransaction.ChargentOrders__Type__c = 'Charge';
        chargentTransaction.ChargentOrders__Response_Status__c = 'Approved';
        chargentTransaction.ChargentOrders__Card_Last_4__c = '0001';
        chargentTransaction.ChargentOrders__Amount__c = 100;

        insert chargentTransaction;
        return chargentTransaction;
    }

    public static Opportunity createOppty(Account account) {
        //Oppty
        Opportunity opportunity = new Opportunity();
        opportunity.Name = 'Test Opp';
        opportunity.AccountId = account.Id;
        opportunity.CloseDate = Date.today().addDays(1);
        opportunity.Description = 'Created via Quick Quote';
        opportunity.RecordTypeId = util.getRecordType('ZVP_Franchise_Opportunity');
        opportunity.Pricebook2Id = Test.getStandardPricebookId();
        opportunity.SBQQ__QuotePricebookId__c = Test.getStandardPricebookId();
        opportunity.StageName = 'Planning';
        opportunity.Type = 'New Business';
        opportunity.ZVP_AM_All_Fields_Checks_Completed__c = true;
        opportunity.sbaa__StepApproved__c = true;

        insert opportunity;
        return opportunity;
    }


    public static SBQQ__Quote__c createQuote(Opportunity oppty, Account account, Contact contact) {

        SBQQ__Quote__c quote = new SBQQ__Quote__c();
        quote.RecordTypeId = util.getRecordType('ZVP_Franchise_CPQ_Working_Quote');
        quote.SBQQ__Primary__c = true;
        quote.SBQQ__Type__c = 'Quote';
        quote.SBQQ__Status__c = 'Draft';
        quote.SBQQ__Account__c = account.Id;
        quote.SBQQ__ExpirationDate__c = oppty.CloseDate;
        quote.SBQQ__BillingCity__c = 'Aurora';
        quote.SBQQ__BillingCountry__c = 'US';
        quote.SBQQ__BillingName__c = 'H & R BLOCK CENTRAL DENVER';
        quote.SBQQ__BillingPostalCode__c = '80014';
        quote.SBQQ__BillingState__c = 'CO';
        quote.SBQQ__BillingStreet__c = '13693 E. Iliff Ave Ste 110';
        quote.SBQQ__Opportunity2__c = oppty.Id;
        quote.SBQQ__PriceBook__c = Test.getStandardPricebookId();
        quote.SBQQ__PricebookId__c = Test.getStandardPricebookId();
        quote.SBQQ__PrimaryContact__c = contact.Id;
//         quote.SBQQ__QuoteTemplateId__c = 'a3cW0000000B9YI';
//         quote.SBQQ__SalesRep__c = '005d0000000gHptAAE';
        quote.SBQQ__ShippingCity__c = 'Aurora';
        quote.SBQQ__ShippingCountry__c = 'US';
        quote.SBQQ__ShippingName__c = 'H & R BLOCK CENTRAL DENVER';
        quote.SBQQ__ShippingPostalCode__c = '80014';
        quote.SBQQ__ShippingState__c = 'CO';
        quote.SBQQ__ShippingStreet__c = '13693 E. Iliff Ave Ste 110';
        quote.SBQQ__StartDate__c = Date.today();
        quote.SBQQ__SubscriptionTerm__c = 12;
        quote.ZVP_Lines_Requiring_Approval__c = 0;

        insert quote;
        return quote;
    }

    public static Product2 createProduct() {
        //product
        Product2 product = new Product2(Name = 'Test Product');
        insert product;
        return product;
    }

    
    public static List<Product2> createProductsAsBundle(blng__BillingRule__c billingRule, blng__RevenueRecognitionRule__c revenueRecognitionRule, blng__TaxRule__c taxRule) {
        List<Product2> products = new List<Product2>();



        products.add(new Product2(
            Name = 'Single Panel Insert w/Dig',
            Description = 'Single Panel Insert w/ Digital',
            Family = 'Valpak Print',
            IsActive = true,
            ProductCode = 'Wrapper_Bundle_Single_Panel_Dig',
            QuantityUnitOfMeasure = 'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c = 'Default',
            SBQQ__AssetConversion__c = 'One per unit',
            SBQQ__BillingFrequency__c = 'Monthly',
            SBQQ__BillingType__c = 'Advance',
            SBQQ__BlockPricingField__c = 'Quantity',
            SBQQ__ChargeType__c = 'Recurring',
            SBQQ__ConfigurationEvent__c = 'Always',
            SBQQ__ConfigurationType__c = 'Allowed',
            SBQQ__DefaultQuantity__c = 1,
            SBQQ__OptionLayout__c = 'Tabs',
            SBQQ__PriceEditable__c = true,
            SBQQ__PricingMethod__c = 'List',
            SBQQ__QuantityScale__c = 0,
            SBQQ__SortOrder__c = 1,
            SBQQ__SubscriptionBase__c = 'List',
            SBQQ__SubscriptionPricing__c = 'Fixed Price',
            SBQQ__SubscriptionTerm__c = 1,
            SBQQ__SubscriptionType__c = 'Renewable',
            blng__BillingRule__c = billingRule.Id,
            blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
            blng__TaxRule__c = taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c = -8,
            ZVP_Invoice_Offset_From_Date__c = 'Mail Date'
            )
        );

        products.add(new Product2(
                Name = 'Single Panel Insert 2-Sided',
                Description = 'Coupon, Premium, 4/4, Coated',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'CP44',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Default',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityScale__c = 0,
                SBQQ__SortOrder__c = 6,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Distribution_Selection__c = true,
                ZVP_Quantity_Increments__c = 10000,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Line_Needs_Sales_Line_Header__c = true,
                ZVP_Invoice_Offset_Number_Days__c = -8,
                ZVP_Invoice_Offset_From_Date__c = 'Mail Date',
                ZVP_Versioning__c = true
        ));

        products.add(new Product2(
            Name = 'Local',
            Description = 'Coupon, Premium, 4/4, Coated Local',
            Family = 'Valpak Print',
            IsActive = true,
            ProductCode = 'CP44_Local',
            QuantityUnitOfMeasure = 'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
            SBQQ__AssetConversion__c = 'One per quote line',
            SBQQ__BlockPricingField__c = 'Quantity',
            SBQQ__ChargeType__c = 'One-Time',
            SBQQ__Component__c = true,
            SBQQ__DefaultQuantity__c = 1,
            SBQQ__OptionSelectionMethod__c = 'Click',
            SBQQ__PriceEditable__c = true,
            SBQQ__PricingMethod__c = 'List',
            SBQQ__QuantityEditable__c = true,
            SBQQ__QuantityScale__c = 0,
            SBQQ__SubscriptionBase__c = 'List',
            SBQQ__SubscriptionType__c = 'Renewable',
            ZVP_Quantity_Increments__c = 10000,
            blng__BillingRule__c = billingRule.Id,
            blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
            blng__TaxRule__c = taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c = -8,
            ZVP_Invoice_Offset_From_Date__c = 'Mail Date'
            )
        );

        products.add(new Product2(
                Name = 'Outbound',
                Description = 'Coupon, Premium, 4/4, Coated Outbound',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'CP44_Outbound',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'One-Time',
                SBQQ__Component__c = true,
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__OptionSelectionMethod__c = 'Click',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Quantity_Increments__c = 10000,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Invoice_Offset_Number_Days__c = -8,
                ZVP_Invoice_Offset_From_Date__c = 'Mail Date')
        );

        products.add(new Product2(
                Name = 'Digital Package',
                Description = 'Digital Package',
                Family = 'Valpak Digital',
                IsActive = true,
                ProductCode = 'Digital_Package',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetAmendmentBehavior__c = 'Default',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Sections',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'Renewable',
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Invoice_Offset_Number_Days__c = 0,
                ZVP_Invoice_Offset_From_Date__c = 'Today')
        );

        
         products.add(new Product2(
                Name = 'Campaign Set Up Fee',
                Description = 'Campaign Set Up Fee',
                Family = 'Other',
                IsActive = true,
                ProductCode = 'Artwork_Initiation_Fee',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                SBQQ__AssetConversion__c = 'One per quote line',
                
                SBQQ__ChargeType__c = 'One-Time',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Disabled',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Sections',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'One-time',
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Invoice_Offset_Number_Days__c = 0,
                ZVP_Invoice_Offset_From_Date__c = 'Today')
        );

        
        
        


        insert products;

        List<SBQQ__ProductOption__c> productOptions = new List<SBQQ__ProductOption__c>();
        // CP44&Dig Bund->CP44
        productOptions.add(new SBQQ__ProductOption__c(
            SBQQ__ConfiguredSKU__c = products[0].Id,
            SBQQ__Number__c = 1,
            SBQQ__OptionalSKU__c = products[1].Id,
            SBQQ__QuantityEditable__c = true,
            SBQQ__Quantity__c = 1,
            SBQQ__Selected__c = true,
            SBQQ__Type__c = 'Related Product'
        ));

        // CP44->Local
        productOptions.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = products[1].Id,
                SBQQ__Number__c = 2,
                SBQQ__OptionalSKU__c = products[2].Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = true,
                ZVP_Distribution_Type__c = 'Local',
                SBQQ__Type__c = 'Related Product'
        ));
        // CP44->Outbound
        productOptions.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = products[1].Id,
                SBQQ__Number__c = 3,
                SBQQ__OptionalSKU__c = products[3].Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = true,
                ZVP_Distribution_Type__c = 'Outbound',
                SBQQ__Type__c = 'Related Product'
        ));

        // CP44&Dig Bund->Dig
        productOptions.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = products[0].Id,
                SBQQ__Number__c = 4,
                SBQQ__OptionalSKU__c = products[4].Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = true,
                SBQQ__Type__c = 'Related Product'
        ));

        insert productOptions;

        return products;
    }
    // These are Clipper Products and Options for Multiple Purposes
    public static List<Product2> createClipperProductsAsBundle(blng__BillingRule__c billingRule, blng__RevenueRecognitionRule__c revenueRecognitionRule, blng__TaxRule__c taxRule) {
        List<Product2> products = new List<Product2>();


        // On-Page Bundle and Off-Page Bundle
        products.add(new Product2(
            Name	=	'Clipper On Page',
            Description	=	'Magazine Pages that are Printed, Bound, and Mailed',
            Family	=	'Clipper Print',
            IsActive	=	TRUE,
            ProductCode	=	'CL-ONPAGE',
            QuantityUnitOfMeasure	=	'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Allowed',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Tabs',
            SBQQ__PriceEditable__c	=	FALSE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	1,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'Fixed Price',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date',
            ZVP_Line_Needs_Sales_Line_Header__c = true
            )
        );

        products.add(new Product2(
            Name	=	'Half Page',
            Description	=	'Half Page',
            Family	=	'Clipper Print',
            IsActive	=	TRUE,
            ProductCode	=	'CL-HHP',
            QuantityUnitOfMeasure	=	'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Allowed',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Sections',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Brands_Allowed__c   = 'Clipp [01]',
            ZVP_Promos_Allowed__c   = 'Standard, CCO',
            ZVP_Quantity_Increments__c = 1000,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date',
            ZVP_Deadline_Type__c = 'OnPage'

            
        ));

        products.add(new Product2(
            Name	=	'Local Flavor Online Coupon',
            Description	=	'Local Flavor Online Coupon',
            Family	=	'Clipper Digital',
            IsActive	=	TRUE,
            ProductCode	=	'CL-LOCFLAVOR',
            QuantityUnitOfMeasure	=	'Each',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'',
            SBQQ__ConfigurationType__c	=	'',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	0,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'

            )
        );

        products.add(new Product2(
            Name	=	'CCO Deal',
            Description	=	'CCO Deal',
            Family	=	'Clipper Digital',
            IsActive	=	TRUE,
            ProductCode	=	'CL-CCODEAL',
            QuantityUnitOfMeasure	=	'Each',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Required',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Sections',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	0,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'
        )
        );

        products.add(new Product2(
            Name	=	'Clipper Off Page',
            Description	=	'Products Printed & inserted in between Magazine Pages  as part of Magazine publication',
            Family	=	'Clipper Print',
            IsActive	=	TRUE,
            ProductCode	=	'CL-OFFPAGE',
            QuantityUnitOfMeasure	=	'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Allowed',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Tabs',
            SBQQ__PriceEditable__c	=	FALSE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	2,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'Fixed Price',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            blng__BillingRule__c	=	billingRule.Id,
            ZVP_Quantity_Increments__c = 1,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date',
            ZVP_Line_Needs_Sales_Line_Header__c = true,
            ZVP_Deadline_Type__c = 'OffPage'
        )
        );
        products.add(new Product2(
            Name	=	'Extended Inside Postcard',
            Description	=	'Extended Inside Postcard',
            Family	=	'Clipper Print',
            IsActive	=	TRUE,
            ProductCode	=	'CL-EIP',
            QuantityUnitOfMeasure	=	'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Required',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Sections',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	3,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            ZVP_Brands_Allowed__c   = 'Clipp [01]',
            ZVP_Promos_Allowed__c   = 'Standard, CCO',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	0,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1000,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date',
            ZVP_Deadline_Type__c = 'OffPage'

            )
        );
        products.add(new Product2(
            Name	=	'Clipper Digital',
            Description	=	'Call Tracking, Local Flavor Online Coupon, CCO Deals Independent w/o any Print',
            Family	=	'Clipper Digital',
            IsActive	=	TRUE,
            ProductCode	=	'CL-DIGITAL',
            QuantityUnitOfMeasure	=	'Each',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Allowed',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Tabs',
            SBQQ__PriceEditable__c	=	FALSE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	5,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'Fixed Price',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'


            )
        );
        products.add(new Product2(
            Name	=	'Call Tracking',
            Description	=	'Clipper Call Tracking',
            Family	=	'Clipper Digital',
            IsActive	=	TRUE,
            ProductCode	=	'CL-CTCONVIRZA',
            QuantityUnitOfMeasure	=	'Each',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'Monthly',
            SBQQ__BillingType__c	=	'Advance',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'Recurring',
            SBQQ__ConfigurationEvent__c	=	'',
            SBQQ__ConfigurationType__c	=	'',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	5,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'Fixed Price',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'

            )
        );
        products.add(new Product2(
            Name	=	'Connected TV',
            Description	=	'Connected TV',
            Family	=	'Clipper Digital',
            IsActive	=	TRUE,
            ProductCode	=	'CL-CTV',
            QuantityUnitOfMeasure	=	'Each',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'',
            SBQQ__ConfigurationType__c	=	'',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	0,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'


            )
        );
        
        products.add(new Product2(
            Name	=	'Client Copies',
            Description	=	'Client Copies',
            Family	=	'Other',
            IsActive	=	TRUE,
            ProductCode	=	'CL-CC',
            QuantityUnitOfMeasure	=	'Each',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'',
            SBQQ__ConfigurationType__c	=	'',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	0,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'
            )
        );

        products.add(new Product2(
            Name	=	'Clipper LDP Postcard',
            Description	=	'LDP',
            Family	=	'Clipper Print',
            IsActive	=	TRUE,
            ProductCode	=	'CL-LDPP',
            QuantityUnitOfMeasure	=	'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Allowed',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Tabs',
            SBQQ__PriceEditable__c	=	FALSE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	1,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'Fixed Price',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date',
            ZVP_Line_Needs_Sales_Line_Header__c = true,
            ZVP_Deadline_Type__c = 'OffPage'
            )
        );

        
        products.add(new Product2(
            Name	=	'LDP-C Postcard',
            Description	=	'LDP-C Postcard',
            Family	=	'Clipper Print',
            IsActive	=	TRUE,
            ProductCode	=	'CL-LDPC',
            QuantityUnitOfMeasure	=	'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Allowed',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Sections',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            ZVP_Brands_Allowed__c   = 'Clipp [01]',
            ZVP_Promos_Allowed__c   = 'Standard, CCO',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1000,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'

            
        ));

        products.add(new Product2(
            Name	=	'LDP Posatge',
            Description	=	'LDP Posatge',
            Family	=	'Clipper Print',
            IsActive	=	TRUE,
            ProductCode	=	'CL-LDP_Postage',
            QuantityUnitOfMeasure	=	'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c	=	'Allow Refund',
            SBQQ__AssetConversion__c	=	'One per quote line',
            SBQQ__BillingFrequency__c	=	'',
            SBQQ__BillingType__c	=	'',
            SBQQ__BlockPricingField__c	=	'Quantity',
            SBQQ__ChargeType__c	=	'One-Time',
            SBQQ__ConfigurationEvent__c	=	'Always',
            SBQQ__ConfigurationType__c	=	'Allowed',
            SBQQ__DefaultQuantity__c	=	1,
            SBQQ__OptionLayout__c	=	'Sections',
            SBQQ__PriceEditable__c	=	TRUE,
            SBQQ__PricingMethod__c	=	'List',
            SBQQ__QuantityScale__c	=	0,
            SBQQ__SortOrder__c	=	0,
            SBQQ__SubscriptionBase__c	=	'List',
            SBQQ__SubscriptionPricing__c	=	'',
            SBQQ__SubscriptionTerm__c	=	1,
            SBQQ__SubscriptionType__c	=	'Renewable',
            ZVP_Quantity_Increments__c = 1000,
            blng__BillingRule__c	=	billingRule.Id,
            blng__RevenueRecognitionRule__c	=	revenueRecognitionRule.Id,
            blng__TaxRule__c	=	taxRule.Id,
            ZVP_Invoice_Offset_Number_Days__c	=	-8,
            ZVP_Invoice_Offset_From_Date__c	=	'Mail Date'

            
        ));
        

        insert products;

        List<SBQQ__ProductOption__c> productOptions = new List<SBQQ__ProductOption__c>();
        // On-Page -> Half
        productOptions.add(new SBQQ__ProductOption__c(
            SBQQ__ConfiguredSKU__c = products[0].Id,
            SBQQ__Number__c = 1,
            SBQQ__OptionalSKU__c = products[1].Id,
            SBQQ__QuantityEditable__c = true,
            SBQQ__Quantity__c = 1,
            SBQQ__Selected__c = true,
            ZVP_Distribution_Type__c = 'Outbound',
            SBQQ__Type__c = 'Related Product'
        ));
        
        // On-Page -> Local Flavor
        productOptions.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = products[0].Id,
                SBQQ__Number__c = 2,
                SBQQ__OptionalSKU__c = products[2].Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = true,
                SBQQ__Type__c = 'Related Product'
        ));
        // On-Page -> CCO Deal
        productOptions.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = products[0].Id,
                SBQQ__Number__c = 3,
                SBQQ__OptionalSKU__c = products[3].Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = true,
                SBQQ__Type__c = 'Related Product'
        ));

    // Off-Page -> VS
    productOptions.add(new SBQQ__ProductOption__c(
        SBQQ__ConfiguredSKU__c = products[4].Id,
        SBQQ__Number__c = 1,
        SBQQ__OptionalSKU__c = products[5].Id,
        SBQQ__QuantityEditable__c = true,
        SBQQ__Quantity__c = 1,
        SBQQ__Selected__c = true,
        ZVP_Distribution_Type__c = 'Outbound',
        SBQQ__Type__c = 'Related Product'
    ));

    // Off-Page -> Local Flavor
    productOptions.add(new SBQQ__ProductOption__c(
            SBQQ__ConfiguredSKU__c = products[4].Id,
            SBQQ__Number__c = 2,
            SBQQ__OptionalSKU__c = products[2].Id,
            SBQQ__QuantityEditable__c = true,
            SBQQ__Quantity__c = 1,
            SBQQ__Selected__c = true,
            SBQQ__Type__c = 'Related Product'
    ));
    // Off-Page -> CCO Deal
    productOptions.add(new SBQQ__ProductOption__c(
            SBQQ__ConfiguredSKU__c = products[4].Id,
            SBQQ__Number__c = 3,
            SBQQ__OptionalSKU__c = products[3].Id,
            SBQQ__QuantityEditable__c = true,
            SBQQ__Quantity__c = 1,
            SBQQ__Selected__c = true,
            SBQQ__Type__c = 'Related Product'
    ));
    // Off-Page -> Client Copy
    productOptions.add(new SBQQ__ProductOption__c(
        SBQQ__ConfiguredSKU__c = products[4].Id,
        SBQQ__Number__c = 4,
        SBQQ__OptionalSKU__c = products[9].Id,
        SBQQ__QuantityEditable__c = true,
        SBQQ__Quantity__c = 1,
        SBQQ__Selected__c = true,
        SBQQ__Type__c = 'Related Product'
    ));
    // Dig -> Call Tracking
    productOptions.add(new SBQQ__ProductOption__c(
        SBQQ__ConfiguredSKU__c = products[6].Id,
        SBQQ__Number__c = 1,
        SBQQ__OptionalSKU__c = products[7].Id,
        SBQQ__QuantityEditable__c = true,
        SBQQ__Quantity__c = 1,
        SBQQ__Selected__c = true,
        SBQQ__Type__c = 'Related Product'
    ));

    // Dig -> CTV
    productOptions.add(new SBQQ__ProductOption__c(
            SBQQ__ConfiguredSKU__c = products[6].Id,
            SBQQ__Number__c = 2,
            SBQQ__OptionalSKU__c = products[8].Id,
            SBQQ__QuantityEditable__c = true,
            SBQQ__Quantity__c = 1,
            SBQQ__Selected__c = true,
            SBQQ__Type__c = 'Related Product'
    ));
    
    // LDP -> LDPC
    productOptions.add(new SBQQ__ProductOption__c(
        SBQQ__ConfiguredSKU__c = products[10].Id,
        SBQQ__Number__c = 1,
        SBQQ__OptionalSKU__c = products[11].Id,
        SBQQ__QuantityEditable__c = true,
        SBQQ__Quantity__c = 1,
        SBQQ__Selected__c = true,
        ZVP_Distribution_Type__c = 'Outbound',
        SBQQ__Type__c = 'Related Product'
    ));

    // LDP -> LDP Postage
    productOptions.add(new SBQQ__ProductOption__c(
        SBQQ__ConfiguredSKU__c = products[10].Id,
        SBQQ__Number__c = 1,
        SBQQ__OptionalSKU__c = products[12].Id,
        SBQQ__QuantityEditable__c = true,
        SBQQ__Quantity__c = 1,
        SBQQ__Selected__c = true,
        ZVP_Distribution_Type__c = 'Outbound',
        SBQQ__Type__c = 'Related Product'
    ));
    

        insert productOptions;

        return products;
    }

    public static List<Product2> createProductsAsBundle2( List<Product2> products) {
        /*
        List<Product2> products = new List<Product2>();



        products.add(new Product2(
                Name = 'Single Panel Insert 2-Sided',
                Description = 'Coupon, Premium, 4/4, Coated',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'CP44',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Default',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityScale__c = 0,
                SBQQ__SortOrder__c = 6,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Distribution_Selection__c = true,
                ZVP_Quantity_Increments__c = 10000,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Line_Needs_Sales_Line_Header__c = true
        ));

        products.add(new Product2(
                Name = 'Local',
                Description = 'Coupon, Premium, 4/4, Coated Local',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'CP44_Local',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'One-Time',
                SBQQ__Component__c = true,
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__OptionSelectionMethod__c = 'Click',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Quantity_Increments__c = 10000,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id)
        );

        products.add(new Product2(
                Name = 'Outbound',
                Description = 'Coupon, Premium, 4/4, Coated Outbound',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'CP44_Outbound',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'One-Time',
                SBQQ__Component__c = true,
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__OptionSelectionMethod__c = 'Click',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Quantity_Increments__c = 10000,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id)
        );

        insert products;
*/

        List<SBQQ__ProductOption__c> productOptions = new List<SBQQ__ProductOption__c>();

        // CP44->Local
        productOptions.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = products[1].Id,
                SBQQ__Number__c = 1,
                SBQQ__OptionalSKU__c = products[2].Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = true,
                SBQQ__Type__c = 'Related Product',
                ZVP_Distribution_Type__c = 'Local'
        ));
        // CP44->Outbound
        productOptions.add(new SBQQ__ProductOption__c(
                SBQQ__ConfiguredSKU__c = products[1].Id,
                SBQQ__Number__c = 2,
                SBQQ__OptionalSKU__c = products[3].Id,
                SBQQ__QuantityEditable__c = true,
                SBQQ__Quantity__c = 1,
                SBQQ__Selected__c = true,
                SBQQ__Type__c = 'Related Product',
                ZVP_Distribution_Type__c = 'Outbound'
        ));



        insert productOptions;

        return products;
    }

    public static List<Product2> createProducts(blng__BillingRule__c billingRule, blng__RevenueRecognitionRule__c revenueRecognitionRule, blng__TaxRule__c taxRule) {
        List<Product2> products = new List<Product2>();
        /*
        1.  CP44 Bundle w/Dig
        2. CP44
        3. CP44 Local
        4. CP44 Outbound
        5. Digital Package
        6. Call Tracking
         */

        products.add(new Product2(
                Name = 'Single Panel Insert w/Dig',
                Description = 'Single Panel Insert w/ Digital',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'Wrapper_Bundle_Single_Panel_Dig',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Default',
                SBQQ__AssetConversion__c = 'One per unit',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__OptionLayout__c = 'Tabs',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityScale__c = 0,
                SBQQ__SortOrder__c = 1,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'Renewable',
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id)
        );

        products.add(new Product2(
                Name = 'Single Panel Insert 2-Sided',
                Description = 'Coupon, Premium, 4/4, Coated',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'CP44',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Default',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityScale__c = 0,
                SBQQ__SortOrder__c = 6,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Distribution_Selection__c = true,
                ZVP_Quantity_Increments__c = 10000,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Line_Needs_Sales_Line_Header__c = true,
                ZVP_Send_to_VPO__c = true,
                ZVP_Deadline_Type__c = 'Signature'
        ));

        products.add(new Product2(
            Name = 'Local',
            Description = 'Coupon, Premium, 4/4, Coated Local',
            Family = 'Valpak Print',
            IsActive = true,
            ProductCode = 'CP44_Local',
            QuantityUnitOfMeasure = 'Printed Pieces',
            SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
            SBQQ__AssetConversion__c = 'One per quote line',
            SBQQ__BlockPricingField__c = 'Quantity',
            SBQQ__ChargeType__c = 'One-Time',
            SBQQ__Component__c = true,
            SBQQ__DefaultQuantity__c = 1,
            SBQQ__OptionSelectionMethod__c = 'Click',
            SBQQ__PriceEditable__c = true,
            SBQQ__PricingMethod__c = 'List',
            ZVP_Default_Commission_Group__c = 'Valpak Local',
            SBQQ__QuantityEditable__c = true,
            SBQQ__QuantityScale__c = 0,
            SBQQ__SubscriptionBase__c = 'List',
            SBQQ__SubscriptionType__c = 'Renewable',
            ZVP_Quantity_Increments__c = 10000,
            blng__BillingRule__c = billingRule.Id,
            blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
            blng__TaxRule__c = taxRule.Id,
            ZVP_Send_to_VPO__c = true,
            ZVP_Commissionable__c = true,
            ZVP_Deadline_Type__c = 'Signature' )
        );



        products.add(new Product2(
                Name = 'Outbound',
                Description = 'Coupon, Premium, 4/4, Coated Outbound',
                Family = 'Valpak Print',
                IsActive = true,
                ProductCode = 'CP44_Outbound',
                QuantityUnitOfMeasure = 'Printed Pieces',
                SBQQ__AssetAmendmentBehavior__c = 'Allow Refund',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'One-Time',
                SBQQ__Component__c = true,
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__OptionSelectionMethod__c = 'Click',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                ZVP_Default_Commission_Group__c = 'Valpak Local',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Quantity_Increments__c = 10000,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Send_to_VPO__c = true,
                ZVP_Commissionable__c = true,
                ZVP_Deadline_Type__c = 'Signature' )
        );


        products.add(new Product2(
                Name = 'Digital Package',
                Description = 'Digital_Package',
                Family = 'Valpak Digital',
                IsActive = true,
                ProductCode = 'Digital Package',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetAmendmentBehavior__c = 'Default',
                SBQQ__AssetConversion__c = 'One per quote line',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Sections',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                ZVP_Default_Commission_Group__c = 'Valpak Digital',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'Renewable',
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Send_to_VPO__c = true,
                ZVP_Commissionable__c = true )
        );

        products.add(new Product2(
                Name = 'Call Tracking',
                Description = 'Call Tracking Products',
                Family = 'Valpak Digital',
                IsActive = true,
                ProductCode = 'Call_Tracking',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetConversion__c = 'One per unit',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Tabs',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                ZVP_Default_Commission_Group__c = 'Call Tracking',
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'Renewable',
                ZVP_Non_Promotional_Price__c = true,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Send_to_VPO__c = true,
                ZVP_Commissionable__c = true )
        );

        products.add(new Product2(
                Name = 'Go Live Balance Forward',
                Description = 'Go Live Balance Forward',
                Family = 'Other',
                IsActive = true,
                ProductCode = 'Go_Live_Balance_Forward',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetConversion__c = 'One per unit',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Tabs',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'One-time',
                ZVP_Non_Promotional_Price__c = true,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Commissionable__c = true,
                ZVP_Default_Commission_Group__c = '')
        );
        
        products.add(new Product2(
            Name = 'Display Overlay',
            Description = 'Display Overlay',
            Family = 'Valpak Digital',
            IsActive = true,
            ProductCode = 'Overlay_Display',
            QuantityUnitOfMeasure = 'Each',
            SBQQ__AssetConversion__c = 'One per unit',
            SBQQ__BillingFrequency__c = 'Monthly',
            SBQQ__BillingType__c = 'Advance',
            SBQQ__BlockPricingField__c = 'Quantity',
            SBQQ__ChargeType__c = 'Recurring',
            SBQQ__DefaultQuantity__c = 1,
            SBQQ__HasConfigurationAttributes__c = false,
            SBQQ__OptionLayout__c = 'Sections',
            SBQQ__PriceEditable__c = true,
            SBQQ__PricingMethod__c = 'List',
            SBQQ__SubscriptionBase__c = 'List',
            SBQQ__SubscriptionPricing__c = 'Fixed Price',
            SBQQ__SubscriptionTerm__c = 1,
            SBQQ__SubscriptionType__c = 'Renewable',
            ZVP_Non_Promotional_Price__c = true,
            blng__BillingRule__c = billingRule.Id,
            blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
            blng__TaxRule__c = taxRule.Id,
        	ZVP_Product_Type__c = 'DigitalProducts[6]')
             );
        
             
         products.add(new Product2(
                Name = 'Campaign Set Up Fee',
                Description = 'Campaign Set Up Fee',
                Family = 'Other',
                IsActive = true,
                ProductCode = 'Artwork_Initiation_Fee',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetAmendmentBehavior__c = 'Default',
                SBQQ__AssetConversion__c = 'One per quote line',
                
                SBQQ__ChargeType__c = 'One-Time',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Disabled',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Sections',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__QuantityEditable__c = true,
                SBQQ__QuantityScale__c = 0,
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'One-time',
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Invoice_Offset_Number_Days__c = 0,
                ZVP_Invoice_Offset_From_Date__c = 'Today')
        );

        
/*
        products.add(new Product2(
                Name = 'Surcharge',
                Description = 'Surcharge',
                Family = 'Other',
                IsActive = true,
                ProductCode = 'Surcharge',
                QuantityUnitOfMeasure = 'Each',
                SBQQ__AssetConversion__c = 'One per unit',
                SBQQ__BillingFrequency__c = 'Monthly',
                SBQQ__BillingType__c = 'Advance',
                SBQQ__BlockPricingField__c = 'Quantity',
                SBQQ__ChargeType__c = 'Recurring',
                SBQQ__ConfigurationEvent__c = 'Always',
                SBQQ__ConfigurationType__c = 'Allowed',
                SBQQ__DefaultQuantity__c = 1,
                SBQQ__HasConfigurationAttributes__c = true,
                SBQQ__OptionLayout__c = 'Tabs',
                SBQQ__PriceEditable__c = true,
                SBQQ__PricingMethod__c = 'List',
                SBQQ__SubscriptionBase__c = 'List',
                SBQQ__SubscriptionPricing__c = 'Fixed Price',
                SBQQ__SubscriptionTerm__c = 1,
                SBQQ__SubscriptionType__c = 'One-time',
                ZVP_Non_Promotional_Price__c = true,
                blng__BillingRule__c = billingRule.Id,
                blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
                blng__TaxRule__c = taxRule.Id,
                ZVP_Commissionable__c = true,
                ZVP_Default_Commission_Group__c = '')
        );
*/
        /*products.add(new Product2(
            Name = 'Miscellaneous',
            Description = 'Miscellaneous Charge',
            Family = 'Other',
            IsActive = true,
            ProductCode = 'Misc_Charge',
            QuantityUnitOfMeasure = 'Each',
            SBQQ__AssetConversion__c = 'One per unit',
            SBQQ__BillingFrequency__c = 'Monthly',
            SBQQ__BillingType__c = 'Advance',
            SBQQ__BlockPricingField__c = 'Quantity',
            SBQQ__ChargeType__c = 'Recurring',
            SBQQ__ConfigurationEvent__c = 'Always',
            SBQQ__ConfigurationType__c = 'Allowed',
            SBQQ__DefaultQuantity__c = 1,
            SBQQ__HasConfigurationAttributes__c = true,
            SBQQ__OptionLayout__c = 'Tabs',
            SBQQ__PriceEditable__c = true,
            SBQQ__PricingMethod__c = 'List',
            SBQQ__SubscriptionBase__c = 'List',
            SBQQ__SubscriptionPricing__c = 'Fixed Price',
            SBQQ__SubscriptionTerm__c = 1,
            SBQQ__SubscriptionType__c = 'Renewable',
            ZVP_Non_Promotional_Price__c = true,
            blng__BillingRule__c = billingRule.Id,
            blng__RevenueRecognitionRule__c = revenueRecognitionRule.Id,
            blng__TaxRule__c = taxRule.Id)
        );*/

        insert products;
        return products;
    }


    public static List<PricebookEntry> createPriceBookEntries(List<Product2> products) {
        List<PricebookEntry> pbe = new List<PricebookEntry>();
        for(Product2 p : products) {
            // TODO: refactor to bulkify
            pbe.add(createPriceBookEntry(p));
        }
        insert pbe;
        return pbe;
    }

    public static PricebookEntry createPriceBookEntry(Product2 product) {
        //pricebook entry
        PricebookEntry testPbEntry = new PricebookEntry();
        testPbEntry.Pricebook2Id = Test.getStandardPricebookId();
        testPbEntry.Product2Id = product.Id;
        testPbEntry.UnitPrice = 10;
        testPbEntry.IsActive = true;
        testPbEntry.ZVP_ATGExternalId__c = product.Id;
        if ( product.ProductCode	==	'CL-HHP' ){
            testPbEntry.ZVP_Auto_Ad_Request_Case__c = true;
        }
        
        return testPbEntry;
    }

    public static ZVP_Category_Confidence__c createCCG(Product2 product) {

        //category confidence
        ZVP_Category_Confidence__c testCategoryConfidence = new ZVP_Category_Confidence__c();
        testCategoryConfidence.ZVP_Frequency__c = 4;
        testCategoryConfidence.ZVP_Product__c = product.Id;
        testCategoryConfidence.ZVP_Quantity__c = 6;
        //testCategoryConfidence.ZVP_Region__c = 'S';
        testCategoryConfidence.ZVP_Category__c = 'Dining / Food / Beverage [2]';
        testCategoryConfidence.ZVP_Sub_Category__c = 'Beer, Wine, Liquor [16]';
        //testCategoryConfidence.ZVP_Region__c = 'S';
        testCategoryConfidence.ZVP_Valid_From__c = Date.today().addDays(-30);
        testCategoryConfidence.ZVP_Valid_To__c = Date.today().addDays(90);
        insert testCategoryConfidence;
        return testCategoryConfidence;
    }

    public static List<SBQQ__QuoteLine__c> createQuoteLines(SBQQ__Quote__c quote, List<Product2> products, Boolean doInsert) {
        return createQuoteLines(quote, products, doInsert, 1, 1);
    }
    public static List<SBQQ__QuoteLine__c> createQuoteLines(SBQQ__Quote__c quote, List<Product2> products, Boolean doInsert, Decimal qty, Decimal unitPrice) {
        List<SBQQ__QuoteLine__c> quoteLines = new List<SBQQ__QuoteLine__c>();

        Integer i = 1;

        for(Product2 product : products) {
            if ( product.Name == 'Go Live Balance Forward') continue;

            quoteLines.add(new SBQQ__QuoteLine__c(
                SBQQ__BillingFrequency__c = product.SBQQ__BillingFrequency__c,
                SBQQ__BillingType__c = product.SBQQ__BillingType__c,
                SBQQ__Bundle__c = false,
                SBQQ__ChargeType__c = product.SBQQ__ChargeType__c,
                SBQQ__PricingMethod__c = product.SBQQ__PricingMethod__c,
                SBQQ__ComponentListTotal__c = qty * unitPrice,
                SBQQ__ComponentTotal__c = qty * unitPrice,
                SBQQ__CustomerPrice__c = qty * unitPrice,
                SBQQ__Description__c = product.Description,
                SBQQ__ListPrice__c = qty * unitPrice,
                SBQQ__NetPrice__c = qty * unitPrice,
                SBQQ__Number__c = i,
                SBQQ__OriginalPrice__c = qty * unitPrice,
                SBQQ__PartnerPrice__c = qty * unitPrice,
                SBQQ__Product__c = product.Id,
                SBQQ__PricebookEntryId__c = null,
                SBQQ__ProrateMultiplier__c = qty * unitPrice,
                SBQQ__ProratedListPrice__c = qty * unitPrice,
                SBQQ__ProratedPrice__c = qty * unitPrice,
                SBQQ__Quantity__c = qty,
                SBQQ__Quote__c = quote.Id,
                SBQQ__RegularPrice__c = qty * unitPrice,
                SBQQ__SpecialPrice__c = qty * unitPrice,
                SBQQ__SubscriptionBase__c = product.SBQQ__SubscriptionBase__c,
                SBQQ__SubscriptionPricing__c = product.SBQQ__SubscriptionPricing__c,
                ZVP_Aggregated_Quantity__c = qty,
                ZVP_Call_Tracking_Type__c = 'Local',
                ZVP_Do_Not_Fire__c = true,
                ZVP_Discount_Promotion__c = 'Standard',
                ZVP_Print_Dist_Qty__c = 0,
                ZVP_Quantity_Increments__c = 10000,
                ZVP_Rate_Card_Price__c = qty * unitPrice,
                SBQQ__StartDate__c = date.today(),
                ZVP_Line_Needs_Sales_Line_Header__c = product.ZVP_Line_Needs_Sales_Line_Header__c,
                ZVP_Distribution_Type__c = product.Name == 'Local' ? 'Local' : null
            ));

            i++;
        }

        if(doInsert) {
            insert quoteLines;
        }
        return quoteLines;
    }


    public static List<ZVP_Job__c> createJobsWithNtas(Account franchise, Integer numJobs, Date startDate, Integer job) {

        List<ZVP_Job__c> jobs = new List<ZVP_Job__c>();

        for(Integer i = 0; i < numJobs; i++) {
            jobs.add(new ZVP_Job__c(
                Name = (job + i).format().replace(',','') ,
                ZVP_Country__c = 'US',
                ZVP_Franchise__c = franchise.Id,
                ZVP_InsDeadline_DT__c = Datetime.now().addMinutes(120),
                ZVP_JobQuantity__c = 700000,
                ZVP_JobStatus__c = 'Approved[1]',
                ZVP_MP_CYCLE__c = 100,
                ZVP_MP_MONTH__c = startDate.month(),
                ZVP_MP_YEAR__c = startDate.year(),
                ZVP_MailDate__c = startDate,
                ZVP_NumberofNTAs__c = 70
            ));
            startDate = startDate.addMonths(1);
        }

        insert jobs;
        return jobs;

    }

    public static List<ZVP_JobNTA__c> createZVPJobNTAs(List<ZVP_Job__c> jobs) {
        List<ZVP_JobNTA__c> ntas = new List<ZVP_JobNTA__c>();

        for(ZVP_Job__c job : jobs) {
            ntas.addAll(createZVPJobNTAs(job));
        }

        System.debug(LoggingLevel.WARN, 'ntas: ' + ntas);

        insert ntas;
        return ntas;
    }

    public static List<ZVP_JobNTA__c> createZVPJobNTAs(ZVP_Job__c job) {
        List<ZVP_JobNTA__c> zVPJobNTAs = new List<ZVP_JobNTA__c>();
        List<ZVP_FranchiseNTA__c> franNTAs = new List<ZVP_FranchiseNTA__c>();
        List<String> lstntas = 'AA,AB,AC,AD'.split(',');
        for ( string n:lstntas){
            franNTAs.add( new ZVP_FranchiseNTA__c ( Name = job.ZVP_Franchise__r.AccountNumber + '-' + n, 
                            ZVP_Franchise__c = job.ZVP_Franchise__c ,
                            ZVP_Legacy_Id__c = '09999',
                            ZVP_Mailing_Type__c = 'Residential [1]',
                            ZVP_NTA__c = n));
            zVPJobNTAs.add(new ZVP_JobNTA__c(
                    Name = job.name + '-' + n,
                    ZVP_Env_MATNR__c = 'E00001',
                    ZVP_JOBNTA_Status__c = 'Approved[1]',
                    ZVP_Job__c = job.Id,
                    ZVP_NTA_Desc__c = 'Test NTA:' + n,
                    ZVP_NTA_Qty__c = 10000,
                    ZVP_Legacy_Issue__c = '09999-12-35',
                    ZVP_Projected_Quantity__c = 12500,
                    ZVP_NTA__c = n
            ));
        }

        insert franNTAs;
        // Now Assign Franchise NTAs for Each Job NTA
        Integer index = -1;
        for ( ZVP_FranchiseNTA__c fn: franNTAs){
            index++;
            zVPJobNTAs[index].ZVP_FranchiseNTA_Lookup__c = fn.id;
        }

        return zVPJobNTAs;
    }

    public static List<ZVP_JobNTA__c> createZVPJobSubNTAs(ZVP_Job__c job) {
        List<ZVP_JobNTA__c> zVPJobNTAs = new List<ZVP_JobNTA__c>();
        List<ZVP_FranchiseNTA__c> franNTAs = new List<ZVP_FranchiseNTA__c>();
        List<String> lstntas = 'AA1,AA2,AA3,AA4'.split(',');
        for ( string n:lstntas){
            franNTAs.add( new ZVP_FranchiseNTA__c ( Name = job.ZVP_Franchise__r.AccountNumber + '-' + n, 
                            ZVP_Franchise__c = job.ZVP_Franchise__c ,
                            ZVP_Legacy_Id__c = '09990',
                            ZVP_Mailing_Type__c = 'Sub-NTA [7]',
                            ZVP_NTA__c = n));
            zVPJobNTAs.add(new ZVP_JobNTA__c(
                    Name = job.name + '-' + n,
                    ZVP_Env_MATNR__c = 'E00001',
                    ZVP_JOBNTA_Status__c = 'Approved[1]',
                    ZVP_Job__c = job.Id,
                    ZVP_NTA_Desc__c = 'Test Sub NTA:' + n,
                    ZVP_NTA_Qty__c = 5000,
                    ZVP_Legacy_Issue__c = '09990-12-35',
                    ZVP_Projected_Quantity__c = 12500,
                    ZVP_NTA__c = n
            ));
        }

        insert franNTAs;
        // Now Assign Franchise NTAs for Each Job NTA
        Integer index = -1;
        for ( ZVP_FranchiseNTA__c fn: franNTAs){
            index++;
            zVPJobNTAs[index].ZVP_FranchiseNTA_Lookup__c = fn.id;
        }

        return zVPJobNTAs;
    }

    public static ZVP_Sales_Line_Header__c getOrCreateSalesLineHeader(Account account, SBQQ__QuoteLine__c bundleQuoteLine) {
        List<ZVP_Sales_Line_Header__c> salesLineHeaders = (List<ZVP_Sales_Line_Header__c>) queryRecordsWithallFields('ZVP_Sales_Line_Header__c', '');
        if(salesLineHeaders.isEmpty()) {
            System.debug('SLH does not exist, creating a new one');
            ZVP_Sales_Line_Header__c zVPSalesLineHeader = new ZVP_Sales_Line_Header__c();
            zVPSalesLineHeader.ZVP_Franchise__c = account.ZVP_Franchise__c;
            zVPSalesLineHeader.ZVP_Multi_Client_Flag__c = false;
            zVPSalesLineHeader.ZVP_Short_Name__c = 'Valpak of Wellness - Philadelphia';

            insert zVPSalesLineHeader;

            bundleQuoteLine.ZVP_Sales_Line_Header__c = zVPSalesLineHeader.Id;

            SBQQ.TriggerControl.disable();
            update bundleQuoteLine;
            SBQQ.TriggerControl.enable();


            return zVPSalesLineHeader;
        }

        return salesLineHeaders[0];
    }

    public static ZVP_Distribution_Version__c getOrCreateDistributionVersions(ZVP_Sales_Line_Header__c zVPSalesLineHeader) {
        List<ZVP_Distribution_Version__c> zVPDistributionVersions = (List<ZVP_Distribution_Version__c>) queryRecordsWithallFields('ZVP_Distribution_Version__c', '');
        if(zVPDistributionVersions.isEmpty()) {
            System.debug('Dist version does not exist, creating a new one');
            ZVP_Distribution_Version__c zVPDistributionVersion = new ZVP_Distribution_Version__c();

           zVPDistributionVersion.ZVP_Bulk_Quantity__c = 0;

           zVPDistributionVersion.ZVP_Pending_Add__c = true;
           zVPDistributionVersion.ZVP_Pending_Bulk_Quantity__c = 0;
           zVPDistributionVersion.ZVP_Pending_Delete__c = false;
           zVPDistributionVersion.ZVP_Pending_Short_Name__c = 'V1';
           zVPDistributionVersion.ZVP_Pending_Supplements_Quantity__c = 0;
            zVPDistributionVersion.ZVP_Supplements_Quantity__c = 0;


            zVPDistributionVersion.ZVP_Sales_Line_Header__c = zVPSalesLineHeader.Id;
            zVPDistributionVersion.ZVP_Short_Name__c = 'V1';

            insert zVPDistributionVersion;
            return zVPDistributionVersion;

        }

        return zVPDistributionVersions[0];
    }


    public static List<ZVP_Job_NTA_Selection__c> createZVPJobNTASelection(
        SBQQ__QuoteLine__c bundleQuoteLine,
        List<ZVP_JobNTA__c> jobNtas,
        ZVP_Distribution_Version__c zVPDistributionVersion
    ) {
        List<ZVP_Job_NTA_Selection__c> ntaSelections = new List<ZVP_Job_NTA_Selection__c>();


        for(ZVP_JobNTA__c jobNta : jobNtas) {

            ZVP_Job_NTA_Selection__c zVPJobNTASelection = new ZVP_Job_NTA_Selection__c();
            zVPJobNTASelection.ZVP_Distribution_Version__c = zVPDistributionVersion.Id;
            zVPJobNTASelection.ZVP_JobNTA__c = jobNta.Id;
           // zVPJobNTASelection.ZVP_Pending_Add__c = true;
           // zVPJobNTASelection.ZVP_Pending_Delete__c = false;
            zVPJobNTASelection.ZVP_Upsert_Id__c = zVPDistributionVersion.Id + '-' + jobNta.Id;

            ntaSelections.add(zVPJobNTASelection);
        }

        System.debug(LoggingLevel.WARN, 'ntaSelections: ' + ntaSelections);

        insert ntaSelections;

        QuoteLineTriggerHandler.SaveFromDistribution = true;
        bundleQuoteLine.ZVP_Print_Dist_Qty__c = ntaSelections.size() * 10000;

        SBQQ.TriggerControl.disable();
        update bundleQuoteLine;
        SBQQ.TriggerControl.enable();

        return ntaSelections;
    }

    public static Order createOrder(Account account, Opportunity opp, SBQQ__Quote__c quote) {

        Order order = new Order();
        order.AccountId = account.Id;
        order.BillingCity = 'St. Petersburg';
        order.BillingCountry = 'US';
        order.BillingPostalCode = '33701';
        order.BillingState = 'FL';
        order.BillingStreet = '312 3rd St S';
        order.CurrencyIsoCode = 'USD';
        order.EffectiveDate = Date.today();
        order.EndDate = Date.today().addMonths(12);
        order.OpportunityId = opp.Id;
        order.Pricebook2Id = Test.getStandardPricebookId();
        order.RecordTypeId = util.getRecordType('ZVP_Franchise_SF_Order');
        order.SBQQ__ContractingMethod__c = 'Single Contract';
        order.SBQQ__PaymentTerm__c = 'Net 30';
        order.SBQQ__PriceCalcStatus__c = 'Not Started';
        order.SBQQ__Quote__c = quote.Id;
        order.SBQQ__RenewalTerm__c = 1;
        order.ShippingCity = 'St. Petersburg';
        order.ShippingCountry = 'US';
        order.ShippingPostalCode = '33701';
        order.ShippingState = 'FL';
        order.ShippingStreet = '312 3rd St S';
        order.Status = 'Draft';
        order.Type = 'New';
        order.ZVP_Contract__c = null;
        order.blng__BillingDayOfMonth__c = '7';

        System.debug(LoggingLevel.WARN, 'order: ' + order);

        insert order;
        return order;
    }

    public static List<OrderItem> createOrderItems(
        Order order,
        List<SBQQ__QuoteLine__c> quoteLines,
        blng__BillingRule__c billingRule,
        blng__LegalEntity__c legalEntity,
        blng__RevenueRecognitionRule__c revRecRule,
        blng__TaxRule__c taxRule
    ) {
        List<OrderItem> orderItems = new List<OrderItem>();

        for(SBQQ__QuoteLine__c quoteLine : quoteLines) {

            orderItems.add(new OrderItem(
                EndDate = Date.today().addMonths(12),
                OrderId = order.Id,
                PricebookEntryId = quoteLine.SBQQ__PricebookEntryId__c,
                Product2Id = quoteLine.SBQQ__Product__c,
                Quantity = 1,
                SBQQ__Activated__c = true,
                SBQQ__BillingFrequency__c = quoteLine.SBQQ__BillingFrequency__c,
                SBQQ__BillingType__c = quoteLine.SBQQ__BillingType__c,
                SBQQ__BookingsIndicator__c = 'Include',
                SBQQ__ChargeType__c = quoteLine.SBQQ__ChargeType__c,
                SBQQ__ContractAction__c = 'New',
                SBQQ__ContractingMethod__c = 'Inherit',
                SBQQ__DefaultSubscriptionTerm__c = 1,
                SBQQ__OrderedQuantity__c = quoteLine.SBQQ__Quantity__c,
                SBQQ__ProrateMultiplier__c = 1,
                SBQQ__QuoteLine__c = quoteLine.Id,
                SBQQ__QuotedListPrice__c = quoteLine.SBQQ__ListPrice__c,
                SBQQ__QuotedQuantity__c = quoteLine.SBQQ__Quantity__c,
                SBQQ__Status__c = 'Activated',
                SBQQ__SubscriptionPricing__c = quoteLine.SBQQ__SubscriptionPricing__c,
                SBQQ__SubscriptionTerm__c = quoteLine.SBQQ__SubscriptionTerm__c,
                ServiceDate = Date.today(),
                UnitPrice = quoteLine.SBQQ__NetPrice__c,
//                ZVP_Call_Tracking_Type__c = quoteLine.ZVP_Call_Tracking_Type__c,
//                ZVP_Discount_Promotion__c = quoteLine.ZVP_Discount_Promotion__c,
 //               ZVP_Commission_Group__c = [SELECT Id, ZVP_Default_Commission_Group__c FROM Product2 WHERE Id = :quoteLine.SBQQ__Product__c].ZVP_Default_Commission_Group__c,
                //ZVP_Commission_Group__c = quoteLine.ZVP_Commission_Group__c,
                ZVP_Sales_Line_Header__c = quoteLine.ZVP_Sales_Line_Header__c,
                ZVP_Staff_Sales_Header__c = quoteLine.ZVP_Staff_Sales_Header__c,
                blng__BillableUnitPrice__c = 0,
                blng__BillingRule__c = billingRule.Id,
                blng__HoldBilling__c = 'No',
                blng__InvoiceRunProcessingStatus__c = 'Pending Billing',
                blng__InvoiceRunStatusIndex__c = 'Pending Billing',
                blng__LegalEntityReference__c = legalEntity.Id,
                blng__NextBillingDate__c = Date.today(),
                blng__NextChargeDate__c = Date.today(),
                blng__RevenueRecognitionRule__c = revRecRule.Id,
                blng__TaxErrorMessage__c = 'This line is not taxable',
                blng__TaxRule__c = taxRule.Id,
                blng__TaxStatus__c = 'Warning',
                blng__UniqueId__c = order.Id + '-' + priceBookEntry.Id + '-' + quoteLine.Id)
            );
        }

        System.debug(LoggingLevel.WARN, 'orderItems: ' + orderItems);

        insert orderItems;

        for ( OrderItem op: orderItems){
            if ( op.id != orderItems[0].Id )
                op.SBQQ__RequiredBy__c = orderItems[0].Id;
        }
        update orderItems;
        return orderItems;
    }

    public static Order createRevisedOrder(Order order, List<OrderItem> orderItemsToRevise) {
        Order revisedOrder = order.clone(false, true);
        revisedOrder.Status = 'Draft';
//        revisedOrder.StatusCode = 'D';
        // revisedOrder.ActivatedDate = null;
        // revisedOrder.ActivatedById = null;
        revisedOrder.Type = 'Amendment';
        revisedOrder.SBQQ__Contracted__c = false;
        revisedOrder.ZVP_Contract__c = null;
        revisedOrder.ContractId = null;
        System.debug(JSON.serialize(revisedOrder));
        insert revisedOrder;

        Map<orderItem, orderItem> lineToParent = new Map<orderItem, orderItem>();
        Map<Id, orderItem> oldIdToNewLine = new Map<Id, orderItem>();

        for(OrderItem op : orderItemsToRevise) {
            OrderItem revisedOp = op.clone(false, true);
            revisedOp.OrderId = revisedOrder.Id;

            oldIdToNewLine.put(op.Id, revisedOp);
            revisedOp.SBQQ__RevisedOrderProduct__c = op.Id;
            revisedOp.SBQQ__Activated__c = false;
            revisedOp.SBQQ__Status__c = 'Draft';
        }

        insert oldIdToNewLine.values();

        // Update map to know which lines need which parent lines
        for(OrderItem op : orderItemsToRevise) {
            // Set map to know which lines have a parent line
            if(op.SBQQ__RequiredBy__c != null) {
                OrderItem revisedOp = oldIdToNewLine.get(op.Id);
                revisedOp.SBQQ__RequiredBy__c = null;
                for(OrderItem parentOp : orderItemsToRevise) {
                    if(op.SBQQ__RequiredBy__c == parentOp.Id && oldIdToNewLine.containsKey(parentOp.Id)) {
                        lineToParent.put(revisedOp, oldIdToNewLine.get(parentOp.Id));
                    }
                }
            }
        }

        // Set parent required by field
        for(OrderItem op : lineToParent.keySet()) {
            op.SBQQ__RequiredBy__c = lineToParent.get(op).Id;
        }

        update oldIdToNewLine.values();

        order.Status = 'Activated';
        update order;

        System.debug('revisedOrder: ' + order);
        System.debug('revisedOrderItems: ' + oldIdToNewLine.values());

        return order;

    }


    public static blng__Invoice__c createInvoice(Account account) {
        blng__Invoice__c invoice = new blng__Invoice__c();
        // invoice.ZVP_Chargent_Order__c = 'a5E18000000Ai8HEAS';
       // invoice.ZVP_NTA_Presentation_Type__c = 'Show NTA Abbreviation';
//        invoice.ZVP_Payment_Request__c = 'a5H18000000ASqmEAG';
        invoice.blng__Account__c = account.Id;
        invoice.blng__DueDate__c = Date.today().addDays(30);
        invoice.blng__InvoiceDate__c = Date.today().addDays(30);
        invoice.blng__InvoiceStatus__c = 'Draft';
        invoice.blng__TargetDate__c = Date.today();
        invoice.blng__TaxStatus__c = 'Posted';
        invoice.blng__UniqueId__c = getFakeId(Account.getSObjectType()) + 'Due on receiptUSD';
        insert invoice;
        return invoice;
    }

    public static List<blng__InvoiceLine__c> createInvoiceLines(blng__Invoice__c invoice, List<OrderItem> orderItems) {
        return createInvoiceLines(invoice, orderItems, 1);
    }
    public static List<blng__InvoiceLine__c> createInvoiceLines(blng__Invoice__c invoice, List<OrderItem> orderItems, Decimal percentageOfAmount) {
        List<blng__InvoiceLine__c> invoiceLines = new List<blng__InvoiceLine__c>();

        for(OrderItem orderItem : orderItems) {
            invoiceLines.add(new blng__InvoiceLine__c(
                Name = 'Single Panel Insert 2-Sided',
                
                blng__BillingFrequency__c = 'Monthly',
                blng__BillingRule__c = orderItem.blng__BillingRule__c,
                blng__CalculatedQuantity__c = orderItem.Quantity,
                blng__ChargeDate__c = Date.today(),
                blng__ChargeType__c = 'Recurring', //orderItem.SBQQ__ChargeType__c, //if add this back, need to set when creating orderItem    
                blng__EndDate__c = Date.today(),
                blng__InvoiceLineState__c = 'Regular',
                blng__InvoiceLineStatus__c = 'Draft',
                blng__Invoice__c = invoice.Id,
                blng__LegalEntityReference__c = orderItem.blng__LegalEntityReference__c,
                blng__LegalEntity__c = orderItem.blng__LegalEntity__c,
                blng__NegativeLineConversion__c = 0,
                blng__OrderProduct__c = orderItem.Id,
                blng__Product__c = orderItem.Product2Id,
                blng__Quantity__c = orderItem.Quantity,
                blng__RevenueScheduleStatus__c = 'Complete',
                blng__StartDate__c = Date.today(),
                blng__Subtotal__c = orderItem.UnitPrice * percentageOfAmount,
                blng__TaxCountry__c = 'US',
                blng__TaxErrorMessage__c = 'This line is not taxable',
                blng__TaxRule__c = orderItem.blng__TaxRule__c,
                blng__TaxState__c = 'FL',
                blng__TaxStatus__c = 'Warning',
                blng__TotalAmount__c = orderItem.UnitPrice * orderItem.Quantity * percentageOfAmount, // 500,
                blng__UnitPrice__c = orderItem.UnitPrice * percentageOfAmount // 100
            ));
        }

        insert invoiceLines;
        return invoiceLines;
    }

    public static blng__Payment__c createPayment(Account account, Decimal amount, String status, Id chargentOrderId, Id chargentTransactionId) {
        blng__Payment__c payment = new blng__Payment__c();
        payment.ZVP_Chargent_Order__c = chargentOrderId;
        payment.ZVP_Chargent_Transaction__c = chargentTransactionId;
        payment.blng__Account__c = account.Id;
        payment.blng__Amount__c = amount;
        payment.blng__PaymentDate__c = Date.today();
        payment.blng__PaymentMode__c = 'External';
        payment.blng__PaymentType__c = 'Check';
        payment.blng__Status__c = status;
        insert payment;
        System.debug('payment: ' + payment);
        return payment;
    }


    /** UTILITY METHODS **/

    public static Integer queryCount = 0;
    public static void printQueries(String message) {
        System.debug(Logginglevel.ERROR, message + ' used ' + (Limits.getQueries() - queryCount) + ' queries. The total queries used is ' + Limits.getQueries() + ' CPU TIME: ' + Limits.getCpuTime() + ' ' + Limits.getLimitCpuTime());
        queryCount = Limits.getQueries();
    }

    /** Query sobject without subquery */
    public static List<sObject> queryRecordsWithallFields(String objectName, String whereClause) {
        String soql = 'SELECT ' + getAllFieldsForSObjAsStr(objectName) + ' FROM ' + objectName + ' ' + whereClause;
        System.debug(soql);
        return Database.query(soql);
    }
    public static List<sObject> queryRecordsFromIdsAndName(Set<Id> recordIds, String objectName, String whereClause) {
        Set<Id> idSet = recordIds;
        String soql = 'SELECT ' + getAllFieldsForSObjAsStr(objectName) + ' FROM ' + objectName + ' ' + whereClause;
        System.debug(soql);
        return Database.query(soql);
    }

    /** Query sobject with subquery */
    public static List<sObject> queryRecordsAndChildrenFromIdsAndNames(Set<Id> recordIds, String parentObjName, String childObjName, String childObjRelationshipName, String whereClause) {
        Set<Id> idSet = recordIds;
        String soql = 'SELECT ' + getAllFieldsForSObjAsStr(parentObjName) + ', (SELECT ' + getAllFieldsForSObjAsStr(childObjName) + ' FROM ' + childObjRelationshipName + ') FROM ' + parentObjName + ' ' + whereClause;
        System.debug(soql);
        return Database.query(soql);
    }


    /** Get all fields for an sobject as a list - helpful for dynamic SOQL */
    public static List<String> getAllFieldsForSobj(String sobjectName) {
        List<String> allFields = new List<String>(Schema.getGlobalDescribe().get(sobjectName).getDescribe().fields.getMap().keySet());
        return allFields;
    }

    /** Get comma delimited string list of all sobject fields */
    public static String getAllFieldsForSObjAsStr(String sobjectName) {
        return String.join(getAllFieldsForSobj(sobjectName), ', ');
    }

}