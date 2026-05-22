@RestResource(urlMapping='/FranchiseStaffInterface/*')
global without sharing class  sfRest_FranchiseStaff_Interface {
 //------------------------------------------------------------------------------
/*
1. SAP->SF Franchise NTA and Franchise NTA Routes Interface
    1. Upsert to Fran NTA and Franchise NTA Routes
    2. Delete any Missing Fran NTAs and FranNTA Routes
    3. Update Job NTA Desc for all Future Jobs
*/    
//------------------------------------------------------------------------------
	@HttpPost
    global static string IntfPost(string staff_id,
                string  status,
                string  franchise_id,
                string  fake_ssn,
                date  start_date,
                date  end_date,
                string  name1,
                string Name2,
                String Main_Salesrep,
                String VPO_Staff_Position ) {

    // If End Date is 1/1/1900 then Set as Null 
    if ( end_date == Date.newInstance(1900, 01, 01))
        end_date = null;    

        // Get the Pick List Map with Key
    Map<String,String> mapPOs = new Map<String,String>();
    List<String> pv = Util.getPickListValues('ZVP_UserStaff__c','ZVP_Staff_Position__c');
    for ( String s: pv){
    mapPOs.put(s.substring(s.indexof('[') + 1,s.indexof(']')),s);
    }
    system.debug(mapPOs);

    if ( status == 'I')
        return Inactive_Franchise_Staff_Interface(staff_id, status, franchise_id, name1, Main_Salesrep,
                                                mapPOs.get(VPO_Staff_Position), end_date, fake_ssn);
    else
        return Active_Franchise_Staff_Interface(staff_id, status, franchise_id, name1, 
                                                Main_Salesrep,VPO_Staff_Position, 
                                                mapPOs.get(VPO_Staff_Position), end_date, fake_ssn);
    }


//************************************  ACTIVE STAFFF     *******************************//  
global static string Active_Franchise_Staff_Interface(string staff_id, 
            string  status, string  franchise_id, 
            string name1,String Main_Salesrep,
            String VPO_Staff_Position,
            String position, Date end_date, String fake_ssn)
{  
    string ret_message = 'Start Activating...';    
    string emailbody;

    // Remove Trailing 2 Zeros from SAP input because User staff Did not have Leading zeros      
    staff_id = staff_id.substring(2,10);   // 2-10 positions 8 chars
    system.debug('Input: ' + staff_id + status + name1);
    name1 = name1.toUpperCase();    // Change Full Name to Upper Case

    

    
    Account fran = Util.getFranbyExtId(franchise_id);
    if ( fran == null ){
        ret_message = 'Franchise Not Found:' + franchise_id;
        return ret_message;
    }

    // Find the User Staff record for the input Staff ID and Franchise    
    //ZVP_UserStaff__c us = Util.mapUserStaffByKey(staff_id);
    List<ZVP_UserStaff__c> lstus = [select Id, Name,  ZVP_User__c, ZVP_User__r.Name,
    ZVP_Account__c, ZVP_Account__r.AccountNumber,
    ZVP_Account__r.ZVP_Franchise_Default_Owner__c,
    ZVP_Active__c, ZVP_Primary_ID__c, ZVP_Staff_Position__c
    from ZVP_UserStaff__c Where Name = :staff_id];
    if (lstus.size() > 0) {        // User Staff Record Found, so Update
        ZVP_UserStaff__c us = lstus[0];
        us.ZVP_Primary_ID__c = Main_Salesrep;
        us.ZVP_Staff_Position__c = position;
        us.ZVP_Active__c = true;
        us.ZVP_Termination_Date__c = end_date;
        try {
            update us;
            ret_message = 'Success: User Staff ' + staff_id + ' Updated.';
            if ( us.ZVP_User__c != null){
                User userRecord = [Select Id, Name, ZVP_Tax_Id2__c from User where id = :us.ZVP_User__c Limit 1];
                // Update the Tax Id 2 If not Matched
                if ( userRecord.id != null && userRecord.ZVP_Tax_Id2__c != fake_ssn ){ // Update User Tax Id 2 
                    userRecord.ZVP_Tax_Id2__c = fake_ssn;
                    try {
                        update userRecord;
                    
                    } catch (Exception e) {
                        ret_message = 'Error: User Record: ' + staff_id + ' Tax Id Update Failed.' + e.getMessage();
                        Return ret_message;
                    }
                }
            }   // User Staff Linked to User
        } catch (Exception e) {
            ret_message = 'Error: User Staff ' + staff_id + ' Update Failed.' + e.getMessage();
        }
        
        system.debug(ret_message);
        return ret_message;
    }

    // Find the User with same Last Name     

    User CurrUser = Util.getUserbyId(UserInfo.getUserId() ) ;

    user u = new User();
    for( User ut: Util.lstUser  ) {
        if ( ut.Name.toUpperCase() == name1 ) {
            u = ut;
            system.debug('User Found:' + ut);
            emailbody = emailbody + '\n' + 'User Found with Full Name ' + name1 + ' ' + u.id;
            break;
        }  // User Found  
    }  // For all User Records


    
    // Update the Tax Id 2 If not Matched
    if ( u.id != null && u.ZVP_Tax_Id2__c != fake_ssn ){ // Update User Tax Id 2 
        u.ZVP_Tax_Id2__c = fake_ssn;
        try {
            update u;
           // ret_message = 'Success: User Staff ' + staff_id + ' Tax Id Updated.';
        } catch (Exception e) {
            ret_message = 'Error: User Staff ' + staff_id + ' Tax Id Update Failed.' + e.getMessage();
            Return ret_message;
        }
    }
    
    // Create New Inactive User if Not found as Skelton    
    if (u.id == null) {
    system.debug('Create New User For :' + name1);
    name1 = Util.properFormat(name1);
    // Find the Template User Based on VPO Position      
    string template_alias;
    if  ( VPO_Staff_Position == 'M' || VPO_Staff_Position == 'OM')
        template_alias = 'VManage$';
    else if ( VPO_Staff_Position == 'O')
        template_alias = 'VOwner$';
    else
        template_alias = 'VRep$';

    u = [Select  u.Username,  u.UserType, u.UserRoleId, u.User_License_Type__c, u.UserPreferencesTaskRemindersCheckboxDefault,ZVP_Tax_Id2__c,
                    u.UserPreferencesSortFeedByComment, u.UserPreferencesShowWorkPhoneToGuestUsers, 
                    u.UserPreferencesShowWorkPhoneToExternalUsers, u.UserPreferencesShowTitleToGuestUsers, 
                    u.UserPreferencesShowTitleToExternalUsers, u.UserPreferencesShowStreetAddressToGuestUsers, u.UserPreferencesShowStreetAddressToExternalUsers, u.UserPreferencesShowStateToGuestUsers, u.UserPreferencesShowStateToExternalUsers, u.UserPreferencesShowProfilePicToGuestUsers, u.UserPreferencesShowPostalCodeToGuestUsers, u.UserPreferencesShowPostalCodeToExternalUsers, u.UserPreferencesShowMobilePhoneToGuestUsers, u.UserPreferencesShowMobilePhoneToExternalUsers, u.UserPreferencesShowManagerToGuestUsers, u.UserPreferencesShowManagerToExternalUsers, u.UserPreferencesShowFaxToGuestUsers, u.UserPreferencesShowFaxToExternalUsers, u.UserPreferencesShowEmailToGuestUsers, u.UserPreferencesShowEmailToExternalUsers, u.UserPreferencesShowCountryToGuestUsers, u.UserPreferencesShowCountryToExternalUsers, u.UserPreferencesShowCityToGuestUsers, u.UserPreferencesShowCityToExternalUsers, u.UserPreferencesReminderSoundOff, u.UserPreferencesPreviewLightning, u.UserPreferencesPathAssistantCollapsed, u.UserPreferencesLightningExperiencePreferred, u.UserPreferencesHideSfxWelcomeMat, u.UserPreferencesHideSecondChatterOnboardingSplash, u.UserPreferencesHideLightningMigrationModal, u.UserPreferencesHideEndUserOnboardingAssistantModal, u.UserPreferencesHideChatterOnboardingSplash, u.UserPreferencesHideCSNGetChatterMobileTask, u.UserPreferencesHideCSNDesktopTask, u.UserPreferencesEventRemindersCheckboxDefault, u.UserPreferencesEnableAutoSubForFeeds, u.UserPreferencesDisableSharePostEmail, u.UserPreferencesDisableProfilePostEmail, u.UserPreferencesDisableMessageEmail, u.UserPreferencesDisableMentionsPostEmail, u.UserPreferencesDisableLikeEmail, u.UserPreferencesDisableLaterCommentEmail, u.UserPreferencesDisableFollowersEmail, u.UserPreferencesDisableFileShareNotificationsForApi, u.UserPreferencesDisableEndorsementEmail, u.UserPreferencesDisableChangeCommentEmail, u.UserPreferencesDisableBookmarkEmail, u.UserPreferencesDisableAllFeedsEmail, u.UserPreferencesDisProfPostCommentEmail, u.UserPreferencesDisMentionsCommentEmail, u.UserPreferencesDisCommentAfterLikeEmail, u.UserPreferencesContentNoEmail, u.UserPreferencesContentEmailAsAndWhen, u.UserPreferencesCacheDiagnostics, u.UserPreferencesApexPagesDeveloperMode, u.UserPreferencesActivityRemindersPopup, u.UserPermissionsSupportUser, u.UserPermissionsSFContentUser, u.UserPermissionsOfflineUser, u.UserPermissionsMobileUser, u.UserPermissionsMarketingUser, u.UserPermissionsKnowledgeUser, u.UserPermissionsInteractionUser, u.UserPermissionsChatterAnswersUser, u.UserPermissionsCallCenterAutoLogin, u.UserPermissionsAvantgoUser, u.Title, u.TimeZoneSidKey, u.SystemModstamp, u.Street, u.StayInTouchSubject, u.StayInTouchSignature, u.StayInTouchNote, u.State, u.Signature, u.SenderName, u.SenderEmail, u.ReceivesInfoEmails, u.ReceivesAdminInfoEmails, u.ProfileId, u.PostalCode, u.PortalRole, u.Phone, u.OfflineTrialExpirationDate, u.OfflinePdaTrialExpirationDate, u.Name, u.MobilePhone, u.ManagerId, u.Longitude, u.LocaleSidKey, u.Latitude, u.LastName,  u.LanguageLocaleKey, u.IsPortalEnabled, u.IsActive, u.Id,  u.ForecastEnabled, u.FirstName, u.FederationIdentifier, u.Fax, u.Extension, u.EmployeeNumber, u.EmailPreferencesStayInTouchReminder, u.EmailPreferencesAutoBccStayInTouch, u.EmailPreferencesAutoBcc, u.EmailEncodingKey, u.Email, u.Division, u.DigestFrequency, u.Department, u.DelegatedApproverId, u.DefaultGroupNotificationFrequency, u.DefaultCurrencyIsoCode, u.CurrencyIsoCode, u.Country, u.ContactId, u.CompanyName, u.CommunityNickname, u.City, u.CallCenterId,  u.Alias, u.AccountId, u.AboutMe 
                    From User u
            where alias = :template_alias Limit 1 ];

    u.id = null;
    u.firstname = name1;


    for(String st: name1.split(' '))
    {
        System.debug('===Name Parts==='+st);
        u.LastName = st;    // Last Word will be Last Name
    }

    u.firstname = u.firstname.replace(u.LastName,'');    // Remove Last Name from Full
    string boxname = UserInfo.getUserName().substringAfterLast('.').replace('com','');
    /*
    if ( fran.ZVP_Acct_Sales_Org_571__c ){  // Clipper Follow First.Last Name Convention
        u.username = u.firstname + '.' + u.LastName + '@clippermagazine.com' ;
    }
    else {  // Valpak   First_Last Name Convention
        u.username = u.firstname + '_' + u.LastName + '@valpak.com' ;
    }
    */
    // For Non-Owned Market Reps always maintains @valpak.com by Admin
    // system defaults all New Users with @valpakclipp.com 
    u.username = u.firstname + '.' + u.LastName + '@valpakclipp.com' ;  
    

    if ( boxname <> ''){
        u.username = u.username + '.' + boxname;        // Only Sandbox Add . with Sandbox Name
    }
    // UserInfo.getUserName().substringAfterLast('.').replace('com','') ; // Add Sandbox Name
    u.username = u.username.deleteWhitespace();
    u.email = u.username;
    u.FederationIdentifier = u.username.toLowerCase();
    u.email = u.email.toLowerCase();
    u.alias = u.firstname.left(1) + u.LastName.left(7);  // Total 8 Char;
    u.alias = u.alias.deleteWhitespace();
    u.alias = u.alias.toUpperCase();

    // Find the Unique Alias Name , so Save will not raise Error
    Integer do_index = 0;
    Integer user_alis_found = 0;
    do {
        System.debug('Do Index:' + do_index + 'Alis:' + u.alias);
        user_alis_found = 0;
        for( User ut: Util.lstUser  ) {
            if ( ut.alias.toUpperCase() == u.alias ) {
                user_alis_found = 1;
                break;
            }
    }  // For all Users

    if ( user_alis_found == 0) break;  // No Other User w/ same Alias , so exit loop

        u.alias = u.alias.left(7) + do_index.format();    // Add number as 8th char
        u.alias = u.alias.deleteWhitespace();
        do_index++;
    } while (do_index < 10);      

    //u.FederationIdentifier = u.alias.toLowerCase();
    //u.FederationIdentifier = null;    // No Value

    u.CommunityNickname = u.firstname.deleteWhitespace() + '_' +
    u.LastName.deleteWhitespace();
    u.CommunityNickname = u.CommunityNickname.deleteWhitespace();
    u.isActive = false;        // Set to false, so can be activated later

    u.CompanyName = fran.name;
    u.street = fran.BillingStreet;
    u.city = fran.BillingCity;
    u.state = fran.BillingState;
    u.country = fran.BillingCountry;
    u.postalcode = fran.BillingPostalCode;
    u.phone = fran.phone;
    u.fax = fran.fax;

    u.VPO_All_Staff_Ids__c = staff_id + ',';    // User Summary Staff ID for 1st one
    u.ZVP_Tax_Id2__c = fake_ssn;
    system.debug('new user Before Insert:' + u);

    try {
    insert u;
    }
    catch(dmlexception e){
        ret_message = 'User Staff:' + staff_id + ' Fail to Creat Skelton User Record.' + e.getMessage() ;
        system.debug('Error User:' + ret_message);

        emailbody = emailbody + '\n' + ret_message;
        send_email(emailbody, staff_id);
    //Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });

        return ret_message;  
    }

    system.debug('new user After Insert:' + u);
    emailbody = emailbody + '\n' + 'New user Created ' + name1 + ' ' + u.id;
    } // Create New User
   

    system.debug('User type:' + u.User_License_Type__c);
    if ( u.User_License_Type__c == 'Salesforce'   ) {  // Only Sales Force Licence type users, Allow to Take any Records
    Store_UserStaff(u.id, staff_id, franchise_id, Main_Salesrep,  position ) ;    // Call Create user Staff in Future call
    ret_message = 'Success: User Staff: ' + staff_id + ' Create Future method called.';
    }
    else {
    Store_UserStaff(null, staff_id, franchise_id, Main_Salesrep,  position ) ;    //  Create user Staff w/o User
    ret_message = 'Success: User Staff: ' + staff_id + ' Create Future method called w/o User.';
    }

    return ret_message;
}  // Active Methods


//************************************  INACTIVE STAFFF     *******************************//    
global static string Inactive_Franchise_Staff_Interface(string staff_id, string  status, 
                    string  franchise_id, string name1,string Main_Salesrep,String Position, Date end_date, String fake_ssn)
{  
    Integer noof_other_userStaff = 0;
    string ret_message = 'Success: Start Inactivating...No Action Required'; 
    User myUser  = Util.getUserbyId (UserInfo.getUserId());
    user u = new user();                                                     
    // Remove Trailing 2 Zeros from SAP input because User staff Did not have Leading zeros      
    staff_id = staff_id.substring(2,10);   // 2-10 positions 8 chars
    system.debug('Record:' + staff_id + status + name1);

    // Find the User Staff record for the input Staff ID and Franchise    
   // ZVP_UserStaff__c us = Util.mapUserStaffByKey(staff_id);
   ZVP_UserStaff__c us = new ZVP_UserStaff__c();
   List<ZVP_UserStaff__c> lstus = [select Id, Name,  ZVP_User__c, ZVP_User__r.Name,
    ZVP_Account__c, ZVP_Account__r.AccountNumber,
    ZVP_Account__r.ZVP_Franchise_Default_Owner__c,
    ZVP_Active__c, ZVP_Primary_ID__c, ZVP_Staff_Position__c
    from ZVP_UserStaff__c Where Name = :staff_id];
    system.debug('User Staff :' + us);
    if (lstus.size() > 0) {        // User Staff Record Found
        us = lstus[0];
    }
    if (us != null) {       //  User Staff Record Found

        u = Util.getUserbyId(us.ZVP_User__c );
        system.debug('User Staff  User:' + u);
        // Inactivate the User Staff Record , If Found
        us.ZVP_Primary_ID__c = Main_Salesrep;
        us.ZVP_Active__c = false;    // Inactivate the User Staff Record
        us.ZVP_Termination_Date__c = end_date;
        us.ZVP_Staff_Position__c = Position;

        try {
            update us;
            ret_message = 'Success: User Staff ' + staff_id + ' Inactivated.';
        } catch (Exception e) {
            ret_message = 'Error: User Staff ' + staff_id + ' Inactive Faield.' + e.getMessage();
            return ret_message;
        }
        
    }
    else {
        system.debug('All Users:' + Util.lstUser);
        for( User ut: Util.lstUser  ) {
            if ( ut.Name.toUpperCase() == name1 ) {
                u = ut;
                break;
            }  // User Found	
        }	// For all User Records
    }

    if ( u == null) { // No User Master Found so Return
        system.debug('No User Record ...');
        ret_message = 'Success: No User Staff Found' + staff_id ;
        return ret_message;
    }

    // Find any Other Active User Staff Records for this User, if any skip freeze Process 
    // One User Staff Record is Just now inactivated, so check more than 1 Active User Staff
    // Null User Staff for Chatter free Users, becuase Chatter Free Users can't load in User Staff Table 
    Map<Id,ZVP_UserStaff__c> us2 = Util.mapUserFranchisesByUser(u.id);
    if ( us2 != null && us2.size() > 1 ){
        system.debug('Multiple User Staff Found' + us2);    
        return ret_message; // No Further Action Required
    }



    // Find the User Login and Set to Freeze when no other User Staff

    if (u.IsActive == false){   
        ret_message = 'Success: User Already Inactive, no Freeze Required' + staff_id ;
        return ret_message;
    }

    userlogin ul = [select ul.IsFrozen , ul.UserId  from userlogin ul
    where ul.UserId = :u.id ];
    ul.IsFrozen = true;
    try {
        update ul; 
        ret_message = 'Success: ' + ret_message + ' User ' + u.name + ' Freezed.';
    } catch (Exception e) {
        ret_message = 'Error: ' + ret_message + ' User ' + u.name + ' Freeze Failed.' + e.getMessage();
    }

    system.debug('User Freeze' + ret_message);

    Valpak__c  vpConfig;
    vpConfig = Valpak__c.getOrgDefaults() ;  

// Create a new single email message  to Default Owner of the Franchise and CC to Admin


    Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

    string toEmail ;
    string ccEmail = (String) vpConfig.get (Valpak__c.Freeze_Email_cc__c);


    //  if ( awl.size() > 0)           // Default Owner Found
    if ( Util.getFranbyExtId(franchise_id).ZVP_Franchise_Default_Owner__c != null )
    toEmail = [Select u.Email from user u where 
    id = :Util.getFranbyExtId(franchise_id).ZVP_Franchise_Default_Owner__c
    Limit 1].Email;
    else
    toEmail = ccEmail;


    String[] toAddresses = new String[] {toEmail}; 
    String[] ccAddresses = new String[] {ccEmail};


    // Assign the addresses for the To and CC lists to the mail object.  

    mail.setToAddresses(toAddresses);
    mail.setCcAddresses(ccAddresses);
    mail.setReplyTo('salesforcecrm@valpak.com');
    mail.setSenderDisplayName('Valpak Salesforce CRM');
    mail.setSubject(u.name + ' has been frozen');
    mail.setBccSender(false);
    mail.setUseSignature(false);
    string emailbody;
    emailbody = u.name + ' is frozen and can no longer access Salesforce. ' + 
    'In Salesforce, complete a new Access Request form (https://valpak.lightning.force.com/lightning/o/ZVP_Access_Request__c/list?filterName=Recent) ' +
    'to deactivate this user and avoid continued license charges. ' +
    'DO NOT reply to this message. Contact fast@valpak.com if you need assistance.';

    mail.setPlainTextBody(emailbody);
    mail.setHtmlBody(emailbody);

    Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });

    return ret_message;     
}    // Inactive Methods

