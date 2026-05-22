public with sharing class FranchiseBillingTransition_BillToCont_b implements Database.batchable<SObject> {

    Id franAccountid;


    
    public String query =  'select Id, Name, blng__BillToContact__c, ZVP_BillToContact__c,' +
                ' ( select id, name, LastModifiedDate from contacts ' +
                ' where ZVP_Billing_Contact__c = true order by LastModifiedDate desc ) ' +
                ' from account ' +
                ' where ZVP_Franchise__c = :franAccountid ' +
                ' and blng__BillToContact__c = null ' ;

    public FranchiseBillingTransition_BillToCont_b(){

                }                
    public FranchiseBillingTransition_BillToCont_b(Id franchiseid, String selectedTab,
                                                    String selectedItem ){
        franAccountid = franchiseid;
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<account> lstAcct) {

        String emailbody = '';
        List<Account> lstUpdateAccounts = new  List<Account>();
        
        for ( Account a: lstAcct){
            if ( a.contacts.size() > 0){
                a.blng__BillToContact__c = a.contacts[0].id;
                a.ZVP_BillToContact__c = a.contacts[0].id;
                lstUpdateAccounts.add(a);
            }

        }

        if ( lstUpdateAccounts.size() == 0 ) return;

        Database.SaveResult[] results = Database.update(lstUpdateAccounts, false);


        // Check results.
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                System.debug('Successfully Update ID: ' + results[i].getId());


            } else {
                System.debug('   The error Update Account reported was: ' + results[i].getId() +
                        + results[i].getErrors()[0].getMessage() + '\n');
                emailbody = emailbody + 'Error: Acct Billto Cntact Fail: ' + 
                                results[i].getId() + ' ' + results[i].getErrors()[0].getMessage() + '\n';
            }
        }       // Results

        system.debug('emailbody:' + emailbody);

        if ( emailbody <> '' ){
            Util.sendMail(UserInfo.getUserEmail(), Util.getFranbyId(franAccountid).Name + ' - Assign Bill To Contacts Error', emailbody );
        }
    }

    public void finish(Database.BatchableContext BC) {
        String emailbody = '';
        emailbody += 'Assign Bill to Contacts to Client Completed.';
        System.debug('Finished processing');
        Util.sendMail(UserInfo.getUserEmail(),Util.getFranbyId(franAccountid).Name + ' - Assign Bill to Contacts',
                        emailbody);
    }

}