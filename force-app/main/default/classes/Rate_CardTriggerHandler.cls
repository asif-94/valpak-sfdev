public without sharing class  Rate_CardTriggerHandler extends TriggerHandler{

    //------------------ Constructor---------------------------------------------//
        public Rate_CardTriggerHandler() {
    
        }
    
    
    //------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('Rate_CardTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);
    
    
        }
    
    
    //------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('Rate_CardTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('Rate_CardTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ before delete---------------------------------------------//
   //     protected override void beforedelete() {
          //  System.debug('Rate_CardTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
         //   System.debug('Rate_CardTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
    //    }
    
    
    //------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('Rate_CardTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);

            end_prev_Rate_Card_Records_Now(Trigger.New);


            
            
        }
    
    //------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('Rate_CardTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('Rate_CardTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
    
        }
    
    
    //------------------ after delete---------------------------------------------//
   //     protected override void afterdelete() {
        //    System.debug('Rate_CardTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
        //    System.debug('Rate_CardTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
    //    }
    
    
    //------------------ after undelete------------------------------------------//
  //      protected override void afterundelete() {
         //   System.debug('Rate_CardTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
         //   System.debug('Rate_CardTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
   //     }
    //---------------------------------------------------------------------------//
 
public static void end_prev_Rate_Card_Records_now(List<ZVP_Rate_Card__c> newList) {

    Set<Id> FranIds = CPQ_Utils.getIdSetFromList(newList, 'ZVP_Franchise_Account__c' );
    Set<Id> ProdIds = CPQ_Utils.getIdSetFromList(newList, 'ZVP_Product__c' );
    Set<String> Promos = CPQ_Utils.getStringSetFromList(newList, 'ZVP_Discount_Promo__c' );
    //Set<Id> SalesCamps = New Set<Id>();
    Set<Id> newIds = CPQ_Utils.getIdSetFromList(newList, 'Id' );
    List<ZVP_Rate_Card__c> oldRateCardsUpd = new List<ZVP_Rate_Card__c>();
    Map<String, List<ZVP_Rate_Card__c>> newMap = New Map<String, List<ZVP_Rate_Card__c>>();

    // prepare Map for Quick Lookup Fran+Prod+Promo+SalesCamp to List of Rate Cards
   
    for ( ZVP_Rate_Card__c r1: newList){
       // Integer ff = (Integer) r1.ZVP_From_Frequency__c ;
      //  Integer fq = (Integer) r1.ZVP_From_Quantity__c ;        
        String key = r1.ZVP_Franchise_Account__c + '-' + r1.ZVP_Product__c + '-' + r1.ZVP_Discount_Promo__c + '-' + r1.ZVP_Sales_Campaign__c  ;
                   //     + '-' + ff + '-' + fq;
        if ( newMap.containsKey(key) ){
            newMap.get(key).add(r1);
        } else {
            List<ZVP_Rate_Card__c> rList = new List<ZVP_Rate_Card__c>();
            rList.add(r1);
            newMap.put(key, rList);
        }
        system.debug('key:' + key);
        //if ( r1.ZVP_Sales_Campaign__c != null) SalesCamps.add(r1.ZVP_Sales_Campaign__c);
    }
    // Loop thru Old Records and See if the Same Combination with Freq, Qty Overlap then End Old Record 
    List<ZVP_Rate_Card__c> oldRateCards = new List<ZVP_Rate_Card__c>();
    for ( ZVP_Rate_Card__c rcOld : [select Id , Name,ZVP_Franchise_Account__c, ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Discount_Promo__c, 
            ZVP_Product__c,  ZVP_Product_Code__c,  ZVP_From_Frequency__c, ZVP_To_Frequency__c, ZVP_From_Quantity__c, 
            ZVP_To_Quantity__c,   ZVP_Sales_Campaign__c , ZVP_Rate__c 
        from ZVP_Rate_Card__c 
    where ZVP_Franchise_Account__c in :FranIds 
    and ZVP_Product__c in :ProdIds 
    and ZVP_Discount_Promo__c in :Promos
   // and ZVP_Sales_Campaign__c in :SalesCamps
    and ZVP_End_Date__c >= 2099-12-31  ] ){     // Always look for Last Rate Cards
   // and ZVP_End_Date__c >= Today  ] ){
        if ( newIds.contains(rcOld.id))    continue;   // Skip New records to End
        String key2 = rcOld.ZVP_Franchise_Account__c + '-' + rcOld.ZVP_Product__c + '-' + rcOld.ZVP_Discount_Promo__c + '-' + rcOld.ZVP_Sales_Campaign__c ;

        List<ZVP_Rate_Card__c> newRcs = newMap.get(key2);
        system.debug('Key2:' + Key2);
        system.debug('newRcs:' + newRcs);
        if ( newRcs == null || newRcs.size() == 0) continue;       // New Rate Combination Found
        for ( ZVP_Rate_Card__c r3 : newRcs){ 
            // Validate my New Frequency Overlap with Old Frequency Range & Qty Range then End the Old Record 
            if ( r3.ZVP_Sales_Campaign__c == rcOld.ZVP_Sales_Campaign__c &&
                 r3.ZVP_From_Frequency__c <= rcOld.ZVP_To_Frequency__c &&  r3.ZVP_To_Frequency__c >= rcOld.ZVP_From_Frequency__c &&
                 r3.ZVP_From_Quantity__c <= rcOld.ZVP_To_Quantity__c &&  r3.ZVP_To_Quantity__c >= rcOld.ZVP_From_Quantity__c  ) {
                      rcOld.ZVP_End_Date__c = r3.ZVP_Start_Date__c.addDays(-1);       // Day before New Record
                      oldRateCardsUpd.add(rcOld);
                    break;
            }
        }   // New Rcs


    }   // Old Rate Cards

    if ( oldRateCardsUpd.size() > 0){
        update oldRateCardsUpd;     // End old Records 
    }

    }   // End Prev Rate Cards  

        
}   // Oppt Trigger Handler