//-------------------------------------------------------------------------------------------//

@future (callout=true)
public static void send_email(String body, string  staff_id ) {
//  Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();   
//   mail = (Messaging.SingleEmailMessage) JSON.deserialize(jsonMail, Messaging.SingleEmailMessage.class);
// Send Single Email to Admin Group about new User and/or Staff Id
    Valpak__c  vpConfig;
    vpConfig = Valpak__c.getOrgDefaults() ;  

    Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();   
    String[] toAddresses = new String[] {(String) vpConfig.get (Valpak__c.SalesforceCRM_Email__c)}; 
    mail.setToAddresses(toAddresses);
    mail.setReplyTo('salesforcecrm@valpak.com');
    mail.setSenderDisplayName('Valpak Salesforce CRM');
    mail.setSubject('SAP->SF User Staff Record: '
    + staff_id );

    string emailbody;
    mail.setPlainTextBody(body); 


    Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
}

//-------------------------------------------------------------------------------------------//

@future (callout=true)
public static void Store_UserStaff(Id uid, string staff_id, string  franchise_id,
    String Main_Salesrep, String Position ) {
    string ret_message;



    // Create New User Staff Entry with Active Record
    ZVP_UserStaff__c us_new = new ZVP_UserStaff__c();
    us_new.Name = staff_id;
    us_new.ZVP_Account__c = Util.getFranbyExtId(franchise_id).id;
    us_new.ZVP_User__c = uid;
    us_new.ZVP_Primary_ID__c = Main_Salesrep;
    us_new.ZVP_Active__c = true;    // Always Create Active Record
    us_new.ZVP_Staff_Position__c = Position;
    system.debug('Create New User Staff:' + us_new);

    try {
    upsert us_new;
    }
    catch(dmlexception e){

    Valpak__c  vpConfig;
    vpConfig = Valpak__c.getOrgDefaults() ;

    util.sendMail((String) vpConfig.get (Valpak__c.SalesforceCRM_Email__c),
    'SAP->SF User Staff Record: ' + staff_id,
    'SAP->SF User Staff Interface Staff Id is Activated: ' + staff_id +
    '\n' +
    'User Staff:' + staff_id + ' Fail to Create User Statff Record.' + e.getMessage() );
    }


}    // Create User Staff Future Class

//-------------------------------------------------------------------------------------------//


}