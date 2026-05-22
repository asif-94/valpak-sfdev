/**
 * Created by akantipu on 5/11/2020.
 */


    public without sharing class  OpportunityLineItemTriggerHandler extends TriggerHandler{

//------------------ Constructor---------------------------------------------//
        public OpportunityLineItemTriggerHandler() {

        }


//------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('OpportunityLineItemTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);

        // Assign Opprtunity Line Item Number for National Sales
            assign_ns_lineitem_number(Trigger.New);

        }


//------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('OpportunityLineItemTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('OpportunityLineItemTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }


//------------------ before delete---------------------------------------------//
        protected override void beforedelete() {
            //  System.debug('OpportunityLineItemTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
            //   System.debug('OpportunityLineItemTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }


//------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('OpportunityLineItemTriggerHandler afterinsert() Trigger.old: ' + Trigger.old);
        }

//------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('OpportunityLineItemTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('OpportunityLineItemTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
            // Recalculate Opportunity Schedule Line Revenue when NS Oppt Prod Changes
            recalc_ns_oppt_schedules(Trigger.new,Trigger.newMap, Trigger.oldMap);
        }


//------------------ after delete---------------------------------------------//
        protected override void afterdelete() {
            //    System.debug('OpportunityLineItemTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
            //    System.debug('OpportunityLineItemTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
        }


//------------------ after undelete------------------------------------------//
        protected override void afterundelete() {
            //   System.debug('OpportunityLineItemTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
            //   System.debug('OpportunityLineItemTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }
//---------------------------------------------------------------------------//
    Private void assign_ns_lineitem_number(List<OpportunityLineItem> lstOpptLi){

        // Find NS Oppt Lines
        List<OpportunityLineItem> lstNSOpptLi = CPQ_Utils.findRecsWithMatchingValue(lstOpptLi,'ZVP_Oppt_Record_Type_Name__c',
                'ZVP_National_Sales_Opportunity'  );
        system.debug('lstNSOpptLi:' + lstNSOpptLi);
        if ( lstNSOpptLi.size() == 0) return;

        // Find Lines need Line  umber
        List<OpportunityLineItem> lstOpptLiNeedsNumber = CPQ_Utils.findRecsWithMatchingValue(lstNSOpptLi,'ZVP_Opportunity_Item_Number__c', null);
        system.debug('lstOpptLiNeedsNumber:' + lstOpptLiNeedsNumber);
        if ( lstOpptLiNeedsNumber.size() == 0) return;


        Set<Id> opptIds = CPQ_Utils.getIdSetFromList(lstOpptLiNeedsNumber, 'OpportunityId');

        // Find the Max Item Number for Each Oppt for NS
        Map<Id,Decimal> mapOpptSeq  = new map<ID, Decimal>();
        for(AggregateResult ar: [Select  o.OpportunityId  ,
                                max(o.ZVP_Opportunity_Item_Number__c) itemno
                            From OpportunityLineItem o
                            where o.OpportunityId in :opptIds
                            group by  o.OpportunityId  ] ) {
            mapOpptSeq.put((id)ar.get('OpportunityId'), (Decimal)ar.get('itemno'));
        }       // Aggr Read all Item of Oppt
        system.debug('mapOpptSeq:' + mapOpptSeq);

        for (OpportunityLineItem Oppt : lstOpptLiNeedsNumber ) {

                Decimal maxitem = mapOpptSeq.get(oppt.OpportunityId);

                if ( maxitem == null )
                    maxitem = 10;
                else
                    maxitem = maxitem + 10;

                Oppt.ZVP_Opportunity_Item_Number__c = maxitem;

                decimal tempitem = mapOpptSeq.remove(oppt.OpportunityId);
                mapOpptSeq.put(oppt.OpportunityId, maxitem);            // Add back with Current Number


        }       // No Number

    } // Oppt Line Num

//---------------------------------------------------------------------------//
        Private void recalc_ns_oppt_schedules(List<OpportunityLineItem> lstOpptLi, Map<Id, SObject> mapOpptLiNew,
                                        Map<Id, SObject> mapOpptLiOld) {
            List<OpportunityLineItemSchedule> lst_Oppsch = new List<OpportunityLineItemSchedule>();
            boolean Invalid_schedule_type = false;

            // Find NS Oppt Lines
            List<OpportunityLineItem> lstNSOpptLi = CPQ_Utils.findRecsWithMatchingValue(lstOpptLi,'ZVP_Oppt_Record_Type_Name__c',
                    'ZVP_National_Sales_Opportunity'  );
            system.debug('lstNSOpptLi:' + lstNSOpptLi);
            if ( lstNSOpptLi.size() == 0) return;

            if (!Util.tgr_oppt_Product_changes_firstRun) return;

            //List<OpportunityLineItem> optLinesChanged = CPQ_Utils.findRecsWithChangedValues(lstNSOpptLi, mapOpptLiOld, 'ZVP_Total_Price__c');
            //system.debug('optLinesChanged:' + optLinesChanged);
            //if ( optLinesChanged.size() == 0) return;

            Set<Id> opptLiIds = CPQ_Utils.getIdSetFromList(lstNSOpptLi, 'Id');
            for( OpportunityLineItemSchedule os: [Select o.Revenue, o.Quantity,
                    o.OpportunityLineItemId, o.Id, o.Type
                From OpportunityLineItemSchedule o
                where o.OpportunityLineItemId in :opptLiIds
                order by OpportunityLineItemId
            ] ){
                if (os.Type != 'Both')
                    Invalid_schedule_type = true;
                else {
                    OpportunityLineItem OldLIne = (OpportunityLineItem) mapOpptLiNew.get(os.OpportunityLineItemId);
                    os.Revenue = os.Quantity * Util.cleanupDecimal(OldLIne.ZVP_Total_Price__c) ;
                    lst_Oppsch.add(os);
                }

            }       // For all Sch Lines
            // If No Error Run and Update
            if (Invalid_schedule_type){
                for (OpportunityLineItem ol : lstNSOpptLi) {
                    ol.addError('Invalid Schedule Type. Select Type [Quantity and Revenue Schedules] for National Sales ');
                }
            }
            else {
                if(!lst_Oppsch.isEmpty()) update lst_Oppsch;
            }
            Util.tgr_oppt_Product_changes_firstRun = true;
        }


    }