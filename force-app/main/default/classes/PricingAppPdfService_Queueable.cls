public with sharing class PricingAppPdfService_Queueable implements Queueable, Database.AllowsCallouts{
    private Id estTemplateId;

    public PricingAppPdfService_Queueable(Id estTemplateId){
        this.estTemplateId = estTemplateId;
    }

    public void execute(QueueableContext qc) {

        ZVP_Estimator_Template__c et = [
            SELECT Id, ZVP_Estimate_JSON__c, ZVP_PDF_Content_Version_Id__c
            FROM ZVP_Estimator_Template__c
            WHERE Id = :estTemplateId
        ];

        PageReference pdfPage = Page.PricingAppEstimatePDF;
        pdfPage.getParameters().put('jsonRecordId', et.Id);

        Blob pdfBlob = Test.isRunningTest()
            ? Blob.valueOf('TEST_PDF')
            : pdfPage.getContentAsPDF();

        PricingAppPdfService.Estimate est = PricingAppPdfService.buildEstimateFromJson(et.ZVP_Estimate_JSON__c);
        String fileName = sanitizeFilename(est.businessName) + ' ' + est.estimateNumber + '.pdf';

        ContentVersion cv = new ContentVersion(
            Title = fileName,
            PathOnClient = fileName,
            VersionData = pdfBlob
        );
        insert cv;
        
        et.ZVP_PDF_Content_Version_Id__c = cv.Id;
        update et;
        
        system.debug(
            'Updated Estimator Template with PDF ContentVersion Id: ' +
            et.ZVP_PDF_Content_Version_Id__c
        );

    }

    public static String sanitizeFilename(String inputString) {
        if (inputString == null) {
            return null;
        }

        // Remove all characters except letters (a-z, A-Z), numbers (0-9), hyphens (-), and underscores (_)
        // The [^...] regex matches any character *not* in the specified set.
        String output = inputString.replaceAll('[^a-zA-Z0-9-_\\s]+', ''); //

        // Optional: Trim leading/trailing hyphens or underscores
        output = output.replaceFirst('^-+', '').replaceFirst('-+$', ''); //
        output = output.replaceFirst('^_+', '').replaceFirst('_+$', '');

        // Ensure the filename is not empty after sanitization
        if (output.length() == 0) {
            return 'BusinessName';
        }

        // Optional: Truncate to a reasonable length if necessary (e.g., 200 characters)
        if (output.length() > 200) {
            output = output.substring(0, 200);
        }
        
        return output;
    }
}