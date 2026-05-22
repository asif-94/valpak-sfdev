public without sharing class  accountTriggerHandler extends TriggerHandler{

    // Constructor
    public AccountTriggerHandler() {


    }

   //before insert
    protected override void beforeInsert() {

      //  Country Name Contains United States then change to US
        set_Country_to_Formated(trigger.new);

      // Assign Acct Record Type based on Account Mappings
        assign_recordType(trigger.new);


      // Assign Account VPO Staff
        assign_VPO_Staff(trigger.new, null);

        assign_PrimaryNTA(Trigger.New);
    // Assign Next Number Automatically for NS Accounts
        assign_AccountNumber_NS_Accounts(trigger.new);
        
         // Populate ISC field- CP-6/9-Added for 326.EC01. Account field for Guided Selling
        populateISCField(trigger.new);
        }

    //before update
    protected override void beforeupdate() {

        //  Country Name Contains United States then change to US
        set_Country_to_Formated(trigger.new);

        // Validate Franchise Change
        valiate_franchise_Change(trigger.new, Trigger.oldMap);

        // Assign Next Number Automatically for NS Accounts
        assign_AccountNumber_NS_Accounts(trigger.new);

       // Assign Account VPO Staff
        assign_VPO_Staff(trigger.new, Trigger.oldMap);

// Assign Primary NTA when Franchise or ZipCode Change
        evaluate_PrimaryNTA(Trigger.newMap, Trigger.oldMap, Trigger.New);
          // Populate ISC field- CP-6/9-Added for 326.EC01. Account field for Guided Selling
        populateISCField(trigger.new);
    }


    //before delete
    protected override void beforedelete() {

        prevent_franchise_Delete(trigger.old);
        // Check Delete any Account with Related QT Exists as Non-Admin 
        if (! Util.getUserbyId(UserInfo.getUserId())?.Profile_Name__c.contains('Valpak System Administrator'))
            valiate_franchise_Change(trigger.old, null);

    

    }


    //after insert
    protected override void afterinsert() {

        // Call Valpak API for Org Upon Prospect Account
        call_Create_valpak_Org( trigger.new);
    }

    //after update
    protected override void afterupdate() {
        System.debug('Account afterupdate......');
        // Up on Create VPO Client (Assigned External ID) then Reprocess OutQueue
        reprocessOutQueue();

        // Up on Billing Flag Change to True Assign Default Commision Template for Franchise
        /*
        List<Account> accts = new List<Account>();
        for(Account a : (List<Account>) Trigger.New){
            if ( a.ZVP_Franchise_Using_Billing__c == true &&
                 a.ZVP_Franchise_Using_Billing__c != Trigger.oldMap.get(a.id).get('ZVP_Franchise_Using_Billing__c'))
               accts.add(a);
        }
        if ( accts.size() > 0)
            assign_fran_comm_template(accts);
*/

        // Call Valpak API for Org Upon Prospect Account
        call_Create_valpak_Org( trigger.new);

        // For Franchise Clients when External ID changed then assign it to Primary Contact External ID
        assign_contact_external_id(trigger.new, Trigger.newMap, Trigger.oldMap);
    }

    //after delete
    protected override void afterdelete() {

    }

    //after undelete
    protected override void afterundelete() {

    }
//------------------------------------------------------------------------------------------------------------//

    @TestVisible
    private void reprocessOutQueue() {
        System.debug('reprocessOutQueue()');

        List<SObject> acctsExtIdChanged = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'ZVP_External_ID__c');
        if( acctsExtIdChanged.size() == 0) Return;      // No Records Changed

        List<Account> acctshasExternalId = CPQ_Utils.findRecsWithNonMatchingValue( acctsExtIdChanged , 'ZVP_External_ID__c', null);

        Set<Id> acctIds = CPQ_Utils.getIdSetFromList((List<Sobject>) acctshasExternalId, 'Id');

        if ( Util.isAsyncProcess() )  // Already in Asyncronus Process
            reprocessOutQueue_now(acctIds);
        else
            reprocessOutQueue_async(acctIds);

        }   // Reprocess Out Queue

    @Future
    static void reprocessOutQueue_async( Set<Id> acctIds ) {
        reprocessOutQueue_now(acctIds);

    }


    static void reprocessOutQueue_now( Set<Id> acctIds) {
        // Now Re-process the Out Queue Data for these Accounts for Success, No Client Records
        System.debug('reprocessOutQueue_now' + acctIds);

        Set<Id> ContIds = CPQ_Utils.getIdSetFromList(
                        Database.query('Select Id from Contract where AccountId in :acctIds'), 'Id');
        Set<Id> OrdIds = CPQ_Utils.getIdSetFromList(
                            Database.query('Select Id from Order where AccountId in :acctIds'), 'Id');
        Set<Id> OrdItemIds = CPQ_Utils.getIdSetFromList(
                                Database.query('Select Id from OrderItem where Order.AccountId in :acctIds'), 'Id');
                    //List<Contract> lstContract = new List<Contract>();

        //lstContract = [ Select Id, Name from Contract where AccountId in :acctIds];

        List<ZVP_QO_INTERFACE__c> lstOutQueue = [SELECT  Id, Name, Status__c from ZVP_QO_INTERFACE__c
                                                where
                                                    ( ZVP_Related_Record_Id__c in :ContIds or
                                                    ZVP_Related_Record_Id__c in :OrdIds or
                                                    ZVP_Related_Record_Id__c in :OrdItemIds )
                                                and ZVP_Queue_Type__c = 'Contract'
                                                and Status__c in ( 'SUCCESS', 'NO CLIENT' ) ];
        for ( ZVP_QO_INTERFACE__c qo : lstOutQueue ){
            qo.Status__c = 'REPROCESS';
        }
        if( lstOutQueue.size() > 0) 
            update lstOutQueue;

        // Close Support Cases Type - VPO Client
        List<Case> lstCases = [select Id, type, AccountId, Status   
                                from Case where AccountId in :acctIds 
                                and type = 'VPO Client' 
                                and Status  <> 'Completed' ];
        for(Case cs: lstCases){
            cs.Status = 'Completed';
        }
        if( lstCases.size() > 0) 
            update lstCases;

    }

