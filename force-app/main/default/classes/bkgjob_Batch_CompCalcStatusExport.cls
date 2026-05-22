public with sharing class bkgjob_Batch_CompCalcStatusExport implements Database.batchable<SObject>{
    public string query;   

    public bkgjob_Batch_CompCalcStatusExport() {
     
        query = 'SELECT Id, ZVP_Payroll_Exported_Date__c, ZVP_Payroll_Exported_By__c, ZVP_Latest_Payroll_Export__c ' +
                'FROM ZVP_Compensation_Calculations__c ' +
                'WHERE ZVP_Compensation_Status__c = \'Submitted\'  ' +
                'AND (ZVP_Payroll_Exported_Date__c = NULL OR ZVP_Latest_Payroll_Export__c = true) ';

    }

    public Database.QueryLocator start(Database.BatchableContext BC) { 
        //system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<ZVP_Compensation_Calculations__c> exportList ) {
       
        datetime currentTime;
        Id currentUser;
 
        currentTime = datetime.now();
        currentUser = UserInfo.getUserId();

        for(ZVP_Compensation_Calculations__c cc : exportList){
            system.debug('Id: ' + cc.Id);
            system.debug('Is Latest Before Updates: ' +  cc.ZVP_Latest_Payroll_Export__c);
            if(cc.ZVP_Payroll_Exported_Date__c == NULL){
                cc.ZVP_Payroll_Exported_Date__c = currentTime;
                cc.ZVP_Payroll_Exported_By__c = currentUser; 
                cc.ZVP_Latest_Payroll_Export__c = true;
            } else {
                cc.ZVP_Latest_Payroll_Export__c = false;
            }
        }

    
        update exportList;

        
    }

    public void finish(Database.BatchableContext BC) {
    }

}