/**
 * Created by akantipu on 3/18/2020.
 */

public with sharing class StaffAssignmentController {

    @AuraEnabled
    public static List<staffAssignData> getStaffAssignments(ID franId, Id userStaffId){
        List<staffAssignData> lststfAssignData = new List<staffAssignData>();


        // Read All Commission records and Exclude the SSH that hs Commission Submitted
        Set<Id> exclsshIds = new Set<Id>();
        List<ZVP_Compensation_Calculations__c> lstcomm = [  select Id, ZVP_Staff_Sales_Header__c,
                ZVP_Invoice_Line__c, ZVP_Compensation_Status__c,
                ZVP_Calculated_Compensation_Amount__c, ZVP_Compensation_Type__c
        from ZVP_Compensation_Calculations__c
        where ZVP_Calculation_Type__c = 'Actual'
        and ZVP_User_Staff__c = :userStaffId
        and ZVP_Staff_Sales_Header__c <> null];

       for ( ZVP_Compensation_Calculations__c c: lstcomm){
           if ( c.ZVP_Compensation_Status__c == 'Submitted')
               exclsshIds.add(c.ZVP_Staff_Sales_Header__c);
       }
        system.debug('exclsshIds:' + exclsshIds);

        List<ZVP_Staff_Sales_Detail__c> lstssdToCheck = [ select Id, Name, ZVP_Staff_Sales_Header__c,
                ZVP_Percentage_Responsible__c, ZVP_Commission_Type__c, ZVP_Override_Commission__c,
                ZVP_Start_Date__c, ZVP_End_Date__c,
                ZVP_User_Staff_Name__c, ZVP_UserStaff__c
        from ZVP_Staff_Sales_Detail__c
            where ZVP_UserStaff__c = :userStaffId
            and ZVP_Staff_Sales_Header__c NOT in :exclsshIds];

        if ( lstssdToCheck.size() == 0) return null;       // No Data Assigned

        Set<Id> sshIds = CPQ_Utils.getIdSetFromList(lstssdToCheck,'ZVP_Staff_Sales_Header__c');

        Map<String, List<SObject>> mapComm = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstcomm,'ZVP_Staff_Sales_Header__c') ;
        system.debug('mapComm' + mapComm)  ;


        List<SBQQ__QuoteLine__c> lstQl = [ select Id, SBQQ__Quote__r.Name, SBQQ__Quote__r.SBQQ__Status__c,
                SBQQ__Quote__r.SBQQ__Type__c, SBQQ__Quote__r.SBQQ__Account__c,
                SBQQ__EffectiveStartDate__c,
                SBQQ__Quote__r.SBQQ__Account__r.Name, SBQQ__ProductCode__c,
                ZVP_Staff_Sales_Header__c
        from SBQQ__QuoteLine__c
        where ZVP_Staff_Sales_Header__c in :sshIds
        and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true ];
        Map<String, List<SObject>> mapQl = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstQl,'ZVP_Staff_Sales_Header__c') ;
        Set<Id> sshIdsWithQuotes = CPQ_Utils.getIdSetFromList(lstQl,'ZVP_Staff_Sales_Header__c');
        system.debug('mapQl' + mapQl)  ;

        
        
        //require quote - exclude orphaned SSD
        List<ZVP_Staff_Sales_Detail__c> lstssd = new List<ZVP_Staff_Sales_Detail__c>();
        for(ZVP_Staff_Sales_Detail__c ssd: lstssdToCheck){
            if(sshIdsWithQuotes.contains(ssd.ZVP_Staff_Sales_Header__c)) lstssd.add(ssd);
        }
        
        
        List<OrderItem> lstOp = [SELECT Id,   SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c,
        ServiceDate,  ZVP_Contract_Number__c, ZVP_Product_Code__c
        from OrderItem
        where SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c  in :sshIds
        and Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true] ;
        Map<String, List<SObject>> mapOp = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstOp,'SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c') ;
        system.debug('mapOp' + mapOp)  ;


        List<blng__InvoiceLine__c> lstIl = [select Id, Name ,
                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c  ,
                blng__Invoice__r.Name, blng__Invoice__r.blng__InvoiceStatus__c, blng__Invoice__r.blng__PaymentStatus__c,
                blng__Invoice__r.blng__DueDate__c,
                blng__Invoice__c
        from blng__InvoiceLine__c
        where blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c  in :sshIds
        and  blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true];
        Map<String, List<SObject>> mapIl = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstIl,
                'blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c') ;
        system.debug('mapIl' + mapIl)  ;

        for ( ZVP_Staff_Sales_Detail__c ssd: lstssd) {

            staffAssignData d =  new staffAssignData();
            d.id = ssd.id;
            d.Name = ssd.Name;
            d.User_Staff_Name = ssd.ZVP_User_Staff_Name__c;
            if ( ssd.ZVP_Percentage_Responsible__c <> null)
             d.perResponsibe = ssd.ZVP_Percentage_Responsible__c / 100;
            if ( ssd.ZVP_Override_Commission__c <> null)
             d.overridePer = ssd.ZVP_Override_Commission__c / 100;
            d.assignStartDate = ssd.ZVP_Start_Date__c;
            d.assignEndDate = ssd.ZVP_End_Date__c;

            system.debug('EMB Id: ' + d.Id);
            
            List<SBQQ__QuoteLine__c> qls = (List<SBQQ__QuoteLine__c>) mapQl.get(ssd.ZVP_Staff_Sales_Header__c);
            if ( qls != null && qls.size() > 0 ){
                for (SBQQ__QuoteLine__c ql: qls){
                    d.QuoteLIneId =  ql.id;
                    d.Start_Date = ql.SBQQ__EffectiveStartDate__c;
                    d.Product = ql.SBQQ__ProductCode__c;
                    d.Quote = ql.SBQQ__Quote__r.Name;
                    d.QTStatus = ql.SBQQ__Quote__r.SBQQ__Status__c;
                    d.QTType = ql.SBQQ__Quote__r.SBQQ__Type__c;
                    d.Client = ql.SBQQ__Quote__r.SBQQ__Account__r.Name;
                }
            }
            
            List<OrderItem> ops = (List<OrderItem>) mapOp.get(ssd.ZVP_Staff_Sales_Header__c);
            if ( ops != null && ops.size() > 0 ){
                for (OrderItem op: ops){
                    d.Start_Date = op.ServiceDate;
                    d.Product = op.ZVP_Product_Code__c;
                    d.Contract = op.ZVP_Contract_Number__c;
                }
            }
            
            List<blng__InvoiceLine__c> invls = (List<blng__InvoiceLine__c>) mapIl.get(ssd.ZVP_Staff_Sales_Header__c);
            if ( invls != null && invls.size() > 0 ){
                for (blng__InvoiceLine__c invl: invls){
                    d.Start_Date = invl.blng__Invoice__r.blng__DueDate__c;
                    d.Invoice = invl.blng__Invoice__r.Name;
                    d.InvStatus = invl.blng__Invoice__r.blng__InvoiceStatus__c;
                    d.InvPaidStatus = invl.blng__Invoice__r.blng__PaymentStatus__c;

                }
            }
            
            List<ZVP_Compensation_Calculations__c> comms = (List<ZVP_Compensation_Calculations__c>) mapComm.get(ssd.ZVP_Staff_Sales_Header__c);
            if ( comms != null && comms.size() > 0 ){
                for (ZVP_Compensation_Calculations__c c: comms){
                    d.CommStatus = c.ZVP_Compensation_Status__c;
                    d.CommAmount = c.ZVP_Calculated_Compensation_Amount__c;


                }
            }


            lststfAssignData.add(d);
        }
        return lststfAssignData;
    }

    @AuraEnabled
    public static List<errorData> updateStaffAssignments(List<Id> selectedRecords, Id toUserStaffId, boolean keepOverride ){
		List<errorData> failedUpdateList = New List<errorData>();
        //assume UI checks for selected records and toUserStaff

        //end temp testing
        system.debug('toUserStaffId: ' + toUserStaffId);
        system.debug('keepOverride: ' + keepOverride);
        
        //check for keepOverride value
        if(keepOverride == null) keepOverride = false;
        
        //get SSD records to be updated
         List<ZVP_Staff_Sales_Detail__c> staffSalesDetails = new List<ZVP_Staff_Sales_Detail__c>();
         staffSalesDetails = [SELECT Id, Name from ZVP_Staff_Sales_Detail__c WHERE Id IN: selectedRecords LIMIT 10000];

         //set userstaff
         for(ZVP_Staff_Sales_Detail__c ssd : staffSalesDetails){
             ssd.ZVP_UserStaff__c = toUserStaffId;
             if(keepOverride == false) ssd.ZVP_Override_Commission__c = null;
         }
         
         //update records allowing for partial success
         Database.SaveResult[] srList = Database.update(staffSalesDetails, false);
         
        // Iterate through each returned result
         for (Database.SaveResult sr : srList) {
             Integer result = srList.indexOf(sr);
             ZVP_Staff_Sales_Detail__c updatedSsd = staffSalesDetails.get(result);
             system.debug('Attempted to update ssd: ' + updatedSsd.Name);
             
             if (sr.isSuccess()) {
                // Operation was successful, so get the ID of the record that was processed
                System.debug('Successfully updated ssd ID: ' + sr.getId());
            }
            else {
                // Operation failed, so get all errors                
                for(Database.Error err : sr.getErrors()) {
                    System.debug('The following error has occurred for ssd: ' + updatedSsd.Name);                    
                    System.debug(err.getStatusCode() + ': ' + err.getMessage());
                    System.debug('Fields that affected this error: ' + err.getFields());
                    errorData e =  new errorData();
                    e.id = updatedSsd.id;
                    e.title = 'Transfer Failed';
                    e.message = err.getMessage();
                    e.fieldNames = err.getFields();
                    failedUpdateList.add(e);
                }
            }
         }           

        return failedUpdateList;
        
        /*
        //temp testing to see if data updated
        List<staffAssignData> lststfAssignData = new List<staffAssignData>();
        lststfAssignData = getStaffAssignments(franId, fromUserStaffId);
        for(staffAssignData a : lststfAssignData){
            system.debug('EMB requery: ' + a.Id);
        }
        //end temp
        */
    }

    public  class staffAssignData{
        @AuraEnabled public ID id;
        @AuraEnabled public String Name ;
        @AuraEnabled public String User_Staff_Name;
        @AuraEnabled public Decimal perResponsibe ;
        @AuraEnabled public Decimal overridePer ;
        @AuraEnabled public Date assignStartDate ;
        @AuraEnabled public Date assignEndDate ;
        @AuraEnabled public Date Start_Date;
        @AuraEnabled public ID QuoteLIneId;
        @AuraEnabled public String Product ;
        @AuraEnabled public String Quote ;
        @AuraEnabled public String QTStatus ;
        @AuraEnabled public String QTType ;
        @AuraEnabled public String Contract ;
        @AuraEnabled public String Invoice ;
        @AuraEnabled public String InvStatus ;
        @AuraEnabled public String InvPaidStatus ;
        @AuraEnabled public String CommStatus ;
        @AuraEnabled public Decimal CommAmount ;
        @AuraEnabled public String Client ;

        }
    
        public class errorData{
        @AuraEnabled  public Id Id {get;set;}
        @AuraEnabled  public String title {get;set;}
        @AuraEnabled  public String message {get;set;}
        @AuraEnabled public List<String> fieldNames {get;set;}

    }
}