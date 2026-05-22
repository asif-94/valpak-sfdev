public with sharing class PricingAppEstimatePDFController {

    /* =======================
       PUBLIC PROPERTIES
       ======================= */

    public PricingAppPdfService.Estimate estimate { get; set; }
    public Date today { get; set; }
    public Date expirationDate { get; set; }
    public User salesRep { get; set; }
    public String logoUrl { get; set; }
    public String clientPresentationName { get; set; }   

    /* =======================
       TERMS & CONDITIONS
       ======================= */
    public String getTermsAndConditions() {
        if (estimate == null || estimate.clientPresentationName == null) {
             estimate.clientPresentationName = 'Valpak Franchise Operations';
        }
        String formattedDate = date.today().format();
        return
            'This pricing estimate is provided for informational and planning purposes only and is based on the specifications, ' +
            'projected volumes, and mailing frequencies entered as of ' + formattedDate + '. It is not a binding quotation, contract, or offer. ' +
            'This estimate is valid for thirty (30) days from the date issued. Final pricing may vary based on actual order specifications. ' +
            'This estimate excludes applicable taxes, shipping, handling, and ancillary costs. ' +
            estimate.clientPresentationName +
            ' reserves the right to correct any inadvertent typographical or calculation errors.';
    }
    

    /* =======================
       CONSTRUCTOR
       ======================= */

    public PricingAppEstimatePDFController() {

        today = Date.today();
        expirationDate = today.addDays(30);

        String jsonRecordId = ApexPages.currentPage().getParameters().get('jsonRecordId'); 
        //get log entry
        list<ZVP_Estimator_Template__c> jsonRec = [
            SELECT ZVP_Estimate_JSON__c
            FROM ZVP_Estimator_Template__c  
            WHERE Id = :jsonRecordId
        ];

        if (jsonRec.isEmpty() || jsonRec[0].ZVP_Estimate_JSON__c == null) {
            return;
        }
        system.debug('JSON Record found: ' + jsonRec[0].ZVP_Estimate_JSON__c);
        estimate = PricingAppPdfService.buildEstimateFromJson(jsonRec[0].ZVP_Estimate_JSON__c);
    }
}