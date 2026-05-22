/**
 * Created by austinturner on 4/30/18.
* SP168 - Adi k Commented Update Dist Qty , so it will not Lock CPQ Qt and Not Required also
* SP227 - Enhanced SLH Summary to Collect All Summary Qty and Dates to Improve Amendment Performance
 */

public class JobNtaSelectionTriggerHelper extends TriggerHandler  {

    public static Boolean hasRun = false;
   // public static Boolean maintain_dist_junctionObject_jn_hasRun = false;

    public JobNtaSelectionTriggerHelper() {
        JobNtaSelectionTriggerHelper.hasRun = true;
    }

    protected override void beforeInsert(){
        System.debug('JobNtaSelectionTriggerHelper beforeInsert() Trigger.new: ' + Trigger.new);

    }
    protected override void beforeUpdate(){
        System.debug('JobNtaSelectionTriggerHelper beforeUpdate() Trigger.old: ' + Trigger.old);
        System.debug('JobNtaSelectionTriggerHelper beforeUpdate() Trigger.new: ' + Trigger.new);
    }

    protected override void afterInsert() {
        System.debug(' JobNtaSelectionTriggerHelper afterInsert()');
        /*
        maintain_dist_junctionObject(Trigger.new);
        maintain_SLH_SummaryFields(Trigger.new);
        queueQuoteTax(Trigger.new);
        */
        process_postJobNTASelection(Trigger.new);
 
    }

    protected override void afterUpdate() {
        System.debug(' JobNtaSelectionTriggerHelper afterUpdate()');
        /*
        maintain_dist_junctionObject(Trigger.new);
        maintain_SLH_SummaryFields(Trigger.new);
        queueQuoteTax(Trigger.new);
        */
        process_postJobNTASelection(Trigger.new);
    }

    protected override void afterDelete() {
        System.debug('afterDelete()');
        /*
        maintain_SLH_SummaryFields(Trigger.old);
        queueQuoteTax(Trigger.old);
        */
        process_postJobNTASelection(Trigger.old);
    }

    protected override void afterUndelete() {
        System.debug('afterUndelete()');

    }

//-----------------------------------------------------------------------------------------------------//
    public void process_postJobNTASelection(List<ZVP_Job_NTA_Selection__c> NtaSelections){
       
        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(NtaSelections, 'ZVP_Sales_Line_Header__c');
        Set<Id> versionIds = CPQ_Utils.getIdSetFromList(NtaSelections, 'ZVP_Distribution_Version__c');
        Set<Id> jnsIds = CPQ_Utils.getIdSetFromList(NtaSelections, 'Id');
        
        
        system.debug('slhIds:' + slhIds);
        if (slhIds.size() == 0) return;     // No Version Link
        
        if ( Util.isAsyncProcess()){
            postJobNTASelectionProcess_Now(slhIds,versionIds, jnsIds);
        }
        else {
            postJobNTASelectionProcess(slhIds,versionIds, jnsIds);
        }
        

    }

//-----------------------------------------------------------------------------------------------------//
    @future
    public static void postJobNTASelectionProcess(Set<Id> slhIds,Set<Id> versionIds, Set<Id> jnsIds){
        postJobNTASelectionProcess_Now(slhIds,versionIds, jnsIds);
    }