//------------------------------------------------------------------------------------------------------------//

    public static void assign_fran_comm_template(List<Account> acctsObjects){


        Integer counter = 0;
        List<ZVP_Commission_Component__c> lstcc = new List<ZVP_Commission_Component__c>();
        List<ZVP_Commission_Component_Details__c> lstccd = new List<ZVP_Commission_Component_Details__c>();

        ID TemplateRecordId = Util.getRecordType('ZVP_Franchise_Template_Commission');
 
        // Read Existing Templates , If any for the Account
        Set<Id> acctIds = CPQ_Utils.getIdSetFromList(acctsObjects, 'Id');
        List<ZVP_Commission_Component__c> ccs = [ select Id, ZVP_Account__c, ZVP_Account_Control__c, Name  
                        from ZVP_Commission_Component__c 
                        where RecordType.DeveloperName = 'ZVP_Franchise_Template_Commission'
                        and ZVP_Account__c in :acctIds];
        Map<String, List<ZVP_Commission_Component__c>> mapacctccs = CPQ_Utils.getMapWithListFromSObjectListPropAny(ccs, 'ZVP_Account_Control__c');
        // Read Meta Data Template Master
        List<ZVP_Commission_Component_Template__mdt> lstcommTemplate = [
                select Id, DeveloperName, ZVP_Active__c, ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Plan_Type__c, ZVP_Plan_Version__c,
                        ZVP_Commission_Group__c,ZVP_Comm_Plan_Detail_Records__c, ZVP_Commission_Percentage__c, ZVP_Assignment_Type__c
                from ZVP_Commission_Component_Template__mdt
                where ZVP_Active__c  = true];
        system.debug('lstcommTemplate:' + lstcommTemplate);

        for (Account a:acctsObjects ){
            system.debug('Billing Activated:' + a);
            if ( a.ZVP_Franchise_Using_Billing__c != true) continue; // Not Set to True
            if ( mapacctccs.get(a.ZVP_Account_Control__c) <> null ) continue;   // already Has Comm Template at Acct Level

            for ( ZVP_Commission_Component_Template__mdt t:lstcommTemplate ){
                counter++;

                ZVP_Commission_Component__c cc = new ZVP_Commission_Component__c();
                cc.ZVP_Account__c = a.id;
                cc.ZVP_Account_Control__c = a.ZVP_Account_Control__c;
                cc.recordtypeid = TemplateRecordId;
                cc.ZVP_Active__c = t.ZVP_Active__c;
                cc.ZVP_Start_Date__c = t.ZVP_Start_Date__c;
             //   if ( a.ZVP_CPQ_Start_Date__c <> null)
              //      cc.ZVP_Start_Date__c = a.ZVP_CPQ_Start_Date__c; // CPQ St Dt as Plan St Date
                cc.ZVP_End_Date__c = t.ZVP_End_Date__c;
                cc.ZVP_Plan_Type__c = t.ZVP_Plan_Type__c;
                cc.ZVP_Assignment_Type__c = t.ZVP_Assignment_Type__c; 
                cc.ZVP_Plan_Version__c = t.ZVP_Plan_Version__c;
                cc.ZVP_Commission_Group__c = t.ZVP_Commission_Group__c;
                cc.ZVP_Commission_Percentage__c = t.ZVP_Commission_Percentage__c;
                String parentKey = cc.ZVP_Account__c + cc.ZVP_Commission_Group__c + String.Valueof(counter);
                cc.ZVP_Clone_Id_Key__c = parentKey;
                lstcc.add(cc);

                if ( t.ZVP_Comm_Plan_Detail_Records__c <> null ) {
                    List<Object> lstdet = new List<Object>();
                    lstdet = (List<Object>) JSON.deserializeUntyped(t.ZVP_Comm_Plan_Detail_Records__c);
                    for ( Object obj: lstdet){
                        ZVP_Commission_Component_Details__c ccd = new ZVP_Commission_Component_Details__c();
                        Map<String,Object> det = (Map<String,Object>) obj;
                        if ( det == null) continue;
                        //system.debug('det' + det);
                        //system.debug(det.get('ZVP_Commission_Per__c'));

                        ccd.ZVP_Commission_Component__r = new ZVP_Commission_Component__c(ZVP_Clone_Id_Key__c = parentKey);

                        ccd.ZVP_MarkUpDown_From_Percentage__c = (Decimal) (det.get('Markupdown_From') == null ? 0 : det.get('Markupdown_From'));
                        ccd.ZVP_MarkUpDown_To_Percentage__c = (Decimal) (det.get('Markupdown_To') == null ? 0 : det.get('Markupdown_To'));
                        ccd.ZVP_Aging_Days_From__c = (Integer) (det.get('Aging_From') == null ? 0 : det.get('Aging_From'));
                        ccd.ZVP_Aging_Days_To__c = (Integer) (det.get('Aging_To') == null ? 0 : det.get('Aging_To'));
                        ccd.ZVP_Commission_Percentage__c = (Decimal) (det.get('Commission_Percentage') == null ? 0 : det.get('Commission_Percentage'));
                        ccd.ZVP_Discount_Promotion__c = (String)(det.get('Promotion') == null ? '' : det.get('Promotion'));

                        system.debug('ccd.ZVP_Discount_Promotion__c: ' + ccd.ZVP_Discount_Promotion__c);                        
                        lstccd.add(ccd);
                    }
                }

            }  // Template
        } // Chg Accts

        if ( lstcc.size() > 0 )
            insert lstcc;
        if ( lstccd.size() > 0 )
            insert lstccd;
    }
