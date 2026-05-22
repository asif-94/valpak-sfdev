public without sharing class FranchiseBillingTransition_InvFlags_b implements Database.batchable<SObject> {

    Id franAccountid;
    String emailbody = '';
 
    public String query = 'Select Id,CreatedDate,  Name, ZVP_Payment_Term__c, ZVP_Billing_Document_Lines_Display__c,' +
                'ZVP_NTA_Presentation_Type__c, ZVP_Invoice_Delivery_Method__c , ZVP_Franchise__r.AccountNumber,' + 
                'ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Term__c, ' +
                ' ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Billing_Document_Lines_Display__c, ' +
                ' ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_NTA_Presentation_Type__c,' +
                ' ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_Delivery_Method__c,' +
                ' ZVP_Current_Balance__c,  ZVP_31_60_Days_Balance__c, ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c ' +
                ' from Account ' +
                ' where   RecordType.DeveloperName = \'ZVP_Franchise_Business_Account\' ' +
                ' and ZVP_Franchise__c = :franAccountid ' ;

    public FranchiseBillingTransition_InvFlags_b(){

    }

    public FranchiseBillingTransition_InvFlags_b(Id franchiseid, String selectedTab,
                                                    String selectedItem ){
        franAccountid = franchiseid;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<Account> lstAcct) {

 
    List<Account> lstUpdateAccounts = new  List<Account>();
    for ( Account a: lstAcct){
        Boolean changedRecord = false;
        if ( a.ZVP_Payment_Term__c != a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Term__c){
            a.ZVP_Payment_Term__c = a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Payment_Term__c;
            changedRecord = true;
        }
        
        if (a.ZVP_Billing_Document_Lines_Display__c != a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Billing_Document_Lines_Display__c){
            a.ZVP_Billing_Document_Lines_Display__c = a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Billing_Document_Lines_Display__c;
            changedRecord = true;
        }
        if ( a.ZVP_NTA_Presentation_Type__c == null ){
            if (a.ZVP_NTA_Presentation_Type__c != a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_NTA_Presentation_Type__c){
            a.ZVP_NTA_Presentation_Type__c = a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_NTA_Presentation_Type__c;
            changedRecord = true;
            }
        }
        if (a.ZVP_Invoice_Delivery_Method__c != a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_Delivery_Method__c){
            a.ZVP_Invoice_Delivery_Method__c = a.ZVP_Franchise__r.ZVP_Account_Control__r.ZVP_Invoice_Delivery_Method__c;
            changedRecord = true;
        }
        if ( a.ZVP_Current_Balance__c != 0 ) {
            a.ZVP_Current_Balance__c = 0;
            changedRecord = true;
        }
        if ( a.ZVP_31_60_Days_Balance__c != 0 ) {
            a.ZVP_31_60_Days_Balance__c = 0;
            changedRecord = true;
        }
        if ( a.ZVP_61_90_Days_Balance__c != 0 ) {
            a.ZVP_61_90_Days_Balance__c = 0;
            changedRecord = true;
        }
        if ( a.ZVP_90_Days_Balance__c != 0 ) {
            a.ZVP_90_Days_Balance__c = 0;
            changedRecord = true;
        }

        if (changedRecord == true ){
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
            System.debug('   The error Update Account reported was: '
                    + results[i].getErrors()[0].getMessage() + '\n');
            emailbody += 'Error: Acct Copy Invoice Flags Fail: '  + results[i].getErrors()[0].getMessage() + '\n';
        }
     }       // Results


    }

    public void finish(Database.BatchableContext BC) {
        Account Fran = [Select Id, Name , AccountNumber from Account where id = :franAccountid Limit 1];

        emailbody += 'Account Copy Invoice Details Completed. ' + Fran.Name;
        System.debug('Finished processing');
        Util.sendMail(UserInfo.getUserEmail(), 'Account Copy Invoice Details',
                        emailbody);
    }


    }