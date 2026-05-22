public without sharing class ZVP_External_Interfaces implements Database.batchable<SObject> , Database.Stateful,
        Schedulable   , Database.AllowsCallouts {
    //Set<ID> Ids = new Set<ID>();

    public String query =  'SELECT Id, ZVP_Queue_Type__c, ZVP_Action_Type__c, ZVP_Related_Record_Id__c, ' +
            ' Status__c, ZVP_Error_Message__c, ZVP_Sent_Timestamp__c, ZVP_Process_Attempts__c ' +
            ' FROM ZVP_QO_INTERFACE__c ' +
            ' WHERE ZVP_Queue_Type__c in ( \'Contract\', \'Chargent Transaction\' ) ' +
            ' and  Status__c in (\'NEW\', \'REPROCESS\') ' +
            ' and CreatedDate < :time_15Secs_back ' +
            ' Order by CreatedDate  ';

    private static integer MaxAttempsCount = 10;
    public DateTime time_15Secs_back;
    //public void ZVP_External_Interfaces() {

    //}
    //public void ZVP_External_Interfaces( Set<ID> p_Ids ) {
    //    Ids = p_ids;
    //}
    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        time_15Secs_back = System.now().addSeconds(-15);
        return Database.getQueryLocator(query);
    }

    public void execute(SchedulableContext sc) {
       Database.executeBatch(new ZVP_External_Interfaces(), 1);
    }

    //global void execute(SchedulableContext context){
    //    ProcessExternalInterfaces(null);
    //}

    public void execute(Database.BatchableContext BC, List<ZVP_QO_INTERFACE__c> lstoq ) {
        ProcessExternalInterfaces(lstoq);
    }
        //@future(callout=true)
    public static void ProcessExternalInterfaces(List<ZVP_QO_INTERFACE__c> queueRecords){
        try{
            /*
            List<ZVP_QO_INTERFACE__c> queueRecords = [SELECT Id, ZVP_Queue_Type__c, ZVP_Action_Type__c, ZVP_Related_Record_Id__c, 
                                                     Status__c, 
                                                      ZVP_Error_Message__c, ZVP_Sent_Timestamp__c, ZVP_Process_Attempts__c
                                                      FROM ZVP_QO_INTERFACE__c 
                                                     WHERE id in :Ids
                                                     and Status__c in ('NEW', 'ERROR', 'REPROCESS')];
            
            */
            List<ZVP_QO_INTERFACE__c> newContracts = new List<ZVP_QO_INTERFACE__c>();
            List<ZVP_QO_INTERFACE__c> amendmentOrders = new List<ZVP_QO_INTERFACE__c>();
            List<ZVP_QO_INTERFACE__c> distChanges = new List<ZVP_QO_INTERFACE__c>();
            List<ZVP_QO_INTERFACE__c> chargentTransactions = new List<ZVP_QO_INTERFACE__c>();
            
            List<ZVP_QO_INTERFACE__c> maxRetryLimitRecords = new List<ZVP_QO_INTERFACE__c>();
            
            // For each record:         
            for(ZVP_QO_INTERFACE__c queueRecord : queueRecords){
                
                // only process record if attempt limit not reached or if flagged for reprocess
               if(queueRecord.ZVP_Process_Attempts__c < MaxAttempsCount || queueRecord.Status__c == 'REPROCESS'){
             
                    // Switch on type for logic path
                    if(queueRecord.ZVP_Queue_Type__c == 'Contract'){
                        if(queueRecord.ZVP_Action_Type__c == 'New Contract'){
                            newContracts.add(queueRecord);
                        }else if(queueRecord.ZVP_Action_Type__c == 'Amended Contract'){
                            amendmentOrders.add(queueRecord);
                        }else if(queueRecord.ZVP_Action_Type__c == 'Updated Distribution'){
                            distChanges.add(queueRecord);
                        }
                    }
                    else if(queueRecord.ZVP_Queue_Type__c == 'Chargent Transaction'){
                        chargentTransactions.add(queueRecord);
                    }      
                }else{
                    maxRetryLimitRecords.add(queueRecord);
                }                  
            } 
            
            // Pass queue records to handler classes
            List<ZVP_QO_INTERFACE__c> newContractResults = ZVP_External_Interfaces_VPO_CPQOrders.SendNewContracts(newContracts);   
            List<ZVP_QO_INTERFACE__c> amendmentOrderResults = ZVP_External_Interfaces_VPO_CPQOrders.SendAmendmentOrders(amendmentOrders); 
            List<ZVP_QO_INTERFACE__c> distChangeResults = ZVP_External_Interfaces_VPO_CPQOrders.SendDistributionChanges(distChanges); 
            List<ZVP_QO_INTERFACE__c> newPaymentResults = ZVP_External_Interfaces_VPO_Chargent.SendNewTransactions(chargentTransactions);
            
            // Update all queue records with results
            List<ZVP_QO_INTERFACE__c> results = new List<ZVP_QO_INTERFACE__c>();
            results.addAll(newContractResults);
            results.addAll(amendmentOrderResults);
            results.addAll(distChangeResults);
            results.addAll(newPaymentResults);
            for(ZVP_QO_INTERFACE__c queueRecord : results){
                queueRecord.ZVP_Sent_Timestamp__c = DateTime.now();
                queueRecord.ZVP_Process_Attempts__c++;
                
                if(queueRecord.Status__c != 'SUCCESS'){                    
                   if(queueRecord.Status__c == 'NEW' || queueRecord.Status__c == 'REPROCESS'){                    
                        queueRecord.Status__c = 'ERROR';
                        queueRecord.ZVP_Error_Message__c = 'An unknown error occurred';
                    }
                }
            }
            
            System.debug(results);
            
            List<Database.SaveResult> saveResults = Database.update(results, false);   
            System.debug(saveResults);
            
            // Send Email for max retry records
            SendMaxRetryRecordsErrorEmail(maxRetryLimitRecords);
            
            // Log Successful Process Run
            // Commenting this out because this system is garbage. It doesnt allow an http callout AFTER an email OR DML. I'm doing both. The solution: put the callout in a 'future' method. *OBNOXIUOS BUZZER* can't call a 'future' method from a 'future' method. why? because arbitrary limitations.  
            //Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/ent/sales/v1/successfulprocessrun/SFDCExternalInterfaces?nextExpectedRun=' + Datetime.now().addMinutes(10).format('yyyy-MM-dd\'T\'HH:mm:ss.SSSZ'), 'POST', null, new List<object>());    
        }
        catch(exception e){
            SendErrorEmail('<h3>An error occurred trying to process external interfaces:</h3>\r\n\r\n<p>' + e.getMessage() + '</p>');
        }
    }

    public static void SendMaxRetryRecordsErrorEmail(List<ZVP_QO_INTERFACE__c> queueRecords){
        if ( Util.GetEnvironment() <> 'SFPRD'  )   Return;     // Skip Max Retry Emails in Non Production

        if(queueRecords.size() > 0){
            string body = '<h3>The following external interface queue records have reached their maximum retry limit: </h3>\r\n\r\n<table border="1">' +
                '<tr><td>Queue Record ID</td><td>Record Action</td><td>Error Message</td></tr>';
            for (ZVP_QO_INTERFACE__c queueRecord : queueRecords){
                body += '<tr>';
                body += '<td>'+ queueRecord.Id + '</td>';
                body += '<td>'+ queueRecord.ZVP_Action_Type__c + '</td>';
                body += '<td>'+ queueRecord.ZVP_Error_Message__c + '</td>';
                body += '</tr>';
            }
            body += '</table>';
            
            SendErrorEmail(body);
        }       
    }
    
    public static void SendErrorEmail(String body){
        /*
        System.debug('Sending error email: ' + body);
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new List<string> {'salesforcecrm@valpak.com'});
        
        String env = GetEnvironment();        
        mail.setSubject('[' + env + '] Error: Salesforce external interfaces');
        mail.setHtmlBody(body);
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] {mail});
        */
        Util.sendMail('salesforcecrm@valpak.com', 'Error: Salesforce external interfaces', body);
    }    
    /*
    public static string GetEnvironment(){
        String boxName = UserInfo.getUserName().substringAfterLast('.'); 
        if (boxName == 'sftst'){
            return 'TEST';
        }else if(boxName == 'com'){
            return 'PRD';
        }else{
            return 'DEV';
        }
    }
    */
    public void finish(Database.BatchableContext BC) {

    }
}