//------------------------------------------------------------------------------------------------------------//
    public static void prevent_franchise_Delete(List<Account> lstOld){
        // Raise an Error When Deleting Franchise Account
        for (Account acct : lstOld) {
            
            if (acct.type == 'Franchise' ){
                acct.adderror( 'You do not have the security privileges to delete Franchise Type accounts');
            }       // Franchise Acct
        }           // For Accts
    }
//------------------------------------------------------------------------------------------------------------//
    public static void call_Create_valpak_Org(List<Account> lstNew){

        ID Valid_Record_Typeid = Util.getRecordType('ZVP_Franchise_Business_Account');


        // Find all of the "Prospect" type accounts that need to be updated.
        // Only synchronize accounts if the organization ID is not valid
        // and there's a valid Franchise account ID.
        // Call Web Service when No Legacy ID exists
        list<Contact> lst_Contacts = new list<Contact>();

        Set<Id> acctIdsToSync = new Set<Id> ();
        for (Account acct : lstNew) {
            if (acct.type == 'Prospect' &&  acct.ZVP_Franchise__c != null &&
                    acct.RecordTypeId == Valid_Record_Typeid &&
                    (acct.ZVP_Valpak_Org_ID__c == null  || acct.ZVP_Valpak_Org_ID__c == 0) ) {
                if ( System.Trigger.isUpdate ||
                        (  System.Trigger.isInsert && acct.ZVP_Legacy_Acct_ID__c == null ))
                    acctIdsToSync.add (acct.id);
            }  // Prospect Acc      }
        }           // Loop of Acc

        //
        // Any accounts need to be synced For First Time only
        //
        if (acctIdsToSync.size () > 0) {
            system.debug('Org Create: ' + acctIdsToSync);
            if (Util.tgr_AccountAfterInsertUpdate_firstRun && !Util.isAsyncProcess()){
                Batch_CreateValpakOrg batOrgCre = new Batch_CreateValpakOrg(acctIdsToSync ); 
                database.executeBatch(batOrgCre, 1 );
               // if ( !Util.isAsyncProcess() )
               //     Valpak_API_Class.Store_Salesforce_Account(acctIdsToSync);
             //  else
             //      Valpak_API_Class.Store_Salesforce_Account_API(acctIdsToSync);
                Util.tgr_AccountAfterInsertUpdate_firstRun = false;
            }       // First Run
        }

    }
