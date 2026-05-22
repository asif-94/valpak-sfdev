public without sharing class bkgjob_Batch_ConsentAutoCharge implements Database.batchable<SObject>, Database.AllowsCallouts, Database.Stateful {
    public string query;
    public map<Id,Decimal> coAmountsToUpdate = new Map<Id,Decimal>();
    
        public bkgjob_Batch_ConsentAutoCharge() {
            
            query = 'SELECT id, ZVP_Chargent_Order__c, ZVP_One_Time_Charge_Amount__c, ZVP_Consent_Status__c, ZVP_Chargent_Order__r.ChargentOrders__Charge_Amount__c, ZVP_Chargent_Order__r.ChargentOrders__Last_Transaction__c ' +
                    'FROM ZVP_Payment_Consent__c  ' +
                    'WHERE ZVP_Consent_Status__c  =  \'Auto Charge Pending\' ' ;
                    
        }
    
        public Database.QueryLocator start(Database.BatchableContext BC) {
            system.debug('Query' + query);
            return Database.getQueryLocator(query);
        }
    
        public void execute(Database.BatchableContext BC, List<ZVP_Payment_Consent__c> consentList) {
            //cannot update chargent order amount as no DML before callouts allowed
            set<Id> coToCharge = new set<Id>();
            datetime FifteenMinAgo = Datetime.now().addMinutes(-15);
            list<ZVP_Payment_Consent__c> processConsents = new list<ZVP_Payment_Consent__c>();
           


            //skip if amount not set or if last transaction within 15 min to avoid dupe error
            //if chargent amount wrong then update so can be processed next batch
            for(ZVP_Payment_Consent__c pc : consentList){
                if(pc.ZVP_Chargent_Order__r.ChargentOrders__Charge_Amount__c == pc.ZVP_One_Time_Charge_Amount__c && (pc.ZVP_Chargent_Order__r.ChargentOrders__Last_Transaction__c < FifteenMinAgo || pc.ZVP_Chargent_Order__r.ChargentOrders__Last_Transaction__c == null)){
                    processConsents.add(pc);
                    coToCharge.add(pc.ZVP_Chargent_Order__c);
                } else if(pc.ZVP_Chargent_Order__r.ChargentOrders__Charge_Amount__c <> pc.ZVP_One_Time_Charge_Amount__c && (pc.ZVP_Chargent_Order__r.ChargentOrders__Last_Transaction__c < FifteenMinAgo || pc.ZVP_Chargent_Order__r.ChargentOrders__Last_Transaction__c == null)) {
                    coAmountsToUpdate.put(pc.ZVP_Chargent_Order__c, pc.ZVP_One_Time_Charge_Amount__c); //if multiple it will only grab one until all processed
                } //else right amount but within 15 min so just need to wait
            }

            //call charge
            map<Id, string> ordResultMap = new map<Id, string>();
            string responseData;
            for(Id ord : coToCharge){
                system.debug('chargent order to charge: ' + ord);
                ChargentOrders.TChargentOperations.TChargentResult result;
                result = ChargentOrders.TChargentOperations.ChargeOrder_Click(ord);
                system.debug('result: ' + result);
                if(result.responseData==null){
                    responseData = result.Status;
                } else{
                    responseData = result.responseData.substringBetween('"Status":"', '",');
                }
                            
                system.debug('response data status: ' + responseData);
                ordResultMap.put(ord, responseData);
            }

            //update consents
            string transStatus;
            List<ZVP_Payment_Consent__c> toUpdate = new list<ZVP_Payment_Consent__c>();
            for(ZVP_Payment_Consent__c paycon : processConsents){
                transStatus = ordResultMap.get(paycon.ZVP_Chargent_Order__c);
                if(transStatus == null){
                    continue;
                }
                else if(transStatus == 'Approved'){
                    paycon.ZVP_Consent_Status__c = 'Completed';
                    toUpdate.add(paycon);
                } else{
                    paycon.ZVP_Consent_Status__c = 'Auto Charge Failed';
                    toUpdate.add(paycon);
                }
            }

            update toUpdate;



        }    
                          
        public void finish(Database.BatchableContext BC) {

            //update chargent order amounts
            if(coAmountsToUpdate.size()>0){
                List<ChargentOrders__ChargentOrder__c> coToUpdate = new list<ChargentOrders__ChargentOrder__c>([
                                                                                                                SELECT Id, ChargentOrders__Charge_Amount__c
                                                                                                                FROM ChargentOrders__ChargentOrder__c
                                                                                                                WHERE Id IN :coAmountsToUpdate.keyset()
                                                                                                            ]);

                for(ChargentOrders__ChargentOrder__c co : coToUpdate ){
                    co.ChargentOrders__Charge_Amount__c = coAmountsToUpdate.get(co.Id);
                }

                update coToUpdate;

            }

        }
        
    }