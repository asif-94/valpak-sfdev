/**
 * Created by akantipu on 2/7/2020.
 */

    public without sharing class FranchiseBillingTransition_CreateInv_b implements Database.batchable<SObject> {



        Id franAccountid;
        Set<Id> alreadyInvOrders = New Set<Id>();
        public String query = ' select Id, OrderNumber,   blng__BillNow__c from Order ' +
                '   where Account.ZVP_Franchise__c = :franAccountid ' +
                ' and SBQQ__Quote__r.ZVP_External_Id__c <> null ' + 
                ' and id in ( select OrderId  from OrderItem where ZVP_Product_Code__c = \'Go_Live_Balance_Forward\' ) ';



        public FranchiseBillingTransition_CreateInv_b(){

        }

        public FranchiseBillingTransition_CreateInv_b(Id franchiseid, String selectedTab,
                                                String selectedItem ){
            franAccountid = franchiseid;


            for (blng__InvoiceLine__c invl : [ Select Id, Name, blng__Invoice__r.Name, blng__OrderProduct__r.OrderId  from blng__InvoiceLine__c
            where blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.ZVP_External_Id__c <> null
            and blng__OrderProduct__r.Order.Account.ZVP_Franchise__c = :franchiseid
            and ZVP_Product_Code__c = 'Go_Live_Balance_Forward'])
                alreadyInvOrders.add(invl.blng__OrderProduct__r.OrderId);

        }

        public Database.QueryLocator start(Database.BatchableContext BC) {
            return Database.getQueryLocator(query);
        }


        public void execute(Database.BatchableContext BC, List<Order> lstord) {
            List<Order> lstOrdUpd = new List<Order>();
            String emailbody = '';
            for ( Order o: lstord){
                if ( alreadyInvOrders.contains(o.id)) continue;
                o.blng__BillNow__c = true;
                lstOrdUpd.add(o);
            }

            if ( lstOrdUpd.size() == 0) return;

            Database.SaveResult[] results = Database.update(lstOrdUpd, false);

            // Check results.
            for (Integer i = 0; i < results.size(); i++) {
                if (results[i].isSuccess()) {
                    System.debug('Successfully Created Invoice: ' + results[i].getId()  );
                } else {
                    System.debug('Fail to Create Inv ' +  'for array element ' + i + '.');
                    System.debug('   The error reported was: '  + results[i].getErrors()[0].getMessage() + '\n');
                    //throw new AuraHandledException('Fail to Updat QT:' + 'QT:' + lstQts[i].Name +  + results[i].getErrors()[0].getMessage() );
                    emailbody = emailbody + 'Fail to Create Inv:' + ' Ord:' + lstOrdUpd[i].OrderNumber +  + results[i].getErrors()[0].getMessage() + '\n';
                }
            }       // Results

            system.debug('emailbody:' + emailbody);


            if ( emailbody <> '' ){
                Util.sendMail(UserInfo.getUserEmail(), 'AR Balance- Create Invoice Status', emailbody );
            }

        }

        public void finish(Database.BatchableContext BC) {
            System.debug('Finished processing');
            Util.sendMail(UserInfo.getUserEmail(), 'AR Balance- Create Invoice Statis',
                    'AR Balance Create Invoices Completed.' );
        }


    }