//------------------------------------------------------------------------------------------------------------//
    public static void assign_contact_external_id(List<Account> lstNew,
                        Map<Id, SObject> triggernewMap,
                        Map<Id, SObject> triggerOldMap){

        ID Valid_Record_Typeid = Util.getRecordType('ZVP_Franchise_Business_Account');


        List<Account> lstfranAccts = CPQ_Utils.findRecsWithMatchingValue(lstNew,'RecordTypeId',Valid_Record_Typeid );
        if(lstfranAccts.isEmpty())
            return;     // No Fran Accounts

        list<Contact> lst_Contacts = new list<Contact>();

        List<Account> lstAcctChanged = CPQ_Utils.findRecsWithChangedValues(lstNew, triggerOldMap,'ZVP_External_ID__c' );
        if ( lstAcctChanged.size() == 0 ) return;

        set<Id> vLstAccountIdsOfIntrest  = CPQ_Utils.getIdSetFromList(lstAcctChanged,'Id');


        if(!vLstAccountIdsOfIntrest.isEmpty())          // Some Accounts Ext ID Changed
        {
            Map<ID, Contact> vcontactsForAccounts =  new Map<ID, Contact>([select Id,
                                         AccountId, ZVP_External_ID__c
                                        from Contact
                                    where AccountId in :vLstAccountIdsOfIntrest
                                    and Account.RecordTypeId = :Valid_Record_Typeid ]);

            for(AccountContactRole myCar :[SELECT id, AccountId, ContactId, Role
                                    FROM AccountContactRole
                             WHERE AccountId IN : vLstAccountIdsOfIntrest

                                //and   Role = 'Owner'
                                and IsPrimary = true ]){
                Account vAccount;
                vAccount = (Account) triggernewMap.get(myCar.AccountId);
                Contact vContact;
                vContact = vcontactsForAccounts.get(myCar.ContactId);
                if ( vContact == null) continue;
                vContact.ZVP_External_ID__c = '1' + vAccount.ZVP_External_ID__c;
                lst_Contacts.add(vContact);
            }                       // All Primary Roles

            if(!lst_Contacts.isEmpty())
            {
                update lst_Contacts;
            }       // List Updates
        }          // Acc Ext Id Update List
    }


