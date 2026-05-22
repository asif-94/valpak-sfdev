/**
 * Created by akantipu on 5/29/2019.
 */
/* This is Invocable RollUp Class to Call from PB */

public  class ZVP_Call_Custom_RollUp implements  Database.RaisesPlatformEvents {

    public static Datetime lastRecord_ModDatetime;
    @InvocableMethod(label='VP Custom RollUp' description='Valpak Custom RollUp Invokable Class')
    public static void Call_Custom_RollUp(List<Request> Requests) {

        Set<id> ids = new Set<id>();
        Set<id> Pids = new Set<id>();
        String RollUpKey = '';
        for ( Request r: requests) {
            ids.add(r.recordId);
            Pids.add(r.parentId);
            RollUpKey = r.RollUpKey;
        }

        if ( system.isBatch() || System.isFuture() || system.isQueueable()){
            callCustomRollUpNow(RollUpKey, ids, Pids);
            update_lastRunDt(RollUpKey);
        }
        else
            callCustomRollUpFuture(RollUpKey, ids, Pids);

    }

    @future
    public static void callCustomRollUpFuture(String RollUpKey, Set<id> ids, Set<id> Pids) {
        callCustomRollUpNow(RollUpKey, ids, Pids);
        update_lastRunDt(RollUpKey);
    }   // Future Class

    public static void Bulk_RollUp_Call(String Input_RollUpKey) {
        system.debug('Batch Rollup Key:' + Input_RollUpKey);
        Set<id> ids = new Set<id>();
        Set<id> Pids = get_ParentIds_Rollup(Input_RollUpKey);


        if ( Pids.size() > 0) {
            callCustomRollUpNow(Input_RollUpKey, ids, Pids);
        }
        update_lastRunDt(Input_RollUpKey);


    }   // Bulk Process

    public static Set<id> get_ParentIds_Rollup(String Input_RollUpKey){

        Set<id> ids = new Set<id>();
        Set<id> Pids = new Set<id>();

        // read Active Roll-up Setup and Values, If No key then Skip Process
        List<ZVP_Rollup_Setup__c> lstsetup = new List<ZVP_Rollup_Setup__c>();
        lstsetup = [ select Id, Name, ZVP_Child_Object__c, ZVP_Child_Object_Field__c,
                ZVP_Child_Object_Filter__c, ZVP_Lookup_Field__c,  ZVP_Parent_Object__c,
                Parent_Object_Field__c, ZVP_Function__c , ZVP_RollUp_Last_Run__c,
                ZVP_Last_N_Days_Modified__c, ZVP_Row_Limit__c
        from ZVP_Rollup_Setup__c
        where ZVP_RollUp_Key__c = :Input_RollUpKey
        and ZVP_Active__c = true
        Limit 1 ];
        system.debug('lstsetup' + lstsetup);
        if ( lstsetup.size() == 0 ) return null;     // Not Active Setup
        ZVP_Rollup_Setup__c setup = lstsetup[0];

        DateTime lastRunDT = setup.ZVP_RollUp_Last_Run__c;
        // If Last N Days Modified Specified Read all Child Records Modified in Last N Days
        if (setup.ZVP_Last_N_Days_Modified__c > 0)
            lastRunDT = system.today().addDays( (Integer) (0 - setup.ZVP_Last_N_Days_Modified__c ));


        String query =   ' Select Id , ' +   setup.ZVP_Lookup_Field__c + ' , LastModifiedDate from ' +
                setup.ZVP_Child_Object__c +
                ' where LastModifiedDate >= :lastRunDT' ;
        query = query + ' Order by LastModifiedDate Limit   ' + setup.ZVP_Row_Limit__c + '  ALL ROWS ';

        if (setup.ZVP_Last_N_Days_Modified__c > 0){ // Lookup Parentes based on Childern for N Days
            query = ' SELECT Id from ' + setup.ZVP_Parent_Object__c +
                        ' where id in ( ' + 
                        '    Select ' +   setup.ZVP_Lookup_Field__c + ' from ' +
                                setup.ZVP_Child_Object__c +
                                ' where LastModifiedDate >= :lastRunDT' + 
                        ' )' +
                ' Limit ' + setup.ZVP_Row_Limit__c + '  ALL ROWS ';
                        
        }

        /*
        // Only Read Required Child Records Filter based on Roll-up Setup        
        if ( setup.ZVP_Child_Object_Filter__c <> null)
                query = query +  '  and '  + setup.ZVP_Child_Object_Filter__c;
        */
        

        system.debug('Prepared Query:' + query);

        Map<Id, sObject> childObjects = new Map<Id, sObject> (Database.query(query));
        system.debug('Bulk childObjects:' + childObjects);
        
        for (ID idKey : childObjects.keyset()) {
            SObject s = childObjects.get(idKey);
            if ( s == null ) continue;
            if (setup.ZVP_Last_N_Days_Modified__c > 0){
                Pids.add((Id) s.get('Id')); 
            }
            else {
                if ( s.get(setup.ZVP_Lookup_Field__c) == null ) continue;
                Pids.add((Id) s.get(setup.ZVP_Lookup_Field__c));           // Add to Parent Ids
                 // Find the Latest Mod Date time 
                if ( lastRecord_ModDatetime == null || lastRecord_ModDatetime <= (Datetime) s.get('LastModifiedDate') ) {
                    lastRecord_ModDatetime = (Datetime) s.get('LastModifiedDate');
                }
            }
            

        }

        return Pids;
    }

