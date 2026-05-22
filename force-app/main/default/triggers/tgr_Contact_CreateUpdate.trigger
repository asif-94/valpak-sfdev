trigger tgr_Contact_CreateUpdate on Contact(before insert, before update) {
    //------------------------------------------------------------------------------
    /*                          Trigger Document
      1. Change Country from United States of America to USA    
      2. Change First Name, Last to Proper Format  for SFINT Users so Intf Works
      3. Upon Change of Email Uncheck Email Opt-out if Checked 
      4. Find Corresponding Lead with Email Match and Fill Contact Form Counter from Lead 
      and Set Lead Deletion Flag
      5. Insert the email address from the Client Account only upon create Client from VPO
    */
    /*                          Trigger History
      8/25/14 - Change Country from United States of America to USA  
      3/23/15 - Change First name and Last name to Proper Format 
      7/1/15  - Upon Change of Email Uncheck Email Opt-out if Checked 
      SP98  - Set Contact Form Counter Value form Lead Form Counter based on Email Match
      SP99 - Insert the email address from the Client Account only upon create Client from VPO
                This code is moved from Workflow to Trigger so Other Trigger Code uses Contact Email
      SP100 - SOQL Query Fix to Read Leads by Email Address - Interface Error Fix
      SP105 - Bug Fix on Multiple Contacts with Same Email Address with Upsert fail
    */
    //------------------------------------------------------------------------------


    //Profile uProfile = [select Name from profile where id = :userinfo.getProfileId()];

    //system.debug(uProfile.Name);

    ID Valid_FRLead_Record_Typeid = Util.getRecordType('ZVP_Franchise_Lead');

// Find the Corresponding Emails for the Contacts that are Already Synced
// Find Account Information of the Contacts
    List<Lead> updLead = new List<Lead> ();
    List<Lead> lstLead = new List<Lead> ();
    Set<String> emstr = new Set<String> ();
    Set<id> AcctIds = new Set<id> ();
    Set<id> FranIds = new Set<id> ();
    Map<id, Account> AcctMap = new Map<id, Account>();
// Read Required Data up on Insert Trigger
    if (system.Trigger.isInsert ) {

    for (Contact Con : Trigger.new)
        AcctIds.add(Con.AccountId);

    for ( Account a : [ Select Id, Name, type, 
                    ZVP_Email__c,  ZVP_Franchise__c
                 From Account Where Id in :AcctIds] ) {
        AcctMap.put( a.id, a );         // Add to Account map
        if ( a.ZVP_Franchise__c != null )
            FranIds.add( a.ZVP_Franchise__c);

    }       // For Contact Accounts 

//------------------------------------------------------------------------------
//  5. Insert the email address from the Client Account only upon create Client from VPO
    for (Contact Con : Trigger.new) {
     if (system.Trigger.isInsert &&
         Con.ZVP_External_ID__c != null && 
         ( Con.ZVP_External_ID__c.left(2) == '13' || 
           Con.ZVP_External_ID__c.left(2) == '14' ) &&
        Util.isBlank(Con.Email) )  {
        Account a = AcctMap.get(Con.AccountId);
        if (a == null ) continue;
        if (a.ZVP_Email__c != null &&
            a.type == 'Client' )        
            Con.Email = a.ZVP_Email__c;         // Assign Account Email to Contact Email
     }
    }   // All Contacts
    
//------------------------------------------------------------------------------
    
// Read all the Required Leads macthes to the Contact Email Address, If any
    for (Contact Con : Trigger.new) {
        if (system.Trigger.isInsert && Con.Email != '' && Con.Email != null)
        emstr.add(Con.Email);
    }   // Trigger New 
    if (emstr != null && emstr.size() > 0 ){
     lstLead = [select id, Company, ZVP_Franchise__c, Email, LeadSource , 
               ZVP_Form_Success_Counter__c, ZVP_Flag_for_Deletion__c
               from Lead
               where ZVP_Franchise__c != null 
               and ZVP_Franchise__c in :FranIds
               and email != null 
               and email in :emstr
               and isconverted = FALSE
               and RecordTypeid = :Valid_FRLead_Record_Typeid
               and pi__created_date__c != null
               and ZVP_Flag_for_Deletion__c = FALSE 
               order by pi__created_date__c DESC Limit 200];
     }

    }       // Insert 
//------------------------------------------------------------------------------
// Main Trigger Code to Do the required Changes
    for (Contact Con : Trigger.new) {

        // 1. Country Name Contains United States then change to USA
        Con.MailingCountry = Util.Convert_Country_to_Formated(Con.MailingCountry);

        //2. Change First Name, Last to Proper Format  for SFINT Users so Intf Works    
       // if (uProfile.Name == '0001a - Valpak Integration') {
           if ( userinfo.getName() == 'SFINT'){
            con.FirstName = util.properFormat(con.FirstName);
            con.LastName = util.properFormat(con.LastName);
        } // SFINT user Only

        //3. Upon Change of Email Uncheck Email Opt-out if Checked 

        if (system.Trigger.isUpdate &&
            Con.Email != '' &&
            Con.pi__url__c != '' &&
            Con.Email != trigger.oldMap.get(Con.id).Email &&
            Con.HasOptedOutOfEmail == true) {
            Con.HasOptedOutOfEmail = false;
        }


        //4. Upon Create Set Contact Form Counter with Lead Form Counter based on Email Match

        if (system.Trigger.isInsert && Con.Email != '') {
            Account act = AcctMap.get(Con.AccountId);
            for (Lead l : lstLead) {
                if (l.Email == con.Email && 
                    l.ZVP_Franchise__c == act.ZVP_Franchise__c &&
                    l.ZVP_Flag_for_Deletion__c == false ) {
                    con.ZVP_Form_Success_Counter__c = l.ZVP_Form_Success_Counter__c;
                    con.LeadSource = l.LeadSource;
                    l.ZVP_Flag_for_Deletion__c = TRUE;
                    updLead.add(l);
                    break;
                } // Same Franchise Lead & Email
            } // All Leads 


        } // Create 


    } // For loop
    //------------------------------------------------------------------------------

    System.debug('Upd Leads : ' + updLead );

    if (updLead.size() > 0) update updLead;

} // Trigger
//------------------------------------------------------------------------------