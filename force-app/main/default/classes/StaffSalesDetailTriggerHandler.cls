/**
 * Created by pmelech on 3/13/2019.
 */

public with sharing class StaffSalesDetailTriggerHandler extends TriggerHandler {

    public StaffSalesDetailTriggerHandler() {

    }
    
    //overrides
    protected override void afterInsert() {
        LogCommissionHistory(Trigger.new, new Map<Id, SObject>());
       // UpdateCommissionRelatedLineItems(Trigger.new, null);
        call_commissionCalculator(Trigger.New);
    }

    protected override void afterUpdate() {
        LogCommissionHistory(Trigger.new, Trigger.oldMap);
     //   UpdateCommissionRelatedLineItems(Trigger.new, Trigger.oldMap);

        call_commissionCalculator(Trigger.New);



    }

    protected override void afterDelete(){
        LogCommissionHistory(null, Trigger.oldMap);
      //  UpdateCommissionRelatedLineItems(null, Trigger.oldMap);
    }


    private  void call_commissionCalculator(List<ZVP_Staff_Sales_Detail__c> newRecords ){
        // Call Commission Calculations for New QL Insert
        Set<Id> sshids = CPQ_Utils.getIdSetFromList(newRecords, 'ZVP_Staff_Sales_Header__c');
        if ( sshids.size() > 0) {
            if ( Util.isAsyncProcess() ) {
                CommissionCalculator.CalculateCommissions( sshIds, 'Estimate','StaffSalesDetail',null);
                CommissionCalculator.CalculateCommissions( sshIds, 'Earned','StaffSalesDetail',null);
                CommissionCalculator.CalculateCommissions( sshIds, 'Actual','StaffSalesDetail',null);
            }
            else {
                ID jobID = System.enqueueJob(new CommissionCalculator_QueueableCall(sshids, 'Estimate,Earned,Actual','StaffSalesDetail',null));
                System.debug('jobID'+jobID);
            }

        }
    }
/*
    private void UpdateCommissionRelatedLineItems(List<ZVP_Staff_Sales_Detail__c> newRecords, Map<Id, SObject> oldRecords){
        Set<Id> staffSalesHeaderIds = new Set<Id>();

        if(newRecords != null){
            for(ZVP_Staff_Sales_Detail__c ssd : newRecords){
                staffSalesHeaderIds.add(ssd.ZVP_Staff_Sales_Header__c);
            }
        }

        if(oldRecords != null){
            for(ZVP_Staff_Sales_Detail__c ssd : (List<ZVP_Staff_Sales_Detail__c>)oldRecords.values()){
                staffSalesHeaderIds.add(ssd.ZVP_Staff_Sales_Header__c);
            }
        }

        UpdateRelatedOrderProducts(staffSalesHeaderIds);
        UpdateRelatedInvoiceLines(staffSalesHeaderIds);
    }

    private void UpdateRelatedInvoiceLines(Set<Id> staffSalesHeaderIds) {
        List<blng__InvoiceLine__c> invoiceLinesToUpdate = [
                SELECT Id, ZVP_Commission_to_Extraction__c
                FROM blng__InvoiceLine__c
                WHERE blng__OrderProduct__r.ZVP_Staff_Sales_Header__c in :staffSalesHeaderIds
        ];

        for (blng__InvoiceLine__c il : invoiceLinesToUpdate) {
            il.ZVP_Commission_to_Extraction__c = true;
        }

        System.Database.update(invoiceLinesToUpdate, true);
    }

    private void UpdateRelatedOrderProducts(Set<Id> staffSalesHeaderIds) {
        List<OrderItem> orderProductsToUpdate = [
                SELECT Id, ZVP_Commission_to_Extraction__c
                FROM OrderItem
                WHERE ZVP_Staff_Sales_Header__c in :staffSalesHeaderIds
        ];

        for (OrderItem oi : orderProductsToUpdate) {
            oi.ZVP_Commission_to_Extraction__c = true;
        }

        System.Database.update(orderProductsToUpdate, true);
    }
*/
    private void LogCommissionHistory(List<ZVP_Staff_Sales_Detail__c> newRecords, Map<Id, SObject> oldRecords) {
        // create list of records to insert
        List<ZVP_Staff_Sales_Detail_History__c> historyRecords = new List<ZVP_Staff_Sales_Detail_History__c>();

        // If there are 'new' records, loop on them (either insert or update trigger)
        if(newRecords != null){
            for(ZVP_Staff_Sales_Detail__c newRecord : newRecords){
                ZVP_Staff_Sales_Detail__c oldRecord = (ZVP_Staff_Sales_Detail__c)oldRecords.get(newRecord.Id);

                // create history record, init as add
                ZVP_Staff_Sales_Detail_History__c historyRecord = new ZVP_Staff_Sales_Detail_History__c(ZVP_Type__c = 'Add');

                if(oldRecord != null){
                    SetPreviousValues(historyRecord, oldRecord);

                    // change type to update
                    historyRecord.ZVP_Type__c = 'Update';
                }

                SetNewValues(historyRecord, newRecord);
                historyRecords.add(historyRecord);
            }
        } // else, loop on the 'old' records (delete trigger)
        else{
            for(ZVP_Staff_Sales_Detail__c oldRecord : (List<ZVP_Staff_Sales_Detail__c>)oldRecords.values()){
                ZVP_Staff_Sales_Detail_History__c historyRecord = new ZVP_Staff_Sales_Detail_History__c(ZVP_Type__c = 'Delete');
                SetPreviousValues(historyRecord, oldRecord);
                historyRecords.add(historyRecord);
            }
        }

        Database.insert(historyRecords, true);
    }

    private void SetPreviousValues(ZVP_Staff_Sales_Detail_History__c historyRecord, ZVP_Staff_Sales_Detail__c oldRecord) {
        historyRecord.ZVP_Staff_Sales_Header__c = oldRecord.ZVP_Staff_Sales_Header__c;
        historyRecord.ZVP_Previous_Commission_Type__c = oldRecord.ZVP_Commission_Type__c;
        historyRecord.ZVP_Previous_End_Date__c = oldRecord.ZVP_End_Date__c;
        historyRecord.ZVP_Previous_Override_Commission__c = oldRecord.ZVP_Override_Commission__c;
        historyRecord.ZVP_Previous_Percentage_Responsible__c = oldRecord.ZVP_Percentage_Responsible__c;
        historyRecord.ZVP_Previous_Start_Date__c = oldRecord.ZVP_Start_Date__c;
        historyRecord.ZVP_Previous_UserStaff__c = oldRecord.ZVP_UserStaff__c;
        historyRecord.ZVP_Previous_Notes__c = oldRecord.ZVP_Notes__c;
    }

    private void SetNewValues(ZVP_Staff_Sales_Detail_History__c historyRecord, ZVP_Staff_Sales_Detail__c newRecord) {
        historyRecord.ZVP_Staff_Sales_Header__c = newRecord.ZVP_Staff_Sales_Header__c;
        historyRecord.ZVP_New_Commission_Type__c = newRecord.ZVP_Commission_Type__c;
        historyRecord.ZVP_New_End_Date__c = newRecord.ZVP_End_Date__c;
        historyRecord.ZVP_New_Override_Commission__c = newRecord.ZVP_Override_Commission__c;
        historyRecord.ZVP_New_Percentage_Responsible__c = newRecord.ZVP_Percentage_Responsible__c;
        historyRecord.ZVP_New_Start_Date__c = newRecord.ZVP_Start_Date__c;
        historyRecord.ZVP_New_UserStaff__c = newRecord.ZVP_UserStaff__c;
        historyRecord.ZVP_New_Notes__c = newRecord.ZVP_Notes__c;
    }

}