@RestResource(urlMapping='/AccountBalancesUpdateService/*')

global with sharing class sfRest_AccountBalancesUpdateService {
   
    @HttpPost
    global static List<AcctBalances> IntfPost(List<AcctBalances> intfd) {
        Logger.debug('sfRest_AccountBalancesUpdateService called');

        //return if empty
        if (intfd == null) return intfd;

        LogMessage logMessage = new LogMessage('{0} accounts passed.', intfd.size());
        Logger.debug(logMessage);

        //get accounts
        List<Account> updateAccts = new List<Account>();
        Set<String> acctExtIds = new Set<String>();
        map<Id, Account> mapIdAccount = new map<Id, Account>();
        Map<String, Account> mapExtIdAccount = new map<String, Account>();

        for(AcctBalances acctbal : intfd){
            acctExtIds.add(acctbal.ClientId);
        }

        List<Account> accts = [ SELECT Id, ZVP_External_ID__c, ZVP_Current_Balance__c, ZVP_31_60_Days_Balance__c, 
                                    ZVP_61_90_Days_Balance__c, ZVP_90_Days_Balance__c, ZVP_Last_Payment_Date__c, 
                                    ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c  
                                FROM Account 
                                WHERE ZVP_External_ID__c IN :acctExtIds];

        for(Account a : accts){
            mapExtIdAccount.put(a.ZVP_External_ID__c, a);
        }

        //determine if account balances changed
        for( AcctBalances ab : intfd){
            Account a = null;
            a = mapExtIdAccount.get(ab.ClientId);
            
            if(a==null){
                ab.ReturnMessage = 'Account not found';
                ab.LogMessage = 'Account not found';
            } else if(a.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c ){
                ab.LogMessage = 'Franchise on SF Billing';
            } else if(a.ZVP_Current_Balance__c <> ab.CurrentBalance){
                a.ZVP_Current_Balance__c = ab.CurrentBalance;
                a.ZVP_31_60_Days_Balance__c = ab.x31to60Balance;
                a.ZVP_61_90_Days_Balance__c = ab.x61to90Balance;
                a.ZVP_90_Days_Balance__c = ab.x90PlusBalance;
                a.ZVP_Last_Payment_Date__c = ab.LastPaymentDate;
                updateAccts.add(a);
                mapIdAccount.put(a.Id, a);
            } else if(a.ZVP_31_60_Days_Balance__c <> ab.x31to60Balance){
                a.ZVP_Current_Balance__c = ab.CurrentBalance;
                a.ZVP_31_60_Days_Balance__c = ab.x31to60Balance;
                a.ZVP_61_90_Days_Balance__c = ab.x61to90Balance;
                a.ZVP_90_Days_Balance__c = ab.x90PlusBalance;
                a.ZVP_Last_Payment_Date__c = ab.LastPaymentDate;
                updateAccts.add(a);
                mapIdAccount.put(a.Id, a);
            } else if(a.ZVP_61_90_Days_Balance__c <> ab.x61to90Balance){
                a.ZVP_Current_Balance__c = ab.CurrentBalance;
                a.ZVP_31_60_Days_Balance__c = ab.x31to60Balance;
                a.ZVP_61_90_Days_Balance__c = ab.x61to90Balance;
                a.ZVP_90_Days_Balance__c = ab.x90PlusBalance;
                a.ZVP_Last_Payment_Date__c = ab.LastPaymentDate;
                updateAccts.add(a);
                mapIdAccount.put(a.Id, a);
            } else if(a.ZVP_90_Days_Balance__c <> ab.x90PlusBalance){
                a.ZVP_Current_Balance__c = ab.CurrentBalance;
                a.ZVP_31_60_Days_Balance__c = ab.x31to60Balance;
                a.ZVP_61_90_Days_Balance__c = ab.x61to90Balance;
                a.ZVP_90_Days_Balance__c = ab.x90PlusBalance;
                a.ZVP_Last_Payment_Date__c = ab.LastPaymentDate;
                updateAccts.add(a);
                mapIdAccount.put(a.Id, a);
            } else if(a.ZVP_Last_Payment_Date__c <> ab.LastPaymentDate){
                a.ZVP_Current_Balance__c = ab.CurrentBalance;
                a.ZVP_31_60_Days_Balance__c = ab.x31to60Balance;
                a.ZVP_61_90_Days_Balance__c = ab.x61to90Balance;
                a.ZVP_90_Days_Balance__c = ab.x90PlusBalance;
                a.ZVP_Last_Payment_Date__c = ab.LastPaymentDate;
                updateAccts.add(a);
                mapIdAccount.put(a.Id, a);
            } else {
                ab.LogMessage = 'No updates needed';
            }

        }  

        //get counts
        Integer acctNotFound = 0;
        Integer acctSFB = 0;
        Integer acctUpdate = 0;
        Integer acctNoChange = 0;
        for(AcctBalances ab : intfd){
            switch on ab.LogMessage {
                when 'Account not found' { 
                    acctNotFound += 1;
                }
                when 'Franchise on SF Billing' {
                    acctSFB += 1;
                }
                when 'No updates needed' {
                    acctNoChange += 1;
                }
                when else {
                    acctUpdate += 1;
                }
            }

        }
        
        List<Object> counts = new List<Object>();
        counts.add(acctNotFound);
        counts.add(acctSFB);
        counts.add(acctUpdate);
        counts.add(acctNoChange);

        LogMessage logMessageList = new logMessage('intfd list processed. Save not attempted yet. {0} accounts not found. {1} accounts on SF Billing. {2} accounts that need update. {3} accounts to skip as no change.', counts);
        Logger.debug(logMessageList); 
        
        //Update accounts
        if(updateAccts.size()>0){

            Database.SaveResult[] srList = Database.update(updateAccts, false);
            Logger.debug('Save Results', srList);
            
            for(Database.SaveResult sr : srList){
                string acctExt = mapIdAccount.get(sr.getId()).ZVP_External_ID__c;
                for(AcctBalances abal : intfd){
                    if(abal.ClientId == acctExt){
                        if(sr.isSuccess()){
                            abal.LogMessage = 'Updated';
                        } else {
                            for(Database.Error err : sr.getErrors()) {
                                abal.ReturnMessage += err.getMessage() + ' ';
                                abal.LogMessage += err.getMessage() + ' ';
                            }
                            
                        }
                    }
                }
            }
        }
      /*  
        //Review results and email failures
        for (AcctBalances actbal : intfd){
            system.debug(actbal.ClientId + ': ' + actbal.ReturnMessage);
            
            String body = null;
            If(actbal.ReturnMessage <> 'Success' && actbal.ReturnMessage <> 'Franchise on SF Billing'){
                body += actbal.ClientId + ': ' + actbal.ReturnMessage + '\n';
            }

            if(body <> null){
                String orgName = null;
                System.Domain domain = System.DomainParser.parse(URL.getOrgDomainUrl());
                orgName = domain.getSandboxName();
                if(orgName == null){
                    orgName = '[PRD]';
                } else {
                    orgName = '[' + orgName + ']';
                }
                Messaging.SingleEmailMessage message = new Messaging.SingleEmailMessage();
                message.toAddresses = new String[] { 'salesforcecrm@valpak.com' };
                message.optOutPolicy = 'FILTER';
                message.subject = orgName + ' ERROR AccountBalancesUpdateService';
                message.setHtmlBody(body);
                Messaging.SingleEmailMessage[] messages =   new List<Messaging.SingleEmailMessage> {message};
                
                if(!test.isRunningTest()) Messaging.SendEmailResult[] results = Messaging.sendEmail(messages);
            }
        }
*/

        Logger.saveLog();

        //return results
        return intfd;
    }

    // This is Interface Data Structure
    global class AcctBalances {
        global String ClientId;
        global Decimal CurrentBalance;
        global Decimal x31to60Balance;
        global Decimal x61to90Balance;
        global Decimal x90PlusBalance;
        global Date LastPaymentDate;
        global String ReturnMessage; 
        global String LogMessage;   
    }
}