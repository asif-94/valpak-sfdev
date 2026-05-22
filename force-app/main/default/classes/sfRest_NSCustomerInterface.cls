@RestResource(urlMapping='/NSCustomerInterface/*')
global with sharing class sfRest_NSCustomerInterface {


    @HttpGet
    global static myNSCustomerData getNSCustomerData(){


        Datetime current_datetime = datetime.now(); // Keep Cuurent Time

        // Get the Valpak Custom Settings and Read Org Defaults
        Valpak__c vpConfig;
        vpConfig = Valpak__c.getOrgDefaults();
        Datetime intf_st_Datetime = (DateTime) vpConfig.get(Valpak__c.NS_Account_Interface_Start_Date__c);
        system.debug(intf_st_Datetime);


        myNSCustomerData myCustResults = new myNSCustomerData();

        myCustResults.current_datetime = current_datetime;
        myCustResults.Intf_Start_datetime = intf_st_Datetime;

        // Read all NS User Staff Data
        Map<Id, ZVP_UserStaff__c> mapUserStf = new map<ID, ZVP_UserStaff__c> ();
        for (ZVP_UserStaff__c u :[Select u.ZVP_User__c, u.Name From ZVP_UserStaff__c u
             where u.ZVP_Account__r.ZVP_External_ID__c = '0000003061'
             and u.ZVP_Active__c = true])
        mapUserStf.put(u.ZVP_User__c, u);


        // Find the List of Account IDs that are Changed or Othe Relations changed
        Set<Id> Ids = new Set<Id> { };
        for (Account acct :[Select Id From Account a
                Where a.LastModifiedDate >= :intf_st_Datetime Limit 1000]) {
            Ids.add(acct.id);
        } // Acct Hdr

        for (AccountPartner acctp :[Select ap.AccountFromId From AccountPartner ap
                Where ap.LastModifiedDate >= :intf_st_Datetime Limit 1000]) {
            Ids.add(acctp.AccountFromId);
        } // Partner Relations

        for (AccountTeamMember acctt :[Select AccountId From AccountTeamMember at
                Where at.LastModifiedDate >= :intf_st_Datetime]) {
            Ids.add(acctt.AccountId);
        } // Acc Team 

    // Now Read all the Account Details for Ids and Other Details
        List<Account> accts = [Select Id, type, Name, Description, ZVP_External_ID__c,
                                AccountNumber, ZVP_Email__c, Website, Phone, Fax,
                                BillingStreet, BillingCity, BillingState, BillingPostalCode,
                                BillingCountry, a.ZVP_Acct_Search_Term__c,
                                a.ZVP_Block_Reason__c,
                                a.ZVP_Acct_Sales_Org_470__c, a.ZVP_Acct_Sales_Org_480__c,
                                a.ZVP_Acct_Sales_District__c, ZVP_Acct_Sales_Group__c
                                From Account a
                                Where a.id in :Ids
                                and a.type in('Sold-to Party',
                                    'End Advertiser') Limit 1000];

        List<AccountTeamMember> acctsTeam = [Select at.UserId,
                                                at.TeamMemberRole, at.Id,
                                                at.AccountId, at.Account.ZVP_External_ID__c
                        From AccountTeamMember at
                        Where at.AccountId in :Ids
                        and at.Account.type in('Sold-to Party', 'End Advertiser')
                        and at.TeamMemberRole in('Account Executive', 'Account Manager')];

        List<AccountPartner> acctsPartners = [Select ap.Role, ap.Id,
                        ap.AccountTo.ZVP_External_ID__c, ap.AccountToId,
                        ap.AccountFrom.ZVP_External_ID__c, ap.AccountFromId
                    From AccountPartner ap
                    Where ap.AccountFromId in :Ids
                    and ap.AccountFrom.type in('Sold-to Party','End Advertiser')
                    and ap.role in('NS End Advertiser')
                    and ap.OpportunityId = null];

        for (Account a : accts) {
            myCustResults.nsAccts.add(new NSAcctHdr(a));
        } // Accts                      

        for (AccountTeamMember at : acctsTeam) {
            ZVP_UserStaff__c us = mapUserStf.get(at.Userid);
            if (us != null)
            myCustResults.nsAcctsTeam.add(new NSAcctTeam(at, us.Name));
        } // Accts Team


        for (AccountPartner ap : acctsPartners) {
            myCustResults.nsAcctPartners.add(new NSAcctPartners(ap));
        } // Accts Partners


        
        myCustResults.NumResults = myCustResults.nsAccts.size();

        // Update the Current Time to Settings to Keep Track Last Load
        vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
        vpConfig.NS_Account_Interface_Start_Date__c = current_datetime;
        upsert vpConfig;


        return myCustResults;

    }

 // Define the Web Service Return Struure with List
 global class myNSCustomerData {
        
    Public integer NumResults;
        Public boolean Error;
        Public string ErrorMessage;

        Public Datetime current_datetime;
        Public Datetime Intf_Start_datetime;
        Public List<NSAcctHdr> nsAccts;
        Public List<NSAcctTeam> nsAcctsTeam;
        Public List<NSAcctPartners> nsAcctPartners;

        public myNSCustomerData(){
            NumResults = 0;
            Error = false;
            ErrorMessage = '';
            current_datetime = datetime.now();
            Intf_Start_datetime = null;
            nsAccts = new list<NSAcctHdr> ();
            nsAcctsTeam = new List<NSAcctTeam> ();
            nsAcctPartners = new List<NSAcctPartners> ();            
        }

    } // myNSCustomerData

    global class NSAcctHdr {
        Public Id AccountId;
        Public String Account_Type;
        Public String Name;
        //Public    string  Description ;
        Public string External_ID;
        Public string AccountNumber;
        Public string Email;
        Public string Website;
        Public string Phone;
        Public string Fax;
        Public string BillingStreet;
        Public string BillingCity;
        Public string BillingState;
        Public string BillingPostalCode;
        Public string BillingCountry;
        Public string SearchTerm;
        Public string BlockingReason;
        Public boolean Sales_org_470;
        Public boolean Sales_org_480;
        Public string Sales_district;
        Public string Sales_group;
    
        

        public NSAcctHdr(Account a) {
            this.AccountId = a.id;
            this.Account_Type = a.type;
            this.Name = a.name;
            //this.Description = a.Description;  
            this.External_ID = a.ZVP_External_ID__c;
            this.AccountNumber = a.AccountNumber;
            this.Email = a.ZVP_Email__c;
            this.Website = a.Website;
            this.Phone = a.Phone;
            this.Fax = a.Fax;
            this.BillingStreet = a.BillingStreet;
            this.BillingCity = a.BillingCity;
            this.BillingState = a.BillingState;
            this.BillingPostalCode = a.BillingPostalCode;
            this.BillingCountry = a.BillingCountry;
            this.SearchTerm = a.ZVP_Acct_Search_Term__c;
            this.BlockingReason = a.ZVP_Block_Reason__c;
            this.Sales_org_470 = a.ZVP_Acct_Sales_Org_470__c;
            this.Sales_org_480 = a.ZVP_Acct_Sales_Org_480__c;
            this.Sales_district = a.ZVP_Acct_Sales_District__c;
            this.Sales_group = a.ZVP_Acct_Sales_Group__c;
    }
    }
    global class NSAcctTeam {
        Public Id Id;
        Public Id AccountId;
        Public String TeamMemberRole;
        Public string StaffId;
        Public string Account_External_ID;
        //  private NSAcctTeam() {  }      
        public NSAcctTeam(AccountTeamMember at, String Staff) {
            this.id = at.id;
            this.AccountId = at.AccountId;
            this.TeamMemberRole = at.TeamMemberRole;
            this.StaffId = Staff;
            this.Account_External_ID = at.Account.ZVP_External_ID__c;
        }
    } // NSAcctTeam


    global class NSAcctPartners {
        Public Id Id;
        Public Id AccountId;
        Public String Role;
        Public string Partner_External_ID;
        Public string Account_External_ID;
        //  private NSAcctPartners() {  }      
        public NSAcctPartners(AccountPartner ap) {
            this.id = ap.id;
            this.AccountId = ap.AccountFromId;
            this.Role = ap.Role;
            this.Partner_External_ID = ap.AccountTo.ZVP_External_ID__c;
            this.Account_External_ID = ap.AccountFrom.ZVP_External_ID__c;
        }
    } // NSAcctPartners
 

}