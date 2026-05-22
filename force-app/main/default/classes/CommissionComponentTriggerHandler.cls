public without sharing class  CommissionComponentTriggerHandler extends TriggerHandler{

    //------------------ Constructor---------------------------------------------//
        public CommissionComponentTriggerHandler() {
    
        }
    
    
    //------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('CommissionComponentTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);
    
    
        }
    
    
    //------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('CommissionComponentTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('CommissionComponentTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ before delete NOT CALLED BY TRIGGER---------------------------------------------//
      /*  protected override void beforedelete() {
          //  System.debug('CommissionComponentTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
         //   System.debug('CommissionComponentTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }
*/
    
    
    //------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('CommissionComponentTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);
            validatePlans(null,(Map<Id, ZVP_Commission_Component__c>) Trigger.newMap, Trigger.new);

        // Recalc Commissions when New Sales Rep Plan 
            recalculate_commissions(Trigger.new, null );
        }
    
    //------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('CommissionComponentTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('CommissionComponentTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
            validatePlans((Map<Id, ZVP_Commission_Component__c>) Trigger.oldMap,
                    (Map<Id, ZVP_Commission_Component__c>) Trigger.newMap, Trigger.new);
            
            // Recalc Commissions when % Changes for Sales Rep Plan 
            recalculate_commissions(Trigger.new, (Map<Id, ZVP_Commission_Component__c>) Trigger.oldMap );

        }
    
    
    //------------------ after delete NOT CALLED BY TRIGGER---------------------------------------------//
      /*  protected override void afterdelete() {
        //    System.debug('CommissionComponentTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
        //    System.debug('CommissionComponentTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
        }
    
    */
    //------------------ after undelete NOT CALLED BY TRIGGER------------------------------------------//
     /*   protected override void afterundelete() {
         //   System.debug('CommissionComponentTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
         //   System.debug('CommissionComponentTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }
*/
    //---------------------------------------------------------------------------//
    @TestVisible
    private void validatePlans(Map<Id, ZVP_Commission_Component__c> plansOldMap,
                                Map<Id, ZVP_Commission_Component__c> plansNewMap,
                                List<ZVP_Commission_Component__c> plansNew) {

        Set<Id> actcntIds = CPQ_Utils.getIdSetFromList(plansNew, 'ZVP_Account_Control__c');
        Set<String> grps = CPQ_Utils.getStringSetFromList(plansNew, 'ZVP_Commission_Group__c');
        Set<String> types = CPQ_Utils.getStringSetFromList(plansNew, 'ZVP_Plan_Type__c');
        set<Id> userIds = CPQ_Utils.getIdSetFromList(plansNew, 'ZVP_User__c');

        // Read All Plan Records for the Account Control
        List<ZVP_Commission_Component__c> plans = new list<ZVP_Commission_Component__c>();
        if(userIds.size()>0){
            plans = [select ZVP_Account_Control__c,  ZVP_Account__c , ZVP_User_Staff__c , 
                                                ZVP_Commission_Group__c , ZVP_Plan_Type__c, ZVP_User__c,
                                                ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Effective_End_Date__c, ZVP_Assignment_Type__c
                                                from ZVP_Commission_Component__c
                                                where ZVP_Account_Control__c in :actcntIds
                                                and ZVP_Commission_Group__c in :grps
                                                and ZVP_Plan_Type__c in :types
                                                and ZVP_User__c in :userIds
                                                order by ZVP_Account__c , ZVP_User__c, ZVP_User_Staff__c , ZVP_Commission_Group__c , ZVP_Plan_Type__c, ZVP_Start_Date__c ];
        } else{
            plans = [select ZVP_Account_Control__c,  ZVP_Account__c , ZVP_User_Staff__c , 
                                                ZVP_Commission_Group__c , ZVP_Plan_Type__c, ZVP_User__c,
                                                ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Effective_End_Date__c, ZVP_Assignment_Type__c
                                                from ZVP_Commission_Component__c
                                                where ZVP_Account_Control__c in :actcntIds
                                                and ZVP_Commission_Group__c in :grps
                                                and ZVP_Plan_Type__c in :types
                                                and ZVP_User__c = null
                                                order by ZVP_Account__c , ZVP_User__c, ZVP_User_Staff__c , ZVP_Commission_Group__c , ZVP_Plan_Type__c, ZVP_Start_Date__c ];
        
        }
        
        Map<String, List<SObject>> mapccplans = CPQ_Utils.getMapWithListFromSObjectListPropAny(plans, 'ZVP_Account_Control__c');
 
        
        // Validate End Date is Null or After Start Date
        for ( ZVP_Commission_Component__c plan : plansNew){
            if ( plan.ZVP_End_Date__c <> null && plan.ZVP_End_Date__c < plan.ZVP_Start_Date__c) {
                system.debug('plan start date: ' + plan.ZVP_Start_Date__c);
                system.debug('plan end date: ' + plan.ZVP_End_Date__c);
                system.debug('plan user: ' + plan.ZVP_User__c);
                plan.ZVP_End_Date__c.addError('Plan End date must be on or after start date.');
                continue;
            }

            for (ZVP_Commission_Component__c cc: (List<ZVP_Commission_Component__c>) mapccplans.get(plan.ZVP_Account_Control__c) ){
                
                //if template, then use assignment type
                if(plan.ZVP_User__c == null && plan.ZVP_User_Staff__c == null){
                    system.debug('template date check');
                    if ( cc.ZVP_Account_Control__c == plan.ZVP_Account_Control__c &&
                    cc.ZVP_Account__c == plan.ZVP_Account__c &&
                    cc.ZVP_User_Staff__c == plan.ZVP_User_Staff__c &&
                    cc.ZVP_User__c == plan.ZVP_User__c && 
                    cc.ZVP_Commission_Group__c == plan.ZVP_Commission_Group__c &&
                    cc.ZVP_Assignment_Type__c == plan.ZVP_Assignment_Type__c &&
                    cc.ZVP_Plan_Type__c == plan.ZVP_Plan_Type__c ) {

                        if ( cc.id <> plan.id) {        // Not Same Record compare Overlap
                            system.debug('Plan:' + plan);
                            system.debug('cc:' + cc);
                            if ( plan.ZVP_Start_Date__c <= cc.ZVP_Effective_End_Date__c &&
                                plan.ZVP_Effective_End_Date__c >= cc.ZVP_Start_Date__c) {
                                    plan.addError('Plan Dates Overlap is Not Allowed:' + cc.ZVP_Assignment_Type__c + '-' + cc.ZVP_Commission_Group__c + '-' + cc.ZVP_Plan_Type__c + 
                                                        '-' + cc.ZVP_Start_Date__c);
                                    continue;  
                                }
                        }
                    }
                } else{
                    system.debug('non template date check');
                    //else user/ userstaff should only have 1 active plan
                    if ( cc.ZVP_Account_Control__c == plan.ZVP_Account_Control__c &&
                    cc.ZVP_Account__c == plan.ZVP_Account__c &&
                    cc.ZVP_User_Staff__c == plan.ZVP_User_Staff__c &&
                    cc.ZVP_User__c == plan.ZVP_User__c && 
                    cc.ZVP_Commission_Group__c == plan.ZVP_Commission_Group__c &&
                    
                    cc.ZVP_Plan_Type__c == plan.ZVP_Plan_Type__c ) {

                        if ( cc.id <> plan.id) {        // Not Same Record compare Overlap
                            system.debug('Plan:' + plan);
                            system.debug('cc:' + cc);
                            if ( plan.ZVP_Start_Date__c <= cc.ZVP_Effective_End_Date__c &&
                                plan.ZVP_Effective_End_Date__c >= cc.ZVP_Start_Date__c) {
                                    plan.addError('Plan Dates Overlap is Not Allowed:' + cc.ZVP_Commission_Group__c + '-' + cc.ZVP_Plan_Type__c + 
                                                        '-' + cc.ZVP_Start_Date__c);
                                    continue;  
                                }
                        }
                    }
                }




            }   // All Plans
        }   // New Records
        // Compare Gaps between Plan Records only for user level
        if ( plans.size() > 0 ) {
            ZVP_Commission_Component__c ccprev = new ZVP_Commission_Component__c() ;
            for (ZVP_Commission_Component__c cc: plans ){
                //skip userstaff level and template level as OK with gaps
                if(cc.ZVP_User_Staff__c == null && cc.ZVP_User__c <> null) {

                    if ( cc.ZVP_Account_Control__c == ccprev.ZVP_Account_Control__c &&
                    cc.ZVP_Account__c == ccprev.ZVP_Account__c &&
                    cc.ZVP_User__c == ccprev.ZVP_User__c &&
                    cc.ZVP_User_Staff__c == ccprev.ZVP_User_Staff__c &&
                    cc.ZVP_Commission_Group__c == ccprev.ZVP_Commission_Group__c &&
                    cc.ZVP_Plan_Type__c == ccprev.ZVP_Plan_Type__c ){
                        if ( ccprev.ZVP_Effective_End_Date__c.addDays(1) != cc.ZVP_Start_Date__c)  {
                            if ( plansNewMap.containsKey(cc.id)){        // Changed records caused this so Raise Error.
                                plansNewMap.get(cc.Id).ZVP_Start_Date__c.addError('Plan start date of the plan must be one day after the previous end date.' +
                                    cc.ZVP_Commission_Group__c + '-' + cc.ZVP_Plan_Type__c + '-' + cc.ZVP_Start_Date__c);
                            }
                        }  
                    }
                    
                    ccprev = cc; 
                }

            }
        }   // All Plan Records
      /*
        if ( plansOldMap <> null){      // Updates
            List<ZVP_Commission_Component__c> commchgs = CPQ_Utils.findRecsWithChangedValues(plansNew, plansOldMap, 'ZVP_Commission_Percentage__c');
            for (ZVP_Commission_Component__c cchg: commchgs ){
                if ( cchg.ZVP_Effective_End_Date__c < date.today()){
                    cchg.addError('Commission % Changes are not allowed for Plans Ended already.' +
                    cchg.ZVP_Commission_Group__c + '-' + cchg.ZVP_Plan_Type__c + '-' + cchg.ZVP_Start_Date__c);
                }
            }
        }
    */
        
    }   // End of Validation

    @TestVisible
    private void recalculate_commissions(List<ZVP_Commission_Component__c> plansNew,
                                        Map<Id, ZVP_Commission_Component__c> plansOldMap) {
    Set<Id> sshids = new  Set<Id>();
    Set<Id> sshids_act = new  Set<Id>();
    Set<Id> userStfIds = new Set<Id>();

    // Find Staff Records whose Plan Dates or % Changed or New PLans Created
    for (ZVP_Commission_Component__c cc: plansNew )      {
        if ( cc.ZVP_User_Staff__c == null && cc.ZVP_User__c == null) continue;

        if ( cc.ZVP_Skip_Recalc__c == true) continue;

        
        if ( plansOldMap <> null ){ // Update
            ZVP_Commission_Component__c ccold = plansOldMap.get(cc.id);

            if ( cc.ZVP_User_Staff__c <> null && 
            (  cc.ZVP_Commission_Percentage__c <> ccold.ZVP_Commission_Percentage__c ||
                cc.ZVP_Start_Date__c <> ccold.ZVP_Start_Date__c ||
                cc.ZVP_Effective_End_Date__c <> ccold.ZVP_Effective_End_Date__c ) ) {
                
                    userStfIds.add(cc.ZVP_User_Staff__c);
            }
        }
        else {  // Insert
            userStfIds.add(cc.ZVP_User_Staff__c); 
        }
    }       // Plans
    if ( userStfIds.size() > 0){  // % or Dates Chanegs for User Staff

    // Find the SSH Ids for all Comp Calc Records that fall in the Changed Records time frame

    for ( ZVP_Compensation_Calculations__c data: [ SELECT id, Name,  ZVP_Staff_Sales_Header__c,
                        ZVP_Compensation_Date__c    , ZVP_Calculation_Type__c, ZVP_Compensation_Status__c 
                        from ZVP_Compensation_Calculations__c 
                            where ZVP_User_Staff__c in :userStfIds
                        and RecordType.DeveloperName  = 'ZVP_System_Comp_Calculation' 
                        and ZVP_Staff_Sales_Header__c <> null ] ){
        for ( ZVP_Commission_Component__c cc: plansNew){
            
            if ( cc.ZVP_Skip_Recalc__c == true) continue;


            if ( plansOldMap <> null ){ // Update
            ZVP_Commission_Component__c ccold = plansOldMap.get(cc.id);
            // Plan Old Dates or Plan New Dates Falles in Calculated Records then Re-calc
            if ( ( cc.ZVP_Start_Date__c <= data.ZVP_Compensation_Date__c  && 
                    cc.ZVP_Effective_End_Date__c >= data.ZVP_Compensation_Date__c ) || 
                    (ccold.ZVP_Start_Date__c <= data.ZVP_Compensation_Date__c  && 
                        ccold.ZVP_Effective_End_Date__c >= data.ZVP_Compensation_Date__c) ) {
                sshids.add(data.ZVP_Staff_Sales_Header__c );

                if ( data.ZVP_Calculation_Type__c == 'Actual' && 
                    data.ZVP_Compensation_Status__c <> 'Submitted' && 
                    data.ZVP_Compensation_Status__c <> 'Rejected' ){
                        sshids_act.add(data.ZVP_Staff_Sales_Header__c);
                    }
                
            }
        }
        else {  // Insert
            if ( ( cc.ZVP_Start_Date__c <= data.ZVP_Compensation_Date__c  && 
                    cc.ZVP_Effective_End_Date__c >= data.ZVP_Compensation_Date__c ) ) {
                sshids.add(data.ZVP_Staff_Sales_Header__c );

                if ( data.ZVP_Calculation_Type__c == 'Actual' && 
                    data.ZVP_Compensation_Status__c <> 'Submitted' && 
                    data.ZVP_Compensation_Status__c <> 'Rejected' ){
                        sshids_act.add(data.ZVP_Staff_Sales_Header__c);
                    }
            }
        }
            
        }   // Plan Records
            
        }   // Calc Records
    // Re-calc Est/Earned SSH Data
    if ( sshids.size() > 0) {
        if ( Util.isAsyncProcess() ) {
            CommissionCalculator.CalculateCommissions( sshIds, 'Estimate','Contract',null);
            CommissionCalculator.CalculateCommissions( sshIds, 'Earned','Contract',null);
        }
        else {
            Database.executeBatch(new CommissionCalculator_Batch(sshids, 'Estimate,Earned','Contract',null), 10);
        }
    }       // ssh found
    // Re-calculate Actual SSH Data
    if ( sshids_act.size() > 0) {
        if ( Util.isAsyncProcess() ) {
            CommissionCalculator.CalculateCommissions( sshids_act, 'Actual','Contract',null);
        }
        else {
            Database.executeBatch(new CommissionCalculator_Batch(sshids_act, 'Actual','Contract',null), 10);
        }
    }       // ssh found

    }   // User Staff Found to Update
    Set<ID> planIds = CPQ_Utils.getIdSetFromList( CPQ_Utils.findRecsWithMatchingValue(plansNew, 'ZVP_Skip_Recalc__c', true),
                                            'Id');
    if ( planIds.size() > 0){
        reset_Plan_recalc_flag(planIds);
    }


    }   // Recalc Comm

    @future 
    public static void reset_Plan_recalc_flag(Set<Id> planIds){
        List<ZVP_Commission_Component__c> plansNew = new List<ZVP_Commission_Component__c>();
        for (ZVP_Commission_Component__c cc: [select Id, ZVP_Skip_Recalc__c from ZVP_Commission_Component__c
                                    where id in :planIds 
                                    and ZVP_Skip_Recalc__c = true ] ){
            cc.ZVP_Skip_Recalc__c = false;
            plansNew.add(cc);
        }
        if ( plansNew.size() > 0)
            update plansNew;
    }
    }   //  Trigger Handler