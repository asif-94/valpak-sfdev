//------------------------------------------------------------------------------
/*                          Class Document
1. Change Leads and Contacts Primary Contact From Franchsie Account-Primary Contact Field
*/

/*                          Class History
SP132 - Create New Invoke Class to Call From PB when primary Contact Change on Franchise Account
*/

//------------------------------------------------------------------------------
global  with sharing class PrimaryContactChange implements Database.batchable<sObject>,  Database.Stateful {
    
global String strObject;
global Id   Franchise_Account_id;
global id   newPrimaryContactId;
    
@InvocableMethod(label='Primary Contact Change Update Related' 
                 description='Updated Releated Leads,Contacts when Franchise Primary Contact Change ')
  public static void MapExpressDocRequestLead(List<ID> ids) {
    
    for(Account a: [Select Id, Name, ZVP_Primary_Contact__c  from Account 
                        where id in :ids
                            and Type = 'Franchise' ]    ) {
                                
    //  call_ChangeLeads_PrimaryContact(a.id, a.ZVP_Primary_Contact__c);
        
    //  call_ChangeContacts_PrimaryContact(a.id, a.ZVP_Primary_Contact__c);
    
// Call batch Job for Leads to Process  
        PrimaryContactChange bl = new PrimaryContactChange('Lead', a.id, a.ZVP_Primary_Contact__c ); 
        database.executeBatch(bl, 500 ); 
// Call batch Job for Contacts to Process
        PrimaryContactChange bc = new PrimaryContactChange('Contact', a.id, a.ZVP_Primary_Contact__c ); 
        database.executeBatch(bc, 500 ); 
        
        
    }   // List of IDs
    
  }     // Invoke method    
 /*
//---------------------------------------------------------------------
@future (callout=true)
 public static void call_ChangeLeads_PrimaryContact(ID Franid , ID newPrimaryContId) {
Integer noof_recs = 0;
    do {
    List<Lead> leads = [SELECT Id, ZVP_Primary_Contact__c
                 FROM Lead WHERE ZVP_Franchise__c = :franid
                        and IsConverted = false
                        and ZVP_Primary_Contact__c <> :newPrimaryContId
                        Limit 5000];
    for (Lead l : leads) {
        l.ZVP_Primary_Contact__c = newPrimaryContId;
    }       // For all Leads
    noof_recs = leads.size();
    if ( noof_recs> 0 )  update leads;
    
    } while (noof_recs > 0);
}       // End of Leads Update
 
//---------------------------------------------------------------------
@future (callout=true)
 public static void call_ChangeContacts_PrimaryContact(ID Franid , ID newPrimaryContId) {
Integer noof_recs = 0;
    do {
    List<Contact> conts = [SELECT Id, ZVP_Primary_Contact__c
                 FROM Contact WHERE Account.ZVP_Franchise__c = :franid
                                and ZVP_Primary_Contact__c <> :newPrimaryContId
                                Limit 5000 ];
    for (Contact c : conts) {
        c.ZVP_Primary_Contact__c = newPrimaryContId;
    }       // For all Leads
    noof_recs = conts.size();
    if (noof_recs > 0 )  update conts;
    } while (noof_recs > 0);
}       // End of Leads Update
 */
//---------------------------------------------------------------------
 
  public PrimaryContactChange(String strObj, Id franId, Id primcontid ) {
        strObject = strObj;
        Franchise_Account_id = franid;
        newPrimaryContactId = primcontid;
        system.debug('Batch Params:' + strObj + franid + primcontid);
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        String query;
        system.debug('Start Params:' + strObject + Franchise_Account_id + newPrimaryContactId);
        if ( strObject == 'Lead')
        query = 'SELECT Id, ZVP_Primary_Contact__c ' +
                ' FROM Lead WHERE ZVP_Franchise__c = \'' +
                 Franchise_Account_id + '\'' +
                 ' and IsConverted = false' ;
        else
         query = 'SELECT Id, ZVP_Primary_Contact__c ' +
                ' FROM Contact WHERE Account.ZVP_Franchise__c =\'' +
                 Franchise_Account_id + '\'' ;
                        
        system.debug('Query:' + query);     
                        
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<sObject> scope) {
        system.debug('Object:' + strObject);
        system.debug('New Primart Cont:'+ newPrimaryContactId );
// Process Leads        
          if (strObject == 'Lead') {
           List<Lead> leads = ( List<Lead>) scope;
            for (Lead l : leads) {
                l.ZVP_Primary_Contact__c = newPrimaryContactId;
            }       // For all Leads

            if (leads.size() > 0 )  update leads;
          }
// Process Contacts          
          if (strObject == 'Contact') {
           List<Contact> conts = ( List<Contact>) scope;
            for (Contact c : conts) {
                c.ZVP_Primary_Contact__c = newPrimaryContactId;
            }       // For all Leads

            if (conts.size() > 0 )  update conts;
          }
    }   

    global void finish(Database.BatchableContext BC) {
    }
  
}       // Class