    // This Class is Process the Data from Future call or From Batch Class
    public static void callCustomRollUpNow(String RollUpKey, Set<id> ids, Set<id> Pids) {
        // Process Rollup Query and Update target Object for the Records from Ids Passed
       // Datetime dtStartTime = system.now();
        System.debug('RollUp Process Key' + RollUpKey);
       // System.debug('RollUp Process Started' + dtStartTime);
        // read Active Roll-up Setup and Values, If No key then Skip Process
        List<ZVP_Rollup_Setup__c> lstsetup = new List<ZVP_Rollup_Setup__c>();
        lstsetup = [ select Id, Name, ZVP_Child_Object__c, ZVP_Child_Object_Field__c,
                ZVP_Child_Object_Filter__c, ZVP_Lookup_Field__c,  ZVP_Parent_Object__c,
                Parent_Object_Field__c, ZVP_Function__c , ZVP_RollUp_Last_Run__c,
                ZVP_Last_N_Days_Modified__c, ZVP_Row_Limit__c
                from ZVP_Rollup_Setup__c
                where ZVP_RollUp_Key__c = :RollUpKey
                and ZVP_Active__c = true
                Limit 1 ];
        system.debug('lstsetup' + lstsetup);
        if ( lstsetup.size() == 0 ) return;     // Not Active Setup

        ZVP_Rollup_Setup__c setup = lstsetup[0];

        List<SObject> lstParentUpdates = new List<SObject>();
        Set<id> ParentAggrFound = new Set<Id>();
        Map<id,String> mapConcatAggr = new Map<Id,String>();
        List<String> lstFfields = setup.ZVP_Child_Object_Field__c.replaceall(' ','').split(',');
        List<String> lstTfields = setup.Parent_Object_Field__c.replaceall(' ','').split(',');

        // If Record Ids Passed Read All Parent Ids and Add to Parents List Passed
        if ( ids == null || ids.size() > 0) {
            String childQuery = ' Select Id , ' +   setup.ZVP_Lookup_Field__c + ' from ' +
                    setup.ZVP_Child_Object__c + ' where id in :ids ';
            Map<Id, sObject> childObjects = new Map<Id, sObject> (Database.query(childQuery));
            system.debug('childObjects:' + childObjects);
            for (ID idKey : childObjects.keyset()) {
                SObject s = childObjects.get(idKey);
                if ( s == null ) continue;
                if ( s.get(setup.ZVP_Lookup_Field__c) == null ) continue;
                Pids.add((Id) s.get(setup.ZVP_Lookup_Field__c));           // Add to Parent Ids
            }
        }

        // Read Parent Records Data
        String parentQuery = ' Select Id , ' + setup.Parent_Object_Field__c +
                ' from ' + setup.ZVP_Parent_Object__c +
                ' where id in :Pids  Limit  ' + setup.ZVP_Row_Limit__c;

        Map<Id, sObject> ParentObjects = new Map<Id, sObject> (Database.query(parentQuery));
        system.debug('ParentObjects:' + ParentObjects);

        String query = 'SELECT  ' + setup.ZVP_Lookup_Field__c + ' gbid  ' ;

        switch on setup.ZVP_Function__c {
            when 'Count', 'Sum', 'Min', 'Max' , 'Avg' {
                for ( String sf: lstFfields)
                 query = query + ' ,' + setup.ZVP_Function__c + '( ' + sf + ')  ' + sf ;
            }
            when 'Count Unique' {
                System.debug('Count Unique');
                for ( String sf: lstFfields)
                 query = query + ' ,' + 'COUNT_DISTINCT( ' + sf + ')  ' + sf ;
            }
            when 'Concatenate', 'Concatenate Unique' {
                System.debug('Concatenate');
                query = 'SELECT  ' + setup.ZVP_Lookup_Field__c + ' , ' ;
                query = query +  setup.ZVP_Child_Object_Field__c  ;
            }
            when else {
                System.debug('Invalid Function');
                return;
            }
        }

        // Add From and IDs Filter
        query = query +   '  from   ' + setup.ZVP_Child_Object__c +
                '  where ' + setup.ZVP_Lookup_Field__c + ' in :Pids ';
        // Add Filter , if any
        if ( setup.ZVP_Child_Object_Filter__c <> null)
            query = query +  '  and '  + setup.ZVP_Child_Object_Filter__c;

        if ( ! setup.ZVP_Function__c.contains('Concatenate'))        // No Group By
            query = query +  ' group by  ' + setup.ZVP_Lookup_Field__c;
        system.debug(query);

        // Run Aggregate Query to Read Summarized Data and Find the New Value

        if ( ! setup.ZVP_Function__c.contains('Concatenate')) {

            List<AggregateResult> results = database.query(query);

            for (AggregateResult ar : results) {
                Id gbid = (Id) ar.get('gbid');
                system.debug('gbid:' + gbid);

                SObject s = ParentObjects.get(gbid);
                if (s == null) continue;
                ParentAggrFound.add(gbid);      // Keep What Parents Aggr Found
                Boolean ParentAggrChanged = false; // Start with No Changes
                // If New Rolup is Different from Current Value then Update that Record
                for ( Integer i=0; i < lstFfields.size(); i++){
                    if (s.get(lstTfields[i]) == null ||
                            s.get(lstTfields[i]) <> ar.get(lstFfields[i])) {
                        s.put(lstTfields[i], ar.get(lstFfields[i])) ;
                        ParentAggrChanged = true;  // atlease one Column Changed
                    }
                }
                if ( ParentAggrChanged)         // Something is changed
                    lstParentUpdates.add(s);


            }   // For Each Aggrigate Record

        }
        else {      // Str Concatenate
            List<SObject> results = database.query(query);

            for (SObject ar : results) {
                Id gbid = (Id) ar.get(setup.ZVP_Lookup_Field__c);
                if ( mapConcatAggr.get(gbid) == null )
                    mapConcatAggr.put(gbid, ':');       // Start with Colon replace at End

                if ( setup.ZVP_Function__c.contains('Concatenate Unique') &&
                        mapConcatAggr.get(gbid).contains( (string) ar.get(setup.ZVP_Child_Object_Field__c) )  )
                    continue;           // String already in Exists

                mapConcatAggr.put(gbid, mapConcatAggr.get(gbid) + ',' + ar.get(setup.ZVP_Child_Object_Field__c) ) ;
            }

            for (ID idKey : mapConcatAggr.keyset()) {
                Id gbid = idKey;
                SObject s = ParentObjects.get(gbid);
                if (s == null) continue;
                ParentAggrFound.add(gbid);      // Keep What Parents Aggr Found
                // If New Rolup is Different from Current Value then Update that Record
                String newRollpValue = mapConcatAggr.get(idKey).replace(':,','');
                if (s.get(setup.Parent_Object_Field__c) == null ||
                        s.get(setup.Parent_Object_Field__c) <> newRollpValue) {
                    s.put(setup.Parent_Object_Field__c, newRollpValue) ;
                    lstParentUpdates.add(s);
                }
            }
        }  // Function Check

        // Update the Parent Records with null , if They are Not Found in Aggregate Data
        for (ID idKey : ParentObjects.keyset()) {
            SObject s = ParentObjects.get(idKey);
            if ( s == null ) continue;
            if ( s.get('Id') == null ) continue;
            if ( ParentAggrFound.contains((Id) s.get('Id')) == true) Continue;
            Integer fieldsUpdated = 0;
            for (String st: lstTfields){
                if ( s.get(st) == null) Continue;
                s.put(st, null) ;
                fieldsUpdated++;
            }
        if ( fieldsUpdated > 0){
            lstParentUpdates.add(s);        // Add to Reset to Null
        }
                
        }   // All Parent Records
        // Update target Objects if any Values Changed
        if ( lstParentUpdates.size() > 0) {
            system.debug('lstParentUpdates:' + lstParentUpdates);
            update lstParentUpdates;
        }



    }   // Process Now

