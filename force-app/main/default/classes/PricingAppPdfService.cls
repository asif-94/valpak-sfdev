public with sharing class PricingAppPdfService {

    /* =======================
       WRAPPER CLASSES
       ======================= */

    public class Estimate {
        public String id { get; set; }
        public String estimateNumber { get; set; }
        public String estimateDate { get; set; }
        public List<EstItem> items { get; set; }
        public Decimal subtotal { get; set; }
        public Decimal surcharge { get; set; }
        public Decimal processingHandling { get; set; }
        public Decimal grandTotal { get; set; }
        public Boolean clippOnlyBranding { get; set; }
        public Id runningUser { get; set; }
        public String businessName { get; set; }
        public String contactName { get; set; }
        public String contactPhone { get; set; }
        public String contactEmail { get; set; }
        // Branding and Sales Rep
        public String logoUrl { get; set; }
        public String clientPresentationName { get; set; }
        public String salesRepName { get; set; }
        public String salesRepPhone { get; set; }
        public String salesRepEmail { get; set; }
    }

    public class EstItem {
        public Product prod { get; set; }
        public Integer quantity { get; set; }
        public Integer mailings { get; set; }
        public Decimal unitPrice { get; set; }
        public Decimal netTotal { get; set; }
        public Integer rownum { get; set; }
    }

    public class Product {
        public String key { get; set; }
        public String productname { get; set; }
        public String productcode { get; set; }
        public Decimal rate { get; set; }
    }

    @AuraEnabled
    public static Id generatePricingAppEstimatePDF(string sessionId, string estimateJson) {
        
        if (String.isBlank(estimateJson)) {
            throw new AuraHandledException('Empty estimateJson');
        }

        //create Estimator template with json so pdf can access
        //long json cannot be passed as param to visualforce page
        ZVP_Estimator_Template__c et = new ZVP_Estimator_Template__c();
        et.Name = 'EstimatePDF-' + sessionId + '-' + DateTime.now().format();
        et.ZVP_Estimate_JSON__c = estimateJson;

        insert et;
        system.debug('Inserted Estimator Template record: ' + et.Id);
        
        System.enqueueJob(new PricingAppPdfService_Queueable(et.Id));

        return et.Id; // LWC will poll using this

    }

    @AuraEnabled
    public static void emailPricingAppEstimatePDF(string sessionId, string estimateJson, string cvId) {
        if (String.isBlank(estimateJson)) {
            throw new AuraHandledException('Missing estimate data');
        }
        if (String.isBlank(cvId)) {
            throw new AuraHandledException('Missing PDF ContentVersion Id');
        }

        //wip get json from log entry
        Estimate est = buildEstimateFromJson(estimateJson);
        if(test.isRunningTest()){
            est.salesRepEmail = 'test@example.com';
        }

        if (String.isBlank(est.contactEmail)) {
            throw new AuraHandledException('Contact email is required');
        }
        
        //get pdf
        ContentVersion cv = [
            SELECT Id, Title, VersionData, FileType 
            FROM ContentVersion 
            WHERE Id = :cvId
            LIMIT 1
        ];

        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        attachment.setFileName(cv.Title + '.' + cv.FileType); // e.g., 'Estimate.pdf'
        attachment.setBody(cv.VersionData);

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new String[] { est.contactEmail });
        email.setCcAddresses(new String[] { est.salesRepEmail });
        email.setReplyTo(est.salesRepEmail);
        email.setSenderDisplayName(est.salesRepEmail);
        email.setSubject('Your ' + est.clientPresentationName + ' Pricing Estimate');
        email.setPlainTextBody(
            est.businessName + ',\n\n' +
            'Please find your pricing estimate from ' +
            est.clientPresentationName + ' attached.\n\n' +
            'Best,\n\n' +
            est.salesRepName + '\n' +
            est.salesRepPhone + '\n' +
            est.salesRepEmail
        );
        email.setUseSignature(false);
        email.setFileAttachments(
            new Messaging.EmailFileAttachment[] { attachment }
        );

        Messaging.sendEmail(
            new Messaging.SingleEmailMessage[] { email }
        );
    }

    /* =======================
       Map Data Passed from LWC
       ======================= */

    public static Estimate buildEstimateFromJson(String estimateJson) {
        system.debug('Building Estimate from JSON');
        Map<String, Object> m =
            (Map<String, Object>) JSON.deserializeUntyped(estimateJson);

        Estimate est = new Estimate();
        est.items = new List<EstItem>();

        est.id = m.get('id') != null ? (String) m.get('id') : null  ;
        est.estimateNumber = m.get('estimateNumber') != null ? (String) m.get('estimateNumber') : null;
        est.estimateDate = m.get('estimateDate') != null ? (String) m.get('estimateDate') : null;
        est.subtotal = m.get('subtotal') != null ? Decimal.valueOf(String.valueOf(m.get('subtotal'))) : 0;
        est.surcharge = m.get('surcharge') != null ? Decimal.valueOf(String.valueOf(m.get('surcharge'))) : 0;
        est.processingHandling = m.get('processAndHandling') != null ? Decimal.valueOf(String.valueOf(m.get('processAndHandling'))) : 0;
        est.grandTotal = m.get('total') != null ? Decimal.valueOf(String.valueOf(m.get('total'))) : 0;
        est.clippOnlyBranding = m.get('clippOnlyBranding') != null ? (Boolean) m.get('clippOnlyBranding') : false;
        est.runningUser = m.get('userId') != null ? (Id) m.get('userId') : null;
        est.businessName = m.get('businessName') != null ? (String) m.get('businessName') : null;
        est.contactName = m.get('contactName') != null ? (String) m.get('contactName') : null;
        est.contactPhone = m.get('contactPhone') != null ? (String) m.get('contactPhone') : null;
        est.contactEmail = m.get('contactEmail') != null ? (String) m.get('contactEmail') : null;

        Integer rn = 0;
        for (Object o : (List<Object>) m.get('items')) {
            Map<String, Object> it = (Map<String, Object>) o;

            EstItem ei = new EstItem();
            ei.rownum = rn++;
            ei.quantity = it.get('quantity') != null ? Integer.valueOf(String.valueOf(it.get('quantity'))) : 0;
            ei.mailings = it.get('mailings') != null ? Integer.valueOf(String.valueOf(it.get('mailings'))) : 0;
            ei.unitPrice = it.get('unitPrice') != null ? Decimal.valueOf(String.valueOf(it.get('unitPrice'))) : 0;
            ei.netTotal = it.get('netTotal') != null ? Decimal.valueOf(String.valueOf(it.get('netTotal'))) : 0;

            Map<String, Object> pmap = (Map<String, Object>) it.get('product');

            Product p = new Product();
            p.productname =
                pmap.containsKey('productName')
                ? (String) pmap.get('productName')
                : (String) pmap.get('productname');
            p.productcode = (String) pmap.get('productCode');

            ei.prod = p;
            est.items.add(ei);
        }

        /*
        system.debug('Querying Account Control for branding info');
        List<ZVP_Account_Control__c> acList = [
            SELECT ZVP_Logo__c,
                ZVP_Client_Presentation_Name__c,
                ZVP_Account__r.AccountNumber
            FROM ZVP_Account_Control__c
            WHERE ZVP_Account__r.AccountNumber IN ('3873', '3071')
        ];

        for (ZVP_Account_Control__c ac : acList) {
            if (
                (est.clippOnlyBranding &&
                ac.ZVP_Account__r.AccountNumber == '3071')
                ||
                (!est.clippOnlyBranding &&
                ac.ZVP_Account__r.AccountNumber == '3873')
            ) {
                est.logoUrl =
                    '/servlet/servlet.FileDownload?file=' + ac.ZVP_Logo__c;

                est.clientPresentationName =
                    ac.ZVP_Client_Presentation_Name__c;
            }
        }
*/
        if (est.clippOnlyBranding){
            est.logoUrl = '/servlet/servlet.FileDownload?file=015Pm000009v1On';
            est.clientPresentationName = 'Clipper Magazine, LLC';
        } else{
            est.logoUrl = '/servlet/servlet.FileDownload?file=015Pm000006Q42v';
            est.clientPresentationName = 'Valpak Franchise Operations';
        }

        if (est.runningUser != null) {
            User u = [
                SELECT Name, Phone, Email
                FROM User
                WHERE Id = :est.runningUser
                LIMIT 1
            ];
            est.salesRepName = u.Name;
            if(u.Phone != null) {
                est.salesRepPhone = u.Phone;
            } else{
                est.salesRepPhone = '';
            }
            est.salesRepEmail = u.Email;
            system.debug('Applied sales rep info: ' + u.Name);
        }

        system.debug('Built Estimate: ' + est);
        return est;
    }

    @AuraEnabled
        public static Id getGeneratedPdfContentVersion(Id templateId) {

        List<ZVP_Estimator_Template__c> links = [
            SELECT ZVP_PDF_Content_Version_Id__c
            FROM ZVP_Estimator_Template__c
            WHERE Id = :templateId
            LIMIT 1
        ];

        string contentVersionId = null;
        if (!links.isEmpty()) {
            if(links[0].ZVP_PDF_Content_Version_Id__c != null) {
                contentVersionId = links[0].ZVP_PDF_Content_Version_Id__c;
                delete links[0]; //clean up temp json record
            }
        }

        system.debug('Fetched ContentVersion Id: ' + contentVersionId);
        return contentVersionId;
    }



}