    // Process all 3 Steps in a Single Future Calls to Cover the SOQL Limits
    public static void postJobNTASelectionProcess_Now(Set<Id> slhIds,Set<Id> versionIds, Set<Id> jnsIds){
        
        run_DistSummary_on_SLH_Now(slhIds);
        maintain_dist_junctionObject_now(jnsIds);
        queueQuoteTax_Now(slhIds);

    }
//-----------------------------------------------------------------------------------------------------//
/*
    public void maintain_SLH_SummaryFields(List<ZVP_Job_NTA_Selection__c> NtaSelections){
       
      //  Set<Id> versionIds = CPQ_Utils.getIdSetFromList(NtaSelections, 'ZVP_Distribution_Version__c');
        for ( ZVP_Job_NTA_Selection__c jns: NtaSelections){
            system.debug('jns:' + jns.id + '-' + jns.ZVP_Distribution_Version__c + '-' + jns.ZVP_Sales_Line_Header__c);
        }
        
        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(NtaSelections, 'ZVP_Sales_Line_Header__c');
        system.debug('slhIds:' + slhIds);
        if (slhIds.size() == 0) return;     // No Version Link

        if ( Util.isAsyncProcess()){
            run_DistSummary_on_SLH_Now(slhIds);
        }
        else {
            run_DistSummary_on_SLH(slhIds);
        }

    }

    @future
    public static void run_DistSummary_on_SLH( Set<Id> slhIds ){
        run_DistSummary_on_SLH_Now(slhIds);
    }
*/
    public static void run_DistSummary_on_SLH_Now( Set<Id> slhIds ){
        List<ZVP_Sales_Line_Header__c> lstSlhUpd = new List<ZVP_Sales_Line_Header__c>();
        Map<Id,ZVP_Sales_Line_Header__c> mapSLH = new Map<id, ZVP_Sales_Line_Header__c >([ select  id, Name, 
            ZVP_Local_Distribution_Qty__c, ZVP_Local_Dist_Start_Date__c, ZVP_Local_Dist_End_Date__c , 
            ZVP_Outbound_Distribution_Qty__c, ZVP_Outbound_Dist_Start_Date__c, ZVP_Outbound_Dist_End_Date__c
            from ZVP_Sales_Line_Header__c 
            where id in :slhIds ] );

            Map<Id,ZVP_Sales_Line_Header__c> locSumm = new Map<id, ZVP_Sales_Line_Header__c >();
            Map<Id,ZVP_Sales_Line_Header__c> outSumm = new Map<id, ZVP_Sales_Line_Header__c >();
        // Find Local Summary
        /*
        AggregateResult[] LocdistSum  = [select ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c slhId, 
                                        sum(ZVP_Print_Quantity__c) DistQty, 
                                        min(ZVP_Mail_Date__c  ) StDistDate, 
                                        max(ZVP_Mail_Date__c  ) EndDistDate
                            from ZVP_Job_NTA_Selection__c 
                            where ZVP_Sales_Line_Header__c in :slhIds
                            and ZVP_Distribution_Type__c = 'Local'
                            and IsDeleted = false
                            and ZVP_Pending_Delete__c  = false 
                            group by ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c];
                        */
        for (AggregateResult ld : [select ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c slhId, 
                                                sum(ZVP_Print_Quantity__c) DistQty, 
                                                min(ZVP_Mail_Date__c  ) StDistDate, 
                                                max(ZVP_Mail_Date__c  ) EndDistDate,
                                                min(ZVP_Earliest_Order_Deadline__c) earliestOrderDatetime,
                                                min(ZVP_Approved_Prf_Deadline__c) earliestApprovedPrfDeadline
                                        from ZVP_Job_NTA_Selection__c 
                                        where ZVP_Sales_Line_Header__c in :slhIds
                                        and ZVP_Distribution_Type__c = 'Local'
                                        and IsDeleted = false
                                        and ZVP_Pending_Delete__c  = false
                                        and ZVP_Dist_Delete__c = false 
                                        group by ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c])  {
            System.debug('Slh' + ld.get('slhId'));
            System.debug('Dist Qty' + ld.get('DistQty'));
            ZVP_Sales_Line_Header__c slh1 = New ZVP_Sales_Line_Header__c();
            slh1.id = (Id) ld.get('slhId');
            slh1.ZVP_Local_Distribution_Qty__c = (Decimal) ld.get('DistQty');
            slh1.ZVP_Local_Dist_Start_Date__c = (date) ld.get('StDistDate');
            slh1.ZVP_Local_Dist_End_Date__c = (Date) ld.get('EndDistDate');
            slh1.ZVP_Earliest_Order_Deadline__c = (Datetime) ld.get('earliestOrderDatetime');
            slh1.ZVP_Earliest_Approved_Prf_Deadline__c = (Datetime) ld.get('earliestApprovedPrfDeadline');
            locSumm.put(slh1.id, slh1);
        }
        // Find Outbound  Summary
       
        for (AggregateResult od : [select ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c slhId, 
                                        sum(ZVP_Print_Quantity__c) DistQty, 
                                        min(ZVP_Mail_Date__c  ) StDistDate, 
                                        max(ZVP_Mail_Date__c  ) EndDistDate,
                                        min(ZVP_Earliest_Order_Deadline__c) earliestOrderDatetime,
                                        min(ZVP_Approved_Prf_Deadline__c) earliestApprovedPrfDeadline
                                from ZVP_Job_NTA_Selection__c 
                                where ZVP_Sales_Line_Header__c in :slhIds
                                and ZVP_Distribution_Type__c = 'Outbound'
                                and IsDeleted = false
                                and ZVP_Pending_Delete__c  = false 
                                and ZVP_Dist_Delete__c = false
                                group by ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c])  {
            System.debug('Slh2' + od.get('slhId'));
            System.debug('Out Dist Qty' + od.get('DistQty'));
            ZVP_Sales_Line_Header__c slh2 = New ZVP_Sales_Line_Header__c();
            slh2.id = (Id) od.get('slhId');
            slh2.ZVP_Outbound_Distribution_Qty__c = (Decimal) od.get('DistQty');
            slh2.ZVP_Outbound_Dist_Start_Date__c = (date) od.get('StDistDate');
            slh2.ZVP_Outbound_Dist_End_Date__c = (Date) od.get('EndDistDate');
            slh2.ZVP_Earliest_Order_Deadline__c = (Datetime) od.get('earliestOrderDatetime');
            slh2.ZVP_Earliest_Approved_Prf_Deadline__c = (Datetime) od.get('earliestApprovedPrfDeadline');
            outSumm.put(slh2.id, slh2);
        }

        // Read Earliest Exp Date as Earliest Service Date job's Def Exp Date 
        // SLH Default Exp Date Fill Back . First Line of SLH Id should Used as Earliest Mail Date
        Map<Id,Date> slhDefExpDt = New Map<Id,Date>();
        for (  ZVP_Job_NTA_Selection__c jns: [ select Id, Name, ZVP_Sales_Line_Header__c, ZVP_Mail_Date__c, ZVP_JobNTA__r.ZVP_Default_Exp_Date__c
                    from ZVP_Job_NTA_Selection__c
                    where ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c in :slhIds
                    and IsDeleted = false
                    and ZVP_Pending_Delete__c  = false 
                    and ZVP_Dist_Delete__c = false
                   // and ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true
                    order by ZVP_Sales_Line_Header__c, ZVP_Mail_Date__c , ZVP_JobNTA__r.ZVP_Default_Exp_Date__c] ){
                        if ( slhDefExpDt.get(jns.ZVP_Sales_Line_Header__c) != null ) Continue;  // Already have line for SLH, then Skip
                        Date defexpDate = jns.ZVP_JobNTA__r.ZVP_Default_Exp_Date__c;
                        if ( defexpDate == null ) {
                            defexpDate = jns.ZVP_Mail_Date__c.addDays(56);  // Add 8 Weeks from Mail Date 
                        }
                        slhDefExpDt.put(jns.ZVP_Sales_Line_Header__c, defexpDate);
                        
                    }


        // Now Merge Local and Outbound to main SLH 
        for ( Id idkey: mapSLH.keySet()){
            
            ZVP_Sales_Line_Header__c slh = mapSLH.get(idkey);
            ZVP_Sales_Line_Header__c Locslh = locSumm.get(idkey);
            ZVP_Sales_Line_Header__c Outslh = outSumm.get(idkey);
            Date dist_st_date;
            if ( Locslh == null) {
                slh.ZVP_Local_Distribution_Qty__c = null;
                slh.ZVP_Local_Dist_Start_Date__c = null;
                slh.ZVP_Local_Dist_End_Date__c = null;
            }
            else {
                slh.ZVP_Local_Distribution_Qty__c = Locslh.ZVP_Local_Distribution_Qty__c;
                slh.ZVP_Local_Dist_Start_Date__c = Locslh.ZVP_Local_Dist_Start_Date__c;
                slh.ZVP_Local_Dist_End_Date__c = Locslh.ZVP_Local_Dist_End_Date__c;
                slh.ZVP_Earliest_Order_Deadline__c = Locslh.ZVP_Earliest_Order_Deadline__c; 
                slh.ZVP_Earliest_Approved_Prf_Deadline__c = Locslh.ZVP_Earliest_Approved_Prf_Deadline__c; 
                if ( dist_st_date == null || (Locslh.ZVP_Local_Dist_Start_Date__c != null && Locslh.ZVP_Local_Dist_Start_Date__c < dist_st_date)){
                    dist_st_date = Locslh.ZVP_Local_Dist_Start_Date__c;
                }
            }

            if ( Outslh == null) {
                slh.ZVP_Outbound_Distribution_Qty__c = null;
                slh.ZVP_Outbound_Dist_Start_Date__c = null;
                slh.ZVP_Outbound_Dist_End_Date__c = null;
            }
            else {
                slh.ZVP_Outbound_Distribution_Qty__c = Outslh.ZVP_Outbound_Distribution_Qty__c;
                slh.ZVP_Outbound_Dist_Start_Date__c = Outslh.ZVP_Outbound_Dist_Start_Date__c;
                slh.ZVP_Outbound_Dist_End_Date__c = Outslh.ZVP_Outbound_Dist_End_Date__c;
                // Local is Null , then take the earliest order date from Outbound
                // If Local is Not Null and Out Earliest < Local Earliest then Use Outbound Earliest
                if ( slh.ZVP_Earliest_Order_Deadline__c == null || 
                    (slh.ZVP_Earliest_Order_Deadline__c != null && Outslh.ZVP_Earliest_Order_Deadline__c < slh.ZVP_Earliest_Order_Deadline__c )){
                    slh.ZVP_Earliest_Order_Deadline__c = Outslh.ZVP_Earliest_Order_Deadline__c;
                }
                if ( slh.ZVP_Earliest_Approved_Prf_Deadline__c == null || 
                    (slh.ZVP_Earliest_Approved_Prf_Deadline__c != null && Outslh.ZVP_Earliest_Approved_Prf_Deadline__c < slh.ZVP_Earliest_Approved_Prf_Deadline__c )){
                    slh.ZVP_Earliest_Approved_Prf_Deadline__c = Outslh.ZVP_Earliest_Approved_Prf_Deadline__c;
                }
                if ( dist_st_date == null || (Outslh.ZVP_Outbound_Dist_Start_Date__c != null && Outslh.ZVP_Outbound_Dist_Start_Date__c < dist_st_date)){
                    dist_st_date = Outslh.ZVP_Outbound_Dist_Start_Date__c;
                }
                
            }
            if ( dist_st_date == null) dist_st_date =  Date.today();  // If No Dist Start Date, then Take Today as Dist Start Date to Calculate Default Exp Date

            slh.ZVP_Earliest_Exp_Date__c =  slhDefExpDt.get(slh.id) == null ? dist_st_date.addDays(56)
                         : slhDefExpDt.get(slh.id); // Assign Default Exp Date to SLH

            lstSlhUpd.add(slh);

        }
        if ( lstSlhUpd.size() > 0)
            update lstSlhUpd;

    }   // Dist Summary

//-----------------------------------------------------------------------------------------------------//

