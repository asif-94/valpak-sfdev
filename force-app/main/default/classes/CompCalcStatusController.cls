// Elle Baird created 4/9/2020
// Used with lwcCompCalcStatusMassUpdate 
// research offset instead of prevReturned
// 
// 
public with sharing  class CompCalcStatusController {

    /**********************************************************************************
    * Build picklist options
    * *******************************************************************************/
    
    //Franchise
    @AuraEnabled(cacheable=true)
    public static List<Franchise> getFranchiseOptions(){
        try {
            list<Franchise> franList = new list<Franchise>();
            List<ZVP_UserStaff__c> usList = new List<ZVP_UserStaff__c>([ SELECT ZVP_Account__r.ZVP_Franchise_Display_Name__c, ZVP_Account__r.AccountNumber
                                                                            FROM ZVP_UserStaff__c
                                                                            WHERE ZVP_Account__r.ZVP_Franchise_Display_Name__c <> NULL
                                                                            ORDER BY ZVP_Account__r.ZVP_Franchise_Display_Name__c]); 
            
            
            //get unique
            set<String> nameSet = new set<string>();
            nameSet = CPQ_Utils.getStringSetFromList(usList, 'ZVP_Account__r.ZVP_Franchise_Display_Name__c');
            for(string s : nameSet){
                Franchise u = new Franchise();
                u.FranchiseName = s;
                franList.add(u);
            }
            return franList;
        } catch (Exception e) {
            System.debug('Exception: '+e.getMessage());
            return null;
        }
    } 

    //User staff positions
    @AuraEnabled(cacheable=true)
    public static List<sObject> getPositionOptions(){
        try {
            
            AggregateResult[] agg = [ SELECT ZVP_Staff_Position__c
                                    FROM ZVP_UserStaff__c
                                    GROUP BY ZVP_Staff_Position__c
                                    ORDER BY ZVP_Staff_Position__c]; 
            
            return agg;
        } catch (Exception e) {
            System.debug('Exception: '+e.getMessage());
            return null;
        }
    } 

    //Operating Regions
    @AuraEnabled(cacheable=true)
    public static List<Region> getRegionOptions(){
        try {
            
            AggregateResult[] agg = [ SELECT ZVP_Operational_Region__c
                                    FROM Account 
                                    WHERE Type = 'Franchise' 
                                    and ZVP_Operational_Region__c <> null
                                    GROUP BY ZVP_Operational_Region__c
                                    ORDER BY ZVP_Operational_Region__c]; 
            
            list<Region> regLst = new list<Region>();
            Region al = new Region();
            al.opRegion = 'All';
            regLst.add(al);
            for (AggregateResult ar : agg)  {
                Region r = new Region();
                r.opRegion = (String)ar.get('ZVP_Operational_Region__c');
                regLst.add(r);
            }
            return regLst;
        } catch (Exception e) {
            System.debug('Exception: '+e.getMessage());
            return null;
        }
    } 

    //User Staff Names
    //Potentially narrow down if franchises are selected otherwise all
    @AuraEnabled(cacheable=true)
    public static List<Users> getUserOptions(){
        try {
            List<Users> userList = new list<Users>();
             
            List<ZVP_UserStaff__c> staff = new list<ZVP_UserStaff__c>([ SELECT ZVP_User_Staff_Name__c, ZVP_User__r.ZVP_Reports_to__r.Name, ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name
                                                                        FROM ZVP_UserStaff__c 
                                                                        WHERE ZVP_User__c <> NULL OR ZVP_Non_User_Contact__c <> NULL
                                                                        ORDER BY ZVP_User_Staff_Name__c ]); 
            
            //get unique
            set<String> nameSet = new set<string>();
            for(ZVP_UserStaff__c us : staff){
                nameSet.add(us.ZVP_User_Staff_Name__c);
                if(us.ZVP_User__r.ZVP_Reports_to__r.Name <> null) nameSet.add(us.ZVP_User__r.ZVP_Reports_to__r.Name);
                if(us.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name <> null) nameSet.add(us.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name);
            }

            for(string s : nameSet){
                Users u = new Users();
                u.UserName = s;
                userList.add(u);
            }

            return userList;
        } catch (Exception e) {
            System.debug('Exception: '+e.getMessage());
            return null;
        }
    } 

     /**********************************************************************************
     * Get user staff Ids string
     * *******************************************************************************/
    @AuraEnabled(cacheable=true)
    public static string getUserStaffIdString(List<String> franchises, List<String> UserNames){
        string staffIds = '';
        string dynQuery;
        list<ZVP_UserStaff__c> userStaffList = new list<ZVP_UserStaff__c>();


        dynQuery = 'SELECT Name ' +
                    'FROM ZVP_UserStaff__c ' ;
        
        if(UserNames.size()>0 && franchises.size()>0){ 
            dynQuery += 'WHERE ZVP_User_Staff_Name__c IN :userNames AND ZVP_Account__r.ZVP_Franchise_Display_Name__c IN :franchises ';
        }else if (UserNames.size()>0){
            dynQuery += 'WHERE ZVP_User_Staff_Name__c IN :userNames ';
        }else if(franchises.size()>0){
            dynQuery += 'WHERE ZVP_Account__r.ZVP_Franchise_Display_Name__c IN :franchises ';
        }
        
        system.debug('dynQuery: ' + dynQuery);
        userStaffList = Database.query(dynQuery);

        if(userStaffList.size()>0){
            set<string> userStaffSet = CPQ_Utils.getStringSetFromList(userStaffList, 'Name');
            for(string s : userStaffSet){
                staffIds += (staffIds==''?'':',')+s;
            }
        }

        system.debug('staffIds: ' + staffIds);
        return staffIds;
    }

     /**********************************************************************************
     * Get franchise id string  
     * *******************************************************************************/
    @AuraEnabled(cacheable=true)
    public static string getAccountNumberString(list<string> franchises){
        string acctNum = '';

        list<Account> frans = new List<Account>([SELECT AccountNumber FROM Account WHERE ZVP_Franchise_Display_Name__c IN :franchises]);

        if(frans.size()>0){
            set<string> acctSet = CPQ_Utils.getStringSetFromList(frans, 'AccountNumber');
            for(string s : acctSet){
                acctNum += (acctNum==''?'':',')+s;
            }
        }
        system.debug('acctNum: ' + acctNum);
        return acctNum;
    }


     /**********************************************************************************
     * Return compensation calculations based on selected filter values 
     * *******************************************************************************/
   /* 
     @AuraEnabled(cacheable=true)
     public static List<ZVP_Compensation_Calculations__c> getCompCalcs(){
  
         //variables
         List<ZVP_Compensation_Calculations__c> compCalcsList = new List<ZVP_Compensation_Calculations__c>( [
            SELECT 
                Id 
                ,Name 
                ,ZVP_User_Staff_Name__c 
                ,ZVP_User_Staff_Position__c
                ,ZVP_User_Staff__r.Name 
                ,ZVP_User_Staff__r.ZVP_User__r.Name
                ,ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.Name
                ,ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name
                ,ZVP_Account__c 
                ,ZVP_Account_Name__c 
                ,ZVP_Account__r.ZVP_Franchise__r.AccountNumber
                ,ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.AccountId
                ,ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Account.Name
                ,ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.AccountNumber
                ,ZVP_Calculated_Comm_Rate__c 
                ,ZVP_Calculated_Compensation_Amount__c 
                ,ZVP_Calculated_Net_Total__c 
                ,ZVP_Compensation_Type__c 
                ,ZVP_Compensation_Date__c 
                ,ZVP_Process_Eligible_Date__c
                ,ZVP_Compensation_Status__c 
                ,ZVP_Product_Code__c
                ,ZVP_Franchise__c 
                ,ZVP_Invoice_Line__c 
                ,ZVP_Invoice_Line_Name__c 
                ,ZVP_Invoice_Line_Amount__c 
                ,ZVP_Invoice_Line__r.ZVP_Order_Product_Discount_Promotion__c
                ,ZVP_Invoice_Number__c 
                ,ZVP_Invoice_Line__r.blng__Invoice__c  
                ,ZVP_Invoice_Line__r.blng__OrderProduct__r.OrderId  
                ,ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Name  
                ,ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c  
                ,ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.Name  
                ,ZVP_User_Staff__r.ZVP_Account__r.ZVP_Operational_Region__c
                ,ZVP_Quote_Number__c
                ,ZVP_Invoice_Paid_in_Full_Date__c 
                ,ZVP_Invoice_Line__r.blng__Invoice__r.ZVP_Invoice_Posting_Date__c
                ,ZVP_Latest_Rejected_Date__c 
                ,ZVP_Latest_Rejected_Reason__c 
                ,ZVP_Percentage_Responsible__c 
                ,RecordType.DeveloperName
                ,ZVP_Compensation_Notes__c
            FROM ZVP_Compensation_Calculations__c
            WHERE ZVP_Compensation_Status__c IN ('Eligible for Approval', 'Ready for Submission', 'Rejected')
            and ZVP_User_Staff__r.ZVP_Account__c != null    // Not Show When No Permission to See Staff Info 
            and ZVP_User_Staff__c != null // Not Show When No Permission to See Staff Info
            and (RecordType.DeveloperName = 'ZVP_Manual_Comp_Calculation' OR ZVP_Invoice_Line__r.blng__OrderProduct__r.OrderId != null) //CCO ISR vis issues
            ORDER BY ZVP_Compensation_Date__c
         ] );

         system.debug('comp calc size ' + compCalcsList.size());
   
            return compCalcsList;
     }
*/
    /**********************************************************************************
     * Return compensation calculations based on selected filter values 
     * *******************************************************************************/
    
     @AuraEnabled
     public static List<ZVP_Compensation_Calculations__c> getCompCalcsFilter(string operatingRegion, list<string> franList, list<string> positionList, list<string> userList,
            string recordType, string compStatus, date toDate){
        
        system.debug('operating region: ' + operatingRegion);
        system.debug('franList: ' + franList.size());
        system.debug('positionList: ' + positionList.size());
        system.debug('userList: ' + userList.size());
        system.debug('recordType: ' + recordType);
        system.debug('compStatus: ' + compStatus);
        system.debug('toDate: ' + toDate);


        List<ZVP_Compensation_Calculations__c> compCalcsList = new List<ZVP_Compensation_Calculations__c>();

         string query =
            'SELECT ' +
                'Id  ' +
                ',Name  ' +
                ',ZVP_User_Staff_Name__c  ' +
                ',ZVP_User_Staff_Position__c ' +
                ',ZVP_User_Staff__r.Name  ' +
                ',ZVP_User_Staff__r.ZVP_User__r.Name ' +
                ',ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.Name ' +
                ',ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name ' +
                ',ZVP_Account__c  ' +
                ',ZVP_Account_Name__c  ' +
                ',ZVP_Account__r.ZVP_Franchise__r.AccountNumber ' +
                ',ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.AccountId ' +
                ',ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Account.Name ' +
                ',ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.AccountNumber ' +
                ',ZVP_Calculated_Comm_Rate__c  ' +
                ',ZVP_Calculated_Compensation_Amount__c  ' +
                ',ZVP_Calculated_Net_Total__c  ' +
                ',ZVP_Compensation_Type__c  ' +
                ',ZVP_Compensation_Date__c  ' +
                ',ZVP_Process_Eligible_Date__c ' +
                ',ZVP_Compensation_Status__c  ' +
                ',ZVP_Product_Code__c ' +
                ',ZVP_Franchise__c  ' +
                ',ZVP_Invoice_Line__c  ' +
                ',ZVP_Invoice_Line_Name__c  ' +
                ',ZVP_Invoice_Line_Amount__c  ' +
                ',ZVP_Invoice_Line__r.ZVP_Order_Product_Discount_Promotion__c ' +
                ',ZVP_Invoice_Number__c  ' +
                ',ZVP_Invoice_Line__r.blng__Invoice__c  ' + 
                ',ZVP_Invoice_Line__r.blng__OrderProduct__r.OrderId   ' +
                ',ZVP_Invoice_Line__r.blng__OrderProduct__r.Order.Name   ' +
                ',ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__c  ' + 
                ',ZVP_Invoice_Line__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.Name   ' +
                ',ZVP_User_Staff__r.ZVP_Account__r.ZVP_Operational_Region__c ' +
                ',ZVP_Quote_Number__c ' +
                ',ZVP_Invoice_Paid_in_Full_Date__c  ' +
                ',ZVP_Invoice_Line__r.blng__Invoice__r.ZVP_Invoice_Posting_Date__c ' +
                ',ZVP_Latest_Rejected_Date__c  ' +
                ',ZVP_Latest_Rejected_Reason__c  ' +
                ',ZVP_Percentage_Responsible__c  ' +
                ',RecordType.DeveloperName ' +
                ',ZVP_Compensation_Notes__c ' +
            'FROM ZVP_Compensation_Calculations__c ' +
            'WHERE ZVP_User_Staff__r.ZVP_Account__c != null  ' +    
            'and ZVP_User_Staff__c != null  ' + 
            'and (RecordType.DeveloperName = \'ZVP_Manual_Comp_Calculation\' OR ZVP_Invoice_Line__r.blng__OrderProduct__r.OrderId != null) ' ; 
            
            //if operating region is not null
            if(operatingRegion <> 'All'){
                query = query + 'and ZVP_User_Staff__r.ZVP_Account__r.ZVP_Operational_Region__c = :operatingRegion ';
            }

            //if franList is not null
            if(franList.size()>0){
                query = query + 'and ZVP_Franchise__c IN :franList ';
            }

            //if positionList is not null
            if(positionList.size()>0){
                query = query + 'and ZVP_User_Staff_Position__c IN :positionList ';
            }

            //if userList is not null
            if(userList.size()>0){
                query = query + 'and (ZVP_User_Staff__r.ZVP_User__r.Name IN :userList or ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.Name IN :userList or ZVP_User_Staff__r.ZVP_User__r.ZVP_Reports_to__r.ZVP_Reports_to__r.Name IN :userList ) ';
            }

            //if recordType is not all
            if(recordType <> 'All'){
                query = query + 'and RecordType.DeveloperName = :recordType ';
            }

            //if toDate is not null
            if(toDate <> null){
                query = query + 'and ZVP_Process_Eligible_Date__c <= :toDate ';
            }

            //compensation status
            query = query + 'and ZVP_Compensation_Status__c = :compStatus ';

            //order at end
            query = query + 'ORDER BY ZVP_Compensation_Date__c ';

            compCalcsList = Database.query(query);

            return compCalcsList;
     }



     /**********************************************************************************
     * Process status updates and return any failures
     * *******************************************************************************/
     @AuraEnabled
     public static List<errorData> updateCompCalcs(List<String> selectedRecords, string processAction, string rejectReason){   
        
     //   LogMessage logMessage = new LogMessage('CompCalcStatusController updateCompCalcs called', '');
     //   logger.debug(logMessage);


         //variables
         string newStatus;
         List<errorData> failedUpdateList = New List<errorData>();
         
         //get comp calc records to be updated
         List<ZVP_Compensation_Calculations__c> compCalcs = new List<ZVP_Compensation_Calculations__c>();
         List<ZVP_Compensation_Calculations__c> updateCalcs = new List<ZVP_Compensation_Calculations__c>();

         compCalcs = [SELECT Id, ZVP_Compensation_Status__c, Name FROM ZVP_Compensation_Calculations__c WHERE Name IN: selectedRecords LIMIT 10000];

         //set status
         for(ZVP_Compensation_Calculations__c cc : compCalcs){
          
            //determine new status value for records
            switch on processAction {
                when 'Advance' {
                    if(cc.ZVP_Compensation_Status__c == 'Eligible for Approval'){
                        cc.ZVP_Compensation_Status__c = 'Ready for Submission';
                        updateCalcs.add(cc);
                    } else if (cc.ZVP_Compensation_Status__c == 'Ready for Submission'){
                        cc.ZVP_Compensation_Status__c  = 'Submitted';
                        updateCalcs.add(cc);
                    }
                }
                when 'Reject' {
                    system.debug('Reject Reason: ' + rejectReason); //assume lwc checks for reason
                    cc.ZVP_Latest_Rejected_Reason__c = rejectReason;
                    cc.ZVP_Compensation_Status__c = 'Rejected';
                    updateCalcs.add(cc);
                }
                when 'Unreject'{
                    //only unreject rejected records
                    //WIP - do I need to check if invoice paid?? No will error with validation rules
                    if(cc.ZVP_Compensation_Status__c == 'Rejected'){
                        cc.ZVP_Compensation_Status__c = 'Eligible for Approval';
                        updateCalcs.add(cc);
                    }
                    
                }
            } 
              
          //  cc.ZVP_Compensation_Status__c = newStatus;
          //  if(newStatus == 'Rejected') cc.ZVP_Latest_Rejected_Reason__c = rejectReason;
         }
         
      //   LogMessage logMessageList = new logMessage('Compensation calculation list. Save not attempted yet.', '');
      //   Logger.debug(logMessageList, (List<SObject>)compCalcs);


         //update records allowing for partial success
         Database.SaveResult[] srList = Database.update(updateCalcs, false);

    //     LogMessage logMessageResults = new logMessage('Compensation calculation save results.', '');
    //     Logger.debug(logMessageResults, srList);
        
         // Iterate through each returned result
         for (Database.SaveResult sr : srList) {
             Integer result = srList.indexOf(sr);
             ZVP_Compensation_Calculations__c updatedComp = updateCalcs.get(result);
             system.debug('Attempted to update comp calc: ' + updatedComp.Name);
             
             if (sr.isSuccess()) {
                // Operation was successful, so get the ID of the record that was processed
                System.debug('Successfully updated comp calc ID: ' + sr.getId());
            }
            else {
                // Operation failed, so get all errors                
                for(Database.Error err : sr.getErrors()) {
                    System.debug('The following error has occurred for comp calc: ' + updatedComp.Name);                    
                    System.debug(err.getStatusCode() + ': ' + err.getMessage());
                    System.debug('Fields that affected this error: ' + err.getFields());
                    errorData e =  new errorData();
                    e.id = updatedComp.id;
                    e.Name = updatedComp.Name;
                    e.ErrorDetails = 'Update Failed. ' + err.getStatusCode() + ': ' + err.getMessage() + ' Fields that affected this error: ' + err.getFields();
                    failedUpdateList.add(e);
                }
            }
         }         

    //     Logger.saveLog();
         return failedUpdateList;

    }

      /**********************************************************************************
     * Upload manual
     * *******************************************************************************/

@AuraEnabled
    public static Integer uploadmanualCompData(List<List<String>> manualCompData) {
        List<ZVP_Compensation_Calculations__c> lstcompCalc = new List<ZVP_Compensation_Calculations__c>();
        Set<String> stfNums = New Set<String>();
        system.debug('manualCompData :' + manualCompData);
        Integer line_index = -1;
        for (List<String> line : manualCompData) {
            line_index++;
            system.debug('Line:' + line_index + '->' + line);

            if (line_index == 0) {
                if (!line[0].toUpperCase().contains('STAFF_NUM') ||
                                        !line[1].toUpperCase().contains('COMP_AMT') ||
                                        !line[2].toUpperCase().contains('COMP_DATE'))
                    throw new AuraHandledException('Invalid Header Line, Check Input File Header. ' + line);
                    continue;       // No Process For Header Line After This
            }   // Header Line

            if ( Util.isBlank(line[2]) ){
                throw new AuraHandledException('Missing Comp Date: ' + line);
            }
            if ( Util.isBlank(line[3]) ){
                throw new AuraHandledException('Missing Comp Type: ' + line);
            }
            stfNums.add(Util.cleanupString(line[0]));



        }   // File Data
        // read User Staff Ids
        Map<String,ZVP_UserStaff__c> mapUserStf = new Map<String,ZVP_UserStaff__c>();
        for ( ZVP_UserStaff__c us: [Select Id, Name from ZVP_UserStaff__c where name in :stfNums]){
            mapUserStf.put(us.Name, us);
        }
        // Now Process Data to Insert
        line_index = -1;
        for (List<String> line : manualCompData) {
        line_index++;
        if (line_index == 0) Continue;      // Skip Header Line

        String stfNum = Util.cleanupString(line[0]);
        if ( mapUserStf.get(stfNum) == null){
            throw new AuraHandledException('Invalid User Staff Number: ' + stfNum);     
        }

        ZVP_Compensation_Calculations__c compCalc = new ZVP_Compensation_Calculations__c();
        compCalc.RecordTypeId = util.getRecordType('ZVP_Manual_Comp_Calculation');
        compCalc.ZVP_Calculation_Type__c = 'Actual';
        compCalc.ZVP_Compensation_Type__c = Util.cleanupString(line[3]);
        compCalc.ZVP_Compensation_Status__c = 'Eligible for Approval';
        compCalc.ZVP_User_Staff__c = mapUserStf.get(stfNum).id;
        compCalc.ZVP_Calculated_Compensation_Amount__c = Decimal.valueOf( Util.cleanupString(line[1]).replace('$','').replace(',','') );
        compCalc.ZVP_Compensation_Date__c = (Date) Util.string_to_Date((line[2]));
        compCalc.ZVP_Compensation_Notes__c = Util.cleanupString(line[4]);
        lstcompCalc.add(compCalc);
        }   // Lines
        try {
            if ( lstcompCalc.size() > 0) insert lstcompCalc; 
            return lstcompCalc.size();      // Return Number of Records Inserted
        } catch (Exception e) {
            throw new AuraHandledException('Failed to Insert Manual Compensations: ' + e.getMessage());  
        }
        
        }   // Manual Comp Load
    

 /**********************************************************************************
 * Process export
 * *******************************************************************************/
    @AuraEnabled
    public static string exportSubmittedCalcs(){
        try {
            bkgjob_Batch_CompCalcStatusExport bkgjob = new bkgjob_Batch_CompCalcStatusExport();
            Id batchJobId = Database.executeBatch(bkgjob, 200);
            return batchJobId;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }

    }

    @AuraEnabled
    public static List<AsyncApexJob> getJobDetails(String jobId){
        try {
            List<AsyncApexJob> asyncJobList = [SELECT Id, Status, JobItemsProcessed, TotalJobItems,
                                                NumberOfErrors FROM AsyncApexJob where Id =: jobId ];
            return asyncJobList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
   }




    public class errorData{
        @AuraEnabled public ID id;
        @AuraEnabled public String Name ;
        @AuraEnabled public String ErrorDetails;
	}

    public class Users {
        @AuraEnabled public String UserName { get; set; }
    }

    public class Region {
        @AuraEnabled public String opRegion { get; set; }
    }

    public class Franchise {
        @AuraEnabled public String FranchiseName { get; set; }
        @AuraEnabled public String AccountNumber { get; set; }
    }


}