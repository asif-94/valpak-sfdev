public with sharing class FranchiseBillingTransition_PostInv_b implements Database.batchable<SObject> {

    Id franAccountid;


    
    public String query =   'select  Id, blng__InvoiceStatus__c, blng__Account__r.Name,' +
                ' blng__Account__r.ZVP_External_ID__c, blng__TotalAmount__c ' +
                ' from blng__Invoice__c ' +
                ' where CreatedDate = TODAY ' +
                ' and blng__Account__r.ZVP_Franchise__c = :franAccountid ' +
                ' and blng__InvoiceStatus__c = \'Draft\' ' +
                ' and id in ( Select blng__Invoice__c from blng__InvoiceLine__c ' +
                '          where blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c <> null ' +
                '          and ZVP_Product_Code__c = \'Go_Live_Balance_Forward\' ' +
                '           and blng__OrderProduct__r.Order.Account.ZVP_Franchise__c = :franAccountid )' ;

    public FranchiseBillingTransition_PostInv_b(){

                }                
    public FranchiseBillingTransition_PostInv_b(Id franchiseid, String selectedTab,
                                                    String selectedItem ){
        franAccountid = franchiseid;
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<blng__Invoice__c> lstInv) {
        String emailbody = '';
    
        for ( blng__Invoice__c inv: lstInv){
            inv.blng__InvoiceStatus__c = 'Posted';

        }
 
        Database.SaveResult[] results = Database.update(lstInv, false);


        // Check results.
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                System.debug('Successfully Update ID: ' + results[i].getId());


            } else {
                System.debug('   The error Posting Inv: ' + results[i].getId() +
                        + results[i].getErrors()[0].getMessage() + '\n');
                emailbody = emailbody + 'Error: Fail to Post Inv: ' + 
                                results[i].getId() + ' ' + results[i].getErrors()[0].getMessage() + '\n';
            }
        }       // Results

        system.debug('emailbody:' + emailbody);

        if ( emailbody <> '' ){
            Util.sendMail(UserInfo.getUserEmail(), Util.getFranbyId(franAccountid).Name + ' - Post Invoice Error', emailbody );
        }
    }

    public void finish(Database.BatchableContext BC) {
        String emailbody = '';
        emailbody += 'Post Invoice Completed.';
        System.debug('Finished processing');
        Util.sendMail(UserInfo.getUserEmail(),Util.getFranbyId(franAccountid).Name + ' - Post Invoice',
                        emailbody);
    }

}