   // public static void maintain_dist_junctionObject(List<ZVP_Job_NTA_Selection__c> NtaSelections){
     public static void maintain_dist_junctionObject_now(Set<Id> jnsIds){

        // This methos will Find all NTA Selection and QL Combinations and Insert to Dist JCT Object
        // This Data is Replacation but this Junction will help to run reports and Quick SOQL
       // if ( maintain_dist_junctionObject_jn_hasRun == true ) return;  // Already Ran
      //  maintain_dist_junctionObject_jn_hasRun = true;
        List<ZVP_Job_NTA_Selection__c> NtaSelections = [Select Id, Name,ZVP_Distribution_Version__c from ZVP_Job_NTA_Selection__c where id in :jnsIds ];
        Map<Id,id> mapVersionSLH = new Map<Id,Id>();
        Set<Id> slhIds = New Set<id>();
        Map<Id,List<SBQQ__QuoteLine__c>> mapSLHQL = new Map<Id,List<SBQQ__QuoteLine__c>>();
        List<ZVP_Distribution_QL_Junction__c> lstdistJct = new List<ZVP_Distribution_QL_Junction__c>();

        system.debug('maintain_dist_junctionObject NTA Sel Ids:' + NtaSelections);

        Set<Id> versionIds = CPQ_Utils.getIdSetFromList(NtaSelections, 'ZVP_Distribution_Version__c');
        //Set<Id> jnsIds = CPQ_Utils.getIdSetFromList(NtaSelections, 'Id');
        system.debug('Ver Ids:' + versionIds);
        if (versionIds.size() == 0) return;     // No Version Link

        for ( ZVP_Distribution_Version__c dv: [Select id, ZVP_Sales_Line_Header__c
                                    from  ZVP_Distribution_Version__c
                                    where id in :versionIds]){
            mapVersionSLH.put(dv.id, dv.ZVP_Sales_Line_Header__c);
            slhIds.add(dv.ZVP_Sales_Line_Header__c);

        }
        system.debug('Map ver SLH:' + mapVersionSLH);


        for ( ZVP_Sales_Line_Header__c slh: [Select id, Name , (Select id, Name from Quote_Lines__r
                                                                where SBQQ__ProductFamily__c != 'ValPak Digital' )
            from  ZVP_Sales_Line_Header__c
            where id in :slhIds]){
            mapSLHQL.put(slh.id, slh.Quote_Lines__r);

        }
        system.debug('Map SLH QL:' + mapSLHQL);
        Set<String> djCombs = new Set<string>();
        for( ZVP_Distribution_QL_Junction__c dj1: [select id, ZVP_Job_NTA_Selection__c, ZVP_Quote_Line__c 
            from ZVP_Distribution_QL_Junction__c
                            where ZVP_Job_NTA_Selection__c in :jnsIds ]){
                                djCombs.add(dj1.ZVP_Job_NTA_Selection__c + '-' + dj1.ZVP_Quote_Line__c);
                            }
// for Each NTA Selection + QL Combination Insert into DIst Junction Object
        for ( ZVP_Job_NTA_Selection__c ntasel: NtaSelections){
            List<SBQQ__QuoteLine__c> lstQL = new List<SBQQ__QuoteLine__c>();
            lstQl = mapSLHQL.get(mapVersionSLH.get(ntasel.ZVP_Distribution_Version__c));
            for(SBQQ__QuoteLine__c ql: lstQL ){
                if ( djCombs.contains(ntasel.id + '-' + ql.id))
                    continue;       // Already Found
                ZVP_Distribution_QL_Junction__c dj = new ZVP_Distribution_QL_Junction__c();
                dj.ZVP_Job_NTA_Selection__c = ntasel.id;
                dj.ZVP_Quote_Line__c = ql.id;
                system.debug('QL name' + ql.Name );
                lstdistJct.add(dj);
         }      // For all QL

        }   // For All Job NTA

    if ( lstdistJct.size() > 0 )
        insert lstdistJct;

    }   // maintain Dist Jct Object

//-----------------------------------------------------------------------------------------------------//


public static void queueQuoteTax_Now(Set<Id> slhIds){

   // Set<Id> slhIds = CPQ_Utils.getIdSetFromList( [select Id,ZVP_Sales_Line_Header__c from 
   //                                                 ZVP_Job_NTA_Selection__c where id in :jnsIds ] , 'ZVP_Sales_Line_Header__c');
    system.debug('slhIds:' + slhIds);
    if (slhIds.size() == 0) return;

    //get eligible quotes
    List<SBQQ__Quote__c> quotes = new List<SBQQ__Quote__c>([
        SELECT Id, SBQQ__Status__c, ZVP_Tax_Status__c
        FROM SBQQ__Quote__c
        WHERE SBQQ__Status__c = 'Draft' 
        AND ZVP_Tax_Status__c <> 'Queued' 
        AND ZVP_External_Id__c = null
        AND Id in (select SBQQ__Quote__c 
                    from SBQQ__QuoteLine__c 
                    where SBQQ__Product__r.blng__TaxRule__r.Name = 'Sovos Taxable Rule' 
                    and ZVP_Discount_Promotion__c <> 'CCO'
                    and SBQQ__NetTotal__c <> 0
                    and SBQQ__EffectiveQuantity__c <> 0
                    and SBQQ__Quote__r.ZVP_External_Id__c = null
                    and ZVP_Sales_Line_Header__c IN :slhIds)
    ]);

    if(quotes.size()>0){
        for(SBQQ__Quote__c q : quotes){
            q.ZVP_Tax_Status__c = 'Queued';
        }

        //do not fail transaction for this. quote tax is nice to have but will be queued in quotetriggerhandler too for amount changes
        try{
            Database.SaveResult[] results = Database.update(quotes, false);
            // iterate over the list of returned results
            for(Database.SaveResult result : results) {
                Id qtId = quotes.get(results.indexOf(result)).Id;

                if(result.isSuccess()) {
                    System.debug('Successfully queued quote tax: ' + qtId);
                } else {
                // iterate over the failed ones
                    string errorMessage = '';
                    for(Database.Error error : result.getErrors()) {
                        System.debug('Error Status : ' + error.getStatusCode() + ' : ' + 'Error Fields : ' + error.getFields());
                    }
                }
            }
        }catch(DmlException e){
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
    }



    

    
    }
 

}