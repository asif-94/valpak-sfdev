/**
 * Created by akantipu on 5/8/2020.
 */

public without sharing class  OpportunityTriggerHandler extends TriggerHandler{

    public static boolean setOpptOrderedFlag_alreadyRun = false;
//------------------ Constructor---------------------------------------------//
    public OpportunityTriggerHandler() {

    }


//------------------ before insert---------------------------------------------//
    protected override void beforeInsert() {
        System.debug('OpportunityTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);

        // Assign Acct Record Type based on Lead Mappings
       assign_recordType(trigger.new);

        // Assign Default Values for New NS Oppt
        assign_Defaults_for_NSOppt(Trigger.new);

        // Assign Oppt# for NS Oppt
     //   assign_OpptNumber_for_NSOppt(Trigger.new);
        
        // Assign Oppt# and Name for Fran Oppt
       // assign_OpptNumberName_for_FranOppt(Trigger.new);

        // CPQ Not Allow Double Amendment
        validate_new_amendment_Contract(Trigger.new);

    }


//------------------ before update---------------------------------------------//
    protected override void beforeupdate() {
        System.debug('OpportunityTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
        System.debug('OpportunityTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);

        // Assign Oppt# for NS Oppt
      //  assign_OpptNumber_for_NSOppt(Trigger.new);
        
        // Assign Oppt# and Name for Fran Oppt
       // assign_OpptNumberName_for_FranOppt(Trigger.new); //want numbers to stay in create order to commenting out

        /*
         // Call Oppt->Ordered For Each Oppt one at at Time as Batch Prorcess so 'Too many queueable jobs' can avoid 
        setOpptOrderedFlag(Trigger.New, Trigger.oldMap);
        */
    }


//------------------ before delete---------------------------------------------//
    protected override void beforedelete() {
      //  System.debug('OpportunityTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
     //   System.debug('OpportunityTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
    }


//------------------ after insert---------------------------------------------//
    protected override void afterinsert() {
        System.debug('OpportunityTriggerHandler afterinsert() Trigger.old: ' + Trigger.old);

        // Assign NS Account Partners to Oppt Partners
        Auto_Assign_NSAccountPartners_to_Oppt(trigger.new);



    }

//------------------ after update---------------------------------------------//
    protected override void afterupdate() {
        System.debug('OpportunityTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
        System.debug('OpportunityTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);


    }


//------------------ after delete---------------------------------------------//
    protected override void afterdelete() {
    //    System.debug('OpportunityTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
    //    System.debug('OpportunityTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
    }


//------------------ after undelete------------------------------------------//
    protected override void afterundelete() {
     //   System.debug('OpportunityTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
     //   System.debug('OpportunityTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
    }
//---------------------------------------------------------------------------//

    private void validate_new_amendment_Contract(List<Opportunity> lstOppt){
        /* 1. Validate if There is an Other Open Opportunity for Same Contract Upon Amendment Opt */
        for (Opportunity Oppt : lstOppt) {
            if ( oppt.SBQQ__AmendedContract__c == null) continue;

            for ( Opportunity opt : [select id, Name,ZVP_Opportunity_Number__c,
                                    SBQQ__PrimaryQuote__r.Name,IsClosed, SBQQ__Ordered__c, StageName,  
                                    SBQQ__AmendedContract__r.ContractNumber 
                                    from Opportunity
                                                where SBQQ__AmendedContract__c = :Oppt.SBQQ__AmendedContract__c ] ){
                if ( opt.IsClosed == false ){   // Open Oppt
                    oppt.adderror(' ===> ' + 'Amendment already started -  see quote: '  +
                        opt.SBQQ__PrimaryQuote__r.Name  + '<=== ', true);
                }
                if ( opt.StageName == 'Closed Won' && opt.SBQQ__Ordered__c == false ){   // Closed Won but Not Ordered
                    oppt.adderror(' ===> ' + 'Recent Closed Oppt->Order Process inProgress. '  +
                        opt.SBQQ__PrimaryQuote__r.Name  + '<=== Wait to finish', true);
                }  
                if ( opt.StageName == 'Closed Won' && opt.SBQQ__Ordered__c == true ){   // Closed Won & Ordered, But No Contract
                    // Find Order Itemss for this Oppt w/Contracted, if Not Found then Raise Error
                    List<OrderItem> ordItems = [select Id ,  OrderItemNumber, ServiceDate  
                        from OrderItem 
                        where Order.OpportunityId = :opt.id
                        and SBQQ__Contracted__c = false];
                    if ( ordItems.size() > 0){
                        oppt.adderror(' ===> ' + 'Recent Closed Oppt->Contract Process inProgress. '  +
                        opt.SBQQ__PrimaryQuote__r.Name  + '<=== Wait to finish', true);
                    }
                    
                }  
            }       // Oppts                       
                

        }
    }           // Validate New Amendment
//---------------------------------------------------------------------------//
// This Method will call Batch Job to Run Each Oppt to Set Oppt->Ordered Flag = True
/*
    public Void setOpptOrderedFlag(List<Opportunity> Oppts,Map<Id, SObject> oldMap){
        Set<Id> OptIds = New Set<Id>();
        for(Opportunity o: Oppts ) {
            Opportunity oldLine = (Opportunity)oldMap.get(o.id);
            if ( oldLine.StageName <> 'Closed Won' && 
                o.StageName == 'Closed Won' &&
                o.SBQQ__Ordered__c == false ) {

                if ( Util.isAsyncProcess() ){       // If Already Called from Batch
                    o.SBQQ__Ordered__c = true;
                }
                else {
                    OptIds.add(o.id);
                }
                
            } 
        }
        // Schedule Job Once in this Trigger, so have only one Bkg job 
        if ( OptIds.size() > 0){
            if ( setOpptOrderedFlag_alreadyRun == false ){
                Database.executeBatch(new bkgjob_SetOpptOrderedFlag(OptIds), 1);
                setOpptOrderedFlag_alreadyRun = true;
            }
            
        }

    }
*/
    // This Method will Assign NS Account Partners to Oppt Partners
    private void Auto_Assign_NSAccountPartners_to_Oppt(List<Opportunity> lstOppt){
        List<Partner> lst_opt_Partner = new List<Partner> ();
        // Find NS Oppt Lista and Process
        List<Opportunity> nsOppts = CPQ_Utils.findRecsWithMatchingValue(lstOppt,'RecordTypeId',
                Util.getRecordType('ZVP_National_Sales_Opportunity'));
        if ( nsOppts.size() == 0) return;

        // Read Account Partners Data
        Set<Id> acctIds = CPQ_Utils.getIdSetFromList(nsOppts,'Accountid');
        List<AccountPartner> lst_act_Partner = [select id, ACCOUNTFROMID, OPPORTUNITYID,
                                                    ACCOUNTTOID, ROLE
                                                from AccountPartner
                                                where ACCOUNTFROMID in :acctids
                                                and OPPORTUNITYID = null
                                                and role in('Referral Franchise',
                                                        'Territory FEE Franchise')];
        System.debug('Acct Partners:' + lst_act_Partner);
        // Add NS Account Partners to Oppt Partners
        for (Opportunity Oppt : nsOppts) {
                for (AccountPartner ap : lst_act_Partner) {
                    if (ap.ACCOUNTFROMID != oppt.Accountid) continue;

                    Partner op1 = new Partner(OPPORTUNITYID = oppt.id,
                                                AccountToId = ap.ACCOUNTTOID,
                                                Role = ap.role);
                    lst_opt_Partner.add(op1);
                } // Account Partners
        } // For loop of NS Oppt

        if (!lst_opt_Partner.isEmpty()) insert lst_opt_Partner; // Add Oppt Partners


    }       // NS Partners
//---------------------------------------------------------------------------//
    private static void assign_recordType(List<Opportunity> lstOppt) {

        String source_recordtype_name ;
        String target_recordtype_name ;
        integer userstaff_count;

        source_recordtype_name = lstOppt[0].ZVP_Lead_Original_Record_Type__c;
        if (source_recordtype_name == null) return;

        // Read Custom Settings Mapping
        List<Valpak_Record_Type_Mapping__c> rtml = Valpak_Record_Type_Mapping__c.getall().values();

        // Find Target Record Type Name based on Source Lead Record Type
        for ( Valpak_Record_Type_Mapping__c m : rtml){
            if ( m.From_Record_Type_name__c == source_recordtype_name &&
                    m.Target_Object_Name__c == 'OPPORTUNITY' )
                target_recordtype_name = m.To_Record_Type_Name__c;
        }


        if (target_recordtype_name == null) return ;
        // Assign Target Record Type Id to Oppt, If Not Already Assigned
        ID target_recordtype_id = Util.getRecordType(target_recordtype_name);
        for (Opportunity op : lstOppt){
                op.RecordTypeId = target_recordtype_id;
        }



    }   // Assign Rec Type
//---------------------------------------------------------------------------//
    private void assign_Defaults_for_NSOppt(List<Opportunity> lstOppt){
        // Find NS Oppt Lista and Process
        List<Opportunity> nsOppts = CPQ_Utils.findRecsWithMatchingValue(lstOppt,'RecordTypeId',
                Util.getRecordType('ZVP_National_Sales_Opportunity'));
        if ( nsOppts.size() == 0) return;

        // Read Account Partners Data
        Set<Id> acctIds = CPQ_Utils.getIdSetFromList(nsOppts,'Accountid');
        Map<Id,Account> mapAccounts = New Map<Id,Account> ( [ Select id, ZVP_Acct_Sales_District__c
        from Account
        where id  in :acctIds ]);

        for ( Opportunity oppt: nsOppts){
            Account a = mapAccounts.get(oppt.Accountid);
            Oppt.ZVP_Opp_Sales_District__c = a.ZVP_Acct_Sales_District__c;
            //Oppt.ZVP_Opportunity_Number__c = null;
            Oppt.ZVP_Legacy_Opp_ID__c = null;
        }


    }
//---------------------------------------------------------------------------//
/*
    private void assign_OpptNumber_for_NSOppt(List<Opportunity> lstOppt){
        // Find NS Oppt Lista and Process
        List<Opportunity> nsOppts = CPQ_Utils.findRecsWithMatchingValue(lstOppt,'RecordTypeId',
                Util.getRecordType('ZVP_National_Sales_Opportunity'));
        if ( nsOppts.size() == 0) return;
        System.debug('NS Oppt:' + nsOppts);
        // find NS Oppt need to Assign Oppt Number
        List<Opportunity> ns_needtoAssignOpptNumber = new List<Opportunity>();
        for ( Opportunity oppt: nsOppts){
            if (Oppt.Probability >= 10  && Oppt.ZVP_Opportunity_Number__c == null ){
                ns_needtoAssignOpptNumber.add(oppt);
            }
        }   // NS Oppt
        if ( ns_needtoAssignOpptNumber.size() == 0) return;
        System.debug('ns_needtoAssignOpptNumber:' + nsOppts);
        // Read Oppt Number Range from Custom Settings and Increase Numbers and Update Back
        Valpak_NumberRange__c vpConfigNR = Valpak_NumberRange__c.getInstance('NS_OPPORTUNITY_NUMBER');
        for ( Opportunity oppt: ns_needtoAssignOpptNumber){
            vpConfigNR.NR_Current_Number__c++;
            Oppt.ZVP_Opportunity_Number__c = vpConfigNR.NR_Current_Number__c;
        }
        upsert vpConfigNR;      // Update Custom settings back with Latest Number
    }
    */
//---------------------------------------------------------------------------//
/*
    private void assign_OpptNumberName_for_FranOppt(List<Opportunity> lstOppt){
        //Variables
        List<Opportunity> fran_needtoAssignOpptNumber = new List<Opportunity>();
        Set<Id> primaryQuoteIds = new set<Id>();
        Set<Id> accountIds = new set<Id>();
        List<SBQQ__Quote__c> quotes = new list<SBQQ__Quote__c>();
        List<Account> accts = new list<Account>();
        Map<Id, String> quoteTypeMap = new Map<Id, String>();
        Map<Id, String> acctNameMap = new Map<Id, String>();
        String accountName;
        String paddedNumber;

        
        // Find fran Oppt record type
        List<Opportunity> franOppts = CPQ_Utils.findRecsWithMatchingValue(lstOppt,'RecordTypeId',
                Util.getRecordType('ZVP_Franchise_Opportunity'));
        if ( franOppts.size() == 0) return;
        System.debug('fran Oppt:' + franOppts);
        
        // find fran Oppt need to Assign Oppt Number
        for ( Opportunity oppt: franOppts){
            if (Oppt.ZVP_Opportunity_Number__c == null ){
                fran_needtoAssignOpptNumber.add(oppt);
                accountIds.add(oppt.AccountId);
                if(Oppt.SBQQ__PrimaryQuote__c <> null) {
                    primaryQuoteIds.add(Oppt.SBQQ__PrimaryQuote__c);
                }
            }
        }
        
        if ( fran_needtoAssignOpptNumber.size() == 0) return;
        System.debug('fran_needtoAssignOpptNumber:' + franOppts);
        
        //get accounts as account name used in oppt name
        accts = [SELECT Id, Name FROM Account WHERE Id IN: accountIds];
        for(Account a : accts){
            acctNameMap.put(a.Id, a.Name);
        }
        
 
        
        // Read Oppt Number Range from Custom Settings and Increase Numbers and Update Back
        Valpak_NumberRange__c vpConfigNR = Valpak_NumberRange__c.getInstance('FRANCHISE_OPPORTUNITY_NUMBER');
        if(vpConfigNR <> null){
            for ( Opportunity oppt: fran_needtoAssignOpptNumber){
                //set auto number
                vpConfigNR.NR_Current_Number__c++;
                Oppt.ZVP_Opportunity_Number__c = vpConfigNR.NR_Current_Number__c;
                
                //set name
                accountName = acctNameMap.get(oppt.AccountId);
                paddedNumber = string.valueOf(vpConfigNR.NR_Current_Number__c.intValue());
                paddedNumber = paddedNumber.leftPad(8, '0');
                Oppt.Name = accountName + ' ' + paddedNumber;

            }
            update vpConfigNR;      // Update Custom settings back with Latest Number
        }
        
    }
    */
}   // Oppt Trigger Handler