//------------------------------------------------------------------------------------------------------------//

    public static void assign_AccountNumber_NS_Accounts(List<Account> lstNew){

// NS Rec Type Assign Account Number from Number Range and Update the Counter
        integer num_of_Acc;

        ID Valid_NS_Acc_Record_Typeid = Util.getRecordType('ZVP_National_Sales_Business_Account');


        Valpak_NumberRange__c vpConfigNR ;
        vpConfigNR = Valpak_NumberRange__c.getInstance('NS_ACCOUNT_NUMBER');
        //system.debug(vpConfigNR);

        String tmp_name;
        integer size_search_term;

        num_of_Acc = 0;
        for (Account acct : lstNew) {
            if ( acct.RecordTypeId == Valid_NS_Acc_Record_Typeid &&
                ( acct.type == 'Sold-to Party' || acct.type == 'End Advertiser' ) &&
                acct.ZVP_External_ID__c == null ){
                    vpConfigNR.NR_Current_Number__c++;
                    acct.AccountNumber = string.valueof(vpConfigNR.NR_Current_Number__c);
                    acct.ZVP_External_ID__c = Util.zeroPad(vpConfigNR.NR_Current_Number__c, 10);
                    tmp_name = acct.Name;
                    size_search_term = tmp_name.length();
                    if (size_search_term > 20) size_search_term = 20;
                    acct.ZVP_Acct_Search_Term__c = tmp_name.substring(0,size_search_term);

                    num_of_Acc++;           // Number of NS Acc Numbers generated
            } // Valid Criteria
        }

        if (num_of_Acc > 0)
            upsert vpConfigNR;

    }

//------------------------------------------------------------------------------------------------------------//
    public static void set_Country_to_Formated(List<Account> lstNew) {
        for (Account acct : lstNew) {
            acct.BillingCountry = Util.Convert_Country_to_Formated(acct.BillingCountry);
            acct.ShippingCountry = Util.Convert_Country_to_Formated(acct.ShippingCountry);
        }
    }
//------------------------------------------------------------------------------------------------------------//



//------------------------------------------------------------------------------------------------------------//
    public static void assign_recordType(List<Account> lstNew) {

        String source_recordtype_name ;
        String target_recordtype_name ;
        integer userstaff_count;
        ZVP_UserStaff__c UserStaff;

        // Read Custom Settings Mapping
        List<Valpak_Record_Type_Mapping__c> rtml = Valpak_Record_Type_Mapping__c.getall().values();


        source_recordtype_name = lstNew[0].ZVP_Lead_Original_Record_Type__c;

            if (source_recordtype_name == null) return;
            // Find Tagert Record Type Name based on Source Lead Record Type
            for ( Valpak_Record_Type_Mapping__c m : rtml){
                    if ( m.From_Record_Type_name__c == source_recordtype_name &&
                            m.Target_Object_Name__c == 'ACCOUNT' )
                        target_recordtype_name = m.To_Record_Type_Name__c;
             }


            if (target_recordtype_name == null) return ;
            // Assign Target Record Type Id to Account
            ID target_recordtype_id = Util.getRecordType(target_recordtype_name);
            for (Account acct : lstNew)
               acct.RecordTypeId = target_recordtype_id;




    }
