global without sharing class lwcWithoutSecurityGeneralMethods {
// This Class is Without Security so it will retrive the data based on Filters 
// Methods will Override the User Security on Records to Display

    public lwcWithoutSecurityGeneralMethods() {

    }
    @AuraEnabled (cacheable=true)
    global static List<ZVP_UserStaff__c> getUserSTaffList(ID franchiseId, boolean includeActive, boolean includeInactive) {
        System.debug('lwcWithoutSecurityGeneralMethods->getUserSTaffList' + franchiseId);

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

    }

    global static ZVP_UserStaff__c readUserStaffrecord(ID StaffId ){
        return [select Id, ZVP_User__c   from ZVP_UserStaff__c where ID = :StaffId limit 1];
    }

}