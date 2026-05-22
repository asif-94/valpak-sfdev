/**
 * Created by pmelech on 3/13/2019.
 */

trigger trg_StaffSalesDetail on ZVP_Staff_Sales_Detail__c (after insert, after update, after delete) {

    new StaffSalesDetailTriggerHandler().run();

}