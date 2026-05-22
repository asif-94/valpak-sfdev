/*
* Adapted from https://www.linkedin.com/pulse/lightning-web-component-dynamic-datatable-fields-columns-charles
* Filters must be string set up as if SOQL but exclude "WHERE" and escape strings Ex. FirstName=\'Elle\' AND LastName=\'Baird\'
*/

public with sharing class DynamicLWCDataTableController {
    @AuraEnabled(cacheable=true)
    public static DataTableResponse GetWrapperOfSObjectFieldColumnActionValues(String TableName, String Filters, Boolean SortCol)
    {
        List<DataTableColumns> lstDataColumns            = new List<DataTableColumns>();
        List<SObject> lstDataTableData                   = new List<SObject>();
        List<string> columnList                          = new List<string>();
        List<string> fieldAPINameList                    = new List<string>();
        If(SortCol==null) SortCol = false;
        string qry;

        ZVP_Dynamic_Table_DataTable__mdt TableComponentMetadata = [
            SELECT Id, DeveloperName, ZVP_Field_Value__c, ZVP_Header_Value__c,  ZVP_Table_Title__c, 
                ZVP_Query_SELECT__c,  ZVP_Query_FROM__c, ZVP_Query_WHERE__c, ZVP_Query_LIMIT__c, ZVP_Query_ORDER_BY__c
            FROM ZVP_Dynamic_Table_DataTable__mdt WHERE DeveloperName =: TableName];

        if(TableComponentMetadata.ZVP_Header_Value__c != null)
        {
            columnList = TableComponentMetadata.ZVP_Header_Value__c.split(',');
        }

        if(TableComponentMetadata.ZVP_Field_Value__c != null)
        {
            fieldAPINameList = TableComponentMetadata.ZVP_Field_Value__c.split(',');
        }

        for(integer i = 0; i < columnList.size(); i++)
        {

            DataTableColumns datacolumns = new DataTableColumns( columnList[i].trim() , 
                                                                fieldAPINameList[i].substringBefore(':').trim(), 
                                                                fieldAPINameList[i].substringAfter(':').trim(),
                                                                SortCol);

            lstDataColumns.add(datacolumns);
        }

        //build query from custom metadata and LWC filters
        qry = 'SELECT ' + TableComponentMetadata.ZVP_Query_SELECT__c + ' FROM ' + TableComponentMetadata.ZVP_Query_FROM__c;

        if(filters != null && TableComponentMetadata.ZVP_Query_WHERE__c != null){
            qry = qry + ' WHERE ' + filters + ' AND ' + TableComponentMetadata.ZVP_Query_WHERE__c;
        } else if(filters != null){
            qry = qry + ' WHERE ' + filters;
        } else if(TableComponentMetadata.ZVP_Query_WHERE__c != null){
            qry = qry + ' WHERE ' +  TableComponentMetadata.ZVP_Query_WHERE__c;
        }

        //add order by
        if(TableComponentMetadata.ZVP_Query_ORDER_BY__c != null) qry = qry + ' ORDER BY ' + TableComponentMetadata.ZVP_Query_ORDER_BY__c;
        //add limit
        if(TableComponentMetadata.ZVP_Query_LIMIT__c != null) qry = qry + ' LIMIT ' + TableComponentMetadata.ZVP_Query_LIMIT__c;

        system.debug('qry: ' + qry);

        for(SObject SObjectItem : Database.query(qry))
        {
            lstDataTableData.add(SObjectItem);
        }

        DataTableResponse finalWrapper   = new DataTableResponse();
        finalWrapper.TableTitle          = TableComponentMetadata.ZVP_Table_Title__c;
        finalWrapper.lstDataTableColumns = lstDataColumns;
        finalWrapper.lstDataTableData    = lstDataTableData;
        return finalWrapper;
    }

   public class DataTableColumns {
        @AuraEnabled
        public String label {get;set;}
        @AuraEnabled       
        public String fieldName {get;set;}
        @AuraEnabled
        public String type {get;set;}
        @AuraEnabled
        public Boolean sortable {get;set;}

        public DataTableColumns(String label, String fieldName, String type, Boolean SortCol)
        {
            this.label     = label;
            this.fieldName = fieldName;
            this.type      = type;  
            if(SortCol) this.sortable  = true;        
        }
    }
    
    public class DataTableResponse {
        @AuraEnabled
        public List<DataTableColumns> lstDataTableColumns {get;set;}
        @AuraEnabled
        public List<sObject> lstDataTableData {get;set;}
        @AuraEnabled
        public String TableTitle {get;set;}       
    }
}