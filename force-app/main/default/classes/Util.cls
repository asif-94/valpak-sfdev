/**
 * @description This is just a collection of static utility methods.
 */
// Adi is Testing the Changees to UTIL

public without sharing class Util {
    /**
     * @description This method determines if a string is not empty and not null.
     *
     * @return  True if the string is not null and not empty, or false otherwise.
     */
    public class MyException extends Exception {}
    public static String c_NS_AE_Profile = '0001a - NS Account Executive wPardot and Engage';
    public static String c_NS_Manager_Profile = '0001a - NS Account Manager wPardot and Engage';
    public static String c_Fran_Rep_Profile = '0001c - Franchise CPQ Rep wPardot and Engage';
    public static String c_Sys_Admin_Profile = '0001a - Valpak System Administrator';

    //elle was here

    public static Map<String, RecordType> mapRecordTypes = new Map<String, RecordType >();
    
    public static Map<id, User> mapUsersId = new Map<Id, User >();
    public static Map<String, User> mapUsersEmail = new Map<String, User >();
    public static List<User> lstUser = new List<User>();
    

    public static Map<id, Product2> mapProductsId = new Map<Id, Product2 >();
    public static Map<String, Product2> mapProductsCode = new Map<String, Product2 >();
    public static List<Product2> lstProducts = new List<Product2>();

    public static Map<id, Account> mapFranId = new Map<Id, Account >();
    public static Map<String, Account> mapFranExtId = new Map<String, Account >();
    public static Map<id, ZVP_Account_Control__c> mapAcctControlId = new Map<Id, ZVP_Account_Control__c >();
    
    public static Map<id, ZVP_NAIC__c> mapNaicId = new Map<Id, ZVP_NAIC__c >();
    public static Map<String, ZVP_NAIC__c> mapNaicExtId = new Map<String, ZVP_NAIC__c >();

    public static Map<id, collaborationgroup> mapChatterGrpId = new Map<Id, collaborationgroup >();
    public static Map<String, collaborationgroup> mapChatterGrp = new Map<String, collaborationgroup >();
    
    public static Map<id, UserPackageLicense > mapCPQUsers = new Map<Id, UserPackageLicense >();

   
    public static Map<String, ZVP_UserStaff__c> mapUserStaffByKey = new Map<String, ZVP_UserStaff__c >();
    public static Map<Id, Map<Id, ZVP_UserStaff__c>> mapUserFranchises = new Map<Id, Map<Id, ZVP_UserStaff__c> >();
    public static Map<Id, ZVP_UserStaff__c> mapUserStaff = new Map<Id, ZVP_UserStaff__c >();

    public static Map<string, ZVP_User_Defaults__c> mapUserDefaults = new Map<string, ZVP_User_Defaults__c >();
    public static List<ZVP_User_Defaults__c> lstUserDefaults = new List<ZVP_User_Defaults__c >();

    public static List<ZVP_Category_Confidence__c> lstCatgConfidences = new List<ZVP_Category_Confidence__c >();

    public static list<ZVP_Variant__c> lstVariants = new list<ZVP_Variant__c>();

    public static Map<String, ID> mapQueue_to_cID = new map<String, ID>(); // Mapping Queue Names to IDs First 4 Char of Queue Name
    public static Map<ID, String> mapQueue_to_FranNum = new map<ID,String>(); // Mapping Queue ID To First 4 Char of Queue Name
    public static map<ID, Group> mapQueueAll = new map<ID, Group>();
    public static map<String, Group> mapGrpbyName = new map<String, Group>();
    public static Map<id, EmailTemplate > mapEmailTemlate = new Map<Id, EmailTemplate  >();
    public static Map<String, EmailTemplate > mapEmailTemlatebyDev = new Map<String, EmailTemplate  >();

    public static boolean tgr_AccountAfterInsertUpdate_firstRun = true; 
    public static boolean tgr_oppt_Product_changes_firstRun = true; 
    public static boolean tgr_LeadChangeOwner_firstRun = true;
    public static boolean tgr_CreditNote_alreadyCreatedLines = false;

    public static Map<String, Valpak_Pardot_Lead_Source__c> mapValpakPardorLeadSource = 
                        New Map<String , Valpak_Pardot_Lead_Source__c> ();

    public static Map<String, ZVP_Valpak_Interfaces_Control__mdt> mapValpakInterfacesControl = 
                        New Map<String , ZVP_Valpak_Interfaces_Control__mdt> ();

                        
    public static Map<String, List<ZVP_Commission_Component__c>> commissionPlans = new Map<String, List<ZVP_Commission_Component__c>>();


    public static string strFind (String s) {
        s = (s == null) ? '' : s.trim ();
        return s ;
    }

    
    public static Boolean isNotBlank (String s) {
        s = (s == null) ? null : s.trim ();
        return s != null && s.length() > 0;
    }

    /**
     * @description This method determeins if a string is empty or null.
     *
     * @return  True if the string is empty or null, false otherwise.
     */
    public static Boolean isBlank (String s) {
        return !isNotBlank (s);
    }

    /**
     * @description Pads an Integer with leading zeros.
     *
     * @param   i   The integer object to preceded with zeros.
     * @param   length  The length of the returned string.  If the Integer's length
     *                              is greater than this length, than it will be truncated to
     *                              the specified length.
     *
     * @return  The zero-padded Integer padded to the specifed length.
     */
    public static String zeroPad (Integer i, Integer length) {
        String  s = (i == null) ? '' : String.valueOf (i);
        if (s.length () > length) {
            return s.substring (1, length + 1);
        }

        while (s.length () < length) {
            s = '0' + s;
        }
        return s;
    }

    public static String zeroPad (Decimal d, Integer length) {
        String  s = (d == null) ? '' : String.valueOf (d);
        if (s.length () > length) {
            return s.substring (0, length);
        }

        while (s.length () < length) {
            s = '0' + s;
        }
        return s;
    }
    

    public static Integer cleanupInteger (Integer i) {
        Integer  r = (i == null) ? 0 : i;

        return r;
    }
  
  
      public static Long cleanupLong (Long l) {
        Long  r = (l == null) ? 0 : l;

        return r;
    }
    
    
     public static Decimal cleanupDecimal (Decimal d) {
        Double  r = (d == null) ? 0 : d;

        return r;
    }
     public static Datetime StringtoDateTime (String s) {
        Datetime  dt ;
         if ( s == null )
         return null;
        if ( s == '00000000000000')
         return null;

        dt = Datetime.newInstance(integer.valueof(s.substring(0, 4)), 
                                      integer.valueof(s.substring(4, 6)),  
                                      integer.valueof(s.substring(6, 8)), 
                                      integer.valueof(s.substring(8, 10)),  
                                      integer.valueof(s.substring(10, 12)),  
                                      integer.valueof(s.substring(12, 14))); 

        return dt;
    }
    public static Datetime DatetoDateTime(Date d){
        DateTime dt = DateTime.newInstance(d.Year(), d.month(), d.day(),0,0,0);
        system.debug('dt:' + dt);
        return dt;
    }
    /**
     * @description Pads an Long with leading zeros.
     *
     * @param   i   The Long object to preceded with zeros.
     * @param   length  The length of the returned string.  If the Long's length
     *                              is greater than this length, than it will be truncated to
     *                              the specified length.
     *
     * @return  The zero-padded Long padded to the specifed length (as a string).
     */
     public static String zeroPad (Long i, Integer length) {
        String  s = (i == null) ? '' : String.valueOf (i);
        if (s.length () > length) {
            return s.substring (1, length + 1);
        }

        while (s.length () < length) {
            s = '0' + s;
        }
        return s;
    }

	public static String intToString (Integer input) {
		if ( input == null) input = 0;
        String output = input.format();
		output = output.replace(',', '');
		system.debug('Int to String:' + output);
        return output;
    }
    
    public static String decimalToString (Decimal input) {
    	if ( input == null) input = 0;
        String output = input.format();
		output = output.replace(',', '');
		system.debug('Int to String:' + output);
        return output;
    }
    /**
     * @description Determines if a list is null or empty.
     *
     * @param   theList The list to determine if empty.
     *
     * @return  True if the list is empty or null, false otherwise.
     */
    public static Boolean isEmpty (List<Object> theList) {
        return theList == null || theList.size () == 0;
    }

    /**
     * @description Cleans up a phone number by removing special characters.
     *
     * @param   phone   The phone number to clean up.
     *
     * @return  The cleaned up phone number.
     */
    public static String cleanupPhone (String phone) {
        if (phone == null) {
            return null;
        }
        return phone.replace('+1', '')
        												.replace ('(', '')
                                .replace (')', '')
                                .replace ('-', '')
                                .replace ('.', '')
                                .replace (' ', '');
    }
    
    public static String cleanupPostalCode (String postalcode) {
        if (postalcode == null) {
            return null;
        }
        return postalcode.replace ('-', '');
    }
      
    public static String cleanupString (String instr) {
        if (instr == null) {
            return null;
        }
        if ( instr == 'null' ) {
            return null;
        }
        if ( instr == ' ' ) {
            return null;
        }
        if ( instr == '[NULL]'  || instr == '[null]') {
            return null;
        }
        return instr.replaceall('null','').replaceAll('\r\n|\n|\r|\t',' ');
    }    
    public static id getRecordType(string developer_name){
	if (mapRecordTypes.size() == 0){
        Map<id, RecordType> rtmap = new Map<id, RecordType >([select Id, DeveloperName,
                 sobjectType, isActive
				from RecordType ]);
		for (ID idKey : rtmap.keyset()) {
            RecordType rt =  rtmap.get(idKey);
			mapRecordTypes.put(rt.DeveloperName, rt);
        }
		System.debug('All Record Types :' + mapRecordTypes);
	}		// First Time

 	return mapRecordTypes.get(developer_name).id;
 												 
    }
  public static String Convert_Country_to_Formated (String s) {
  	String s2;
  	
  		s2 = s;
  		if (s2 != null){
      	if ( s2.toUpperCase().contains('UNITED STATES') ||
                s2.toUpperCase().contains('USA')  )
      		s2 = 'US';
  		}
     	return s2;
    }
    
// Proper Format the Give Input String    
    public static String properFormat (String name) {
	    if (name == null) return null;
	    if (name.length() <= 0) return '';
	    
			String FormatedName = '';
			List<String> parts = name.split(' ');
			for (String s:parts) {
				if (s <> '')
				 if (FormatedName <> '')
					FormatedName = FormatedName + ' ' + properWord(s);
				 else
				  FormatedName = properWord(s);
			//FormatedName = FormatedName.substring(1, FormatedName.length());
			}
			return FormatedName;
			
    }		// Proper Format
    
 // Proper Format the Give Input Word   
    public static String properWord (String word) {
        if (word == null) return null;
				if (word.length() <= 0) return '';
				
				Return word.substring(0, 1).toUpperCase() +
					word.substring(1, word.length()).toLowerCase() ;
			
    }		// Proper Format
//------------------------------------------------------------------------------------------------//
     
 public static user getUserbyId(Id userId){
	if (mapUsersId.size() == 0){
		mapUsersId = new Map<id, User> ([select Id, Alias, Name, FirstName, LastName,
					 Email, Username, ProfileId,Profile_Name__c, UserRoleId, isActive,
					 User_License_Type__c,ZVP_Tax_Id2__c,ZVP_HR_Employee_ID__c  , 
					 CommunityNickname, FederationIdentifier 
				from User ]);
        lstUser = mapUsersId.values();
        for ( User u: lstUser){
            mapUsersEmail.put(u.Email, u);
        }
	}		// First Time

	return mapUsersId.get(userid);
		//	return varRecordTypeId;													 
    }
    public static user getUserbyEmail(String userEmail){
        if (mapUsersId.size() == 0){
            User dummy = getUserbyId(UserInfo.getUserId());
        }
        return mapUsersEmail.get(userEmail);
    }
//------------------------------------------------------------------------------------------------//

public static Product2 getProductbyId(Id productId){
	if (lstProducts.size() == 0){
		getProductbyCode('Test');
	}		// First Time

	return mapProductsId.get(productId);
    }
public static Product2 getProductbyCode(String PrdCode){
        if (lstProducts.size() == 0){
            
        lstProducts = (List<Product2>) 
                        CPQ_Utils.queryAllSObjectFields('Product2', '', 'WHERE IsActive = true') ;

        for ( Product2 p: lstProducts){
            mapProductsCode.put(p.ProductCode, p);
            mapProductsId.put(p.id, p);
        }

        }
        return mapProductsCode.get(PrdCode);
    }

//------------------------------------------------------------------------------------------------//
  
public static Account getFranbyId(Id franId){
	if (mapFranId.size() == 0){
		Account adummy = getFranbyExtId('0000');  // So it will read full list
	}		// First Time

	return mapFranId.get(franId);

    }   // get Acct by Id
public static Account getFranbyExtId(String franExtId){
	if (mapFranExtId.size() == 0){
        Map<Id, Account > mapFran = new Map<Id, Account > ( [select Id, Name, AccountNumber, ZVP_External_Id__c, ZVP_Primary_Contact__c,
                                            ZVP_Franchise_Default_Owner__c,ZVP_Franchise_Status__c,ZVP_ISC_1__c,
                                            BillingStreet, BillingCity, BillingState, BillingCountry,  BillingPostalCode,
                                            phone  , fax , ZVP_Account_Control__c, ZVP_Acct_Sales_Org_571__c 
                                            from Account  where type = 'Franchise' ] ) ;
		for (ID idKey : mapFran.keyset()) {
			Account a = mapFran.get(idKey);
            mapFranId.put(idkey, a);
			mapFranExtId.put(a.AccountNumber, a);		// Franchise Number
			mapFranExtId.put(a.ZVP_External_Id__c, a);	// Fran Ext key
			}
		//System.debug('All Franchises :' + mapFranExtId);
	}		// First Time
    System.debug('Franchise :' + franExtId + '-->' + mapFranExtId.get(franExtId));
	return mapFranExtId.get(franExtId);

    }  // get Acct by Ext Id  
//------------------------------------------------------------------------------------------------//
    public static ZVP_Account_Control__c getAcctControlbyId(Id acId){
    if (mapAcctControlId.size() == 0){
        mapAcctControlId = new Map<Id, ZVP_Account_Control__c > ( [select Id, Name , 
                                    ZVP_Account__c, ZVP_Account_Name__c, ZVP_Account_Number__c,
                                    ZVP_Last_Staff_Number__c   
                                            from ZVP_Account_Control__c 
                                 where ZVP_Account__r.type = 'Franchise' ] ) ;
        System.debug('All Franchises :' + mapAcctControlId);
    }       // First Time

    return mapAcctControlId.get(acId);
                                                     
    }  // get Acct by Ext Id  
//------------------------------------------------------------------------------------------------//
      
public static ZVP_NAIC__c getNaicbyId(Id naicid){
	if (mapNaicId.size() == 0){
		ZVP_NAIC__c adummy = getNaicbyExtId('0000');  // So it will read full list
	}		// First Time

	return mapNaicId.get(naicid);
	 												 
    }   // get Naic by Id
public static ZVP_NAIC__c getNaicbyExtId(String naicExtId){
    if ( naicExtId == null ) return null;
	if (mapNaicExtId.size() == 0){
        Map<Id, ZVP_NAIC__c > mapNaic = new Map<Id, ZVP_NAIC__c > ( [select Id, Name , NAIC__c ,  
                                             ZVP_Category1__c, ZVP_Category2__c, ZVP_VIC_ID__c
                                                from ZVP_NAIC__c  ] ) ;
		for (ID idKey : mapNaic.keyset()) {
			ZVP_NAIC__c n = mapNaic.get(idKey);
            mapNaicId.put(idkey, n);
			mapNaicExtId.put(n.NAIC__c, n);		// NAIC Code
			 }
		//System.debug('All NAICs :' + mapNaicExtId);
	}		// First Time

	return mapNaicExtId.get(naicExtId);
	 												 
    }  // get Naic by Ext Id    
//------------------------------------------------------------------------------------------------//
  
public static collaborationgroup getChatterGrpbyId(Id grpid){
	if (mapChatterGrpId.size() == 0){
		collaborationgroup adummy = getChatterGrpbyName('test');  // So it will read full list
	}		// First Time

	return mapChatterGrpId.get(grpid);
	 												 
    }   // get Chatter Grp by Id
public static collaborationgroup getChatterGrpbyName(String grpName){
    if ( grpName == null ) return null;
	if (mapChatterGrp.size() == 0){
        Map<Id, collaborationgroup > mapCGrp = new Map<Id, collaborationgroup > ( [select Id, Name 
                                                from collaborationgroup  ] ) ;
		for (ID idKey : mapCGrp.keyset()) {
			collaborationgroup n = mapCGrp.get(idKey);
            mapChatterGrpId.put(idkey, n);
			mapChatterGrp.put(n.Name, n);		// Chat Grp Name
			 }
		//System.debug('All Chatter Grps :' + mapChatterGrp);
	}		// First Time

	return mapChatterGrp.get(grpName);
	 												 
    }  // get Naic by Ext Id        
//------------------------------------------------------------------------------------------------//
   
public static ZVP_UserStaff__c mapUserStaffByKey(String UserStaffKey){
	if (mapUserStaffByKey.size() == 0){
		mapUserStaff = new Map<id,ZVP_UserStaff__c> (  [select Id, Name,  ZVP_User__c, ZVP_User__r.Name,
						ZVP_Account__c, ZVP_Account__r.AccountNumber,
						ZVP_Account__r.ZVP_Franchise_Default_Owner__c,
									ZVP_Active__c, ZVP_Primary_ID__c, ZVP_Staff_Position__c
				from ZVP_UserStaff__c 
                Where ZVP_Active__c = true
                ] );
		for (ID idKey : mapUserStaff.keyset()) {
            ZVP_UserStaff__c u = mapUserStaff.get(idKey);
			mapUserStaffByKey.put(u.name, u);           // Add to User Staff Id -> User Map
            if ( mapUserFranchises.get(u.ZVP_User__c) == null ) {
                 Map<id, ZVP_UserStaff__c> ufr = new Map<Id, ZVP_UserStaff__c>();
                ufr.put(u.ZVP_Account__c, u);
                mapUserFranchises.put(u.ZVP_User__c, ufr);            
            }
            else {
                Map<id, ZVP_UserStaff__c> ufr = mapUserFranchises.get(u.ZVP_User__c);
                ufr.put(u.ZVP_Account__c, u);
                mapUserFranchises.put(u.ZVP_User__c, ufr);
            }
        }

		//System.debug('All User Staff :' + mapUserStaffByKey);
		//System.debug('All User Franchises :' + mapUserFranchises);
	}		// First Time

 	return mapUserStaffByKey.get(UserStaffKey);
	 												 
    }    
//------------------------------------------------------------------------------------------------//
public static Map<Id,ZVP_UserStaff__c> mapUserFranchisesByUser(String UserId){
	 if (mapUserStaffByKey.size() == 0){
       ZVP_UserStaff__c usdummy =  mapUserStaffByKey('0000000');            // to Read all Data
     }
     
     Map<id, ZVP_UserStaff__c> ufr = mapUserFranchises.get(UserId);
     return ufr;
    } 
//------------------------------------------------------------------------------------------------//
public static Map<Id,ZVP_UserStaff__c> getUserStaff(String UserId, String FranId){
	 if (mapUserStaffByKey.size() == 0){
       ZVP_UserStaff__c usdummy =  mapUserStaffByKey('0000000');            // to Read all Data
     }
     Map<id, ZVP_UserStaff__c> ustf = new Map<id, ZVP_UserStaff__c>();  // User Staff for Franchise

     Map<id, ZVP_UserStaff__c> ufr = mapUserFranchises.get(UserId);
// Find the User Staff for the given Franchise     
        if ( ufr != null ) {
            for (ID idKey : ufr.keyset()) {
                if ( ufr.get(idkey).ZVP_Account__c == FranId)
                  ustf.put(idKey, ufr.get(idkey));  
            }
        }
     return ustf;
    }  
//------------------------------------------------------------------------------------------------//
public static ZVP_User_Defaults__c getUserDefaults(String AccountContId, String UserId){

if (lstUserDefaults.size() == 0) {
		lstUserDefaults =  [select Id, Name,  
                        User__c,
                        ZVP_Account_Control__c
				from ZVP_User_Defaults__c] ;

    for ( ZVP_User_Defaults__c ud: lstUserDefaults) {
       mapUserDefaults.put(String.valueOf(ud.ZVP_Account_Control__c) + 
                            String.valueOf(ud.User__c), ud);
    }

} // map null
return mapUserDefaults.get(AccountContId+UserId);
}


//------------------------------------------------------------------------------------------------//
public static List<ZVP_Category_Confidence__c> getCatgConfidences(){

    if (lstCatgConfidences.size() == 0) {
        lstCatgConfidences =  [SELECT Id, ZVP_Category__c, ZVP_Sub_Category__c, ZVP_Valid_From__c, ZVP_Quantity__c,
                ZVP_Valid_To__c, ZVP_Product__c,ZVP_Product__r.ProductCode, ZVP_Frequency__c, ZVP_Franchise_Status__c , ZVP_Franchise__c
        FROM ZVP_Category_Confidence__c] ;
    }

     return lstCatgConfidences;
}
//------------------------------------------------------------------------------------------------//

public static list<ZVP_Variant__c> getVariants(){

    if(lstVariants.size() == 0){
        lstVariants = [
            SELECT id
            ,ZVP_Promotion__c
            ,ZVP_Start_Date__c
            ,ZVP_End_Date__c
            ,ZVP_From_Quantity__c
            ,ZVP_To_Quantity__c
            ,ZVP_Franchise_Status__c
            ,ZVP_Product__c
            ,ZVP_Variant__c
            ,ZVP_Unique_Imprinting__c 
            ,ZVP_Default__c
            FROM ZVP_Variant__c ];
    }

    return lstVariants;
}

//------------------------------------------------------------------------------------------------//
public static Boolean isUserCPQ(id UserId){
	 if (mapCPQUsers.size() == 0){
       for (  UserPackageLicense ul:  [ Select u.id,  u.userid 
                                    From UserPackageLicense u 
                                    where u.PackageLicense.NamespacePrefix = 'SBQQ'  ]  ) 
        mapCPQUsers.put(ul.UserId, ul);
    system.debug('CPQ Users:' + mapCPQUsers);
     }
     
     if ( mapCPQUsers.get(UserId) == null ) 
        return false;
    else  
        return true;
     
     
    }        
//------------------------------------------------------------------------------------------------//

public static Boolean IsWeekendDay(Date dateParam)
	{
	boolean result = false;
	//Recover the day of the week
	Date startOfWeek = dateParam.toStartOfWeek();
	Integer dayOfWeek = startOfWeek.daysBetween(dateParam);
	result = dayOfWeek == 0 || dayOfWeek == 6 ? true : false;
	return result;
	}

public static Boolean IsSunday(Date dateParam)
	{
	boolean result = false;
	//Recover the day of the week
	Date startOfWeek = dateParam.toStartOfWeek();
	Integer dayOfWeek = startOfWeek.daysBetween(dateParam);
	result = dayOfWeek == 0 ? true : false;
	return result;
	}	

//------------------------------------------------------------------------------------------------//

public static Datetime addBusinessDays(Datetime startDatetime, Integer BusinessDaysToAdd) {

    if ( startDatetime == null) return null;
   // Integer addedDays = 0;
    Datetime currentDatetime = startDatetime;
    integer direction = BusinessDaysToAdd < 0 ? -1 : 1;
    // Loop until we have added the required number of business days
     while(BusinessDaysToAdd != 0){
        currentDatetime = currentDatetime.addDays(direction); // Move to the next day

        // Check if the new day is a weekday (Monday=2 to Friday=6)
        String dayOfWeek = currentDatetime.format('E');
        
        if (dayOfWeek != 'Sat' && dayOfWeek != 'Sun') {
             BusinessDaysToAdd -= direction;
        }
    }
    
    return currentDatetime;
    }

//------------------------------------------------------------------------------------------------//

   
public static Date AddBusinessDays(Date StartDate, integer BusinessDaysToAdd )
   {
      //Add or decrease in BusinessDaysToAdd days 
      Date finalDate = StartDate;
      system.debug('Input date = '+finalDate);
      integer direction = BusinessDaysToAdd < 0 ? -1 : 1;
      system.debug('direction = '+direction);
       while(BusinessDaysToAdd != 0)
       {
           finalDate = finalDate.AddDays(direction);
           //system.debug('BusinessDaysToAdd = '+BusinessDaysToAdd);            
           
           if (!isWeekendDay(finalDate))
           {
               BusinessDaysToAdd -= direction;
               
           }
       }
	  system.debug('Output date = '+finalDate);
       return finalDate;
   }
//------------------------------------------------------------------------------------------------//
  
@future
public static void futureLeadReassign(Set<ID> lIdReassignSet) { 

    List<Lead> lUpdList = [SELECT Id FROM Lead WHERE Id IN: lIdReassignSet];
    for (Lead l:lUpdList) {
        Database.DMLOptions dmo = new Database.DMLOptions();
        dmo.EmailHeader.triggerUserEmail = true;
        dmo.assignmentRuleHeader.useDefaultRule = true;        // use leadAssignment rules when updating
        l.setOptions(dmo);
    }

    try {
        update(lUpdList);
        }
        catch (DmlException e) {/* do something here like send email to sysad with error */}
}  

//------------------------------------------------------------------------------------------------//

        
public static Valpak_Pardot_Lead_Source__c getLeadSourceMap(String lSource){
    if (mapValpakPardorLeadSource.size() == 0){

        for ( Valpak_Pardot_Lead_Source__c m : Valpak_Pardot_Lead_Source__c.getall().values()) 
            mapValpakPardorLeadSource.put(m.Lead_Source__c, m);

        System.debug('All Valpak Pardot Lead Map  :' + mapValpakPardorLeadSource);
    }       // First Time

    return mapValpakPardorLeadSource.get(lSource);

    }   


//------------------------------------------------------------------------------------------------//

        
public static ZVP_Valpak_Interfaces_Control__mdt getInterfaceControl(String IntfKey){
    if (mapValpakInterfacesControl.size() == 0){
        // Collect all Interfaces by Developer Key
        for ( ZVP_Valpak_Interfaces_Control__mdt m :  [select Id, Label, DeveloperName , 
                                        Active__c, Keep_it_Hold__c, Description__c  
                                from ZVP_Valpak_Interfaces_Control__mdt]) {
                mapValpakInterfacesControl.put(m.DeveloperName, m);
                                }


        System.debug('All Valpak Interfaces Control  :' + mapValpakInterfacesControl);
    }       // First Time

    return mapValpakInterfacesControl.get(IntfKey);

    }  

public static Boolean getInterfaceisActive(String IntfKey){
        Boolean intf_satus = True;  // When No Key means intf is Active
        if ( getInterfaceControl(IntfKey) != null ) {
            intf_satus = getInterfaceControl(IntfKey).Active__c;
        }
        return intf_satus;
} 
public static Boolean getInterfaceisHold(String IntfKey){
            Boolean intf_Hold = false;  // When No Key means intf is Not Hold
            if ( getInterfaceControl(IntfKey) != null ) {
                intf_Hold = getInterfaceControl(IntfKey).Keep_it_Hold__c;
            }
            return intf_Hold;
} 
//------------------------------------------------------------------------------------------------//

public static Id getFranchiseQueueId(String frannum){
    if (mapQueue_to_FranNum.size() == 0){
        map<ID, Group> mapQueue = new map<ID,Group> ( [Select g.id, g.name From Group g where g.type = 'Queue'
                      //  and  g.name like 'Tele%' or g.name like '3%'         or
                      //                               g.name like '4%' or
                       //                             g.name like '9999%' )
        ]);

        for (ID idKey : mapQueue.keyset()) {

            Group g = mapQueue.get(idKey);
            if ( g.Name.length() <= 3 ) Continue;
            mapQueue_to_cID.put(g.Name.substring(0,4) ,g.Id);
            mapQueue_to_FranNum.put(g.id, g.Name.substring(0,4));
        }
        mapQueueAll = mapqueue;
        system.debug('All Queues = '+ mapQueue_to_FranNum.size());
    }       // First Time

    return mapQueue_to_cID.get(frannum);
                                                     
    }   // Get Queue Id

 
public static String getQueueFranchiseNum(id grpid){
    if (mapQueue_to_FranNum.size() == 0){
        string tmp = getFranchiseQueueId('0000');       // Dummry Clal to Read All Data
    }       // First Time

    return mapQueue_to_FranNum.get(grpid);
                                                     
    }   // Get Fran Num 
//------------------------------------------------------------------------------------------------//

public static Group getGrpbyName(string grpName){
    if ( mapGrpbyName.size() == 0){
        for ( Group g: [Select id, name, DeveloperName From Group  where type = 'Regular' ]){
            mapGrpbyName.put(g.name, g);
        }
      //  System.debug('Public Groups:' + mapGrpbyName);
    }
    return mapGrpbyName.get(grpName);
}

/**********************************************************
   *  Helper Method: wait
   *  @param Integer millisec : time for wait (millisecond)
   *********************************************************/
  public static void wait(Integer millisec) {
    
    if(millisec == null || millisec < 0) {
      millisec = 0;
    }
      
    Long startTime = DateTime.now().getTime();
    Long finishTime = DateTime.now().getTime();
    while ((finishTime - startTime) < millisec) {
      //sleep for parameter x millisecs
      finishTime = DateTime.now().getTime();
    }
    // System.debug('>>> Done from ' + startTime + ' to ' + finishTime);
  }
//------------------------------------------------------------------------------------------------//

public static void ShowApexPageError(String  Err) {
    
// Show Error Message on Apex page   
    if (ApexPages.currentPage() != null) {
        apexpages.addmessage(new Apexpages.Message(ApexPages.Severity.ERROR, err));
    }
    else {
        throw new MyException(Err);
    }
}
//------------------------------------------------------------------------------------------------//
public static void raiseError(String  Err, String Type) {
    if ( Util.isAsyncProcess() ){
       // throw new MyException(Err);     // in Batch Process Raise Error Back to Main Process
       Type  = 'Async';
    }
     
    switch on Type {
        when 'ApexPage' {
            Util.ShowApexPageError(Err);
        }
        when 'Aura' {
            throw new AuraHandledException(Err);
        }
        when else {
            throw new MyException(Err);
        }
    }
    

    }
//------------------------------------------------------------------------------------------------//

    public static EmailTemplate  getEmailTemplatebyId(Id templateId){
        if (mapEmailTemlate.size() == 0){
            EmailTemplate  adummy = getEmailtemplateByName('0000');  // So it will read full list
        }		// First Time

        return mapEmailTemlate.get(templateId);

    }   // get Naic by Id
    public static EmailTemplate  getEmailtemplateByName(String name){
        if ( name == null ) return null;

        if (mapEmailTemlate.size() == 0){
            mapEmailTemlate = New Map<id, EmailTemplate > ([ SELECT Id , Name ,  DeveloperName
                            FROM EmailTemplate where IsActive   = true ]);
            for (id e: mapEmailTemlate.keySet() ) {
                EmailTemplate et = mapEmailTemlate.get(e);
                mapEmailTemlatebyDev.put(et.DeveloperName, et);
            }
        }		// First Time

       for (id e: mapEmailTemlate.keySet() ) {
           EmailTemplate et =  mapEmailTemlate.get(e);
           if (et.DeveloperName.contains(name))
               return et;
       }
        return null;
    }  // get Email template by Name
    public static EmailTemplate  getEmailtemplateByDevName(String devname){
        if ( devname == null ) return null;

        if (mapEmailTemlate.size() == 0){
            EmailTemplate  adummy = getEmailtemplateByName('0000');  // So it will read full list
        }		// First Time

        return mapEmailTemlatebyDev.get(devname);
    }  // get Email template by Name

    Public Static string GetEnvironment(){
/*
        String myLightningHostname = DomainCreator.getLightningHostname();
system.debug('myLightningHostname:' + myLightningHostname);

System.Domain d = DomainParser.parse(myLightningHostname);
String myDomainName = d.getMyDomainName();
System.DomainType domainType = d.getDomainType();
system.debug('myDomainName:' + myDomainName);
system.debug('domainType:' + domainType);
String mysandBoxName = d.getSandboxName();
system.debug('mysandBoxName:' + mysandBoxName);
*/
        String env = 'Sandbox';

        String ul = UserInfo.getUserName().substringAfterLast('.').toLowerCase();
        if (ul.contains('tst'))
            env = 'SFTST';
        else if (ul.contains('com'))
            env = 'SFPRD';
        else if (ul.contains('train'))
            env = 'SFTRAIN';
        else
            env = 'SFDEV';

        return env;
    }

    public Static string getServerURL(){
        String url = [select Id, ZVP_Partner_Server_URL_140__c   from user limit 1].ZVP_Partner_Server_URL_140__c;
        //system.debug( url.left(url.indexOf('services')));
        return url.left(url.indexOf('services'));
    }
    public Static string getDocumentURL(){
        return Util.getServerURL().replace('salesforce','documentforce' );
    }
    Public Static string ForceRaiseError(string s){
        CalloutException e = new CalloutException();
        e.setMessage(s);
        throw e;
    }

// Generic Email Send
    public static void sendMail(String address, String subject, String body) {
        // Create an email message object
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
       // mail.setSenderDisplayName('Salesforce CRM');
       // mail.setReplyTo('salesforcecrm@valpak.com');
        mail.setToAddresses(new List<string> {address});
        mail.setSubject( '[' + GetEnvironment() + '] - ' + subject);
        mail.setPlainTextBody(body);
        // Send these Emails with User Id w/Activity so they will Not Count in Daily Limits
        if ( Util.getUserbyEmail(address) != null ){    
            mail.setTargetObjectId(Util.getUserbyEmail(address).id);
            mail.setSaveAsActivity(false);
        }
        // Pass this email message to the built-in sendEmail method
        // of the Messaging class
        Messaging.SendEmailResult[] results = Messaging.sendEmail(
                new Messaging.SingleEmailMessage[] { mail });
        // Call a helper method to inspect the returned results.
        inspectResults(results);

    }
    // Helper method
    private static Boolean inspectResults(Messaging.SendEmailResult[] results) {
        Boolean sendResult = true;
        // sendEmail returns an array of result objects.
        // Iterate through the list to inspect results.
        // In this class, the methods send only one email,
        // so we should have only one result.
        for (Messaging.SendEmailResult res : results) {
            if (res.isSuccess()) {
                System.debug('Email sent successfully');
            } else {
                sendResult = false;
                System.debug('The following errors occurred: ' + res.getErrors());
            }
        }
        return sendResult;
    }
    // Return True if Process is Running as Queuable / Future / Batch / Schedule
    // Already in Asyncronus Process
    public static Boolean isAsyncProcess(){
        return System.isQueueable() ||
                System.isFuture() ||
                System.isBatch() ||
                System.isScheduled();
    }

    public static date string_to_Date(string stringdt){
        date dt;
        // Input string m/d/yy or mm/dd/yy or mm/dd/yyyy format or allow dash (-) symbol 
        // Conside yyyy-mm-dd format
        stringdt = stringdt.trim();
        List<String> dtparts = New List<String>();
        if ( stringdt.contains('-'))
            dtparts = stringdt.split('-');
        else 
            dtparts = stringdt.split('/');

        for ( String s: dtparts){
            if ( s.isNumeric() == false)
                return null;
        }
        Integer y,m,d;
        if ( dtparts[0].length() == 4){
             y = Integer.valueOf(dtparts[0]);
            if( y < 100 ) y = y + 2000;            // This will cover year YY format
             m = Integer.valueOf(dtparts[1]);
             d = Integer.valueOf(dtparts[2]);
        }
        else{
             y = Integer.valueOf(dtparts[2]);
            if( y < 100 ) y = y + 2000;            // This will cover year YY format
             m = Integer.valueOf(dtparts[0]);
             d = Integer.valueOf(dtparts[1]);
        }
        

        dt = date.newInstance(y,m,d);
        return dt;

    }
    public static string upperCase( String str){
        if ( str == null ) return null;
       return str.toUpperCase();
    }

    public static  void getCommissionPlans(Set<Id> userStaffIds){

        commissionPlans = CommissionCalculator.getCommissionPlans(userStaffIds);
    }

    public static  List<ZVP_Commission_Component__c>  getCommissionPlans(String mapkey){
        List<ZVP_Commission_Component__c> planlines = new List<ZVP_Commission_Component__c>();
        if ( commissionPlans.size() > 0)
            planlines = commissionPlans.get(mapkey);
        return planlines;
    }

    public static void sendAlert( String Custom_Notification_Name ,
                                ID SendTo, String title, String body, Id TargetId){
        Flow.Interview flow = new Flow.Interview.Notify_User_Generic_Flow(
                new map<String,Object>
                    {'var_Custom_Notification_Name' => Custom_Notification_Name ,
                    'var_sendto_Id' => SendTo,
                    'var_Title' => title ,
                    'var_msg_body' => body,
                    'var_Target_Id' => TargetId  }
                    );
        flow.start();
    }


//------------------------------------------------------------------------------------------------//

    public static List<String> getPickListValues(String ObjectName, String fieldName){
        List < String > allOpts = new list < String > ();

            if ( Schema.getGlobalDescribe().get(objectName) == null) return null;
            Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(objectName).getDescribe();

            map < String, Schema.SObjectField > fieldMap = R.fields.getMap();

            if ( fieldMap.get(fieldName) == null) return null;
            if ( fieldMap.get(fieldName).getDescribe().getType().Name() <> 'PICKLIST') return null;

            list < Schema.PicklistEntry > values =
                            fieldMap.get(fieldName).getDescribe().getPickListValues();
            system.debug('Val:' + values);
            for (Schema.PicklistEntry a: values) {
                    allOpts.add( a.getValue());
            }
            system.debug('Pick List:' + allOpts);

        return allOpts;
    }       // PickList Values

//------------------------------------------------------------------------------------------------//

public static List<List<Id>>  CreateSplitLists(List<Id> ids, Integer splitJobs) {

    
    // Split into 5 chunks    
    Integer totalJobs = splitJobs;
    List<List<Id>> splitLists = new List<List<Id>>();
    for (Integer i = 0; i < totalJobs; i++) {
        splitLists.add(new List<Id>());
    }

    // Distribute ids round-robin
    for (Integer i = 0; i < ids.size(); i++) {
        Integer bucket = Math.mod(i, totalJobs);
        splitLists[bucket].add(ids[i]);
    }
    return splitLists;
}

//------------------------------------------------------------------------------------------------//


public Static List<Id> splitIds(List<Id> recordIds, Integer firstNrecords) {
        List<Id> lstfirstReocrd = new List<Id>();
       

        // Safety check to avoid out-of-bounds errors
        firstNrecords = Math.min(firstNrecords, recordIds.size());

        
        for (Integer i = 0; i < firstNrecords; i++) {
            lstfirstReocrd.add(recordIds[0]);
            recordIds.remove(0);
        }

       return lstfirstReocrd;
    }

//------------------------------------------------------------------------------------------------//


public Static List<String> splitStrs(List<String> recordStrs, Integer firstNrecords) {
        List<String> lstfirstReocrd = new List<String>();
       

        // Safety check to avoid out-of-bounds errors
        firstNrecords = Math.min(firstNrecords, recordStrs.size());

        
        for (Integer i = 0; i < firstNrecords; i++) {
            lstfirstReocrd.add(recordStrs[0]);
            recordStrs.remove(0);
        }

       return lstfirstReocrd;
    }

//------------------------------------------------------------------------------------------------//
public static Date getEndOfNextMonth(Date inputDate) {
    // Move to next month
    Date nextMonth = inputDate.addMonths(1);
    
    // Get first day of the following month
    Date startOfFollowingMonth = nextMonth.toStartOfMonth().addMonths(1);
    
    // Subtract 1 day to get last day of next month
    Date endOfNextMonth = startOfFollowingMonth.addDays(-1);
    
    return endOfNextMonth;
    }

//------------------------------------------------------------------------------------------------//

}