/**
 * Created by akantipu on 12/16/2019.
 */

public without sharing class FranchiseBillingTransition_QTAccept_b implements Database.batchable<SObject> {

    Id franAccountid;
    public String query = 'Select Id, Name , ZVP_External_Id__c from SBQQ__Quote__c' +
                        '   where SBQQ__Account__r.ZVP_Franchise__c = :franAccountid ' +
                        ' and SBQQ__Status__c = \'Approved\' and ZVP_External_Id__c <> null ' + 
                        ' and id in ( Select  SBQQ__Quote__c from SBQQ__QuoteLine__c where SBQQ__ProductCode__c = \'Go_Live_Balance_Forward\' ) ';


    public FranchiseBillingTransition_QTAccept_b(){

    }

    public FranchiseBillingTransition_QTAccept_b(Id franchiseid, String selectedTab,
                                                    String selectedItem ){
        franAccountid = franchiseid;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<SBQQ__Quote__c> lstQts) {

       String emailbody = '';
        for ( SBQQ__Quote__c qt: lstQts){
            qt.SBQQ__Status__c = 'Accepted';
        }

        Database.SaveResult[] results = Database.update(lstQts, false);

        // Check results.
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                System.debug('Successfully Updated QT: ' + results[i].getId() + 'QT:' + lstQts[i].Name );
            } else {
                System.debug('Fail to Updat QT ' +  'for array element ' + i + '.');
                System.debug('   The error reported was: '  + results[i].getErrors()[0].getMessage() + '\n');
                //throw new AuraHandledException('Fail to Updat QT:' + 'QT:' + lstQts[i].Name +  + results[i].getErrors()[0].getMessage() );
                emailbody = emailbody + 'Fail to Updat QT:' + 'QT:' + lstQts[i].Name +  + results[i].getErrors()[0].getMessage() + '\n';
            }
        }       // Results

        system.debug('emailbody:' + emailbody);


        if ( emailbody <> '' ){
            Util.sendMail(UserInfo.getUserEmail(), 'AR Balance- Accept Quotes Status', emailbody );
        }

    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');
        Util.sendMail(UserInfo.getUserEmail(), 'AR Balance- Accept Quotes Status',
                'AR Balance Accept Quotes Completed.  Check Quotes Status and/or Orders.' );
    }


    }