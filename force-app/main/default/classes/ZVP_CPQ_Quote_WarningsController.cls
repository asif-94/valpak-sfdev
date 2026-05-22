public class ZVP_CPQ_Quote_WarningsController {
    public id qid{ get; set; }
    public SBQQ__Quote__c qt { get; set; }

    public boolean primaryContactmiss{ get; set; }
    public boolean primaryContactEmailmiss{ get; set; }
    
    public ZVP_CPQ_Quote_WarningsController(ApexPages.StandardController controller) {

    qid= ApexPages.currentPage().getParameters().get('id');
    primaryContactmiss = false;
    primaryContactEmailmiss = false;
    for ( SBQQ__Quote__c q: [select id, Name, SBQQ__PrimaryContact__c,
                            ZVP_Primary_Contact_Email__c 
                        from SBQQ__Quote__c where id = :qid] ) {
        system.debug('Quote:' + q);
        qt = q;
        primaryContactmiss  = qt.SBQQ__PrimaryContact__c == null;
        primaryContactEmailmiss = qt.SBQQ__PrimaryContact__c != null &&
                                  qt.ZVP_Primary_Contact_Email__c == null;
    }
    system.debug('primaryContactmiss:' +primaryContactmiss);
    system.debug('primaryContactEmailmiss:' +primaryContactEmailmiss);
    }

}