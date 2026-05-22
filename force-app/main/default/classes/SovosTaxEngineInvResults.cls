public class SovosTaxEngineInvResults implements Queueable {
    private TaxCalculator.TaxDocRslt SovosResults;
    private TaxCalculator.TaxDocRslt SovosResultsUse;
    private string InvoiceStatus;
    private map<Id,Id> invLSlhMap = new map<Id,Id>();
    private Map<Id, SovosTaxEngineClass.slhJurisdictions> slhDistrMap = new map<Id, SovosTaxEngineClass.slhJurisdictions>();

    public SovosTaxEngineInvResults(TaxCalculator.TaxDocRslt results, TaxCalculator.TaxDocRslt resultsUse, string invStatus, map<Id,Id> invLineSLHMap, Map<Id, SovosTaxEngineClass.slhJurisdictions> slhDistMap) {
        this.SovosResults = results;
        this.SovosResultsUse = resultsUse;
        this.InvoiceStatus = invStatus;
        this.invLSlhMap = invLineSLHMap; 
        this.slhDistrMap = slhDistMap;  
    } 
 
    public void execute(QueueableContext context) {
        List<ZVP_Tax_Result__c> invTaxResults = new List<ZVP_Tax_Result__c>();

        if (SovosResults != null) {
            System.debug('call taxaudit for results');
            List<ZVP_Tax_Result__c> taxAuditResults =
                SovosTaxEngineClass.getTaxAudit(SovosResults, InvoiceStatus, invLSlhMap, slhDistrMap);

            if (taxAuditResults != null && !taxAuditResults.isEmpty()) {
                System.debug('taxAuditResults size: ' + taxAuditResults.size());
                invTaxResults.addAll(taxAuditResults);
            }
        } else {
            System.debug('SovosResults is null – skipping');
        }

        if (SovosResultsUse != null) {
            System.debug('call taxaudit for results use');
            List<ZVP_Tax_Result__c> taxAuditResultsUse =
                SovosTaxEngineClass.getTaxAudit(SovosResultsUse, InvoiceStatus, invLSlhMap, slhDistrMap);

            if (taxAuditResultsUse != null && !taxAuditResultsUse.isEmpty()) {
                System.debug('taxAuditResultsUse size: ' + taxAuditResultsUse.size());
                invTaxResults.addAll(taxAuditResultsUse);
            }
        } else {
            System.debug('SovosResultsUse is null – skipping');
        }

        if (!invTaxResults.isEmpty()) {
            try {
                Database.SaveResult[] results = Database.insert(invTaxResults, false);
                for (Database.SaveResult sr : results) {
                    if (sr.isSuccess()) {
                        System.debug('Successfully inserted Tax Result : ' + sr.getId());
                    } else {
                        for (Database.Error err : sr.getErrors()) {
                            System.debug(
                                'Error Status : ' + err.getStatusCode() +
                                ' Error Fields : ' + err.getFields() +
                                ' Message : ' + err.getMessage()
                            );
                        }
                    }
                }
            } catch (DmlException e) {
                System.debug('DML Exception: ' + e.getMessage());
            }
        } else {
            System.debug('No invoice tax results to insert');
        }
    }

}