//------------------------------------------------------------------------------------------------------------//
    public static void assign_VPO_Staff(List<Account> lstNew, Map<Id, SObject> triggerOldMap) {

       // ID Valid_Record_Typeid = Util.getRecordType('ZVP_Franchise_Business_Account');
        Set<Id> validRecordTypeIds = new Set<Id>{
            Util.getRecordType('ZVP_Franchise_Business_Account'),
                Util.getRecordType('ZVP_Audience_Solution_Group_Account')
                };

        // For Franchise Client/Prospect when Create and/or Owner/Franchise Change Assign VPO Staff
        for (Account acct : lstNew){
            Account oldAccount;
            if ( System.Trigger.isUpdate )
                oldAccount = (Account) triggerOldMap.get(acct.id);
            if ( validRecordTypeIds.contains(acct.RecordTypeId) &&                   // Fran Bus Acc Rec type
                ( acct.Type == 'Prospect' || acct.Type == 'Client' || acct.Type == 'Data Only') &&
                acct.ZVP_External_ID__c == null &&
                ( (System.Trigger.isInsert && acct.ZVP_VPO_STAFF_ID__c == null) ||      // Create w/o any Staff
                  (System.Trigger.isUpdate && acct.OwnerId != oldAccount.OwnerId )  ||  // Update Owner Change
                  (System.Trigger.isUpdate && acct.ZVP_Franchise__c != oldAccount.ZVP_Franchise__c )  ||  // Update Owner Change
                  (System.Trigger.isUpdate && acct.ZVP_Valpak_Org_ID__c != oldAccount.ZVP_Valpak_Org_ID__c )  // Update Org Created
                 )
               ) {

                User u = Util.getUserbyId(acct.ownerId);
                if ( u == null ) continue;

                Map<Id,ZVP_UserStaff__c> usf2 = Util.getUserStaff(acct.OwnerId, acct.ZVP_Franchise__c);
                //if (usf2 == null) continue;
                if (usf2.size() == 0) {
                    acct.ZVP_VPO_STAFF_ID__c = null;            // Clear Old Value
                }
                else{
                    List<ZVP_UserStaff__c> usf = usf2.Values();
                    acct.ZVP_VPO_STAFF_ID__c = usf[0].Name;     // First Record Staff Id
                }

            }        // Acc Create or Update w/Owner,Fran,Org Change

        }    // For Loop of Accounts


    }
//------------------------------------------------------------------------------------------------------------//
public static void valiate_franchise_Change(List<Account> lstNew, Map<Id, SObject> triggerOldMap) {

    Set<ID>  AccptedQtacctIds = new Set<ID>();
    Set<ID>  QtacctIds = new Set<ID>();
    Set<ID>  ChargentOrdacctIds = new Set<ID>();
    Set<ID>  acctIds = new Set<ID> ();
    if ( triggerOldMap <> null ){
        List<Account> lstFranChanged = CPQ_Utils.findRecsWithChangedValues(lstNew, triggerOldMap,'ZVP_Franchise__c' );
        if ( lstFranChanged.size() == 0 ) return;
        acctIds = CPQ_Utils.getIdSetFromList(lstFranChanged,'id');
    }
    else {
        acctIds = CPQ_Utils.getIdSetFromList(lstNew,'id');
    }
    
    
      // Read Quotes for Accounts
    for( SBQQ__Quote__c qt: [ select Id, Name,SBQQ__Account__c,SBQQ__Status__c
            from SBQQ__Quote__c
            where SBQQ__Account__c in :acctIds] ){
        QtacctIds.add(qt.SBQQ__Account__c);
        if ( qt.SBQQ__Status__c == 'Accepted')
            AccptedQtacctIds.add(qt.SBQQ__Account__c);
    }
      // Read Chargent Orders for Accounts
    for( ChargentOrders__ChargentOrder__c co: [ select Id, ChargentOrders__Account__c
                                    from ChargentOrders__ChargentOrder__c
                                    where ChargentOrders__Account__c in :acctIds] ){
        ChargentOrdacctIds.add(co.ChargentOrders__Account__c);
    }
    for ( Account acct: lstNew){
        if ( ! acctIds.contains(acct.id)) continue;

        if( AccptedQtacctIds.contains(acct.id)){
            acct.addError('V901: It is not possible to Delete/Merge or change the Franchise. Please remove related or recreate the Account in the correct Franchise.');
            Continue;
        }

        if( QtacctIds.contains(acct.id)){
            acct.addError('V902: It is not possible to Delete/Merge or change the Franchise, please contact Support Center.');
            Continue;
        }

        if( ChargentOrdacctIds.contains(acct.id)){
            acct.addError('V903: It is not possible to Delete/Merge or change the Franchise, please contact Support Center.');
            Continue;
        }

    }
}
//------------------------------------------------------------------------------------------------------------//

