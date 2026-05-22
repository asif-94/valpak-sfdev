public without sharing class zvp_cpq_quote_client_agreedController {
/* Adi K 3/21/2019
  This is Client Agreed Controller class Check for
  Account is Editable,
  Quote Price Calc is True  ,
  Quote is Already Accepted
  Quote Status is either Approved or Client Review
  then Change the Quote Status -> Accepted and Check Agreed w/o Esignature
  Assign Quote Signed Document Link from Latest Agreement PDF 
 */

    public id qid{ get; set; }
    public echosign_dev1__SIGN_Agreement__c qtagr{ get; set; }
    public SBQQ__Quote__c qt{ get; set; }
    public boolean AllowedToClick{ get; set; }
    public boolean ReadyToClick{ get; set; }
    public boolean AlreadyAccepted{ get; set; }   
    public boolean updateSuccess{ get; set; }
    public boolean Uncalculated{ get; set; }
    public boolean AccountEditable{ get; set; }
    public User user{ get; set; }


    public zvp_cpq_quote_client_agreedController(ApexPages.StandardController controller) {

        updateSuccess = false;
        AllowedToClick = false;
        ReadyToClick = false;
        qid= ApexPages.currentPage().getParameters().get('id');
            for ( SBQQ__Quote__c q: [select id, Name,OwnerId, SBQQ__Status__c, SBQQ__Uncalculated__c,
                                    SBQQ__Account__r.Name, SBQQ__PrimaryContact__c,
                                ZVP_Franchise_Status__c, SBQQ__Account__r.ZVP_Franchise__c ,
                                    SBQQ__Account__r.UserRecordAccess.HasEditAccess
                            from SBQQ__Quote__c where id = :qid] ) {
        system.debug('Quote:' + q);
        qt = q;
    }
    Uncalculated = qt.SBQQ__Uncalculated__c;
    AlreadyAccepted = qt.SBQQ__Status__c == 'Accepted' ;  // Qt Already Accepted
    AccountEditable = qt.SBQQ__Account__r.UserRecordAccess.HasEditAccess ;

    if ( qt.SBQQ__Status__c == 'Approved'  || qt.SBQQ__Status__c == 'Client Review' ){
        AllowedToClick = true;
        ReadyToClick = true;
    }

}       // Default Constructor


public String doInit() { 
     String instanceName = [select InstanceName from Organization limit 1].InstanceName;
     System.debug('Instance:' + instanceName );                    
     String  mydocUrl = URL.getOrgDomainURL().toExternalForm().replace('.visual.force.com','') +
                             '.content.force.com/servlet/servlet.FileDownload?file=' ;     
     System.debug('mydocUrl:' + mydocUrl );                    
 
 
    if ( AllowedToClick == true && AlreadyAccepted == false &&
        Uncalculated == false && AccountEditable == true &&
                qt.SBQQ__PrimaryContact__c != null  ) {
      qt.SBQQ__Status__c = 'Accepted';
      qt.ZVP_Client_Agreed_without_e_Signature__c = true;
      qt.ZVP_Signature_Status__c = 'Client Agreed';
      update qt;
      List<echosign_dev1__SIGN_Agreement__c> agr = new List<echosign_dev1__SIGN_Agreement__c>();
       agr = [ select id, Name, echosign_dev1__Attachment_ID_Order__c,
                            ECHOSIGN_DEV1__SIGNEDPDF__C, ECHOSIGN_DEV1__STATUS__C,
                            ASSFCPQ__Quote_Document__r.SBQQ__DocumentId__c 
                        from echosign_dev1__SIGN_Agreement__c 
                        WHERE  ZVP_Quote__c = :qt.id 
                        Order by Name desc 
                        Limit 1]   ;
       if ( agr.size() > 0) {
                    agr[0].ECHOSIGN_DEV1__STATUS__C = 'Client Agreed';
                    agr[0].ECHOSIGN_DEV1__SIGNEDPDF__C = mydocUrl + agr[0].echosign_dev1__Attachment_ID_Order__c;
           //agr[0].ECHOSIGN_DEV1__SIGNEDPDF__C = mydocUrl + agr[0].ASSFCPQ__Quote_Document__r.SBQQ__DocumentId__c;
                     System.debug('Doc Url:' + agr[0].ECHOSIGN_DEV1__SIGNEDPDF__C );
                    update agr;
       }   // Latest Agreement
                     
      updateSuccess = true;
      
     }    // Allow to Update
     return null; 
 } 


}