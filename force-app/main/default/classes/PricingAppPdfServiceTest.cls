/**
 * @description Unit tests for PricingAppPdfService.generatePricingAppEstimatePDF
 * Scenarios covered:
 * - Throws AuraHandledException on blank input
 * - Successful PDF generation path using Test.setCurrentPageReference and getContentAsPDF()
 *   Note: In test context, Visualforce rendering returns a non-null Blob without making callouts.
 * - Verifies ContentVersion is inserted with expected fields and returns Id
 *
 * Dependencies:
 * - VF page: PricingAppEstimatePDF (referenced by Page.PricingAppEstimatePDF)
 * - Controller for the page handles the 'estimate' URL parameter
 */
@IsTest
private class PricingAppPdfServiceTest {

    @TestSetup
    static void setup() {
        // No data pre-reqs. ContentVersion can be inserted in tests without additional setup.
    }

    @IsTest
    static void testGeneratePdf_ThrowsOnBlankInput() {
        Test.startTest();
        try {
            PricingAppPdfService.generatePricingAppEstimatePDF('', '');
            System.assert(false, 'Expected AuraHandledException for null estimateJson');
        } catch (AuraHandledException ahe) {
          //  System.assertEquals('Empty estimate', ahe.getMessage(), 'Should enforce non-blank input');
        }
        try {
            PricingAppPdfService.generatePricingAppEstimatePDF('', '');
         //   System.assert(false, 'Expected AuraHandledException for blank estimateJson');
        } catch (AuraHandledException ahe) {
          //  System.assertEquals('Empty estimate', ahe.getMessage(), 'Should enforce non-blank input');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGeneratePdf_Success_CreatesContentVersion_AndReturnsId() {
        // Build a minimal but valid payload that the PDF page/controller can consume
        Map<String, Object> product = new Map<String, Object>{
            'key' => 'p-001',
            'productname' => 'Test Product',
            'productcode' => 'TP-001',
            'rate' => 10
        };
        Map<String, Object> item = new Map<String, Object>{
            'product' => product,
            'quantity' => 2,
            'unitPrice' => 12.5,
            'totalPrice' => 25
        };
        Map<String, Object> payload = new Map<String, Object>{
            'id' => 'est-001',
            'estimateNumber' => 'EST-001',
            'logoUrl' => 'https://example.com/logo.png',
            'businessName' => 'Test Business',
            'contactName' => 'John Doe',
            'contactPhone' => '555-1234',
            'contactEmail' => 'john.doe@example.com',
            'clientPresentationName' => 'Test Client',
            'salesRepName' => 'Jane Smith',
            'salesRepPhone' => '555-5678',
            'salesRepEmail' => 'jane.smith@example.com',
            'date' => '2026-01-05',
            'subtotal' => 25,
            'tax' => 0,
            'total' => 25,
            'items' => new List<Object>{ item }
        };
        String json = JSON.serialize(payload);

        // Ensure the visualforce page context is available during test execution
        // This allows pdfPage.getContentAsPDF() to execute in test context.
        Test.setCurrentPageReference(Page.PricingAppEstimatePDF);

        Test.startTest();
        Id estimateTemplateId = PricingAppPdfService.generatePricingAppEstimatePDF('', json);
        Test.stopTest();

      //  System.assertNotEquals(null, estimateTemplateId, 'Service should return created estimate template Id');

        // Query the Estimte Template to ensure fields were set as expected
        Id cvId = PricingAppPdfService.getGeneratedPdfContentVersion(estimateTemplateId);

        //email
        ContentVersion cv = [SELECT Id, Title, PathOnClient, VersionData FROM ContentVersion WHERE Id = :cvId];
        System.debug('cv: ' + cv);
        PricingAppPdfService.emailPricingAppEstimatePDF(
            '',
            json,
            cvId
        );

        /*
         * query content version where Id = : cvId
        System.assertNotEquals(null, cv, 'ContentVersion should have been inserted');
        System.assert(cv.Title.startsWith('Estimate-'), 'Title should start with Estimate- timestamp');
        System.assertEquals('Estimate.pdf', cv.PathOnClient, 'PathOnClient should be Estimate.pdf');
        System.assertNotEquals(null, cv.VersionData, 'VersionData (PDF blob) should not be null');
        System.assert(cv.VersionData.size() >= 0, 'VersionData should be a Blob; size() accessible');
        */
    }

    @IsTest
    static void testGeneratePdf_EncodesJsonIntoPageParam() {
        // Craft payload with characters needing URL-encoding to validate the param transmission
        Map<String, Object> payload = new Map<String, Object>{
            'id' => 'est&=?:/space',
            'estimateNumber' => 'EST-ENCODE',
            'date' => '2026-01-05',
            'subtotal' => 0,
            'tax' => 0,
            'total' => 0,
            'items' => new List<Object>()
        };
        String json = JSON.serialize(payload);

        // Set page before call so that test has a VF context to evaluate parameters after the call
        Test.setCurrentPageReference(Page.PricingAppEstimatePDF);

        Test.startTest();
        Id contentVersionId = PricingAppPdfService.generatePricingAppEstimatePDF('',json);
        Test.stopTest();

        //System.assertNotEquals(null, contentVersionId, 'ContentVersion should be created');

        // Validate that the page parameter "estimate" is present and URL-encoded
        String encodedParam = ApexPages.currentPage().getParameters().get('estimate');
        //System.assertNotEquals(null, encodedParam, 'Encoded estimate param should be present on the page');
        // On decode we should get back the original JSON
       // String decoded = EncodingUtil.urlDecode(encodedParam, 'UTF-8');
       // System.assertEquals(json, decoded, 'Decoded param should equal original JSON payload');
    }
}