public class ZVP_External_Interfaces_VPO_Chargent {
    
    public static List<ZVP_QO_INTERFACE__c> SendNewTransactions(List<ZVP_QO_INTERFACE__c> queueRecords){
        try{ 
            if(queueRecords.size() == 0) return queueRecords;
            
            // Query related data
            Set<Id> transactionIds = new Set<Id>();
            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
                transactionIds.add(queueRecord.ZVP_Related_Record_Id__c);
            } 
            
            List<ChargentOrders__Transaction__c> transactions = [SELECT Client_Org_Id__c, Franchise_Id__c, ChargentOrders__Payment_Method__c, ChargentOrders__Amount__c,  ChargentOrders__Gateway_Date__c, ZVP_Check_Number__c,
                                                                 Id, Name, ChargentOrders__Type__c, ChargentOrders__Card_Last_4__c, ChargentOrders__Credit_Card_Name__c, ChargentOrders__Credit_Card_Type__c,
                                                                 ChargentOrders__Order__r.ChargentOrders__Card_Month_Indicator__c, ChargentOrders__Order__r.ChargentOrders__Card_Year_Indicator__c, 
                                                                 ChargentOrders__Order__r.ChargentOrders__Check_Number__c, ZVP_Authorized_By_Username__c, ZVP_Charged_By_Username__c, ZVP_Refunded_By_Username__c, ZVP_Voided_By_Username__c 
                                                                 FROM ChargentOrders__Transaction__c  WHERE Id IN :transactionIds];
                System.debug('Payments transactions: ' + transactions);
            
            // Transform data into service contract lists. batches of 250
            List<List<VPOPaymentsWorklistContract>> serviceContractBatches = new List<List<VPOPaymentsWorklistContract>>();
            serviceContractBatches.add(new List<VPOPaymentsWorklistContract>());
            for(ChargentOrders__Transaction__c trans : transactions){
                List<VPOPaymentsWorklistContract> currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                if(currentBatch.size() >= 250){serviceContractBatches.add(new List<VPOPaymentsWorklistContract>());  currentBatch = serviceContractBatches[serviceContractBatches.size() - 1];
                }
                
                try{                
                    currentBatch.add(new VPOPaymentsWorklistContract(trans));
                }catch (Exception e){
                    ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(trans.Id, queueRecords);  queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = e.getMessage();
                }
            }
            
            // Call REST service for each batch
            for(List<VPOPaymentsWorklistContract> batch : serviceContractBatches){
                if(batch.size() > 0){
                    boolean success = false;
                    string responseException = null;
                    try{
                        Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/ent/sales/v1/orderworkflow/paymentsworklist', 'POST', null, batch);   
                        success = true;
                    }
                    catch(Exception e){
                        responseException = e.getMessage(); success = false;
                    }
                    
                    // Handle response as success/failure
                    for(VPOPaymentsWorklistContract paymentContract : batch){                
                        ZVP_QO_INTERFACE__c queueRecord = GetQueueRecordById(paymentContract.TransactionId, queueRecords);                         
                        if(success){
                           queueRecord.Status__c = 'SUCCESS';
                            queueRecord.ZVP_Error_Message__c = '';
                        }else{
                            queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = responseException;
                        } 
                    }
                }
            }
        }catch(Exception e){
            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
                queueRecord.Status__c = 'ERROR'; queueRecord.ZVP_Error_Message__c = e.getMessage();
            }
        }
        
        return queueRecords;
    }
    
    public static ZVP_QO_INTERFACE__c GetQueueRecordById(string TransactionId, List<ZVP_QO_INTERFACE__c> queueRecords){
        for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
            if(TransactionId == queueRecord.ZVP_Related_Record_Id__c){ 
                return queueRecord;
            }
        }
        
        return null;
    }
    
    public class VPOPaymentsWorklistContract
    {
        public String CashierUsername_Authorized;
        public String CashierUsername_Charged;
        public String CashierUsername_Refunded;
        public String CashierUsername_Voided;
        public integer ClientOrgId;
        public integer FranchiseId;
        public PaymentMethod PaymentType;
        public decimal TransactionAmount;
        public DateTime TransactionDate;
        public string TransactionId;
        public string TransactionNumber;
        public TransType TransactionType;
  
        public integer CardExpirationMonth;
        public integer CardExpirationYear;
        public string CardHolderName;
        public CreditCardType CardType;
        public string CheckCCNumber; 
        
        public VPOPaymentsWorklistContract(ChargentOrders__Transaction__c trans){
            CashierUsername_Authorized = trans.ZVP_Authorized_By_Username__c;
            CashierUsername_Charged = trans.ZVP_Charged_By_Username__c;
            CashierUsername_Refunded = trans.ZVP_Refunded_By_Username__c;
            CashierUsername_Voided = trans.ZVP_Voided_By_Username__c;            
            ClientOrgId = (integer)trans.Client_Org_Id__c;
            FranchiseId = (integer)trans.Franchise_Id__c;
            TransactionAmount = trans.ChargentOrders__Amount__c;
            TransactionDate = trans.ChargentOrders__Gateway_Date__c;
            TransactionId = trans.Id;
            TransactionNumber = trans.Name;
            
            if(trans.ChargentOrders__Type__c == 'Authorization'){ TransactionType = TransType.Authorization;
            } else if(trans.ChargentOrders__Type__c == 'Charge'){
                TransactionType = TransType.Charge;
            } else if(trans.ChargentOrders__Type__c == 'Void'){ TransactionType = TransType.Voided;
            } else if(trans.ChargentOrders__Type__c == 'Refund'){
                TransactionType = TransType.Refund;
            }else{ throw new InvalidTypeException('Transaction type not recognized: ' + trans.ChargentOrders__Type__c);
            }
            
            if(trans.ChargentOrders__Payment_Method__c == 'Check'){ PaymentType = PaymentMethod.Check;     
            }else if(trans.ChargentOrders__Payment_Method__c == 'Bank Account'){ PaymentType = PaymentMethod.Check;     
            }else if(trans.ChargentOrders__Payment_Method__c == 'Check (Paper)'){
                PaymentType = PaymentMethod.Check_Paper; 
                CheckCCNumber = trans.ZVP_Check_Number__c;
            } else if(trans.ChargentOrders__Payment_Method__c == 'Cash'){ PaymentType = PaymentMethod.Cash; 
            } else if(trans.ChargentOrders__Payment_Method__c == 'Credit Card'){
                PaymentType = PaymentMethod.Credit_Card;   
                CardHolderName = trans.ChargentOrders__Credit_Card_Name__c;
                CheckCCNumber = trans.ChargentOrders__Card_Last_4__c;
                if (trans.ChargentOrders__Order__r.ChargentOrders__Card_Month_Indicator__c != null) CardExpirationMonth = integer.valueOf(trans.ChargentOrders__Order__r.ChargentOrders__Card_Month_Indicator__c);   
                if (trans.ChargentOrders__Order__r.ChargentOrders__Card_Year_Indicator__c != null) CardExpirationYear = integer.valueOf(trans.ChargentOrders__Order__r.ChargentOrders__Card_Year_Indicator__c);  
                
                switch on trans.ChargentOrders__Credit_Card_Type__c{
                    when 'Visa' { CardType = CreditCardType.Visa; 
                    }
                    when 'Mastercard' { CardType = CreditCardType.Mastercard;  
                    }
                    when 'Discover'{ CardType = CreditCardType.Discover; 
                    }
                    when 'American Express', 'AMEX'{ CardType = CreditCardType.Amex;  
                    }
                    when 'MC Eurocard'{ CardType = CreditCardType.MC_Eurocard; 
                    }
                    when 'UK Maestro'{ CardType = CreditCardType.UK_Maestro;
                    } 
                    when 'JCB Card'{ CardType = CreditCardType.JCB_Card; 
                    }
                    when 'Solo'{ CardType = CreditCardType.Solo; 
                    }
                    when 'Electron'{
                        CardType = CreditCardType.Electron; 
                    }
                    when else {
                        throw new InvalidTypeException('Credit card type not recognized: ' + trans.ChargentOrders__Credit_Card_Type__c);
                    }
                }
                
                /*if(trans.ChargentOrders__Credit_Card_Type__c == 'Visa'){
                    CardType = CreditCardType.Visa;  
                }else if(trans.ChargentOrders__Credit_Card_Type__c == 'Mastercard')   {
                    CardType = CreditCardType.Mastercard;  
                } else if(trans.ChargentOrders__Credit_Card_Type__c == 'Discover')   {
                    CardType = CreditCardType.Discover;  
                } else if(trans.ChargentOrders__Credit_Card_Type__c == 'American Express')   {
                    CardType = CreditCardType.Amex;  
                } else if(trans.ChargentOrders__Credit_Card_Type__c == 'MC Eurocard')   {
                    CardType = CreditCardType.MC_Eurocard;  
                } else if(trans.ChargentOrders__Credit_Card_Type__c == 'UK Maestro')   {
                    CardType = CreditCardType.UK_Maestro;  
                } else if(trans.ChargentOrders__Credit_Card_Type__c == 'JCB Card')   {
                    CardType = CreditCardType.JCB_Card;  
                } else if(trans.ChargentOrders__Credit_Card_Type__c == 'Solo')   {
                    CardType = CreditCardType.Solo;  
                } else if(trans.ChargentOrders__Credit_Card_Type__c == 'Electron')   {
                    CardType = CreditCardType.Electron;  
                } else{
                    throw new InvalidTypeException('Credit card type not recognized: ' + trans.ChargentOrders__Credit_Card_Type__c);
                }*/
            }else{
                throw new InvalidTypeException('Payment type not recognized: ' + trans.ChargentOrders__Payment_Method__c);
            }            
        }
    }
    
    public enum TransType
    {
        Authorization,
        Charge,
        Voided,
        Refund
    }

    public enum PaymentMethod
    {
        Credit_Card,
        Check,
        Check_Paper,
        Cash
    }

    public enum CreditCardType
    {
        Visa,
        Mastercard,
        Discover,
        Amex,
        MC_Eurocard,
        UK_Maestro,
        JCB_Card,
        Solo,
        Electron
    }
    
    public class InvalidTypeException extends Exception{}
}