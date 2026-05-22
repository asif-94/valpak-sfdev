public class bkjob_QuoteRenewalBatchProcess implements Database.Batchable<SObject>, Database.Stateful {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            'SELECT Id, Name, SBQQ__Status__c, ZVP_Price_Calculation_Runs__c, ' +
            'ZVP_Run_Calculator_Now__c, ZVP_Approval_Required__c ,' +
            'ZVP_Tax_Status__c, ZVP_Auto_Renew__c, ZVP_Signature_Status__c  ' +
            'FROM SBQQ__Quote__c ' +
            'WHERE SBQQ__Type__c = \'Renewal\' ' +
            'AND SBQQ__Opportunity2__r.ZVP_Auto_Renew__c = true ' +
            'AND SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Auto_Renew__c = true ' +
            'AND SBQQ__Status__c != \'Cancelled\' ' +
            'AND SBQQ__Status__c != \'Accepted\' ' +
            'AND ZVP_Post_Process_Progress__c = false'
        );
    }

    public void execute(Database.BatchableContext bc, List<SBQQ__Quote__c> scope) {
        List<SBQQ__Quote__c> quotesToUpdate = new List<SBQQ__Quote__c>();

        for (SBQQ__Quote__c q : scope) {
            /*
            List<SBQQ__QuoteLine__c> quoteLines = [select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c, SBQQ__StartDate__c, SBQQ__ProductFamily__c, SBQQ__ListPrice__c, SBQQ__Quantity__c,ZVP_Print_Dist_Qty__c,ZVP_Sales_Line_Header__c, 
                                    SBQQ__NetTotal__c,ZVP_Distribution_Type__c,  ZVP_StartDateFromDistribution__c,
                                    SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Local_Distribution_Qty__c,
                                    SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Outbound_Distribution_Qty__c
                                    from SBQQ__QuoteLine__c where SBQQ__Quote__c = :q.Id ];
                                    */
                                    
            try {

                q.ZVP_Auto_Renew__c = true;

                // Toggle Run Calculator flag & increment runs
                if (q.ZVP_Price_Calculation_Runs__c == null || q.ZVP_Price_Calculation_Runs__c < 4) {
                    q.ZVP_Run_Calculator_Now__c = !q.ZVP_Run_Calculator_Now__c;
                    quotesToUpdate.add(q);
                }
                // Approval is Not Req  for Auto Renewed
                else if ( q.ZVP_Approval_Required__c == true){
                    q.ZVP_Approval_Required__c = false;
                    quotesToUpdate.add(q);
                }

                //  Draft + Tax Completed/Null → Submit for Approval
                else if (q.SBQQ__Status__c == 'Draft' && (q.ZVP_Tax_Status__c == 'Completed' || q.ZVP_Tax_Status__c == null)) {
                    try {
                        QuoteExtController con = new QuoteExtController(new ApexPages.StandardController(q));
                        PageReference pr = con.onSubmit();
                    } catch (Exception ex) {
                        Util.sendMail('salesforcecrm@valpak.com', 'Quote Auto Renewal Batch Error - : ' + q.Name, ex.getMessage());
                    }
                }

                 //  If Status = Approved → change to Accepted
                else if (q.SBQQ__Status__c == 'Approved') {
                    q.SBQQ__Status__c = 'Accepted';
                    q.ZVP_Signature_Status__c = 'Auto Renewed';
                    quotesToUpdate.add(q);
                }

                

            } catch (Exception e) {
                Util.sendMail('salesforcecrm@valpak.com', 'Quote Auto Renewal Batch Error - : ' + q.Name, e.getMessage());
            }
        }

        if (!quotesToUpdate.isEmpty()) {
            try {
                update quotesToUpdate;
            } catch (Exception e) {
                Util.sendMail('salesforcecrm@valpak.com', 'Quote Auto Renewal Batch Error - : ' + quotesToUpdate[0].Name, e.getMessage());
            }
            
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Quote Renewal Batch completed.');
    }

   
}