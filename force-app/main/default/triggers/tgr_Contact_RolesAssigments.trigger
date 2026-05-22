trigger tgr_Contact_RolesAssigments on Contact (after insert) {

list<AccountContactRole> lst_AccConRoles = new list<AccountContactRole>();

    Contact[] cons;
    Contact tmp_contact;
    cons = Trigger.new;
 // get list of accounts
    Set<ID> acctIds = new Set<ID>();
    for (Contact con : cons) {
            acctIds.add(con.AccountId);
    }
    
 Map<ID, Contact> contactsForAccounts = new Map<ID, Contact>([select Id
                                                                ,AccountId
                 from Contact  where AccountId in :acctIds ]);
 Map<ID, Account> acctsInfo = new Map<ID, Account>([select Id ,Name, Type
                 from Account 
                 where Id in :acctIds 
                            and type in ( 'Prospect', 'Client')]);
                                                                 
  for (Account acct : acctsInfo.values()) {
        Set<ID> conIds = new Set<ID>();
        for (Contact con : contactsForAccounts.values()) {
            if (con.AccountId == acct.Id){
                conIds.add(con.Id);
                                tmp_contact = con;  
            }           // Contacts for Account              
        }       // Contacts Loop
        if (conIds.size() == 1) {   // 1st Contact
            AccountContactRole acr = new AccountContactRole(
                                                                    AccountId =  acct.Id,
                                                                    ContactId = tmp_contact.id ,
                                                                    Role = 'Owner',
                                                                            IsPrimary = true );
                lst_AccConRoles.add(acr);
        }           // End of 1st Contact
    }           // For Each Account
 if (lst_AccConRoles.size() > 0) insert lst_AccConRoles;


}               // End of Trigger