    public static void update_lastRunDt(String RollUpKey){


        // Update Last Run Date Time to Keep Track for Next Run

        List<ZVP_Rollup_Setup__c> lstsetup = new List<ZVP_Rollup_Setup__c>();
        lstsetup = [ select Id, Name, ZVP_Child_Object__c, ZVP_Child_Object_Field__c,
                ZVP_Child_Object_Filter__c, ZVP_Lookup_Field__c,  ZVP_Parent_Object__c,
                Parent_Object_Field__c, ZVP_Function__c , ZVP_RollUp_Last_Run__c,
                ZVP_Last_N_Days_Modified__c, ZVP_Row_Limit__c
                from ZVP_Rollup_Setup__c
                where ZVP_RollUp_Key__c = :RollUpKey
                and ZVP_Active__c = true
                Limit 1 ];
        system.debug('lstsetup' + lstsetup);
        if ( lstsetup.size() == 0 ) return;     // Not Active Setup

        if ( lastRecord_ModDatetime == null )
                lastRecord_ModDatetime = system.now();   // Use Last Record Date Time or Now
        for ( ZVP_Rollup_Setup__c s: lstsetup){
                s.ZVP_RollUp_Last_Run__c =  lastRecord_ModDatetime ;
            }
                
    
        update lstsetup;        // Save Setup Record w/Last Run Datetime
    }



            public with sharing class Request {
        @InvocableVariable(label='Record ID' required=false)
        public Id recordId;

        @InvocableVariable(label='Parent ID' required=false)
        public Id parentId;

        @InvocableVariable(label='RollUp Key' required=true)
        public String RollUpKey;
    }

}