/* Created Adi K
SP190 - Create New Trigger to Mainatin Lead Owner Statistics
 */
public without sharing class LeadTriggerHandler extends TriggerHandler {
    //constructors
    public LeadTriggerHandler() {

    }

    //overrides
    protected override void beforeInsert(){
        System.debug('LeadTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);

				//Assign Lead Record Type Based on Lead Source
        fill_lead_record_type(Trigger.New);
        fill_lead_country(Trigger.New);


       // Assign Telemarketing Queue When Create Telemarket Leads with Load   
        assign_telemarketing_queue(Trigger.New);

       // Assign the Franchise Based 4 Digit Franchise ID for Pardot FHP/SEM Leads
        assign_Franchise(Trigger.New);
        assign_Franchise_asper_Staff(Trigger.New);

        // Fill Last Owner Change Date Time as Now Up on Create
        List<Lead> lstLead = (List<Lead>) Trigger.new;
        For ( Lead l: lstLead){
            l.ZVP_Last_Ownership_Changed_Time__c = datetime.now();
        }

        //Update the Franchise ID from Lead Frachise's Account Number
        update_FranId_text_fields(Trigger.New);

        assign_PrimaryNTA(Trigger.New); 

    }

    protected override void beforeUpdate(){
        System.debug('LeadTriggerHandler beforeUpdate() Trigger.old: ' + Trigger.old);
        System.debug('LeadTriggerHandler beforeUpdate() Trigger.new: ' + Trigger.new);

				fill_lead_country(Trigger.New);
        //Assign the Franchise Based on New Owner of the Lead
        assign_Franchise_asper_newOwner(Trigger.newMap, Trigger.oldMap, Trigger.New);
        maintainLeadOwnerChange(Trigger.newMap, Trigger.oldMap, Trigger.New);

        update_FranId_text_fields(Trigger.New);

        //Upon Change of Email Uncheck Email Opt-out if Checked
        Update_Optin_EmailChange(Trigger.newMap, Trigger.oldMap, Trigger.New);

        // Re-Run Lead Assignment Rules
        rerun_Auto_AssignmentRules(Trigger.newMap,Trigger.oldMap, Trigger.new);

        // Assign Primary NTA when Franchise or ZipCode Change
        evaluate_PrimaryNTA(Trigger.newMap, Trigger.oldMap, Trigger.New);

         // Speed to Lead - Handle Lead Owner Changes 
         // Commeneted as per - https://valpakitss.atlassian.net/browse/CRM-63430
       LeadSpeedToLeadService.handleLeadOwnerChanges((List<Lead> ) Trigger.New, (Map<Id, Lead>) Trigger.oldMap); 

       
    }



    protected override void afterInsert() {
        System.debug('LeadTriggerHandler afterInsert() Trigger.new: ' + Trigger.new);
    }

    protected override void afterUpdate() {
        System.debug('LeadTriggerHandler afterUpdate() Trigger.old: ' + Trigger.old);
        System.debug('LeadTriggerHandler afterUpdate() Trigger.new: ' + Trigger.new);

        // Assign Account Source from lead Source up on Convert, If No Value 
        assign_account_source(Trigger.newMap,Trigger.oldMap, Trigger.new);
        // Add NS Account Partners automatically up on NS Lead Convert with Franchise Referal, Teritory, Approval Roles
        assign_NSAccount_Partners(Trigger.newMap,Trigger.oldMap, Trigger.new);

        
    }
    //before delete
    protected override void beforedelete() {

        prevent_Lead_Delete(trigger.old);
}
//------------------------------------------------------------------------------------------------------------//
public static void prevent_Lead_Delete(List<Lead> lstOld){
        // Raise an Error When Deleting Funded Leads
        for (Lead l : lstOld) {
            
            if (l.ZVP_Record_Type__c == 'Franchise Lead' && l.ZVP_Funded_Lead__c == True ){
                if ( ! FeatureManagement.checkPermission('Funded_Lead_Delete') ) {
                    l.adderror( 'Deleting Funded Leads are Not Allowed');
                }
            }       // Franchise Acct
        }           // For Accts
    }
//------------------------------------------------------------------------------------------------------------//

//------------------------------------------------------------------------------------------------------------//
    Private void fill_lead_record_type(List<Lead> newList){
        for( Lead l:newList){ 

            if ( l.RecordTypeId == Util.getRecordType('ZVP_Audience_Solution_Group_Lead') ) Continue;   // Skip for ASG Leads
            Valpak_Pardot_Lead_Source__c lsmap =  Util.getLeadSourceMap(l.LeadSource);
            if ( lsmap != null ) {
            l.RecordTypeId = Util.getRecordType(lsmap.Record_Type_Name__c);
            l.ZVP_Data_Load_ID__c = lsmap.Data_Load_Id__c;
            }   
        }       // For all Leads

    } // End of Routine
//------------------------------------------------------------------------------------------------------------//
    Private void fill_lead_country(List<Lead> newList){
        for( Lead l:newList){ 
            l.Country = (l.Country == null) ? Util.Convert_Country_to_Formated(l.Country) : l.Country;  
        } // All Leads
    } // End of Routine
//------------------------------------------------------------------------------------------------------------//
    Private void assign_telemarketing_queue(List<Lead> newList){
        for( Lead l:newList){ 
            if (l.RecordTypeId <> Util.getRecordType('ZVP_Franchise_Lead')) Continue;
            if ( l.LeadSource == 'Telemarketing' && 
                    l.ZVP_Data_Load_ID__c != null &&
                    l.ZVP_Data_Load_ID__c.substring(0,3) == 'TEL') {
                if (Util.getFranchiseQueueId('Tele') != null ) {     // Queue Exists
                    l.OwnerId = Util.getFranchiseQueueId('Tele') ;
                } 
            } // Lead Source is Telemarketing
        }   // All Leads
    }   // End of Routine
//------------------------------------------------------------------------------------------------------------//    
    Private void assign_Franchise(List<Lead> newList){
        // Fill Data Load ID and Franchise Lookup Based on Lead Source and Franchise Number
        for( Lead l:newList){ 
            if (l.RecordTypeId <> Util.getRecordType('ZVP_Franchise_Lead')) Continue;
            if ( l.ZVP_Franchise__c <> null ) continue;     // Already has Franchise

            if ( Util.getLeadSourceMap(l.LeadSource) != null  &&
                l.ZVP_Franchise_ID__c > 0 ) {
                // INVP has Franchise Number 7 when Home Office or Dormant Market    
                if ( l.ZVP_Franchise_ID__c == 7) l.ZVP_Franchise_ID__c = 3929;

                string fran_idstr = l.ZVP_Franchise_ID__c.format().replaceAll(',','');
                l.ZVP_Franchise__c = Util.getFranbyExtId(fran_idstr)?.id;
                l.ZVP_Data_Load_ID__c = Util.getLeadSourceMap(l.LeadSource).Data_Load_Id__c;
            }

        } // All Leads
    } // End of Routine
//------------------------------------------------------------------------------------------------------------//
    Private void assign_Franchise_asper_Staff(List<Lead> newList){
        // Assign Lead franchise Autoamtically based on User's Staff ID franchise , if one
        for( Lead l:newList){ 

            if ( l.ZVP_Franchise__c <> null ) continue;     // Already has Franchise
            if (l.RecordTypeId <> Util.getRecordType('ZVP_Franchise_Lead') &&
                l.RecordTypeId <> Util.getRecordType('ZVP_Audience_Solution_Group_Lead')) { // Added Audience Solotuon to execute the code
                    continue;
                }
            Map<Id,ZVP_UserStaff__c> usf1 = Util.mapUserFranchisesByUser(userinfo.getUserId());
            if (usf1 == null) {
                l.adderror('User Staff Records not found for this User, Contact Valpak Support.'  );
                continue;
            }  

            if ( usf1.size() == 1 ) {
                List<ZVP_UserStaff__c> usf = usf1.Values();
                l.ZVP_Franchise__c = usf[0].ZVP_Account__c;       // First Record from Ids
                }  // User Staff Has single Record

        } // All Leads
    }   // End of Routine
    
    
//------------------------------------------------------------------------------------------------------------//        
    private void update_FranId_text_fields(List<Lead> newList){
       Date twentyFourMonthsAgo = Date.today().addMonths(-24); //CP-6/9-Added for 326.EC01. Account field for Guided Selling
       
       for( Lead l:newList){
            system.debug('ZVP_Franchise__c: ' + l.ZVP_Franchise__c) ;
            Boolean isRecent = l.CreatedDate >= twentyFourMonthsAgo;
            if (l.ZVP_Franchise__c != null) {
                if ( Util.getFranbyId(l.ZVP_Franchise__c) == null) 
                    l.adderror('Franchise Record Not able to Read by your Authorization. ID:' + l.ZVP_Franchise__c );
                else {
                l.ZVP_Franchise_ID__c = integer.valueof(Util.getFranbyId(l.ZVP_Franchise__c).AccountNumber);  // Number
                l.ZVP_Franchise_ID_TEXT__c = Util.getFranbyId(l.ZVP_Franchise__c).AccountNumber;            // Test Format
                l.ZVP_Primary_Contact__c = Util.getFranbyId(l.ZVP_Franchise__c).ZVP_Primary_Contact__c;  // Franchsie Primary Contact
                   if(Util.getFranbyId(l.ZVP_Franchise__c).ZVP_Franchise_Status__c == 'Owned & Operated' && isRecent)//CP-6/9-Added for 326.EC01. Account field for Guided Selling
                    l.ZVP_ISC_User_1__c = Util.getFranbyId(l.ZVP_Franchise__c).ZVP_ISC_1__c;
                }
            }
        }   // All Leads
    }   // End of Routine
//------------------------------------------------------------------------------------------------------------//
    private void assign_PrimaryNTA(List<Lead> newList){
        Set<String> zips = new Set<String>();
        Set<Id> franIds = new Set<Id>();

        for( Lead l:newList){
            if (l.RecordTypeId <> Util.getRecordType('ZVP_Franchise_Lead')) Continue;   // Only Fran Leads
            if (l.PostalCode != null && l.ZVP_Franchise__c != null) {
                zips.add(l.PostalCode.left(5));
                franIds.add(l.ZVP_Franchise__c);
            }
            
            l.ZVP_Primary_NTA__c = null;        // Set Back to Null and Redetermine
            
        }   // All Leads
        if ( zips.size() == 0)  return;     // No Leads w/Zip Codes 
        Set<Id> FranNtaIds = CPQ_Utils.getIdSetFromList( [select Id, CreatedDate, Name   
                                                        from ZVP_FranchiseNTA__c 
                                                        where ZVP_Franchise__c in :franIds], 'Id');
        if ( FranNtaIds.size() == 0) return;

        // Take first Franchise NTA Route for Franchise/Zip Code and use that Active Franchise NTA have heighest Addr Count 
        Map<String, ZVP_Franchise_NTA_Route__c >   frzipCarr = new   Map<String, ZVP_Franchise_NTA_Route__c >();
        for ( ZVP_Franchise_NTA_Route__c fnRout:  [select Id, ZVP_FranchiseNTA__r.ZVP_Franchise__c,  
                    ZVP_FranchiseNTA__c, ZVP_FranchiseNTA__r.Name,   Name, ZVP_ZIP_Code__c 
                        from ZVP_Franchise_NTA_Route__c 
                        where ZVP_FranchiseNTA__c in :FranNtaIds
                        //where ZVP_FranchiseNTA__r.ZVP_Franchise__c in :franIds
                        and ZVP_ZIP_Code__c in :zips 
                        and ZVP_FranchiseNTA__r.ZVP_Active__c = true
                        order by ZVP_Carrier_Count__c desc ] ) {
            String key = fnRout.ZVP_FranchiseNTA__r.ZVP_Franchise__c + '-' + fnRout.ZVP_ZIP_Code__c;
            if (frzipCarr.get(key) <> null )    Continue;   // already one Rount Selected
            frzipCarr.put(key, fnRout);
            }
            // For Each Lead look up Franchise/Zip Route and Assign as Primary NTA
            for( Lead l:newList){
                if (l.PostalCode != null) {
                    String key = l.ZVP_Franchise__c + '-' + l.PostalCode.left(5);
                    if (frzipCarr.get(key) ==  null)    // No Fran NTA Route Found
                        l.ZVP_Primary_NTA__c = null;
                    else
                        l.ZVP_Primary_NTA__c = frzipCarr.get(key).ZVP_FranchiseNTA__c;
                }
            } 

    }   // End of Routine
//------------------------------------------------------------------------------------------------------------//

    private void Update_Optin_EmailChange(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Lead> newList){

        for( Lead l:newList){
            Lead oldLine = (Lead) oldMap.get(l.id);
            Lead newLine = (Lead) newMap.get(l.id);

            if (l.Email <> '' && l.pi__url__c <> '' &&
                l.Email <>  oldLine.Email &&
                l.HasOptedOutOfEmail == true ) {
                    l.HasOptedOutOfEmail = false;           // Opt-in Back
                }        
            }   // All Leads
        }   // End of Routine

        
    private void evaluate_PrimaryNTA(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Lead> newList){

        List<Lead> leadsZipFranChg = new List<Lead>();
            for( Lead l:newList){
                Lead oldLine = (Lead) oldMap.get(l.id);
                Lead newLine = (Lead) newMap.get(l.id);
                    if ( oldLine.PostalCode <> newLine.PostalCode || oldLine.ZVP_Franchise__c <> newLine.ZVP_Franchise__c  ){
                        leadsZipFranChg.add(newLine);
                    }
            }
            
            if ( leadsZipFranChg.size() > 0)
                    assign_PrimaryNTA(leadsZipFranChg);

        }
    private void assign_Franchise_asper_newOwner(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Lead> newList){

        for( Lead l:newList){
            Lead oldLine = (Lead) oldMap.get(l.id);
            Lead newLine = (Lead) newMap.get(l.id);

            if (l.OwnerId == oldLine.OwnerId)   Continue;   // Skip when Owner NOT Changed
            if (l.RecordTypeId <> Util.getRecordType('ZVP_Franchise_Lead')) Continue;
            string fran_qnum;
            if ( String.valueOf(l.OwnerId).substring(0,3) == '00G') { // Queue
								fran_qnum = Util.getQueueFranchiseNum(l.OwnerId);     // Get Franchise for Queue
								system.debug('Lead Queue:' + fran_qnum);
                if (fran_qnum != null) {            // Franchise Found for Queue    
										Account fran =  Util.getFranbyExtId(fran_qnum);
										system.debug('Lead Queue Fran:' + fran);
                    if ( fran != null)
                        l.ZVP_Franchise__c = fran.id;
                }
            }
            else {          // User

                Map<Id,ZVP_UserStaff__c> usf2 = Util.mapUserFranchisesByUser(l.OwnerId);
                if (usf2 == null) {
                //  l.adderror('User Staff Records not found for this User, Contact Valpak Support.' +  l.OwnerId );
                //  continue;
                }  
                else {
                    if (usf2.size() == 1)    {   // Single User
                        List<ZVP_UserStaff__c> usf = usf2.Values();
                        l.ZVP_Franchise__c = usf[0].ZVP_Account__c;        // First Record from Ids
                    }
                }
            }
        }   // All Leads
    } // End of Routine

//------------------------------------------------------------------------------------------------------------//    
    
    private void rerun_Auto_AssignmentRules(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Lead> newList){
        set<id> lIdReassignSet = new Set<id>();

        for( Lead l:newList){
            Lead oldLine = (Lead) oldMap.get(l.id);
            Lead newLine = (Lead) newMap.get(l.id);

            if (l.RecordTypeId <> Util.getRecordType('ZVP_Franchise_Lead')) Continue;

            if (oldLine.ZVP_Appt_Time__c  != l.ZVP_Appt_Time__c  &&
                l.ZVP_Appt_Date__c != null &&
                l.ZVP_Appt_Time__c != null &&
            ( l.ZVP_Data_Load_ID__c != null &&
            l.ZVP_Data_Load_ID__c.substring(0,3) == 'TEL' ) ) {
                l.Status = 'Qualified';
                lIdReassignSet.add(l.id);       // Add Lead Id to Set , so Later Can call Lead Assignment Rule
            }
        }   //All Leads
        if  (lIdReassignSet.size() > 0 )
            Util.futureLeadReassign(lIdReassignSet);

    }   // End of Routine
//------------------------------------------------------------------------------------------------------------//
    private void assign_NSAccount_Partners(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Lead> newList){
        List<Partner> newPartners = new List<Partner>();

        for( Lead l:newList){
            Lead oldLine = (Lead) oldMap.get(l.id);
            Lead newLine = (Lead) newMap.get(l.id);
            // Add Franchsie Partners , If any When NS Lead Converted to Account Partners
            if (oldLine.isConverted == false && 
                newLine.isConverted == true &&
                newLine.RecordTypeId == Util.getRecordType('ZVP_National_Sales_Lead') &&       // NS Rec Type
                newLine.ConvertedAccountId != null) {
                

            if (newLine.ZVP_Referral_Franchise__c != null) {
                newPartners.add(createAcctPartner(newLine.ConvertedAccountId,
                                                newLine.ZVP_Referral_Franchise__c ,
                                                'Referral Franchise' ));
            
            }   // Ref Partner
            if (newLine.ZVP_Territory_Franchise__c != null) {
                newPartners.add(createAcctPartner(newLine.ConvertedAccountId,
                                                newLine.ZVP_Territory_Franchise__c ,
                                                'Territory FEE Franchise' ));
            }   // Terr Partner
            if (newLine.ZVP_Approving_Franchise__c != null) {
                newPartners.add(createAcctPartner(newLine.ConvertedAccountId,
                                                newLine.ZVP_Approving_Franchise__c ,
                                                'Territory Franchise'  ));
            }   // Appr Partner
                        
            }       // NS Lead Converted

            // Add Franchsie Partners , If any When NS Lead Converted to Opport Partners
            if (oldLine.isConverted == false && 
                newLine.isConverted == true &&
                newLine.RecordTypeId == Util.getRecordType('ZVP_National_Sales_Lead') &&       // NS Rec Type
                newLine.ConvertedOpportunityId  != null) {
                

            if (l.ZVP_Referral_Franchise__c != null) {
                newPartners.add(createOpptPartner(newLine.ConvertedOpportunityId,
                                                newLine.ZVP_Referral_Franchise__c ,
                                                'Referral Franchise'  ));
            }   // Ref Partner
            if (l.ZVP_Territory_Franchise__c != null) {
                newPartners.add(createOpptPartner(newLine.ConvertedOpportunityId,
                                                newLine.ZVP_Territory_Franchise__c ,
                                                'Territory FEE Franchise'  ));
            }   // Terr Partner

            
            }       // NS Lead Converted
        }   // All Leads
        if ( newPartners.size() > 0)    insert newPartners;

    }   // End
//------------------------------------------------------------------------------------------------------------//
    private Partner createOpptPartner(Id OpptId, Id AcctToId, String Role){
        return new Partner( OPPORTUNITYID = OpptId,  AccountToId = AcctToId,Role = Role) ;
    }
    private Partner createAcctPartner(Id AcctId, Id AcctToId, String Role){
        return new Partner( AccountFromId = AcctId, AccountToId = AcctToId,Role = Role);
    }
//------------------------------------------------------------------------------------------------------------//    
    private void assign_account_source(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Lead> newList){
        Set<Id> acctIds = CPQ_Utils.getIdSetFromList(newList, 'ConvertedAccountId');
        List<Account> acctsUpdate = New List<Account>();
        Map<Id,Account> acctMap = New Map<Id,Account>([Select  Id, ZVP_Franchise__c, type, AccountSource
                                            From Account
                                                Where Id = :acctIds ]);
                
        for( Lead l:newList){
            Lead oldLine = (Lead) oldMap.get(l.id);
            Lead newLine = (Lead) newMap.get(l.id);

        if (oldLine.isConverted == false && 
            newLine.isConverted == true &&
            newLine.RecordTypeId == Util.getRecordType('ZVP_Franchise_Lead') ) {

        
        if (newLine.ConvertedAccountId == null)   continue;

        // Find the Account Record and Fill Values from Lead
            Account a = acctMap?.get(newLine.ConvertedAccountId);
            if ( a != null && a.AccountSource == null )    {
            
            a.AccountSource = newLine.LeadSource;
            acctsUpdate.add(a);
                            
            }      // Account Found
        }   // Fran Lead Convert
        }   // For Each Lead 
        if ( acctsUpdate.size() > 0)    update acctsUpdate;

    }       // Assign Acct Source Class
//------------------------------------------------------------------------------------------------------------//
    private void maintainLeadOwnerChange(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Lead> newList){
        List<ZVP_Lead_Owner_Statistics__c> lstLeadOwnChg = New List<ZVP_Lead_Owner_Statistics__c>();
        Set<Id> newIds = newMap.keySet();
        for(Lead l : newList){
            Lead oldLine = (Lead)oldMap.get(l.id);
            Lead newLine = (Lead)newMap.get(l.id);

            if ( oldLine.OwnerId == newLine.OwnerId  &&
                    oldLine.isConverted == newLine.isConverted    ) continue;

            datetime start = datetime.now();
            datetime older;
            if ( oldLine.ZVP_Last_Ownership_Changed_Time__c <> null)
                older = oldLine.ZVP_Last_Ownership_Changed_Time__c;
            else
                older = oldLine.CreatedDate;

            decimal minutes = (decimal.valueOf(start.getTime() - older.getTime()))/1000/60;

            ZVP_Lead_Owner_Statistics__c ls = new ZVP_Lead_Owner_Statistics__c();
            ls.ZVP_Lead__c = newLine.id;
            ls.ZVP_Duration__c = (Integer) minutes;
            if ( oldLine.ZVP_Lead_Owner_is_Queue__c) {
                id temp = Util.getFranchiseQueueId('0000'); // Temp Call to Fill Queue
                ls.ZVP_Queue_Name__c = Util.mapQueueAll.get(oldLine.OwnerId).Name;
            }
            else
                    ls.ZVP_Lead_Owner_User__c = oldLine.OwnerId;
            lstLeadOwnChg.add(ls);

            l.ZVP_Last_Ownership_Changed_Time__c = datetime.now();

        }
        if ( lstLeadOwnChg.size() > 0)
            insert lstLeadOwnChg;
    }
//------------------------------------------------------------------------------------------------------------//    
}