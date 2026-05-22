/**
 * Created by akantipu on 3/17/2020.
 */

global with sharing class lwcGeneralMethods {

    public static map<Date,Event> mapDelvHolidays = new map<Date,Event>();
//----------------------------------------------------------------------------------------------//
    @AuraEnabled (cacheable=true)
    global static List<Account> getFranchiseList(String additionalfilter) {

        Set<Id> FranIds = New Set<Id>();

        system.debug('additionalfilter:' + additionalfilter);
        if ( additionalfilter != null){ // Aply Filter to Read Based on Filter Logic
            If ( additionalfilter == 'USERSTAFF'){ // This is Passed from Sales Lens
                // Add Franchise Ids that are Active User Staff for Current User
                // Exclude Home Office, Valpak Solutions and Key Accts
                for ( ZVP_UserStaff__c USF: [
                select Id, Name, ZVP_User__r.Name, ZVP_User__r.Profile_Name__c, ZVP_Active__c,
                    ZVP_Account__r.Name, ZVP_Account__r.AccountNumber 
                    from ZVP_UserStaff__c 
                    where ZVP_User__c = :UserInfo.getUserId()
                    AND ZVP_User_is_Active__c = true 
                    and ZVP_Active__c = true
                    and ZVP_Account__r.AccountNumber > ''
                    and ( Not ZVP_Account__r.AccountNumber  in ('3071', '3920', '3929') ) ] ) {
                        FranIds.add(usf.ZVP_Account__c);
                    }
            }

        }
        List<Account> lstAcct = New List<Account>();
        List<Account> lstAcctReturn = New List<Account>();


        if ( FranIds.size() == 0 ){
            System.debug('FranIds:' + FranIds);
            for ( Account a:  [SELECT Id, AccountNumber, Name,
            ZVP_Quote_Price_Book__c, ZVP_Legal_Entity__c
            FROM Account
            where type = 'Franchise'
            and AccountNumber >= '3070'
            and ( NOT Name Like '%Inactive%' )
            order by Name] ) {
                lstAcct.add(a);  
            }
        }
        else {
            for (Account a:  [SELECT Id, AccountNumber, Name,
                    ZVP_Quote_Price_Book__c, ZVP_Legal_Entity__c
                    FROM Account
                    where type = 'Franchise'
                    and AccountNumber >= '3070'
                    and Id in :FranIds
                    and ( NOT Name Like '%Inactive%' )
                    order by Name]) {
                
                lstAcct.add(a);
                
            }
        }

        for ( Account a: lstAcct ) {
            If ( additionalfilter == 'SELLERS'){
                if ( a.ZVP_Quote_Price_Book__c == null && a.ZVP_Legal_Entity__c == null){
                    Continue;    // Not a Seller so Skip Market to Show
                }
            }

            a.Name = a.Name.replace('Valpak of', '');
            a.Name = a.Name.trim();
            lstAcctReturn.add(a);
        }
        return lstAcctReturn;

    }

    //----------------------------------------------------------------------------------------------//
    @AuraEnabled (cacheable=true)
    global static List<ZVP_UserStaff__c> getUserSTaffList(ID franchiseId, boolean includeActive, boolean includeInactive) {
    
        return lwcWithoutSecurityGeneralMethods.getUserSTaffList(franchiseId, includeActive, includeInactive);

        /*
        //variables
		string dynQuery;   
        List<ZVP_UserStaff__c> lstUsf = new List<ZVP_UserStaff__c>();
        if(includeActive == null) includeActive = true;
        if(includeInactive == null) includeInactive = true;
        
        
        //build SOQL query based on input
		dynQuery = 'select Id, ZVP_User_Staff_Name__c, ' +
                    	'Name, ZVP_Account__c ' +
                    'from ZVP_UserStaff__c ' +
                    'where ZVP_Account__c = :franchiseId ';
        
        //active or not
        if(includeActive == false && includeInactive == false){
            return lstUsf;
        } else if(includeActive == true && includeInactive == false){
        	dynQuery = dynQuery + 'and ZVP_Active__c = TRUE and ZVP_User_is_Active__c = TRUE ';        
        } else if(includeActive == false && includeInactive == true){
        	dynQuery = dynQuery + 'and ZVP_Active__c = FALSE ';        
        } //else no where clause needed bc both true
        
        
        //add sorting
        dynQuery = dynQuery + ' order by ZVP_User_Staff_Name__c';
        
        //execute and return
        system.System.debug('Query:' + dynQuery);
        lstUsf = Database.query(dynQuery);   
        return lstUsf;
        */
    }

    //----------------------------------------------------------------------------------------------//  
    // https://sfdcmonkey.com/2019/08/29/fetch-picklist-values-lightning-web-component/
     
    @AuraEnabled(cacheable = true)
    public static List<FetchValueWrapper> fetchPickListValue(sObject objInfo, string picklistFieldApi) {
        system.debug('picklistFieldApi: ' + picklistFieldApi);
        
        // Describe the SObject using its object type.
        Schema.DescribeSObjectResult objDescribe = objInfo.getSObjectType().getDescribe();
 
        // Get a map of fields for the SObject
        map <String, Schema.SObjectField> fieldMap = objDescribe.fields.getMap();
 
        // Get the list of picklist values for this field.
        list <Schema.PicklistEntry> values = fieldMap.get(picklistFieldApi).getDescribe().getPickListValues();
 
        // Create a list of wrapper to store picklist value/lable
        list <FetchValueWrapper> objWrapper = new list <FetchValueWrapper> ();
 
        for (Schema.PicklistEntry a: values) {
            system.debug('Picklist label: ' + a.getLabel());
            FetchValueWrapper oFetchValueWrapper = new FetchValueWrapper();
            oFetchValueWrapper.slabel = a.getLabel();
            oFetchValueWrapper.svalue = a.getValue();
            objWrapper.add(oFetchValueWrapper);
        }
        return objWrapper;
 
    }
    @AuraEnabled(cacheable = true)
    public static Id getReportIdByName(string reportDevName) {
        return [select Id, Name, DeveloperName
            from report
        where DeveloperName = :reportDevName Limit 1].Id;
    }
    @AuraEnabled(cacheable = true)
    public static List<SObject> queryData(string query, ID idparam) {
        List<Sobject> lstData = Database.query(query);
        return lstData;
    }

    @AuraEnabled(cacheable = true)
    public static List<SObject> selectData(String ObjectTitle,
                                    String ObjectName,
                                    String lookupField,
                                    String lookupId,
                                    String NameField,
                                    String AdditionalFields) {
        String query = 'Select ID ';
        if ( NameField != '')
            query += ' , ' + NameField;
        if ( ObjectName.endsWith('History')){
            query += '  , Field, CreatedDate, CreatedBy.Name, OldValue, NewValue ';

        }
        else {
            query += '  , CreatedDate, CreatedBy.Name, LastModifiedDate,  LastModifiedBy.Name ';

        }
        query += ' From ' + ObjectName ;
        query += ' Where ' + lookupField + ' = :lookupId' ;
        query += ' Order by CreatedDate';
        system.debug('query:' + query);

        List<Sobject> lstData = Database.query(query);
        return lstData;
    }
        // wrapper class
    public with sharing class FetchValueWrapper {
        @auraEnabled public string slabel {get;set;}
        @auraEnabled public string svalue {get;set;}
    }

    @AuraEnabled(cacheable = true)
    public static List<inHomeDates> getInhomeDates(Date start_date, Integer quantity){

        system.debug('start_date:' + start_date);
        System.debug('quantity:' + quantity);

        List<inHomeDates> inhDates = new List<inHomeDates>();

            if ( Util.IsWeekendDay(start_date)){
                throw new AuraHandledException('Saturday or Sunday Not Allowed for Start Date/Mail Date.');
            }

        // get the Delivery Holdays from Public Calendar
        for ( event e: [select Id, Owner.Name, IsAllDayEvent, ActivityDate, EndDate 
                            from Event 
                            where Owner.Name like 'ZVP_C1%' 
                            and IsAllDayEvent = true]){
                                mapDelvHolidays.put(e.ActivityDate, e);
                            }
        

       
        inhDates.add(calc_inhomeDate(4,start_date,quantity ));
        inhDates.add(calc_inhomeDate(5,start_date,quantity ));
        inhDates.add(calc_inhomeDate(6,start_date,quantity ));
         
        inhDates.add(calc_inhomeDate(7,start_date,quantity ));
        inhDates.add(calc_inhomeDate(12,start_date,quantity ));
       // inhDates.add(calc_inhomeDate(13,start_date,quantity ));
        inhDates.add(calc_inhomeDate(16,start_date,quantity ));
        
        inhDates.add(calc_inhomeDate(17,start_date,quantity ));
        inhDates.add(calc_inhomeDate(18,start_date,quantity ));
        

        return inhDates;
    }
    
    public static inHomeDates calc_inhomeDate(Integer i, Date start_date, Integer qty ){
        inHomeDates inhDate = new inHomeDates();
        inhDate.index = i;
        inhDate.days = i;

        if ( qty >= 100000) i = i - 2;        // for Large Qty Reduce 2 Days
        Integer count = 0;
        inhDate.inhdt1 = start_date;
        while (count < i) {
            inhDate.inhdt1 = inhDate.inhdt1.addDays(1);
            if ( Util.IsSunday(inhDate.inhdt1))   continue; // Skip Sunday
            if ( mapDelvHolidays.get(inhDate.inhdt1) != null) continue; // Skip Delv Holidays
            count++;
        }

        

        // Format the Date to show on Screen
        DateTime myDateTime = inhDate.inhdt1;
        String formatted = myDateTime.formatGMT('EEE, MMM d yyyy');
        inhDate.inhdt1_format = formatted;

        return inhDate;
    }
         // wrapper class
    public with sharing class inHomeDates {
            @auraEnabled public Integer index {get;set;}
            @auraEnabled public Integer days {get;set;}
            @auraEnabled public Date inhdt1 {get;set;}
            @auraEnabled public String inhdt1_format {get;set;}
        }

}