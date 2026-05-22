/**
 * Created by akantipu on 6/8/2020.
 */

public without sharing class FranchiseBillingTransition_assignSSH implements Database.batchable<SObject> {


        Id franAccountid;
        Set<Id> alreadyInvOrders = New Set<Id>();
        public String query = 'select Id, Name from SBQQ__Quote__c where id in ( ' +
                'select SBQQ__Quote__c  ' +
                ' from SBQQ__QuoteLine__c ' +
                ' where SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c = :franAccountid ' +
                ' and ZVP_Staff_Sales_Header__c = null ' +
                ' and ZVP_Franchise_Using_Billing__c = true ' +
                ' and ZVP_Commissionable__c = true and SBQQ__StartDate__c >= LAST_N_DAYS:60 )' ;


        public FranchiseBillingTransition_assignSSH(){

        }

        public FranchiseBillingTransition_assignSSH(Id franchiseid, String selectedTab,
                String selectedItem ){
                franAccountid = franchiseid;

        }

        public Database.QueryLocator start(Database.BatchableContext BC) {
                return Database.getQueryLocator(query);
        }


        public void execute(Database.BatchableContext BC, List<SBQQ__Quote__c> lstqt) {

        Set<id> qids = CPQ_Utils.getIdSetFromList(lstqt, 'Id');
        List<SBQQ__QuoteLine__c> lstQl = [
                select Id, Name,SBQQ__Quote__r.Name,  SBQQ__Number__c ,SBQQ__StartDate__c,
                        SBQQ__ProductCode__c,   SBQQ__Quantity__c ,
                        SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
                        SBQQ__Source__c,
                        ZVP_Quote_Line_Type__c, ZVP_Franchise_Using_Billing__c ,
                        ZVP_Commissionable__c,  ZVP_Staff_Sales_Header__c
                from SBQQ__QuoteLine__c
                where  SBQQ__Quote__c in :qids
                and ZVP_Staff_Sales_Header__c = null
                and ZVP_Franchise_Using_Billing__c = true
                and ZVP_Commissionable__c = true ] ;
                if ( lstQl.size() == 0) return;

                SBQQ.TriggerControl.disable();
                CPQ_CommissionMgtHelper.createStaffSalesHeader(lstQl);
                update lstQl;
                SBQQ.TriggerControl.enable();
        }

        public void finish(Database.BatchableContext BC) {
                System.debug('Finished processing');
                Util.sendMail(UserInfo.getUserEmail(), Util.getFranbyId(franAccountid).Name + ' - Assign Staff to Quotes Finish',
                        'Assign Staff to Quotes Process Completed' );
        }


}