private void evaluate_PrimaryNTA(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<Account> newList){

    List<Account> acctsZipFranChg = new List<Account>();
        for( Account a:newList){
            Account oldLine = (Account) oldMap.get(a.id);
            Account newLine = (Account) newMap.get(a.id);
                if ( oldLine.BillingPostalCode <> newLine.BillingPostalCode || oldLine.ZVP_Franchise__c <> newLine.ZVP_Franchise__c  ){
                    acctsZipFranChg.add(newLine);
                }
            }   // for Each Acct
        if ( acctsZipFranChg.size() > 0)
                assign_PrimaryNTA(acctsZipFranChg);
    }

//------------------------------------------------------------------------------------------------------------//
    private void assign_PrimaryNTA(List<Account> newList){
        Set<String> zips = new Set<String>();
        Set<Id> franIds = new Set<Id>();
        system.debug('assign_PrimaryNTA:' + newList.size());
        for( Account a:newList){
            if (a.RecordTypeId <> Util.getRecordType('ZVP_Franchise_Business_Account')) Continue;   // Only Fran Accounts
            if (a.BillingPostalCode != null && a.ZVP_Franchise__c != null) {
                zips.add(a.BillingPostalCode.left(5));
                franIds.add(a.ZVP_Franchise__c);
            }
            a.ZVP_Primary_NTA__c = null;    // Set Back to Null and Redetermine
        }   // All Accounts
        if ( zips.size() == 0)  return;     // No Accounts w/Zip Codes 
        Set<Id> FranNtaIds = CPQ_Utils.getIdSetFromList( [select Id, CreatedDate, Name   
                                from ZVP_FranchiseNTA__c 
                                where ZVP_Franchise__c in :franIds], 'Id');
        if ( FranNtaIds.size() == 0) return;
        // Take first Franchise NTA Route for Franchise/Zip Code and use that Franchise NTA have heighest Addr Count 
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
            // For Each Account look up Franchise/Zip Route and Assign as Primary NTA
            for( Account a:newList){
                if (a.BillingPostalCode != null) {
                    String key = a.ZVP_Franchise__c + '-' + a.BillingPostalCode.left(5);
                    if (frzipCarr.get(key) ==  null)    // No Fran NTA Route Found
                        a.ZVP_Primary_NTA__c = null;
                    else
                        a.ZVP_Primary_NTA__c = frzipCarr.get(key).ZVP_FranchiseNTA__c;
                }
            } 

    }   // End of Routine
//------------------------------------------------------------------------------------------------------------//
// CP-6/9-Added for 326.EC01. Account field for Guided Selling
 private void populateISCField(List<Account> newList){
       Date twentyFourMonthsAgo = Date.today().addMonths(-24); 
        for( Account acc:newList){
            Boolean isRecent = acc.CreatedDate >= twentyFourMonthsAgo;
            if (acc.ZVP_Franchise__c != null) {
                if(acc.Type == 'Prospect' && Util.getFranbyId(acc.ZVP_Franchise__c).ZVP_Franchise_Status__c == 'Owned & Operated' && isRecent)//CP-6/9-Added for 326.EC01. Account field for Guided Selling
                      acc.ZVP_ISC_User_1__c = Util.getFranbyId(acc.ZVP_Franchise__c).ZVP_ISC_1__c;
                
                /*
                 * 
 Class.CPQ_TestUtils.createAccount: line 951, column 1
Class.CPQ_TestUtils.createAccount: line 925, column 1
Class.CPQ_TestUtils.TestData.<init>: line 106, column 1
Class.ContentDocumentLinkTriggerHandlerTest.setup: line 24, column 1
                if ( Util.getFranbyId(acc.ZVP_Franchise__c) == null) 
                    acc.adderror('Franchise Record does not exist' + acc.ZVP_Franchise__c );
                else {
                     if(acc.Type == 'Prospect' && Util.getFranbyId(acc.ZVP_Franchise__c).ZVP_Franchise_Status__c == 'Owned & Operated' && isRecent)//CP-6/9-Added for 326.EC01. Account field for Guided Selling
                      acc.ZVP_ISC_User_1__c = Util.getFranbyId(acc.ZVP_Franchise__c).ZVP_ISC_1__c;
                }
*/
            }
        }   
    }   

}